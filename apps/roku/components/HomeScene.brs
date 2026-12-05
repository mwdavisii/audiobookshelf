' Home screen: persistent left rail + vertically scrolling shelves.
' Continue Listening (one wide row) plus one single-row shelf per book library.
' Everything visual lives in this component; only shared kit components are used.

Sub init()
    m.background = m.top.FindNode("background")
    m.contentGroup = m.top.FindNode("contentGroup")
    m.continueSection = m.top.FindNode("continueSection")
    m.continueLabel = m.top.FindNode("continueLabel")
    m.continueRow = m.top.FindNode("continueRow")
    m.shelvesGroup = m.top.FindNode("shelvesGroup")
    m.errorLabel = m.top.FindNode("errorLabel")
    m.emptyState = m.top.FindNode("emptyState")
    m.loading = m.top.FindNode("loading")
    m.nav = m.top.FindNode("nav")
    m.settingsModal = m.top.FindNode("settingsModal")
    m.settingsScrim = m.top.FindNode("settingsScrim")
    m.settingsBg = m.top.FindNode("settingsBg")
    m.settingsTitle = m.top.FindNode("settingsTitle")
    m.settingsServer = m.top.FindNode("settingsServer")
    m.settingsVersion = m.top.FindNode("settingsVersion")
    m.settingsClose = m.top.FindNode("settingsClose")

    m.top.width = 1920
    m.top.height = 1080

    m.continueItems = []
    m.progressMap = {}
    m.libraryShelves = []
    m.itemTasks = []
    m.focusShelves = []
    m.shelfTops = []
    m.shelfBottoms = []
    m.contentBottom = 0

    m.focusArea = "nav"
    m.shelfIndex = 0
    m.currentColumn = 0
    m.navIndex = 0
    m.continueVisible = false
    m.continueDirty = true
    m.continueRenderCount = 0
    m.initialPending = 3
    m.initialFocusDone = false
    m.libsLoaded = false
    m.sessionExpired = false
    m.userInteracted = false

    applyChrome()
    setupNav()
    setupSettings()

    ReloadAll()
    ScheduleFocusTimer()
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
    if m.focusArea = "nav" then SetNavFocus()
End Sub

Sub applyChrome()
    m.background.width = 1920
    m.background.height = 1080
    m.background.color = ThemeColor("bg/base")

    m.contentGroup.translation = [276, 0]
    m.contentGroup.width = 1584
    m.contentGroup.height = 1080

    m.continueLabel.font = ThemeFont("h3")
    m.continueLabel.color = ThemeColor("text/primary")
    m.continueLabel.text = "Continue Listening"
    m.continueLabel.maxLines = 1
    m.continueLabel.wrap = false

    m.continueRow.focusBitmapBlendColor = ThemeColor("accent")
    m.continueRow.focusFootprintBlendColor = ThemeColor("accent")
    m.continueRow.observeField("rowItemFocused", "onRowItemFocused")
    m.continueRow.observeField("rowItemSelected", "onRowItemSelected")

    m.errorLabel.font = ThemeFont("body-s")
    m.errorLabel.color = ThemeColor("error")
    m.errorLabel.text = "Couldn't reach the server. Press * to retry."
    m.errorLabel.maxLines = 1
    m.errorLabel.wrap = false
    m.errorLabel.visible = false

    m.emptyState.title = "No libraries yet."
    m.emptyState.hint = "Add libraries on the server, then press * to refresh."
    m.emptyState.iconUri = "pkg:/images/icon_book.png"
    m.emptyState.visible = false
End Sub

Sub setupNav()
    m.nav.items = [
        { id: "home", label: "Home", iconUri: "pkg:/images/icon_home.png" }
        { id: "libraries", label: "Libraries", iconUri: "pkg:/images/icon_library.png" }
        { id: "settings", label: "Settings", iconUri: "pkg:/images/icon_settings.png" }
        { id: "logout", label: "Logout", iconUri: "pkg:/images/icon_logout.png" }
    ]
    m.nav.activeId = "home"
    m.nav.observeField("navSelected", "onNavSelected")
    m.nav.observeField("focusedIndex", "onNavFocusIndexChanged")
    m.nav.focusedIndex = 0
    m.nav.setFocus(true)
