' Persistent Home navigation rail (240x1080). The parent sets `focusedIndex`
' and calls setFocus(true); Up/Down/OK are handled here. OK publishes the
' selected item id through `navSelected` (the parent should reset it to "").

Sub init()
    m.background = m.top.FindNode("background")
    m.hairline = m.top.FindNode("hairline")
    m.wordmarkIcon = m.top.FindNode("wordmarkIcon")
    m.wordmarkLabel = m.top.FindNode("wordmarkLabel")
    m.itemsGroup = m.top.FindNode("itemsGroup")

    m.top.width = 240
    m.top.height = 1080
    m.top.focusable = true

    m.displayItems = []
    m.itemViews = []

    m.top.observeField("items", "onItemsChanged")
    m.top.observeField("nowPlayingTitle", "onItemsChanged")
    m.top.observeField("focusedIndex", "onFocusChanged")
    m.top.observeField("activeId", "onFocusChanged")

    applyChrome()
    rebuild()
End Sub

Sub applyChrome()
    m.background.width = 240
    m.background.height = 1080
    m.background.color = ThemeColor("surface/0")

    m.hairline.translation = [238, 0]
    m.hairline.width = 2
    m.hairline.height = 1080
    m.hairline.color = ThemeColor("hairline")

    m.wordmarkIcon.translation = [24, 60]
    m.wordmarkIcon.width = 48
    m.wordmarkIcon.height = 48
    m.wordmarkIcon.blendColor = ThemeColor("accent")

    m.wordmarkLabel.translation = [84, 72]
    m.wordmarkLabel.width = 144
    m.wordmarkLabel.height = 30
    m.wordmarkLabel.text = "Audiobookshelf"
    m.wordmarkLabel.font = ThemeFont("caption")
    m.wordmarkLabel.color = ThemeColor("text/primary")
    m.wordmarkLabel.maxLines = 1
    m.wordmarkLabel.wrap = false

    m.itemsGroup.translation = [0, 0]
End Sub

Sub onItemsChanged()
    rebuild()
End Sub

Sub onFocusChanged()
    updateStyles()
End Sub

Sub rebuild()
    m.itemsGroup.RemoveChildrenIndex(m.itemsGroup.GetChildCount(), 0)
    m.itemViews = []
    m.displayItems = []

    items = m.top.items
    if items = invalid then items = []

    regular = []
    logoutItem = invalid
    for i = 0 to items.Count() - 1
        entry = items[i]
        id = SafeStr(GetProp(entry, "id", ""), "")
        item = {
            id: id
            label: SafeStr(GetProp(entry, "label", ""), "")
            iconUri: SafeStr(GetProp(entry, "iconUri", ""), "")
            caption: ""
        }
        if id = "logout" then
            logoutItem = item
        else
            regular.Push(item)
        end if
    end for

    nowTitle = m.top.nowPlayingTitle
    if nowTitle = invalid then nowTitle = ""

    insertedNowPlaying = false
    for each item in regular
        if nowTitle <> "" and not insertedNowPlaying and item.id = "settings" then
            m.displayItems.Push({
                id: "nowplaying"
                label: "Now Playing"
                iconUri: "pkg:/images/icon_headphones.png"
                caption: nowTitle
            })
            insertedNowPlaying = true
        end if
        m.displayItems.Push(item)
    end for

    if nowTitle <> "" and not insertedNowPlaying then
        m.displayItems.Push({
            id: "nowplaying"
            label: "Now Playing"
            iconUri: "pkg:/images/icon_headphones.png"
            caption: nowTitle
        })
    end if

    if logoutItem <> invalid then
        logoutItem.caption = ""
        m.displayItems.Push(logoutItem)
    end if

    if m.displayItems.Count() = 0 then
        m.top.focusedIndex = 0
        return
    end if

    if m.top.focusedIndex > m.displayItems.Count() - 1 then
        m.top.focusedIndex = m.displayItems.Count() - 1
    end if
    if m.top.focusedIndex < 0 then m.top.focusedIndex = 0

    slot = 0
    for i = 0 to m.displayItems.Count() - 1
        item = m.displayItems[i]
        pinned = (item.id = "logout")
        if pinned then
            y = 912
        else
            y = 180 + slot * 108
            slot = slot + 1
        end if
        createNavItem(item, i, y, pinned)
    end for

    updateStyles()
