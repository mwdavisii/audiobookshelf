' 108px screen header with an optional 72x72 back button. The parent positions
' the header at x=60 (or another safe-margin origin), sets `backFocused` and
' calls setFocus(true) when the back button should receive input.

Sub init()
    m.backRing = m.top.FindNode("backRing")
    m.ringTop = m.top.FindNode("ringTop")
    m.ringBottom = m.top.FindNode("ringBottom")
    m.ringLeft = m.top.FindNode("ringLeft")
    m.ringRight = m.top.FindNode("ringRight")
    m.backIcon = m.top.FindNode("backIcon")
    m.title = m.top.FindNode("title")
    m.hairline = m.top.FindNode("hairline")

    m.top.height = 108
    m.top.observeField("title", "onTitleChanged")
    m.top.observeField("showBack", "onStateChanged")
    m.top.observeField("backFocused", "onStateChanged")
    m.top.observeField("headerWidth", "onSizeChanged")

    applySize()
    applyState()
    applyTitle()
End Sub

Sub onTitleChanged()
    applyTitle()
End Sub

Sub onStateChanged()
    applyState()
End Sub

Sub onSizeChanged()
    applySize()
End Sub

Sub applySize()
    w = m.top.headerWidth
    if w = invalid or w <= 0 then w = 1800

    m.top.width = w
    m.top.height = 108

    m.backRing.translation = [0, 18]
    m.backRing.width = 72
    m.backRing.height = 72

    ringColor = ThemeColor("focus/ring")
    m.ringTop.translation = [0, 0]
    m.ringTop.width = 72
    m.ringTop.height = 4
    m.ringTop.color = ringColor

    m.ringBottom.translation = [0, 68]
    m.ringBottom.width = 72
    m.ringBottom.height = 4
    m.ringBottom.color = ringColor

    m.ringLeft.translation = [0, 0]
    m.ringLeft.width = 4
    m.ringLeft.height = 72
    m.ringLeft.color = ringColor

    m.ringRight.translation = [68, 0]
    m.ringRight.width = 4
    m.ringRight.height = 72
    m.ringRight.color = ringColor

    m.backIcon.translation = [12, 30]
    m.backIcon.width = 48
    m.backIcon.height = 48

    m.title.translation = [96, 30]
    m.title.width = w - 96
    m.title.height = 51
    m.title.font = ThemeFont("h1")
    m.title.maxLines = 1
    m.title.wrap = false
    m.title.vertAlign = "center"

    m.hairline.translation = [0, 106]
    m.hairline.width = w
    m.hairline.height = 2
    m.hairline.color = ThemeColor("hairline")
End Sub

Sub applyTitle()
    text = m.top.title
    if text = invalid then text = ""
    m.title.text = text
    m.title.color = ThemeColor("text/primary")
End Sub

Sub applyState()
    showBack = m.top.showBack
    focused = m.top.backFocused

    m.top.focusable = showBack

    m.backRing.visible = (showBack and focused)
    m.backIcon.visible = showBack

    if showBack and focused then
        m.backIcon.blendColor = ThemeColor("accent")
    else
        m.backIcon.blendColor = ThemeColor("text/primary")
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if not m.top.showBack then return false
    if not m.top.backFocused then return false
    if LCase(key) = "ok" then
        m.top.backPressed = true
        return true
    end if
    return false
End Function
