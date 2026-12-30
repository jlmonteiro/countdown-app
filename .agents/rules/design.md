# Design (FigCraft)

UI design for this project is done in FigCraft through its MCP server (declared in `.mcp.json`). The full rationale is in `docs/internal/specifications/2026-12-30-countdown-app-ux-strategy.md`; read it before designing.

## Constraints

- Designs must be buildable with Blood's `ui` package. Use only what `ui.Style` can express: padding, background, border, color, font, radius, opacity (plus the documented overlay options). No gradients or shadows unless first verified in `ui`.
- Every token in FigCraft maps one-to-one onto a Blood token or `ui.Style` field. Do not invent tokens that have no Blood counterpart.
- Colors are semantic roles mapped to `ui` ink tokens (quiet, faint, accent, link, ok, warn, danger), not arbitrary hex values.
- Fonts are the built-in slots only: `Display`, `Numeric` (tabular figures), `Ui`. Stand-in fonts in FigCraft are fine; record the slot mapping in the token table.
- Dark theme only.
- One resizable layout, default 960x640. Do not design a compact layout.

## Files

- FigCraft may read and write only inside `docs/design/`. Any other path is refused.
- Design source goes in `docs/design/figcraft/`, exported PNGs in `docs/design/png/`.

## Workflow

- Build repeated UI once as a component and place copies as instances.
- Do not design error and edge states up front; design them when the build reaches them.
- FigCraft's `implement_design` prompt is generic and does not know Blood's `ui` primitives. Do not use it for code generation.
- Log anything surprising about FigCraft's behavior in `docs/internal/figcraft-notes.md` as you go.
