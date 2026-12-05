' Full-screen audio player. Owns a single Audio node and manages track
' transitions, seeking, chapter display, and progress sync manually.

Sub init()
    m.tracks = []
    m.chapters = []
    m.buttons = []
    m.trackIndex = -1
    m.totalDuration = 0.0
    m.pendingSeek = -1
    m.currentTrackStart = 0.0
    m.lastGlobalPosition = 0.0
    m.currentChapterTitle = ""
    m.finished = false
    m.loaded = false
    m.isPlaying = false
    m.transitioning = false
    m.exiting = false
    m.focusIndex = 2
    m.progressSeq = 0
    m.itemId = ""
    m.routeParams = {}

    m.background = m.top.FindNode("background")
    m.backdrop = m.top.FindNode("backdrop")
    m.scrim = m.top.FindNode("scrim")
    m.gradient = m.top.FindNode("gradient")
    m.contentGroup = m.top.FindNode("contentGroup")
    m.cover = m.top.FindNode("cover")
    m.titleLabel = m.top.FindNode("title")
    m.authorLabel = m.top.FindNode("author")
    m.chapterLabel = m.top.FindNode("chapter")
    m.seriesLabel = m.top.FindNode("series")
    m.progressBar = m.top.FindNode("progressBar")
    m.elapsedLabel = m.top.FindNode("elapsed")
    m.remainingLabel = m.top.FindNode("remaining")
    m.bufferingLabel = m.top.FindNode("buffering")
    m.controlsGroup = m.top.FindNode("controlsGroup")
    m.captionLabel = m.top.FindNode("caption")
    m.errorLabel = m.top.FindNode("errorLabel")
    m.loading = m.top.FindNode("loading")
    m.audio = m.top.FindNode("audio")
    m.progressTimer = m.top.FindNode("progressTimer")

    m.rewindButton = m.top.FindNode("rewindButton")
    m.prevButton = m.top.FindNode("prevButton")
    m.playPauseButton = m.top.FindNode("playPauseButton")
    m.nextButton = m.top.FindNode("nextButton")
    m.forwardButton = m.top.FindNode("forwardButton")
    m.buttons = [m.rewindButton, m.prevButton, m.playPauseButton, m.nextButton, m.forwardButton]

    applyTheme()
    configureButtons()

    m.top.focusable = true
    m.audio.notificationInterval = 0.5
    m.progressTimer.control = "stop"

    m.audio.observeField("state", "onAudioState")
    m.audio.observeField("position", "onAudioPosition")
    m.progressTimer.observeField("fire", "onProgressTimer")

    m.rewindButton.observeField("selected", "onRewindSelected")
    m.prevButton.observeField("selected", "onPrevSelected")
    m.playPauseButton.observeField("selected", "onPlayPauseSelected")
    m.nextButton.observeField("selected", "onNextSelected")
    m.forwardButton.observeField("selected", "onForwardSelected")

    params = m.global.routeParams
    if params <> invalid and Type(params) = "roAssociativeArray" then m.routeParams = params
    m.itemId = SafeStr(GetProp(m.routeParams, "itemId", ""), "")
    if m.itemId = "" then
        showError("Couldn't open this book.")
        return
    end if

    m.loading.visible = true
    m.top.setFocus(true)
    ScheduleFocusTimer()
    loadItem()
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
    if m.loaded then
        setFocusedControl(m.focusIndex)
    else
        m.top.focusable = true
        m.top.setFocus(true)
    end if
End Sub

