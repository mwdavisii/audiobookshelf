# Audiobookshelf Roku client

A native BrightScript / SceneGraph client for a self-hosted
[Audiobookshelf](https://www.audiobookshelf.org/) server. It lives entirely
under `apps/roku` and does not modify or depend on the repository's web client
or server code.

## Status: playback-focused MVP

Implemented:

- **Connect** — enter the server base URL, probe `GET /api/me` (a `401` is the
  expected "server is reachable" response), and persist it in the Roku registry.
- **Login** — username/password via `POST /login` with `x-return-tokens: true`;
  access/refresh tokens are stored and refreshed on startup when needed.
- **Home** — a persistent left rail plus *Continue Listening* (wide cards,
  progress and "time left") and one shelf per book library.
- **Library** — 5×3 poster grid with **Books / Series** tabs; lazy-loaded series
  list; empty/loading/error states.
- **Series** — grid of the books in a selected series.
- **Book detail** — cover, author/narrator/series/duration metadata, HTML-stripped
  description, progress/chapter line, and **Resume / Play** + **Start over**.
- **Player** — full-screen audio playback with a backdrop cover, title/author/
  chapter, scrubber with elapsed/remaining, five controls (rewind 30 s, previous
  track, play/pause, next track, forward 30 s), hardware Play/Pause and
  Rewind/Fast-forward keys, and ±10 s with Up/Down.
- **Progress sync** — `PATCH /api/me/progress/{itemId}` every 15 s while playing
  and on pause, seek, track change, completion, and Back.
- **10-foot dark UI** — shared theme, focus rings, generated icons/splash, and
  safe-area layout from `docs/DESIGN.md`.

Not in this MVP (see `docs/DEVIATIONS.md`):

- podcasts/episodes, collections, authors, search, multi-user switching
- a persistent "Now Playing" mini-player (audio stops when leaving Player)
- chapters overlay, sleep timer, playback speed, offline downloads
- HLS/transcoding (direct-file streaming only) and Ogg/Opus playback

## Requirements

- **Build:** Node 20+ and npm. BrightScript/SceneGraph is compiled with
  [BrighterScript](https://github.com/rokucommunity/brighterscript); no Roku SDK
  is needed to build.
- **Run:** a Roku device on the same network as the Audiobookshelf server, with
  developer mode enabled for sideloading.
- **Server:** book libraries (`mediaType: "book"`) containing audio Roku can
  decode directly: MP3, M4A/M4B/MP4 (AAC), AAC, FLAC, WAV. Ogg/Opus and
  transcoded HLS streams are not supported by this MVP.

## Build and package

```bash
cd apps/roku
npm install
npm run build      # validate + transpile (no zip; uses bsconfig createPackage:false)
npm run watch      # rebuild on change
npm run package    # out/audiobookshelf-roku.zip
npm run lint       # bslint
```

`out/` is git-ignored. The package is a normal Roku zip for sideloading or
private-channel publishing.

## Sideloading

1. On the Roku, enable developer mode (from the home screen press
   **Home ×3, Up ×2, Right, Left, Right, Left, Right**), note the device IP and
   the developer password you set, and enable **Installer**.
2. Build the package: `cd apps/roku && npm install && npm run package`.
3. Open `http://<roku-ip>` in a browser, sign in with the developer credentials,
   choose **Upload**, and install `out/audiobookshelf-roku.zip`.
4. Launch **Audiobookshelf** from the Roku home screen.

For a retail/private channel, host the zip through the Roku Developer Dashboard
or your own update feed. Use HTTPS for the Audiobookshelf server in that case.

## Server address

Enter the full base URL, including scheme and any reverse-proxy/router base
path, **without a trailing slash**:

- `http://192.168.1.100:13378`
- `https://abs.example.com/audiobookshelf`

The client builds requests as `{base}/api/...` and `{base}/login`. If your
server uses a non-default `ROUTER_BASE_PATH`, include it in the base URL.

Notes:

- The probe and all API calls go directly from the Roku to the server. There is
  no cloud relay; both devices must be able to reach each other.
- HTTPS uses Roku's CA bundle (`common:/certs/ca-bundle.crt`). Self-signed
  certificates are not accepted.
- Roku cannot attach request headers to media URLs, so the access token is
  appended as `?token=` for `/api/items/{id}/file/{ino}`. Keep the token lifetime
  in mind if you use a reverse proxy that logs query strings.

## Architecture

```
apps/roku/
  manifest                  Roku key/value manifest (runtime)
  manifest.json             JSON mirror for tooling
  bsconfig.json             BrighterScript build configuration
  source/
    main.brs                roSGScreen bootstrap
    Config.brs              registry-backed config
    Session.brs             auth headers, login payload, media URLs
    Api.brs                 ApiTask factory + JSON encode
    Navigation.brs          global-node routing + back stack
    Format.brs              duration/text helpers
    Theme.brs               design tokens, fonts, cover URLs
  components/
    MainScene.*             root scene: routing + startup auth/refresh
    ApiTask.*               background HTTP worker (Task)
    SetupScene, LoginScene
    HomeScene
    LibraryScene, SeriesScene, BookDetailScene
    PlayerScene
    shared kit: BookCard, ContinueCard, FocusButton, ProgressBar,
                LoadingOverlay, EmptyState, LeftNav, ScreenHeader,
                TextField, SeriesListItem
  images/                   generated icons + UI assets (sources in images/src)
  assets/                   app icon + splash (sources are the SVGs here)
  docs/                     DESIGN, COMPONENTS, INTERFACES, DEVIATIONS, TESTING
```

### HTTP and auth

`ApiTask` is a `Task` node that runs one request off the render thread and
publishes `{ ok, code, body, json, error }`. Screens create a task, observe
`response`, append it to the live screen, and remove it in the handler.

- API requests use `Authorization: Bearer <accessToken>`.
- Login and refresh use `CreatePublicApiTask` (no bearer).
- Media URLs use `BuildMediaUrl()` because Roku's media player cannot send
  headers.
- Covers use `CoverUrl()`, which always requests `format=jpeg&width=...`
  because Roku cannot decode WebP.

### API endpoints used

| Purpose | Request |
| --- | --- |
| Login | `POST /login` (`x-return-tokens: true`) |
| Refresh | `POST /auth/refresh` (`x-refresh-token`) |
| Validate session | `GET /api/me` |
| Libraries | `GET /api/libraries` |
| Continue Listening | `GET /api/me/items-in-progress?limit=20` + `GET /api/me/progress` |
| Library books | `GET /api/libraries/{id}/items?limit=100&page=0&sort=media.metadata.title` |
| Library series | `GET /api/libraries/{id}/series?limit=100&page=0&sort=name` |
| Series books | `GET /api/libraries/{id}/series/{seriesId}` |
| Item detail | `GET /api/items/{id}?expanded=1&include=progress` |
| Audio bytes | `GET /api/items/{id}/file/{ino}?token=...` |
| Progress | `PATCH /api/me/progress/{id}` |
| Cover | `GET /api/items/{id}/cover?format=jpeg&width=...` |

## Development notes

- Component scripts have isolated scopes. Every component XML must import the
  `pkg:/source/*.brs` helpers it uses (see `docs/INTERFACES.md` and
  `docs/COMPONENTS.md`).
- The BrightScript Simulator (brs-desktop) runs on this Linux workstation and is
  wired up in `.vscode/launch.json`; it covers screen flow and runtime errors
  but is still beta for SceneGraph. Use it for fast iteration, then verify on a
  physical device. See `docs/TESTING.md`.
- Regenerate UI assets with `images/src/render.sh`. App icons/splash are
  generated from `assets/*.svg` (commands in `docs/DEVIATIONS.md` / below).

```bash
cd apps/roku/assets
rsvg-convert -w 290  -h 218  icon.svg   -o icon_focus_hd.png
rsvg-convert -w 436  -h 327  icon.svg   -o icon_focus_fhd.png
rsvg-convert -w 1280 -h 720  splash.svg -o splash_hd.png
rsvg-convert -w 1920 -h 1080 splash.svg -o splash_fhd.png
```

## Documentation

- `docs/DESIGN.md` — 10-foot UI/UX spec (tokens, wireframes, focus, copy).
- `docs/COMPONENTS.md` — shared component fields, events, and usage.
- `docs/INTERFACES.md` — foundation contract (globals, helpers, API usage).
- `docs/DEVIATIONS.md` — intentional differences from the design spec.
- `docs/TESTING.md` — build checks, simulator workflow, and an on-device test
  checklist.

## License

GPL-3.0, matching the repository (`/LICENSE`).
