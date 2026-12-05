# Audiobookshelf for Roku — UI/UX Design Spec

Dark-theme, 10-foot SceneGraph frontend for a self-hosted Audiobookshelf server.
Scope (MVP): Connect → Login → Home (shelves) → Library grid → Series → Book detail → Audio player with resume, ±30s skip, track/chapter skip, and progress sync.
Colors/tones are derived from the Audiobookshelf web client (`client/assets/tailwind.css`). All measurements assume the FHD canvas.

---

## 1. Platform & layout rules

- Canvas: **1920×1080**, manifest `ui_resolutions=fhd`. The firmware auto-scales to 1280×720 (factor 2/3) — never branch on resolution in code.
- **3px-grid rule**: keep all x/y positions, widths, heights, and spacing divisible by 3 so HD autoscaling lands on integers. Every value in this spec complies.
- Overscan:
  - **Content-safe: 60px inset** — every interactive element, cover, and button stays within x ∈ [60, 1860], y ∈ [60, 1020].
  - **Title-safe: 27px further inset (87px from screen edge)** — screen headers and primary text start at x = 87 (or later, inside content columns).
- Colors are hex here; in SceneGraph use `0xRRGGBBAA` (append `FF`). No CSS, no border-radius, no box-shadow on `Rectangle`. Rounded surfaces come from a single tintable 9-slice PNG (see §2.4); depth comes from surface steps + scrims, not shadows.
- Fonts: Roku system UI typeface is **Asap**. The built-in `font:*SystemFont` shortcuts are fixed-size (they ignore `size`), so package the TTFs (`pkg:/fonts/Asap-Regular.ttf`, `-Medium`, `-SemiBold`, `-Bold`) and set size via a `Font` node. `Font.size` is in **points**; with `ui_resolutions=fhd`, 1pt = 1px on the 1920×1080 canvas.
- Remote keys in play: Up/Down/Left/Right, OK, Back, Play/Pause, Rewind (◀◀), Fast-forward (▶▶), and `*` (Options). There is no hover; every focusable element shows a visible focus state.
- `*` (Options) = refresh on Home/Library/Series; opens the player options menu in the Player.

## 2. Design tokens

### 2.1 Color

| Token | Hex | Notes / usage |
|---|---|---|
| `bg/base` | `#232323` | Screen background (matches ABS chrome) |
| `surface/0` | `#1e1e1e` | Home nav rail |
| `surface/1` | `#333333` | Cards, fields, keycaps, list-row highlight base |
| `surface/2` | `#444444` | Pressed/hover fill, scrubber track, focused list row fill |
| `hairline` | `#444444` | 2px separators, field borders |
| `accent` | `#1ad691` | ABS green. Focus ring, progress fill, play affordances |
| `accent/press` | `#16b780` | Pressed accent fill |
| `on/accent` | `#0d2119` | Text/icon color on accent fill |
| `text/primary` | `#f2f2f2` | Titles, focused labels, body |
| `text/secondary` | `#bbbbbb` | Authors, meta, unfocused labels (ABS `black-50`) |
| `text/disabled` | `#666666` | Disabled, placeholders (ABS `black-100`) |
| `focus/ring` | `#1ad691` | 4px ring around focused items |
| `success` | `#4caf50` | Synced, finished |
| `error` | `#ff5252` | Errors, destructive |
| `warning` | `#fb8c00` | Server version warnings |
| `info` | `#2196f3` | Tips |
| `scrim` | `#000000` @ 72% | Modal/overlay dimmer |
| `scrim/soft` | `#000000` @ 45% | Player ambient mode |

### 2.2 Typography (Asap; pt on FHD canvas)

| Style | Size | Weight | Label height (single line) | Usage |
|---|---|---|---|---|
| `display` | 45pt | Bold | 60 | Player book title |
| `h1` | 39pt | SemiBold | 51 | Screen titles (Connect, Library, Detail) |
| `h2` | 33pt | SemiBold | 45 | Card/dialog titles, keyboard header |
| `h3` | 27pt | SemiBold | 36 | Shelf labels, list item primary text |
| `body` | 27pt | Regular | 36 | Body copy, detail description |
| `body-s` | 24pt | Medium | 32 | Buttons, field text, grid card titles |
| `caption` | 21pt | Regular | 30 | Authors, meta, hints, timestamps |

