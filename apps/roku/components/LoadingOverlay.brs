' Blocking-operation overlay: scrim + rotating 48x48 arc + message.
' Set the inherited `visible` field to show/hide. The spinner is animated with a
' field interpolator (no per-frame render loop).

Sub init()
    m.scrim = m.top.FindNode("scrim")
    m.spinner = m.top.FindNode("spinner")
    m.message = m.top.FindNode("message")

    m.spinner.id = "spinner"
    m.spinner.blendColor = ThemeColor("text/secondary")
    ' Rotate around the arc's center instead of its top-left origin.
    m.spinner.scaleRotateCenter = [24, 24]
    m.message.color = ThemeColor("text/secondary")
    m.message.font = ThemeFont("body")
    m.message.maxLines = 1
    m.message.wrap = false

    m.animation = CreateObject("roSGNode", "Animation")
    m.animation.duration = 1.2
    m.animation.repeat = true
    m.animation.easeFunction = "linear"

    interpolator = CreateObject("roSGNode", "FloatFieldInterpolator")
    interpolator.fieldToInterp = "spinner.rotation"
    interpolator.key = [0.0, 1.0]
    interpolator.keyValue = [0.0, 360.0]
    m.animation.AppendChild(interpolator)
    m.top.AppendChild(m.animation)

    m.top.observeField("message", "onMessageChanged")
    m.top.observeField("overlayWidth", "onSizeChanged")
    m.top.observeField("overlayHeight", "onSizeChanged")
    m.top.observeField("visible", "onVisibleChanged")

    m.top.visible = false
    applySize()
    applyMessage()
    applyVisible()
End Sub

Sub onSizeChanged()
    applySize()
End Sub

Sub onMessageChanged()
    applyMessage()
End Sub

Sub onVisibleChanged()
    applyVisible()
End Sub

Sub applySize()
    w = m.top.overlayWidth
    if w = invalid or w <= 0 then w = 1920
    h = m.top.overlayHeight
    if h = invalid or h <= 0 then h = 1080

    m.top.width = w
    m.top.height = h

    m.scrim.width = w
    m.scrim.height = h
    m.scrim.color = ThemeColor("scrim")

    m.spinner.translation = [(w - 48) / 2, (h - 48) / 2 - 36]

    m.message.translation = [(w - 720) / 2, (h - 48) / 2 + 36]
    m.message.width = 720
    m.message.height = 40
End Sub

Sub applyMessage()
    text = m.top.message
    if text = invalid then text = "Loading…"
    m.message.text = text
End Sub

Sub applyVisible()
    visible = m.top.visible
    m.scrim.visible = visible
    m.spinner.visible = visible
    m.message.visible = visible

    if m.animation <> invalid then
        if visible then
            m.animation.control = "start"
        else
            m.animation.control = "stop"
        end if
    end if
End Sub
