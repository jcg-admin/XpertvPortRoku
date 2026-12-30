sub RecordPlayWrite()
    m.playWrites = m.playWrites + 1
end sub
function SameRenderer(other as Object) as Boolean
    return m.identity = other.identity
end function
function GetRendererCount() as Integer
    return m.children.Count()
end function
function GetRenderer(index as Integer) as Object
    return m.children[index]
end function
function ReplaceRenderer(node as Object, index as Integer) as Boolean
    if m.rejectMount then return false
    m.removed = m.children[index]
    m.childCountOnReplace = m.children.Count()
    m.children[index] = node
    return true
end function
sub RetireVodWatchdog()
end sub
sub ArmVodWatchdog(kind as String)
    m.watchdogs = m.watchdogs + 1
end sub
sub UpdateVodProgress(position as Dynamic)
end sub
sub ShowOSD()
end sub
sub ApplyScreenFormat()
end sub
sub SetPlaybackUiState(state as String)
    m.projection = state
end sub
sub SubOff()
end sub
sub SetHttpAgent(agent as Object)
end sub
function HasRendererField(field as String) as Boolean
    return m.DoesExist(field)
end function
function AddRendererField(field as String, fieldType as String, alwaysNotify as Boolean) as Boolean
    if m.rejectAddField = true then return false
    m[field] = 0
    return true
end function
function TrackObserver(field as String, callback as String, infoFields = invalid as Dynamic) as Boolean
    if field = "state" and m.rejectStateObserver = true then return false
    if infoFields <> invalid and m.rejectContextObserver = true then return false
    m.observers[field] = callback
    if field = "state" then m.stateContextFields = infoFields
    return true
end function
sub UntrackObserver(field as String)
    m.unobserved.Push(field)
    m.observers.Delete(field)
end sub
function CreateFixtureRenderer() as Dynamic
    if m.createFails then return invalid
    return {identity:"replacement", visible:true, IsSameNode:SameRenderer, SetHttpAgent:SetHttpAgent, ObserveField:TrackObserver, HasField:HasRendererField, AddField:AddRendererField, observers:{}, rejectStateObserver:m.rejectSuccessorState, UnobserveField:UntrackObserver, unobserved:[]}
end function
function AppendRenderer(node as Object) as Boolean
    m.attached = node
    m.children.Push(node)
    return true
end function
function RemoveRenderer(node as Object) as Boolean
    if m.rejectMount then return false
    m.removed = node
    m.cleanRemoval = node.content = invalid and node.control = "stop" and node.unobserved.Count() = 9
    return true
end function
sub SetupRenderer(state as String)
    m.video = {id:"video", identity:"original", state:state, width:1044, height:588, translation:[340,146], enableUI:false, enableTrickPlay:false, control:"stop", content:{}, SetHttpAgent:SetHttpAgent, UnobserveField:UntrackObserver, unobserved:[], ObserveField:TrackObserver, HasField:HasRendererField, AddField:AddRendererField, observers:{}, IsSameNode:SameRenderer}
    m.videoFrame = {AppendChild:AppendRenderer, RemoveChild:RemoveRenderer, ReplaceChild:ReplaceRenderer, GetChildCount:GetRendererCount, GetChild:GetRenderer, children:[{identity:"before", IsSameNode:SameRenderer},m.video,{identity:"after", IsSameNode:SameRenderer}]}
    ObserveVideoRenderer(m.video)
    m.playWrites = 0
    m.osdMode = "vod"
    m.menuOpen = false
    m.top = {displayMode:"embedded",vodContentId:"title-a",vodSeriesContentId:"series-a"}
    m.rendererVodTitle = "title-a"
    m.rendererVodSeries = "series-a"
    m.vodVariants = [{format:"mp4"}]
    m.progressFill = {}
    m.preserveSubsOnPlay = false
    m.audioMenuPlaybackSerial = 3
    m.vodDuration = 60
    m.subLangIdx = -1
    m.watchdogs = 0
    m.createFails = false
    m.pendingVodSeek = 0
end sub
function RendererNoticeNode() as Object
    return m.sender
