# FigCraft field notes

Running log of what works, what surprises, and which commands mattered. Purpose: once the dashboard design is done, distill this into a project skill (`.agents/skills/`), grounded in real use instead of the tool descriptions.

Format: date, what happened, what to do next time. Mark each entry **verified** (observed) or **unverified** (assumed from docs).

## Setup

- 2026-12-30 **verified:** the MCP server starts from the committed `.mcp.json` with relative `--automation-read-root` / `--automation-write-root` set to `docs/design`, when run from the repo root. Running from another directory is unverified.
- 2026-12-30 **verified:** a sample file was created at `docs/design/figcraft/sample.figcraft` and a PNG exported to `docs/design/png/countdown-home.png`.
- 2026-12-30 **from docs:** the server exposes 27 tools and 8 prompts, and the backend runs headless (no window).

## Open questions

- Do FigCraft variables map cleanly to the Blood `ui` ink tokens, or do we need a naming convention?
- Does `design.configure` / `design.assert` give a useful gate for our token set?
- Which `.figcraft` / PNG files should be committed, and should exports be regenerated or stored?

## Log

- 2026-12-30 **verified:** `sample.figcraft` is a 390x844 mobile frame, wrong shape for this app. Tokens live in a new `tokens.figcraft`; screens will be separate files or pages.
- 2026-12-30 **verified:** `file.new` then `batch` of `variable.createCollection` + `variable.create` built 4 collections and 28 variables in one undo step. `variable.create` takes the collection by *name*. `variable.list` returns colors as 0..1 floats, not hex. `save_file` with a path inside `docs/design/` works for a new document.
- 2026-12-30 **verified (from the toolchain's `pkg.sig`, signatures only, not behavior):** `ui.tokens.Ink` is `Title, Text, Quiet, Faint, Accent, Link, Ok, Warn, Danger, Code`. `ui.Theme` has only 7 colors (bg, surface, border, text, muted, subtle, accent). `ui.Style` has `gradient`, `shadow_blur/dy/alpha`, `hover_color`, `hover_border`, `squircle`, `frost`/`glass`. This contradicts the UX spec's "unverified: gradients or shadows"; they exist as fields but whether they render is still unverified. `~/.blood/.../guide/ui.md` says there is no `hover_color`/`hover_border`, which conflicts with the signatures.
- 2026-12-30 **verified (package source):** `blood pkg add ui` needs `--allow-ffi --allow-callback blood_ui_live_relayout_cb`; it then fetches sources to `~/.cache/blood/v1/pkgs/<hash>/`. Reading those sources beats grepping `pkg.sig`, which has signatures only. Real palettes live in `ui.tokens` `theme.blood` (`DARK_TONES`, `DARK_INKS`) and `ui` `view.blood` (`Theme.dark()`).
- 2026-12-30 **verified:** there are TWO dark palettes. `ui.Theme.dark()` (native window; Tailwind-zinc-like: bg `#111113`, surface `#18181b`, border `#27272a`, text `#f4f4f5`, muted `#a1a1aa`, subtle `#71717a`, accent `#dc2626`) and `ui.tokens` `Ink`/`Tone` tables (bluish neutral; Text `#dee2e7`, Quiet `#9a9fa6`, Faint `#73787f`, Accent `#e8605b`, Link `#93baed`, Ok `#7ccd8e`, Warn `#e0ae57`, Danger `#fb9890`). `ui.kit` status colors use the Ink table for Ok/Warn/Danger.
- 2026-12-30 **verified:** `Ink.Title` is `Text` drawn bold, not a color. The accent is red, not blue, so my first stand-in palette was wrong; replaced. Danger (`#fb9890`) is a pale red close to the accent hue.
- 2026-12-30 **UNVERIFIED:** which palette `Style.color`/`Style.bg` ink tokens resolve to in the native window. The `Color` collection uses `ui.Theme.dark()` for surface/text/muted/subtle/accent and the Ink table for link/ok/warn/danger. `surface/hover` (`#212125`) is derived, not a ui token.
- 2026-12-30 **still UNVERIFIED:** whether `gradient` / `shadow_*` actually render, and what the font slots resolve to. Needs a window spike.
