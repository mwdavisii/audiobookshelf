' Global-node based routing. Each value in m.global is a SceneGraph field
' (not a plain AA) so components can observe route changes:
'   route       string
'   routeParams assocarray
'   navStack    array of { route, params }
'   config      assocarray (see Config.brs)

Sub InitNavigation(globalNode as Object)
    if globalNode = invalid then return

    if not globalNode.HasField("route") then
        globalNode.AddField("route", "string", false)
        globalNode.route = ""
    end if

    if not globalNode.HasField("routeParams") then
        globalNode.AddField("routeParams", "assocarray", false)
        globalNode.routeParams = {}
    end if

    if not globalNode.HasField("navStack") then
        globalNode.AddField("navStack", "array", false)
        globalNode.navStack = []
    end if

    if not globalNode.HasField("config") then
        globalNode.AddField("config", "assocarray", false)
        globalNode.config = {}
    end if
End Sub

' Pushes the current route/params then switches to the new route.
Sub NavigateTo(globalNode as Object, route as String, params as Object)
    if globalNode = invalid then return

    currentParams = globalNode.routeParams
    if currentParams = invalid then currentParams = {}

    stack = globalNode.navStack
    if stack = invalid then stack = []
    stack.Push({ route: globalNode.route, params: currentParams })
    globalNode.navStack = stack

    if params = invalid then params = {}
    globalNode.routeParams = params
    globalNode.route = route
End Sub

' Switches route without touching the back stack (used for startup, login,
' logout, and other flows that should not be reversible).
Sub ReplaceRoute(globalNode as Object, route as String, params as Object)
    if globalNode = invalid then return
    if params = invalid then params = {}
    globalNode.routeParams = params
    globalNode.route = route
End Sub

Sub GoBack(globalNode as Object)
    if globalNode = invalid then return

    stack = globalNode.navStack
    if stack = invalid then stack = []
    if stack.Count() = 0 then
        ReplaceRoute(globalNode, "home", {})
        return
    end if

    previous = stack.Pop()
    if previous = invalid then
        ReplaceRoute(globalNode, "home", {})
        return
    end if

    params = previous.params
    if params = invalid then params = {}
    globalNode.routeParams = params
    globalNode.route = previous.route
End Sub
