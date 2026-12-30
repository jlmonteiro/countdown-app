# Workspace and `core` (with share codes) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Blood workspace skeleton and the pure `core` library: data model, validation, occurrence and remaining-time rules, spotlight/hero ranking, the favorites limit, the JSON file codec, and share-code encode/decode.

**Architecture:** A Blood workspace with two members. `core` is a library with `caps: []`, so it cannot touch the filesystem or clock; "now" is always a parameter. `app` is a placeholder binary here, built in a later plan (storage, UI, clipboard via `Window.run_with`). Everything in this plan is covered by `blood test`.

**Tech Stack:** Blood 0.0.28 (`std.time`, `std.json`, `std.enc` base64), tests in `*_tests.blood` beside the code, property tests via `test "..." (seed: u64, mut t: std.Tape)`.

**Spec:** `docs/internal/specifications/2026-12-30-countdown-app-design.md` (§4, §5, §9, §11 steps 1-4), `...-designs.md` (§5.1 `design` field, §5.2 remaining time), `...-share-code-design.md` (§4-§6). Read all three before starting.

**Out of scope here (later plans):** `app` storage, dashboard, modal form, clipboard integration (`Window.run_with`), the design table constants and colors, the tick.

## Global Constraints

- Toolchain: Blood 0.0.28. Project checks before any completion claim: `blood check`, `blood test`, `blood fmt`, `blood build`.
- `core` is `caps: []`: no filesystem, no clock, no OS-specific code. "now" is a parameter.
- `Countdown { id, title, date: Date, time: Option<TimeOfDay>, repeats_yearly: bool, favorite: bool, design: str }`. `date` is a local calendar date with no time zone. A missing `time` is treated as 00:00.
- Yearly repeat: same month and day in the current year, else next year, never passed. Feb 29 in a non-leap year lands on **Feb 28**.
- At most **4 favorites**, enforced in `core`'s add/update operations; over the limit returns the error "Unfavorite one first".
- Title: non-empty after trimming, at most **100 characters**. Date must be valid. Past dates allowed for one-offs.
- Design id: 1 to 32 characters of `[a-z0-9-]`; unknown well-formed ids are kept unchanged; absent decodes as `"slate"`.
- File envelope: `{ "version": 1, "countdowns": [...] }`; dates `YYYY-MM-DD`, times `HH:MM`. Decoding validates every rule above.
- Remaining time: all-day = calendar days (no clock); timed = exact duration split into days/hours/minutes/seconds; result type `AllDay { days } | Timed { days, hours, minutes, seconds } | Passed`.
- Spotlight: up to 4; favorites first by soonest, then soonest non-favorites; passed one-offs excluded. List: the rest by soonest, passed one-offs last. Hero: soonest of the spotlight unless the pin names an item still in the spotlight.
- Share code: `cd1:` + base64url (no padding, URL-safe alphabet) of compact JSON `{"t","d","h","y","g"}`; decode in `Base64Mode.Lenient` (accepts standard alphabet and padding); trim whitespace; max 1024 characters checked before decoding; excludes `id` and `favorite`; unknown JSON keys ignored; malformed design id falls back to `slate`.
- Commits: Conventional Commits, imperative, at most 72 characters, **no** `Co-Authored-By` or session trailers.

## Review Focus

1. Feb 29 yearly in a non-leap year and in a leap year; yearly "today" (date equals now) counts as today, not next year (Task 3).
2. Timed countdown exactly at the target instant, one second before, one second after (Task 4). DST and time zones are **not** modeled (wall-clock fields only); a test documents the limitation, it does not solve it.
3. Titles: only whitespace, whitespace plus text (trimmed on save), exactly 100 characters (accepted), 101 (rejected), multibyte characters count as characters not bytes (Task 2).
4. Hostile or sloppy share codes: empty, whitespace only, no prefix, `cd2:`, over 1024 characters, junk characters, valid base64 that is not JSON, a truncated code, JSON with the wrong types, an out-of-range date such as `2027-13-40`. Each returns an error value, never a trap (Task 8).
5. Files: more than 4 favorites, duplicate ids, wrong version, missing optional fields, unknown extra fields, an empty list (Task 7).

---

## File Structure

Layout follows what `blood new --workspace` and `blood new core --lib` produce; adjust paths below to that layout if it differs (e.g. a `src/` directory) and keep one responsibility per file.

