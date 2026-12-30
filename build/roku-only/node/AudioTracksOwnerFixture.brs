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
