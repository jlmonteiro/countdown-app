# Countdown App — Design

Status: draft for review · Date: 2026-12-30 · Toolchain: Blood 0.0.28

## 1. Goal

A small, fast native desktop app to configure and view countdowns (trips, birthdays, anniversaries). Written in Blood (`blood-lang`) as a learning project. macOS first; Windows is a later phase, so the design keeps the core platform-neutral.

## 2. Scope

### In scope (v1)

- Create, edit and delete countdowns from the main window.
- Dashboard with a spotlight of up to 4 countdowns and a small list of the rest.
- Favorites (maximum 4).
- Optional yearly repetition; optional time of day.
- Local JSON persistence.

### Out of scope (v1)

- System tray icon and menu (dropped: Blood has no tray support, see §10).
- Notifications, dock badges, sync, recurrence other than yearly.
- A visual date/time picker (v1 uses validated text fields; revisit later).
- Any Windows-specific work (build, CI, testing). Design rules only (§8).

## 3. Verified toolchain facts

| Fact | Evidence |
|---|---|
| Blood 0.0.28 installs on macOS arm64 via the official installer | Installed and ran `blood --version` |
| A `ui.app` window builds to a ~1.5 MB binary and opens | Throwaway spike in `/tmp`, run for 4 s |
| `ui` documents macOS, Linux and Windows desktop targets | `blood guide packages` |
| Cross-building to Windows from macOS fails (missing `windows.h`, `d3d12.h`, `dxgi1_6.h`) | Build error plus direct clang include test |
| No tray API in any first-party package | `blood pkg search tray`, docs, source grep |
| `std.time` provides `Date`, `TimeOfDay`, `DateTime`, `days_from_civil`, `add_months`, `is_leap`, `parse_date`, `local`, `wall_ns` | `blood map --sig std.time` |
| `std.json` provides `@derive(std.Json)`, `encode`, `decode` | `blood guide std` |

**Not yet verified** (to be confirmed during planning or implementation): atomic file rename API in the stdlib; `ui.Cmds.after` as a recurring tick; `std.time.local` behavior around time zones and DST; any date/time picker widget in `ui`; Windows toolchain and `ui` behavior.

## 4. Architecture

Functional core, imperative shell, as a Blood workspace (`workspace.blood`) with two members:

- **`core`** (library, `caps: []`): pure rules. By convention it declares no `needs` or `provide` and takes "now" as a parameter; `caps: []` alone does not stop a function from declaring `needs { std.sys.Clock }` (verified in the final review), so a review or lint check must guard this. Fully covered by `blood test`, including property tests.
- **`app`** (binary): `ui` views, modal form, storage, real clock, and a `platform` module holding all OS-specific code.

`app` follows Blood `ui`'s Elm-style loop: `draw(state, view)` and `on(state, msg, cmds)`.

## 5. `core` design

### 5.1 Data model

`Countdown { id, title, date: Date, time: Option<TimeOfDay>, repeats_yearly: bool, favorite: bool, design: str }`; `design` is an opaque id (designs spec §5.1), default `"slate"`. `Draft` is the same without `id`: what a form or a share code produces. `date` is a local calendar date with no time zone: "Dec 25" means Dec 25 wherever the user is. A missing `time` is treated as 00:00.

### 5.2 Next occurrence

Pure function of `(countdown, now)`:

- **One-off:** its own date and time. Once `now` is past it, the state is *passed*.
- **Yearly repeat:** the same month and day in the current year; if that moment has passed, the next year. Never *passed*.
- **Feb 29:** in non-leap years the occurrence lands on **Feb 28**. This is a judgment call (the alternative is Mar 1); Feb 28 matches the common birthday convention.

### 5.3 Remaining time

Superseded by the designs spec §5.2: all-day countdowns count calendar days (`AllDay { days }`); timed ones are an exact duration (`Timed { days, hours, minutes, seconds }`); `Passed` otherwise. As built in `core/remaining.blood`. The text below is the original rule for all-day countdowns.

Calendar days between today and the occurrence date (so "tomorrow" always reads "1 day"). If 0 days: show hours and minutes when a time is set, otherwise "Today".

### 5.4 Spotlight and hero

- **Spotlight:** up to 4 items. Favorites first, sorted by soonest; then the soonest non-favorites fill the remaining slots. Passed one-offs are excluded.
- **List:** everything else, sorted by soonest; passed one-offs last, dimmed.
- **Hero:** the soonest of the spotlight items, unless the session pin names an item still in the spotlight. The pin is app state, not `core` state.

### 5.5 Rules and validation

- At most **4 favorites**, enforced in `core`'s add/update operations (the UI cannot bypass it). Over the limit returns an error ("Unfavorite one first").
- Title non-empty after trimming and at most 100 characters (counted as characters, not bytes). Date must be valid (`std.time.date` rejects invalid ones). Past dates are allowed for one-offs.

