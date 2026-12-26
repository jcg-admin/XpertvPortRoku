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
    print "FAILURES="; m.failures.ToStr()
end sub
