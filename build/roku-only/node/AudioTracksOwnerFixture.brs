function TrackVideoMatches(other as Object) as Boolean
    return m.id = other.id
end function
function TracksNode() as Object
    return m.src
end function
function TracksEvent(src as Dynamic) as Object
    return {src:src,GetRoSGNode:TracksNode}
end function
sub AutoSelectSpanishAudio()
    m.selections = m.selections + 1
end sub
sub RenderPlayerMenu()
    m.redraws = m.redraws + 1
end sub
sub Main()
    m.failures = 0
    m.menuOpen = true
    m.selections = 0
    m.redraws = 0
    m.video = {id:2,IsSameNode:TrackVideoMatches,content:{}}
    old = {id:1,IsSameNode:TrackVideoMatches}
    OnAvailableAudioTracks(TracksEvent(old))
    check_value("Retired Video cannot trigger current track selection", 0, m.selections)
    OnAvailableAudioTracks(TracksEvent(invalid))
    check_value("Ownerless notification cannot redraw current audio menu", 0, m.redraws)
    m.selections = 0
    m.redraws = 0
    OnAvailableAudioTracks(TracksEvent(m.video))
    check_value("Current Video can apply track selection", 1, m.selections)
    check_value("Current Video can redraw audio menu", 1, m.redraws)
    if CheckAudioNoticeEpoch() then CheckAudioTracksFromPreviousAttempt()
    if CheckTerminalAudioNotice() then CheckTerminalAudioNoticeOwnership()
    if CheckEffectiveTrackNotice() then CheckCurrentTrackOwnership()
    if CheckAudioRestore() then CheckNativeAudioRestore()
    if CheckAudioRemember() then CheckRememberedAudioRequest()
    if CheckAudioOverride() then CheckNativeAudioOverride()
    if CheckAudioRosterConfirmation() then CheckNativeAudioRosterConfirmation()
    print "FAILURES="; m.failures.ToStr()
end sub

function AudioNoticeInfo() as Dynamic
    return m.info
end function
function AudioEpochEvent(node as Object, info as Dynamic) as Object
    return {src:node, GetRoSGNode:TracksNode, info:info, GetInfo:AudioNoticeInfo}
end function

sub CheckAudioTracksFromPreviousAttempt()
    m.video.playbackNoticeEpoch = 8
    m.audioTracksHaveNoticeEpoch = true
    m.selections = 0
    m.redraws = 0
    OnAvailableAudioTracks(AudioEpochEvent(m.video, {playbackNoticeEpoch:7}))
    check_value("A queued prior attempt cannot select audio on the reused Video", true, m.selections = 0 and m.redraws = 0)
    m.selections = 0
    m.redraws = 0
    OnAvailableAudioTracks(AudioEpochEvent(m.video, invalid))
    check_value("An epoch-aware observer ignores a missing context snapshot", true, m.selections = 0 and m.redraws = 0)
    m.selections = 0
    m.redraws = 0
    OnAvailableAudioTracks(AudioEpochEvent(m.video, {playbackNoticeEpoch:8}))
    check_value("Current notice selects and redraws once", true, m.selections = 1 and m.redraws = 1)
    m.audioTracksHaveNoticeEpoch = false
    m.selections = 0
    m.redraws = 0
    OnAvailableAudioTracks(TracksEvent(m.video))
    check_value("Legacy observation still accepts an owned notice", true, m.selections = 1 and m.redraws = 1)
end sub

sub CheckTerminalAudioNoticeOwnership()
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.video.playbackNoticeEpoch = 8
    m.audioTracksHaveNoticeEpoch = true
    for each state in ["PLAYBACK_FAILED", "PLAYBACK_FINISHED", "PLAYBACK_CANCELLED", "PLAYBACK_PLAYING"]
        m.vodPlaybackState = state
        m.selections = 0
        m.redraws = 0
        OnAvailableAudioTracks(AudioEpochEvent(m.video, {playbackNoticeEpoch:8}))
        expected = 0
        if state = "PLAYBACK_PLAYING" then expected = 1
        check_value("Owned roster may dispatch only during current playback: " + state, true, m.selections = expected and m.redraws = expected)
    end for
end sub

function EffectiveTrackData() as Object
    return m.value
end function
function EffectiveTrackEvent(node as Object, epoch as Integer, value as String) as Object
    return {src:node, info:{playbackNoticeEpoch:epoch}, value:value,
        GetRoSGNode:TracksNode, GetInfo:AudioNoticeInfo, GetData:EffectiveTrackData}
end function

