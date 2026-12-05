' Book detail: cover, metadata, description, progress line, and Resume/Play
' plus Start over. The expanded item response uses the old metadata shape:
' authors[{id,name}], narrators[string], series[{id,name,sequence}].

Sub init()
    m.header = m.top.FindNode("header")
    m.coverBack = m.top.FindNode("coverBack")
    m.cover = m.top.FindNode("cover")
    m.title = m.top.FindNode("title")
    m.author = m.top.FindNode("author")
    m.meta = m.top.FindNode("meta")
    m.description = m.top.FindNode("description")
    m.progressLabel = m.top.FindNode("progressLabel")
    m.resumeButton = m.top.FindNode("resumeButton")
    m.startOverButton = m.top.FindNode("startOverButton")
    m.errorLabel = m.top.FindNode("errorLabel")
    m.retryButton = m.top.FindNode("retryButton")
    m.loading = m.top.FindNode("loading")

    m.itemId = ""
    m.libraryId = ""
    m.zone = "header"
    m.buttonIndex = 0
    m.hasProgress = false
    m.isLoading = false
    m.loaded = false
    m.errorText = ""

    applyStyles()
    applyLayout()
    readParams()

    m.header.observeField("backPressed", "onHeaderBack")
    m.resumeButton.observeField("selected", "onResumeSelected")
    m.startOverButton.observeField("selected", "onStartOverSelected")
    m.retryButton.observeField("selected", "onRetrySelected")

    m.errorLabel.visible = false
    m.retryButton.visible = false
    m.startOverButton.visible = false
    m.loading.visible = false

    focusHeader()
    ScheduleFocusTimer()

    if m.itemId = "" then
        m.loaded = true
        m.errorText = "Couldn't load this book. Check your connection and try again."
        render()
        focusError()
        return
    end if

    StartLoad()
End Sub

Sub applyStyles()
    m.header.showBack = true
    m.header.headerWidth = 1800
    m.header.title = ""

    m.coverBack.color = ThemeColor("surface/1")

    m.title.font = ThemeFont("h1")
    m.title.color = ThemeColor("text/primary")
    m.title.maxLines = 1
    m.title.wrap = false
    m.title.vertAlign = "center"

    m.author.font = ThemeFont("body")
    m.author.color = ThemeColor("text/primary")
    m.author.maxLines = 1
    m.author.wrap = false

    m.meta.font = ThemeFont("body-s")
    m.meta.color = ThemeColor("text/secondary")
    m.meta.maxLines = 1
    m.meta.wrap = false

    m.description.font = ThemeFont("body")
    m.description.color = ThemeColor("text/secondary")
    m.description.maxLines = 4
    m.description.wrap = true

    m.progressLabel.font = ThemeFont("caption")
    m.progressLabel.color = ThemeColor("text/secondary")
    m.progressLabel.maxLines = 1
    m.progressLabel.wrap = false

    m.errorLabel.font = ThemeFont("body-s")
    m.errorLabel.color = ThemeColor("error")
    m.errorLabel.maxLines = 2
    m.errorLabel.wrap = true
    m.errorLabel.vertAlign = "center"

    m.loading.message = "Loading…"
End Sub

Sub applyLayout()
    m.coverBack.translation = [60, 180]
    m.coverBack.width = 480
    m.coverBack.height = 480

    m.cover.translation = [60, 180]
    m.cover.width = 480
    m.cover.height = 480
    m.cover.loadWidth = 480
    m.cover.loadHeight = 480

    m.title.translation = [600, 180]
    m.title.width = 1260
    m.title.height = 60

    m.author.translation = [600, 292]
    m.author.width = 1260
    m.author.height = 36

    m.meta.translation = [600, 344]
    m.meta.width = 1260
    m.meta.height = 32

    m.description.translation = [600, 404]
    m.description.width = 1260
    m.description.height = 126

    m.progressLabel.translation = [600, 560]
    m.progressLabel.width = 1260
    m.progressLabel.height = 30

    m.resumeButton.translation = [600, 612]
    m.startOverButton.translation = [1196, 612]

    m.errorLabel.translation = [600, 612]
    m.errorLabel.width = 1260
    m.errorLabel.height = 60

    m.retryButton.translation = [600, 692]