- `workspace.blood` — members `core`, `app`.
- `core/package.blood` — library, `caps: []`, dep on `std` only.
- `core/model.blood` — `Countdown`, `Draft`, `CoreError`, constants.
- `core/validate.blood` — title, design, favorites rules.
- `core/occurrence.blood` — next occurrence.
- `core/remaining.blood` — remaining time.
- `core/rank.blood` — spotlight, others, hero.
- `core/library.blood` — add, update, delete, set favorite over `Vec<Countdown>`.
- `core/codec.blood` — file envelope encode/decode.
- `core/share.blood` — share-code encode/decode.
- One `core/<name>_tests.blood` beside each file above.
- `app/package.blood` and `app/main.blood` — placeholder that builds and exits 0.

---

### Task 1: Workspace skeleton

**Files:** Create `workspace.blood`, `core/package.blood`, `app/package.blood`, `app/main.blood`, `core/model.blood` (empty namespace), `core/smoke_tests.blood`. Modify `.gitignore` if build output is not ignored.

**Interfaces:**
- Produces: a workspace where `blood check`, `blood test`, `blood fmt`, `blood build` all succeed, and `app` depends on `core`.

- [ ] **Step 1:** Scaffold with `blood new --workspace` then `blood new core --lib` and `blood new app`, then set `core/package.blood` to `caps: []`. Confirm the generated layout and note it if it differs from the File Structure paths.
- [ ] **Step 2:** Write `test "core is reachable" { assert core.version() == 1u64 }` in `core/smoke_tests.blood` and run `blood test`. Expected: FAIL (`core.version` undefined).
- [ ] **Step 3:** Implement `pub fn version() -> u64` in `core/model.blood` returning `1` (the file-format version; Task 7 reuses it as `FILE_VERSION`).
- [ ] **Step 4:** Run `blood check`, `blood test`, `blood fmt`, `blood build`. Expected: all succeed, one test passes.
- [ ] **Step 5:** Verify purity is enforced: temporarily add a `std.sys.Fs` read to `core` and confirm `blood check` rejects it, then remove it.
- [ ] **Step 6: Commit** `chore: add workspace skeleton with core and app`.

---

### Task 2: Model and validation

**Files:** Modify `core/model.blood`. Create `core/validate.blood`, `core/validate_tests.blood`.

**Interfaces:**
- Produces (`model.blood`):
  - `pub const MAX_FAVORITES: u64 = 4`, `MAX_TITLE: u64 = 100`, `DEFAULT_DESIGN: str = "slate"`
  - `pub struct Countdown { id: str, title: str, date: std.time.Date, time: Option<std.time.TimeOfDay>, repeats_yearly: bool, favorite: bool, design: str }`
  - `pub struct Draft { title: str, date: std.time.Date, time: Option<std.time.TimeOfDay>, repeats_yearly: bool, favorite: bool, design: str }` (what a form or a share code produces; no id)
  - `pub enum CoreError { TitleEmpty, TitleTooLong, InvalidDesign, TooManyFavorites, DuplicateId, NotFound }`
  - `pub fn CoreError.message(e: CoreError) -> str` — user text; `TooManyFavorites` is exactly `"Unfavorite one first"`.
- Produces (`validate.blood`):
  - `pub fn validate_title(raw: str) -> str fails { CoreError }` — returns the trimmed title.
  - `pub fn validate_design(id: str) -> str fails { CoreError }` — returns `id` unchanged when well-formed.
  - `pub fn is_well_formed_design(id: str) -> bool`.
  - `pub fn validate_draft(d: Draft) -> Draft fails { CoreError }` — trimmed title, valid design, everything else unchanged.

- [ ] **Step 1: Write failing tests** in `validate_tests.blood`:
  - `"title is trimmed"`: `validate_title("  Lisbon trip \n")` is `"Lisbon trip"`.
  - `"blank title rejected"`: `""` and `"   \t"` fail with `TitleEmpty`.
  - `"title length counts characters"`: 100 × `"é"` accepted; 101 fails `TitleTooLong`.
  - `"design id rules"`: `"dusk"`, `"a"`, `"a-1"`, 32 × `"a"` well-formed; `""`, `"Dusk"`, `"a b"`, `"a_b"`, 33 × `"a"` not.
  - `"error messages"`: `CoreError.TooManyFavorites.message() == "Unfavorite one first"`.
