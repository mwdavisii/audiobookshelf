' Shared single-line text field used by SetupScene and LoginScene.
' The parent sets `focused` and calls setFocus(true); pressing OK while
' focused publishes `selected` (the parent opens the keyboard and resets it).

Sub init()
    m.bg = m.top.FindNode("bg")
    m.label = m.top.FindNode("label")
    m.focusRing = m.top.FindNode("focusRing")
    m.ringTop = m.top.FindNode("ringTop")
    m.ringBottom = m.top.FindNode("ringBottom")
    m.ringLeft = m.top.FindNode("ringLeft")
    m.ringRight = m.top.FindNode("ringRight")

    m.top.focusable = true

    m.top.observeField("value", "onContentChanged")
    m.top.observeField("placeholder", "onContentChanged")
    m.top.observeField("secure", "onContentChanged")
    m.top.observeField("focused", "onStateChanged")
    m.top.observeField("fieldWidth", "applyLayout")
    m.top.observeField("fieldHeight", "applyLayout")

    applyLayout()
    applyContent()
End Sub

Sub onContentChanged()
    applyContent()
End Sub

Sub onStateChanged()
    applyContent()
End Sub

Sub applyLayout()
    w = m.top.fieldWidth
    if w = invalid or w <= 0 then w = 1104
    h = m.top.fieldHeight
    if h = invalid or h <= 0 then h = 96

    m.top.width = w
    m.top.height = h

    m.bg.width = w
    m.bg.height = h
    m.bg.color = ThemeColor("surface/2")

    m.label.translation = [24, Int((h - 32) / 2)]
    m.label.width = w - 48
    m.label.height = 32
    m.label.font = ThemeFont("body-s")
    m.label.horizAlign = "left"
    m.label.vertAlign = "center"
    m.label.maxLines = 1
    m.label.wrap = false

    ringColor = ThemeColor("focus/ring")
    m.focusRing.translation = [-4, -4]
    m.focusRing.width = w + 8
    m.focusRing.height = h + 8

    m.ringTop.translation = [0, 0]
    m.ringTop.width = w + 8
    m.ringTop.height = 4
    m.ringTop.color = ringColor

    m.ringBottom.translation = [0, h + 4]
    m.ringBottom.width = w + 8
    m.ringBottom.height = 4
    m.ringBottom.color = ringColor

    m.ringLeft.translation = [0, 0]
    m.ringLeft.width = 4
    m.ringLeft.height = h + 8
    m.ringLeft.color = ringColor

    m.ringRight.translation = [w + 4, 0]
    m.ringRight.width = 4
    m.ringRight.height = h + 8
    m.ringRight.color = ringColor

    m.focusRing.visible = m.top.focused
End Sub

Sub applyContent()
    raw = m.top.value
    if raw = invalid then raw = ""
    placeholder = m.top.placeholder
    if placeholder = invalid then placeholder = ""

    if raw = "" then
        m.label.text = placeholder
        m.label.color = ThemeColor("text/disabled")
    else
        if m.top.secure then
            m.label.text = MaskText(raw)
        else
            m.label.text = raw
        end if
        if m.top.focused then
            m.label.color = ThemeColor("text/primary")
        else
            m.label.color = ThemeColor("text/secondary")
        end if
    end if

    m.focusRing.visible = m.top.focused
End Sub

' Masks every character of a secure value with an asterisk.
Function MaskText(text as String) as String
    masked = ""
    for i = 1 to text.Len()
        masked = masked + "*"
    end for
    return masked
End Function

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if press and m.top.focused and LCase(key) = "ok" then
        m.top.selected = true
        return true
    end if
    return false
End Function
