#!/usr/bin/env node
// Validates tokens/{light,dark}.json, tokens/surfaces/*.json, and tokens/accents/*.json
// across all 3 surfaces × 4 model accents × 4 appearance modes against WCAG AA contrast
// and OKLCH hue-separation gates, and optionally exports validated Apple assets one-way
// into the standalone minicpm-macos repository.
// Rules: docs/style/design-system.md
// Usage:
//   node tools/tokens.mjs [--check]
//   node tools/tokens.mjs --export-macos <minicpm-macos-repo-dir>
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const USAGE = `Usage:
  node tools/tokens.mjs [--check]
  node tools/tokens.mjs --export-macos <minicpm-macos-repo-dir>`;

const cliArgs = process.argv.slice(2);
let exportMacOSDir = null;
for (let i = 0; i < cliArgs.length; i++) {
  const arg = cliArgs[i];
  if (arg === '-h' || arg === '--help') {
    console.log(USAGE);
    process.exit(0);
  } else if (arg === '--check') {
    continue;
  } else if (arg === '--export-macos') {
    exportMacOSDir = cliArgs[i + 1];
    if (!exportMacOSDir) {
      console.error(USAGE);
      process.exit(2);
    }
    i++;
  } else {
    console.error(`Unknown argument: ${arg}\n${USAGE}`);
    process.exit(2);
  }
}

const root = new URL('..', import.meta.url);
const readJSON = path => JSON.parse(readFileSync(new URL(path, root), 'utf8'));
const flat = group => Object.fromEntries(Object.entries(group ?? {}).filter(([k]) => !k.startsWith('$')).map(([k, v]) => [k, v.$value]));
const light = flat(readJSON('tokens/light.json').color);
const dark = flat(readJSON('tokens/dark.json').color);
const errors = [];

/* ---------- Key Partitioning ---------- */
const SURFACE_KEYS = ['chrome', 'surface', 'raised', 'sunken', 'line', 'line-2', 'control', 'ink', 'ink-2', 'ink-3', 'you-wave', 'user-bubble'];
const ACCENT_KEYS = ['jade', 'jade-fill', 'jade-wave', 'jade-soft', 'on-jade'];
const LOCKED_KEYS = ['cinnabar', 'cinnabar-fill', 'cinnabar-soft', 'on-cinnabar', 'amber', 'amber-soft', 'overlap', 'chart-blue', 'chart-violet', 'chart-sage', 'chart-slate'];
const ALL_KEYS = [...SURFACE_KEYS, ...ACCENT_KEYS, ...LOCKED_KEYS];
const MODES = ['light', 'dark', 'light-hc', 'dark-hc'];
const DEFAULT_SURFACE = 'plain';
const DEFAULT_ACCENT = 'celadon';
const SURFACE_MODES = ['theme', 'system'];

for (const [mode, values] of [['light', light], ['dark', dark]]) {
  const keys = Object.keys(values);
  for (const k of keys) {
    if (!ALL_KEYS.includes(k)) errors.push(`tokens/${mode}.json: unknown key ${k}`);
    const v = values[k];
    const hexPattern = k === 'overlap' ? /^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/ : /^#[0-9A-Fa-f]{6}$/;
    if (typeof v !== 'string' || !hexPattern.test(v)) errors.push(`tokens/${mode}.json: ${k} has invalid hex ${v}`);
  }
  for (const k of ALL_KEYS) if (!keys.includes(k)) errors.push(`tokens/${mode}.json: missing ${k}`);
}