- Multi-line labels: set node `height = size × 1.3 × lines` (Roku has no line-height field) and always set `maxLines` so text truncates with `…` instead of reflowing layouts.
- `numLines`/`wrap` only on the Book-detail description; everywhere else single-line truncate.

### 2.3 Spacing & geometry

- Spacing scale (px): `6, 12, 18, 24, 36, 48, 60`. Page margin = **60**; title-safe extra inset = **27**.
- Common sizes: button height 96 (small 72); text field 96; nav item 108; keycap 108; list row 132; covers 300 (grid/shelf) · 420 (player) · 480 (detail) · 96 (series stack); icon sizes 24 / 36 / 48 / 60.
- Gaps: grid gutters 24 (Home) / 30 (Library grid); control spacing 36; field-to-label 12.

### 2.4 Radius, borders, depth, icons

- **Radius**: default 0 (SceneGraph rectangles are square; covers are square). One tintable 9-slice asset `rounded_8.9.png` (24×24 white rounded-rect, 8px corner) rendered in a `Poster` with `bitmapMargins` + `blendColor` provides radius 8 for: primary/secondary buttons, toasts, dialogs, scrubber track. Everything else stays square.
- **Borders**: hairline separators 2px `#444444`. Focus ring 4px accent (see §3). No other decorative borders.
- **Depth**: no shadows. Use (a) surface color steps, (b) `scrim` over content for modals, (c) one vertical gradient asset `grad_vert.png` (16×160 white→transparent, tinted `#000000`) for the Player background fade and ambient overlay. Player background = the 480px cover poster scaled to fill 1920×1080 at opacity 0.18 over `bg/base` (upscale ≈ soft blur, no runtime blur needed).
- **Icons**: monochrome white PNGs (Lucide-style, 3px stroke) in `pkg:/images/icons/`. Tint via `Poster.blendColor`. Never icon-only where meaning is unclear — the Player shows the focused control's name in a caption label (§6).
- **Spinner**: 48×48 APNG arc, `AnimatedImage`, color `#bbbbbb`.

## 3. Focus, states & motion

- **Focus treatment (grid/shelf cards)**: 4px accent ring — a `Rectangle` at (−4,−4) sized item+8, `#1ad691`, rendered behind the card — plus scale 1.04 (origin center) and text brightening. Unfocused cards in the focused row render at 100% opacity; all cards in non-focused rows dim to 70%.
- **Focus treatment (list rows, fields, keycaps, buttons)**: 4px accent ring + unfocused text `#bbbbbb` → focused `#f2f2f2`; list rows additionally get a full-width `surface/1` fill. No scale on list rows (avoids neighbor jitter); buttons and keycaps scale 1.04.
- **Selected/pressed**: OK press scales node to 0.97 (100ms), accent fill flips to `accent/press`, returns on release (150ms). Selected-but-not-playing items (active filter tab) show 4px accent underline instead of a ring.
- **Disabled**: `text/disabled`, no ring, skips focus (removed from focus chain, not dimmed-and-focusable).
- **Motion** (SceneGraph `Animation` + field interpolators, never per-frame timers):
  - Focus ring/scale/dim changes: **150ms, easeOut**.
  - Focus hop between grid rows: use `RowList` `focusXOffset` + `floatingFocus` row animation (**200ms, easeOut**).
  - Screen pushes: **250ms, easeOut** — new screen fades 0→1 and slides 24px up; no transition on Back (instant) to keep navigation snappy.
  - Player entry: **300ms easeOut** — cover scales 0.96→1.0, UI fades in.
  - Pressed: 100ms in / 150ms out, easeOut. Skeleton pulse: 800ms opacity 0.55↔0.80, easeInOut loop.
- Nothing animates for longer than 300ms except loops (spinner, skeleton pulse).

## 4. Navigation model & Back behavior

