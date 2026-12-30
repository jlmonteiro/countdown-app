# `app`: Shell, Storage, Dashboard, Form and Polish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. In Antigravity: work the tasks strictly in order, one commit per task, and stop at every **Human checkpoint**.

**Goal:** Turn the `app` placeholder into the working macOS countdown app: storage, hero dashboard with curated designs, create/edit/delete modal, favorites, hero pinning, live clock, share codes, empty state and error banner.

**Architecture:** Elm-style loop on `ui.Window.run_with`. All behaviour lives in a pure `reduce(mut State, Msg) -> Effect` that calls `core`; the shell (`main.blood`) performs the returned `Effect` (save to disk, clipboard, schedule tick). So everything except the window itself is testable headless. Skeleton first (Tasks 0-1), then spec build-order steps 5-9.

**Tech Stack:** Blood 0.0.28, `core` (workspace member, path dep), `ui` + `ui.app` (`pkg/ui`), `std.sys.Fs`, `std.time`. Tests: `*_tests.blood` beside the code, `ui.FakeShell`, `ui.Window.headless(.Dark)`, `std.r#test.TempDir`, `provide { std.sys.MemFs }`.

**Spec:** read all four before starting: `docs/internal/specifications/2026-12-30-countdown-app-design.md` (§6, §7, §8, §9), `...-designs.md` (§5.3-§5.5, §6), `...-share-code-design.md` (§5, §6, §8), `...-ux-strategy.md` (§4, §5). Rules in `.agents/rules/design.md`. Mockups: `docs/design/png/` (`dashboard.png`, `dashboard-720.png`, `dashboard-720-timed.png`, `create-modal.png`, `create-modal-import-error.png`, `edit-modal.png`, `empty-state.png`, `hero-designs.png`).

**Out of scope (later):** photo designs (`horizon`), full-screen clock, celebration, share image, Windows work, tray, notifications, date/time picker widget.

## Global Constraints

- Toolchain: Blood 0.0.28. Checks before any completion claim and at the end of every task: `blood check`, `blood test`, `blood lint`, `blood build`. `blood fmt` is **not implemented** in 0.0.28; do not run it.
- Commits: Conventional Commits, imperative, at most 72 characters, scope `app`; **no** `Co-Authored-By` or session trailers.
- `core` is not modified by this plan except where a task says so. `app` calls `core`; it never re-implements a rule (title, favorites limit, occurrence, ranking, codec, share code).
- The run entry is `ui.Window.run_with` (window cloned into state), not `ui.app.run`, because the clipboard lives on `ui.Window`.
- Storage file: `~/Library/Application Support/countdown-app/countdowns.json`, resolved by one function in `app/platform.blood`. All OS-specific code lives in `platform`. Write via a same-directory atomic write; missing file → empty list; corrupt or unknown-version file → keep a copy as `countdowns.json.bak`, start empty, show a banner, **never overwrite silently**.
- A failed save keeps the in-memory change and shows a "Couldn't save" banner; user input is never lost.
- Messages: `OpenNew`, `OpenEdit(id)`, `FormChanged`, `Save`, `Cancel`, `Delete(id)` (with confirm), `ToggleFavorite(id)`, `PinHero(id)`, `Tick`, `CopyShareCode(id)`, `PasteShareCode`. Pin is session-only (empty at launch), never persisted.
- At most **4 favorites**; the error text is `core`'s `CoreError.message` ("Unfavorite one first"). Title at most **100 characters**. Dates `YYYY-MM-DD`, times `HH:MM` (plain text fields in v1).
- Design: dark theme only; default window **960x640**; design floor **720** wide, flexible widths (fill) for cards and rows; **fixed 280 pt spotlight column**; reserve a **40 pt top inset** under the macOS title bar. No compact layout.
- Hero numeral size by digit count: 1-2 digits **144**, 3 digits **128**, 4 digits **88**, 5+ digits (and the word "Today") **72**; tokens `size/hero`, `size/hero-3`, `size/hero-4`, `size/hero-5`. Numerals that must not shift width use `FACE_TABULAR_MONO`; hero numeral `FACE_LIGHT`, titles `SEMIBOLD`, body `REGULAR`.
- Colors are semantic roles from `ui.Theme.dark()` / `ui.tokens` (accent is red; danger is pale red, so errors always carry text, never color alone). Only the design table below has literal hex values. Icons are Unicode glyphs (★ ☆ ↻ ✓); no icon set.
- Designs (constants in `app`, `Design { id, name, from, to, scrim, scrim_top, ink, ink_quiet, chip }`); all use `ink #F4F4F5`, `ink_quiet #E4E4E7`, `chip #00000040`; gradients vertical, `from` at top:

  | id | name | from | to | scrim | scrim_top |
  |---|---|---|---|---|---|
  | `slate` (default) | Slate | `#1F2937` | `#3F4A5C` | `#00000033` | `#00000000` |
  | `dusk` | Dusk | `#2B1B4D` | `#8A3A7A` | `#0000004D` | `#00000000` |
  | `ember` | Ember | `#3D0F12` | `#C2452B` | `#00000059` | `#00000000` |

  An unknown well-formed design id renders as `slate` and is saved unchanged. Scrim = a top box over the upper 35% (`scrim_top` → 0) stacked with a bottom box over the lower 65% (0 → `scrim`).
