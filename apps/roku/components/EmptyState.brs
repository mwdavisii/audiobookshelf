' Centered empty-state block: optional 96px tinted icon + h3 title + 2-line hint.

Sub init()
    m.icon = m.top.FindNode("icon")
    m.title = m.top.FindNode("title")
    m.hint = m.top.FindNode("hint")

    m.icon.blendColor = ThemeColor("text/disabled")
    m.title.color = ThemeColor("text/primary")
    m.hint.color = ThemeColor("text/secondary")

    m.top.observeField("title", "onContentChanged")
    m.top.observeField("hint", "onContentChanged")
    m.top.observeField("iconUri", "onContentChanged")

    applyLayout()
    applyContent()
End Sub

Sub onContentChanged()
    applyLayout()
    applyContent()
End Sub

Sub applyLayout()
    m.top.width = 600
    m.top.height = 300

    uri = m.top.iconUri
    hasIcon = (uri <> invalid and uri <> "")
    if hasIcon then
        m.icon.visible = true
        m.icon.translation = [252, 24]
        m.icon.width = 96
        m.icon.height = 96
        m.icon.blendColor = ThemeColor("text/disabled")

        m.title.translation = [0, 138]
        m.hint.translation = [0, 180]
    else
        m.icon.visible = false
        m.title.translation = [0, 90]
        m.hint.translation = [0, 132]
    end if

    m.title.width = 600
    m.title.height = 36
    m.title.font = ThemeFont("h3")
    m.title.maxLines = 1
    m.title.wrap = false

    m.hint.width = 600
    m.hint.height = 60
    m.hint.font = ThemeFont("caption")
    m.hint.maxLines = 2
    m.hint.wrap = true
End Sub

Sub applyContent()
    titleText = m.top.title
    if titleText = invalid then titleText = ""
    hintText = m.top.hint
    if hintText = invalid then hintText = ""
    uri = m.top.iconUri
    if uri = invalid then uri = ""

    m.title.text = titleText
    m.hint.text = hintText
    m.icon.uri = uri
End Sub