- [ ] **Step 2:** Run `blood test validate`. Expected: FAIL (items undefined).
- [ ] **Step 3:** Implement the items above. Count characters with `chars()`, not `len()`.
- [ ] **Step 4:** Run `blood test validate`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add model and validation rules`.

---

### Task 3: Next occurrence

**Files:** Create `core/occurrence.blood`, `core/occurrence_tests.blood`.

**Interfaces:**
- Consumes: `Countdown` (Task 2).
- Produces: `pub enum Occurrence { At { at: std.time.DateTime }, Passed }` and `pub fn next_occurrence(c: Countdown, now: std.time.DateTime) -> Occurrence`.

Rules: one-off → its own date and time (missing time = 00:00); it is `Passed` only when that instant is strictly before `now`, **except** an all-day one-off (no time) whose date equals `now`'s date, which is `At` today. Yearly → same month and day in `now`'s year, else next year, never `Passed`; a yearly all-day countdown on today's date is `At` today. Feb 29 in a non-leap year → Feb 28.

- [ ] **Step 1: Write failing tests** in `occurrence_tests.blood`, with `now = 2027-03-10 12:00`:
  - `"one-off in the future"` → `At` its datetime.
  - `"one-off in the past"` (2027-03-09) → `Passed`.
  - `"all-day one-off today is not passed"` (date 2027-03-10, no time) → `At` 2027-03-10 00:00.
  - `"timed one-off earlier today is passed"` (2027-03-10 09:00) → `Passed`.
  - `"yearly later this year"` (birthday 1990-06-01) → `At` 2027-06-01 00:00.
  - `"yearly already passed rolls to next year"` (1990-01-15) → `At` 2028-01-15 00:00.
  - `"yearly today all-day"` (1990-03-10) → `At` 2027-03-10 00:00.
  - `"feb 29 non-leap year lands on feb 28"` (2024-02-29 yearly, `now = 2027-01-05`) → `At` 2027-02-28.
  - `"feb 29 leap year keeps feb 29"` (`now = 2028-01-05`) → `At` 2028-02-29.
  - `test "yearly is never in the past" (seed: u64, mut t: std.Tape)`: random valid yearly countdown and `now` (years 1900-2100) → result is `At` with `at >= now` (comparing as the date, since all-day).
- [ ] **Step 2:** Run `blood test occurrence`. Expected: FAIL.
- [ ] **Step 3:** Implement. Use `std.time.is_leap` for the Feb 28 rule.
- [ ] **Step 4:** Run `blood test occurrence`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add next occurrence rules`.

---

### Task 4: Remaining time

**Files:** Create `core/remaining.blood`, `core/remaining_tests.blood`.

**Interfaces:**
- Consumes: `next_occurrence`, `Occurrence` (Task 3).
- Produces: `pub enum Remaining { AllDay { days: i64 }, Timed { days: i64, hours: i64, minutes: i64, seconds: i64 }, Passed }`, `pub fn remaining(c: Countdown, now: std.time.DateTime) -> Remaining`, and `pub fn seconds_until(c: Countdown, now: std.time.DateTime) -> Option<i64>` (exact seconds to the occurrence instant; `None` when passed; used by Task 5 for ordering).

Rules: no time set → `AllDay { days }` where `days = days_from_civil(occurrence date) - days_from_civil(now date)` (tomorrow is 1, today is 0). Time set → `Timed` with the exact wall-clock duration split into parts (`hours` 0-23, `minutes` 0-59, `seconds` 0-59); `Passed` when the occurrence is `Passed`. At the exact target instant a timed countdown is `Timed` with all zeros. Wall-clock fields only: no DST or time zone handling in `core`.

- [ ] **Step 1: Write failing tests** in `remaining_tests.blood`, `now = 2027-03-10 23:00:00`:
  - `"all-day tomorrow is 1 day"`: date 2027-03-11 → `AllDay { days: 1 }`; same-day → `AllDay { days: 0 }`.
  - `"timed one hour away across midnight"`: 2027-03-11 00:00 → `Timed { 0, 1, 0, 0 }` (not 1 day).
  - `"timed parts"`: 2027-03-12 01:02:03 with `now = 2027-03-10 23:00:00` → `Timed { 1, 2, 2, 3 }`.
  - `"exactly at target"`: `Timed { 0, 0, 0, 0 }`; one second after → `Passed`; one second before → `Timed { 0, 0, 0, 1 }`.
  - `"all-day never carries a clock"`: a countdown without time never returns `Timed` (property over random inputs).
  - `test "timed parts recombine" (seed: u64, mut t: std.Tape)`: for random timed countdowns, `days*86400 + hours*3600 + minutes*60 + seconds == seconds_until(c, now)`, and every part is in range and non-negative.
  - `"remaining agrees with passed"`: `remaining == Passed` iff `next_occurrence == Passed`.
