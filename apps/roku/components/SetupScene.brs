' Connect screen (route "setup"). Collects the server address, probes the
' server with an unauthenticated GET /api/me, then advances to Login.

Sub init()
    m.card = m.top.FindNode("card")
    m.logo = m.top.FindNode("logo")
    m.addressField = m.top.FindNode("addressField")
    m.errorLabel = m.top.FindNode("error")
    m.connectButton = m.top.FindNode("connectButton")

    m.logo.blendColor = ThemeColor("accent")
    m.addressField.placeholder = "http://"

    m.probing = false
    m.keyboardDialog = invalid
    m.focus = "field"

    config = GetConfig()
    m.config = config
    initial = ""
    if config <> invalid and config.baseUrl <> invalid then initial = config.baseUrl
    if initial = "" then initial = "http://"
    m.addressField.value = initial

    m.addressField.observeField("selected", "onAddressSelected")
    m.connectButton.observeField("selected", "onConnectSelected")

    focusAddressField()
    ScheduleFocusTimer()
End Sub

' Focus set during init can be lost before the screen joins the scene graph.
' Re-assert it on the first tick.
Sub ScheduleFocusTimer()
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.1
    timer.repeat = false
    timer.observeField("fire", "onFocusTimer")
    m.top.AppendChild(timer)
    timer.control = "start"
End Sub

Sub onFocusTimer()
    focusAddressField()
End Sub

Sub focusAddressField()
    m.focus = "field"
    m.addressField.focused = true
    m.connectButton.focused = false
    m.addressField.setFocus(true)
End Sub

Sub focusConnectButton()
    m.focus = "button"
    m.addressField.focused = false
    m.connectButton.focused = true
    m.connectButton.setFocus(true)
End Sub

Sub showError(message as String)
    m.errorLabel.text = SafeStr(message, "")
    m.errorLabel.visible = (m.errorLabel.text <> "")
End Sub

' ---------------------------------------------------------------- keyboard

Sub onAddressSelected()
    m.addressField.selected = false
    openKeyboard()
End Sub

Sub openKeyboard()
    removeKeyboardDialog()

    dlg = CreateObject("roSGNode", "KeyboardDialog")
    dlg.title = "Server address"
    value = m.addressField.value
    if value = invalid then value = ""
    dlg.text = value
    dlg.buttons = ["Done", "Cancel"]
    dlg.observeField("buttonSelected", "onKeyboardButton")
    dlg.observeField("wasClosed", "onKeyboardClosed")

    m.top.AppendChild(dlg)
    m.keyboardDialog = dlg
    dlg.setFocus(true)
End Sub

Sub onKeyboardButton()
    dlg = m.keyboardDialog
    if dlg = invalid then return

    index = dlg.buttonSelected
    text = dlg.text
    removeKeyboardDialog()

    if index = 0 then
        if text = invalid then text = ""
        m.addressField.value = text
    end if

    focusAddressField()
End Sub

' Back closes the dialog via wasClosed without a guaranteed buttonSelected.
' Handle either order and never leave the dialog stranded on screen.'
Sub onKeyboardClosed()
    dlg = m.keyboardDialog
    if dlg = invalid then return
    if not dlg.wasClosed then return

    index = dlg.buttonSelected
    text = dlg.text
    m.keyboardDialog = invalid
    m.top.RemoveChild(dlg)

    if index = 0 then
        if text = invalid then text = ""
        m.addressField.value = text
    end if
    focusAddressField()
End Sub

Sub removeKeyboardDialog()
    dlg = m.keyboardDialog
    m.keyboardDialog = invalid
    if dlg <> invalid then m.top.RemoveChild(dlg)
End Sub

' ----------------------------------------------------------------- connect

Sub onConnectSelected()
    m.connectButton.selected = false
    if m.probing then return

    url = NormalizeBaseUrl(m.addressField.value)
    if url = "" then
        showError("Enter your server address.")
        focusAddressField()
        return
    end if

    ' This is the logged-out path, so tokens from any previous server are
    ' always discarded. The live global config must point at the address being
    ' probed because CreatePublicApiTask resolves its base URL from it.
    config = GetConfig()
    if config = invalid then config = {}
    config.baseUrl = url
    config.accessToken = ""
    config.refreshToken = ""
    m.config = config
    m.global.config = config

    showError("")
    setProbing(true)

    task = CreatePublicApiTask("GET", "/api/me", invalid, { timeoutMs: 15000 })
    task.id = "probeTask"
    task.observeField("response", "onProbeResult")
    m.top.AppendChild(task)
End Sub

Sub setProbing(active as Boolean)
    m.probing = active
    m.connectButton.disabled = active
    if active then
        m.connectButton.text = "Connecting…"
    else
        m.connectButton.text = "Connect"
    end if
End Sub

Sub onProbeResult()
    task = m.top.FindNode("probeTask")
    if task = invalid then return

    response = task.response
    m.top.RemoveChild(task)

    code = 0
    ok = false
    if response <> invalid then
        if response.code <> invalid then code = response.code
        if response.ok <> invalid then ok = response.ok
    end if

    ' 401 still proves this is an Audiobookshelf server; 2xx means the probe
    ' succeeded outright. Either way the address is good and login comes next.
    if ok or code = 401 then
        config = m.config
        if config = invalid then config = GetConfig()
        SaveConfig(config)
        m.global.config = config
        ReplaceRoute(m.global, "login", {})
        return
    end if

    setProbing(false)
    if code = 0 then
        showError("Couldn't reach the server. Check the address and try again.")
    else
        showError("That address didn't look like an Audiobookshelf server. Check the address and try again.")
    end if
    focusAddressField()
End Sub

' -------------------------------------------------------------------- keys

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    pressed = LCase(key)

    ' Back is deliberately unhandled so the platform exits the channel.
    if pressed = "back" then return false
    if m.probing then return false

    if pressed = "down" then
        if m.focus = "field" then
            focusConnectButton()
            return true
        end if
    else if pressed = "up" then
        if m.focus = "button" then
            focusAddressField()
            return true
        end if
    end if

    return false
End Function