Sub applyTheme()
    m.background.color = ThemeColor("bg/base")
    m.scrim.color = ThemeColor("scrim")
    if m.gradient <> invalid then m.gradient.blendColor = "0x000000FF"

    m.titleLabel.font = ThemeFont("display")
    m.titleLabel.color = ThemeColor("text/primary")
    m.authorLabel.font = ThemeFont("body")
    m.authorLabel.color = ThemeColor("text/secondary")
    m.chapterLabel.font = ThemeFont("body-s")
    m.chapterLabel.color = ThemeColor("accent")
    m.seriesLabel.font = ThemeFont("caption")
    m.seriesLabel.color = ThemeColor("text/secondary")
    m.elapsedLabel.font = ThemeFont("body-s")
    m.elapsedLabel.color = ThemeColor("text/secondary")
    m.remainingLabel.font = ThemeFont("body-s")
    m.remainingLabel.color = ThemeColor("text/secondary")
    m.bufferingLabel.font = ThemeFont("body-s")
    m.bufferingLabel.color = ThemeColor("text/secondary")
    m.captionLabel.font = ThemeFont("caption")
    m.captionLabel.color = ThemeColor("text/secondary")
    m.errorLabel.font = ThemeFont("body-s")
    m.errorLabel.color = ThemeColor("error")

    m.cover.loadDisplayMode = "scaleToFit"
    m.cover.loadWidth = 480
    m.cover.loadHeight = 480
    m.backdrop.loadDisplayMode = "scaleToZoom"
    m.backdrop.loadWidth = 480
    m.backdrop.loadHeight = 480
    m.backdrop.opacity = 0.18

    m.progressBar.barWidth = 1170
    m.progressBar.barHeight = 6
    m.progressBar.showHandle = true
    m.progressBar.progress = 0

    m.contentGroup.visible = false
    m.controlsGroup.visible = false
    m.captionLabel.visible = false
    m.bufferingLabel.visible = false
    m.seriesLabel.visible = false
    m.errorLabel.visible = false
    m.loading.visible = false
End Sub

Sub configureButtons()
    for i = 0 to m.buttons.Count() - 1
        m.buttons[i].disabled = true
        m.buttons[i].focused = false
        m.buttons[i].selected = false
    end for
    m.playPauseButton.iconUri = "pkg:/images/icon_play_60.png"
End Sub

Sub loadItem()
    path = "/api/items/" + m.itemId + "?expanded=1&include=progress"
    task = CreateApiTask("GET", path, invalid, { timeoutMs: 20000 })
    if task = invalid then
        showError(LoadFailedText())
        return
    end if
    task.id = "itemTask"
    task.observeField("response", "onItemLoaded")
    m.top.AppendChild(task)
End Sub

Sub onItemLoaded()
    task = m.top.FindNode("itemTask")
    if task = invalid then return
    response = task.response
    m.top.RemoveChild(task)

    if response = invalid then
        showError(LoadFailedText())
        return
    end if
    if not response.ok or response.json = invalid then
        showError(LoadFailedText())
        return
    end if

    applyItemData(response.json)
End Sub

Sub applyItemData(json as Object)
    media = GetProp(json, "media", invalid)
    if media = invalid then
        showError(PlaybackFailedText())
        return
    end if

    tracks = GetProp(media, "tracks", invalid)
    if tracks = invalid or Type(tracks) <> "roArray" or tracks.Count() = 0 then
        showError(PlaybackFailedText())
        return
    end if

    m.tracks = tracks
    chapters = GetProp(media, "chapters", invalid)
    if chapters <> invalid and Type(chapters) = "roArray" then
        m.chapters = chapters
    else
        m.chapters = []
    end if
    m.totalDuration = ComputeTotalDuration(media)
    if m.totalDuration < 0 then m.totalDuration = 0

    metadata = GetProp(media, "metadata", invalid)
    title = "Untitled"
    if metadata <> invalid then title = SafeStr(GetProp(metadata, "title", ""), "")
    if title = "" then title = SafeStr(GetProp(media, "title", ""), "")
    if title = "" then title = "Untitled"
    m.titleLabel.text = title

    author = AuthorsText(metadata)
    if author = "" then author = "Unknown author"
    m.authorLabel.text = author

    series = SeriesText(metadata)
    m.seriesLabel.text = series
    m.seriesLabel.visible = (series <> "")

    coverImageUrl = CoverUrl(m.global.config, m.itemId, 480)
    m.cover.uri = coverImageUrl
    m.backdrop.uri = coverImageUrl

    start = ComputeStartPosition(m.routeParams, json)
    if start < 0 then start = 0
    if m.totalDuration > 0 and start > m.totalDuration then start = m.totalDuration

    index = FindTrackIndexForPosition(start)
    if index < 0 then index = 0
    offset = start - TrackStartOffset(index)
    if offset < 0 then offset = 0
    trackLength = TrackDuration(index)
    if trackLength > 0 and offset > trackLength then offset = trackLength

    m.loaded = true
    m.errorLabel.text = ""
    m.errorLabel.visible = false
    m.contentGroup.visible = true
    m.controlsGroup.visible = true
    m.captionLabel.visible = true
    m.loading.visible = false
    setControlsDisabled(false)

    loadTrack(index, offset)
    setFocusedControl(2)
    ' Once controls have focus, keep the root out of the focus chain.
    m.top.focusable = false
