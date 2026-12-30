# Countdown App — UX Strategy

Status: approved · Date: 2026-12-30 · Companion to [2026-12-30-countdown-app-design.md](2026-12-30-countdown-app-design.md)

## 1. Purpose

Define how the UX is designed before implementation: the tool, the deliverables, the visual direction, and the constraints that keep the design buildable with Blood's `ui` package.

## 2. Tooling

- **Design tool:** FigCraft (native macOS app, Homebrew cask 0.21.0), driven from Claude Code through its MCP server (`figcraft-cli mcp`).
- **Registration:** declared in the committed `.mcp.json` (project scope), so every checkout gets it; each user approves it once on first launch. The server may read and write only inside `docs/design/`, given as relative paths (verified to work when the server runs from the repo root; running from elsewhere is unverified and would fail visibly because the folders must exist). The command path assumes the macOS install location.
- **Design files:** stored in `docs/design/` and versioned.
- **FigCraft ships no Claude skills.** Its MCP server exposes 27 tools and 8 prompts (`design_system`, `design_review`, `prototype_flow`, `implement_design`, `mobile_screen`, `landing_page`, `fix_comments`, `watch_comments`). There is no desktop-app prompt, so the dashboard is built with the tools directly. `implement_design` is generic and does not know Blood's `ui` primitives, so it is not used for code generation here.
- **Product-name caution:** a Figma plugin also named "figcraft" exists; it is unrelated.

## 3. Deliverables

1. **Design tokens:** colors, type scale, spacing, radius.
2. **Dashboard** (hero layout) at the default size and at a narrower frame.
3. **Create/edit modal.**
4. **Empty state.**

Error and edge states (validation messages, the 4-favorite limit, delete confirm, passed items, storage banner, "today") are designed when the build reaches them, not up front. Reason: some will change once rendering in `ui` is seen.

## 4. Decisions

| Area | Decision |
|---|---|
| Direction | Dark, number-first: the day-count numeral is the visual center; one accent color; restrained type scale; generous spacing |
| Window | Resizable with one layout; default 960×640; no compact layout. Checked at 720 wide (2026-12-30): works only with flexible widths. Hero, spotlight cards and list rows fill their space; the spotlight column is a fixed 280 pt; the hero numeral steps down by digit count (1-2 digits 144, 3 digits 128, 4 digits 88, 5+ digits 72). The as-built fixed-width layout clipped the cards and rows at 720. A hard minimum window width is unverified (no field seen in `ui`), so 720 is the design floor, not an enforced one |
| Typography | Native `ui.Style.font` is a size in pt plus a built-in face (`FACE_LIGHT`, `REGULAR`, `MEDIUM`, `SEMIBOLD`, `BOLD`, `MONO`, `TABULAR_MONO`); the `Display`/`Numeric`/`Ui` slots belong to the rich-text token system and are not used. Hero numeral: Light. Counts that change or align in lists: `TABULAR_MONO` (`tabular_digits` on Regular showed no effect in the spike). Titles: Semibold. Body and captions: Regular. Stand-in fonts are used in FigCraft; the face per role is recorded in the `Type face` variables |
| Color | Semantic roles with the real values from `ui`: surfaces, text, muted, subtle and accent from `ui.Theme.dark()`; link, ok, warn and danger from the `ui.tokens` ink table. The accent is red, not blue. Danger is a pale red close to the accent hue, so errors need an icon or text, not color alone. Which palette default ink resolves to is still unverified |
| Title bar | Content extends under the macOS title bar; reserve a 40 pt top inset |
| Hero interaction | Small spotlight cards show a pointer cursor and a subtle hover highlight (`Style.hover_bg`); no permanent marker on the pinned card, because the hero position already indicates it |
| Keyboard focus | `ui` defaults |

## 5. Build constraint

Designs may use only what `ui.Style` can express: padding, background, hover background, border, color, font, radius, opacity, gradient, drop shadow (`shadow_blur`, `shadow_dy`, `shadow_alpha`), plus the documented overlay options. Gradient and shadow were verified to render in a window spike (2026-12-30); use them sparingly in this flat dark design. Every token in FigCraft maps one-to-one onto a Blood token or `ui.Style` field.

## 6. Verified and unverified

**Verified (from the installed toolchain and package sources):**
- `ui` exposes two dark palettes: `ui.Theme.dark()` and the `ui.tokens` ink/tone tables (values in `docs/internal/figcraft-notes.md`).
- `ui.Style.font` takes a size and a `FACE_*` face; `FontSlot` (`Ui`, `Display`, `Mono`, `Numeric`, `Serif`, `App(n)`) is a separate rich-text token.
- `Style.gradient` and `shadow_*` render (window spike, pixels). `FACE_TABULAR_MONO` gives equal digit widths.
- `ui.app.run` opens a dark standard window; `WindowSpec.standard(w, h)` sets the initial size.
- `Style.hover_bg` is documented.
- Custom fonts are registered through `FontSpec` / `Runner.set_fonts` (multi-window `Runner` API); not used in v1.

**Unverified (to confirm during implementation):**
- Whether a minimum window size can be enforced (no field seen).
- Which typeface the built-in faces resolve to (they look like a neutral grotesque; not identified), and whether `tabular_digits` can work on a non-mono face.
- Which palette default `Style` ink resolves to, and hover behavior (not exercised).
- Whether a light theme works (not needed: dark only).

## 7. Decisions log

| Decision | Rationale |
|---|---|
| Tokens plus three screens, not the full state set | Enough to build from; avoids polishing states that may change after seeing real rendering |
| Dark only | `ui.app.run` is dark by default; a light theme is unverified and doubles design work |
| One resizable layout | Right size of flexibility for a desktop utility; avoids a second layout |
| Built-in faces (not slots) | Native `Style.font` exposes faces, not `Display`/`Numeric`; no bundled fonts or licensing; custom fonts can be added later. Corrected 2026-12-30 after reading the `ui` source |
| Per-countdown colors rejected (REVERSED 2026-12-30 for curated designs, see [designs spec](2026-12-30-countdown-app-designs.md)) | Would add a color field to the approved data model and risk a busy dashboard. Reversed: a single `design` id chosen from a curated, contrast-checked list addresses both concerns |
