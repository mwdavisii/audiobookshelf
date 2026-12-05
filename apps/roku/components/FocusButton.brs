' Shared primary/secondary/ghost button. The parent sets `focused` and calls
' setFocus(true) when the button should receive remote input. Pressing OK while
' focused sets `selected` to true (the parent should reset it).

Sub init()
    m.buttonGroup = m.top.FindNode("buttonGroup")
    m.focusRing = m.top.FindNode("focusRing")
    m.ringTop = m.top.FindNode("ringTop")
    m.ringBottom = m.top.FindNode("ringBottom")
    m.ringLeft = m.top.FindNode("ringLeft")
    m.ringRight = m.top.FindNode("ringRight")
    m.bg = m.top.FindNode("bg")
    m.icon = m.top.FindNode("icon")
    m.label = m.top.FindNode("label")
    m.underline = m.top.FindNode("underline")

    m.top.focusable = true

    m.top.observeField("text", "onTextChanged")
    m.top.observeField("variant", "onVariantChanged")
    m.top.observeField("focused", "onStateChanged")
    m.top.observeField("disabled", "onStateChanged")
    m.top.observeField("buttonWidth", "onSizeChanged")
    m.top.observeField("buttonHeight", "onSizeChanged")
    m.top.observeField("iconUri", "onTextChanged")
    m.top.observeField("iconSize", "onSizeChanged")

    applySize()
    applyState()
    applyText()
End Sub

Sub onSizeChanged()
    applySize()
    applyState()
End Sub

Sub onVariantChanged()
    applyState()
End Sub

Sub onStateChanged()
    applyState()
End Sub

Sub onTextChanged()
    applyText()
    applySize()
    applyState()
End Sub

Sub applySize()
    w = m.top.buttonWidth
    if w = invalid or w <= 0 then w = 240
    h = m.top.buttonHeight
    if h = invalid or h <= 0 then h = 96

    m.top.width = w
    m.top.height = h

    m.buttonGroup.width = w
    m.buttonGroup.height = h

    m.focusRing.translation = [-4, -4]
    m.focusRing.width = w + 8
    m.focusRing.height = h + 8

    ringColor = ThemeColor("focus/ring")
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

    m.bg.width = w
    m.bg.height = h

    iconSize = m.top.iconSize
    if iconSize = invalid or iconSize <= 0 then iconSize = 36

    hasIcon = (m.top.iconUri <> invalid and m.top.iconUri <> "")
    hasText = (m.top.text <> invalid and m.top.text <> "")
    if hasIcon then
        m.icon.visible = true
        m.icon.width = iconSize
        m.icon.height = iconSize
        m.icon.translation = [(w - iconSize) / 2, (h - iconSize) / 2]
        if hasText then
            m.icon.translation = [36, (h - iconSize) / 2]
            m.label.translation = [36 + iconSize + 12, (h - 32) / 2]
            m.label.width = w - (36 + iconSize + 12) - 24
            m.label.horizAlign = "left"
        else
            m.label.translation = [0, (h - 32) / 2]
            m.label.width = w
            m.label.horizAlign = "center"
        end if
    else
        m.icon.visible = false
        m.label.translation = [0, (h - 32) / 2]
        m.label.width = w
        m.label.horizAlign = "center"
    end if

    m.label.height = 32
    m.label.font = ThemeFont("body-s")
    m.label.maxLines = 1
    m.label.wrap = false

    m.underline.translation = [36, h - 8]
    m.underline.width = w - 72
    m.underline.height = 4
    m.underline.color = ThemeColor("accent")
End Sub

Sub applyText()
    m.label.text = m.top.text
    uri = m.top.iconUri
    if uri = invalid then uri = ""
    m.icon.uri = uri
End Sub

Sub applyState()
    variant = m.top.variant
    if variant = invalid or variant = "" then variant = "primary"

    focused = m.top.focused
    disabled = m.top.disabled

    m.top.focusable = not disabled
    m.top.opacity = 1.0
    if disabled then m.top.opacity = 0.4

    m.focusRing.visible = (focused and not disabled)
    m.underline.visible = (variant = "ghost" and focused and not disabled)

    if variant = "primary" then
        m.bg.visible = true
        m.bg.color = ThemeColor("accent")
        m.label.color = ThemeColor("on/accent")
        m.icon.blendColor = ThemeColor("on/accent")
    else if variant = "ghost" then
        m.bg.visible = false
        m.label.color = ThemeColor("text/primary")
        m.icon.blendColor = ThemeColor("text/primary")
    else
        m.bg.visible = true
        m.bg.color = ThemeColor("surface/1")
        m.label.color = ThemeColor("text/primary")
        m.icon.blendColor = ThemeColor("text/primary")
    end if

    if disabled then
        m.label.color = ThemeColor("text/disabled")
        m.icon.blendColor = ThemeColor("text/disabled")
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.top.disabled then return false
    if m.top.focused and LCase(key) = "ok" then
        m.top.selected = true
        return true
    end if
    return false
End Function