sub CheckCurrentTrackOwnership()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.currentAudioTrackHasNoticeEpoch = true
    m.video.playbackNoticeEpoch = 8
    m.video.currentAudioTrack = "eng"
    m.redraws = 0
    m.selections = 0
    other = {id:1,IsSameNode:TrackVideoMatches}
    OnCurrentAudioTrack(EffectiveTrackEvent(other, 8, "eng"))
    check_value("Retired renderer cannot redraw effective audio", 0, m.redraws)
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 7, "eng"))
    check_value("Prior source epoch cannot redraw effective audio", 0, m.redraws)
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 8, "spa"))
    check_value("A superseded effective track notice cannot redraw", 0, m.redraws)
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 8, "eng"))
    check_value("Current effective audio refreshes menu without selecting a track", true, m.redraws = 1 and m.selections = 0)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 8, "eng"))
    check_value("Terminal effective audio cannot redraw menu", 1, m.redraws)
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.menuOpen = false
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 8, "eng"))
    check_value("Closed menu remains closed", 1, m.redraws)
end sub

sub CheckNativeAudioRestore()
    m.osdMode = "vod"
    m.menuOpen = false
    m.vodGen = 9
    m.audioMenuPlaybackSerial = 10
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.manualAudioSet = true
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.video = {id:1,IsSameNode:TrackVideoMatches,content:{},audioTrack:"old-eng",currentAudioTrack:"old-eng",playbackNoticeEpoch:10,
        availableAudioTracks:[{Track:"old-eng",Language:"eng"},{Track:"old-spa",Language:"spa"}]}
    m.currentAudioTrackHasNoticeEpoch = true
    m.audioTracksHaveNoticeEpoch = true
    m.nativeAudioPreference = {generation:9,contentId:"title",seriesId:"series",attempt:10,trackId:"old-eng",language:"eng",confirmed:false}
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video, 10, "old-eng"))
    check_value("Owned effective notice confirms language even while menu is closed", true, m.nativeAudioPreference.confirmed)
    m.nativeAudioPreference.confirmed = true
    m.audioMenuPlaybackSerial = 11
    m.video.playbackNoticeEpoch = 11
    m.video.availableAudioTracks = [{Track:"new-spa",Language:"spa"},{Track:"new-eng",Language:"eng"}]
    m.video.audioTrack = "new-spa"
    m.video.currentAudioTrack = "new-spa"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:11}))
    check_value("Confirmed English is restored by new unique track identity", "new-eng", m.video.audioTrack)
    m.video.audioTrack = "new-spa"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:11}))
    check_value("A repeated current roster does not spam audio requests", "new-spa", m.video.audioTrack)
    m.audioMenuPlaybackSerial = 12
    m.video.playbackNoticeEpoch = 12
    m.video.availableAudioTracks = [{Track:"eng-a",Language:"eng"},{Track:"eng-b",Language:"eng"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:12}))
    check_value("Ambiguous same-language roster does not select by ordinal", "new-spa", m.video.audioTrack)
    m.video.availableAudioTracks = [{Track:"newer-eng",Language:"eng"}]
    m.top.vodContentId = "other"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:12}))
    check_value("Another title cannot inherit a confirmed preference record", "new-spa", m.video.audioTrack)
end sub

sub CheckRememberedAudioRequest()
    m.top.vodContentId = "title"
    m.video.availableAudioTracks = [{Track:"newer-eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    m.video.currentAudioTrack = "spa"
    RememberNativeAudioRequest("newer-eng")
    check_value("Request alone does not confirm a native language", true, m.nativeAudioPreference <> invalid and not m.nativeAudioPreference.confirmed)
    m.audioMenuPlaybackSerial = 13
    m.video.playbackNoticeEpoch = 13
    m.video.audioTrack = "spa"
    m.video.availableAudioTracks = [{Track:"eng-after",Language:"eng"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:13}))
    check_value("Unconfirmed request cannot be restored to a successor", "spa", m.video.audioTrack)
    m.video.currentAudioTrack = "eng-after"
    RememberNativeAudioRequest("eng-after")
    check_value("An already effective native ID records explicit language", true, m.nativeAudioPreference.confirmed and m.nativeAudioPreference.language = "eng")
    m.audioMenuPlaybackSerial = 14
    m.video.playbackNoticeEpoch = 14
    m.audioTracksHaveNoticeEpoch = false
    m.video.audioTrack = "spa"
    m.video.availableAudioTracks = [{Track:"fresh-eng",Language:"eng"}]
    OnAvailableAudioTracks(TracksEvent(m.video))
    check_value("Legacy roster without epoch cannot restore across attempts", "spa", m.video.audioTrack)
    m.video.availableAudioTracks = [{Track:"und",Language:"und",Name:"English"}]
    RememberNativeAudioRequest("und")
    check_value("Display name alone cannot become a remembered language", true, m.nativeAudioPreference = invalid)
    m.video.availableAudioTracks = [{Track:"reused",Language:"eng"}]
    m.video.currentAudioTrack = "other"
    RememberNativeAudioRequest("reused")
    m.video.availableAudioTracks = [{Track:"reused",Language:"spa"}]
    m.video.currentAudioTrack = "reused"
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,14,"reused"))
    check_value("Reused native ID with changed language cannot confirm old request", false, m.nativeAudioPreference.confirmed)