- Home owns a persistent left rail. All other screens are full-width (no rail) with a back button.
- **Rail contents (240px wide, `surface/0`, 2px `#444444` right hairline):** Audiobookshelf wordmark (48 icon + 21pt label, y=60), then items 240×108 starting y=180, icon 48 at x=36, 24pt Medium label at x=100:
  1. **Home** 2. **Libraries** 3. **Settings** — 4. **Logout** pinned to bottom (y=912). When audio is active, a **Now Playing** item (60×60 cover + "Now Playing" 24pt) appears above Settings and reopens the Player. Right/Left moves focus between rail and shelf area; rail remembers last focused item.
- Back table:

| Screen | Back |
|---|---|
| Connect | Exit channel (system default) |
| Login | Connect |
| Keyboard | Cancel, return with previous value |
| Home | Exit — but if audio is playing, first Back shows toast "Press Back again to stop playback and exit" (2.5s window) |
| Library grid | Home |
| Series list | Library grid (Books tab) |
| Series-filtered grid | Series list |
| Book detail | Origin screen (grid or series) |
| Player | Origin screen; **audio keeps playing**; "Now Playing" rail item re-opens it |
| Dialogs/overlays | Close overlay |

- **Play key on any book card** = instant resume/play without opening detail. **◀◀/▶▶ on grids** = page up/down (jump 10 items). Play/Pause hardware key toggles playback anywhere in the app.

## 5. Screens

### 5.1 Connect
First-run / logged-out entry. Card `surface/1` (via 9-slice) 1200×630 centered at (360, 225), radius 8, on `bg/base`.

```
┌──────────────────────────────────────────────────────────────────────┐ x=360..1560
│  (48 logo)  Audiobookshelf                            33pt  y=60      │
│  Server address                                      21pt  y=150     │
│  ┌──────────────────────────────────────────────────────────────┐    │
│  │ http://192.168.1.100:13378▌                     27pt  y=186 h=96│    │
│  └──────────────────────────────────────────────────────────────┘    │
│  On your server's web app, copy the address bar URL.  21pt  y=306    │
│  ⚠ Couldn't reach the server. Check the address.  21pt  y=372 (err)  │
│                                        ┌──────────┐                  │
│                                        │ Connect │  96×96  y=474    │
│                                        └──────────┘                  │
└──────────────────────────────────────────────────────────────────────┘
```
- Field: 1104×96 at x=48; `surface/2` fill, 24pt text, 4×36 blinking caret (530ms), placeholder in `text/disabled`. OK → Keyboard (§5.2). Remembers last URL in Registry.
- Connect button 300×96 primary; auto-focused field on entry.

### 5.2 On-screen keyboard (full screen, `bg/base`)
Title 33pt "Enter server address" at (87, 60); preview field 1440×120 at (240, 150) (33pt text + caret + Delete ghost key inside right). Keycaps 108×108, gap 12, start y=330; rows centered (~x=366):
```
 1 2 3 4 5 6 7 8 9 0
  q w e r t y u i o p
    a s d f g h j k l
     z x c v b n m
 [ space 420 ][.][:][/][-][_][ Delete 168 ][ Done 168 ]
```
- Keycap: `surface/1`, glyph 33pt; focused: accent fill + `on/accent` glyph + scale 1.04 + ring. Done = accent-filled. Hold-to-repeat on direction and Delete.
- Username/password variants (Login): add `Shift` (180 wide, left of Z row, state shown on key) and replace the digits row with QWERTY; letters default lowercase.
- Back = cancel with previous value; Done commits (field validates immediately).

### 5.3 Login
Card 1200×660 at (360, 210), same construction as Connect.
```
│  Log in to myserver.local            33pt  y=60                     │
│  Username  [ jane▌                    ] 21/27pt  y=132 h=96         │
│  Password  [ ••••••••                  ]            y=252 h=96      │
│  ⚠ Wrong username or password.        21pt  y=372 (error)           │
│  Server: http://192.168.1.100:13378   21pt  y=588 (caption)        │
│                            [ Log in 300×96 ] y=432                  │
```
- Password masks with ● (24pt). OK on a field → Keyboard variant; Log in validates → Home (stack reset: Back exits per §4).
- Inline error zone above button; never navigate away with a silent failure.

### 5.4 Home (rail + shelves)
Rail §4. Content column x=276, width 1584 (right edge 1860). No screen title. Shelves as rows in a `RowList` (`rowItemSize`/`rowItemSpacing` per row type); the column scrolls vertically.