End Sub

Function ComputeStartPosition(params as Object, json as Object) as Double
    startAt = invalid
    if params <> invalid then startAt = GetProp(params, "startAt", invalid)
    if startAt <> invalid then
        kind = Type(startAt)
        if kind = "Integer" or kind = "LongInteger" or kind = "Float" or kind = "Double" then
            value = ToNumber(startAt)
            if value >= 0 then return value
        end if
    end if

    progress = GetProp(json, "userMediaProgress", invalid)
    if progress <> invalid then
        finished = GetProp(progress, "isFinished", false)
        if finished <> true then
            current = GetProp(progress, "currentTime", invalid)
            if current <> invalid then
                value = ToNumber(current)
                if value >= 0 then return value
            end if
        end if
    end if
    return 0.0
End Function

Function ComputeTotalDuration(media as Object) as Double
    total = ToNumber(GetProp(media, "duration", 0))
    if total > 0 then return total

    tracks = GetProp(media, "tracks", invalid)
    if tracks <> invalid and Type(tracks) = "roArray" then
        sum = 0.0
        for each track in tracks
            sum = sum + ToNumber(GetProp(track, "duration", 0))
        end for
        return sum
    end if
    return 0.0
End Function

Function AuthorsText(metadata as Object) as String
    result = ""
    if metadata = invalid then return result
    authors = GetProp(metadata, "authors", invalid)
    if authors = invalid or Type(authors) <> "roArray" then return result

    for each author in authors
        name = ""
        if Type(author) = "roAssociativeArray" then
            name = SafeStr(GetProp(author, "name", ""), "")
        else
            name = SafeStr(author, "")
        end if
        if name <> "" then
            if result <> "" then result = result + ", "
            result = result + name
        end if
    end for
    return result
End Function

Function SeriesText(metadata as Object) as String
    result = ""
    if metadata = invalid then return result

    name = SafeStr(GetProp(metadata, "seriesName", ""), "")
    if name <> "" then return name

    series = GetProp(metadata, "series", invalid)
    if series = invalid or Type(series) <> "roArray" or series.Count() = 0 then return result
    first = series[0]
    if Type(first) = "roAssociativeArray" then
        name = SafeStr(GetProp(first, "name", ""), "")
        sequence = SafeStr(GetProp(first, "sequence", ""), "")
        if name <> "" then
            result = name
            if sequence <> "" then result = result + " #" + sequence
        end if
    else
        result = SafeStr(first, "")
    end if
    return result
End Function

Function FindTrackIndexForPosition(position as Double) as Integer
    if m.tracks = invalid or m.tracks.Count() = 0 then return -1
    index = 0
    for i = 0 to m.tracks.Count() - 1
        if position >= TrackStartOffset(i) then index = i
    end for
    return index
End Function

Function TrackStartOffset(index as Integer) as Double
    if m.tracks = invalid or index < 0 or index > m.tracks.Count() - 1 then return 0.0
    return ToNumber(GetProp(m.tracks[index], "startOffset", 0))
End Function

Function TrackDuration(index as Integer) as Double
    if m.tracks = invalid or index < 0 or index > m.tracks.Count() - 1 then return 0.0
    length = ToNumber(GetProp(m.tracks[index], "duration", 0))
    if length <= 0 and index < m.tracks.Count() - 1 then
        length = TrackStartOffset(index + 1) - TrackStartOffset(index)
    end if
    if length < 0 then length = 0
    return length
End Function

