' Non-focusable progress track/fill with an optional 24x24 handle.

Sub init()
    m.track = m.top.FindNode("track")
    m.fill = m.top.FindNode("fill")
    m.handle = m.top.FindNode("handle")

    m.top.observeField("progress", "onProgressChanged")
    m.top.observeField("barWidth", "onSizeChanged")
    m.top.observeField("barHeight", "onSizeChanged")
    m.top.observeField("showHandle", "onProgressChanged")

    applySize()
    applyProgress()
End Sub

Sub onSizeChanged()
    applySize()
    applySizeProgress()
End Sub

Sub onProgressChanged()
    applyProgress()
End Sub

Sub applySize()
    w = m.top.barWidth
    if w = invalid or w <= 0 then w = 400
    h = m.top.barHeight
    if h = invalid or h <= 0 then h = 6

    m.top.width = w
    m.top.height = h

    m.track.translation = [0, 0]
    m.track.width = w
    m.track.height = h
    m.track.color = ThemeColor("surface/2")

    m.fill.translation = [0, 0]
    m.fill.height = h
    m.fill.color = ThemeColor("accent")

    m.handle.width = 24
    m.handle.height = 24
    m.handle.blendColor = ThemeColor("accent")

    applySizeProgress()
End Sub

Sub applyProgress()
    applySizeProgress()
End Sub

Sub applySizeProgress()
    progress = m.top.progress
    if progress = invalid then progress = 0
    if progress < 0 then progress = 0
    if progress > 1 then progress = 1

    w = m.top.barWidth
    if w = invalid or w <= 0 then w = 400

    fillWidth = w * progress
    m.fill.width = fillWidth
    m.fill.visible = fillWidth > 0

    showHandle = m.top.showHandle
    m.handle.visible = (showHandle and fillWidth > 0)
    if m.handle.visible then
        h = m.top.barHeight
        if h = invalid or h <= 0 then h = 6

        handleX = fillWidth - 12
        if handleX < 0 then handleX = 0
        maxX = w - 24
        if maxX < 0 then maxX = 0
        if handleX > maxX then handleX = maxX

        m.handle.translation = [handleX, (h - 24) / 2]
    end if
End Sub