End Sub

Sub readParams()
    params = m.global.routeParams
    if params = invalid then return
    m.itemId = SafeStr(GetProp(params, "itemId", invalid), "")
    m.libraryId = SafeStr(GetProp(params, "libraryId", invalid), "")
End Sub

' --- loading ---------------------------------------------------------------

Sub StartLoad()
    m.errorText = ""
    m.loaded = false
    m.isLoading = true
    render()
    loadItem()
End Sub

Sub loadItem()
    path = "/api/items/" + m.itemId + "?expanded=1&include=progress"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    task.id = "detailTask"
    task.observeField("response", "onItemLoaded")
    m.top.AppendChild(task)
End Sub

Sub onItemLoaded()
    task = m.top.FindNode("detailTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response <> invalid and response.ok and response.json <> invalid then
        item = response.json
        itemId = SafeStr(GetProp(item, "id", invalid), "")
        if itemId <> "" then m.itemId = itemId
        applyItem(item)
        m.loaded = true
        m.errorText = ""
    else
        m.loaded = true
        m.errorText = "Couldn't load this book. Check your connection and try again."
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
    m.errorLabel.visible = false
    m.retryButton.visible = false

    if m.isLoading then
        m.resumeButton.visible = false
        m.startOverButton.visible = false
        return
    end if

    if m.errorText <> "" then
        m.errorLabel.text = m.errorText
        m.errorLabel.visible = true
        m.retryButton.visible = true
        m.resumeButton.visible = false
        m.startOverButton.visible = false
        m.progressLabel.visible = false
        return
    end if

    m.resumeButton.visible = true
    m.startOverButton.visible = m.hasProgress
End Sub

Sub applyItem(item as Object)
    media = GetProp(item, "media", invalid)
    metadata = GetProp(media, "metadata", invalid)

    titleText = SafeStr(GetProp(metadata, "title", invalid), "")
    if titleText = "" then titleText = "Untitled"
    m.title.text = titleText

    authorName = PrimaryAuthor(metadata)
    narratorLine = NarratorText(metadata)
    authorLine = authorName
    if narratorLine <> "" then
        if authorLine <> "" then
            authorLine = authorLine + "  ·  Narrated by " + narratorLine
        else
            authorLine = "Narrated by " + narratorLine
        end if
    end if
    m.author.text = authorLine
    m.author.visible = (authorLine <> "")

    metaText = MetaLine(media, metadata)
    m.meta.text = metaText
    m.meta.visible = (metaText <> "")

    description = StripHtml(SafeStr(GetProp(metadata, "description", invalid), ""))
    m.description.text = description
    m.description.visible = (description <> "")

    m.cover.uri = CoverUrl(m.global.config, m.itemId, 480)

    applyProgress(item, media)
End Sub

Sub applyProgress(item as Object, media as Object)
    m.hasProgress = false
    m.progressLabel.visible = false

    progress = GetProp(item, "userMediaProgress", invalid)
    if progress = invalid then
        m.resumeButton.text = "Play"
        return
    end if

    currentTime = ToNumber(GetProp(progress, "currentTime", 0))
    finished = GetProp(progress, "isFinished", false)
    if finished = invalid then finished = false

    if currentTime > 0 then m.hasProgress = true

    if currentTime <= 0 or finished then
        m.resumeButton.text = "Play"
        return
    end if

    m.resumeButton.text = "Resume"

    duration = ToNumber(GetProp(media, "duration", 0))
    percent = ToNumber(GetProp(progress, "progress", invalid))
    if percent <= 0 and duration > 0 then percent = currentTime / duration
    if percent < 0 then percent = 0
    if percent > 1 then percent = 1
    percentText = Int(percent * 100 + 0.5)

    chapters = GetProp(media, "chapters", invalid)
    chapter = ChapterTitle(chapters, currentTime)

    remaining = duration - currentTime
    if remaining < 0 then remaining = 0

    line = percentText.ToStr() + "%"
    if chapter <> "" then line = line + " · " + chapter
    line = line + " — " + RemainingText(remaining) + " left"

    m.progressLabel.text = line
    m.progressLabel.visible = true
End Sub

' --- focus -----------------------------------------------------------------

Sub focusHeader()
    m.zone = "header"
    m.header.backFocused = true
    m.resumeButton.focused = false
    m.startOverButton.focused = false
    m.retryButton.focused = false
    m.header.setFocus(true)
End Sub

Sub focusButtons()
    m.zone = "buttons"
    m.header.backFocused = false
    m.retryButton.focused = false
    if m.buttonIndex <> 0 and not m.hasProgress then m.buttonIndex = 0
    updateButtonFocus()
End Sub

Sub focusError()
    m.zone = "error"
    m.header.backFocused = false
    m.resumeButton.focused = false
    m.startOverButton.focused = false
    m.retryButton.focused = true
    m.retryButton.setFocus(true)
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

Sub updateButtonFocus()
    m.resumeButton.focused = (m.zone = "buttons" and m.buttonIndex = 0)
    m.startOverButton.focused = (m.zone = "buttons" and m.buttonIndex = 1 and m.hasProgress)

    if m.zone = "buttons" then
        if m.buttonIndex = 1 and m.hasProgress then
            m.startOverButton.setFocus(true)
        else
            m.resumeButton.setFocus(true)
        end if
    end if
End Sub

Sub restoreFocus()
    if m.isLoading then return
    if m.errorText <> "" then
        focusError()
        return
    end if
    if not m.loaded then
        focusHeader()
        return
    end if
    m.buttonIndex = 0
    focusButtons()
End Sub

' --- events ----------------------------------------------------------------

Sub onHeaderBack()
    if m.header.backPressed then
        m.header.backPressed = false
        GoBack(m.global)
    end if
End Sub

Sub onResumeSelected()
    if not m.resumeButton.selected then return
    m.resumeButton.selected = false
    NavigateTo(m.global, "player", { itemId: m.itemId, libraryId: m.libraryId })
End Sub

Sub onStartOverSelected()
    if not m.startOverButton.selected then return
    m.startOverButton.selected = false
    NavigateTo(m.global, "player", { itemId: m.itemId, libraryId: m.libraryId, startAt: 0 })
End Sub

Sub onRetrySelected()
    if not m.retryButton.selected then return
    m.retryButton.selected = false
    if m.isLoading then return
    StartLoad()
End Sub

Sub onRefresh()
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

    if m.zone = "buttons" then
        if k = "up" then
            if m.buttonIndex = 1 then
                m.buttonIndex = 0
                updateButtonFocus()
            else
                focusHeader()
            end if
            return true
        else if k = "down" then
            if m.buttonIndex = 0 and m.hasProgress then
                m.buttonIndex = 1
                updateButtonFocus()
            end if
            return true
        end if
    else if m.zone = "header" then
        if k = "down" then
            if m.errorText <> "" then
                focusError()
                return true
            end if
            if m.loaded then
                m.buttonIndex = 0
                focusButtons()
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

' --- formatting helpers ----------------------------------------------------

Function PrimaryAuthor(metadata as Object) as String
    authors = GetProp(metadata, "authors", invalid)
    if Type(authors) = "roArray" and authors.Count() > 0 then
        name = SafeStr(GetProp(authors[0], "name", invalid), "")
        if name <> "" then return name
    end if
    return SafeStr(GetProp(metadata, "authorName", invalid), "")
End Function

Function NarratorText(metadata as Object) as String
    narrators = GetProp(metadata, "narrators", invalid)
    names = []
    if Type(narrators) = "roArray" then
        for each narrator in narrators
            name = ""
            if Type(narrator) = "roAssociativeArray" then
                name = SafeStr(GetProp(narrator, "name", invalid), "")
            else
                name = SafeStr(narrator, "")
            end if
            if name <> "" then names.Push(name)
        end for
    end if
    return JoinStrings(names, ", ")
End Function

Function MetaLine(media as Object, metadata as Object) as String
    parts = []

    seriesList = GetProp(metadata, "series", invalid)
    if Type(seriesList) = "roArray" and seriesList.Count() > 0 then
        series = seriesList[0]
        seriesName = SafeStr(GetProp(series, "name", invalid), "")
        if seriesName <> "" then
            line = seriesName
            sequence = SafeStr(GetProp(series, "sequence", invalid), "")
            if sequence <> "" then line = line + " #" + sequence
            parts.Push(line)
        end if
    end if

    duration = ToNumber(GetProp(media, "duration", 0))
    if duration > 0 then parts.Push(FormatDurationShort(duration))

    tracks = GetProp(media, "numTracks", invalid)
    if tracks <> invalid and ToNumber(tracks) > 0 then
        parts.Push(SafeStr(tracks, "") + " tracks")
    end if

    year = GetProp(metadata, "publishedYear", invalid)
    if year <> invalid and ToNumber(year) > 0 then parts.Push(SafeStr(year, ""))

    return JoinStrings(parts, " · ")
End Function

Function JoinStrings(parts as Object, separator as String) as String
    result = ""
    if Type(parts) <> "roArray" then return result
    for each part in parts
        text = SafeStr(part, "")
        if text <> "" then
            if result <> "" then result = result + separator
            result = result + text
        end if
    end for
    return result
End Function

Function ChapterTitle(chapters as Object, currentTime as Float) as String
    if Type(chapters) <> "roArray" then return ""

    index = 0
    for each chapter in chapters
        startTime = ToNumber(GetProp(chapter, "start", 0))
        endTime = ToNumber(GetProp(chapter, "end", 0))
        if currentTime >= startTime and currentTime < endTime then
            titleText = SafeStr(GetProp(chapter, "title", invalid), "")
            if titleText <> "" then return titleText
            return "Chapter " + (index + 1).ToStr()
        end if
        index = index + 1
    end for

    return ""
End Function

Function RemainingText(seconds as Dynamic) as String
    total = Int(ToNumber(seconds))
    if total < 0 then total = 0

    hours = Int(total / 3600)
    minutes = Int((total Mod 3600) / 60)
    secs = total Mod 60

    if hours > 0 then return hours.ToStr() + "h " + minutes.ToStr() + "m"
    if minutes > 0 then return minutes.ToStr() + "m"
    return secs.ToStr() + "s"
End Function

' Removes HTML tags and turns block breaks into newlines. Roku Labels do not
' render markup, so descriptions need this before display.
Function StripHtml(text as String) as String
    if text = invalid then return ""

    s = text
    s = s.Replace("<br/>", Chr(10))
    s = s.Replace("<br />", Chr(10))
    s = s.Replace("<br>", Chr(10))
    s = s.Replace("</p>", Chr(10))
    s = s.Replace("<p>", Chr(10))
    s = s.Replace("</div>", Chr(10))
    s = s.Replace("<div>", Chr(10))
    s = s.Replace("&nbsp;", " ")
    s = s.Replace("&amp;", "&")
    s = s.Replace("&lt;", "<")
    s = s.Replace("&gt;", ">")
    s = s.Replace("&quot;", Chr(34))
    s = s.Replace("&#39;", Chr(39))

    out = ""
    inTag = false
    i = 1
    while i <= s.Len()
        ch = s.Mid(i, 1)
        if inTag then
            if ch = ">" then inTag = false
        else if ch = "<" then
            inTag = true
        else
            out = out + ch
        end if
        i = i + 1
    end while

    lines = out.Split(Chr(10))
    result = ""
    for each rawLine in lines
        line = rawLine.Trim()
        if line <> "" then
            if result <> "" then result = result + Chr(10)
            result = result + line
        end if
    end for
    return result
End Function
