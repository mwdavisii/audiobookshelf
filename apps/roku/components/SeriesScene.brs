' Series detail: a grid of the books in one series. The series endpoint returns
' the series object with a `books` array of minified library items.

Sub init()
    m.header = m.top.FindNode("header")
    m.bookGrid = m.top.FindNode("bookGrid")
    m.empty = m.top.FindNode("empty")
    m.errorGroup = m.top.FindNode("errorGroup")
    m.errorLabel = m.top.FindNode("errorLabel")
    m.retryButton = m.top.FindNode("retryButton")
    m.loading = m.top.FindNode("loading")

    m.libraryId = ""
    m.seriesId = ""
    m.seriesName = ""
    m.zone = "header"
    m.isLoading = false
    m.loaded = false
    m.isEmpty = false
    m.errorText = ""
    m.navigating = false

    applyStyles()
    readParams()

    m.header.title = m.seriesName
    if m.header.title = "" then m.header.title = "Series"

    m.header.observeField("backPressed", "onHeaderBack")
    m.retryButton.observeField("selected", "onRetrySelected")
    m.bookGrid.observeField("itemFocused", "onBookFocused")
    m.bookGrid.observeField("itemSelected", "onBookSelected")

    m.bookGrid.visible = false
    m.empty.visible = false
    m.errorGroup.visible = false
    m.loading.visible = false

    focusHeader()
    ScheduleFocusTimer()

    if m.libraryId = "" or m.seriesId = "" then
        m.loaded = true
        m.errorText = "Couldn't load this series. Check your connection and try again."
        render()
        focusError()
        return
    end if

    StartLoad()
End Sub

Sub applyStyles()
    m.header.showBack = true
    m.header.headerWidth = 1800

    m.bookGrid.focusable = true
    m.bookGrid.drawFocusFeedback = true
    m.bookGrid.focusBitmapBlendColor = ThemeColor("accent")

    m.errorLabel.color = ThemeColor("error")
    m.errorLabel.font = ThemeFont("body-s")
    m.errorLabel.vertAlign = "center"

    m.empty.iconUri = "pkg:/images/icon_book.png"
    m.loading.message = "Loading…"
End Sub

Sub readParams()
    params = m.global.routeParams
    if params = invalid then return
    m.libraryId = SafeStr(GetProp(params, "libraryId", invalid), "")
    m.seriesId = SafeStr(GetProp(params, "seriesId", invalid), "")
    m.seriesName = SafeStr(GetProp(params, "seriesName", invalid), "")
End Sub

Sub StartLoad()
    m.errorText = ""
    m.loaded = false
    m.isEmpty = false
    m.isLoading = true
    render()
    loadSeries()
End Sub

Sub loadSeries()
    path = "/api/libraries/" + m.libraryId + "/series/" + m.seriesId
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "seriesDetailTask"
    task.observeField("response", "onSeriesLoaded")
    m.top.AppendChild(task)
End Sub