Function StreamFormatForTrack(track as Object) as String
    ext = ""
    metadata = GetProp(track, "metadata", invalid)
    if metadata <> invalid then ext = LCase(SafeStr(GetProp(metadata, "ext", ""), ""))
    if ext.Left(1) = "." and ext.Len() > 1 then ext = ext.Right(ext.Len() - 1)

    if ext = "mp3" then return "mp3"
    if ext = "m4b" or ext = "m4a" or ext = "mp4" then return "mp4"
    if ext = "aac" then return "aac"
    if ext = "flac" then return "flac"
    if ext = "ogg" or ext = "oga" or ext = "opus" then return "vorbis"
    if ext = "wav" then return "pcm"

    mime = LCase(SafeStr(GetProp(track, "mimeType", ""), ""))
    if Instr(1, mime, "mpeg") > 0 then return "mp3"
    if Instr(1, mime, "mp4") > 0 or Instr(1, mime, "m4a") > 0 or Instr(1, mime, "m4b") > 0 then return "mp4"
    if Instr(1, mime, "aac") > 0 then return "aac"
    if Instr(1, mime, "flac") > 0 then return "flac"
    if Instr(1, mime, "ogg") > 0 or Instr(1, mime, "opus") > 0 or Instr(1, mime, "vorbis") > 0 then return "vorbis"
    if Instr(1, mime, "wav") > 0 or Instr(1, mime, "pcm") > 0 then return "pcm"
    return "mp3"
End Function

Sub loadTrack(index as Integer, offsetSeconds as Double)
    if m.tracks = invalid or m.tracks.Count() = 0 then return
    if index < 0 then index = 0
    if index > m.tracks.Count() - 1 then index = m.tracks.Count() - 1

    track = m.tracks[index]
    m.trackIndex = index
    m.currentTrackStart = TrackStartOffset(index)
    m.transitioning = true
    stopProgressTimer()
    m.pendingSeek = ToNumber(offsetSeconds)
    if m.pendingSeek < 0 then m.pendingSeek = 0
    m.finished = false
    m.isPlaying = true
    m.bufferingLabel.visible = true
    m.errorLabel.visible = false

    node = CreateObject("roSGNode", "ContentNode")
    node.url = BuildMediaUrl(m.global.config, SafeStr(GetProp(track, "contentUrl", ""), ""))
    node.streamFormat = StreamFormatForTrack(track)
    title = SafeStr(GetProp(track, "title", ""), "")
    if title = "" then title = m.titleLabel.text
    node.title = title

    m.audio.contentIsPlaylist = false
    m.audio.content = node
    m.audio.control = "play"

    updatePlayPauseIcon()
    updateFocusCaption()
    UpdateProgressUI(m.currentTrackStart + m.pendingSeek)
End Sub

Sub onAudioState()
    if m.exiting then return
    if m.audio = invalid then return
    state = LCase(SafeStr(m.audio.state, ""))

    if state = "playing" then
        m.isPlaying = true
        m.transitioning = false
        m.bufferingLabel.visible = false
        m.errorLabel.visible = false
        if m.pendingSeek >= 0 then
            targetSeek = m.pendingSeek
            m.pendingSeek = -1
            m.audio.seek = targetSeek
        end if
        updatePlayPauseIcon()
        if m.loaded then startProgressTimer()
    else if state = "paused" then
        if m.transitioning then return
        m.isPlaying = false
        m.bufferingLabel.visible = false
        updatePlayPauseIcon()
        if m.loaded then
            stopProgressTimer()
            sendProgress(false, false, invalid)
        end if
    else if state = "buffering" then
        if m.loaded and not m.finished then m.bufferingLabel.visible = true
    else if state = "finished" then
        if m.finished or m.transitioning then return
        m.isPlaying = false
        m.pendingSeek = -1
        m.bufferingLabel.visible = false
        updatePlayPauseIcon()
        stopProgressTimer()
        if not m.loaded then return

        if m.tracks <> invalid and m.trackIndex >= 0 and m.trackIndex < m.tracks.Count() - 1 then
            nextIndex = m.trackIndex + 1
            loadTrack(nextIndex, 0)
            sendProgress(false, false, TrackStartOffset(nextIndex))
        else
            finishItem()
        end if
    else if state = "error" then
        m.transitioning = false
        m.isPlaying = false
        m.pendingSeek = -1
        m.bufferingLabel.visible = false
        updatePlayPauseIcon()
        stopProgressTimer()

        message = ""
        if m.audio.errorMsg <> invalid then message = SafeStr(m.audio.errorMsg, "")
        if message = "" then message = PlaybackFailedText()
        showError(message)
    else if state = "stopped" then
        m.isPlaying = false
        m.bufferingLabel.visible = false
        updatePlayPauseIcon()
    end if
