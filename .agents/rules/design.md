# Design (FigCraft)

UI design for this project is done in FigCraft through its MCP server (declared in `.mcp.json`). The full rationale is in `docs/internal/specifications/2026-12-30-countdown-app-ux-strategy.md`; read it before designing.

## Constraints

- Designs must be buildable with Blood's `ui` package. Use only what `ui.Style` can express: padding, background, hover background, border, color, font, radius, opacity, gradient, drop shadow (both verified to render; use sparingly), plus the documented overlay options.
- Every token in FigCraft maps one-to-one onto a Blood token or `ui.Style` field. Do not invent tokens that have no Blood counterpart. The FigCraft variable descriptions name the source.
- Colors are semantic roles bound to the `Color` variables (real values from `ui.Theme.dark()` and the `ui.tokens` ink table), not arbitrary hex values. The accent is red; danger is a pale red, so never rely on color alone for errors.
- Type is a size plus a built-in face (`FACE_LIGHT`, `REGULAR`, `SEMIBOLD`, `TABULAR_MONO`, ...), bound to the `Type size` and `Type face` variables. Not the `Display`/`Numeric` slots. Use `TABULAR_MONO` for numerals that must not shift width. Stand-in fonts in FigCraft are fine.
- Dark theme only. Reserve a 40 pt top inset under the macOS title bar.
- Icons are Unicode text glyphs (★ ☆ ↻ ✓); verified to render on macOS in every face, unverified on Windows. Do not introduce an icon set.
- One resizable layout, default 960x640, verified down to 720 wide. Use flexible widths (fill) for cards and rows; a fixed 280 pt spotlight column; the hero numeral steps down by digit count via `size/hero`, `size/hero-3`, `size/hero-4`, `size/hero-5`. Do not design a compact layout.

## Files

- FigCraft may read and write only inside `docs/design/`. Any other path is refused.
- Design source goes in `docs/design/figcraft/`, exported PNGs in `docs/design/png/`.

## Workflow

- Build repeated UI once as a component and place copies as instances.
- Do not design error and edge states up front; design them when the build reaches them.
- FigCraft's `implement_design` prompt is generic and does not know Blood's `ui` primitives. Do not use it for code generation.
- Log anything surprising about FigCraft's behavior in `docs/internal/figcraft-notes.md` as you go.
- After saving `countdown.figcraft`, run `scripts/design-png.sh sync` and commit the PNGs with it. The `.githooks/pre-commit` hook runs `check` and blocks stale PNGs. A new exported frame needs a line in the script's `MANIFEST`.