```
│Rail 240│ Continue Listening                 27pt  y=90              │
│        │ ┌────────┬────────┬────────┐                             │
│ Home   │ │cover   │cover   │cover   │  cards 480×240, gutter 24,  │
│ Libs   │ │240×240 │        │        │  3 visible, row y=132       │
│        │ │title+  │bar     │        │                             │
│        │ │progress│        │        │                             │
│        │ └────────┴────────┴────────┘                             │
│        │ Audiobooks                          12 books ▸  y=402     │
│        │ ┌────┬────┬────┬────┬────┐  covers 288×288 + 21pt        │
│        │ │    │    │    │    │    │  label 42, 5 visible,       │
│        │ └────┴────┴────┴────┴────┘  row y=444                   │
│        │ Podcasts ▸   (one shelf per library)                     │
```
- **Continue Listening card** (480×240): cover 240×240 left; right 216px: title `body-s` (1 line), author `caption`, 6px progress bar, "Ch 12 · 32 min left" `caption`. OK → detail; Play → player. Shelf hidden when empty; items = started, <95% progress, by last-listened.
- **Library shelf card**: cover 288×288 + library name `body-s` below (42px). OK → that library's grid. Right-aligned shelf-label meta is `caption` (`12 books`), not focusable.
- Shelf label rows: 42px, `h3` `#f2f2f2`; first label at y=90 (title-safe). Row heights: 240 (continue), 330 (library).
- Empty Home (no libraries): EmptyState (§7) centered in the column: "No libraries yet." / "Add libraries on the server, then press * to refresh."

### 5.5 Library grid
Header y=60 h=108: back button 72×72 at x=60 (chevron-left); library name `h1` at x=156; segmented control right-aligned at x=1428: **Books | Series**, each 210×72, active = `body-s` Medium + 4px accent underline, inactive `text/secondary`. Hairline at y=168.
Grid: `MarkupGrid`, cells 300×390 (cover 300×300 + title `body-s` 1 line + author `caption`), gutter 30, grid origin (120, 180), **5 columns × 2 rows visible** (1680×810). Down past row 2 scrolls by one row; ◀◀/▶▶ page ±10. Loading → skeleton grid; empty → EmptyState "No books in this library yet."
Books sorted by title; Series tab → §5.6.

### 5.6 Series list
Same header (title = library name, Series tab active). Vertical list, rows 132 tall, full width 1800 at x=60, hairlines between rows, 6 visible.
```
│ ┌[96×96 stack] The Expanse                      9 books · 7d 4h   ▸ │ h=132
│ │  series name 27pt            book count · duration 21pt  chevron│
```
Row: 96×96 stacked-cover thumb (two 96px posters, second offset +12/+12), series name `h3`, meta `caption`, chevron 36 at x=1740. Focus: ring + row `surface/1` fill + name → `#f2f2f2`. OK → grid filtered to the series (header shows series name; Back → Series list).

### 5.7 Book detail
```
│ ◀(72×72 at 60,60)                                    h1 title 39pt │ y=180
│ ┌──────────┐   Book Title That Is Quite Long                           │
│ │ cover    │   Author Name · Narrated by X          27pt   y=292      │
│ │ 480×480  │   The Expanse #3 · 19h 42m · 12 tracks  24pt   y=344      │
│ │ y=180    │   Description wraps to 4 lines, 24pt, ellipsized…  y=404  │
│ └──────────┘   62% · Chapter 12 — 32 min left       21pt   y=560      │
│                [ ▶ Resume — Ch 12, 32 min left 570×96 ] [Start over    │
│                 primary accent                       480×96] y=612   │
```
- Left: cover 480×480 at (60, 180), radius 8 via 9-slice frame behind (or square). Right column x=600, width 1260 (to 1860).
- Meta line uses " · " separators in `text/secondary`. Primary button auto-focused; if unstarted, single **▶ Play** button (no Start over). OK on Resume → Player at saved position (resume point from server).
- Back → origin. `*` → refresh.

## 6. Player (full-screen audio)

Background: 480px cover poster, `loadDisplayMode` fill, opacity 0.18 over `bg/base`, + `grad_vert.png` tinted black (100% top → 0% at y=540) for readability.