End Sub

Sub onAudioPosition()
    if m.exiting then return
    if not m.loaded then return
    if m.pendingSeek >= 0 then return
    if m.finished then return
    UpdateProgressUI(CurrentGlobalPosition())
End Sub

Sub onProgressTimer()
    if m.exiting then return
    if not m.loaded then return
    if m.finished then return
    sendProgress(false, false, invalid)
End Sub

Sub startProgressTimer()
    if m.progressTimer <> invalid then m.progressTimer.control = "start"
End Sub

Sub stopProgressTimer()
    if m.progressTimer <> invalid then m.progressTimer.control = "stop"
End Sub

Function CurrentGlobalPosition() as Double
    if m.finished then return m.lastGlobalPosition
    positionSeconds = 0.0
    if m.audio <> invalid then positionSeconds = ToNumber(m.audio.position)
    return m.currentTrackStart + positionSeconds
End Function

Sub SeekGlobal(seconds as Double)
    if not m.loaded then return
    if m.tracks = invalid or m.tracks.Count() = 0 then return

    target = ToNumber(seconds)
    if target < 0 then target = 0
    if m.totalDuration > 0 and target > m.totalDuration then target = m.totalDuration

    index = FindTrackIndexForPosition(target)
    if index < 0 then index = 0
    start = TrackStartOffset(index)
    offset = target - start
    if offset < 0 then offset = 0
    trackLength = TrackDuration(index)
    if trackLength > 0 and offset > trackLength then offset = trackLength

    if index = m.trackIndex then
        wasFinished = m.finished
        m.finished = false
        m.pendingSeek = -1
        if m.audio <> invalid then
            m.audio.seek = offset
            if wasFinished then m.audio.control = "play"
        end if
        m.isPlaying = wasFinished or (m.audio <> invalid and LCase(SafeStr(m.audio.state, "")) = "playing")
        updatePlayPauseIcon()
        updateFocusCaption()
        UpdateProgressUI(target)
        sendProgress(false, false, target)
    else
        loadTrack(index, offset)
        sendProgress(false, false, target)
    end if
End Sub

Sub updateProgressUI(globalPosition as Double)
    total = m.totalDuration
    if total <= 0 then return

    positionSeconds = ToNumber(globalPosition)
    if positionSeconds < 0 then positionSeconds = 0
    if positionSeconds > total then positionSeconds = total

    m.lastGlobalPosition = positionSeconds
    m.progressBar.progress = positionSeconds / total
    m.elapsedLabel.text = FormatDuration(positionSeconds)

    remaining = total - positionSeconds
    if remaining < 0 then remaining = 0
    m.remainingLabel.text = "-" + FormatDuration(remaining)

    chapterTitle = ChapterLabelForPosition(positionSeconds)
    m.currentChapterTitle = chapterTitle
    m.chapterLabel.text = chapterTitle
End Sub

Function ChapterLabelForPosition(globalPosition as Double) as String
    if m.chapters = invalid or m.chapters.Count() = 0 then return ""
    count = m.chapters.Count()
    found = -1

    for i = 0 to count - 1
        chapter = m.chapters[i]
        if chapter <> invalid then
            start = ToNumber(GetProp(chapter, "start", 0))
            stopAt = ToNumber(GetProp(chapter, "end", 0))
            if stopAt <= start then
                if i < count - 1 then
                    stopAt = ToNumber(GetProp(m.chapters[i + 1], "start", m.totalDuration))
                else
                    stopAt = m.totalDuration
                end if
            end if
            if globalPosition >= start and (globalPosition < stopAt or i = count - 1) then
                found = i
                exit for
            end if
        end if
    end for

    if found < 0 then found = 0
    chapter = m.chapters[found]
    chapterTitle = SafeStr(GetProp(chapter, "title", ""), "")
    number = found + 1
    if chapterTitle <> "" then return "Chapter " + number.ToStr() + " · " + chapterTitle
    return "Chapter " + number.ToStr()
