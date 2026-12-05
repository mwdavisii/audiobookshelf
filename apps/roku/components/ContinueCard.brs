' Wide card for the Home "Continue Listening" shelf. 480x240.
' The parent owns focus and sets `focused`.

Sub init()
    m.cardGroup = m.top.FindNode("cardGroup")
    m.focusRing = m.top.FindNode("focusRing")
    m.surface = m.top.FindNode("surface")
    m.coverBack = m.top.FindNode("coverBack")
    m.cover = m.top.FindNode("cover")
    m.right = m.top.FindNode("right")
    m.title = m.top.FindNode("title")
    m.author = m.top.FindNode("author")
    m.track = m.top.FindNode("track")
    m.fill = m.top.FindNode("fill")
    m.subtitle = m.top.FindNode("subtitle")

    m.top.observeField("itemContent", "onContentChanged")
    m.top.observeField("focused", "onFocusChanged")

    applyLayout()
    applyFocus()
    applyContent()
End Sub

Sub onContentChanged()
    applyContent()
End Sub

Sub onFocusChanged()
    applyFocus()
End Sub

Sub applyLayout()
    m.top.width = 480
    m.top.height = 240

    m.cardGroup.width = 480
    m.cardGroup.height = 240

    m.focusRing.translation = [-4, -4]
    m.focusRing.width = 488
    m.focusRing.height = 248
    m.focusRing.color = ThemeColor("focus/ring")

    m.surface.width = 480
    m.surface.height = 240
    m.surface.color = ThemeColor("surface/1")

    m.coverBack.width = 240
    m.coverBack.height = 240
    m.coverBack.color = ThemeColor("surface/1")

    m.cover.width = 240
    m.cover.height = 240
    m.cover.loadWidth = 240
    m.cover.loadHeight = 240

    m.right.translation = [252, 0]
    m.right.width = 216
    m.right.height = 240

    m.title.translation = [0, 30]
    m.title.width = 216
    m.title.height = 32
    m.title.font = ThemeFont("body-s")
    m.title.maxLines = 1
    m.title.wrap = false

    m.author.translation = [0, 66]
    m.author.width = 216
    m.author.height = 30
    m.author.font = ThemeFont("caption")
    m.author.maxLines = 1
    m.author.wrap = false

    m.track.translation = [0, 114]
    m.track.width = 216
    m.track.height = 6
    m.track.color = ThemeColor("surface/2")

    m.fill.translation = [0, 114]
    m.fill.height = 6
    m.fill.color = ThemeColor("accent")

    m.subtitle.translation = [0, 132]
    m.subtitle.width = 216
    m.subtitle.height = 30
    m.subtitle.font = ThemeFont("caption")
    m.subtitle.maxLines = 1
    m.subtitle.wrap = false
End Sub

Sub applyContent()
    item = m.top.itemContent
    titleText = ""
    authorText = ""
    subtitleText = ""
    coverText = ""
    progress = 0.0

    if item <> invalid then
        titleText = SafeStr(CardValue(item, "title", invalid), "")
        authorText = SafeStr(CardValue(item, "authorText", invalid), "")
        if authorText = "" then
            authorText = SafeStr(CardValue(item, "description", invalid), "")
        end if
        subtitleText = SafeStr(CardValue(item, "subtitle", invalid), "")
        coverText = SafeStr(CardValue(item, "coverUrl", invalid), "")
        progress = CardProgress(item, "progress")
    end if

    if coverText = "" then coverText = "pkg:/images/placeholder_cover.png"

    m.cover.uri = coverText
    m.title.text = titleText
    m.author.text = authorText
    m.subtitle.text = subtitleText
    m.author.visible = (authorText <> "")
    m.subtitle.visible = (subtitleText <> "")

    if progress <= 0 then progress = 0
    if progress > 1 then progress = 1
    m.fill.width = 216 * progress
    m.fill.visible = progress > 0
End Sub

Sub applyFocus()
    focused = m.top.focused
    m.focusRing.visible = focused
    m.surface.color = ThemeColor("surface/1")

    if focused then
        m.title.color = ThemeColor("text/primary")
    else
        m.title.color = ThemeColor("text/secondary")
    end if

    m.author.color = ThemeColor("text/secondary")
    m.subtitle.color = ThemeColor("text/secondary")
End Sub

Function CardValue(node as Object, key as String, fallback as Dynamic) as Dynamic
    if node = invalid or key = invalid then return fallback
    kind = Type(node)
    if kind = "roAssociativeArray" then
        if node.DoesExist(key) then
            value = node[key]
            if value <> invalid then return value
        end if
        return fallback
    end if
    if kind = "roSGNode" and node.hasField(key) then
        value = node.getField(key)
        if value <> invalid then return value
    end if
    return fallback
End Function

Function CardProgress(node as Object, key as String) as Float
    value = CardValue(node, key, 0)
    if value = invalid then return 0.0
    kind = Type(value)
    if kind = "Integer" or kind = "LongInteger" or kind = "Float" or kind = "Double" then
        return value
    end if
    return 0.0
End Function
