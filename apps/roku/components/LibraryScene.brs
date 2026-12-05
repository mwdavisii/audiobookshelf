' Library grid: Books (MarkupGrid of BookCard) and Series (RowList of
' SeriesListItem) tabs, with lazy series loading. Books are loaded from
' GET /api/libraries/{id}/items; series from GET /api/libraries/{id}/series.

Sub init()
    m.header = m.top.FindNode("header")
    m.booksTab = m.top.FindNode("booksTab")
    m.seriesTab = m.top.FindNode("seriesTab")
    m.bookGrid = m.top.FindNode("bookGrid")
    m.seriesList = m.top.FindNode("seriesList")
    m.empty = m.top.FindNode("empty")
    m.errorGroup = m.top.FindNode("errorGroup")
    m.errorLabel = m.top.FindNode("errorLabel")
    m.retryButton = m.top.FindNode("retryButton")
    m.loading = m.top.FindNode("loading")

    m.libraryId = ""
    m.libraryName = ""
    m.activeTab = 0
    m.tabFocusIndex = 0
    m.zone = "tabs"
    m.isLoading = false
    m.booksLoaded = false
    m.booksEmpty = false
    m.booksError = ""
    m.bookCount = 0
    m.seriesLoaded = false
    m.seriesEmpty = false
    m.seriesError = ""
    m.seriesCount = 0
    m.navigating = false

    applyStyles()
    readParams()

    m.header.title = m.libraryName
    if m.header.title = "" then m.header.title = "Library"

    m.booksTab.observeField("selected", "onBooksTabSelected")
    m.seriesTab.observeField("selected", "onSeriesTabSelected")
    m.header.observeField("backPressed", "onHeaderBack")
    m.retryButton.observeField("selected", "onRetrySelected")
    m.bookGrid.observeField("itemFocused", "onBookFocused")
    m.bookGrid.observeField("itemSelected", "onBookSelected")
    m.seriesList.observeField("rowItemSelected", "onSeriesSelected")

    m.bookGrid.visible = false
    m.seriesList.visible = false
    m.empty.visible = false
    m.errorGroup.visible = false
    m.loading.visible = false

    m.zone = "tabs"
    m.tabFocusIndex = 0
    updateTabState()
    ScheduleFocusTimer()

    if m.libraryId = "" then
        m.booksLoaded = true
        m.booksError = "Couldn't load this library. Check your connection and try again."
        render()
        focusError()
        return
    end if

    StartBooksLoad()
End Sub

Sub applyStyles()
    m.header.showBack = true
    ' Keep the title clear of the right-aligned Books/Series tabs.
    m.header.headerWidth = 1300

    m.bookGrid.focusable = true
    m.bookGrid.drawFocusFeedback = true
    m.bookGrid.focusBitmapBlendColor = ThemeColor("accent")

    m.seriesList.focusable = true
    m.seriesList.drawFocusFeedback = false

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
    m.libraryName = SafeStr(GetProp(params, "libraryName", invalid), "")
End Sub

' --- loading ---------------------------------------------------------------

Sub StartBooksLoad()
    m.booksError = ""
    m.booksLoaded = false
    m.booksEmpty = false
    m.isLoading = true
    render()
    loadLibrary()
End Sub

Sub loadLibrary()
    path = "/api/libraries/" + m.libraryId
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "libraryTask"
    task.observeField("response", "onLibraryLoaded")
    m.top.AppendChild(task)
End Sub