- Tick: every second while a timed hero is visible, otherwise every minute. Hero narrower than **480 pt** replaces the h/m/s chip column with one line `08h 23m 41s` (`FACE_TABULAR_MONO`, `ink_quiet`) on the date row.
- FigCraft is read-only for this plan. Do not edit `docs/design/`. Log anything surprising in `docs/internal/figcraft-notes.md` only if it concerns FigCraft.

## Review Focus

1. **Bad file at startup:** empty file, `{}`, truncated JSON, `"version": 2`, more than 4 favorites, duplicate ids. Expect: app starts with an empty list, a banner, a `.bak` copy, and the original is never silently replaced (Task 2).
2. **Unwritable data directory** (save fails): change stays in memory, "Couldn't save" banner, app keeps working (Tasks 2, 5).
3. **Hostile form input:** blank or whitespace title, 100 vs 101 characters, `2027-02-30`, `2027-13-01`, `25:61`, time box checked with empty time, fifth favorite. Expect inline text errors, the form kept as typed, nothing saved (Task 4).
4. **Layout extremes:** 5+ digit day counts, a 100-character title, 0 / 1 / 4 / many countdowns, only passed one-offs, window at 720 wide (Task 3).
5. **Clipboard:** paste with empty clipboard, non-code text, `cd2:` code, truncated code; the form stays untouched and shows the `ShareError.message` (Task 5).

---

## File Structure

All new files are in `app/` (package `app`, namespace `app`). One responsibility each; each has a `*_tests.blood` beside it unless it is view-only (views are covered in `view_tests.blood`).

- `app/package.blood` — add deps `core` (exists), `ui`, `ui.app` per `blood guide ui` ("Window loop and tests" manifest line).
- `app/main.blood` — `main()`, window open, `run_with`, `draw`, `on` (performs `Effect`s). Thin; no rules.
- `app/state.blood` — `State`, `Modal`, `Form`, `FormErrors`, `Banner`, `Msg`, `Effect`.
- `app/reduce.blood` — `reduce` (pure).
- `app/platform.blood` — `data_dir()`, `now_local()`.
- `app/store.blood` — `load`, `save`.
- `app/designs.blood` — design table, `design_for(id)`.
- `app/theme.blood` — type sizes, `hero_size(digits)`, color roles, spacing.
- `app/view_dashboard.blood`, `app/view_modal.blood`, `app/view_common.blood` (banner, buttons).
- Tests: `reduce_tests.blood`, `store_tests.blood`, `designs_tests.blood`, `theme_tests.blood`, `view_tests.blood`, `platform_tests.blood`.
- `docs/internal/app-verification.md` — Task 0 results (created).

