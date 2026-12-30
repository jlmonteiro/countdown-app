# Countdown App — Share Code (import/export)

Status: draft, awaiting approval. Extends `2026-12-30-countdown-app-design.md` (§5.1, §5.6, §6.2, §7) and `2026-12-30-countdown-app-designs.md`.

## 1. Intent

Let someone send one countdown to another person who also uses the app. The sender copies a short text code and pastes it into any chat or email. The recipient pastes it into the app and reviews the countdown before saving it.

## 2. Goals, non-goals

Goals:

- One countdown per code. Copy from a countdown, paste into the create flow.
- The recipient always sees and confirms the result. Import never saves silently.
- A bad or hostile code can never write data or crash the app.

Non-goals (v1):

- Exporting or importing many countdowns at once, or whole-file backup.
- Files, share links, URL schemes (files are feasible, see §3 and §8, but not needed for v1; URL-scheme registration is unsupported as far as we know).
- Sharing with people who don't have the app (the share image in the designs spec is the answer to that).
- Live sync or updates after sharing.

## 3. Approaches

- **A. Clipboard share code (chosen).** Needs only the clipboard, which `ui` exposes. Reuses the codec and validation.
- **B. `.countdown` file.** `ui.desktop` provides native open/save dialogs (`open_files`, `save_file`), so this is feasible (an earlier version of this spec wrongly said no dialog existed). Not chosen: a code pastes straight into a chat, a file has to be attached. Candidate follow-up for "export all".
- **C. `countdown://` link.** Needs OS URL-scheme registration. Rejected.

## 4. Code format

`cd1:<base64url, no padding>` of compact UTF-8 JSON:

```json
{"t":"Lisbon trip","d":"2027-02-15","h":"09:30","y":false,"g":"dusk"}
```

| Key | Field | Notes |
|-----|-------|-------|
| `t` | title | required |
| `d` | date | `YYYY-MM-DD`, required |
| `h` | time | `HH:MM`, omitted when none |
| `y` | repeats_yearly | omitted means false |
| `g` | design id | omitted or unknown means `slate` |

- The payload is base64, URL-safe variant (RFC 4648 §5: `-` and `_`, no padding). Chat and email clients wrap or mangle `+`, `/` and `=`; this alphabet survives copy-paste and double-click selection. Decoding also accepts standard base64 (`+`, `/`, `=`), so a code re-encoded by hand still imports. Encoding always emits URL-safe.
- The `cd1` prefix is the format version. An unknown prefix such as `cd2:` is reported as "made by a newer version of the app".
- **Not carried:** `id` (generated on import) and `favorite` (personal, and would eat the 4-favorite cap). Imported countdowns start unfavorited.
- Unknown JSON keys are ignored, so later versions can add fields.

## 5. Behaviour

**Export.** The edit modal gets a "Copy share code" button. It writes the code to the clipboard and shows a "Copied" confirmation (text, not color alone).

**Import.** The create modal gets a "Paste share code" button. It reads the clipboard, trims whitespace, decodes and validates, and on success fills the form (title, date, time, repeat, design). The user presses Save as usual. On failure the form is untouched and an inline text message says why.

**Validation** (in `core`, pure, same rules as §5.5):

- Title non-empty after trimming, at most 100 characters.
- Date valid, time valid if present.
- Design id matches `[a-z0-9-]{1,32}`; otherwise falls back to `slate`.
- Whole code at most 1024 characters, else rejected before decoding.
- The title is plain text only; nothing in a code is ever evaluated.

**Errors** (inline messages): "Clipboard is empty", "That isn't a share code", "This code is damaged", "Made by a newer version of the app", plus the validation messages above.

## 6. Architecture

- `core` (pure): `share.encode(countdown) -> str`, `share.decode(str) -> Result<Draft, ShareError>`. Property-testable: `decode(encode(c)) == c` for every valid countdown, and `decode` never panics on arbitrary input.
- `app`: two messages, `CopyShareCode(id)` and `PasteShareCode`, and an `error` field on the modal draft. The clipboard is the only side effect; it stays in `app`.
- `Draft` is the existing form-draft type, so import is "fill the draft", not a new save path.

## 7. Calls I made (please check)

- One countdown per code; excluding `id` and `favorite`.
- The 100-character title limit and 1024-character code cap (the main spec sets no title limit yet).
- Prefix-only versioning (`cd1:`), no checksum. A truncated paste fails JSON/base64 decoding and reports "damaged".
- Button placement: Copy in the edit modal, Paste in the create modal.

## 8. Spike results (2026-12-30, Blood 0.0.28, macOS)

Throwaway project `/tmp/share-spike` (not in the repo). Verified by running it:

- **Base64.** `std.enc.base64_str(bytes, Base64.UrlNoPad)` and `base64_decode_vec_with(bytes, Base64.UrlNoPad, mode)` exist in `std`; no code to write. A sample countdown (with `é` and `★` in the title) encodes to a 106-character code and round-trips exactly.
- **Standard base64 input.** `Base64Mode.Lenient` accepts a standard-alphabet code with `=` padding; `Strict` rejects it ("malformed"). Decode in **Lenient** mode.
- **Surrounding whitespace.** Trimming handles leading spaces and a trailing newline.
- **Bad input.** A missing prefix, junk characters and an empty body each return an error value, with no trap. Caveat: an empty body decodes to an empty string (core must reject it), and a **truncated** code decodes to a truncated JSON string without a base64 error. Base64 has no checksum, so "damaged" must come from the JSON decode failing, and that path is not yet tested.
- **Clipboard text.** `ui.Window.clipboard_write(text)` and `clipboard_read()` work on macOS: a write was read back identical, and `pbpaste` showed the same string.

What this changes in the design:

- **The clipboard is not reachable from `ui.app.run`.** `ui.Effect` has no clipboard effect, and the `on` function there has no window. Clipboard calls live on `ui.Window`, which needs `needs { ui.WindowHost }`.
- **Workable path:** open the window with `ui.Window.open`, create a `ui.Scene`, and call `Window.run_with(scene, state, wait_ms, draw, on)`, putting a `window.clone()` in the state. This compiled with an `on` declared `needs { ui.WindowHost }` (`blood check` passes). **Not run:** whether the `on` handler actually works at runtime inside the loop. The clipboard calls above ran from `main`, not from a button.
- **Consequence for `app`:** the app must use `run_with` rather than `ui.app.run` (multi-window `ui.app` has no clipboard path). The main spec §6.2/§7 assumed `ui.app.run`; update it when the plan is written.
- **Fallback if `run_with` misbehaves:** import by pasting into a `TextField` with the native Cmd+V (no API needed), and export by showing the code in a selectable field for Cmd+C.

## 9. Open items (unverified)

- Clipboard calls from a button press inside `run_with` (needs an interactive check).
- JSON decode failure on a truncated code (core, not spiked).
- Exact modal layout is mocked in FigCraft (`Create modal`, `Create modal / import error`, `Edit modal`); a "Copied" confirmation and the Delete button are not yet designed.