End Sub

Sub setupSettings()
    m.settingsBg.color = ThemeColor("surface/1")

    m.settingsTitle.text = "Settings"
    m.settingsTitle.font = ThemeFont("h2")
    m.settingsTitle.color = ThemeColor("text/primary")
    m.settingsTitle.maxLines = 1
    m.settingsTitle.wrap = false

    m.settingsServer.font = ThemeFont("caption")
    m.settingsServer.color = ThemeColor("text/secondary")
    m.settingsServer.maxLines = 1
    m.settingsServer.wrap = false

    m.settingsVersion.font = ThemeFont("caption")
    m.settingsVersion.color = ThemeColor("text/secondary")
    m.settingsVersion.text = "Version 1.0.0"
    m.settingsVersion.maxLines = 1
    m.settingsVersion.wrap = false

    m.settingsClose.focused = false
    m.settingsClose.observeField("selected", "onSettingsCloseSelected")
End Sub

' ------------------------------------------------------------------
' Loading
' ------------------------------------------------------------------

Sub ReloadAll()
    if m.sessionExpired then return

    RemoveTaskIfPresent("libsTask")
    RemoveTaskIfPresent("progressTask")
    RemoveTaskIfPresent("continueTask")

    if m.itemTasks <> invalid then
        for each task in m.itemTasks
            if task <> invalid then m.top.RemoveChild(task)
        end for
    end if
    m.itemTasks = []

    m.libraryShelves = []
    m.progressMap = {}
    m.continueItems = []
    m.continueDirty = true
    m.continueRenderCount = 0
    m.continueVisible = false
    m.focusShelves = []
    m.shelfTops = []
    m.shelfBottoms = []
    m.contentBottom = 0
    m.shelfIndex = 0
    m.currentColumn = 0
    m.libsLoaded = false
    m.initialFocusDone = false
    m.initialPending = 3

    if m.shelvesGroup <> invalid then m.shelvesGroup.RemoveChildrenIndex(m.shelvesGroup.GetChildCount(), 0)
    if m.continueSection <> invalid then m.continueSection.visible = false
    if m.continueRow <> invalid then m.continueRow.content = CreateObject("roSGNode", "ContentNode")
    if m.errorLabel <> invalid then m.errorLabel.visible = false
    if m.emptyState <> invalid then m.emptyState.visible = false
    if m.settingsModal <> invalid then m.settingsModal.visible = false
    if m.settingsClose <> invalid then m.settingsClose.selected = false

    m.focusArea = "nav"
    SetNavFocus()
    ApplyScroll()

    if m.loading <> invalid then m.loading.visible = true

    LoadLibraries()
    LoadProgress()
    LoadContinue()
End Sub

Sub LoadLibraries()
    RemoveTaskIfPresent("libsTask")
    task = CreateApiTask("GET", "/api/libraries", invalid, { timeoutMs: 20000 })
    task.id = "libsTask"
    task.observeField("response", "onLibraries")
    m.top.AppendChild(task)
End Sub

Sub LoadProgress()
    RemoveTaskIfPresent("progressTask")
    task = CreateApiTask("GET", "/api/me/progress", invalid, { timeoutMs: 20000 })
    task.id = "progressTask"
    task.observeField("response", "onProgress")
    m.top.AppendChild(task)
End Sub

Sub LoadContinue()
    RemoveTaskIfPresent("continueTask")
    task = CreateApiTask("GET", "/api/me/items-in-progress?limit=20", invalid, { timeoutMs: 20000 })
    task.id = "continueTask"
    task.observeField("response", "onContinue")
    m.top.AppendChild(task)
