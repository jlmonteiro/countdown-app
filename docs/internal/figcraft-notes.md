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
- 2026-12-30 **verified (package source):** native `ui.Style.font` is `ui.Font { face: u8, size_pt, tabular_digits, letter_spacing, line_height, ... }`, with `Font.sized(pt, face)` and faces `FACE_REGULAR, MEDIUM, SEMIBOLD, BOLD, MONO, LIGHT, TABULAR_MONO` (+ `FACE_USER`+ for registered fonts). The spec's `Display`/`Numeric`/`Ui` come from `ui.tokens.FontSlot`, used by `ui.tokens.TextStyle` (rich text), not by `Style.font`. So the "slot" language in the UX spec does not map directly onto native `Style`. Design type as size + face weight, with `tabular_digits` for numerals.
- 2026-12-30 **verified (package tests, not pixels):** `host_quick_wins_tests.blood` asserts gradient quads and drop-shadow quads are emitted for `Style.gradient` / `shadow_*`. Pixel check pending.
- 2026-12-30 **verified:** `ui.app.run` needs `Dep ui.app` (`blood pkg add ui.app --allow-ffi`) besides `ui`. Throwaway window spike builds to ~1.5 MB and opens (`/tmp/palette-spike`).
- 2026-12-30 **verified:** `screencapture -x` fails inside the agent sandbox ("could not create image from display"); with the sandbox disabled it works. A full-screen capture shows the IDE, not the spike window. To capture one window: list window ids with a small Swift `CGWindowListCopyWindowInfo` program (no PyObjC/PIL available), then `screencapture -x -l <id> out.png`. `sips -c H W --cropOffset Y X` crops for zooming.
- 2026-12-30 **verified (pixels):** `Style.gradient` renders (subtle top-to-bottom ramp) and `shadow_blur/dy/alpha` renders a visible drop shadow below the card, on a `#111113` window. Hover was not tested (needs a pointer).
- 2026-12-30 **verified (pixels):** `FACE_TABULAR_MONO` gives equal digit advance ("1111" ~ "8888" width) but looks monospaced (wide 1s). `Font { tabular_digits: true }` on `FACE_REGULAR` had NO visible effect: "1111" stayed narrower than "8888", same as plain Regular. Not root-caused (font support, flag semantics, or my usage). For a stable hero numeral, use `FACE_TABULAR_MONO` until proven otherwise.
- 2026-12-30 **verified (pixels):** the window's content extends under the title bar (traffic lights overlap the first row at 24pt top padding). Reserve ~40pt top inset in the layout.
- 2026-12-30 **observed, not a test:** `ui.Theme.dark()` text/muted/subtle and the Ink-table Text/Quiet/Faint swatches look close side by side. The spike painted its own `#111113` root background, so it did NOT show what the default window or default ink resolves to. That question (which palette `Style` ink tokens resolve to) stays open: next spike should draw text and a box with no explicit color/bg and read the pixels.