end sub

sub CheckNativeAudioOverride()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 20
    m.manualAudioSet = true : m.currentAudioTrackHasNoticeEpoch = true : m.audioTracksHaveNoticeEpoch = true
    m.video = {id:1,IsSameNode:TrackVideoMatches,content:{},playbackNoticeEpoch:20,
        audioTrack:"eng",currentAudioTrack:"eng",availableAudioTracks:[{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]}
    RememberNativeAudioRequest("eng")
    m.video.currentAudioTrack = "spa"
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,20,"spa"))
    check_value("Effective fallback mismatch does not discard manually confirmed language", true, m.nativeAudioPreference <> invalid and m.nativeAudioPreference.confirmed)
    m.video.audioTrack = "spa"
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,19,"spa"))
    check_value("Retired epoch cannot revoke current audio preference", true, m.nativeAudioPreference <> invalid)
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"},{Track:"spa",Language:"por"}]
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,20,"spa"))
    check_value("Ambiguous requested ID cannot revoke audio preference", true, m.nativeAudioPreference <> invalid)
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,20,"spa"))
    check_value("New matching requested and effective audio supersede old app preference", true, m.nativeAudioPreference = invalid)
    m.audioMenuPlaybackSerial = 21 : m.video.playbackNoticeEpoch = 21
    m.video.audioTrack = "new-spa" : m.video.currentAudioTrack = "new-spa"
    m.video.availableAudioTracks = [{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:21}))
    check_value("Superseded app preference cannot overwrite the next owned source", "new-spa", m.video.audioTrack)
end sub

sub CheckNativeAudioRosterConfirmation()
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.osdMode = "vod" : m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.vodGen = 9 : m.audioMenuPlaybackSerial = 30
    m.manualAudioSet = true : m.currentAudioTrackHasNoticeEpoch = true : m.audioTracksHaveNoticeEpoch = true
    m.video = {id:1,IsSameNode:TrackVideoMatches,content:{},playbackNoticeEpoch:30,
        audioTrack:"old-spa",currentAudioTrack:"old-spa",
        availableAudioTracks:[{Track:"old-eng",Language:"eng"},{Track:"old-spa",Language:"spa"}]}
    RememberNativeAudioRequest("old-eng")
    m.video.audioTrack = "old-eng"
    m.video.availableAudioTracks = []
    m.video.currentAudioTrack = "old-eng"
    OnCurrentAudioTrack(EffectiveTrackEvent(m.video,30,"old-eng"))
    check_value("An effective ID without its language roster cannot confirm", false, m.nativeAudioPreference.confirmed)

    m.video.availableAudioTracks = [{Track:"old-eng",Language:"eng"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:29}))
    check_value("A retired roster notice cannot confirm the pending language", false, m.nativeAudioPreference.confirmed)
    m.audioTracksHaveNoticeEpoch = false
    OnAvailableAudioTracks(TracksEvent(m.video))
    check_value("A roster notice without epoch cannot confirm pending language", false, m.nativeAudioPreference.confirmed)
    m.audioTracksHaveNoticeEpoch = true
    m.video.availableAudioTracks = [{Track:"old-eng",Language:"eng"},{Track:"old-eng",Language:"spa"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:30}))
    check_value("Ambiguous track ID cannot confirm pending language", false, m.nativeAudioPreference.confirmed)
    m.video.availableAudioTracks = [{Track:"old-eng",Language:"spa"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:30}))
    check_value("Changed explicit language cannot confirm the pending request", false, m.nativeAudioPreference.confirmed)
    m.video.availableAudioTracks = [{Track:"old-eng",Language:"eng"}]
    m.top.vodContentId = "other"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:30}))
    check_value("Another title cannot confirm the pending language", false, m.nativeAudioPreference.confirmed)

    m.top.vodContentId = "title"
    m.video.audioTrack = "superseding-track"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:30}))
    check_value("A superseded request cannot be confirmed by a late roster", false, m.nativeAudioPreference.confirmed)
    m.video.audioTrack = "old-eng"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:30}))
    check_value("Owned late roster confirms the effective track and language", true, m.nativeAudioPreference.confirmed)
    m.audioMenuPlaybackSerial = 31 : m.video.playbackNoticeEpoch = 31
    m.video.audioTrack = "new-spa" : m.video.currentAudioTrack = "new-spa"
    m.video.availableAudioTracks = [{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:31}))
    check_value("Confirmed language is restored after replacing the source", "new-eng", m.video.audioTrack)
    m.video.audioTrack = "new-spa"
    OnAvailableAudioTracks(AudioEpochEvent(m.video,{playbackNoticeEpoch:31}))
    check_value("Repeated successor roster does not request audio again", "new-spa", m.video.audioTrack)
end sub