Adjust paths if `blood new` conventions differ, keeping one responsibility per file.

---

### Task 0: Verify the unknowns (throwaway spikes, results recorded)

**Files:**
- Create: `docs/internal/app-verification.md`
- Spike code in `/tmp/app-spikes/` only; nothing from it is committed.

**Interfaces:**
- Produces: a verified (or refuted) line, with the exact working call, for each item below. Later tasks cite these.

- [ ] **Step 1: ui dependency and `run_with`.** In a throwaway workspace copy `app`'s manifest plus the `ui` / `ui.app` `Dep` lines from `blood guide ui`. Open a window with `ui.Window.open` + `ui.Scene`, run `Window.run_with(scene, state, wait_ms, draw, on)` with `window.clone()` in state, and an `on` declared `needs { ui.WindowHost, std.sys.Fs }`. Record the exact signatures that compile and whether the window opens at 960x640 (`WindowSpec.standard`).
- [ ] **Step 2: Clipboard from a button.** In that spike add one button whose handler calls `clipboard_write("cd1:test")` and one that calls `clipboard_read()` into state. **Human checkpoint:** the user clicks both and confirms with `pbpaste`. If it fails, record the fallback from the share-code spec §8 (paste into a `TextField` with Cmd+V; show the code in a selectable field for Cmd+C) and say Task 5 must use it.
- [ ] **Step 3: Recurring tick.** Verify `ui.Cmds.after` re-armed from `on` on a `Tick` message fires every 1 s for at least 30 s, and that `run_with`'s `wait_ms` does not starve it. Record redraw cost (frame time) at 1 s. If it is unusable, record the focused-window fallback (designs spec §5.5).
- [ ] **Step 4: Local time.** Verify how to get "now" as `std.time.DateTime` (candidate: `std.time.local(Timestamp)` from `std.time.wall_ns()`; use `blood map --sig std.time` for the real conversion from `i64` ns to `Timestamp`). Record the working expression and that it returns the local wall clock.
- [ ] **Step 5: Files.** With `std.r#test.TempDir` verify: `std.sys.Fs.write_atomic` creates the file; `Fs.create_dir` creates `countdown-app` when missing (and what it does when it exists); reading a file back to `str`; whether the stdlib has a rename or copy for the `.bak` file (`std.os.rename_bytes` needs `std.os.Libc`; if no clean `Fs` call exists, record that `.bak` is written by `write_atomic` of the bytes just read). Verify the same calls under `provide { std.sys.MemFs }`. Verify `$HOME` is readable through `std.sys.Env`.
- [ ] **Step 6: Rendering.** Verify `ui.Gradient` accepts colors with alpha (scrims rely on it) and that `Style.overlay: true` blocks input to the layer behind. Note whether a minimum window size can be set.
- [ ] **Step 7: Write `docs/internal/app-verification.md`** (one section per step: verified/refuted, exact call, date) and commit: `git add docs/internal/app-verification.md && git commit -m "docs(app): record app spike results"`.

---

### Task 1: App skeleton on `run_with`

**Files:**
- Modify: `app/package.blood`, `app/main.blood`
- Create: `app/state.blood`, `app/reduce.blood`, `app/platform.blood`, `app/theme.blood`, `app/view_dashboard.blood`, `app/reduce_tests.blood`, `app/view_tests.blood`, `app/platform_tests.blood`

