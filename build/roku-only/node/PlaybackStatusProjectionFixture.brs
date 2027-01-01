sub CheckProjection(state as String, message as String, busy as Boolean)
    SetPlaybackUiState(state)
    if busy then control = "start" else control = "stop"
    check_value(state + " projects expected indicator and message", true, m.spinner.visible = busy and m.spinner.control = control and m.playbackStatus.visible = (message <> "") and m.playbackStatus.message = message)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ModeNotice() as String
    return m.mode
end function
sub ClosePlayerMenu()
end sub
sub Main()
    m.failures = 0
    m.top = {displayMode: "fullscreen", statusMessage: ""}
    m.playerBg = {}
    m.videoFrame = {}
    m.video = {}
    m.osd = {}
    m.liveOsd = {}
    m.liveStatus = {}
    m.spinner = {}
    m.playbackStatus = {}
    CheckProjection("loading", "Preparando reproducción…", true)
    CheckProjection("buffering", "Cargando contenido…", true)
    CheckProjection("playing", "", false)
    CheckProjection("timeout", "Tiempo de espera agotado", false)
    CheckProjection("error", "No se pudo reproducir", false)
    CheckProjection("nocodec", "Formato incompatible", false)
    CheckProjection("paused", "", false)
    CheckProjection("none", "", false)
    m.top.displayMode = "embedded"
    SetPlaybackUiState("loading")
    check_value("Embedded startup keeps only the rotating indicator", true, m.spinner.visible and m.spinner.control = "start" and not m.playbackStatus.visible)
    SetPlaybackUiState("buffering")
    check_value("Embedded buffering has no generic banner", true, m.spinner.visible and m.spinner.control = "start" and not m.playbackStatus.visible)
    m.top.displayMode = "fullscreen"
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("Fullscreen restores the active buffering label", true, m.playbackStatus.visible and m.playbackStatus.message = "Cargando contenido…" and m.spinner.control = "start")
    m.top.displayMode = "embedded"
    OnDisplayMode({GetData:ModeNotice, mode:"embedded"})
    check_value("Returning to preview immediately removes the generic banner", true, not m.playbackStatus.visible and m.spinner.visible)
    SetPlaybackUiState("error")
    check_value("Preview still exposes a terminal error and stops animation", true, m.playbackStatus.visible and m.playbackStatus.message = "No se pudo reproducir" and not m.spinner.visible and m.spinner.control = "stop")
    if CheckBounds() then CheckFullscreenBufferingLayout()
    if CheckExpandedPhases() then CheckPlaybackPhases()
    if CheckMenuOverlay() then CheckMenuOwnsForeground()
    if CheckForegroundOwner() then CheckBothStatusLayersHonorMenu()
    if CheckEstablishedRebuffer() then CheckOwnedRebufferPresentation()
    if CheckBufferingPercentage() then CheckOwnedBufferingPercentage()
    print "FAILURES="; m.failures.ToStr()
end sub

function HasSafeSpinnerGap(spinnerPosition as Object, bandPosition as Object) as Boolean
    clip = SpinnerClip()
    if clip = invalid then return false
    bandSize = BandSize()
    safe = spinnerPosition[0] >= 96 and spinnerPosition[1] >= 54
    safe = safe and spinnerPosition[0] + clip[2] <= 1824
    safe = safe and bandPosition[0] >= 96 and bandPosition[0] + bandSize[0] <= 1824
    safe = safe and bandPosition[1] + bandSize[1] <= 1026
    return safe and spinnerPosition[1] + clip[3] + 24 <= bandPosition[1]
end function

