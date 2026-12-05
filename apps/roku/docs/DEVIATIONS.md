# Deviations from DESIGN.md

Short, intentional differences in this MVP UI kit:

1. **System fonts instead of bundled Asap.** We do not package the Asap TTFs.
   `ThemeFont()` maps the type scale to Roku's fixed-size system fonts:

   | Style | Intended | System font |
   | --- | --- | --- |
   | `display`, `h1` | 45 / 39pt | `font:ExtraLargeSystemFont` |
   | `h2`, `h3` | 33 / 27pt | `font:LargeSystemFont` |
   | `body`, `body-s` | 27 / 24pt | `font:MediumSystemFont` |
   | `caption` | 21pt | `font:SmallSystemFont` |

   `ThemeSize()` still returns the intended pixel sizes for layout math, but
   rendered glyph sizes are approximate.

2. **Square button/card corners instead of 9-slice.** Roku's `Poster` 9-patch
   margins must be encoded in the PNG's right/bottom edge; `rounded_8.png` is
   generated as a plain tintable rounded tile and is used for the 24×24
   `ProgressBar` handle. Buttons and Continue cards render as square
   `Rectangle`/surface fills. This is the fallback allowed by the component
   spec.

3. **Spinner is a rotating PNG arc, not an APNG.** `LoadingOverlay` renders
   `spinner_arc.png` (270° arc) and rotates it with an `Animation` +
   `FloatFieldInterpolator`. Visual result matches the 48×48 arc, with no
   decoder dependence on animated PNG.

4. **Player icons at 60×60 are separate files.** Player controls should use
   `icon_play_60.png`, `icon_pause_60.png`, `icon_rewind30_60.png`,
   `icon_forward30_60.png`, `icon_prev_60.png`, `icon_next_60.png`, and
   `icon_chapters_60.png` instead of scaling the 48px files at runtime.

5. **Focus motion is immediate.** `BookCard`/`ContinueCard` switch ring, text
   color, and scale at once rather than interpolating over 150ms. The spinner
   loop is the only continuous animation in the shared kit.

6. **ProgressBar changes width immediately.** The fill width is updated on the
   `progress` field change; no 150ms width interpolation.

7. **LeftNav Now Playing item uses an icon, not a cover.** The binding `items`
   schema only carries `{ id, label, iconUri }`, and `nowPlayingTitle` is a
   string, so the Now Playing entry shows a headphones icon, the label
   “Now Playing”, and the title as a caption. It is inserted before Settings
   (or before Logout when there is no Settings item).

## App-level MVP deviations

8. **Native Roku keyboard dialog for text entry.** Connect, username, and
   password use the system `KeyboardDialog` instead of the custom on-screen
   keyboard in DESIGN.md §5.2. Password masking is applied through
   `keyboard.textEditBox.secureMode` when the firmware exposes it. This is
   reliable across Roku firmware and keeps the first version focused on
   playback.

9. **Playback stops when leaving the Player.** There is no persistent
   mini-player / “Now Playing” service in this MVP. The Player owns its `Audio`
   node; Back saves progress, stops audio, and returns to the origin screen. The
   LeftNav “Now Playing” slot is therefore not populated.

10. **No chapters overlay, sleep timer, or playback speed menu.** The Player
    shows the current chapter automatically and supports track skip and ±30 s
    seeking. DESIGN.md §6's chapters overlay, sleep timer, and speed options are
    future work.

11. **Books only.** Library browsing filters to `mediaType="book"`; podcast
    libraries are intentionally skipped in this MVP. Collections, authors,
    search, multi-user switching, and offline downloads are also out of scope.

12. **Direct-file streaming only.** The Player uses
    `/api/items/{id}/file/{ino}?token=...`. HLS/transcode sessions and formats
    Roku cannot decode directly (for example Ogg/Opus) are not supported; a
    playback error is shown instead.

13. **Initial focus is re-asserted after attach.** SceneGraph can drop focus set
    during a screen's `init` before the screen joins the scene. Screens create a
    one-shot 100 ms `Timer` that re-applies their initial focus. This is an
    implementation detail, not a visual change.

14. **Progress uses the media-progress endpoint.** Sync is
    `PATCH /api/me/progress/{itemId}` every 15 s and on pause/seek/track/exit,
    rather than the playback-session `/api/session/{id}/sync` endpoint. This
    keeps the client stateless and works with direct-file playback.

15. **Library grids load one page.** The Books tab requests up to 100 items
    (`limit=100&page=0`) and the Series tab up to 100 series. There is no
    infinite scroll yet; larger libraries show the first page only. The grid
    itself scrolls within that page.
