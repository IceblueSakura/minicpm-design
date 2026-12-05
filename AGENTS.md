# MiniCPM Design

Shared design specification, interactive single-file web prototype, design docs in Chinese, and design tokens for MiniCPM. The standalone macOS product repository (`../minicpm-macos`) has already split out after real-device visual confirmation; `apps/` stays here solely as an archived pre-split draft.

Project goal: demonstrate and advance OpenBMB's on-device inference (including LES and full-duplex Omni capabilities) through privacy-first everyday tasks, evaluating performance, research contribution, and maintainability rather than optimizing primarily for the fastest release.

Current stage and repository direction (converged 2026-12-05; see `docs/01-product.md#聚焦范围设计主导与多仓演进路线` and `docs/08-client-architecture.md`):
- **Design-led specification (`minicpm-design`, this repo):** Remains the shared authority for product semantics, interaction prototype (`index.html`), safety invariants (`I1–I10`, `L1–L5`), DTCG tokens (`tokens/`), confirmed real-device style renders (`docs/assets/style/`, 23 Retina renders), `backend/` research, and read-only `refs/`. **Design is driven by target product experience rather than constrained by any current engine snapshot.**
- **macOS desktop personal assistant (`../minicpm-macos`, split completed):** Focuses on **16 GiB+ MacBooks (with 32 GiB Apple M5 as the reference benchmark)**; iOS is developed independently by another team (Android, Windows, Linux, and Web remain paused references). Targets a calm three-surface desktop personal assistant — **non-activating Liquid Glass companion HUD (`NSPanel`) + persistent `MenuBarExtra` + main conversation `Window`** — supporting on-demand multi-model switching (`MiniCPM5` for text/scripting/long context, `MiniCPM-V` for vision/OCR/docs, `MiniCPM-o` for full-duplex voice & screen/camera) with explicit mid-thread switching (`⌘K` / header / inline pill) and one-step capability-gap guidance (never silently switching models or `RunPlace`).
- **Quiet main UI + on-demand telemetry + deferred API:** Keep the primary surface calm and quiet; disclose geek metrics progressively via a one-line inline readout plus two on-demand native `Swift Charts` telemetry views (**`⌘I` trailing Inspector** and planned **`⌥⌘P` Performance Monitor** with 16 GiB / 32 GiB Unified Memory Map). Pure on-device execution right now — API integration/UI is strictly deferred as a future fallback (`RunPlace` / `I1` / `I2` preserved only as core guardrails).
- **Multi-repo & App-feedback-driven engine loop:** 3 independent repos (`minicpm-design`, `minicpm-macos`, `omni-duplex`). **`omni-duplex` has stopped standalone parallel development** at its pre-integration baseline (`F0-2`, `F0-3`, `F1-1a`, `F1-1b` complete) and now evolves strictly in response to real `minicpm-macos` integration feedback. `minicpm-macos` pins `vendor/omni-duplex` as its single active Git submodule behind `OmniDuplexAdapter`, organizes Swift code into 4 local SwiftPM packages (`MiniCPMDesign`, `MiniCPMDuplexCore`, `MiniCPMMacMedia`, `MiniCPMDuplexUI`) + thin `MiniCPM.app`, and syncs validated tokens one-way from `minicpm-design`.

Copy is not final, and the web prototype plus macOS native renders are the UI test beds. Client installs during development use free signing on personal devices only; paid enrollment, TestFlight, and submission wait until the first release. See `docs/04-privacy.md`.

Read `README.md` first, then `docs/01-product.md` and `docs/03-state-spec.md`. Do not reverse established product rules or invariants without the user.

## Rules

