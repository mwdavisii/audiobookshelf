' Session/token helpers. All functions operate on the config associative array
' returned by GetConfig() and keep the registry in sync when tokens change.

Function BuildAuthHeaders(config as Object) as Object
    headers = {}
    if config <> invalid and config.accessToken <> invalid and config.accessToken <> "" then
        headers["Authorization"] = "Bearer " + config.accessToken
    end if
    return headers
End Function

' Writes tokens from a login/refresh response into config and the registry.
' A missing refreshToken in the payload preserves the existing one.
Sub ApplyLoginPayload(config as Object, payload as Object)
    if config = invalid or payload = invalid then return
    user = payload.user
    if user <> invalid then
        if user.accessToken <> invalid and user.accessToken <> "" then
            config.accessToken = user.accessToken
        end if
        if user.refreshToken <> invalid and user.refreshToken <> "" then
            config.refreshToken = user.refreshToken
        end if
    end if
    SaveConfig(config)
End Sub

' Builds a playable media URL. Roku's media player cannot attach request
' headers, so the access token is passed as a query parameter.
Function BuildMediaUrl(config as Object, contentUrl as String) as String
    if contentUrl = invalid then return ""
    baseUrl = ""
    token = ""
    if config <> invalid then
        if config.baseUrl <> invalid then baseUrl = NormalizeBaseUrl(config.baseUrl)
        if config.accessToken <> invalid then token = config.accessToken
    end if

    url = baseUrl
    if contentUrl.Len() > 0 then
        if contentUrl.Left(1) <> "/" then url = url + "/"
        url = url + contentUrl
    end if

    if token <> "" then
        separator = "?"
        if url.Instr("?") > 0 then separator = "&"
        url = url + separator + "token=" + token
    end if
    return url
End Function

Function IsConfigured(config as Object) as Boolean
    if config = invalid then return false
    return config.baseUrl <> invalid and config.baseUrl <> ""
End Function

Function HasSession(config as Object) as Boolean
    if config = invalid then return false
    return config.accessToken <> invalid and config.accessToken <> ""
End Function