End Sub

Sub LoadLibraryItems(libId as String)
    if libId = invalid or libId = "" then return
    taskId = "items_" + libId
    RemoveTaskIfPresent(taskId)
    path = "/api/libraries/" + libId + "/items?limit=20&page=0&sort=media.metadata.title"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = taskId
    task.observeField("response", "onLibraryItems")
    m.top.AppendChild(task)
    if m.itemTasks = invalid then m.itemTasks = []
    m.itemTasks.Push(task)
End Sub

Sub RemoveTaskIfPresent(id as String)
    if id = invalid or id = "" then return
    task = m.top.FindNode(id)
    if task <> invalid then m.top.RemoveChild(task)
End Sub

' ------------------------------------------------------------------
' Response handlers
' ------------------------------------------------------------------

Sub onLibraries()
    if m.sessionExpired then return
    task = m.top.FindNode("libsTask")
    if task = invalid then return
    response = task.response
    if response = invalid then return
    m.top.RemoveChild(task)

    if IsUnauthorized(response) then
        HandleUnauthorized()
        return
    end if

    if response.ok and response.json <> invalid then
        m.libraryShelves = []
        libs = GetProp(response.json, "libraries", [])
        if Type(libs) <> "roArray" then libs = []
        for each lib in libs
            if SafeStr(GetProp(lib, "mediaType", ""), "") = "book" then
                id = SafeStr(GetProp(lib, "id", ""), "")
                if id <> "" then
                    m.libraryShelves.Push({
                        id: id
                        name: SafeStr(GetProp(lib, "name", ""), "Library")
                        total: 0
                        items: []
                        dirty: false
                        node: invalid
                    })
                end if
            end if
        end for
        m.libsLoaded = true
        for each shelf in m.libraryShelves
            LoadLibraryItems(shelf.id)
        end for
    else
        ShowRetryError()
    end if

    RebuildShelves()
    FinishInitial()
End Sub

Sub onProgress()
    if m.sessionExpired then return
    task = m.top.FindNode("progressTask")
    if task = invalid then return
    response = task.response
    if response = invalid then return
    m.top.RemoveChild(task)

    if IsUnauthorized(response) then
        HandleUnauthorized()
        return
    end if

    if response.ok and response.json <> invalid then
        entries = GetProp(response.json, "mediaProgress", [])
        if Type(entries) = "roArray" then
            map = {}
            for each entry in entries
                key = SafeStr(GetProp(entry, "libraryItemId", ""), "")
                if key = "" then key = SafeStr(GetProp(entry, "itemId", ""), "")
                if key <> "" then map[key] = entry
            end for
            m.progressMap = map
            m.continueDirty = true
        end if
    else
        ShowRetryError()
    end if

    RebuildShelves()
    FinishInitial()
End Sub

Sub onContinue()
    if m.sessionExpired then return
    task = m.top.FindNode("continueTask")
    if task = invalid then return
    response = task.response
    if response = invalid then return
    m.top.RemoveChild(task)

    if IsUnauthorized(response) then
        HandleUnauthorized()
        return
    end if

    if response.ok and response.json <> invalid then
        items = GetProp(response.json, "libraryItems", invalid)
        if items = invalid then items = GetProp(response.json, "results", [])
        if Type(items) <> "roArray" then items = []
        m.continueItems = items
        m.continueDirty = true
    else
        ShowRetryError()
    end if

    RebuildShelves()
    FinishInitial()
End Sub

' Item task responses share one handler; drain every completed task.
Sub onLibraryItems()
    if m.sessionExpired then return
    if m.itemTasks = invalid then return

    remaining = []
    for each task in m.itemTasks
        if task <> invalid then
            if task.response <> invalid then
                ProcessLibraryItemsTask(task, task.response)
            else
                remaining.Push(task)
            end if
        end if
    end for
    m.itemTasks = remaining
End Sub