End Sub

Sub createNavItem(item as Object, index as Integer, y as Integer, pinned as Boolean)
    group = CreateObject("roSGNode", "Group")
    group.id = "navItem_" + index.ToStr()
    group.translation = [0, y]
    group.width = 240
    group.height = 108

    bg = CreateObject("roSGNode", "Rectangle")
    bg.width = 240
    bg.height = 108
    bg.color = ThemeColor("surface/1")
    bg.visible = false

    bar = CreateObject("roSGNode", "Rectangle")
    bar.width = 4
    bar.height = 108
    bar.color = ThemeColor("accent")
    bar.visible = false

    icon = CreateObject("roSGNode", "Poster")
    icon.translation = [36, 30]
    icon.width = 48
    icon.height = 48
    icon.loadSync = false
    icon.loadDisplayMode = "scaleToFit"
    icon.uri = NavIcon(item.id, item.iconUri)
    icon.blendColor = ThemeColor("text/secondary")

    label = CreateObject("roSGNode", "Label")
    label.translation = [100, 36]
    label.width = 128
    label.height = 36
    label.font = ThemeFont("body-s")
    label.color = ThemeColor("text/secondary")
    label.text = item.label
    label.maxLines = 1
    label.wrap = false

    group.AppendChild(bg)
    group.AppendChild(bar)
    group.AppendChild(icon)
    group.AppendChild(label)

    caption = invalid
    captionText = item.caption
    if captionText <> invalid and captionText <> "" then
        label.translation = [100, 24]
        label.height = 32

        caption = CreateObject("roSGNode", "Label")
        caption.translation = [100, 58]
        caption.width = 128
        caption.height = 30
        caption.font = ThemeFont("caption")
        caption.color = ThemeColor("text/secondary")
        caption.text = captionText
        caption.maxLines = 1
        caption.wrap = false
        group.AppendChild(caption)
    end if

    m.itemsGroup.AppendChild(group)
    m.itemViews.Push({
        id: item.id
        index: index
        group: group
        bg: bg
        bar: bar
        icon: icon
        label: label
        caption: caption
        pinned: pinned
    })
End Sub

Sub updateStyles()
    if m.itemViews = invalid then return

    focusedIndex = m.top.focusedIndex
    activeId = m.top.activeId
    if activeId = invalid then activeId = ""

    for each view in m.itemViews
        focused = (view.index = focusedIndex)
        active = (view.id = activeId)

        view.bg.visible = focused
        view.bar.visible = focused

        textColor = ThemeColor("text/secondary")
        if focused then
            textColor = ThemeColor("text/primary")
        else if active then
            textColor = ThemeColor("accent")
        end if

        view.label.color = textColor
        view.icon.blendColor = textColor

        if view.caption <> invalid then
            view.caption.color = ThemeColor("text/secondary")
        end if
    end for
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.displayItems = invalid then return false

    count = m.displayItems.Count()
    if count = 0 then return false

    keyLower = LCase(key)
    index = m.top.focusedIndex
    if index < 0 then index = 0
    if index > count - 1 then index = count - 1

    if keyLower = "up" then
        moveFocus(index - 1)
        return true
    else if keyLower = "down" then
        moveFocus(index + 1)
        return true
    else if keyLower = "ok" then
        item = m.displayItems[index]
        if item <> invalid then
            m.top.navSelected = item.id
        end if
        return true
    end if

    return false
End Function

Sub moveFocus(index as Integer)
    count = m.displayItems.Count()
    if count = 0 then return
    if index < 0 then index = 0
    if index > count - 1 then index = count - 1

    if index = m.top.focusedIndex then
        updateStyles()
    else
        m.top.focusedIndex = index
    end if
End Sub

Function NavIcon(id as String, iconUri as String) as String
    uri = iconUri
    if uri <> invalid and uri <> "" then return uri

    mapping = {
        home: "pkg:/images/icon_home.png"
        libraries: "pkg:/images/icon_library.png"
        library: "pkg:/images/icon_library.png"
        settings: "pkg:/images/icon_settings.png"
        logout: "pkg:/images/icon_logout.png"
        nowplaying: "pkg:/images/icon_headphones.png"
    }
    if id <> invalid and mapping.DoesExist(id) then return mapping[id]
    return "pkg:/images/icon_book.png"
End Function