**Interfaces:**
- Consumes: Task 0 results (exact `run_with`, `now_local` call).
- Produces:
  - `pub struct State { items: Vec<core.Countdown>, pinned: Option<str>, modal: Modal, banner: Option<str>, now: std.time.DateTime, window: <ui window handle per Task 0> }` with `State.new(now) -> State`.
  - `pub enum Modal { Closed }` (extended in Task 4).
  - `pub enum Msg { Tick, DismissBanner }` and `pub enum Effect { None, Save, CopyText { text: str }, ReadClipboard }` (all later messages and effects are added by the task that needs them).
  - `pub fn reduce(mut s: State, move msg: Msg) -> Effect` (pure: no `needs`).
  - `pub fn data_dir() -> str needs { std.sys.Env }` and `pub fn now_local() -> std.time.DateTime needs { std.sys.Clock } fails { std.sys.IoError }` in `platform`.
  - `pub fn draw(s: State, mut v: ui.View<Msg>)` in `view_dashboard` (header: title "Countdowns" and a "+ New" button).

- [ ] **Step 1: Tests.** `reduce_tests.blood`: `test "tick is a no-op effect"` (`reduce(state, Msg.Tick) == Effect.None`); `test "dismiss banner clears it"` (state with `banner: Some("x")` → `None`). `platform_tests.blood`: `test "data_dir is under Application Support"` asserts the string ends with `/Library/Application Support/countdown-app` (use `provide` an `Env.Fixed` with `HOME=/Users/x`; expected `/Users/x/Library/Application Support/countdown-app`). `view_tests.blood`: `test "header shows title and New"` using `ui.FakeShell {}`, `ui.Window.headless(.Dark)`, `ui.OutlineText {}`; assert the outline contains `Countdowns` and `+ New`.
- [ ] **Step 2: Run** `blood test`. Expected: FAIL (items undefined).
- [ ] **Step 3: Implement** the Interfaces above. `main()` opens the window at 960x640 titled `Countdown`, builds `State.new(now_local()?)`, runs `run_with`. `on` sets `s.now = now_local()` before `reduce` and performs the returned `Effect` (all `None` for now). Reserve the 40 pt top inset in `draw`. Remove the old `greet` stub and its test.
- [ ] **Step 4: Run** `blood check`, `blood test`, `blood lint`, `blood build`. Expected: all pass.
- [ ] **Step 5: Human checkpoint.** Run `cd app && blood run`. Expected: a dark 960x640 window with the header, no crash. (Needs `~/.blood/bin` on PATH and `app/` as the working directory.)
- [ ] **Step 6: Commit** `feat(app): add app shell on run_with`.

---

### Task 2: Storage (build step 5)

**Files:**
- Create: `app/store.blood`, `app/store_tests.blood`
- Modify: `app/main.blood`, `app/reduce.blood`, `app/state.blood`

**Interfaces:**
- Consumes: `core.decode_file`, `core.encode_file`, `core.CodecError` (see `core/codec.blood`); `data_dir()` from Task 1; Task 0 file calls.
- Produces:
  - `pub struct Loaded { items: Vec<core.Countdown>, banner: Option<str> }`
  - `pub fn load(dir: str) -> Loaded needs { std.sys.Fs }` (never fails: every error becomes a banner).
  - `pub fn save(dir: str, items: [core.Countdown]) needs { std.sys.Fs } fails { std.sys.IoError }`.
  - Banner texts (constants): `"Couldn't read your countdowns. A copy was kept as countdowns.json.bak."` and `"Couldn't save your changes."`.
  - `Effect.Save` handling in `on`: calls `save(data_dir(), s.items)`; on failure sets `s.banner = Some("Couldn't save your changes.")`.