- [ ] **Step 2:** Run `blood test remaining`. Expected: FAIL.
- [ ] **Step 3:** Implement using `std.time.days_from_civil` and wall-clock seconds-of-day.
- [ ] **Step 4:** Run `blood test remaining`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add remaining time rules`.

---

### Task 5: Spotlight, list and hero

**Files:** Create `core/rank.blood`, `core/rank_tests.blood`.

**Interfaces:**
- Consumes: `Countdown`, `Remaining`/`seconds_until` (Tasks 2, 4).
- Produces:
  - `pub fn spotlight(items: [Countdown], now: std.time.DateTime) -> Vec<Countdown>` — at most 4.
  - `pub fn others(items: [Countdown], now: std.time.DateTime) -> Vec<Countdown>` — everything not in the spotlight.
  - `pub fn hero(spot: [Countdown], pin: Option<str>) -> Option<str>` — the hero's id.

Ordering key is `seconds_until` ascending (soonest first); ties break by `id` ascending so output is deterministic. All-day countdowns use their 00:00 instant. Passed one-offs never appear in the spotlight and sort last in `others`.

- [ ] **Step 1: Write failing tests** in `rank_tests.blood`:
  - `"favorites first then soonest"`: 2 favorites (later dates) + 5 others → spotlight is both favorites (soonest first) then the 2 soonest non-favorites.
  - `"spotlight capped at 4"` and `"fewer than 4 items"` (3 items → 3).
  - `"passed one-offs excluded from spotlight, last in others"`.
  - `"equal instants tie-break by id"`.
  - `"hero is soonest of the spotlight"`; `"pin wins when still in spotlight"`; `"pin ignored when not in spotlight"`; `hero([], None) == None`.
  - `test "spotlight and others partition the input" (seed: u64, mut t: std.Tape)`: random lists (0-12 items, up to 4 favorites) → spotlight length ≤ 4, `spotlight ∪ others` has exactly the input ids with no duplicates, no passed one-off in spotlight.
- [ ] **Step 2:** Run `blood test rank`. Expected: FAIL.
- [ ] **Step 3:** Implement with `Vec.sort_by`.
- [ ] **Step 4:** Run `blood test rank`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add spotlight, list and hero ranking`.

---

### Task 6: Library operations and the favorites limit

**Files:** Create `core/library.blood`, `core/library_tests.blood`.

**Interfaces:**
- Consumes: `Countdown`, `Draft`, `validate_draft`, `CoreError`, `MAX_FAVORITES` (Task 2).
- Produces (each returns a new list; the input is not modified):
  - `pub fn add(items: [Countdown], d: Draft, id: str) -> Vec<Countdown> fails { CoreError }` — validates the draft; `DuplicateId` if `id` exists; `TooManyFavorites` if `d.favorite` and 4 favorites already exist.
  - `pub fn update(items: [Countdown], id: str, d: Draft) -> Vec<Countdown> fails { CoreError }` — `NotFound` if missing; the favorites limit counts the other items.
  - `pub fn remove(items: [Countdown], id: str) -> Vec<Countdown> fails { CoreError }` — `NotFound` if missing.
  - `pub fn set_favorite(items: [Countdown], id: str, on: bool) -> Vec<Countdown> fails { CoreError }`.
  - `pub fn favorite_count(items: [Countdown]) -> u64`.

- [ ] **Step 1: Write failing tests** in `library_tests.blood`:
  - `"add validates the draft"` (blank title → `TitleEmpty`); `"add stores the trimmed title"`.
  - `"fifth favorite rejected with the spec message"`: four favorites, `add` a fifth favorite → `TooManyFavorites`, and `.message() == "Unfavorite one first"`; the original list is unchanged.
  - `"update may keep an existing favorite"` (4 favorites, update one of them keeping `favorite: true` succeeds).
  - `"update cannot add a fifth favorite"`; `"set_favorite on/off"`; `"remove"`; `"unknown id is NotFound"`; `"duplicate id rejected"`.
  - `test "favorites never exceed 4" (seed: u64, mut t: std.Tape)`: a random sequence of add/update/set_favorite/remove (errors ignored) never leaves more than 4 favorites.
