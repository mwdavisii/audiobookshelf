' Runs a single HTTP request on a Task thread and publishes the result to
' m.top.response. The node is single-use: create, configure, append, handle,
' then remove it.

Sub init()
    m.top.functionName = "runRequest"
End Sub

Sub runRequest()
    method = UCase(m.top.method)
    if method = "" then method = "GET"

    url = m.top.url
    if url = invalid then url = ""

    body = m.top.body
    if body = invalid then body = ""

    timeoutMs = m.top.timeoutMs
    if timeoutMs <= 0 then timeoutMs = 30000

    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    transfer.SetMessagePort(port)
    transfer.SetUrl(url)

    if LCase(url.Left(8)) = "https://" then
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.InitClientCertificates()
    end if

    transfer.AddHeader("Content-Type", "application/json")
    transfer.AddHeader("Accept", "application/json")
    headers = m.top.headers
    if headers <> invalid then
        for each key in headers
            transfer.AddHeader(key, headers[key])
        end for
    end if

    code = 0
    responseBody = ""
    errorMessage = ""

    if method = "GET" then
        responseBody = transfer.GetToString()
        code = transfer.GetResponseCode()
        if code <= 0 then errorMessage = transfer.GetFailureReason()
    else if method = "POST" then
        responseBody = transfer.PostFromString(body)
        code = transfer.GetResponseCode()
        if code <= 0 then errorMessage = transfer.GetFailureReason()
    else
        transfer.SetRequest(method)
        started = transfer.AsyncPostFromString(body)
        if started = false then
            errorMessage = "unable to start request"
        else
            msg = wait(timeoutMs, port)
            if msg = invalid then
                errorMessage = "request timed out"
                transfer.AsyncCancel()
            else if Type(msg) = "roUrlEvent" then
                code = msg.GetResponseCode()
                responseBody = msg.GetString()
                if code <= 0 then errorMessage = msg.GetFailureReason()
            else
                errorMessage = "unexpected response"
            end if
        end if
    end if

    if responseBody = invalid then responseBody = ""
    if errorMessage = invalid then errorMessage = ""
    if errorMessage = "" and code <= 0 then errorMessage = "network error"

    json = invalid
    if responseBody.Len() > 0 then
        firstChar = responseBody.Left(1)
        if firstChar = "{" or firstChar = "[" then
            json = ParseJson(responseBody)
        end if
    end if

    m.top.response = {
        ok: (code >= 200 and code < 300)
        code: code
        body: responseBody
        json: json
        error: errorMessage
    }
End Sub
