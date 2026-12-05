' Login screen (route "login"). Username/password entry against a configured
' server, then a token-returning POST /login and a stack-reset to Home.

Sub init()
    m.card = m.top.FindNode("card")
    m.title = m.top.FindNode("title")
    m.usernameField = m.top.FindNode("usernameField")
    m.passwordField = m.top.FindNode("passwordField")
    m.errorLabel = m.top.FindNode("error")
    m.loginButton = m.top.FindNode("loginButton")
    m.serverCaption = m.top.FindNode("serverCaption")

    m.loggingIn = false
    m.keyboardDialog = invalid
    m.keyboardTarget = ""
    m.focusIndex = 0
    m.loginUsername = ""

    config = GetConfig()
    if config = invalid then config = {}
    m.config = config

    baseUrl = SafeStr(config.baseUrl, "")
    m.title.text = "Log in to " + HostFromBaseUrl(baseUrl)
    m.serverCaption.text = "Server: " + baseUrl

    username = SafeStr(config.username, "")
    m.usernameField.value = username

    params = m.global.routeParams
    message = SafeStr(GetProp(params, "message", ""), "")
    if message <> "" then showError(message)

    m.usernameField.observeField("selected", "onUsernameSelected")
    m.passwordField.observeField("selected", "onPasswordSelected")
    m.loginButton.observeField("selected", "onLoginSelected")

    setFocusIndex(0)
    ScheduleFocusTimer()
End Sub

' Focus set during init can be lost before the screen joins the scene graph.
Sub ScheduleFocusTimer()
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.1
    timer.repeat = false
    timer.observeField("fire", "onFocusTimer")
    m.top.AppendChild(timer)
    timer.control = "start"
End Sub

Sub onFocusTimer()
    setFocusIndex(0)
End Sub

' ------------------------------------------------------------------- focus

Sub setFocusIndex(index as Integer)
    m.focusIndex = index
    m.usernameField.focused = (index = 0)
    m.passwordField.focused = (index = 1)
    m.loginButton.focused = (index = 2)

    if index = 0 then
        m.usernameField.setFocus(true)
    else if index = 1 then
        m.passwordField.setFocus(true)
    else
        m.loginButton.setFocus(true)
    end if
End Sub

Sub showError(message as String)
    m.errorLabel.text = SafeStr(message, "")
    m.errorLabel.visible = (m.errorLabel.text <> "")
End Sub

' ---------------------------------------------------------------- keyboard

Sub onUsernameSelected()
    m.usernameField.selected = false
    openKeyboard("username")
End Sub

Sub onPasswordSelected()
    m.passwordField.selected = false
    openKeyboard("password")
End Sub

Sub openKeyboard(target as String)
    removeKeyboardDialog()

    dlg = CreateObject("roSGNode", "KeyboardDialog")
    dlg.buttons = ["Done", "Cancel"]
    if target = "password" then
        dlg.title = "Password"
        dlg.text = m.passwordField.value
    else
        target = "username"
        dlg.title = "Username"
        dlg.text = m.usernameField.value
    end if
    dlg.observeField("buttonSelected", "onKeyboardButton")
    dlg.observeField("wasClosed", "onKeyboardClosed")

    m.top.AppendChild(dlg)
    m.keyboardDialog = dlg
    m.keyboardTarget = target

    if target = "password" then
        kb = dlg.keyboard
        if kb <> invalid then
            teb = kb.textEditBox
            if teb <> invalid then teb.secureMode = true
        end if
    end if

    dlg.setFocus(true)
End Sub

Sub onKeyboardButton()
    dlg = m.keyboardDialog
    if dlg = invalid then return

    index = dlg.buttonSelected
    text = dlg.text
    target = m.keyboardTarget
    removeKeyboardDialog()

    if index = 0 then
        value = SafeStr(text, "")
        if target = "password" then
            m.passwordField.value = value
        else
            m.usernameField.value = value
        end if
    end if

    if target = "password" then
        setFocusIndex(1)
    else
        setFocusIndex(0)
    end if