sub CheckFullscreenBufferingLayout()
    m.top.displayMode = "fullscreen"
    m.top.statusMessage = "Aviso de conexión"
    m.liveStatusLabel = {}
    check_value("The initial fullscreen overlay is bounded with a 24-pixel gap", true, HasSafeSpinnerGap(InitialSpinner(), InitialBand()))
    SetPlaybackUiState("buffering")
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("Returning to fullscreen retains safe and separate spinner and band bounds", true, HasSafeSpinnerGap(m.spinner.translation, m.playbackStatus.translation))
    check_value("Buffering shows only one status after a mode change", true, m.playbackStatus.visible and not m.liveStatus.visible)
    OnStatusMessage({GetData:ModeNotice, mode:m.top.statusMessage})
    check_value("A concurrent notice cannot reveal a second status over buffering", true, m.playbackStatus.visible and not m.liveStatus.visible)
    m.top.statusMessage = ""
    OnStatusMessage({GetData:ModeNotice, mode:""})
    CheckProjection("timeout", "Tiempo de espera agotado", false)
    CheckProjection("error", "No se pudo reproducir", false)
    CheckProjection("cancelled", "", false)
end sub

sub CheckPlaybackPhases()
    m.osdMode = "vod"
    m.top.displayMode = "fullscreen"
    m.menuOpen = false
    SetPlaybackUiState("loading")
    check_value("VOD preparation is labeled before buffering", "Preparando reproducción…", m.playbackStatus.message)
    check_value("Fullscreen VOD preparation exposes its existing cancel action", "Atrás: cancelar", m.playbackStatus.hint)
    SetPlaybackUiState("recovering")
    check_value("Admitted recovery keeps a busy indicator with its own status", true, m.spinner.visible and m.playbackStatus.message = "Probando otra fuente…")
    SetPlaybackUiState("buffering")
    check_value("Buffering does not present a fabricated percentage", true, m.playbackStatus.message = "Cargando contenido…" and m.playbackStatus.hint = "Atrás: cancelar")
    OpenPlayerMenu("vod")
    check_value("The cancel hint disappears while menus consume Atrás", "", m.playbackStatus.hint)
    ClosePlayerMenu()
    check_value("Closing the menu restores its active VOD cancel hint", "Atrás: cancelar", m.playbackStatus.hint)
    SetPlaybackUiState("timeout")
    check_value("Timeout retains its message without a busy action", true, not m.spinner.visible and m.playbackStatus.visible and m.playbackStatus.hint = "")
    SetPlaybackUiState("none")
    check_value("Cancellation leaves no status band or hint", true, not m.playbackStatus.visible and m.playbackStatus.message = "" and m.playbackStatus.hint = "")
    check_value("The overlay binds its separate hint label", true, HasOverlayHintField())
end sub

sub CheckMenuOwnsForeground()
    m.osdMode = "vod"
    m.top.displayMode = "fullscreen"
    m.top.statusMessage = ""
    m.menuOpen = false
    SetPlaybackUiState("buffering")
    OpenPlayerMenu("vod")
    check_value("Opening options clears the overlay from the menu foreground", true, not m.spinner.visible and not m.playbackStatus.visible)
    SetPlaybackUiState("recovering")
    check_value("A delayed recovery state cannot cover the open options", true, not m.spinner.visible and not m.playbackStatus.visible)
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("A repeated fullscreen notice cannot cover open options", true, not m.spinner.visible and not m.playbackStatus.visible)
    ClosePlayerMenu()
    check_value("Closing options reveals the newest busy status", true, m.spinner.visible and m.playbackStatus.visible and m.playbackStatus.message = "Probando otra fuente…")
    OpenPlayerMenu("vod")
    SetPlaybackUiState("timeout")
    check_value("A terminal status does not cover options before they close", true, not m.spinner.visible and not m.playbackStatus.visible)
    ClosePlayerMenu()
    check_value("Closing after timeout restores only the terminal message", true, not m.spinner.visible and m.spinner.control = "stop" and m.playbackStatus.visible and m.playbackStatus.message = "Tiempo de espera agotado")
end sub


sub CheckBothStatusLayersHonorMenu()
    m.osdMode = "vod"
    m.top.displayMode = "fullscreen"
    m.top.statusMessage = "Aviso actual desde el catálogo"
    m.liveStatusLabel = {}
    m.menuOpen = false
    SetPlaybackUiState("none")
    OpenPlayerMenu("vod")
    check_value("Opening options hides the secondary notice too", false, m.liveStatus.visible)
    OnStatusMessage({GetData:ModeNotice, mode:m.top.statusMessage})
    check_value("A current notice cannot cover the open options", false, m.liveStatus.visible)
    OnDisplayMode({GetData:ModeNotice, mode:"fullscreen"})
    check_value("Viewport reconciliation cannot expose a notice over options", false, m.liveStatus.visible)
    ClosePlayerMenu()
    check_value("Closing options restores an eligible secondary notice", true, m.liveStatus.visible)
    SetPlaybackUiState("error")
    check_value("Primary terminal status has priority over the notice", true, m.playbackStatus.visible and not m.liveStatus.visible)