end function
sub DispatchFreshRendererState(renderer as Object, state as String)
    if renderer.observers.state <> "OnVideoState" then return
    OnVideoState(CaptureRendererState(renderer, state))
end sub
function CaptureRendererState(renderer as Object, state as String) as Object
    info = {}
    if renderer.stateContextFields <> invalid
        if renderer.stateContextFields[0] = "playbackNoticeEpoch" then info.playbacknoticeepoch = renderer.playbackNoticeEpoch
    end if
    return {sender:renderer, value:state, info:info, GetRoSGNode:RendererNoticeNode, GetData:RendererNoticeData, GetInfo:RendererNoticeInfo}
end function
function RendererNoticeInfo() as Object
    return m.info
end function
function RendererNoticeData() as String
    return m.value
end function
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub
sub AutoSelectSpanishAudio()
end sub
sub Main()
    m.failures = 0
    SetupRenderer("error")
    original = m.video
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Terminal direct attempt installs a different renderer", "replacement", m.video.identity)
    check_value("Old video is cleared and unobserved after replacement", true, m.videoFrame.removed <> invalid and original.content = invalid and original.control = "stop" and original.unobserved.Count() = 9 and original.observers.Count() = 0)
    check_value("Replacement inherits viewport and nine observers", true, m.video.observers <> invalid and m.video.observers.Count() = 9 and m.video.width = 1044 and m.video.height = 588 and m.video.translation[0] = 340 and m.video.translation[1] = 146)
    check_value("Replacement occupies the same slot between siblings", true, m.videoFrame.children.Count() = 3 and m.videoFrame.children[0].identity = "before" and m.videoFrame.children[1].IsSameNode(m.video) and m.videoFrame.children[2].identity = "after")
    check_value("VOD enables trick play but keeps native UI disabled", true, m.video.enableUI = false and m.video.enableTrickPlay = true and m.video.notificationInterval = 0.1)
    check_value("One install enters normal playback and watchdog", true, m.video.control = "play" and m.watchdogs = 1 and m.playWrites = 1 and m.audioMenuPlaybackSerial = 4 and m.projection = "loading")
    SetupRenderer("error")
    m.createFails = true
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Creation failure reuses the previous renderer without loss", true, m.video.identity = "original" and m.video.unobserved.Count() = 0 and m.video.control = "play" and m.watchdogs = 1)
    SetupRenderer("error")
    m.pendingVodSeek = 17
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Pending seek keeps the existing renderer and request", true, m.video.identity = "original" and m.pendingVodSeek = 17 and m.video.control = "play")
    SetupRenderer("error")
    m.videoFrame.rejectMount = true
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Rejected replacement keeps original node and never adds a child", true, m.video.identity = "original" and m.videoFrame.children.Count() = 3 and m.videoFrame.children[0].identity = "before" and m.videoFrame.children[1].identity = "original" and m.videoFrame.children[2].identity = "after" and m.video.observers.Count() = 9)
    check_value("Rejected replacement performs exactly one launch write", 1, m.playWrites)
    SetupRenderer("finished")
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Normal finish does not renew the renderer", true, m.video.identity = "original" and m.playWrites = 1)
    SetupRenderer("error")
    m.top.vodContentId = "title-b"
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Different title after failure does not renew the renderer", true, m.video.identity = "original" and m.playWrites = 1)
    SetupRenderer("error")
    m.top.vodSeriesContentId = "series-b"
    PlayUrl("synthetic", invalid, false, "mp4")
    check_value("Same episode ID in different series is not a retry", true, m.video.identity = "original" and m.playWrites = 1)
    if CheckRendererHandoff()
        SetupRenderer("error")
        original = m.video
        oldNotice = CaptureRendererState(original, "playing")
        m.playStartedAt = 0
        m.osd = {visible:false}
        m.vodPlaybackState = "PLAYBACK_LOADING"
        PlayUrl("handoff", invalid, false, "mp4")
        m.video.state = "playing"
        OnVideoState(oldNotice)
        check_value("Equal playing from the detached renderer cannot publish", true, m.projection = "loading" and m.vodPlaybackState = "PLAYBACK_LOADING")
        DispatchFreshRendererState(m.video, "playing")
        check_value("Equal playing from the mounted renderer can publish", true, m.projection = "playing" and m.vodPlaybackState = "PLAYBACK_PLAYING")
        wired = m.video.observers
        SetupRenderer("error")
        original = m.video
        m.videoFrame.rejectMount = true
        m.playStartedAt = 0
        m.osd = {visible:false}
        m.vodPlaybackState = "PLAYBACK_LOADING"
        PlayUrl("rollback", invalid, false, "mp4")
        original.state = "playing"
        DispatchFreshRendererState(original, "playing")
        check_value("A fresh notice dispatches after subscription rollback", true, m.projection = "playing" and m.vodPlaybackState = "PLAYBACK_PLAYING")
        check_value("The mounted renderer observes the nine production fields", true, wired.state = "OnVideoState" and wired.position = "OnPosition" and wired.videoFormat = "OnVideoFormat" and wired.audioFormat = "OnAudioFormat" and wired.availableAudioTracks = "OnAvailableAudioTracks" and wired.currentAudioTrack = "OnCurrentAudioTrack" and wired.availableSubtitleTracks = "OnCaptionProjectionChanged" and wired.currentSubtitleTrack = "OnCaptionProjectionChanged" and wired.globalCaptionMode = "OnCaptionProjectionChanged")
    end if
    if CheckQueuedNoticeContext()
        SetupRenderer("finished")
        original = m.video
        m.playStartedAt = 0
        m.osd = {visible:false}
        m.vodPlaybackState = "PLAYBACK_LOADING"
        PlayUrl("first", invalid, false, "mp4")
        oldNotice = CaptureRendererState(original, "playing")
        PlayUrl("second", invalid, false, "mp4")
        original.state = "playing"
        OnVideoState(oldNotice)
        check_value("Same node and state cannot publish an older queue snapshot", true, m.video.IsSameNode(original) and m.projection = "loading")
        m.projection = "loading"
        m.vodPlaybackState = "PLAYBACK_LOADING"
        freshNotice = CaptureRendererState(original, "playing")
        missingNotice = CaptureRendererState(original, "playing")
        missingNotice.info = {}
        OnVideoState(missingNotice)
        check_value("An empty snapshot cannot publish a contextual state", "loading", m.projection)
        OnVideoState(freshNotice)
        check_value("A current snapshot publishes matching state", "playing", m.projection)
    end if
    if CheckContextRegistrationFallback()
        for each rejectedOperation in ["field", "subscription"]
            SetupRenderer("finished")
            original = m.video
            original.observers.Clear()
            original.Delete("playbackNoticeEpoch")
            original.rejectAddField = rejectedOperation = "field"
            original.rejectContextObserver = rejectedOperation = "subscription"
            ObserveVideoRenderer(original)
            m.playStartedAt = 0
            m.osd = {visible:false}
            m.vodPlaybackState = "PLAYBACK_LOADING"
            PlayUrl("legacy-observer", invalid, false, "mp4")
            original.state = "playing"
            DispatchFreshRendererState(original, "playing")
            check_value("State remains playable after rejected " + rejectedOperation, true, m.videoStateHasNoticeEpoch = false and original.stateContextFields = invalid and m.projection = "playing")
        end for
        SetupRenderer("finished")
        original = m.video
        m.playStartedAt = 0
        m.osd = {visible:false}
        m.vodPlaybackState = "PLAYBACK_LOADING"
        PlayUrl("new-source", invalid, false, "mp4")
        original.state = "playing"
        oldProducerAfterSwitch = CaptureRendererState(original, "playing")
        OnVideoState(oldProducerAfterSwitch)
        check_value("A change after the epoch switch carries no producer identity", "playing", m.projection)
    end if
    if CheckStateObserverRejection()
        SetupRenderer("error")
        previous = m.video
        m.rejectSuccessorState = true
        PlayUrl("synthetic", invalid, false, "mp4")
        check_value("No state subscription leaves the original renderer and its observers installed", true, m.video.IsSameNode(previous) and m.videoFrame.children[1].IsSameNode(previous) and previous.unobserved.Count() = 0)
        check_value("The observed source receives no duplicate launch write", 1, m.playWrites)
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