Sub ProcessLibraryItemsTask(task as Object, response as Object)
    if task = invalid or response = invalid then return
    m.top.RemoveChild(task)

    if IsUnauthorized(response) then
        HandleUnauthorized()
        return
    end if

    libId = ""
    taskId = task.id
    if taskId <> invalid then
        if taskId.Len() > 6 and taskId.Left(6) = "items_" then
            libId = taskId.Right(taskId.Len() - 6)
        end if
    end if

    shelf = FindShelf(libId)
    if shelf = invalid then return

    if response.ok and response.json <> invalid then
        results = GetProp(response.json, "results", [])
        if Type(results) <> "roArray" then results = []
        total = GetProp(response.json, "total", results.Count())
        shelf.items = results
        shelf.total = ToNumber(total)
        shelf.dirty = true
    else
        ShowRetryError()
    end if

    RebuildShelves()
End Sub

Sub FinishInitial()
    if m.initialPending > 0 then m.initialPending = m.initialPending - 1
    if m.initialPending <= 0 then
        m.initialPending = 0
        if m.loading <> invalid then m.loading.visible = false
        UpdateEmptyState()
        TryInitialFocus()
    end if
End Sub

Sub ShowRetryError()
    if m.errorLabel <> invalid then m.errorLabel.visible = true
End Sub

Sub UpdateEmptyState()
    if m.emptyState = invalid then return
    show = false
    if m.libsLoaded and m.initialPending <= 0 then
        if m.libraryShelves <> invalid and m.libraryShelves.Count() = 0 then
            if m.continueRenderCount <= 0 then show = true
        end if
    end if
    m.emptyState.visible = show
End Sub

Function IsUnauthorized(response as Object) as Boolean
    if response = invalid then return false
    return ToNumber(GetProp(response, "code", 0)) = 401
End Function

Sub HandleUnauthorized()
    if m.sessionExpired then return
    m.sessionExpired = true
    if m.loading <> invalid then m.loading.visible = false
    ClearConfig()
    m.global.config = GetConfig()
    ReplaceRoute(m.global, "login", { message: "Your session expired. Please log in again." })
End Sub

Function FindShelf(libId as String) as Object
    if m.libraryShelves = invalid then return invalid
    for each shelf in m.libraryShelves
        if shelf.id = libId then return shelf
    end for
    return invalid
End Function

' ------------------------------------------------------------------
' Shelves
' ------------------------------------------------------------------

Sub RebuildShelves()
    if m.sessionExpired then return
    if m.shelvesGroup = invalid or m.continueRow = invalid then return

    if m.continueDirty then
        m.continueRow.content = BuildContinueContent()
        m.continueDirty = false
    end if

    continueVisible = (m.continueRenderCount > 0)
    m.continueVisible = continueVisible
    if m.continueSection <> invalid then m.continueSection.visible = continueVisible

    oldRow = invalid
    if m.focusArea = "content" and m.focusShelves <> invalid and m.focusShelves.Count() > 0 then
        if m.shelfIndex >= 0 and m.shelfIndex < m.focusShelves.Count() then
            oldRow = m.focusShelves[m.shelfIndex]
        end if
    end if

    startY = 90
    if continueVisible then startY = 402
    y = startY

    rows = []
    tops = []
    bottoms = []

    if continueVisible then
        rows.Push(m.continueRow)
        tops.Push(90)
        bottoms.Push(392)
    end if

    if m.libraryShelves <> invalid then
        for each shelf in m.libraryShelves
            hasItems = false
            if shelf.items <> invalid and shelf.items.Count() > 0 then hasItems = true

            if hasItems then
                EnsureShelfNode(shelf)
                if shelf.node <> invalid then
                    node = shelf.node
                    node.group.visible = true
                    node.group.translation = [0, y]
                    node.label.text = SafeStr(shelf.name, "Library")
                    node.caption.text = BookCountText(shelf.total)
                    if shelf.dirty then
                        node.row.content = BuildLibraryContent(shelf.items, shelf.id)
                        shelf.dirty = false
                    end if
                    rows.Push(node.row)
                    tops.Push(y)
                    bottoms.Push(y + 42 + 390)
                end if
                y = y + 42 + 390 + 30
            else if shelf.node <> invalid then
                shelf.node.group.visible = false
            end if
        end for
    end if

    m.focusShelves = rows
    m.shelfTops = tops
    m.shelfBottoms = bottoms
    if bottoms.Count() > 0 then
        m.contentBottom = bottoms[bottoms.Count() - 1]
    else
        m.contentBottom = 0
    end if

    ' Keep real focus on the same shelf across incremental rebuilds.
    if m.focusArea = "content" then
        newIndex = -1
        if oldRow <> invalid then
            for i = 0 to rows.Count() - 1
                if rows[i] = oldRow then newIndex = i
            end for
        end if

        if newIndex >= 0 then
            m.shelfIndex = newIndex
            rows[newIndex].setFocus(true)
        else if rows.Count() > 0 then
            FocusShelf(0)
        else
            SetNavFocus()
        end if
    end if

    if m.focusArea = "content" then ApplyScroll()
    UpdateEmptyState()
    TryInitialFocus()