- [ ] **Step 1: Failing tests** in `store_tests.blood` (use `TempDir` or `MemFs` per Task 0): `test "round trip"` (save 3 countdowns incl. timed, yearly, design `dusk`; `load` returns equal items, banner `None`); `test "missing file loads empty"` (banner `None`); `test "creates the directory on first save"`; `test "corrupt file is kept as bak and not overwritten"` (write `{not json`; `load` → empty + banner; `countdowns.json.bak` equals the original bytes; `countdowns.json` still equals the original bytes); `test "unknown version is kept as bak"` (`"version": 2`); `test "empty file"`; `test "five favorites file is rejected like corrupt"`; `test "save into a missing parent fails with an error value"` (no trap).
- [ ] **Step 2: Run** `blood test store`. Expected: FAIL.
- [ ] **Step 3: Implement** `load` and `save`. File name `countdowns.json`, backup `countdowns.json.bak` (rule: the first bad file is copied; an existing `.bak` is replaced). Use the call Task 0 verified for atomic write and for the copy.
- [ ] **Step 4: Wire it.** `main()` calls `load(data_dir())` before opening the window and seeds `State` (items, banner). Add a `reduce` test `test "save effect is returned after a change"` later in Task 4; here only add `Effect.Save` handling in `on`. Add `test "save failure sets the banner"` in `reduce_tests.blood` against a helper `apply_save_result(mut s: State, ok: bool)` (pure) that `on` calls.
- [ ] **Step 5: Run** `blood test store`, then the four checks. Expected: pass.
- [ ] **Step 6: Commit** `feat(app): add storage with backup on bad files`.

---

### Task 3: Static dashboard from real core data (build step 6)

**Files:**
- Create: `app/designs.blood`, `app/designs_tests.blood`, `app/view_common.blood`, `app/theme_tests.blood`
- Modify: `app/theme.blood`, `app/view_dashboard.blood`, `app/view_tests.blood`

**Interfaces:**
- Consumes: `core.spotlight`, `core.others`, `core.hero`, `core.remaining`, `core.Remaining`, `core.next_occurrence`; `State` from Task 1.
- Produces:
  - `pub struct Design { id: str, name: str, from: ui.Color, to: ui.Color, scrim: ui.Color, scrim_top: ui.Color, ink: ui.Color, ink_quiet: ui.Color, chip: ui.Color }`; `pub const DESIGNS: [Design]` (the three above); `pub fn design_for(id: str) -> Design` (unknown → `slate`); `pub fn all_designs() -> [Design]`.
  - `pub fn hero_size(digits: u64) -> f32` in `theme` (144 / 128 / 88 / 72 per Global Constraints); `pub fn digits_of(days: u64) -> u64`.
  - Dashboard sections in `view_dashboard`: hero card, three spotlight cards (fixed 280 pt column), "All others" list, passed one-offs dimmed at the bottom, empty state, banner area (rendered from `s.banner`, dismissible via `Msg.DismissBanner`).

- [ ] **Step 1: Failing tests.** `designs_tests.blood`: `test "table matches the spec"` (three ids, names and every hex from Global Constraints); `test "unknown id falls back to slate"`. `theme_tests.blood`: `test "hero size steps by digits"` (`hero_size(1)==144`, `(2)==144`, `(3)==128`, `(4)==88`, `(5)==72`, `(7)==72`); `test "digits_of"` (0→1, 9→1, 10→2, 99999→5, 100000→6). `view_tests.blood` (headless outline text): `test "empty state when no countdowns"`; `test "one countdown shows hero only"`; `test "five countdowns show hero, three cards and one list row"`; `test "all-day hero shows days and no clock"`; `test "timed hero shows hrs min sec chips"`; `test "passed one-off sits last in the list"`; `test "100-character title does not panic"`; `test "banner renders its text and dismiss"`; `test "720 wide hides chips for a one-line clock"` (hero below 480 pt prints `08h 23m 41s` style text).
- [ ] **Step 2: Run** `blood test`. Expected: FAIL.
- [ ] **Step 3: Implement** tokens, designs and the dashboard. Follow the mockups in `docs/design/png/`; use only what `ui.Style` can express (padding, bg, hover_bg, border, color, font, radius, opacity, gradient, shadow). Hero: design gradient + two stacked scrim boxes, numeral left, title top-left, ★ ↻ markers top-right, date bottom-left; timed → three tabular-mono chips on the right. Spotlight cards: same design, no chips, pointer cursor and `hover_bg`; clicking sends `Msg.PinHero(id)` (reduce handles it in Task 6; here add the variant and a no-op arm). All widths `Fill` except the 280 pt column.
- [ ] **Step 4: Run** the four checks. Expected: pass.
- [ ] **Step 5: Human checkpoint.** `cd app && blood run` with a temporary hand-written `countdowns.json` in the data dir (3 timed, 2 all-day, 1 passed, one with `design: "ember"`). Compare with `docs/design/png/dashboard.png` and `dashboard-720.png` at 960 and 720 wide. Report any difference; do not "fix" the mockup.
- [ ] **Step 6: Commit** `feat(app): add hero dashboard with curated designs`.