End Sub

' Back closes the dialog via wasClosed without a guaranteed buttonSelected.
' Handle either order and never leave the dialog stranded on screen.
Sub onKeyboardClosed()
    dlg = m.keyboardDialog
    if dlg = invalid then return
    if not dlg.wasClosed then return

    index = dlg.buttonSelected
    text = dlg.text
    target = m.keyboardTarget
    m.keyboardDialog = invalid
    m.top.RemoveChild(dlg)

    if index = 0 then
        value = SafeStr(text, "")
        if target = "password" then
            m.passwordField.value = value
        else
            m.usernameField.value = value
        end if
    end if

    if target = "password" then
        setFocusIndex(1)
    else
        setFocusIndex(0)
    end if
End Sub

Sub removeKeyboardDialog()
    dlg = m.keyboardDialog
    m.keyboardDialog = invalid
    if dlg <> invalid then m.top.RemoveChild(dlg)
End Sub

' -------------------------------------------------------------------- login

Sub onLoginSelected()
    m.loginButton.selected = false
    if m.loggingIn then return

    username = SafeStr(m.usernameField.value, "")
    password = SafeStr(m.passwordField.value, "")

    if username.Trim() = "" then
        showError("Enter your username.")
        setFocusIndex(0)
        return
    end if
    if password = "" then
        showError("Enter your password.")
        setFocusIndex(1)
        return
    end if

    m.loginUsername = username
    showError("")
    setLoggingIn(true)

    body = { username: username, password: password }
    options = {
        headers: { "x-return-tokens": "true" }
        timeoutMs: 20000
    }
    task = CreatePublicApiTask("POST", "/login", body, options)
    task.id = "loginTask"
    task.observeField("response", "onLoginResult")
    m.top.AppendChild(task)
End Sub

Sub setLoggingIn(active as Boolean)
    m.loggingIn = active
    m.loginButton.disabled = active
    if active then
        m.loginButton.text = "Logging in…"
    else
        m.loginButton.text = "Log in"
    end if
End Sub

Sub onLoginResult()
    task = m.top.FindNode("loginTask")
    if task = invalid then return

    response = task.response
    m.top.RemoveChild(task)

    code = 0
    ok = false
    json = invalid
    if response <> invalid then
        if response.code <> invalid then code = response.code
        if response.ok <> invalid then ok = response.ok
        json = response.json
    end if

    user = invalid
    if json <> invalid and Type(json) = "roAssociativeArray" then user = json.user

    if ok and user <> invalid then
        config = m.global.config
        if config = invalid then config = GetConfig()
        ApplyLoginPayload(config, json)
        config.username = m.loginUsername
        SaveConfig(config)
        m.global.config = config
        ReplaceRoute(m.global, "home", {})
        return
    end if

    setLoggingIn(false)
    if code = 401 then
        showError("Wrong username or password.")
    else if code = 0 then
        showError("Couldn't reach the server. Check the address and try again.")
    else
        showError("Log in failed. Try again.")
    end if
    setFocusIndex(m.focusIndex)
End Sub

' --------------------------------------------------------------------- keys

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    pressed = LCase(key)

    if pressed = "back" then
        ReplaceRoute(m.global, "setup", {})
        return true
    end if

    if m.loggingIn then return false

    if pressed = "down" then
        if m.focusIndex < 2 then
            setFocusIndex(m.focusIndex + 1)
            return true
        end if
    else if pressed = "up" then
        if m.focusIndex > 0 then
            setFocusIndex(m.focusIndex - 1)
            return true
        end if
    end if

    return false
End Function

' "http://192.168.1.100:13378/abs" -> "192.168.1.100:13378"
Function HostFromBaseUrl(url as String) as String
    host = SafeStr(url, "").Trim()
    schemeIndex = host.Instr("://")
    if schemeIndex > 0 then host = host.Mid(schemeIndex + 3)
    slashIndex = host.Instr("/")
    if slashIndex > 0 then host = host.Left(slashIndex - 1)
    if host = "" then host = "server"
    return host
End Function