End Sub

Sub EnsureShelfNode(shelf as Object)
    if shelf = invalid then return
    if shelf.node <> invalid then return

    group = CreateObject("roSGNode", "Group")
    group.translation = [0, 0]
    group.width = 1584
    group.height = 432

    label = CreateObject("roSGNode", "Label")
    label.translation = [0, 0]
    label.width = 1200
    label.height = 42
    label.font = ThemeFont("h3")
    label.color = ThemeColor("text/primary")
    label.maxLines = 1
    label.wrap = false

    caption = CreateObject("roSGNode", "Label")
    caption.translation = [0, 0]
    caption.width = 1584
    caption.height = 42
    caption.font = ThemeFont("caption")
    caption.color = ThemeColor("text/secondary")
    caption.horizAlign = "right"
    caption.maxLines = 1
    caption.wrap = false

    row = CreateObject("roSGNode", "RowList")
    row.translation = [0, 42]
    row.width = 1584
    row.height = 390
    row.numRows = 1
    row.itemComponentName = "BookCard"
    row.rowItemSize = [ [300, 390] ]
    row.rowItemSpacing = [ [24, 0] ]
    row.rowFocusAnimationStyle = "floatingFocus"
    row.drawFocusFeedback = true
    row.focusBitmapBlendColor = ThemeColor("accent")
    row.focusFootprintBlendColor = ThemeColor("accent")
    row.observeField("rowItemFocused", "onRowItemFocused")
    row.observeField("rowItemSelected", "onRowItemSelected")

    group.AppendChild(label)
    group.AppendChild(caption)
    group.AppendChild(row)
    m.shelvesGroup.AppendChild(group)

    shelf.node = {
        group: group
        label: label
        caption: caption
        row: row
    }
End Sub

Function BuildContinueContent() as Object
    content = CreateObject("roSGNode", "ContentNode")
    row = CreateObject("roSGNode", "ContentNode")
    count = 0

    if m.continueItems <> invalid then
        for each item in m.continueItems
            node = BuildContinueItem(item)
            if node <> invalid then
                row.AppendChild(node)
                count = count + 1
            end if
        end for
    end if

    content.AppendChild(row)
    m.continueRenderCount = count
    return content
End Function

