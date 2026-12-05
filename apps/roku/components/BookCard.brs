' Grid / shelf card. Used directly or as a RowList/MarkupGrid itemComponent.
' The parent owns navigation/focus: it sets `focused` and can also set
' `cardWidth` / `cardHeight` when the grid cell differs from 300x390.

Sub init()
    m.cardGroup = m.top.FindNode("cardGroup")
    m.focusRing = m.top.FindNode("focusRing")
    m.posterBack = m.top.FindNode("posterBack")
    m.cover = m.top.FindNode("cover")
    m.title = m.top.FindNode("title")
    m.author = m.top.FindNode("author")

    m.top.observeField("itemContent", "onContentChanged")
    m.top.observeField("focused", "onFocusChanged")
    m.top.observeField("cardWidth", "onSizeChanged")
    m.top.observeField("cardHeight", "onSizeChanged")
    m.top.observeField("showAuthor", "onContentChanged")

    applySize()
    applyFocus()
    applyContent()
End Sub

Sub onSizeChanged()
    applySize()
End Sub

Sub onFocusChanged()
    applyFocus()
End Sub

Sub onContentChanged()
    applyContent()
End Sub

Sub applySize()
    w = m.top.cardWidth
    if w = invalid or w <= 0 then w = 300
    h = m.top.cardHeight
    if h = invalid or h <= 0 then h = 390

    m.top.width = w
    m.top.height = h

    m.cardGroup.width = w
    m.cardGroup.height = h
    m.cardGroup.scaleRotateCenter = [w / 2, w / 2]

    m.focusRing.translation = [-4, -4]
    m.focusRing.width = w + 8
    m.focusRing.height = w + 8

    m.posterBack.width = w
    m.posterBack.height = w

    m.cover.width = w
    m.cover.height = w
    m.cover.loadWidth = Int(w)
    m.cover.loadHeight = Int(w)

    m.title.translation = [0, w + 12]
    m.title.width = w
    m.title.height = 32
    m.title.font = ThemeFont("body-s")
    m.title.maxLines = 1
    m.title.wrap = false

    m.author.translation = [0, w + 48]
    m.author.width = w
    m.author.height = 30
    m.author.font = ThemeFont("caption")
    m.author.maxLines = 1
    m.author.wrap = false
End Sub

Sub applyContent()
    item = m.top.itemContent
    titleText = ""
    authorText = ""
    coverText = ""

    if item <> invalid then
        titleText = SafeStr(CardValue(item, "title", invalid), "")
        authorText = SafeStr(CardValue(item, "authorText", invalid), "")
        if authorText = "" then
            authorText = SafeStr(CardValue(item, "description", invalid), "")
        end if
        coverText = SafeStr(CardValue(item, "coverUrl", invalid), "")
    end if

    if coverText = "" then coverText = "pkg:/images/placeholder_cover.png"

    m.cover.uri = coverText
    m.title.text = titleText
    m.author.text = authorText
    m.author.visible = (m.top.showAuthor and authorText <> "")
End Sub

Sub applyFocus()
    focused = m.top.focused
    m.focusRing.visible = focused
    m.focusRing.color = ThemeColor("focus/ring")

    if focused then
        m.title.color = ThemeColor("text/primary")
        m.cardGroup.scale = [1.04, 1.04]
    else
        m.title.color = ThemeColor("text/secondary")
        m.cardGroup.scale = [1.0, 1.0]
    end if

    m.author.color = ThemeColor("text/secondary")
    m.posterBack.color = ThemeColor("surface/1")
End Sub

' Reads a field from an itemContent ContentNode without assuming a fixed shape.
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
