' Series list row for LibraryScene's Series tab. Renders a 96x96 stacked cover
' thumb, series name, meta caption, and a chevron. The parent may set `focused`
' directly; when used as a RowList itemComponent the list supplies focusPercent.

Sub init()
    m.rowBg = m.top.FindNode("rowBg")
    m.focusRing = m.top.FindNode("focusRing")
    m.ringTop = m.top.FindNode("ringTop")
    m.ringBottom = m.top.FindNode("ringBottom")
    m.ringLeft = m.top.FindNode("ringLeft")
    m.ringRight = m.top.FindNode("ringRight")
    m.thumbBack = m.top.FindNode("thumbBack")
    m.thumb = m.top.FindNode("thumb")
    m.title = m.top.FindNode("title")
    m.meta = m.top.FindNode("meta")
    m.chevron = m.top.FindNode("chevron")
    m.hairline = m.top.FindNode("hairline")

    m.top.observeField("itemContent", "onContentChanged")
    m.top.observeField("focused", "onFocusChanged")
    m.top.observeField("focusPercent", "onFocusChanged")
    m.top.observeField("rowWidth", "onSizeChanged")
    m.top.observeField("rowHeight", "onSizeChanged")

    applySize()
    applyContent()
    applyFocus()
End Sub

Sub onContentChanged()
    applyContent()
End Sub

Sub onFocusChanged()
    applyFocus()
End Sub

Sub onSizeChanged()
    applySize()
End Sub

Sub applySize()
    w = m.top.rowWidth
    if w = invalid or w <= 0 then w = 1800
    h = m.top.rowHeight
    if h = invalid or h <= 0 then h = 132

    m.top.width = w
    m.top.height = h

    m.rowBg.translation = [0, 0]
    m.rowBg.width = w
    m.rowBg.height = h
    m.rowBg.color = ThemeColor("surface/1")

    innerW = w - 24
    innerH = h - 16
    if innerW < 0 then innerW = 0
    if innerH < 0 then innerH = 0

    m.focusRing.translation = [12, 8]
    m.focusRing.width = innerW
    m.focusRing.height = innerH

    ringColor = ThemeColor("focus/ring")
    m.ringTop.translation = [0, 0]
    m.ringTop.width = innerW
    m.ringTop.height = 4
    m.ringTop.color = ringColor

    m.ringBottom.translation = [0, innerH - 4]
    m.ringBottom.width = innerW
    m.ringBottom.height = 4
    m.ringBottom.color = ringColor

    m.ringLeft.translation = [0, 0]
    m.ringLeft.width = 4
    m.ringLeft.height = innerH
    m.ringLeft.color = ringColor

    m.ringRight.translation = [innerW - 4, 0]
    m.ringRight.width = 4
    m.ringRight.height = innerH
    m.ringRight.color = ringColor

    m.thumbBack.translation = [48, 30]
    m.thumbBack.width = 96
    m.thumbBack.height = 96
    m.thumbBack.loadWidth = 96
    m.thumbBack.loadHeight = 96
    m.thumbBack.opacity = 0.45

    m.thumb.translation = [36, 18]
    m.thumb.width = 96
    m.thumb.height = 96
    m.thumb.loadWidth = 96
    m.thumb.loadHeight = 96

    chevronX = w - 60
    if chevronX < 0 then chevronX = 0
    m.chevron.translation = [chevronX, (h - 36) / 2]
    m.chevron.width = 36
    m.chevron.height = 36

    titleX = 180
    titleW = chevronX - titleX - 36
    if titleW < 0 then titleW = 0

    m.title.translation = [titleX, 30]
    m.title.width = titleW
    m.title.height = 36
    m.title.font = ThemeFont("h3")
    m.title.maxLines = 1
    m.title.wrap = false

    m.meta.translation = [titleX, 72]
    m.meta.width = titleW
    m.meta.height = 30
    m.meta.font = ThemeFont("caption")
    m.meta.maxLines = 1
    m.meta.wrap = false
    m.meta.color = ThemeColor("text/secondary")

    m.hairline.translation = [0, h - 2]
    m.hairline.width = w
    m.hairline.height = 2
    m.hairline.color = ThemeColor("hairline")
End Sub

Sub applyContent()
    item = m.top.itemContent
    titleText = ""
    metaText = ""
    coverText = ""

    if item <> invalid then
        titleText = SafeStr(ItemValue(item, "title", invalid), "")
        metaText = SafeStr(ItemValue(item, "description", invalid), "")
        coverText = SafeStr(ItemValue(item, "coverUrl", invalid), "")
    end if

    if coverText = "" then coverText = "pkg:/images/placeholder_cover.png"

    m.title.text = titleText
    m.meta.text = metaText
    m.thumb.uri = coverText
    m.thumbBack.uri = coverText
End Sub

Sub applyFocus()
    focused = m.top.focused
    percent = m.top.focusPercent
    if percent <> invalid and percent > 0 then focused = true

    m.rowBg.visible = focused
    m.focusRing.visible = focused
    m.title.color = ThemeColor("text/secondary")
    m.chevron.blendColor = ThemeColor("text/secondary")
    if focused then
        m.title.color = ThemeColor("text/primary")
        m.chevron.blendColor = ThemeColor("text/primary")
    end if
End Sub

' Reads a field from either a ContentNode or an associative array.
Function ItemValue(obj as Object, key as String, fallback as Dynamic) as Dynamic
    if obj = invalid or key = invalid then return fallback
    kind = Type(obj)
    if kind = "roAssociativeArray" then
        if obj.DoesExist(key) then
            value = obj[key]
            if value <> invalid then return value
        end if
        return fallback
    end if
    if kind = "roSGNode" and obj.hasField(key) then
        value = obj.getField(key)
        if value <> invalid then return value
    end if
    return fallback
End Function