Function BuildContinueItem(item as Object) as Object
    if item = invalid then return invalid

    id = SafeStr(GetProp(item, "id", GetProp(item, "libraryItemId", "")), "")
    if id = "" then return invalid

    entry = invalid
    if m.progressMap <> invalid and m.progressMap.DoesExist(id) then entry = m.progressMap[id]
    if entry = invalid then entry = GetProp(item, "userMediaProgress", invalid)

    duration = ToNumber(GetProp(entry, "duration", 0))
    currentTime = ToNumber(GetProp(entry, "currentTime", 0))
    fraction = ToNumber(GetProp(entry, "progress", 0))
    if fraction <= 0 and duration > 0 then fraction = currentTime / duration
    if fraction < 0 then fraction = 0
    if fraction >= 0.95 then return invalid

    meta = GetProp(GetProp(item, "media", invalid), "metadata", invalid)
    title = SafeStr(GetProp(meta, "title", ""), "")
    author = SafeStr(GetProp(meta, "authorName", ""), "")
    libId = SafeStr(GetProp(item, "libraryId", ""), "")

    remaining = duration - currentTime
    if remaining < 0 then remaining = 0
    subtitle = ""
    if duration > 0 then subtitle = FormatDurationShort(remaining) + " left"

    node = CreateObject("roSGNode", "ContentNode")
    node.id = id
    node.title = title
    node.authorText = author
    node.coverUrl = CoverUrl(m.global.config, id, 300)
    node.progress = fraction
    node.subtitle = subtitle
    node.addFields({ libraryId: libId })
    return node
End Function

Function BuildLibraryContent(items as Object, libId as String) as Object
    content = CreateObject("roSGNode", "ContentNode")
    row = CreateObject("roSGNode", "ContentNode")

    if items <> invalid then
        for each item in items
            if item <> invalid then
                id = SafeStr(GetProp(item, "id", ""), "")
                if id <> "" then
                    meta = GetProp(GetProp(item, "media", invalid), "metadata", invalid)
                    node = CreateObject("roSGNode", "ContentNode")
                    node.id = id
                    node.title = SafeStr(GetProp(meta, "title", ""), "")
                    node.description = SafeStr(GetProp(meta, "authorName", ""), "")
                    node.coverUrl = CoverUrl(m.global.config, id, 300)
                    node.addFields({ libraryId: libId })
                    row.AppendChild(node)
                end if
            end if
        end for
    end if

    content.AppendChild(row)
    return content
End Function

Function BookCountText(total as Dynamic) as String
    count = Int(ToNumber(total))
    if count < 0 then count = 0
    if count = 1 then return "1 book"
    return count.ToStr() + " books"
End Function

' ------------------------------------------------------------------
' Selection
' ------------------------------------------------------------------

' Returns the RowList that fired a field observer, so shared handlers never
' read a stale selection from a different shelf.
Function SenderRow(evt as Object) as Object
    if evt <> invalid and Type(evt) = "roSGNodeEvent" then
        node = evt.GetRoSGNode()
        if node <> invalid then return node
    end if
    return invalid
End Function

Sub onRowItemFocused(evt as Object)
    if m.focusArea <> "content" then return
    if m.focusShelves = invalid or m.focusShelves.Count() = 0 then return
    if m.shelfIndex < 0 or m.shelfIndex > m.focusShelves.Count() - 1 then return

    row = SenderRow(evt)
    if row = invalid then row = m.focusShelves[m.shelfIndex]
    if row = invalid or row <> m.focusShelves[m.shelfIndex] then return
    focusedPos = row.rowItemFocused
    if focusedPos <> invalid and Type(focusedPos) = "roArray" and focusedPos.Count() >= 2 then
        m.currentColumn = focusedPos[1]
    end if
End Sub

Sub onRowItemSelected(evt as Object)
    row = SenderRow(evt)
    if row = invalid then return
    selected = row.rowItemSelected
    if selected <> invalid and Type(selected) = "roArray" and selected.Count() >= 2 then
        OpenRowItem(row, selected[0], selected[1])
    end if
End Sub

Sub OpenRowItem(row as Object, rowIndex as Integer, colIndex as Integer)
    content = row.content
    if content = invalid then return
    rowNode = content.getChild(rowIndex)
    if rowNode = invalid then return
    item = rowNode.getChild(colIndex)
    if item = invalid then return
    OpenItem(item)
End Sub

