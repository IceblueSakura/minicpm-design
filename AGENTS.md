# MiniCPM Design

Tree-structured v2.0 design specification, safety invariants (`I1–I12`, `L1–L5`), and DTCG design token authority for the MiniCPM personal AI assistant. Active macOS client engineering lives in `../minicpm-macos`; pure C++ native full-duplex and LES inference backends live in `../omni-duplex` and upstream `llama.cpp-omni`.

Project goal: prove and advance OpenBMB's on-device inference (native full-duplex `MiniCPM-o`, specialist `MiniCPM5` / `MiniCPM-V`, and LES flash expert streaming) through privacy-first everyday workflows, balancing real usability, technical rigor, and maintainability.

## Tree-Structured Documentation Layout

Documentation is organized into two global pillars plus per-platform subtrees (history is maintained solely in Git; do not add `archive/`, `backend/` legacy notes, or old snapshots to the repo):

- **Global Style (`docs/style/`):** Platform-agnostic visual language, color/OKLCH gates, 6 themes, dual-track waveform, quiet instrument chart principles (`design-system.md`), and plain-copy/i18n rules (`copy-i18n.md`).
- **Global Product (`docs/product/`):** Platform-agnostic product vision (`vision-and-principles.md`), object model & measurement layers (`information-architecture.md`), state machines & invariants `I1–I12` (`state-and-invariants.md`), privacy & tool guardrails (`privacy-and-compliance.md`), full-duplex live session & `L1–L5` (`live-session.md`), and Agent Loop / auto intent routing / `ContextHandoffEnvelope` contracts (`agent-routing-context.md`).
- **Per-Platform Specs (`docs/platforms/<platform>/{style,features}/`):** Currently maintains `docs/platforms/macos/` (`style/ui-spec.md`, `style/renders/` 23 real-device Retina baselines, `features/desktop-surfaces.md`, `features/system-integration.md`, `features/architecture.md`). Add future platforms symmetrically under `docs/platforms/<platform>/`.

Read `README.md`, `docs/README.md`, `docs/product/state-and-invariants.md`, and `docs/product/agent-routing-context.md` before changing specifications. Keep one authoritative owner per concept and cross-link instead of duplicating rules across global and platform layers.

## Converged v2.0 Product & Architecture Rules (2026-12-07)

Do not reverse established product rules or invariants without explicit user confirmation:

- **macOS Primary Distribution:** Targets **macOS 27+ (Apple Silicon; 16 GiB+ mainstream, 32 GiB M5 reference)** via **Developer ID signed & notarized standalone DMG (non-sandboxed)** to support `AXUIElement`, authorized local file access, global dual hotkeys, `ScreenCaptureKit`, `NSMetadataQuery` (authorized directory metadata search), `CoreSpotlight` (strictly app-private self-session donation only), `PhotoKit`, and CloudKit private sync (requiring paid Developer ID + `Contents/embedded.provisionprofile`, `[待实测]`).
- **Hybrid Collaborative Assistant:** Everyday text/code/document tasks route to specialists (`MiniCPM5` / `MiniCPM-V`), while voice and screen discussion enters native full-duplex (`MiniCPM-o`) inside one conversation across three macOS surfaces (**non-activating Liquid Glass/material companion HUD `NSPanel` with no anthropomorphic pet + `MenuBarExtra` + main `Window`**) and two on-demand `Swift Charts` panels (`⌘I` / `⌥⌘P`).
- **Separated Hotkeys & Scoped Agent Loop (`I11`):** Keep **clean summon** (zero capture) separate from **contextual summon** (ephemeral local memory preview chips; preview/send/persist separated). Tier 1 local read-only tools auto-run ONLY within `(explicitly attached/selected sources for this turn ∪ user-authorized directory allowlist)` with code-enforced step/byte/timeout budgets, filtering password clipboard markers (`ConcealedType`/`TransientType`) and secure-input/locked/blacklisted windows. Out-of-scope reads and all Tier 2 side-effect actions require explicit confirmation.
- **Transparent Auto Intent Routing & Protected Live Sessions (`I12` / `L4`):** Non-live turns support transparent auto intent routing with `⌘K`/HUD manual override and model locking; active live sessions NEVER destructively hard-switch (`L4`) — routers only show a non-blocking turn-boundary handoff suggestion; upon confirmation, stop capture/playback, drain via `I4`, end the live segment, and hand off via `ContextHandoffEnvelope`. Returning to voice starts a fresh user-initiated live session after checking `L2`/`L3`. Never silently switch `RunPlace` (`local` vs `remote`, `I2`).
- **Minimal First-Version Memory & Black-Box Scheduling Contract:** Use a bounded hot-memory sliding window + on-demand Tier 0 current-conversation readback tools (`session.search_history` / `session.read_turns`) + explicit undoable global memory tools (`memory.read` / `memory.save`). Do NOT assume always-resident extra 2B summarizer/embedding models, cross-session auto vector recall, or idle system audio lookback buffers in v2.0. Full-duplex VAD silence gating remains `[待定 / 待实测]`. Keep engine scheduling a pure black-box contract over zero-HTTP native C++ backends without hardcoding resident model counts, Helper process topology, warmup internals, or router algorithms; keep macro scheduling distinct from micro intra-MoE LES (`preadv` hidden-state lookahead expert streaming).

## Rules & Tooling

- **Privacy & Honesty:** Privacy statements must match reality (`I1`). Never fabricate metrics or pad missing telemetry with `0`. Keep primary user copy jargon-free (`Agent`, `Tool`, `KV`, `LES`, `token`, etc. belong only in technical sublabels hidden when "show technical info" is off).
- **No paid features, no tracking, pure on-device primary:** Online fallback (`place = remote`) stays strictly as `I1`/`I2` rules with no UI/network implementation in this stage.
- **Safety Invariants:** Maintain `I1–I12` (`docs/product/state-and-invariants.md`) and `L1–L5` (`docs/product/live-session.md`) consistently. Hardware media I/O (`MiniCPMMacMedia`) owns `L1`/`L3`/AEC/dual-track recording (`I9`)/temporary bypass (`I5`); inference engines stay pure in-memory with zero default disk writes.
- **Design Tokens:** Edit colors in `tokens/*.json` and themes in `tokens/themes/*.json`. Validate via `node tools/tokens.mjs` and export one-way to `../minicpm-macos` via `node tools/tokens.mjs --export-macos ../minicpm-macos` (or `bash scripts/sync-tokens.sh ../minicpm-design` in `../minicpm-macos`).
- **Upstream References:** `refs/` holds read-only submodules (`refs/README.md`); never edit or commit inside `refs/`.
- **Docs Language:** Write design docs in Simplified Chinese. Mark device-dependent or experimental claims with **[待实测]** (or **[待定 / 待实测]**).