- [ ] **Step 2:** Run `blood test library`. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `blood test library`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add library operations with favorites limit`.

---

### Task 7: File codec

**Files:** Create `core/codec.blood`, `core/codec_tests.blood`.

**Interfaces:**
- Consumes: `Countdown`, `CoreError`, validators (Task 2), `FILE_VERSION` (Task 1's `version()`, rename to `pub const FILE_VERSION: u64 = 1` in `model.blood`).
- Produces: `pub enum CodecError { Malformed, UnknownVersion { found: u64 }, Invalid { why: CoreError } }`, `pub fn encode_file(items: [Countdown]) -> str`, `pub fn decode_file(text: str) -> Vec<Countdown> fails { CodecError }`.

Format: `{ "version": 1, "countdowns": [ {"id","title","date":"YYYY-MM-DD","time":"HH:MM" (optional),"repeats_yearly","favorite","design" (optional)} ] }`. Absent `design` decodes as `"slate"`; unknown extra fields are ignored; version other than 1 is `UnknownVersion`; any rule violation (blank title, bad design id, more than 4 favorites, duplicate ids, invalid date or time) is `Invalid`; non-JSON or wrong shapes are `Malformed`. Encode emits `design` always.

- [ ] **Step 1: Write failing tests** in `codec_tests.blood`:
  - `"round trip"`: a list with all-day, timed, yearly, favorite and a non-default design decodes equal to the input.
  - `"empty list round trip"`.
  - `"absent design decodes as slate"`; `"unknown design id preserved"` (`"aurora-9"` survives a round trip).
  - `"unknown version"` (`"version": 2` → `UnknownVersion { found: 2 }`).
  - `"unknown extra fields ignored"`.
  - `"five favorites rejected"` (→ `Invalid { TooManyFavorites }`); `"duplicate ids rejected"`; `"blank title rejected"`; `"bad date"` (`"2027-02-30"` → `Invalid` or `Malformed`; pick one and assert it, documenting the choice in the test name).
  - `"not json" / "wrong shape"` → `Malformed`.
  - `test "round trip any valid list" (seed: u64, mut t: std.Tape)`.
- [ ] **Step 2:** Run `blood test codec`. Expected: FAIL.
- [ ] **Step 3:** Implement with `@derive(std.Json)` wire structs private to `codec.blood` (dates and times as strings parsed with `std.time.parse_date` and a small `HH:MM` parser) so `Countdown` stays free of codec concerns.
- [ ] **Step 4:** Run `blood test codec`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add JSON file codec`.

---

### Task 8: Share codes

**Files:** Create `core/share.blood`, `core/share_tests.blood`.

**Interfaces:**
- Consumes: `Draft`, `CoreError`, `validate_draft`, `is_well_formed_design`, `DEFAULT_DESIGN` (Task 2).
- Produces:
  - `pub const SHARE_PREFIX: str = "cd1:"`, `pub const MAX_CODE_LEN: u64 = 1024`
  - `pub enum ShareError { Empty, NotACode, NewerVersion, TooLong, Damaged, Invalid { why: CoreError } }`
  - `pub fn ShareError.message(e: ShareError) -> str` — `Empty` → `"Clipboard is empty"`, `NotACode` and `TooLong` → `"That isn't a share code"`, `Damaged` → `"This code is damaged"`, `NewerVersion` → `"Made by a newer version of the app"`, `Invalid { why }` → `why.message()`.
  - `pub fn encode_share(d: Draft) -> str`
  - `pub fn decode_share(text: str) -> Draft fails { ShareError }`

Behavior (spec §4-§5): payload JSON keys `t` title, `d` date, `h` time (omitted when none), `y` repeats (omitted means false), `g` design (omitted or malformed means `"slate"`). `encode_share` emits `y` only when true; the favorite flag is never encoded and `decode_share` always returns `favorite: false`. Decode steps: trim; empty → `Empty`; longer than 1024 → `TooLong`; prefix `cd` + digit(s) + `:` other than `cd1:` → `NewerVersion`; no prefix → `NotACode`; base64url decode in `Base64Mode.Lenient`, failure or empty body → `Damaged`; invalid UTF-8, non-JSON or wrong types → `Damaged`; then `validate_draft`, failures → `Invalid`. Unknown JSON keys are ignored.