End Function

Function ControlLabels() as Object
    return [
        "Skip back 30 seconds"
        "Previous track"
        "Play/Pause"
        "Next track"
        "Skip forward 30 seconds"
    ]
End Function

Sub setFocusedControl(index as Integer)
    if m.buttons = invalid or m.buttons.Count() = 0 then return
    if index < 0 then index = 0
    if index > m.buttons.Count() - 1 then index = m.buttons.Count() - 1

    m.focusIndex = index
    for i = 0 to m.buttons.Count() - 1
        m.buttons[i].focused = false
    end for
    button = m.buttons[index]
    if button <> invalid and not button.disabled then
        button.focused = true
        button.setFocus(true)
    end if
    updateFocusCaption()
End Sub

Sub moveControlFocus(direction as Integer)
    if not m.loaded then return
    setFocusedControl(m.focusIndex + direction)
End Sub

Sub updateFocusCaption()
    if m.captionLabel = invalid then return
    if m.finished then
        m.captionLabel.text = "Finished"
        return
    end if
    labels = ControlLabels()
    if m.focusIndex >= 0 and m.focusIndex < labels.Count() then
        m.captionLabel.text = labels[m.focusIndex]
    end if
End Sub

Sub updatePlayPauseIcon()
    if m.playPauseButton = invalid then return
    if m.isPlaying then
        m.playPauseButton.iconUri = "pkg:/images/icon_pause_60.png"
    else
        m.playPauseButton.iconUri = "pkg:/images/icon_play_60.png"
    end if
End Sub

Sub setControlsDisabled(disabled as Boolean)
    for i = 0 to m.buttons.Count() - 1
        m.buttons[i].disabled = disabled
    end for
End Sub

Function ButtonAction(index as Integer) as String
    actions = ["rewind", "prev", "playpause", "next", "forward"]
    if index < 0 or index > actions.Count() - 1 then return ""
    return actions[index]
End Function

Sub handleButtonSelected(index as Integer)
    if m.buttons = invalid or index < 0 or index > m.buttons.Count() - 1 then return
    button = m.buttons[index]
    if not button.selected then return
    button.selected = false
    if not m.loaded then return

    action = ButtonAction(index)
    if action = "rewind" then
        SeekGlobal(CurrentGlobalPosition() - 30)
    else if action = "prev" then
        previousTrack()
    else if action = "playpause" then
        togglePlayPause()
    else if action = "next" then
        nextTrack()
    else if action = "forward" then
        SeekGlobal(CurrentGlobalPosition() + 30)
    end if
End Sub

Sub onRewindSelected()
    handleButtonSelected(0)
End Sub

Sub onPrevSelected()
    handleButtonSelected(1)
End Sub

Sub onPlayPauseSelected()
    handleButtonSelected(2)
End Sub

Sub onNextSelected()
    handleButtonSelected(3)
End Sub

Sub onForwardSelected()
    handleButtonSelected(4)
End Sub

Sub previousTrack()
    if m.trackIndex < 0 then return
    globalPosition = CurrentGlobalPosition()
    trackStart = TrackStartOffset(m.trackIndex)
    if globalPosition - trackStart > 5 then
        SeekGlobal(trackStart)
        return
    end if

    if m.trackIndex > 0 then
        previousIndex = m.trackIndex - 1
        loadTrack(previousIndex, 0)
        sendProgress(false, false, TrackStartOffset(previousIndex))
    else
        SeekGlobal(0)
    end if
End Sub

Sub nextTrack()
    if m.trackIndex < 0 then return
    if m.finished then return
    if m.tracks <> invalid and m.trackIndex < m.tracks.Count() - 1 then
        nextIndex = m.trackIndex + 1
        loadTrack(nextIndex, 0)
        sendProgress(false, false, TrackStartOffset(nextIndex))
    else
        finishItem()
    end if
End Sub

Sub togglePlayPause()
    if not m.loaded then return
    if m.finished then
        m.finished = false
        loadTrack(0, 0)
        sendProgress(false, false, 0.0)
        return
    end if
    if m.audio = invalid then return

    state = LCase(SafeStr(m.audio.state, ""))
    if state = "playing" or state = "buffering" then
        m.audio.control = "pause"
    else
        m.audio.control = "play"
    end if