Sub OpenSelectedItem()
    if m.focusArea <> "content" then return
    if m.focusShelves = invalid or m.focusShelves.Count() = 0 then return

    idx = m.shelfIndex
    if idx < 0 or idx > m.focusShelves.Count() - 1 then return
    row = m.focusShelves[idx]
    if row = invalid then return

    content = row.content
    if content = invalid then return
    rowNode = content.getChild(0)
    if rowNode = invalid then return

    col = m.currentColumn
    if col < 0 then col = 0
    if col > rowNode.GetChildCount() - 1 then col = 0
    item = rowNode.getChild(col)
    if item = invalid then return
    OpenItem(item)
End Sub

Sub OpenItem(item as Object)
    if item = invalid then return
    id = ContentValue(item, "id", "")
    if id = "" then return

    params = { itemId: id }
    libId = ContentValue(item, "libraryId", "")
    if libId <> "" then params.libraryId = libId
    NavigateTo(m.global, "detail", params)
End Sub

Function ContentValue(node as Object, key as String, fallback as String) as String
    if node = invalid then return fallback
    if Type(node) = "roSGNode" and node.hasField(key) then
        return SafeStr(node.getField(key), fallback)
    end if
    return fallback
End Function

' ------------------------------------------------------------------
' Focus
' ------------------------------------------------------------------

Sub SetNavFocus()
    if m.nav = invalid then return
    m.focusArea = "nav"
    if m.navIndex < 0 then m.navIndex = 0
    m.nav.focusedIndex = m.navIndex
    m.nav.setFocus(true)
End Sub

Sub FocusShelf(index as Integer)
    if m.focusShelves = invalid or m.focusShelves.Count() = 0 then
        SetNavFocus()
        return
    end if

    idx = index
    if idx < 0 then idx = 0
    if idx > m.focusShelves.Count() - 1 then idx = m.focusShelves.Count() - 1

    row = m.focusShelves[idx]
    if row = invalid then
        SetNavFocus()
        return
    end if

    m.focusArea = "content"
    m.shelfIndex = idx
    m.currentColumn = 0
    m.nav.focusedIndex = -1
    row.setFocus(true)

    focusedPos = row.rowItemFocused
    if focusedPos <> invalid and Type(focusedPos) = "roArray" and focusedPos.Count() >= 2 then
        m.currentColumn = focusedPos[1]
    end if

    ApplyScroll()
End Sub

Sub FocusFirstShelf()
    if m.focusShelves <> invalid and m.focusShelves.Count() > 0 then
        FocusShelf(0)
    else
        SetNavFocus()
    end if
End Sub

Sub FocusFirstLibraryShelf()
    if m.focusShelves = invalid or m.focusShelves.Count() = 0 then
        SetNavFocus()
        return
    end if

    start = 0
    if m.continueVisible then start = 1

    if start > m.focusShelves.Count() - 1 then
        SetNavFocus()
        return
    end if
    FocusShelf(start)
End Sub

Sub TryInitialFocus()
    if m.initialPending > 0 then return
    if m.initialFocusDone then return
    if m.userInteracted then
        m.initialFocusDone = true
        return
    end if
    if m.focusShelves <> invalid and m.focusShelves.Count() > 0 then
        m.initialFocusDone = true
        FocusShelf(0)
    end if
End Sub

Sub ApplyScroll()
    if m.contentGroup = invalid then return

    rowCount = 0
    if m.focusShelves <> invalid then rowCount = m.focusShelves.Count()
    if rowCount = 0 then
        m.contentGroup.translation = [276, 0]
        return
    end if

    idx = m.shelfIndex
    if idx < 0 then idx = 0
    if idx > rowCount - 1 then idx = rowCount - 1

    top = 0
    bottom = 0
    if m.shelfTops <> invalid and idx < m.shelfTops.Count() then top = m.shelfTops[idx]
    if m.shelfBottoms <> invalid and idx < m.shelfBottoms.Count() then bottom = m.shelfBottoms[idx]

    ty = m.contentGroup.translation[1]
    if top + ty < 60 then ty = 60 - top
    if bottom + ty > 1020 then ty = 1020 - bottom

    ' Never scroll the last shelf above the content-safe bottom edge.
    minTy = 1020 - m.contentBottom
    if minTy > 0 then minTy = 0
    if ty < minTy then ty = minTy
    if ty > 0 then ty = 0

    m.contentGroup.translation = [276, ty]
