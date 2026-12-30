# Countdown App — Designs

Status: draft for review · Date: 2026-12-30 · Companions: [design](2026-12-30-countdown-app-design.md), [UX strategy](2026-12-30-countdown-app-ux-strategy.md) · Mockups: `docs/design/png/hero-designs.png`, `docs/design/figcraft/countdown.figcraft` (`Design` variable collection)

## 1. Intent

The first design is a clean dashboard. The goal now is a richer, more personal feel, in the spirit of countingdownto.com: each countdown picks a **design** (a background with matching colors), and the spotlight shows a big live clock over it. The user picks from a small, curated list, never free-form colors or images.

Why curated: every design is checked once for text legibility, so legibility is guaranteed by construction. A free choice of image plus colors would make every combination a possible failure.

## 2. Goals, non-goals, anti-goals

**Goals (v1)**
- Each countdown has a `design`, chosen in the create/edit modal from a picker.
- The hero and the spotlight cards render the countdown's design.
- Timed countdowns show a live days / hours / minutes / seconds clock in the hero.
- Three gradient designs ship in v1, with no image assets.

**Phase 2 (after v1 works)**
- Photo designs: a bundled image under the same scrim system.

**Stretch, not committed** (decide when v1 is done)
- Full-screen clock mode, an end-of-countdown celebration, an exported share image.

**Non-goals**
- User-uploaded images, free color or font pickers, per-design fonts.
- Embeds, accounts, sharing links, time zones, recurrence beyond yearly (web features of the reference site).
- Designs on list rows. Rows stay flat; passed one-offs live only in the list, so passed items never need a design.

**Anti-goals** (a failure even if it works)
- Any design where text drops below WCAG AA over the real background.
- A busy dashboard where the number is no longer the visual center.

## 3. Constraints (verified unless marked)

- `ui.Gradient` is two colors, vertical or horizontal only, no diagonal and no mid stop. Gradient and drop shadow render (window spike, pixels).
- A three-stop scrim (transparent in the middle) is built as two stacked two-stop boxes: a top box over the upper 35% (alpha `scrim_top` to 0) and a bottom box over the lower 65% (0 to `scrim`).
- `ui.View.image` draws an uploaded RGBA image stretched over a fixed box (no crop or fit). `Window.upload_image(rgba, w, h)` uploads. The first-party `image` package decodes, resizes and encodes. **Unverified:** which formats it decodes, how assets are bundled into the binary, decode time, memory.
- `Cmds.after` recurring ticks are **unverified** (also open in the main design spec §3).
- Native text uses size plus face; units chips use `FACE_TABULAR_MONO`. Hero numeral sizes are in the UX strategy.

## 4. Approaches considered

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | Curated designs; gradients first, photos second | Legibility guaranteed per design; small data change (one id); photos can wait |
| B | Free choice: any image plus independent colors and font | Flexible, but every combination can fail legibility; much more design and test work |
| C | Background only on the pinned hero | Smallest change, but not the immersive feel that was asked for |

## 5. Design

### 5.1 Data model (`core`)

`Countdown` gains `design: str`, an **opaque id** such as `"dusk"`. `core` stays pure and knows nothing about colors.

- Validation: 1 to 32 characters of `[a-z0-9-]`. Any well-formed id is accepted, including ones this build does not know (a file from a newer build): they are kept and saved unchanged, and `app` renders the default design for them.
- Codec: `"design"` is an optional string; when absent it decodes as `"slate"` (the default). The file version stays 1 because the field is optional and the app is not released yet.
- New countdowns default to `"slate"` (**my call**, the calmest; change if you prefer another).

### 5.2 Remaining time (`core`, changes §5.3 of the main spec)

Calendar days and exact durations disagree (now 23:00, event at 00:00 tomorrow: 1 calendar day, but 1 hour left), so one screen must not mix them. Rule (**my call, needs your confirmation**):

- **All-day countdown (no time set):** unchanged. Numeral is calendar days ("tomorrow" reads 1 day); 0 days reads "Today". No live clock.
- **Timed countdown:** the occurrence is an instant. `remaining(countdown, now) -> Remaining { days, hours, minutes, seconds }` is the exact duration, split into parts. The numeral is `days`, and the clock shows the other three. At 0 days the numeral shows `0`, not "Today".
- Core returns a small sum type, `AllDay { days } | Timed { days, hours, minutes, seconds } | Passed`, so the app cannot show a clock for an all-day countdown by mistake.
- Tests (property tests, per the main spec §9): timed parts always recombine to the exact duration; all-day never carries h/m/s; days never negative for non-passed items.

### 5.3 Designs (`app`)

A design is a constant in `app`, not user data:

`Design { id, name, from, to, scrim, scrim_top, ink, ink_quiet, chip }`

All designs use `ink #F4F4F5`, `ink_quiet #E4E4E7`, `chip #00000040` (black 25%, dark so it raises label contrast; a white translucent chip lowered it).

