# Roku client interfaces

Contracts for screen-component lanes. Everything here is implemented in
`apps/roku/source/*.brs`, `components/ApiTask.*`, and `components/MainScene.*`.

## Critical: component scope

Each SceneGraph component has its own BrightScript scope. Functions in
`source/` are **not** automatically visible to components. Every screen XML
must import the shared files it uses:

```xml
<component name="HomeScene" extends="Group">
    <script type="text/brightscript" uri="pkg:/source/Config.brs" />
    <script type="text/brightscript" uri="pkg:/source/Session.brs" />
    <script type="text/brightscript" uri="pkg:/source/Api.brs" />
    <script type="text/brightscript" uri="pkg:/source/Navigation.brs" />
    <script type="text/brightscript" uri="pkg:/source/Format.brs" />
    <script type="text/brightscript" uri="pkg:/source/Theme.brs" />
    <script type="text/brightscript" uri="HomeScene.brs" />
    <children>...</children>
</component>
```

## Global fields (`m.global`)

Initialized once by `MainScene.init()` via `InitNavigation(m.global)`:

| field | type | meaning |
| --- | --- | --- |
| `route` | string | current route name (observed by `MainScene`) |
| `routeParams` | assocarray | parameters for the current route |
| `navStack` | array of `{ route, params }` | back stack, oldest first |
| `config` | assocarray | live config (see below) |

`config` shape:

```brightscript
{
    baseUrl: "http://192.168.1.10:3333"   ' normalized, no trailing slash
    username: "user"
    accessToken: "eyJ..."
    refreshToken: "abc..."
}
```

`MainScene` loads it with `GetConfig()` on startup and updates it after a token
refresh. Screens should read `m.global.config` (not the registry) for the
current token.

## Navigation API (`source/Navigation.brs`)

```brightscript
Sub InitNavigation(globalNode as Object)
Sub NavigateTo(globalNode as Object, route as String, params as Object)   ' push current, then go
Sub ReplaceRoute(globalNode as Object, route as String, params as Object) ' no push
Sub GoBack(globalNode as Object)                                           ' pop, or home if empty
```

Use `NavigateTo(m.global, "detail", { itemId: id })` from screens.
`MainScene` observes `m.global.route` and swaps the hosted component.

## Config / session API

`source/Config.brs`

```brightscript
Function GetRegistrySection() as Object          ' roRegistrySection("audiobookshelf")
Function GetConfig() as Object                    ' { baseUrl, username, accessToken, refreshToken }
Sub SaveConfig(config as Object)
Sub ClearConfig()
Function NormalizeBaseUrl(url as String) as String
```

`source/Session.brs`

```brightscript
Function BuildAuthHeaders(config as Object) as Object                 ' { Authorization: "Bearer ..." } or {}
Sub ApplyLoginPayload(config as Object, payload as Object)            ' writes tokens + registry
Function BuildMediaUrl(config as Object, contentUrl as String) as String
Function IsConfigured(config as Object) as Boolean                    ' baseUrl present
Function HasSession(config as Object) as Boolean                      ' accessToken present
```

`BuildMediaUrl` appends `?token=<accessToken>` (or `&token=`) because Roku's
media player cannot send request headers.

## API API (`source/Api.brs`)

```brightscript
Function JsonEncode(value as Object) as String
Function CreateApiTask(method as String, path as String, body as Object, options as Object) as Object
Function CreatePublicApiTask(method as String, path as String, body as Object, options as Object) as Object
```

- `path` is relative to the configured base, e.g. `"/api/libraries"`.
- `body` is an assocarray serialized to JSON, or `invalid` for none.
- `options` (may be `invalid`): `auth` (Boolean, default `true`), `headers`
  (assocarray), `bodyString` (raw string overriding `body`), `timeoutMs`
  (Integer).
- Returns a fully configured `ApiTask` node that is **not** in the scene tree.
- `CreatePublicApiTask` is the same with `auth: false` (use for `/login` and
  `/auth/refresh`).

### ApiTask usage pattern

The node must be attached to a live node (the screen root or scene) to run.
It is single-use: create → set fields → append → observe `response` → handle →
remove.

```brightscript
Sub loadLibraries()
    task = CreateApiTask("GET", "/api/libraries", invalid, { timeoutMs: 20000 })
    task.id = "librariesTask"
    task.observeField("response", "onLibraries")
    m.top.AppendChild(task)          ' m.top must be in the scene graph
End Sub

Sub onLibraries()
    task = m.top.FindNode("librariesTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok then
        libraries = response.json.libraries
        ' ... use libraries
    else
        ' response.code = HTTP status (0 for network failure)
        ' response.error = failure reason string
        ' response.body = raw response text
    end if
End Sub
```

`response` shape:

```brightscript
{
    ok: true/false          ' 2xx
    code: 200               ' HTTP status, 0 on network failure
    body: "..."             ' raw response text
    json: { ... }           ' parsed JSON when body starts with { or [, else invalid
    error: ""               ' failure/timeout reason, else ""
}
```

For authenticated calls, do not add the bearer header yourself; `CreateApiTask`
reads `m.global.config` (falling back to the registry) and adds it.

## Formatting API (`source/Format.brs`)

```brightscript
Function FormatDuration(seconds as Dynamic) as String        ' "1:05:09" / "5:09"
Function FormatDurationShort(seconds as Dynamic) as String    ' "12h 34m" / "34m 12s"
Function SafeStr(value as Dynamic, fallback as String) as String
Function GetProp(obj as Object, key as String, fallback as Dynamic) as Dynamic
Function TruncateText(text as String, maxChars as Integer) as String
```

All are safe on `invalid`/negative input.

## Routes and params

`MainScene` maps these route names to component names at runtime:

| route | component | `routeParams` |
| --- | --- | --- |
| `setup` | `SetupScene` | `{}` |
| `login` | `LoginScene` | `{ message: string (optional) }` |
| `home` | `HomeScene` | `{}` |
| `library` | `LibraryScene` | `{ libraryId: string, libraryName: string (optional), mediaType: string (optional) }` |
| `series` | `SeriesScene` | `{ libraryId: string, seriesId: string, seriesName: string (optional) }` |
| `detail` | `BookDetailScene` | `{ itemId: string, libraryId: string (optional) }` |
| `player` | `PlayerScene` | `{ itemId: string, libraryId: string (optional) }` |

Startup selection is owned by `MainScene`:

- not configured (`baseUrl` empty) → `setup`
- configured but no access token → `login`
- otherwise validate `GET /api/me`; on success → `home`; on 401 with a refresh
  token, refresh via `POST /auth/refresh`; on failure → error + `login`

Screens should navigate with `ReplaceRoute`/`NavigateTo` only in response to
user actions, not on their own init.

## Server API paths

All paths are appended to the normalized base URL (which may include a router
base path such as `http://host:3333/audiobookshelf`).

| purpose | request |
| --- | --- |
| Login | `POST /login`, `Content-Type: application/json`, `x-return-tokens: true`, body `{"username":u,"password":p}` |
| Refresh | `POST /auth/refresh`, header `x-refresh-token: <refreshToken>`, no body |
| Validate session | `GET /api/me` with `Authorization: Bearer <accessToken>` |
| Libraries | `GET /api/libraries` → `{ libraries: [...] }` |
| Library items | `GET /api/libraries/{libId}/items?limit=50&page=0&sort=...&desc=1` → `{ results, total, page, limit }` |
| Series | `GET /api/libraries/{libId}/series?limit=50&page=0` → `{ results, total }` |
| Item detail | `GET /api/items/{itemId}?expanded=1&include=progress` |
| Progress | `PATCH /api/me/progress/{itemId}` body `{"duration":N,"currentTime":N,"progress":0.0,"isFinished":false}` |
| Cover (no auth) | `{base}/api/items/{itemId}/cover?ts={updatedAt}` |

Login/refresh responses contain `.user.accessToken` and `.user.refreshToken`;
pass the whole JSON object to `ApplyLoginPayload(config, json)`.

Item detail includes `media.tracks[]` (`{ index, ino, duration, startOffset,
contentUrl, mimeType, codec, title }`), `media.chapters[]`, `media.metadata`,
and `userMediaProgress`. Build playable track URLs with
`BuildMediaUrl(m.global.config, track.contentUrl)`.

### Login example

```brightscript
Sub login(username as String, password as String)
    body = { username: username, password: password }
    task = CreatePublicApiTask("POST", "/login", body, {
        headers: { "x-return-tokens": "true" },
        timeoutMs: 20000
    })
    task.id = "loginTask"
    task.observeField("response", "onLogin")
    m.top.AppendChild(task)
End Sub

Sub onLogin()
    task = m.top.FindNode("loginTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        config = m.global.config
        ApplyLoginPayload(config, response.json)
        m.global.config = config
        ReplaceRoute(m.global, "home", {})
    else
        ' show response.error / response.code
    end if
End Sub
```

### Minimal GET

```brightscript
Sub loadItems(libraryId as String)
    path = "/api/libraries/" + libraryId + "/items?limit=50&page=0"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "itemsTask"
    task.observeField("response", "onItems")
    m.top.AppendChild(task)
End Sub
```

## Media playback

Roku cannot attach headers to media URLs. Use:

```brightscript
url = BuildMediaUrl(m.global.config, track.contentUrl)
' -> http://host:3333/api/items/<id>/file?token=<accessToken>
```

Cover art is public and needs no token: `{base}/api/items/{itemId}/cover?ts=...`.