```
│   ┌────────┐  Book Title                       display 45pt y=270   │
│   │ cover  │  Author Name                       27pt     y=400     │
│   │ 420×420│  Chapter 12 · Chapter Name       accent 27pt y=450    │
│   │ x=180  │                                                        │
│   │ y=330  │  ━━━━━━━━━━━━━━━━━━●━━━━━━ scrubber 1170×6  y=540     │
│   └────────┘  1:02:14                        31:28 left  24pt y=566 │
│              [◀◀30] [prev] [ ▶/⏸ 120 ] [next] [30▶▶] [≡ Chapters]   │ y=660
│              Skip back 30 seconds          caption 21pt y=780      │
```
- Control row y=660: buttons 96×96 (play/pause 120×120), icon 60, gap 36; Chapters button has icon + 24pt label. Caption label y=780 names the focused control ("Skip back 30 seconds") — doubles as accessibility text for icon buttons.
- Scrubber: track 1170×6 (`surface/2`/9-slice), accent fill, 24×24 handle visible when focused. Elapsed left / "−31:28" right, `body-s`.
- **D-pad map:** Up/Down toggles focus Scrubber ↔ Controls. Left/Right on Controls moves between buttons; on Scrubber seeks ±10s (hold to repeat). OK: play/pause toggles; on Scrubber opens Chapters; on prev/next = previous/next track. ◀◀/▶▶ = ±30s from anywhere. Play/Pause hardware key = toggle anywhere. `*` = options menu.
- **Chapters overlay** (from Scrubber-OK): `scrim` 72% + panel 720×840 at (600, 120), radius 8: header `h2` "Chapters", rows 96 tall: index + name (`body-s`) + "32:14 / 45:10" (`caption` right). Current chapter marked with accent ▶ + accent text. OK seeks & closes; Back closes.
- **Options menu** (`*`): centered dialog 600×540: **Sleep timer** (Off · 15 min · 30 min · 60 min · End of chapter) and **Playback speed** (0.5–2.0×). Focus ring as §3; Back closes.
- **Ambient/sleep overlay:** after **10s** without input the full UI fades (300ms) to a minimal strip — cover 96×96 + "Title · Chapter name" `body-s` + 6px progress line — at y=936, right-aligned to the 1860 safe edge, over `scrim/soft` 45%. After 30s more it fades out entirely (background + audio only) so burn-in-sensitive TVs rest. Any key restores the full UI (300ms). A set sleep timer shows a moon icon + remaining time on the strip.
- Progress sync: `POST /api/session/{id}/sync` every 15s while playing, plus on pause, seek, chapter jump, and Back/exit. Success → silent; failure → toast "Progress not saved. It will retry."
- Buffering: spinner 48 + "Buffering…" `body-s` centered; controls disabled (no ring travel).

## 7. Reusable components

| Component | Spec |
|---|---|
| **BookCard** | 300×390. `Poster` 300×300 `scaleToFit` (letterbox on `surface/1`), `loadWidth/loadHeight=300`; title `body-s` 1 line; author `caption`. Focus: ring around poster only (308×308 rect at −4,−4), title → `#f2f2f2`, scale 1.04. No cover → placeholder: `surface/1` + book icon 96 (`#666666`) + title. Variant `wide` (480×240) for Continue Listening. |
| **Shelf/Row** | `RowList` row: label `h3` + meta `caption` right; `rowItemSize`/`rowItemSpacing` from §5.4; `floatingFocus` hop 200ms. |
| **ListItem** | 1800×132, 2 text lines + 36 chevron at x=1740, hairline below. Focus: `surface/1` fill + ring on inner 1776×116. |
| **Button** | Heights 96/72, min width 240, padding 36, radius 8 (9-slice tinted). Primary: accent fill + `on/accent` 24pt Medium. Secondary: `surface/1` + `#f2f2f2`. Ghost: transparent, underline appears on focus. Pressed: fill `accent/press` / `surface/2`, scale 0.97. |
| **ProgressBar** | Track 6px `surface/2` (9-slice), accent fill = width×progress. Animate width 150ms on change. Focused/handle variant: track 8px + 24×24 handle. |
| **Spinner** | 48×48 `AnimatedImage` APNG, `#bbbbbb`, centered in a `scrim/soft` overlay for blocking ops. |
| **Skeleton** | `#333333` `Rectangle`s matching the target layout (covers, text lines), opacity pulse 0.55↔0.80 / 800ms. Always skeleton-then-content; never blank screens. |
| **EmptyState** | Centered: 96 icon (`#666666`) + `h3` title + `caption` hint + optional "Refresh" button (§8 copy). |
| **Toast** | Bottom-center, y=936 h=84, radius 8, `surface/2` fill, icon 36 + `body-s` text. Variants: success (✓ `#4caf50`), error (`#ff5252`), info. 4s auto-dismiss (errors 6s), one at a time. |
| **ErrorInline** | 21pt `error` text + 36 icon, reserved-height zone above the primary button (never pushes layout). |
| **Keyboard + Field** | §5.2. Field = 1104×96 `surface/2`, 24pt text, caret, placeholder `text/disabled`, chevron ▸ at right; OK → Keyboard. |