/* ---------- Color Math: sRGB <-> OKLab ---------- */
const toLinear = v => (v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4);
const toGamma = v => (v <= .0031308 ? 12.92 * v : 1.055 * v ** (1 / 2.4) - .055);
const rgb = hex => [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16) / 255);
const oklab = hex => {
  const [r, g, b] = rgb(hex).map(toLinear);
  const [l, m, s] = [
    .4122214708 * r + .5363325363 * g + .0514459929 * b,
    .2119034982 * r + .6806995451 * g + .1073969566 * b,
    .0883024619 * r + .2817188376 * g + .6299787005 * b,
  ].map(Math.cbrt);
  return [.2104542553 * l + .793617785 * m - .0040720468 * s, 1.9779984951 * l - 2.428592205 * m + .4505937099 * s, .0259040371 * l + .7827717662 * m - .808675766 * s];
};
const fromOklab = ([L, A, B]) => {
  const [l, m, s] = [L + .3963377774 * A + .2158037573 * B, L - .1055613458 * A - .0638541728 * B, L - .0894841775 * A - 1.291485548 * B].map(v => v ** 3);
  return `#${[
    4.0767416621 * l - 3.3077115913 * m + .2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s,
    -.0041960863 * l - .7034186147 * m + 1.707614701 * s,
  ].map(v => Math.round(Math.min(1, Math.max(0, toGamma(v))) * 255).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
};
const mix = (a, b, t) => { const [x, y] = [oklab(a), oklab(b)]; return fromOklab(x.map((v, i) => v + (y[i] - v) * t)); };
const hue = hex => { const [, a, b] = oklab(hex); return (Math.atan2(b, a) * 180 / Math.PI + 360) % 360; };
const hueGap = (a, b) => { const d = Math.abs(hue(a) - hue(b)); return Math.min(d, 360 - d); };
const lum = hex => { const [r, g, b] = rgb(hex).map(toLinear); return .2126 * r + .7152 * g + .0722 * b; };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + .05) / (y + .05); };
const pascal = s => s.split('-').map(w => w[0].toUpperCase() + w.slice(1)).join('');

const deriveSurfaceHC = s => ({
  'ink-2': mix(s['ink-2'], s.ink, .5),
  'ink-3': s['ink-2'],
  line: s['line-2'],
  'line-2': s.control,
  control: mix(s.control, s.ink, .25),
});

const deriveAccentHC = (a, isDark) => ({
  jade: mix(a.jade, isDark ? '#FFFFFF' : '#000000', .22),
  'jade-wave': mix(a['jade-wave'], isDark ? '#FFFFFF' : '#000000', .22),
  'jade-fill': mix(a['jade-fill'], '#000000', .14),
});

const pickKeys = (obj, allowed) => Object.fromEntries(allowed.map(k => [k, obj[k]]));

/* ---------- Load Surfaces ---------- */
const surfaces = readdirSync(new URL('tokens/surfaces/', root)).filter(f => f.endsWith('.json')).map(file => {
  const id = file.slice(0, -'.json'.length), where = `tokens/surfaces/${file}`;
  if (!/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(id)) errors.push(`${where}: ID must be lowercase hyphenated`);
  const doc = readJSON(where), meta = doc.$extensions?.minicpm ?? {};
  for (const k of ['name', 'nameEn', 'order', 'surfaces']) if (meta[k] === undefined) errors.push(`${where}: missing $extensions.minicpm.${k}`);
  if (meta.surfaces !== undefined && !SURFACE_MODES.includes(meta.surfaces)) errors.push(`${where}: surfaces must be ${SURFACE_MODES.join(' or ')}`);
  if (meta.order !== undefined && !Number.isInteger(meta.order)) errors.push(`${where}: order must be an integer`);
  for (const group of Object.keys(doc)) if (!group.startsWith('$') && !MODES.includes(group)) errors.push(`${where}: unknown group ${group}`);
  const given = Object.fromEntries(MODES.map(m => [m, flat(doc[m])]));
  for (const [mode, values] of Object.entries(given)) {
    for (const [k, v] of Object.entries(values)) {
      if (!SURFACE_KEYS.includes(k)) errors.push(`${where}: ${mode}.${k} is not a surface key`);
      else if (!/^#[0-9A-Fa-f]{6}$/.test(v)) errors.push(`${where}: ${mode}.${k} must be opaque #RRGGBB, got ${v}`);
    }
  }
  const own = mode => Object.fromEntries(Object.entries(given[mode]).filter(([k]) => SURFACE_KEYS.includes(k)));
  const l = { ...pickKeys(light, SURFACE_KEYS), ...own('light') };
  const d = { ...pickKeys(dark, SURFACE_KEYS), ...own('dark') };
  const values = {
    light: l,
    dark: d,
    'light-hc': { ...l, ...deriveSurfaceHC(l), ...own('light-hc') },
    'dark-hc': { ...d, ...deriveSurfaceHC(d), ...own('dark-hc') },
  };
  return { id, prefix: pascal(id), name: meta.name, nameEn: meta.nameEn, order: meta.order, surfaces: meta.surfaces, description: doc.$description ?? '', values };
}).sort((a, b) => a.order - b.order);