End Sub

' ------------------------------------------------------------------
' Left rail
' ------------------------------------------------------------------

Sub onNavSelected()
    if m.nav = invalid then return
    id = m.nav.navSelected
    m.nav.navSelected = ""
    if id = invalid or id = "" then return

    if id = "home" then
        FocusFirstShelf()
    else if id = "libraries" then
        FocusFirstLibraryShelf()
    else if id = "settings" then
        OpenSettings()
    else if id = "logout" then
        ClearConfig()
        m.global.config = GetConfig()
        ReplaceRoute(m.global, "setup", {})
        return
    end if
End Sub

Sub onNavFocusIndexChanged()
    if m.nav = invalid then return
    value = m.nav.focusedIndex
    if value <> invalid and value >= 0 then
        if value <> m.navIndex then m.userInteracted = true
        m.navIndex = value
    end if
End Sub

' ------------------------------------------------------------------
' Settings modal
' ------------------------------------------------------------------

Sub OpenSettings()
    config = m.global.config
    url = ""
    if config <> invalid then url = SafeStr(config.baseUrl, "")
    if url = "" then url = "not set"

    m.settingsServer.text = "Server: " + url
    m.settingsModal.visible = true
    m.focusArea = "modal"
    m.nav.focusedIndex = -1
    m.settingsClose.selected = false
    m.settingsClose.focused = true
    m.settingsClose.setFocus(true)
End Sub

Sub CloseSettings()
    if m.settingsModal <> invalid then m.settingsModal.visible = false
    if m.settingsClose <> invalid then m.settingsClose.focused = false
    SetNavFocus()
End Sub

Sub onSettingsCloseSelected()
    if m.settingsClose = invalid then return
    m.settingsClose.selected = false
    if m.settingsModal <> invalid and m.settingsModal.visible then CloseSettings()
End Sub

' ------------------------------------------------------------------
' Key handling
' ------------------------------------------------------------------

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if m.settingsModal <> invalid and m.settingsModal.visible then
        return HandleModalKey(key, press)
    end if
    if not press then return false

    m.userInteracted = true
    keyLower = LCase(key)

    if keyLower = "back" then return false

    if keyLower = "options" or key = "*" then
        ReloadAll()
        return true
    end if

    if m.focusArea = "nav" then
        if keyLower = "right" then
            if m.focusShelves <> invalid and m.focusShelves.Count() > 0 then
                FocusShelf(m.shelfIndex)
                return true
            end if
        end if
        return false
    end if

    if m.focusArea <> "content" then return false

    if keyLower = "left" then
        if m.currentColumn <= 0 then
            SetNavFocus()
            return true
        end if
        return false
    end if

    if keyLower = "up" then
        if m.shelfIndex > 0 then
            FocusShelf(m.shelfIndex - 1)
        else
            SetNavFocus()
        end if
        return true
    end if

    if keyLower = "down" then
        if m.focusShelves <> invalid and m.shelfIndex < m.focusShelves.Count() - 1 then
            FocusShelf(m.shelfIndex + 1)
        end if
        return true
    end if

    if keyLower = "play" then
        OpenSelectedItem()
        return true
    end if

    return false
End Function

Function HandleModalKey(key as String, press as Boolean) as Boolean
    if not press then return true
    keyLower = LCase(key)
    if keyLower = "back" then
        CloseSettings()
        return true
    end if
    if keyLower = "ok" then return false
    return true
End Function
