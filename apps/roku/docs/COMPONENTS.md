# Shared UI kit

Reusable SceneGraph components and design tokens for the Audiobookshelf Roku
client. Every component is `extends="Group"` and lives under `components/`.

**Scope reminder:** SceneGraph components do not auto-import `source/`. Each
component XML imports `pkg:/source/Theme.brs` (and `Format.brs` where it formats
text) itself. Screen components should do the same for any helpers they use.

## Theme API (`source/Theme.brs`)

```brightscript
Function Theme() as Object                 ' cached { colors, sizes, radii, spacing, fonts }
Function ThemeColor(name as String) as String
Function ThemeFont(style as String) as String
Function ThemeSize(name as String) as Float
Function CoverUrl(config as Object, itemId as String, width as Integer) as String
```

- Colors are `0xRRGGBBAA` strings. Canonical names use DESIGN.md tokens
  (`"bg/base"`, `"surface/1"`, `"accent"`, `"text/primary"`, `"focus/ring"`,
  `"scrim"`, …); camel-case aliases (`"surface1"`, `"textPrimary"`, …) also work.
- `ThemeFont` returns a Roku system-font shortcut (`font:ExtraLargeSystemFont`,
  `font:LargeSystemFont`, `font:MediumSystemFont`, `font:SmallSystemFont`) for
  `display`, `h1`, `h2`, `h3`, `body`, `body-s`, `caption`.
- `ThemeSize` returns the intended FHD pixel size. Common names: `margin` 60,
  `titleSafe` 87, `navWidth` 240, `buttonHeight` 96, `buttonSmall` 72,
  `fieldHeight` 96, `card` 300, `cardWide` 480, `cardWideHeight` 240, `gutter` 24,
  `gridGutter` 30, `detailCover` 480, `playerCover` 420.
- `CoverUrl` always adds `format=jpeg&width=<n>` because Roku cannot decode
  WebP. Covers are public and need no token:

```brightscript
coverUrl = CoverUrl(m.global.config, item.id, 300)
```

## Focus contract

- `BookCard`, `ContinueCard`, `ProgressBar`, and `EmptyState` are visual only.
  Their parent may set the `focused` field for cards, but they do not take real
  focus and have no key handling.
- `FocusButton`, `LeftNav`, and `ScreenHeader` are interactive. The parent must:
  1. set their `focused` / `backFocused` field to render the focus treatment;
  2. call `setFocus(true)` on the component when it should receive remote keys.
- Their `onKeyEvent` returns `true` only for keys they consume (OK, and Up/Down
  on `LeftNav`).
- Event fields are sticky. Reset `selected`, `navSelected`, or `backPressed`
  after handling them so the next press produces another change.

## BookCard

300×390 grid/shelf card. Also intended as a `RowList`/`MarkupGrid`
`itemComponent`, in which case the list supplies `itemContent` automatically.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `itemContent` | node | — | ContentNode with `title`, `description`, `id`, `coverUrl`, `progress`, `authorText` |
| `focused` | boolean | false | Parent-set focus treatment |
| `cardWidth` | float | 300 | Poster width; title/author below |
| `cardHeight` | float | 390 | Card height |
| `showAuthor` | boolean | true | Hide the author line if false |

- Poster uses `coverUrl`; if empty, `pkg:/images/placeholder_cover.png`.
- Focus: 4px accent ring behind the poster + title brightens + 1.04 scale.
- No key handling.

```xml
<BookCard id="card" itemContent="itemNode" focused="true" cardWidth="300" cardHeight="390" />
```

As a grid/list item component:

```xml
<RowList id="shelf" itemComponentName="BookCard"
         rowItemSize="[[300,390]]" rowItemSpacing="[[24,0]]" />
```

## ContinueCard

480×240 wide card for the Home “Continue Listening” shelf.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `itemContent` | node | — | Same shape as BookCard plus `subtitle` and `progress` (0..1) |
| `focused` | boolean | false | Parent-set focus treatment |