### 5.6 Codec

JSON encode/decode with `std.json`. Dates as `YYYY-MM-DD`, times as `HH:MM`. File envelope: `{ "version": 1, "countdowns": [...] }`. Decoding validates every rule in §5.5.

## 6. `app` design

### 6.1 Storage

- **Location:** `~/Library/Application Support/countdown-app/countdowns.json` on macOS, resolved by one function in `platform`.
- **Write:** temp file in the same directory, then rename over the target (atomic). The exact stdlib call is to be verified.
- **Load:** missing file → empty list. Corrupt or unknown-version file → rename to `countdowns.json.bak`, start empty, show a banner. Never silently overwrite.
- **Ids:** opaque; random, or counter in the file, whichever the stdlib makes simpler.

### 6.2 State and messages

State: `countdowns`, `pinned_hero` (session-only, empty at launch), `modal` (closed | create | edit(id) with draft), `banner`.

Share codes (share-code spec): `CopyShareCode(id)` and `PasteShareCode` also exist, and the modal draft carries an `error` for a failed import. The clipboard lives on `ui.Window`, so `app` runs through `ui.Window.run_with` (window cloned into state) instead of `ui.app.run`.

Messages: `OpenNew`, `OpenEdit(id)`, `FormChanged`, `Save`, `Cancel`, `Delete(id)` (with confirm), `ToggleFavorite(id)`, `PinHero(id)`, `Tick`.

Each change goes through `core` for validation, then storage saves. If the save fails, the in-memory change is kept and a "Couldn't save" banner appears, so the user's input is never lost.

### 6.3 Clock

`app` reads the real time and passes `now` to `core` on every draw. A per-minute `Tick` refreshes the display (`ui.Cmds.after`, to be verified).

## 7. UI

**Dashboard (hero layout):** header (title, **+ New**); a large hero card (title, big day count, target date, ★ and ↻ markers); three smaller spotlight cards beside it, each clickable to pin as hero; an "All others" list below (title, days, ★ toggle, edit button); passed one-offs dimmed at the bottom. Empty state when there are no countdowns; fewer than 4 countdowns shows fewer cards. A dismissible banner area at the top reports storage errors.

**Modal form:** title, date, "set a time" checkbox revealing the time field, "repeats every year", favorite; Save and Cancel, plus Delete (with confirm) when editing. Inline validation errors under each field. The overlay blocks input to the dashboard behind it. v1 uses plain text fields (`YYYY-MM-DD`, `HH:MM`) unless a suitable picker widget is found.

Clicking the ★ on a card or row toggles favorite directly.

## 8. Windows readiness (design rules only)

- No OS-specific code in `core`.
- All paths and OS-specific code in the `platform` module.
- No macOS-only `ui` features (dock badge, notifications).
- First checks in the Windows phase: `std.time.local` behavior, a Windows CI build (cross-building from macOS is not viable), and `ui` behavior on Windows.

## 9. Testing

- `core`: unit and property tests (`blood test`), e.g. spotlight never exceeds 4, at most 4 favorites, next occurrence is never in the past for repeats, Feb 29 handling, hero selection with and without a pin.
- `app` storage: round-trip test using a temp directory; corrupt-file and unknown-version cases.
- `app` UI: headless tests with `ui.FakeShell` and `ui.Window.headless`.
- Project checks before any completion claim: `blood check`, `blood test`, `blood lint`, `blood build` (`blood fmt` is not implemented in 0.0.28).

## 10. Decisions log

| Decision | Rationale |
|---|---|
| Tray dropped | Blood has no tray API; a native shim adds unverified FFI/event-loop risk. Reconsider later. |
| macOS first, Windows later | Windows toolchain and cross-build unverified; keep core neutral instead. |
| Yearly repeat with optional time | User choice; covers birthdays and one-off trips. |
| Max 4 favorites | User choice; removes the spotlight overflow case. |
| Hero = soonest, click to pin, session-only | User choice; avoids persisting a stale `hero_id`. |
| Modal form | User choice; keeps the hero layout stable. |
| JSON file, not SQLite | Few records; avoids a native dependency that complicates Windows. |
| Workspace (`core` + `app`) | Separate packages keep `core` free of UI and I/O by convention (not compiler-enforced, see §4); deterministic tests. |

## 11. Build order

1. ~~Workspace skeleton (`core`, `app`); `blood check` and `blood test` pass.~~ Done.
2. ~~`core`: next-occurrence rules and tests.~~ Done.
3. ~~`core`: spotlight/hero ranking, favorite limit, tests.~~ Done (`hero` also takes `now`).
4. ~~`core`: JSON codec and validation, tests~~ and share codes. Done.
5. `app`: storage with round-trip test.
6. `app`: static dashboard from fake data.
7. `app`: modal form; create, edit, delete.
8. `app`: favorites, hero pinning, minute tick.
9. Polish: empty state, error banner.