end sub

sub CheckOwnedRebufferPresentation()
    m.osdMode = "vod"
    m.top.displayMode = "fullscreen"
    m.top.statusMessage = ""
    m.top.vodContentId = "title"
    m.top.vodSeriesContentId = "series"
    m.menuOpen = false
    m.vodGen = 12
    m.audioMenuPlaybackSerial = 3
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.vodRetryProgress = {generation:12, attempt:3, contentId:"title", seriesId:"series", position:45}
    CheckProjection("buffering", "Cargando contenido…", true)
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    CheckProjection("buffering", "Cargando contenido…", true)
    m.vodWatchTimer = {vodGeneration:12, playbackAttempt:3, watchKind:"buffering"}
    m.vodRebufferSeekTarget = 60
    SetPlaybackUiState("buffering")
    check_value("Known pending VOD seek keeps spinner but no generic banner or hint", true, m.spinner.visible and m.spinner.control = "start" and not m.playbackStatus.visible and m.playbackStatus.message = "" and m.playbackStatus.hint = "")
    m.vodWatchTimer.playbackAttempt = 2
    CheckProjection("buffering", "Cargando contenido…", true)
    m.vodWatchTimer.playbackAttempt = 3
    m.vodRetryProgress.contentId = "retired"
    CheckProjection("buffering", "Cargando contenido…", true)
    m.vodRetryProgress.contentId = "title"
    m.vodSourceInstalled = false
    CheckProjection("buffering", "Cargando contenido…", true)
    m.vodSourceInstalled = true
    CheckProjection("recovering", "Probando otra fuente…", true)
    CheckProjection("timeout", "Tiempo de espera agotado", false)
    m.osdMode = "live"
    CheckProjection("buffering", "Cargando contenido…", true)
end sub

function BufferNode() as Object
    return m.node
end function
function BufferInfo() as Object
    return {playbacknoticeepoch:m.epoch}
end function
function BufferData() as Dynamic
    return m.data
end function
function SameBufferNode(node as Object) as Boolean
    return m.identity = node.identity
end function
sub BufferNotice(value as Dynamic, epoch as Integer, sender = invalid as Dynamic)
    if sender = invalid then sender = m.video
    OnVideoBufferingStatus({node:sender,epoch:epoch,data:value,GetRoSGNode:BufferNode,GetInfo:BufferInfo,GetData:BufferData})