- `surface/1` background, 240×240 cover left, right column: title (`body-s`),
  author (`caption`), 6px progress bar, subtitle (`caption`).
- Focus: 4px accent ring behind the card + title brightens.
- Also usable as a `RowList`/`MarkupGrid` `itemComponent`; the list supplies
  `itemContent`. No key handling.

```xml
<ContinueCard id="continueCard" itemContent="itemNode" focused="false" />
```

```xml
<RowList id="continueShelf" itemComponentName="ContinueCard"
         rowItemSize="[[480,240]]" rowItemSpacing="[[24,0]]" />
```

## FocusButton

Primary/secondary/ghost button with optional icon.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `text` | string | `""` | Button label |
| `variant` | string | `primary` | `primary`, `secondary`, or `ghost` |
| `focused` | boolean | false | Parent-set focus treatment |
| `disabled` | boolean | false | Dims and removes from the focus chain |
| `buttonWidth` | float | 240 | Button width |
| `buttonHeight` | float | 96 | Use 72 for a small button |
| `iconUri` | string | `""` | Optional monochrome icon |
| `iconSize` | float | 36 | Rendered icon size (48/60 for the Player controls) |
| `selected` | boolean | false | **Event:** set true on OK while focused |

- Primary: accent fill + `on/accent` text. Secondary: `surface/1` + primary
  text. Ghost: transparent, accent underline when focused.
- Focus ring is a 4px accent border. Disabled buttons set `focusable=false`,
  dim to 40%, and ignore OK.
- Parent should reset `selected=false` after handling it.

```xml
<FocusButton id="connectButton" text="Connect" variant="primary"
             buttonWidth="300" buttonHeight="96" />
```

```brightscript
m.connectButton = m.top.FindNode("connectButton")
m.connectButton.observeField("selected", "onConnectSelected")
m.connectButton.focused = true
m.connectButton.setFocus(true)
```

## TextField

Single-line field used by Connect and Login. The parent opens a native
`KeyboardDialog` on OK.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `value` | string | `""` | Current text |
| `placeholder` | string | `""` | Shown when empty |
| `focused` | boolean | false | Parent-set focus ring |
| `secure` | boolean | false | Masks the value with `*` |
| `fieldWidth` | float | 1104 | |
| `fieldHeight` | float | 96 | |
| `selected` | boolean | false | **Event:** set true on OK while focused |

## ProgressBar

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `progress` | float | 0 | Clamped to 0..1 |
| `barWidth` | float | 400 | Track width |
| `barHeight` | float | 6 | Use 8 for a focused scrubber |
| `showHandle` | boolean | false | 24×24 accent handle at the fill end |

- Track `surface/2`, fill `accent`. No input.

```xml
<ProgressBar id="progress" progress="0.62" barWidth="1170" barHeight="6" />
```

## LoadingOverlay

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `visible` | boolean | false | Inherited Node field; set true to show |
| `message` | string | `"Loading…"` | Caption below the spinner |
| `overlayWidth` | float | 1920 | Scrim width |
| `overlayHeight` | float | 1080 | Scrim height |

- Full-parent 72% scrim, rotating 48×48 arc (field-interpolated `rotation`),
  message below. Animation starts/stops with `visible`.
- No input.

```xml
<LoadingOverlay id="loading" visible="false" message="Loading…" />
```

## EmptyState

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `title` | string | `""` | `h3` title |
| `hint` | string | `""` | `caption`, wraps to 2 lines |
| `iconUri` | string | `""` | Optional 96×96 icon, tinted `text/disabled` |

- 600×300 centered block. No input.

```xml
<EmptyState id="empty" title="No books in this library yet."
            hint="Press ✱ to refresh." iconUri="pkg:/images/icon_book.png" />
```

## LeftNav

