' API helpers. CreateApiTask returns a configured ApiTask node. It is NOT
' attached to the scene graph; the caller must append it to a live screen,
' observe its "response" field, and remove it in the handler.

Function JsonEncode(value as Object) as String
    return FormatJson(value)
End Function

' Prefers the live global config (kept up to date by MainScene) and falls
' back to the registry when called outside a SceneGraph component scope.
Function GetApiConfig() as Object
    if m <> invalid and m.global <> invalid and m.global.config <> invalid then
        return m.global.config
    end if
    return GetConfig()
End Function

Sub MergeHeaders(target as Object, source as Object)
    if target = invalid or source = invalid then return
    for each key in source
        target[key] = source[key]
    end for
End Sub

' method: HTTP verb ("GET", "POST", "PATCH", ...)
' path:   path relative to the configured base URL, e.g. "/api/libraries"
' body:   associative array serialized as JSON, or invalid
' options: optional assocarray supporting:
'   auth       Boolean, default true
'   headers    assocarray of extra request headers
'   bodyString raw body string, overrides body
'   timeoutMs  Integer request timeout for async methods
Function CreateApiTask(method as String, path as String, body as Object, options as Object) as Object
    if options = invalid then options = {}
    if method = invalid or method = "" then method = "GET"
    if path = invalid then path = ""

    config = GetApiConfig()
    baseUrl = ""
    if config <> invalid and config.baseUrl <> invalid then
        baseUrl = NormalizeBaseUrl(config.baseUrl)
    end if

    fullUrl = baseUrl
    if path.Len() > 0 then
        if path.Left(1) <> "/" then fullUrl = fullUrl + "/"
        fullUrl = fullUrl + path
    end if

    headers = {}
    if options.headers <> invalid then MergeHeaders(headers, options.headers)

    useAuth = true
    if options.auth <> invalid then useAuth = options.auth
    if useAuth and config <> invalid and config.accessToken <> invalid and config.accessToken <> "" then
        headers["Authorization"] = "Bearer " + config.accessToken
    end if

    bodyString = ""
    if options.bodyString <> invalid then
        bodyString = options.bodyString
    else if body <> invalid then
        bodyString = JsonEncode(body)
    end if

    task = CreateObject("roSGNode", "ApiTask")
    task.url = fullUrl
    task.method = UCase(method)
    task.headers = headers
    task.body = bodyString
    if options.timeoutMs <> invalid then
        task.timeoutMs = options.timeoutMs
    end if
    task.control = "RUN"
    return task
End Function

' Convenience wrapper for endpoints that must not send a bearer token
' (login, token refresh).
Function CreatePublicApiTask(method as String, path as String, body as Object, options as Object) as Object
    if options = invalid then options = {}
    options.auth = false
    return CreateApiTask(method, path, body, options)
End Function
