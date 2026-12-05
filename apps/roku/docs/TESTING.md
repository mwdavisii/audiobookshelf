# Testing the Roku client

Verification has three parts:

1. **Build-time** (runs anywhere): `bsc` parses BrightScript, validates
   SceneGraph XML/component references, and stages a package. `bslint` adds
   static checks.
2. **Simulator** (brs-desktop, runs on this Linux workstation): deploy and
   exercise the UI without hardware. Good for screen flow, focus, layout, and
   BrightScript runtime errors; not a substitute for a device.
3. **On-device** (requires a Roku): sideload the package and run the manual
   checklist below. Roku's debug console (`telnet <roku-ip> 8085`) shows `print`
   output and runtime errors.

## Build checks

```bash
cd apps/roku
npm install
npm run build      # bsc; exit 0 and no errors
npm run lint       # bslint; exit 0
npm run package    # out/audiobookshelf-roku.zip
unzip -l out/audiobookshelf-roku.zip | head
```

Expected in the package: `manifest`, `source/*.brs`, `components/*.xml/.brs`,
`assets/*.png`, `images/*.png`. `node_modules`, `docs`, `manifest.json`, and
`package.json` are not packaged.

## Simulator (brs-desktop)

`apps/roku/.vscode/launch.json` targets the BrightScript Simulator
(brs-desktop). Start the simulator, open `apps/roku` in VS Code, and run
**BrightScript: brs-desktop (simulator)** (F5). It packages the app, uploads it
to the simulator, and attaches the VS Code debug console.

The simulator exposes Roku-compatible services on localhost:

| Service | Port |
| --- | --- |
| Web app installer | 8081 |
| ECP (REST + ECP-2 WebSocket) | 8060 |
| BrightScript console | 8085 |
| Debug server | 8080 |

To deploy without VS Code:

```bash
cd apps/roku
npm run package
curl --digest -u rokudev:rokudev \
  -F 'filefield=@out/audiobookshelf-roku.zip;type=application/zip' \
  http://127.0.0.1:8081/plugin_install
curl -d '' http://127.0.0.1:8060/launch/dev
telnet 127.0.0.1 8085     # print output and runtime errors
```

The installer password is `rokudev` by default. The installer runs on 8081
because binding port 80 needs extra privileges on Linux; both the port and the
password can be changed under Settings → Services in the simulator.

Treat simulator results as a fast smoke test. SceneGraph support is still beta,
rendering/focus/animation timing and performance differ from hardware, and audio
playback depends on the host's codecs. Run the manual checklist on a real Roku
before release.

## Manual checklist

### Connect

- [ ] First launch (clear app data / reinstall) opens **Connect**.
- [ ] Invalid address (`http://10.0.0.1:9`) shows
      "Couldn't reach the server. Check the address and try again."
- [ ] Address of a non-Audiobookshelf web server shows the "didn't look like an
      Audiobookshelf server" message.
- [ ] Correct address with a router base path
      (`http://host:3333/audiobookshelf`) advances to **Login**.
- [ ] Back on Connect exits the channel.
- [ ] Relaunching the app remembers the address.

### Login

- [ ] Wrong password shows "Wrong username or password." inline.
- [ ] Correct credentials advance to **Home** and the username is remembered.
- [ ] Back returns to **Connect**.
- [ ] Relaunching a logged-in app goes straight to Home (no Connect/Login flash).
- [ ] If the access token is expired but the refresh token is valid, startup
      refreshes silently and reaches Home.
- [ ] Stop the server and relaunch; the login screen shows the server-unreachable
      message.

### Home

- [ ] Left rail shows Home / Libraries / Settings / Logout.
- [ ] **Continue Listening** appears when at least one book is in progress;
      subtitle shows the remaining time and the progress bar matches.
- [ ] Finished books (≥95%) are not in Continue Listening.
- [ ] One shelf per book library; the right-aligned count is correct.
- [ ] Left/Right moves between the rail and shelves; Up/Down moves between
      shelves; the content column scrolls so the focused shelf stays on screen.
- [ ] Selecting a card opens **Book detail**; Back returns to Home.
- [ ] Settings opens a modal with the server URL and Version; Back or **Close**
      dismisses it.
- [ ] Logout clears the session and returns to **Connect**.
- [ ] `*` refreshes.
- [ ] Stop the server and press `*`: an inline retry message appears without
      losing the already-loaded shelves.

### Library and Series

- [ ] Library grid shows 5 columns of covers with title/author; focus ring/native
      highlight is visible.
- [ ] Down scrolls; Left at the first column and Up at the first row move focus
      to the tabs/header appropriately.
- [ ] OK on the first item and on any other item opens detail (no dead first
      item).
- [ ] **Series** tab lazy-loads the series list; rows show a thumbnail, name,
      and book count; OK opens the series grid.
- [ ] Series grid opens Book detail; Back returns to the series grid.
- [ ] Back from Library returns to Home.
- [ ] Long titles truncate with an ellipsis instead of overflowing.
- [ ] Empty library shows "No books in this library yet."; empty series tab
      shows "No series in this library."

### Book detail

- [ ] Cover, title, author, narrator, series/sequence, duration, track count,
      and published year render correctly.
- [ ] HTML in the description is stripped and wraps to at most four lines.
- [ ] Unstarted book shows a single **Play** button.
- [ ] In-progress book shows **Resume** plus **Start over**, with
      "N% · Chapter … — … left".
- [ ] Resume opens the Player at the saved position.
- [ ] Start over opens the Player at 0:00.
- [ ] Back returns to the origin screen (Home, Library, or Series).

### Player

- [ ] Cover, title, author, and current chapter render; the chapter updates as
      playback crosses chapter boundaries.
- [ ] Play/pause toggles with OK on the control and with the hardware Play/Pause
      key.
- [ ] Rewind/Fast-forward buttons and hardware keys seek ±30 s and clamp at
      0 / end.
- [ ] Previous track restarts the current track when >5 s in, otherwise moves to
      the previous track. Next track advances; finishing the last track marks the
      book finished.
- [ ] Elapsed/remaining and the scrubber update during playback.
- [ ] Up/Down seek ±10 s; Left/Right move focus between the five controls and the
      caption names the focused control.
- [ ] Back stops audio, saves the final position, and returns to detail.
- [ ] Re-opening the book shows Resume at approximately the saved position.
- [ ] After a few minutes, `GET /api/me/progress` on the server shows the updated
      `currentTime`.
- [ ] A missing/unsupported file shows "Playback failed. The file may be missing
      from the server." and Back still works.

### Robustness

- [ ] Very long book/library/series names do not overlap adjacent UI.
- [ ] Books with no cover show the placeholder.
- [ ] A server with only podcast libraries shows the Home empty state.
- [ ] Killing the server mid-session produces inline errors, not a crash.
- [ ] Rapid Back presses do not leave a blank screen or duplicate audio.

## Known limitations to expect

See `docs/DEVIATIONS.md`. In particular: audio stops when leaving the Player,
podcasts are not supported, no chapters overlay/sleep timer/speed control, and
only direct-playable audio formats work.