240×1080 persistent Home rail.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `items` | array | `[]` | Array of `{ id, label, iconUri }` |
| `focusedIndex` | integer | 0 | Index into the rendered list (includes Now Playing) |
| `activeId` | string | `""` | Id drawn in accent text |
| `nowPlayingTitle` | string | `""` | If non-empty, inserts an item `id="nowplaying"` before Settings |
| `navSelected` | string | `""` | **Event:** id selected with OK |

- `surface/0` rail with a 2px right hairline, wordmark, 240×108 items, 48px
  icons at x=36 and labels at x=100.
- Focus: `surface/1` fill + 4px accent left bar + primary text. Active item uses
  accent text. Up/Down clamp at the ends; OK publishes `navSelected`.
- `logout` items are pinned at y=912. A Now Playing item shows a headphones
  icon, the label “Now Playing”, and the title as a caption.
- Parent must call `setFocus(true)` and keep `focusedIndex` in sync. Reset
  `navSelected` to `""` after handling it.

```xml
<LeftNav id="nav" activeId="home" nowPlayingTitle="The Expanse" />
```

```brightscript
m.nav = m.top.FindNode("nav")
m.nav.items = [
    { id: "home", label: "Home", iconUri: "pkg:/images/icon_home.png" }
    { id: "libraries", label: "Libraries", iconUri: "pkg:/images/icon_library.png" }
    { id: "settings", label: "Settings", iconUri: "pkg:/images/icon_settings.png" }
    { id: "logout", label: "Logout", iconUri: "pkg:/images/icon_logout.png" }
]
m.nav.observeField("navSelected", "onNavSelected")
m.nav.focusedIndex = 0
m.nav.setFocus(true)
```

## ScreenHeader

108px screen header with optional back button.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `title` | string | `""` | `h1` title at local x=96 |
| `showBack` | boolean | true | Show the 72×72 back button |
| `backFocused` | boolean | false | Parent-set focus treatment |
| `headerWidth` | float | 1800 | Header width / hairline width |
| `backPressed` | boolean | false | **Event:** set true on OK while back is focused |

- Back button is at local `(0,18)`; screen parent positions the header at x=60.
- Focus ring is a 4px accent border around the 72×72 back target.
- Parent must call `setFocus(true)` when the back button should receive input,
  and reset `backPressed=false` after navigating.

```xml
<ScreenHeader id="header" title="Library" showBack="true" headerWidth="1800" />
```

```brightscript
m.header = m.top.FindNode("header")
m.header.observeField("backPressed", "onBackPressed")
m.header.backFocused = true
m.header.setFocus(true)
```

## SeriesListItem

Row for the Library **Series** tab. Intended as a `RowList` item component.

| Field | Type | Default | Notes |
| --- | --- | --- | --- |
| `itemContent` | node | — | ContentNode with `title`, `description`, `id`, `coverUrl` |
| `focused` | boolean | false | Parent-set focus (direct use) |
| `focusPercent` | float | 0 | RowList-supplied focus animation value |
| `rowWidth` | float | 1800 | |
| `rowHeight` | float | 132 | |

- 96×96 stacked cover thumb, series name, meta caption, chevron at the right.
- Focus: `surface/1` fill + 4px accent ring; driven by `focusPercent` (or
  `focused` when used directly). No key handling.

## Images (`images/`)

Generated from `images/src/*.svg` with `images/src/render.sh` (`rsvg-convert`).
All icons are white/monochrome for `Poster.blendColor` tinting.

| Asset | Size | Usage |
| --- | --- | --- |
| `rounded_8.png` | 24×24 | Rounded handle / small rounded surfaces |
| `grad_vert.png` | 16×160 | White→transparent vertical gradient (tint black) |
| `spinner_arc.png` | 48×48 | Loading spinner arc |
| `placeholder_cover.png` | 300×300 | Missing-cover placeholder |
| `icon_*.png` | 48×48 | Standard icons |
| `icon_{play,pause,rewind30,forward30,prev,next,chapters}_60.png` | 60×60 | Player control icons |

Regenerate everything with:

```bash
cd apps/roku && images/src/render.sh
```