/* ---------- Load Accents ---------- */
const accents = readdirSync(new URL('tokens/accents/', root)).filter(f => f.endsWith('.json')).map(file => {
  const id = file.slice(0, -'.json'.length), where = `tokens/accents/${file}`;
  if (!/^[a-z][a-z0-9]*(-[a-z0-9]+)*$/.test(id)) errors.push(`${where}: ID must be lowercase hyphenated`);
  const doc = readJSON(where), meta = doc.$extensions?.minicpm ?? {};
  for (const k of ['name', 'nameEn', 'order']) if (meta[k] === undefined) errors.push(`${where}: missing $extensions.minicpm.${k}`);
  if (meta.order !== undefined && !Number.isInteger(meta.order)) errors.push(`${where}: order must be an integer`);
  for (const group of Object.keys(doc)) if (!group.startsWith('$') && !MODES.includes(group)) errors.push(`${where}: unknown group ${group}`);
  const given = Object.fromEntries(MODES.map(m => [m, flat(doc[m])]));
  for (const [mode, values] of Object.entries(given)) {
    for (const [k, v] of Object.entries(values)) {
      if (!ACCENT_KEYS.includes(k)) errors.push(`${where}: ${mode}.${k} is not an accent key`);
      else if (!/^#[0-9A-Fa-f]{6}$/.test(v)) errors.push(`${where}: ${mode}.${k} must be opaque #RRGGBB, got ${v}`);
    }
  }
  const own = mode => Object.fromEntries(Object.entries(given[mode]).filter(([k]) => ACCENT_KEYS.includes(k)));
  const l = { ...pickKeys(light, ACCENT_KEYS), ...own('light') };
  const d = { ...pickKeys(dark, ACCENT_KEYS), ...own('dark') };
  const values = {
    light: l,
    dark: d,
    'light-hc': { ...l, ...deriveAccentHC(l, false), ...own('light-hc') },
    'dark-hc': { ...d, ...deriveAccentHC(d, true), ...own('dark-hc') },
  };
  return { id, prefix: pascal(id), name: meta.name, nameEn: meta.nameEn, order: meta.order, description: doc.$description ?? '', values };
}).sort((a, b) => a.order - b.order);

const defaultSurface = surfaces.find(s => s.id === DEFAULT_SURFACE);
const defaultAccent = accents.find(a => a.id === DEFAULT_ACCENT);
if (!defaultSurface) errors.push(`tokens/surfaces/${DEFAULT_SURFACE}.json is missing`);
if (!defaultAccent) errors.push(`tokens/accents/${DEFAULT_ACCENT}.json is missing`);
for (const [i, s] of surfaces.entries()) if (surfaces.findIndex(u => u.order === s.order) !== i) errors.push(`tokens/surfaces/${s.id}.json: duplicate order ${s.order}`);
for (const [i, a] of accents.entries()) if (accents.findIndex(u => u.order === a.order) !== i) errors.push(`tokens/accents/${a.id}.json: duplicate order ${a.order}`);

/* ---------- Contrast & OKLCH Hue Checks across Full Cartesian Product ---------- */
const TEXT = 4.5, GRAPHIC = 3;
const PAIRS = [
  ['ink', 'surface', TEXT], ['ink-2', 'surface', TEXT], ['ink-3', 'surface', TEXT],
  ['ink-3', 'chrome', TEXT], ['ink-3', 'raised', TEXT], ['ink-3', 'sunken', TEXT],
  ['ink', 'user-bubble', TEXT], ['ink-2', 'amber-soft', TEXT], ['ink-2', 'cinnabar-soft', TEXT], ['ink-2', 'jade-soft', TEXT],
  ['jade', 'surface', TEXT], ['jade', 'raised', TEXT], ['jade', 'jade-soft', TEXT], ['on-jade', 'jade-fill', TEXT],
  ['cinnabar', 'surface', TEXT], ['cinnabar', 'raised', TEXT], ['cinnabar', 'cinnabar-soft', TEXT], ['on-cinnabar', 'cinnabar-fill', TEXT],
  ['amber', 'amber-soft', TEXT],
  ['jade-wave', 'surface', GRAPHIC], ['you-wave', 'surface', GRAPHIC], ['amber', 'surface', GRAPHIC],
  ['control', 'surface', GRAPHIC], ['control', 'raised', GRAPHIC],
  ['chart-blue', 'surface', GRAPHIC], ['chart-blue', 'raised', GRAPHIC],
  ['chart-violet', 'surface', GRAPHIC], ['chart-violet', 'raised', GRAPHIC],
  ['chart-sage', 'surface', GRAPHIC], ['chart-sage', 'raised', GRAPHIC],
  ['chart-slate', 'surface', GRAPHIC], ['chart-slate', 'raised', GRAPHIC],
];

const HUE = { cinnabar: 60, amber: 40 };
const lockedByMode = {
  light: pickKeys(light, LOCKED_KEYS),
  dark: pickKeys(dark, LOCKED_KEYS),
  'light-hc': pickKeys(light, LOCKED_KEYS),
  'dark-hc': pickKeys(dark, LOCKED_KEYS),
};

let checked = 0, closest = null;
const checkPalette = (label, t) => {
  for (const [fg, bg, min] of PAIRS) {
    checked++;
    const r = ratio(t[fg], t[bg]);
    if (!(r >= min)) errors.push(`${label}: ${fg} (${t[fg]}) on ${bg} (${t[bg]}) is ${Number.isFinite(r) ? r.toFixed(2) : 'NaN'}, needs ${min}`);
  }
  for (const key of ['jade', 'jade-fill', 'jade-wave', 'chart-blue', 'chart-violet', 'chart-sage']) {
    for (const [signal, min] of Object.entries(HUE)) {
      if (key.startsWith('chart-') && signal === 'amber') continue;
      const gap = hueGap(t[key], t[signal]);
      if (!(gap >= min)) errors.push(`${label}: ${key} hue is ${Number.isFinite(gap) ? `${gap.toFixed(0)}°` : 'NaN'} from ${signal}, needs ${min}°`);
      if (Number.isFinite(gap) && (!closest || gap - min < closest.gap - closest.min)) closest = { label, key, signal, gap, min };
    }
  }
};

checkPalette('tokens/light.json', light);
checkPalette('tokens/dark.json', dark);
const baseChecked = checked;
for (const s of surfaces) {
  for (const a of accents) {
    for (const mode of MODES) {
      const merged = { ...s.values[mode], ...a.values[mode], ...lockedByMode[mode] };
      checkPalette(`${s.id}+${a.id} ${mode}`, merged);
    }
  }
}

/* ---------- Apple Asset Generation ---------- */
const out = new Map();
const write = (path, text) => out.set(path, text);
const srgb = hex => {
  const [red, green, blue] = [1, 3, 5].map(i => `0x${hex.slice(i, i + 2).toUpperCase()}`);
  return { color: { 'color-space': 'srgb', components: { alpha: hex.length > 7 ? (parseInt(hex.slice(7, 9), 16) / 255).toFixed(3) : '1.000', blue, green, red } }, idiom: 'universal' };
};
const DARK = { appearance: 'luminosity', value: 'dark' }, HIGH = { appearance: 'contrast', value: 'high' };
const colorset = v => `${JSON.stringify({
  colors: [
    srgb(v.light), { appearances: [DARK], ...srgb(v.dark) },
    ...(v['light-hc'] ? [{ appearances: [HIGH], ...srgb(v['light-hc']) }, { appearances: [DARK, HIGH], ...srgb(v['dark-hc']) }] : []),
  ],
  info: { author: 'xcode', version: 1 },
}, null, 2)}\n`;
const FOLDER = `${JSON.stringify({ info: { author: 'xcode', version: 1 } }, null, 2)}\n`;

const ROOT_COLORS = {
  AccentColor: 'jade-fill',
  Cinnabar: 'cinnabar',
  CinnabarFill: 'cinnabar-fill',
  CinnabarSoft: 'cinnabar-soft',
  OnCinnabar: 'on-cinnabar',
  Amber: 'amber',
  AmberSoft: 'amber-soft',
  Overlap: 'overlap',
  ChartBlue: 'chart-blue',
  ChartViolet: 'chart-violet',
  ChartSage: 'chart-sage',
  ChartSlate: 'chart-slate',
};

const swiftString = s => JSON.stringify(s);
const swiftCase = key => { const p = pascal(key); return p[0].toLowerCase() + p.slice(1); };
const surfaceNameResource = s => `LocalizedStringResource(${swiftString(`surface.${s.id}`)}, defaultValue: ${swiftString(s.name)}, bundle: .atURL(Bundle.module.bundleURL), comment: ${swiftString(`Surface name. English: ${s.nameEn}. ${s.description}`)})`;
const accentNameResource = a => `LocalizedStringResource(${swiftString(`accent.${a.id}`)}, defaultValue: ${swiftString(a.name)}, bundle: .atURL(Bundle.module.bundleURL), comment: ${swiftString(`Model accent name. English: ${a.nameEn}. ${a.description}`)})`;

const themeCatalogSwift = `// Generated by tools/tokens.mjs from tokens/surfaces/*.json and tokens/accents/*.json. Do not edit.
// Prefs store surfaceID and accentID separately. Asset Catalog holds Surfaces/ and Accents/.

/// Whether content-layer backgrounds use macOS native system chrome (\`system\`) or custom reading paper (\`theme\`).
public enum ThemeSurfaces: String, Sendable {
    case theme, system
}

/// Colors owned by the 3 surface tiers (Native / Xuan Paper / Lab).
public enum SurfaceRole: String, CaseIterable, Sendable {
${SURFACE_KEYS.map(k => `    case ${swiftCase(k)} = ${swiftString(pascal(k))}`).join('\n')}
}

/// Colors owned by the 4 model accents (Celadon / Indigo / Wisteria / Cerulean).
/// \`jade\` is foreground text/icon accent; \`jadeFill\` is deep saturated solid button fill paired with white \`onJade\`.
public enum AccentRole: String, CaseIterable, Sendable {
${ACCENT_KEYS.map(k => `    case ${swiftCase(k)} = ${swiftString(pascal(k))}`).join('\n')}
}

public struct SurfaceTheme: Identifiable, Hashable, Sendable {
    public let id: String
    public let order: Int
    public let surfaces: ThemeSurfaces
    let assetPrefix: String

    public func assetName(_ role: SurfaceRole) -> String { "Surface" + assetPrefix + role.rawValue }
}

public struct ModelAccent: Identifiable, Hashable, Sendable {
    public let id: String
    public let order: Int
    let assetPrefix: String

    public func assetName(_ role: AccentRole) -> String { "Accent" + assetPrefix + role.rawValue }
}

public enum SurfaceCatalog {
    public static let defaultID = ${swiftString(DEFAULT_SURFACE)}

    public static let all: [SurfaceTheme] = [
${surfaces.map(s => `        SurfaceTheme(id: ${swiftString(s.id)}, order: ${s.order}, surfaces: .${s.surfaces}, assetPrefix: ${swiftString(s.prefix)}),`).join('\n')}
    ]

    static let fallback = SurfaceTheme(id: ${swiftString(DEFAULT_SURFACE)}, order: ${defaultSurface?.order ?? 1}, surfaces: .${defaultSurface?.surfaces ?? 'system'}, assetPrefix: ${swiftString(pascal(DEFAULT_SURFACE))})

    public static func resolve(_ id: String?) -> SurfaceTheme {
        all.first { $0.id == id } ?? fallback
    }
}

public enum ModelAccentCatalog {
    public static let defaultID = ${swiftString(DEFAULT_ACCENT)}

    public static let all: [ModelAccent] = [
${accents.map(a => `        ModelAccent(id: ${swiftString(a.id)}, order: ${a.order}, assetPrefix: ${swiftString(a.prefix)}),`).join('\n')}
    ]

    static let fallback = ModelAccent(id: ${swiftString(DEFAULT_ACCENT)}, order: ${defaultAccent?.order ?? 1}, assetPrefix: ${swiftString(pascal(DEFAULT_ACCENT))})

    public static func resolve(_ id: String?) -> ModelAccent {
        all.first { $0.id == id } ?? fallback
    }
}

/// Legacy compatibility bridge from older coupled 6-theme IDs (e.g. \`celadon\`, \`wisteria\`, \`lab\`).
public enum ThemeCatalog {
    public static let defaultID = ${swiftString(DEFAULT_SURFACE)}

    public static func migrateLegacyThemeID(_ legacyID: String?) -> (surfaceID: String, accentID: String) {
        switch legacyID {
        case "xuan": return ("xuan", "indigo")
        case "lab": return ("lab", "cerulean")
        case "indigo": return ("plain", "indigo")
        case "wisteria": return ("plain", "wisteria")
        case "celadon": return ("plain", "celadon")
        case "plain": return ("plain", "celadon")
        default: return (SurfaceCatalog.defaultID, ModelAccentCatalog.defaultID)
        }
    }
}
`;

const otherSurfaces = surfaces.filter(s => s !== defaultSurface);
const otherAccents = accents.filter(a => a !== defaultAccent);

const themeNamesSwift = `// Generated by tools/tokens.mjs from tokens/surfaces/*.json and tokens/accents/*.json. Do not edit.
import Foundation

extension SurfaceTheme {
    public var name: LocalizedStringResource {
        switch id {
${otherSurfaces.map(s => `        case ${swiftString(s.id)}: ${surfaceNameResource(s)}`).join('\n')}
        default: ${defaultSurface ? surfaceNameResource(defaultSurface) : 'LocalizedStringResource(stringLiteral: id)'}
        }
    }
}

extension ModelAccent {
    public var name: LocalizedStringResource {
        switch id {
${otherAccents.map(a => `        case ${swiftString(a.id)}: ${accentNameResource(a)}`).join('\n')}
        default: ${defaultAccent ? accentNameResource(defaultAccent) : 'LocalizedStringResource(stringLiteral: id)'}
        }
    }
}
`;

const DEFAULT_LAYOUT = {
  uiAssetsDir: 'Packages/MiniCPMDesign/Sources/MiniCPMDesign/Resources/Colors.xcassets/',
  macAssetsDir: 'App/MiniCPM/Resources/Assets.xcassets/',
  themeCatalogSwift: 'Packages/MiniCPMDesign/Sources/MiniCPMDesign/Theme/ThemeCatalog.generated.swift',
  themeNamesSwift: 'Packages/MiniCPMDesign/Sources/MiniCPMDesign/Theme/ThemeNames.generated.swift',
};
const manifestPath = exportMacOSDir ? resolve(exportMacOSDir, 'token-export.json') : null;
const layout = manifestPath && existsSync(manifestPath)
  ? { ...DEFAULT_LAYOUT, ...JSON.parse(readFileSync(manifestPath, 'utf8')) }
  : DEFAULT_LAYOUT;
const UI_ASSETS = layout.uiAssetsDir.replace(/\/?$/, '/');
const MAC_ASSETS = layout.macAssetsDir.replace(/\/?$/, '/');

const names = new Set();
for (const [name, key] of Object.entries(ROOT_COLORS)) {
  names.add(name);
  const hc = ACCENT_KEYS.includes(key) && defaultAccent
    ? { 'light-hc': defaultAccent.values['light-hc'][key], 'dark-hc': defaultAccent.values['dark-hc'][key] }
    : {};
  const text = colorset({ light: light[key], dark: dark[key], ...hc });
  write(`${UI_ASSETS}${name}.colorset/Contents.json`, text);
  if (name === 'AccentColor') write(`${MAC_ASSETS}${name}.colorset/Contents.json`, text);
}

write(`${UI_ASSETS}Contents.json`, FOLDER);
write(`${MAC_ASSETS}Contents.json`, FOLDER);
write(`${UI_ASSETS}Surfaces/Contents.json`, FOLDER);
write(`${UI_ASSETS}Accents/Contents.json`, FOLDER);

for (const s of surfaces) {
  write(`${UI_ASSETS}Surfaces/${s.prefix}/Contents.json`, FOLDER);
  for (const key of SURFACE_KEYS) {
    const name = 'Surface' + s.prefix + pascal(key);
    if (names.has(name)) errors.push(`tokens/surfaces/${s.id}.json: duplicate asset name ${name}`);
    names.add(name);
    write(`${UI_ASSETS}Surfaces/${s.prefix}/${name}.colorset/Contents.json`, colorset(Object.fromEntries(MODES.map(m => [m, s.values[m][key]]))));
  }
}

for (const a of accents) {
  write(`${UI_ASSETS}Accents/${a.prefix}/Contents.json`, FOLDER);
  for (const key of ACCENT_KEYS) {
    const name = 'Accent' + a.prefix + pascal(key);
    if (names.has(name)) errors.push(`tokens/accents/${a.id}.json: duplicate asset name ${name}`);
    names.add(name);
    write(`${UI_ASSETS}Accents/${a.prefix}/${name}.colorset/Contents.json`, colorset(Object.fromEntries(MODES.map(m => [m, a.values[m][key]]))));
  }
}

write(layout.themeCatalogSwift, themeCatalogSwift);
write(layout.themeNamesSwift, themeNamesSwift);

if (errors.length) {
  for (const e of errors) console.log(`FAIL ${e}`);
  console.log(`${errors.length} problems. Nothing written.`);
  process.exit(1);
}

console.log(`contrast: ${checked} pairs pass (default ${baseChecked}, then ${surfaces.length} surfaces × ${accents.length} accents × ${MODES.length} modes)`);
if (closest) console.log(`hue: closest model/chart color is ${closest.label} ${closest.key}, ${closest.gap.toFixed(0)}° from ${closest.signal} (needs ${closest.min}°)`);

if (exportMacOSDir) {
  const destRoot = pathToFileURL(resolve(exportMacOSDir) + '/');
  rmSync(new URL(`${UI_ASSETS}Themes/`, destRoot), { recursive: true, force: true });
  rmSync(new URL(`${UI_ASSETS}Surfaces/`, destRoot), { recursive: true, force: true });
  rmSync(new URL(`${UI_ASSETS}Accents/`, destRoot), { recursive: true, force: true });
  for (const stale of ['JadeSoft', 'JadeWave', 'OnJade', 'YouWave', 'UserBubble']) {
    rmSync(new URL(`${UI_ASSETS}${stale}.colorset/`, destRoot), { recursive: true, force: true });
  }
  for (const [path, text] of out) {
    const url = new URL(path, destRoot);
    mkdirSync(new URL('.', url), { recursive: true });
    writeFileSync(url, text);
  }
  console.log(`exported ${Object.keys(ROOT_COLORS).length} root, ${surfaces.length * SURFACE_KEYS.length} surface, and ${accents.length * ACCENT_KEYS.length} accent colorsets + 2 Swift files to ${resolve(exportMacOSDir)}`);
} else {
  console.log(`check only: ${surfaces.length} surfaces × ${accents.length} accents validated cleanly (pass --export-macos <dir> to export)`);
}