## 8. Copy guidelines

- Voice: plain, calm, verb-first. Sentence case. No "Oops", no jargon (no "endpoint/token/API" — say "server" / "log in").
- Buttons ≤ 2 words: "Connect", "Log in", "Resume", "Start over", "Retry", "Refresh".
- Errors say what happened + what to do: "Couldn't reach the server. Check the address and try again." · "Wrong username or password." · "Playback failed. The file may be missing from the server."
- Empty states are one title + one hint: Home — "No libraries yet." / "Add libraries on the server, then press ✱ to refresh." Library — "No books in this library yet." Series — "No series in this library."
- Loading: prefer skeletons; say "Loading…" only with a spinner. Player buffering: "Buffering…".
- Numbers: durations "19h 42m" / "42m"; remaining "31:28 left"; progress "62% · Chapter 12".
- Keep titles ≤ 40 chars where possible (grid truncates at 1 line with `…`).
- Setup hint (Connect): "In your server's web app, copy the address from the address bar — for example, http://192.168.1.100:13378."

## 9. Accessibility

- Contrast (vs `#232323`): `text/primary` 13.4:1, `text/secondary` 8.3:1, `accent` 8.3:1, `error` 4.9:1, `warning` 6.5:1, `success` 5.7:1. Keep essential text ≥ 4.5:1, large text ≥ 3:1.
- Minimum text size 21pt (`caption`, tertiary only); anything essential ≥ 24pt; body 27pt.
- Focus is always visible and never lost: after any state change, move focus deterministically (e.g., empty shelf → rail; dialog close → opener). Ring 4px accent = 8.3:1 against background; it renders behind cards so it stays visible over cover art.
- No color-only meaning: errors pair icon + text; the focused player control is also named in text.
- Hit targets ≥ 72px (buttons 96, keycaps 108, cards 300).
- Hold-to-repeat on D-pad scrubbing and Delete; no double-press or gesture-only actions.
- Motion is short (≤300ms); loops limited to spinner/skeleton; nothing flashes.

## 10. Performance

- **Cover requests** (Roku cannot decode WebP — always pass `format=jpeg`):
  - Grid/shelf cards: `/api/items/{id}/cover?format=jpeg&width=300`
  - Detail/player: `…&width=480` · Series stacks reuse the 300px URL (same texture-cache entry).
  - Never request raw/original covers (up to 4096px). Send `Accept: image/jpeg`.
- Set `Poster.loadWidth/loadHeight` to the node size so textures decode downscale (300² ≈ 350KB vs 2048² ≈ 16MB); `loadSync=false`; `loadingBitmap` = 1×1 gray tinted `surface/1`.
- Virtualize: feed grids/rows in pages of ~50 `ContentNode`s, append on scroll; a full 2×5 grid page ≈ 3.5MB texture memory — well under limits.
- Reuse the same cover URL for the same book across screens so the firmware texture cache hits.
- Animate only `opacity`/`scale`/`translation` via field interpolators (GPU); never animate width per-frame or run render loops.
- Startup: splash `bg/base`; restore server URL + token from Registry and validate in the background (no Connect screen round-trip on a valid session; 401 → Login).
- Keep audio in a dedicated `AudioPlayer` (`roAudioNode`/`roAudioPlayer`) task so playback and progress ticks survive Back navigation and screensavers.