---

### Task 4: Form state and logic (build step 7, part 1)

**Files:**
- Modify: `app/state.blood`, `app/reduce.blood`, `app/reduce_tests.blood`

**Interfaces:**
- Consumes: `core.add`, `core.update`, `core.remove`, `core.validate_draft`, `core.parse_hhmm`, `std.time.parse_date`, `core.CoreError.message`.
- Produces:
  - `pub enum Modal { Closed, Create { form: Form }, Edit { id: str, form: Form, confirm_delete: bool } }`
  - `pub struct Form { title: str, date: str, has_time: bool, time: str, yearly: bool, favorite: bool, design: str, errors: FormErrors, notice: Option<str> }`; `pub struct FormErrors { title: Option<str>, date: Option<str>, time: Option<str>, favorite: Option<str> }`.
  - New `Msg` variants: `OpenNew`, `OpenEdit { id: str }`, `FormChanged { field: Field, text: str }` (`Field` = `Title | Date | Time`), `SetHasTime { on: bool }`, `SetYearly { on: bool }`, `SetFavorite { on: bool }`, `PickDesign { id: str }`, `Save`, `Cancel`, `RequestDelete`, `ConfirmDelete`.
  - `pub fn new_id(items: [core.Countdown], clock_ns: i64) -> str` (unique; `"c"` + decimal ns, bumped until unused). `State` gains `clock_ns: i64`, set by `on` with `now_local`'s source.
  - `Save` returns `Effect.Save` on success and closes the modal; on any validation error returns `Effect.None`, keeps the modal and the typed text, and fills `errors` with `core`'s messages or `"Use YYYY-MM-DD"` / `"Use HH:MM"`.

- [ ] **Step 1: Failing tests** in `reduce_tests.blood`: `test "open new has defaults"` (design `slate`, `has_time` false, empty fields); `test "open edit fills the form from the countdown"`; `test "save creates and returns Effect.Save"`; `test "save trims the title"`; `test "empty and whitespace title is an inline error"`; `test "title of 100 chars saves, 101 errors"` (also a 100-character multibyte title); `test "bad dates keep the form"` (`2027-02-30`, `2027-13-01`, `abc`, empty); `test "has_time with empty or invalid time errors"` (`25:61`, ``); `test "all-day ignores the time text"`; `test "fifth favorite shows the core message and does not save"`; `test "edit saves via update"`; `test "cancel closes without saving"`; `test "delete needs confirm"` (`RequestDelete` sets `confirm_delete`, `ConfirmDelete` removes and returns `Effect.Save`); `test "new_id never collides"`; `test "unknown design id is kept on edit save"`.
- [ ] **Step 2: Run** `blood test reduce`. Expected: FAIL.
- [ ] **Step 3: Implement** the types and the `reduce` arms. Validation goes through `core` only; the date text is parsed with `std.time.parse_date`, the time with `core.parse_hhmm`.
- [ ] **Step 4: Run** `blood test reduce`, then the four checks. Expected: pass.
- [ ] **Step 5: Commit** `feat(app): add form state and save, delete logic`.

---