end sub
sub CheckOwnedBufferingPercentage()
    m.top.displayMode = "fullscreen"
    m.top.vodContentId = "title"
    m.top.vodSeriesContentId = ""
    m.top.statusMessage = ""
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodSourceInstalled = true
    m.rendererVodTitle = "title"
    m.rendererVodSeries = ""
    m.vodGen = 7
    m.audioMenuPlaybackSerial = 4
    m.video = {identity:"new",IsSameNode:SameBufferNode,playbackNoticeEpoch:9,state:"buffering",content:{},bufferingStatus:{percentage:42}}
    m.videoBufferingHasNoticeEpoch = true
    m.vodBufferingLabel = {visible:false,text:""}
    m.menuOpen = false
    SetPlaybackUiState("buffering")
    check_value("Buffering without owned percentage is generic", "Cargando contenido…", m.playbackStatus.message)
    BufferNotice({percentage:42},9)
    check_value("Native integer labels buffering phase not playback position", "Cargando contenido… 42%", m.playbackStatus.message)
    m.video.bufferingStatus = {percentage:0}
    BufferNotice({percentage:0},9)
    check_value("Zero is a valid native percentage", "Cargando contenido… 0%", m.playbackStatus.message)
    m.video.bufferingStatus = {percentage:81}
    BufferNotice({percentage:81},8)
    check_value("Old epoch cannot project a new percentage", "Cargando contenido… 0%", m.playbackStatus.message)
    BufferNotice({percentage:81},9,{identity:"retired",IsSameNode:SameBufferNode})
    check_value("Foreign renderer cannot project a new percentage", "Cargando contenido… 0%", m.playbackStatus.message)
    m.video.bufferingStatus = {percentage:101}
    BufferNotice({percentage:101},9)
    check_value("Out-of-range percentage restores generic status", "Cargando contenido…", m.playbackStatus.message)
    m.video.bufferingStatus = {percentage:"42"}
    BufferNotice({percentage:"42"},9)
    check_value("Text percentage cannot be coerced", "Cargando contenido…", m.playbackStatus.message)
    m.video.bufferingStatus = {percentage:55}
    m.vodWatchTimer = {vodGeneration:7,playbackAttempt:4,watchKind:"buffering"}
    m.vodRebufferSeekTarget = 60
    m.vodRetryProgress = {generation:7,attempt:4,position:30,contentId:"title",seriesId:""}
    BufferNotice({percentage:55},9)
    check_value("Established seek displays only discrete native loading label", true, m.vodBufferingLabel.visible and m.vodBufferingLabel.text = "Carga 55%" and not m.playbackStatus.visible and m.playbackStatus.hint = "")
    m.menuOpen = true
    SetPlaybackUiState("buffering")
    check_value("Menu hides loading evidence without taking playback ownership", true, not m.vodBufferingLabel.visible and not m.playbackStatus.visible)
    m.menuOpen = false
    m.audioMenuPlaybackSerial++
    SetPlaybackUiState("buffering")
    check_value("New attempt cannot inherit buffered percentage", true, not m.vodBufferingLabel.visible and m.playbackStatus.message = "Cargando contenido…")
    m.videoBufferingHasNoticeEpoch = false
    BufferNotice({percentage:55},9)
    check_value("Legacy observer without epoch never projects percentage", "Cargando contenido…", m.playbackStatus.message)
    m.videoBufferingHasNoticeEpoch = true
    m.video.bufferingStatus = {percentage:55}
    BufferNotice({percentage:55},9)
    m.video.bufferingStatus = invalid
    BufferNotice(invalid,9)
    check_value("Invalid completion report clears previously owned percentage", "Cargando contenido…", m.playbackStatus.message)
    m.video.state = "playing"
    SetPlaybackUiState("playing")
    check_value("Completion clears loading label and spinner", true, not m.vodBufferingLabel.visible and not m.spinner.visible and m.playbackStatus.message = "")
    renderer = {playbackNoticeEpoch:9,bufferingStatus:invalid,HasField:BufferHasField,ObserveField:BufferObserve,observed:{},rejected:false}
    check_value("Optional buffering observer wires contextual field", true, ObserveVideoRenderer(renderer) and m.videoBufferingHasNoticeEpoch = true and renderer.observed.bufferingStatus = "context")
    renderer.rejected = true
    renderer.observed = {}
    check_value("Rejected buffering observer never uses legacy fallback", true, ObserveVideoRenderer(renderer) and m.videoBufferingHasNoticeEpoch = false and renderer.observed.bufferingStatus = "rejected")
    renderer.Delete("bufferingStatus")
    renderer.observed = {}
    check_value("Absent buffering field does not block renderer state", true, ObserveVideoRenderer(renderer) and m.videoBufferingHasNoticeEpoch = false and renderer.observed.bufferingStatus = invalid)
    check_value("Observer rejection leaves renderer state contextual", true, m.videoStateHasNoticeEpoch = true and renderer.observed.state = "context")
end sub

function BufferHasField(key as String) as Boolean
    return m.DoesExist(key)
end function
function BufferObserve(field as String, callback as String, context = invalid as Dynamic) as Boolean
    if field = "bufferingStatus" and m.rejected
        m.observed[field] = "rejected"
        return false
    end if
    m.observed[field] = "legacy"
    if context <> invalid then m.observed[field] = "context"
    return true
end function