Sub onSeriesLoaded()
    task = m.top.FindNode("seriesDetailTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        series = response.json
        wrapped = GetProp(response.json, "series", invalid)
        if wrapped <> invalid then series = wrapped

        name = SafeStr(GetProp(series, "name", invalid), "")
        if name <> "" then
            m.seriesName = name
            m.header.title = name
        end if

        books = GetProp(series, "books", invalid)
        m.bookGrid.content = BuildBookContent(books)
        m.loaded = true
        m.isEmpty = (CountArray(books) = 0)
        m.errorText = ""
    else
        m.loaded = true
        m.isEmpty = false
        m.errorText = "Couldn't load this series. Check your connection and try again."
    end if

    finishLoading()
End Sub

Sub finishLoading()
    m.isLoading = false
    m.loading.visible = false
    render()
    restoreFocus()
End Sub

Sub render()
    m.loading.visible = m.isLoading
    m.empty.visible = false
    m.errorGroup.visible = false

    if m.isLoading then return

    m.bookGrid.visible = false

    if m.errorText <> "" then
        m.errorLabel.text = m.errorText
        m.errorGroup.visible = true
    else if m.loaded and m.isEmpty then
        m.empty.title = "No books in this series."
        m.empty.hint = "Press * to refresh."
        m.empty.iconUri = "pkg:/images/icon_book.png"
        m.empty.visible = true
    else if m.loaded then
        m.bookGrid.visible = true
    end if
End Sub

Sub focusHeader()
    m.zone = "header"
    m.header.backFocused = true
    m.header.setFocus(true)
End Sub

Sub focusGrid()
    m.zone = "grid"
    m.header.backFocused = false
    m.bookGrid.setFocus(true)
    updateBookFocus()
End Sub

Sub focusError()
    m.zone = "error"
    m.header.backFocused = false
    m.retryButton.focused = true
    m.retryButton.setFocus(true)
End Sub

Sub restoreFocus()
    if m.isLoading then return
    if m.errorText <> "" then
        focusError()
        return
    end if
    if not m.loaded or m.isEmpty then
        focusHeader()
        return
    end if
    focusGrid()
End Sub

' Focus set during init can be lost before the screen joins the scene graph.
Sub ScheduleFocusTimer()
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.1
    timer.repeat = false
    timer.observeField("fire", "onFocusTimer")
    m.top.AppendChild(timer)
    timer.control = "start"
End Sub

Sub onFocusTimer()
    restoreFocus()
End Sub

Sub updateBookFocus()
    if m.bookGrid.content = invalid then return

    idx = m.bookGrid.itemFocused
    if idx = invalid then idx = 0

    focusedId = ""
    focusedItem = m.bookGrid.content.getChild(idx)
    if focusedItem <> invalid then focusedId = focusedItem.id

    count = m.bookGrid.getChildCount()
    for i = 0 to count - 1
        node = m.bookGrid.getChild(i)
        if node <> invalid and node.hasField("focused") and node.hasField("itemContent") then
            item = node.getField("itemContent")
            itemId = ""
            if item <> invalid and item.hasField("id") then itemId = item.id
            node.setField("focused", (itemId = focusedId))
        end if
    end for
End Sub

Sub clearBookFocus()
    count = m.bookGrid.getChildCount()
    for i = 0 to count - 1
        node = m.bookGrid.getChild(i)
        if node <> invalid and node.hasField("focused") then
            node.setField("focused", false)
        end if
    end for
End Sub

Sub onHeaderBack()
    if m.header.backPressed then
        m.header.backPressed = false
        GoBack(m.global)
    end if
End Sub

Sub onRetrySelected()
    if not m.retryButton.selected then return
    m.retryButton.selected = false
    if m.isLoading then return
    StartLoad()
End Sub

Sub onBookFocused()
    if m.zone = "grid" then updateBookFocus()
End Sub

Sub onBookSelected()
    if m.isLoading then return
    ActivateBookAt(m.bookGrid.itemSelected)
End Sub

' itemSelected is READ_ONLY and defaults to 0; the OK key handler also calls
' this with itemFocused. m.navigating makes both paths idempotent.
Sub ActivateBookAt(idx as Dynamic)
    if m.navigating then return
    if idx = invalid then return
    index = Int(ToNumber(idx))
    if index < 0 then return

    content = m.bookGrid.content
    if content = invalid then return
    item = content.getChild(index)
    if item = invalid then return

    itemId = SafeStr(item.id, "")
    if itemId = "" then return
    m.navigating = true
    NavigateTo(m.global, "detail", { itemId: itemId, libraryId: m.libraryId })
End Sub

Sub onRefresh()
    m.navigating = false
    StartLoad()
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    k = LCase(key)
    if k = "back" then
        GoBack(m.global)
        return true
    end if

    if k = "options" or k = "info" then
        if not m.isLoading then onRefresh()
        return true
    end if

    if m.isLoading then return true

    if m.zone = "grid" then
        if k = "ok" then
            ActivateBookAt(m.bookGrid.itemFocused)
            return true
        end if
        if k = "up" then
            idx = m.bookGrid.itemFocused
            if idx = invalid then idx = 0
            if Int(idx / 5) = 0 then
                clearBookFocus()
                focusHeader()
                return true
            end if
        end if
    else if m.zone = "header" then
        if k = "down" then
            if m.errorText <> "" then
                focusError()
                return true
            end if
            if m.loaded and not m.isEmpty then
                focusGrid()
                return true
            end if
        end if
    else if m.zone = "error" then
        if k = "up" or k = "down" or k = "left" or k = "right" then
            focusHeader()
            return true
        end if
    end if

    return false
End Function

Function BuildBookContent(results as Object) as Object
    root = CreateObject("roSGNode", "ContentNode")
    if Type(results) <> "roArray" then return root

    for each item in results
        node = root.CreateChild("ContentNode")
        itemId = SafeStr(GetProp(item, "id", invalid), "")
        node.id = itemId

        titleText = BookTitle(item)
        authorText = BookAuthor(item)
        SetContentString(node, "title", titleText)
        SetContentString(node, "authorText", authorText)
        SetContentString(node, "description", authorText)
        if itemId <> "" then
            SetContentString(node, "coverUrl", CoverUrl(m.global.config, itemId, 300))
        end if
    end for

    return root
End Function

Function BookTitle(item as Object) as String
    media = GetProp(item, "media", invalid)
    metadata = GetProp(media, "metadata", invalid)
    titleText = SafeStr(GetProp(metadata, "title", invalid), "")
    if titleText = "" then titleText = SafeStr(GetProp(item, "title", invalid), "Untitled")
    return titleText
End Function

Function BookAuthor(item as Object) as String
    media = GetProp(item, "media", invalid)
    metadata = GetProp(media, "metadata", invalid)

    authors = GetProp(metadata, "authors", invalid)
    if Type(authors) = "roArray" and authors.Count() > 0 then
        name = SafeStr(GetProp(authors[0], "name", invalid), "")
        if name <> "" then return name
    end if

    return SafeStr(GetProp(metadata, "authorName", invalid), "")
End Function

Function CountArray(value as Object) as Integer
    if Type(value) = "roArray" then return value.Count()
    return 0
End Function

Sub SetContentString(node as Object, key as String, value as Dynamic)
    if node = invalid then return
    text = SafeStr(value, "")
    if not node.hasField(key) then node.AddField(key, "string", false)
    node.setField(key, text)
End Sub
