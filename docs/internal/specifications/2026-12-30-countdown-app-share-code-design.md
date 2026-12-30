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
- Files, share links, URL schemes (no native file dialog found in `ui`; URL-scheme registration unsupported as far as we know).
- Sharing with people who don't have the app (the share image in the designs spec is the answer to that).
- Live sync or updates after sharing.

## 3. Approaches

- **A. Clipboard share code (chosen).** Needs only the clipboard, which `ui` exposes. Reuses the codec and validation.
- **B. `.countdown` file.** Needs a native open/save dialog; none found in `ui`. Rejected for now. Revisit if a dialog appears.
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

## 8. Open items (unverified)

- Whether `std` has base64url, or we write it in `core` (small, testable).
- Clipboard read and write behaviour in practice. The host has deferred-clipboard paths, so the read may be asynchronous. Needs a spike like the earlier gradient and glyph ones.
- Exact modal layout. To be mocked in FigCraft (Copy button in the edit modal, Paste in the create modal, inline error state). Per the design rule, other edge states wait until the build reaches them.
