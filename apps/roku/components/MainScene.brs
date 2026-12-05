' Root scene: owns navigation state, the screen host, and startup auth check.
' Screen components are created by name at runtime; until they exist a visible
' placeholder is shown instead of crashing.

Sub init()
    InitNavigation(m.global)

    m.designWidth = 1920
    m.designHeight = 1080

    m.top.backgroundUri = ""
    m.top.backgroundColor = "0x0F1115FF"

    resolution = m.top.currentDesignResolution
    if resolution <> invalid and resolution.width <> invalid and resolution.height <> invalid then
        m.designWidth = resolution.width
        m.designHeight = resolution.height
    end if

    m.background = m.top.FindNode("background")
    if m.background <> invalid then
        m.background.width = m.designWidth
        m.background.height = m.designHeight
        m.background.color = "0x0F1115FF"
    end if

    m.screenHost = m.top.FindNode("screenHost")

    m.global.config = GetConfig()
    m.global.observeField("route", "onRouteChanged")

    DetermineStartRoute()
End Sub

Sub DetermineStartRoute()
    config = m.global.config
    if not IsConfigured(config) then
        m.global.route = "setup"
        return
    end if
    if not HasSession(config) then
        m.global.route = "login"
        return
    end if
    ValidateSession()
End Sub

Sub ValidateSession()
    task = CreateApiTask("GET", "/api/me", invalid, { auth: true, timeoutMs: 15000 })
    task.id = "validateSession"
    task.observeField("response", "onSessionValidated")
    m.top.AppendChild(task)
End Sub

Sub onSessionValidated()
    task = m.top.FindNode("validateSession")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok then
        m.global.route = "home"
        return
    end if

    code = 0
    if response <> invalid and response.code <> invalid then code = response.code

    config = m.global.config
    if code = 401 and config <> invalid and config.refreshToken <> invalid and config.refreshToken <> "" then
        RefreshSession()
        return
    end if

    if code = 401 then
        ReplaceRoute(m.global, "login", { message: "Your session has expired. Please log in again." })
    else
        ReplaceRoute(m.global, "login", { message: "Unable to reach the Audiobookshelf server. Check the address and try again." })
    end if
End Sub

Sub RefreshSession()
    config = m.global.config
    headers = { "x-refresh-token": config.refreshToken }
    task = CreatePublicApiTask("POST", "/auth/refresh", invalid, { headers: headers, timeoutMs: 15000 })
    task.id = "refreshSession"
    task.observeField("response", "onRefreshComplete")
    m.top.AppendChild(task)
End Sub

Sub onRefreshComplete()
    task = m.top.FindNode("refreshSession")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    config = m.global.config
    if response <> invalid and response.ok and response.json <> invalid then
        ApplyLoginPayload(config, response.json)
        m.global.config = config
        m.global.route = "home"
        return
    end if

    ReplaceRoute(m.global, "login", { message: "Your session has expired. Please log in again." })
End Sub

Sub onRouteChanged()
    route = m.global.route
    if route = invalid then route = ""

    host = m.screenHost
    if host = invalid then return

    host.RemoveChildrenIndex(host.GetChildCount(), 0)

    componentName = RouteToComponent(route)
    if componentName <> "" then
        screen = CreateObject("roSGNode", componentName)
        if screen <> invalid then
            screen.id = "screen"
            host.AppendChild(screen)
            screen.SetFocus(true)
            return
        end if
    end if

    ShowPlaceholder(route)
End Sub

Function RouteToComponent(route as String) as String
    mapping = {
        setup: "SetupScene"
        login: "LoginScene"
        home: "HomeScene"
        library: "LibraryScene"
        series: "SeriesScene"
        detail: "BookDetailScene"
        player: "PlayerScene"
    }
    if route <> invalid and mapping.DoesExist(route) then return mapping[route]
    return ""
End Function

Sub ShowPlaceholder(route as String)
    label = CreateObject("roSGNode", "Label")
    label.id = "placeholder"
    label.text = "Screen not available: " + SafeStr(route, "(unknown)")
    label.color = "0xFFFFFFFF"
    label.font = "font:LargeSystemFont"
    label.horizAlign = "center"
    label.vertAlign = "center"
    label.width = m.designWidth
    label.height = m.designHeight
    m.screenHost.AppendChild(label)
End Sub

' Startup problems are delivered through the login route's message param so the
' LoginScene can show them inline and they do not persist over Home.