Sub onLibraryLoaded()
    task = m.top.FindNode("libraryTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        name = SafeStr(GetProp(response.json, "name", invalid), "")
        if name = "" then
            library = GetProp(response.json, "library", invalid)
            name = SafeStr(GetProp(library, "name", invalid), "")
        end if
        if name <> "" then
            m.libraryName = name
            m.header.title = name
        end if
    end if

    loadItems()
End Sub

Sub loadItems()
    path = "/api/libraries/" + m.libraryId + "/items?limit=100&page=0&sort=media.metadata.title"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "itemsTask"
    task.observeField("response", "onItemsLoaded")
    m.top.AppendChild(task)
End Sub

Sub onItemsLoaded()
    task = m.top.FindNode("itemsTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        results = GetProp(response.json, "results", invalid)
        m.bookGrid.content = BuildBookContent(results)
        m.bookCount = CountArray(results)
        m.booksLoaded = true
        m.booksEmpty = (m.bookCount = 0)
        m.booksError = ""
    else
        m.booksLoaded = true
        m.booksEmpty = false
        m.booksError = "Couldn't load this library. Check your connection and try again."
    end if

    finishLoading()
End Sub

Sub StartSeriesLoad()
    m.seriesError = ""
    m.seriesLoaded = false
    m.seriesEmpty = false
    m.isLoading = true
    render()
    loadSeries()
End Sub

Sub loadSeries()
    path = "/api/libraries/" + m.libraryId + "/series?limit=100&page=0&sort=name"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "seriesTask"
    task.observeField("response", "onSeriesLoaded")
    m.top.AppendChild(task)
End Sub

Sub onSeriesLoaded()
    task = m.top.FindNode("seriesTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        results = GetProp(response.json, "results", invalid)
        m.seriesList.content = BuildSeriesContent(results)
        m.seriesCount = CountArray(results)
        m.seriesLoaded = true
        m.seriesEmpty = (m.seriesCount = 0)
        m.seriesError = ""
    else
        m.seriesLoaded = true
        m.seriesEmpty = false
        m.seriesError = "Couldn't load this library's series. Check your connection and try again."
    end if

    finishLoading()
End Sub

Sub finishLoading()
    m.isLoading = false
    m.loading.visible = false
    render()
    restoreFocus()
End Sub

' --- rendering -------------------------------------------------------------

Sub render()
    m.loading.visible = m.isLoading
    m.empty.visible = false
    m.errorGroup.visible = false

    if m.isLoading then return

    m.bookGrid.visible = false
    m.seriesList.visible = false

    if m.activeTab = 0 then
        if m.booksError <> "" then
            showError(m.booksError)
        else if m.booksLoaded and m.booksEmpty then
            showEmpty("No books in this library yet.", "pkg:/images/icon_book.png")
        else if m.booksLoaded then
            m.bookGrid.visible = true
        end if
    else
        if m.seriesError <> "" then
            showError(m.seriesError)
        else if m.seriesLoaded and m.seriesEmpty then
            showEmpty("No series in this library.", "pkg:/images/icon_library.png")
        else if m.seriesLoaded then
            m.seriesList.visible = true
        end if
    end if
End Sub

Sub showError(text as String)
    m.errorLabel.text = text
    m.errorGroup.visible = true
    m.empty.visible = false
End Sub

Sub showEmpty(titleText as String, iconUri as String)
    m.empty.title = titleText
    m.empty.hint = "Press * to refresh."
    m.empty.iconUri = iconUri
    m.empty.visible = true
    m.bookGrid.visible = false
    m.seriesList.visible = false
End Sub

' --- focus -----------------------------------------------------------------

Sub updateTabState()
    if m.activeTab = 0 then
        m.booksTab.variant = "primary"
        m.seriesTab.variant = "secondary"
    else
        m.booksTab.variant = "secondary"
        m.seriesTab.variant = "primary"
    end if

    m.booksTab.focused = (m.zone = "tabs" and m.tabFocusIndex = 0)
    m.seriesTab.focused = (m.zone = "tabs" and m.tabFocusIndex = 1)

    if m.zone = "tabs" then
        if m.tabFocusIndex = 0 then
            m.booksTab.setFocus(true)
        else
            m.seriesTab.setFocus(true)
        end if
    end if
End Sub

Sub focusTabs()
    m.zone = "tabs"
    m.tabFocusIndex = m.activeTab
    updateTabState()
End Sub

Sub focusGrid()
    m.zone = "books"
    m.booksTab.focused = false
    m.seriesTab.focused = false
    m.bookGrid.setFocus(true)
    updateBookFocus()
End Sub

Sub focusSeries()
    m.zone = "series"
    m.booksTab.focused = false
    m.seriesTab.focused = false
    m.seriesList.setFocus(true)
End Sub

Sub focusError()
    m.zone = "error"
    m.booksTab.focused = false
    m.seriesTab.focused = false
    m.retryButton.focused = true
    m.retryButton.setFocus(true)
End Sub

Sub restoreFocus()
    if m.isLoading then return

    if m.activeTab = 0 then
        if m.booksError <> "" then
            focusError()
            return
        end if
        if not m.booksLoaded or m.booksEmpty then
            focusTabs()
            return
        end if
        if m.zone = "books" or m.zone = "error" then
            focusGrid()
        else
            focusTabs()
        end if
        return
    end if

    if m.seriesError <> "" then
        focusError()
        return
    end if
    if not m.seriesLoaded or m.seriesEmpty then
        focusTabs()
        return
    end if
    if m.zone = "series" or m.zone = "error" then
        focusSeries()
    else
        focusTabs()
    end if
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

' --- events ----------------------------------------------------------------

Sub onBooksTabSelected()
    if not m.booksTab.selected then return
    m.booksTab.selected = false
    if m.isLoading then return
    switchTab(0)
End Sub

Sub onSeriesTabSelected()
    if not m.seriesTab.selected then return
    m.seriesTab.selected = false
    if m.isLoading then return
    switchTab(1)
End Sub

Sub switchTab(index as Integer)
    m.tabFocusIndex = index
    m.zone = "tabs"

    if index <> m.activeTab then
        m.activeTab = index
        updateTabState()
        render()
        if index = 1 and not m.seriesLoaded and m.seriesError = "" then
            StartSeriesLoad()
            return
        end if
    end if

    updateTabState()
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
    if m.activeTab = 0 then
        StartBooksLoad()
    else
        StartSeriesLoad()
    end if
End Sub

Sub onBookFocused()
    if m.zone = "books" then updateBookFocus()
End Sub

Sub onBookSelected()
    if m.isLoading then return
    ActivateBookAt(m.bookGrid.itemSelected)
End Sub

' itemSelected is READ_ONLY and defaults to 0, so this is also called from the
' OK key handler using itemFocused. m.navigating makes the two paths idempotent.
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

Sub onSeriesSelected()
    if m.isLoading then return
    selected = m.seriesList.rowItemSelected
    if selected = invalid or Type(selected) <> "roArray" or selected.Count() < 1 then return
    ActivateSeriesAt(selected[0])
End Sub

Sub ActivateSeriesAt(row as Dynamic)
    if m.navigating then return
    if row = invalid then return
    rowIndex = Int(ToNumber(row))
    if rowIndex < 0 then return

    content = m.seriesList.content
    if content = invalid then return
    rowNode = content.getChild(rowIndex)
    if rowNode = invalid then return
    item = rowNode.getChild(0)
    if item = invalid then return

    seriesId = SafeStr(item.id, "")
    if seriesId = "" then return
    seriesName = SafeStr(GetItemValue(item, "title", ""), "")
    m.navigating = true
    NavigateTo(m.global, "series", { libraryId: m.libraryId, seriesId: seriesId, seriesName: seriesName })
End Sub

Sub onRefresh()
    m.navigating = false
    if m.activeTab = 0 then
        StartBooksLoad()
    else
        StartSeriesLoad()
    end if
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

    if m.zone = "tabs" then
        if k = "left" then
            if m.tabFocusIndex > 0 then m.tabFocusIndex = m.tabFocusIndex - 1
            updateTabState()
            return true
        else if k = "right" then
            if m.tabFocusIndex < 1 then m.tabFocusIndex = m.tabFocusIndex + 1
            updateTabState()
            return true
        else if k = "down" then
            if m.activeTab = 0 then
                if m.booksError <> "" then
                    focusError()
                    return true
                end if
                if m.booksLoaded and not m.booksEmpty then
                    focusGrid()
                    return true
                end if
            else
                if m.seriesError <> "" then
                    focusError()
                    return true
                end if
                if m.seriesLoaded and not m.seriesEmpty then
                    focusSeries()
                    return true
                end if
            end if
        end if
    else if m.zone = "books" then
        if k = "ok" then
            ActivateBookAt(m.bookGrid.itemFocused)
            return true
        end if
        if k = "up" then
            idx = m.bookGrid.itemFocused
            if idx = invalid then idx = 0
            if Int(idx / 5) = 0 then
                clearBookFocus()
                focusTabs()
                return true
            end if
        end if
    else if m.zone = "series" then
        if k = "ok" then
            focused = m.seriesList.rowItemFocused
            if focused <> invalid and Type(focused) = "roArray" and focused.Count() > 0 then
                ActivateSeriesAt(focused[0])
            end if
            return true
        end if
        if k = "up" then
            focused = m.seriesList.rowItemFocused
            row = 0
            if focused <> invalid and focused.Count() > 0 then row = focused[0]
            if row = 0 then
                focusTabs()
                return true
            end if
        end if
    else if m.zone = "error" then
        if k = "left" or k = "right" or k = "up" or k = "down" then
            focusTabs()
            return true
        end if
    end if

    return false
End Function

' --- content ---------------------------------------------------------------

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

Function BuildSeriesContent(results as Object) as Object
    root = CreateObject("roSGNode", "ContentNode")
    if Type(results) <> "roArray" then return root

    for each series in results
        row = root.CreateChild("ContentNode")
        item = row.CreateChild("ContentNode")

        seriesId = SafeStr(GetProp(series, "id", invalid), "")
        item.id = seriesId

        seriesName = SafeStr(GetProp(series, "name", invalid), "")
        if seriesName = "" then seriesName = SafeStr(GetProp(series, "title", invalid), "Untitled series")
        SetContentString(item, "title", seriesName)

        count = SeriesBookCount(series)
        meta = ""
        if count = 1 then
            meta = "1 book"
        else if count > 1 then
            meta = count.ToStr() + " books"
        end if
        SetContentString(item, "description", meta)

        bookId = SeriesFirstBookId(series)
        if bookId <> "" then
            SetContentString(item, "coverUrl", CoverUrl(m.global.config, bookId, 300))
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

Function SeriesBookCount(series as Object) as Integer
    books = GetProp(series, "books", invalid)
    if Type(books) = "roArray" then return books.Count()

    value = GetProp(series, "numBooks", invalid)
    if value = invalid then value = GetProp(series, "bookCount", invalid)
    if value <> invalid then return Int(ToNumber(value))
    return 0
End Function

Function SeriesFirstBookId(series as Object) as String
    books = GetProp(series, "books", invalid)
    if Type(books) = "roArray" and books.Count() > 0 then
        return SafeStr(GetProp(books[0], "id", invalid), "")
    end if
    return ""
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

Function GetItemValue(node as Object, key as String, fallback as String) as String
    if node = invalid then return fallback
    if node.hasField(key) then return SafeStr(node.getField(key), fallback)
    return fallback
End Function