### Task 5: Modal view and share codes (build step 7, part 2)

**Files:**
- Create: `app/view_modal.blood`
- Modify: `app/view_dashboard.blood` (open modal from "+ New" and the row/card edit buttons), `app/state.blood`, `app/reduce.blood`, `app/main.blood`, `app/view_tests.blood`, `app/reduce_tests.blood`

**Interfaces:**
- Consumes: `Modal`, `Form`, `Msg` from Task 4; `core.encode_share`, `core.decode_share`, `core.ShareError.message`, `core.Draft`; Task 0 clipboard result.
- Produces:
  - `Msg` variants `CopyShareCode { id: str }`, `PasteShareCode`, `ClipboardText { text: str }` (delivered by `on` after `Effect.ReadClipboard`).
  - `Effect.CopyText { text }` and `Effect.ReadClipboard`, performed by `on` through the cloned window.
  - `Form.notice` is `Some("Copied")` after a copy (text, not color alone); `Form.errors`-style import message stored in `Form.notice` as the `ShareError.message` on failure.
  - `pub fn modal(s: State, mut v: ui.View<Msg>)` in `view_modal`: overlay that blocks the dashboard; fields Title, Design (row of tiles, one per `all_designs()`, selected tile has a 2 pt accent border, name shown), Date, "set a time" toggle revealing Time, "repeats every year", "favorite"; inline errors under each field; buttons Save, Cancel, Delete (edit only, two-step confirm), "Copy share code" (edit only), "Paste share code" (create only). Follow `create-modal.png`, `create-modal-import-error.png`, `edit-modal.png`.

- [ ] **Step 1: Failing tests.** `reduce_tests.blood`: `test "paste fills the form from a valid code"` (title, date, time, yearly, design set; `favorite` false); `test "paste of an invalid code leaves the form untouched and sets the message"` for `""` ("Clipboard is empty"), `"hello"`, `"cd2:abc"`, a truncated valid code, `cd1:` + junk, a code over 1024 characters; `test "copy returns Effect.CopyText with a cd1: code and sets Copied"`; `test "copy round trips through paste"`. `view_tests.blood`: `test "modal shows one tile per design with names"`; `test "time field hidden until the toggle"`; `test "errors render as text under their field"`; `test "delete asks for confirmation"`; `test "edit modal has copy, create modal has paste"`.
- [ ] **Step 2: Run** `blood test`. Expected: FAIL.
- [ ] **Step 3: Implement** the view and the reduce arms. In `main.blood`, `on` performs `CopyText` with `clipboard_write` and `ReadClipboard` with `clipboard_read`, then re-enters `reduce` with `ClipboardText`. If Task 0 refuted the button clipboard, use its recorded fallback instead and say so in the commit body.
- [ ] **Step 4: Run** the four checks. Expected: pass.
- [ ] **Step 5: Human checkpoint.** Run the app: create, edit, delete a countdown; copy a share code, then paste it into a new countdown; paste garbage and see the inline message; confirm the data file on disk changes after each save and survives a restart.
- [ ] **Step 6: Commit** `feat(app): add create, edit, delete form with share codes`.

---

### Task 6: Favorites, hero pinning, minute and second tick (build step 8)

**Files:**
- Modify: `app/state.blood`, `app/reduce.blood`, `app/view_dashboard.blood`, `app/main.blood`, `app/reduce_tests.blood`, `app/view_tests.blood`

**Interfaces:**
- Consumes: `core.set_favorite`, `core.spotlight`, `core.hero`, Task 0 tick result.
- Produces:
  - `Msg.ToggleFavorite { id: str }` (returns `Effect.Save`; over the limit sets `s.banner = Some(CoreError.message(TooManyFavorites))` and returns `Effect.None`), `Msg.PinHero { id: str }` (sets `s.pinned` only when the id is currently in the spotlight).
  - `pub fn tick_delay_ms(s: State) -> u64`: `1000` when the hero is timed and visible, else `60000`.
  - `on` re-arms `ui.Cmds.after(tick_delay_ms(s), Msg.Tick)` after every `Tick`; the first tick is armed at startup.