| id | name | from (top) | to (bottom) | scrim (bottom) | scrim_top | Ships |
|---|---|---|---|---|---|---|
| `slate` | Slate (default) | `#1F2937` | `#3F4A5C` | `#00000033` | `#00000000` | v1 |
| `dusk` | Dusk | `#2B1B4D` | `#8A3A7A` | `#0000004D` | `#00000000` | v1 |
| `ember` | Ember | `#3D0F12` | `#C2452B` | `#00000059` | `#00000000` | v1 |
| `horizon` | Horizon | `#14213D` | `#F2994A` | `#000000B3` | `#00000059` | phase 2 (with a photo; v1 mock only draws a placeholder sun and ridges) |

`Horizon` is the stand-in for the photo tier: it shows that a bright image needs both scrims. Gradients here are vertical, as `ui.Gradient` requires.

### 5.4 Screens

- **Hero:** background = design; numeral left (steps by digit count as in the UX strategy; the word "Today" uses the 5-digit size); title top-left, ★ ↻ top-right, date bottom-left. Timed countdowns show a right-hand column of three chips (`hrs`, `min`, `sec`, tabular mono). All-day countdowns omit the column and the numeral can use the space.
- **Spotlight cards (280 pt column):** the same design, no chips: title, date, count and unit, plus a small Edit button beside the date (added after the first build, when delete was hard to reach; the mockups in `docs/design/` do not show it yet).
- **List rows:** unchanged, flat.
- **Modal:** a "Design" field under Title: a row of tiles, one per available design, each a small gradient swatch with its name; the selected tile has a 2 pt accent border. Arrow keys move selection, Tab/focus follow `ui` defaults. Not yet mocked (see §8).
- **Empty state:** unchanged.

### 5.5 Live clock

- Hero shows a clock only for `Timed`. While a timed hero is visible, `app` ticks every second; otherwise every minute (main spec §6.3). Only the hero's numbers change; nothing else should redraw more than needed.
- If recurring `Cmds.after` is unavailable or too costly, fall back to a one-second tick only while the window is focused. Measure redraw cost before adding images.
- Seconds use `FACE_TABULAR_MONO` so the column does not jitter.
- **Narrow hero (collapsed clock).** The numeral, unit and the h / m / s chip column need about 337 pt; a hero at a 720 pt window is 352 wide, so 288 is available. Below a hero width of **480 pt** the chip column is replaced by a one-line clock `08h 23m 41s` (`FACE_TABULAR_MONO`, body size, `ink-quiet`) on the date row, right-aligned, with the date left. The unit letters keep it readable without the chips. The 480 threshold is my call, chosen to leave room for the numeral and unit; verify in the app. Mock: `Dashboard 720 (timed hero, collapsed clock)`.

### 5.6 Photo tier (phase 2)

- A photo design adds a bundled image under the same two scrims. Decode once at startup (or first use), crop to the card or hero aspect, `upload_image`, and keep the `ImageId`; never re-decode per frame.
- Images must be CC0 or the author's own, with a source and license line recorded next to the asset. Size budget per image: **my call**, about 300 KB compressed.
- Each photo is measured for contrast with the pixel method (§6) before it ships, including both light and dark regions under the title, markers, date and chips.

## 6. Design acceptance check (author time, every design)

A design ships only if, rendered without its text, the **worst-case** (brightest) background pixel under every text region gives at least 4.5:1 for text under 24 px and 3:1 for 24 px and larger (WCAG AA), against that text's ink color; the dark chip is modeled as black 25% over the pixel. Method and tool are in `docs/internal/figcraft-notes.md`.

Results for the mocks (vertical gradients): heroes' tightest small-text region is 7.2:1 (Ember); cards' tightest is 5.85:1 (Horizon date). All regions pass. During design this check caught three failures (white chips, Horizon markers, Horizon card label), so it is a required step, not a formality.

## 7. Decisions log

| Decision | Rationale |
|---|---|
| Curated designs, not free choice | Legibility guaranteed per design; matches the reference site's "choose a design" model |
| `design` is an opaque id in `core` | Keeps `core` pure; unknown ids survive round-trips |
| Reverses "per-countdown colors rejected" (UX strategy) | The earlier concern was a busy dashboard and a new field; one id and curated, checked designs address both |
| Timed = exact duration with live clock; all-day = calendar days, no clock | One semantics per countdown; keeps "tomorrow reads 1 day" for birthdays and similar |
| Gradients first, photos second | Gradients are verified and need no assets or licensing; photos add decode, bundling and license risk |
| Dark translucent chips | Measured: white translucent chips lowered label contrast |
| Designs on hero and cards only | Passed items are list-only, so no design is ever applied to dimmed items |

## 8. Left to the builder and open items

- Mock the **design picker** in the modal (FigCraft) before building it.
- Verify: recurring `Cmds.after`; redraw cost at 1 s; the `image` package's formats and asset bundling; whether `ui.Gradient` accepts alpha in its colors (the scrim relies on it; the mock assumes yes).
- Choose exact tile size and focus ring for the picker, and the name shown for each design.
- Update the main spec §5.1 (data model), §5.3 (remaining time) and §6.3 (tick) when this spec is approved; they are not edited yet.
