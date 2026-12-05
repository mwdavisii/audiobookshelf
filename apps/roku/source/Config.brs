' Persisted configuration for the Audiobookshelf Roku client.
' Values live in the Roku registry section "audiobookshelf".

Function GetRegistrySection() as Object
    return CreateObject("roRegistrySection", "audiobookshelf")
End Function

Function GetConfig() as Object
    section = GetRegistrySection()
    config = {
        baseUrl: ""
        username: ""
        accessToken: ""
        refreshToken: ""
    }
    keys = ["baseUrl", "username", "accessToken", "refreshToken"]
    for each key in keys
        if section.Exists(key) then
            value = section.Read(key)
            if value <> invalid then config[key] = value
        end if
    end for
    return config
End Function

Sub SaveConfig(config as Object)
    if config = invalid then return
    section = GetRegistrySection()
    keys = ["baseUrl", "username", "accessToken", "refreshToken"]
    for each key in keys
        if config[key] <> invalid then
            section.Write(key, config[key])
        end if
    end for
    section.Flush()
End Sub

Sub ClearConfig()
    section = GetRegistrySection()
    keys = ["baseUrl", "username", "accessToken", "refreshToken"]
    for each key in keys
        if section.Exists(key) then section.Delete(key)
    end for
    section.Flush()
End Sub

' Trims whitespace and removes any trailing slashes so callers can append
' "/api/..." paths safely, including servers behind a router base path.
Function NormalizeBaseUrl(url as String) as String
    if url = invalid then return ""
    result = url.Trim()
    while result.Len() > 0 and result.Right(1) = "/"
        result = result.Left(result.Len() - 1)
    end while
    return result
End Function