- The prototype is a design artifact. It simulates behavior; do not add real backends, frameworks or build steps.
- Native platforms use system controls. The prototype defines structure, states, semantics and copy; its styling is final only for Web. Do not design simulated OS chrome.
- Keep features and settings unless the user removes them; trimming happens after team discussion.
- Primary users are technically curious people who want to see and tune on-device performance; people who only want a private task done must still succeed without touching a parameter. Disclose in layers (`docs/01-product.md` principle 2, `docs/02-structure.md#运行参数与测量`): a one-line measurement by default, run details one tap away, presets, then per-parameter controls. Main copy stays plain; technical names appear only as small secondary labels and hide with the "show technical info" switch.
- Privacy copy must stay true: when `isRemote()`, every on-device claim changes to name the destination.
- No paid features and no tracking. On-device inference is primary. The online fallback stays off until the user consents. Privacy, terms, and support URLs stay in one placeholder config until release. Mainland China is out of scope until the deferred regional requirements in `docs/04-privacy.md` are resolved.
- Scene ids (`life`, `work`, `game`, `community`) are stable; display names are separate.

## Working in the prototype

- The prototype is `index.html`, the only copy kept here. Use git history to roll back. Publishing to GitHub Pages is manual: run the `pages.yml` workflow on `main`; pushes alone do not publish.
- One DOM and one state serve both forms. `COMPACT_QUERY` in the script mirrors the CSS "Compact form" block; change them together.
- Color values live in `tokens/*.json`, themes in `tokens/themes/*.json` (rules in `docs/05-design-system.md#扩展接口`). Run `node tools/tokens.mjs`: it checks contrast and theme rules, and writes the `/* tokens:* */` blocks and `apps/` only when every check passes. Do not edit those blocks or the generated files (`*.colorset`, `Themes/`, `*.generated.swift`, `tokens.css`) by hand.
- Every state must open from a query parameter. When adding one, update the boot comment in `index.html` and `states.html`, and sync behavior/invariant changes to `docs/03-state-spec.md`.
- Check changes by rendering at 1440, 390 and 360 wide, in light and dark.

## Working in the clients

- `apps/macos` (SwiftUI, macOS 27), `apps/ios` (SwiftUI, iOS 27), `apps/Packages/` and paused `apps/web` are archived pre-split drafts left here for historical reference; active macOS product development lives exclusively in `../minicpm-macos` (`docs/08-client-architecture.md`). Do not add new macOS product features to `apps/macos`; use `tokens/*.json` + `node tools/tokens.mjs` + `../minicpm-macos/scripts/sync-tokens.sh` to propagate tokens one-way.
- `docs/` (`docs/03-state-spec.md` and `docs/09-live-session.md` for invariants; `docs/02-structure.md` and `docs/05-design-system.md` for Quiet Instrument telemetry & UI specs) and the prototype stay the canonical spec; behavior changes land in the design first or together.
- Hardware media I/O (`AVAudioEngine`/`VoiceProcessingIO` AEC, `L1` capture indicator truth, `L3` output-route pause, `ScreenCaptureKit`/camera capture, ordinary-session dual-track recording with `I9` undo/cleanup, and physical bypass on temporary chats `I5`) belongs exclusively to the App media layer. Local inference engines stay pure in-memory with zero default disk writes.
- Core rules live in a UI-free, engine-agnostic Swift layer (`MiniCPMDuplexCore` in the standalone macOS repo; `MiniCPMCore` in the pre-split draft), talking to concrete runtimes (such as `vendor/omni-duplex`) only through an outermost adapter and capability intersection (`model ∩ engine ∩ platform-verified`). Failures never switch the run location (`I2`).
- Native Apple builds run on macOS (`swift test` for pure-Swift packages and `xcodebuild analyze` for app targets). Do not maintain cross-platform `#if os(iOS)` code in the standalone macOS repo.

## Reference repos

- `refs/` holds upstream client implementations as read-only submodules (`refs/README.md`). Read them for structure, states and copy; never edit or commit inside them, and never treat their styling as final.

## Docs

Write docs in Simplified Chinese. Mark platform claims that need device testing with **[待实测]**.