End Sub

Sub finishItem()
    m.finished = true
    m.isPlaying = false
    m.transitioning = false
    m.pendingSeek = -1
    m.bufferingLabel.visible = false
    stopProgressTimer()
    if m.audio <> invalid then m.audio.control = "stop"
    updatePlayPauseIcon()
    updateFocusCaption()
    UpdateProgressUI(m.totalDuration)
    sendProgress(false, true, m.totalDuration)
End Sub

Sub sendProgress(attachToScene as Boolean, isFinished as Boolean, overridePosition as Dynamic)
    if not m.loaded then return
    if m.totalDuration <= 0 then return
    if m.itemId = "" then return

    positionSeconds = overridePosition
    if positionSeconds = invalid then positionSeconds = CurrentGlobalPosition()
    positionSeconds = ToNumber(positionSeconds)
    if positionSeconds < 0 then positionSeconds = 0
    if positionSeconds > m.totalDuration then positionSeconds = m.totalDuration

    progress = positionSeconds / m.totalDuration
    if progress < 0 then progress = 0
    if progress > 1 then progress = 1

    body = {
        duration: m.totalDuration
        currentTime: positionSeconds
        progress: progress
        isFinished: isFinished
    }
    path = "/api/me/progress/" + m.itemId
    task = CreateApiTask("PATCH", path, body, { timeoutMs: 15000 })
    if task = invalid then return

    if attachToScene then
        scene = m.top.getScene()
        if scene <> invalid then
            scene.AppendChild(task)
        else
            m.top.AppendChild(task)
        end if
    else
        m.progressSeq = m.progressSeq + 1
        task.id = "progressTask" + m.progressSeq.ToStr()
        task.observeField("response", "onProgressResponse")
        m.top.AppendChild(task)
    end if
End Sub

Sub onProgressResponse(evt as Object)
    if evt = invalid then return
    task = evt.GetRoSGNode()
    if task = invalid then return
    parent = task.GetParent()
    if parent <> invalid then parent.RemoveChild(task)
End Sub

Sub showError(message as String)
    m.loading.visible = false
    m.bufferingLabel.visible = false
    text = message
    if text = invalid or text = "" then text = PlaybackFailedText()
    m.errorLabel.text = text
    m.errorLabel.visible = true

    ' With no load there are no enabled controls to hold focus, so keep the
    ' screen itself focusable so Back still reaches its onKeyEvent handler.
    if not m.loaded then
        m.top.focusable = true
        m.top.setFocus(true)
    end if
End Sub

Function PlaybackFailedText() as String
    return "Playback failed. The file may be missing from the server."
End Function

Function LoadFailedText() as String
    return "Couldn't load this book. Try again."
End Function

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    pressedKey = LCase(SafeStr(key, ""))

    if pressedKey = "back" then
        handleBack()
        return true
    end if
    if m.exiting then return true

    if pressedKey = "play" then
        if m.loaded then togglePlayPause()
        return true
    end if
    if not m.loaded then return false

    if pressedKey = "rewind" then
        SeekGlobal(CurrentGlobalPosition() - 30)
        return true
    end if
    if pressedKey = "fastforward" then
        SeekGlobal(CurrentGlobalPosition() + 30)
        return true
    end if
    if pressedKey = "left" then
        moveControlFocus(-1)
        return true
    end if
    if pressedKey = "right" then
        moveControlFocus(1)
        return true
    end if
    if pressedKey = "up" then
        SeekGlobal(CurrentGlobalPosition() + 10)
        return true
    end if
    if pressedKey = "down" then
        SeekGlobal(CurrentGlobalPosition() - 10)
        return true
    end if
    if pressedKey = "ok" then
        togglePlayPause()
        return true
    end if
    return false
End Function

Sub handleBack()
    if m.exiting then return
    m.exiting = true
    stopProgressTimer()

    if m.loaded and m.tracks <> invalid and m.tracks.Count() > 0 then
        override = invalid
        if m.finished then override = m.totalDuration
        sendProgress(true, m.finished, override)
    end if

    if m.audio <> invalid then m.audio.control = "stop"
    GoBack(m.global)
End Sub