- [ ] **Step 1: Failing tests.** `test "toggle favorite saves"`; `test "fifth favorite shows Unfavorite one first"` and leaves items unchanged; `test "pin a spotlight item makes it the hero"`; `test "pin of a non-spotlight id is ignored"`; `test "pin is dropped when the item leaves the spotlight"` (unfavorite or delete it); `test "tick delay is 1000 for a timed hero, 60000 otherwise"`; `test "tick updates now and recomputes the hero"` (state at 23:59:59 then 00:00:00 flips a countdown to Passed or Today); `test "pin is never written to the file"` (`encode_file` output has no pin).
- [ ] **Step 2: Run** `blood test`. Expected: FAIL.
- [ ] **Step 3: Implement.** Row and card ★ clicks send `ToggleFavorite`; spotlight cards send `PinHero`. Use the tick approach Task 0 verified.
- [ ] **Step 4: Run** the four checks. Expected: pass.
- [ ] **Step 5: Human checkpoint.** Run the app with a timed hero 90 s in the future; the seconds chip must count down once a second without jitter or visible redraw of other widgets, and the numeral/hero must switch to the passed state at zero.
- [ ] **Step 6: Commit** `feat(app): add favorites, hero pinning and live tick`.

---

### Task 7: Polish: empty state and banners (build step 9)

**Files:**
- Modify: `app/view_dashboard.blood`, `app/view_common.blood`, `app/view_tests.blood`, `app/reduce_tests.blood`

**Interfaces:**
- Consumes: everything above.
- Produces: final empty state per `docs/design/png/empty-state.png`; one `banner(s, v)` that renders `s.banner` (the read-failed, save-failed and favorite-limit texts) with a leading glyph, the text and a dismiss button (never color only); keyboard: Esc cancels the modal, Enter saves the form (via `v.key`).

- [ ] **Step 1: Failing tests:** `test "esc closes the modal"`; `test "enter saves the form"`; `test "banner has text and a glyph"`; `test "a new error replaces an older banner"`; `test "dismiss removes the banner"`; `test "empty state offers New"`.
- [ ] **Step 2: Run** `blood test`. Expected: FAIL.
- [ ] **Step 3: Implement** the polish. Do not add anything not in the mockups or the spec.
- [ ] **Step 4: Run** the four checks. Expected: pass.
- [ ] **Step 5: Commit** `feat(app): add empty state, banners and keyboard shortcuts`.

---

### Task 8: Whole-project verification and spec sync

**Files:**
- Modify: `docs/internal/specifications/2026-12-30-countdown-app-design.md`, `docs/internal/plans/2026-12-30-core-and-share-code.md` (tick completed checkboxes), this plan (tick completed checkboxes)

- [ ] **Step 1:** From the repo root run `blood check`, `blood test`, `blood lint`, `blood build`; all must pass. Confirm `core/package.blood` still has `caps: []` and `grep -rn "needs" core/*.blood | grep -v _tests` shows no `std.sys` capability.
- [ ] **Step 2:** Update the main spec: §3 (move verified items from Task 0 out of "not yet verified"), §6.1 (the write and backup calls actually used), §6.2 (`run_with`, `Effect` split), §6.3 (the tick that worked), §7 (designs, picker, clipboard), §11 (mark steps 5-9 done), and §5.1/§5.3/§6.3 sync noted in `...-designs.md` §8.
- [ ] **Step 3: Human checkpoint.** Full manual pass against Review Focus 1-5: corrupt the data file, make the data directory unwritable (`chmod a-w`, then restore), type hostile form input, paste hostile codes, resize to 720.
- [ ] **Step 4: Commit** `docs: sync spec with the built app`.