- [ ] **Step 1: Write failing tests** in `share_tests.blood`:
  - `"encode produces the documented code"`: the draft `{ title: "Lisbon trip", date: 2027-02-15, time: 09:30, repeats_yearly: false, favorite: true, design: "dusk" }` encodes to a string starting `cd1:` that contains only `[A-Za-z0-9_-]` after the prefix, and whose decoded JSON has keys `t`, `d`, `h`, `g` only (no `y`, no favorite).
  - `"round trip drops favorite"`: decode of that code equals the draft with `favorite: false`.
  - `"unicode title"`: `"Lisbon trip é ★"` round trips (the spike measured a 106-character code for this draft).
  - `"standard base64 with padding accepted"`: the same payload encoded with `Base64.Standard` and `=` padding decodes equal.
  - `"whitespace around the code"`: `"  <code>\n"` decodes.
  - `"errors"` (one test each, asserting the variant and `.message()`): `""` and `"   "` → `Empty`; `"hello"` → `NotACode`; `"cd2:abc"` → `NewerVersion`; a 1025-character string → `TooLong`; `"cd1:!!!@@@"` → `Damaged`; `"cd1:"` → `Damaged`; a valid code cut in half → `Damaged`; base64 of `not json` → `Damaged`; base64 of `{"t":5}` → `Damaged`; base64 of `{"t":"x","d":"2027-13-40"}` → `Damaged`; base64 of `{"t":"   ","d":"2027-02-15"}` → `Invalid { TitleEmpty }`; a 101-character title → `Invalid { TitleTooLong }`.
  - `"missing optional keys"`: `{"t":"x","d":"2027-02-15"}` → no time, not yearly, design `"slate"`.
  - `"malformed design id falls back to slate"` (`"g":"Bad Id"`); `"unknown well-formed design kept"` (`"g":"aurora-9"`).
  - `"unknown keys ignored"` (`{"t":"x","d":"2027-02-15","z":1}` decodes).
  - `test "decode(encode(d)) == d" (seed: u64, mut t: std.Tape)`: random valid drafts with `favorite: false` and titles of 1-100 characters from a small mixed alphabet including multibyte characters.
  - `test "decode never traps" (seed: u64, mut t: std.Tape)`: random strings (0-1100 characters from `[A-Za-z0-9_+/=:- !@\n]` plus a few multibyte characters), with and without a `cd1:` prefix, always return `Ok` or an error value.
- [ ] **Step 2:** Run `blood test share`. Expected: FAIL.
- [ ] **Step 3:** Implement with `std.enc.base64_str(..., Base64.UrlNoPad)` and `std.enc.base64_decode_vec_with(..., Base64.UrlNoPad, Base64Mode.Lenient)` (verified in the spike). Use a private `@derive(std.Json)` wire struct for `{t, d, h, y, g}`. **Not verified:** that `std.json.decode` ignores unknown keys and reports wrong types as errors; if it does not, the tests above will show it and the implementer should read the payload through `std.json.Cursor` instead.
- [ ] **Step 4:** Run `blood test share`. Expected: PASS.
- [ ] **Step 5: Commit** `feat(core): add share code encode and decode`.

---

### Task 9: Whole-project verification and spec sync

**Files:** Modify `docs/internal/specifications/2026-12-30-countdown-app-design.md` (§5.1 add `design`; §5.3 point to the designs spec §5.2; §5.5 title limit 100; §6.2 messages `CopyShareCode(id)`, `PasteShareCode`, modal `error`; §3/§6 note that the app uses `ui.Window.run_with` rather than `ui.app.run` for clipboard access; §11 mark steps 1-4 done).

- [ ] **Step 1:** Run `blood check`, `blood test`, `blood fmt`, `blood build`. Expected: all succeed; paste the test count into the commit body.
- [ ] **Step 2:** Run `blood test --seeds 0:200` once. Expected: all property tests pass.
- [ ] **Step 3:** Make the spec edits listed above, keeping every statement consistent with the code as built.
- [ ] **Step 4: Commit** `docs: sync main spec with core and share code`.
