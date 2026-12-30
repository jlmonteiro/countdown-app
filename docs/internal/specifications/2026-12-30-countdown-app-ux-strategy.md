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
| Window | Resizable with one layout; default 960×640; a ~720-wide frame is designed only to confirm nothing breaks; no compact layout |
| Typography | Built-in font slots only: `Display` (hero numeral, titles), `Numeric` with tabular figures (counts), `Ui` (everything else). Stand-in fonts are used in FigCraft and the slot mapping is recorded in the token table |
| Color | Semantic roles mapped to `ui`'s ink tokens (quiet, faint, accent, link, ok, warn, danger), not arbitrary hex values |
| Hero interaction | Small spotlight cards show a pointer cursor and a subtle hover highlight (`Style.hover_bg`); no permanent marker on the pinned card, because the hero position already indicates it |
| Keyboard focus | `ui` defaults |

## 5. Build constraint

Designs may use only what `ui.Style` can express: padding, background, border, color, font, radius, opacity (plus the documented overlay options). No gradients or shadows unless first verified in `ui`. Every token in FigCraft maps one-to-one onto a Blood token or `ui.Style` field.

## 6. Verified and unverified

**Verified (from the installed toolchain and package sources):**
- `ui` exposes semantic ink color tokens and `FontSlot` values `Ui`, `Display`, `Mono`, `Numeric`, `Serif`, `App(n)`, plus a tabular-numbers text flag.
- `ui.app.run` opens a dark standard window; `WindowSpec.standard(w, h)` sets the initial size.
- `Style.hover_bg` is documented.
- Custom fonts are registered through `FontSpec` / `Runner.set_fonts` (multi-window `Runner` API); not used in v1.

**Unverified (to confirm during implementation):**
- Whether a minimum window size can be enforced (no field seen).
- Which typefaces the built-in slots resolve to, and how the `Numeric` face looks at hero size.
- Whether `ui` can draw gradients or shadows.
- Whether a light theme works (not needed: dark only).

## 7. Decisions log

| Decision | Rationale |
|---|---|
| Tokens plus three screens, not the full state set | Enough to build from; avoids polishing states that may change after seeing real rendering |
| Dark only | `ui.app.run` is dark by default; a light theme is unverified and doubles design work |
| One resizable layout | Right size of flexibility for a desktop utility; avoids a second layout |
| Built-in font slots | The `Numeric` slot fits a number-first design; no bundled fonts or licensing; custom fonts can be added later |
| Per-countdown colors rejected | Would add a color field to the approved data model and risk a busy dashboard |
