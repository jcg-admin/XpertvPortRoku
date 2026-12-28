function ReadVideoNode() as Object
    return m.node
end function
function SameVideoNode(node as Object) as Boolean
    return m.identity = node.identity
end function
function HasVideoField(field as String) as Boolean
    return m.DoesExist(field)
end function
sub RenderPlayerMenu()
end sub
sub Main()
    m.failures = 0
    m.menuOpen = false
    m.osdMode = "vod"
    m.vodVariantIdx = 0
    m.vodVariants = [{audioInfo: "English,es-MX"}]
    m.autoAudioPicked = false
    m.manualAudioSet = false
    m.video = {identity: "active", IsSameNode: SameVideoNode, HasField: HasVideoField, content: {}, audioTrack: "english"}
    signal = {GetRoSGNode: ReadVideoNode, node: m.video}
    eng = {Track: "english", Language: "en"}
    lat = {Track: "latin", Language: "es-MX"}
    esp = {Track: "spain", Language: "es-ES"}
    m.video.availableAudioTracks = [eng]
    OnAvailableAudioTracks(signal)
    check_value("Single existing track waits for additional tracks", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.video.availableAudioTracks = [eng, esp, lat]
    OnAvailableAudioTracks({GetRoSGNode: ReadVideoNode, node: {identity: "retired", IsSameNode: SameVideoNode}})
    check_value("Retired Video cannot choose from the current list", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    OnAvailableAudioTracks(signal)
    check_value("Owned tracks select Latin American Spanish over Spain", true, m.autoAudioPicked and m.video.audioTrack = "latin")
    m.video.audioTrack = "spain"
    OnAvailableAudioTracks(signal)
    check_value("Repeated current notification does not reapply preference", "spain", m.video.audioTrack)
    m.autoAudioPicked = false
    m.manualAudioSet = true
    m.video.audioTrack = "english"
    OnAvailableAudioTracks(signal)
    check_value("Manual audio remains selected", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.manualAudioSet = false
    m.video.availableAudioTracks = [eng, {Track: "metadata", Language: "und"}]
    OnAvailableAudioTracks(signal)
    check_value("VOD unnamed track uses current variant language metadata", true, m.autoAudioPicked and m.video.audioTrack = "metadata")
    m.autoAudioPicked = false
    m.osdMode = "live"
    m.video.audioTrack = "english"
    OnAvailableAudioTracks(signal)
    check_value("Live ignores residual VOD metadata", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.video.content = invalid
    m.video.availableAudioTracks = [eng, lat]
    OnAvailableAudioTracks(signal)
    check_value("Video without content ignores delayed current-node event", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.osdMode = "vod"
    m.vodIgnoreTerminal = true
    m.vodSourceInstalled = false
    m.video.content = {kind:"previous"}
    OnAvailableAudioTracks(signal)
    check_value("Previous audio list does not consume replacement preference", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    AutoSelectSpanishAudio()
    check_value("Direct audio preference cannot consume a preinstall track list", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.autoAudioPicked = false
    m.vodSourceInstalled = true
    m.video.content = {kind:"replacement"}
    m.video.audioTrack = "english"
    OnAvailableAudioTracks(signal)
    check_value("Installed replacement applies preference to its available tracks", true, m.autoAudioPicked and m.video.audioTrack = "latin")
    m.autoAudioPicked = false
    m.video.audioTrack = "french"
    m.video.availableAudioTracks = [{Track:"french", Language:"fra", Description:"Español Latino"}, {Track:"english", Language:"eng", Name:"Spanish commentary"}]
    OnAvailableAudioTracks(signal)
    check_value("Conflicting names do not outrank explicit non-Spanish language", true, not m.autoAudioPicked and m.video.audioTrack = "french")
    m.autoAudioPicked = false
    m.video.availableAudioTracks = [{Track:"french", Language:"fra", Description:"Español Latino"}, {Track:"spanish", Language:"spa"}]
    OnAvailableAudioTracks(signal)
    check_value("Explicit Spanish wins over a misleading descriptive label", true, m.autoAudioPicked and m.video.audioTrack = "spanish")
    m.autoAudioPicked = false
    m.video.audioTrack = "english"
    m.vodVariants = [{audioInfo:"eng,es-MX,fra"}]
    m.video.availableAudioTracks = [eng, {Track:"ambiguous", Language:"und"}]
    OnAvailableAudioTracks(signal)
    check_value("Sparse native roster cannot consume ordinal VOD preference", true, not m.autoAudioPicked and m.video.audioTrack = "english")
    m.video.audioTrack = "english"
    m.video.availableAudioTracks = [eng, {Track:"spanish", Language:"spa"}]
    OnAvailableAudioTracks(signal)
    check_value("Explicit Spanish still applies even with unequal rosters", true, m.autoAudioPicked and m.video.audioTrack = "spanish")
    m.autoAudioPicked = false
    m.video.audioTrack = "english"
    m.video.availableAudioTracks = [{Track:"spain", Language:"es-ES", Description:"Español Latino"}, {Track:"latin", Language:"es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("Regional language overrides contradictory description", "latin", m.video.audioTrack)
    m.autoAudioPicked = false
    m.video.audioTrack = "english"
    m.video.availableAudioTracks = [{Track:"spain", Language:"spa", Description:"Castellano"}, {Track:"general", Language:"spa"}]
    OnAvailableAudioTracks(signal)
    check_value("Generic Spanish ranks above separately described Spain track", "general", m.video.audioTrack)
    m.autoAudioPicked = false
    m.video.audioTrack = "native-selected"
    m.video.availableAudioTracks = [{Track:"other", Language:"spa"}, {Track:"native-selected", Language:"spa"}]
    OnAvailableAudioTracks(signal)
    check_value("Equal Spanish priorities preserve the effective native choice", true, m.autoAudioPicked and m.video.audioTrack = "native-selected")
    m.autoAudioPicked = false
    m.video.availableAudioTracks = [{Track:"better", Language:"es-MX"}, {Track:"native-selected", Language:"spa"}]
    OnAvailableAudioTracks(signal)
    check_value("A strictly better preference still changes the native track", true, m.autoAudioPicked and m.video.audioTrack = "better")
    m.autoAudioPicked = false
    m.video.audioTrack = "primary"
    m.vodVariants = [{audioInfo:"eng,es-MX"}]
    m.video.availableAudioTracks = [{Track:"primary", Language:"por"}, {Track:"unverified", Language:"und"}]
    OnAvailableAudioTracks(signal)
    check_value("Equal length cannot authorize ordinal preference when an explicit language contradicts metadata", true, not m.autoAudioPicked and m.video.audioTrack = "primary")
    if CheckDuplicateAudioCandidates() then CheckDuplicateTrackIdentities(signal)
    if CheckRegionalAudioConflict() then CheckNativeAudioRegionAlignment(signal)
    if CheckForeignAudioConflict() then CheckForeignTrackEvidence(signal)
    if CheckMixedRankTags() then CheckMixedRankTrackEvidence(signal)
    if CheckAudioRosterAnchor() then CheckUnanchoredTrackRoster(signal)
    if CheckExplicitRosterLanguages() then CheckRosterLanguageTags(signal)
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckDuplicateTrackIdentities(signal as Object)
    m.autoAudioPicked = false
    m.video.audioTrack = "current"
    m.video.availableAudioTracks = [{Track:"current", Language:"eng"}, {Track:"shared", Language:"en"}, {TrackName:"shared", Language:"es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("An ambiguous track ID cannot claim the startup preference", true, not m.autoAudioPicked and m.video.audioTrack = "current")
    m.autoAudioPicked = false
    m.video.audioTrack = "current"
    m.video.availableAudioTracks.Push({Track:"distinct", Language:"spa"})
    OnAvailableAudioTracks(signal)
    check_value("An unaffected unique Spanish ID remains selectable", "distinct", m.video.audioTrack)
end sub

sub CheckNativeAudioRegionAlignment(signal as Object)
    m.autoAudioPicked = false
    m.video.audioTrack = "known"
    m.vodVariants = [{audioInfo:"es-MX,es-419"}]
    m.video.availableAudioTracks = [{Track:"known", Language:"es-ES"}, {Track:"unknown", Language:"und"}]
    OnAvailableAudioTracks(signal)
    check_value("Opposite Spanish regions invalidate ordinal audio evidence", "known", m.video.audioTrack)
    m.autoAudioPicked = false
    m.video.audioTrack = "known"
    m.vodVariants = [{audioInfo:"es,es-419"}]
    OnAvailableAudioTracks(signal)
    check_value("Generic Spanish does not contradict an explicit region", "unknown", m.video.audioTrack)
end sub

sub CheckForeignTrackEvidence(signal as Object)
    m.autoAudioPicked = false
    m.video.audioTrack = "french"
    m.vodVariants = [{audioInfo:"es-MX,es-419"}]
    m.video.availableAudioTracks = [{Track:"french", Language:"fra"}, {Track:"unknown", Language:"und"}]
    OnAvailableAudioTracks(signal)
    check_value("An explicit foreign language disproves paired Spanish metadata", true, not m.autoAudioPicked and m.video.audioTrack = "french")
    m.autoAudioPicked = false
    m.vodVariants = [{audioInfo:"fra,es-419"}]
    OnAvailableAudioTracks(signal)
    check_value("Matching foreign metadata does not block a Spanish alternative", "unknown", m.video.audioTrack)
end sub

sub CheckUnanchoredTrackRoster(signal as Object)
    m.autoAudioPicked = false
    m.video.audioTrack = "current"
    m.vodVariants = [{audioInfo:"eng,es-MX"}]
    m.video.availableAudioTracks = [{Track:"current",Language:"und"}, {Track:"other",Language:""}]
    OnAvailableAudioTracks(signal)
    check_value("A same-size roster without explicit evidence cannot consume preference", true, m.video.audioTrack = "current" and not m.autoAudioPicked)
    m.video.availableAudioTracks = [{Track:"current",Language:"und"}, {Track:"different",Language:"es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("An arriving explicit language can select its own current track ID", true, m.video.audioTrack = "different" and m.autoAudioPicked)
end sub

sub CheckRosterLanguageTags(signal as Object)
    m.autoAudioPicked = false
    m.video.audioTrack = "first"
    m.video.availableAudioTracks = [{Track:"first", Language:"en"}, {Track:"second", Language:"fr"}, {Track:"third", Language:"und"}]
    m.vodVariants = [{audioInfo:"eng,de,es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("French and German tags conflict despite the same ranking penalty", true, m.video.audioTrack = "first" and not m.autoAudioPicked)
    m.autoAudioPicked = false
    m.video.audioTrack = "first"
    m.vodVariants = [{audioInfo:"eng,fra,es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("An explicit French alias can coexist with a known English anchor", true, m.video.audioTrack = "third" and m.autoAudioPicked)
    m.autoAudioPicked = false
    m.video.audioTrack = "first"
    m.vodVariants = [{audioInfo:"eng,Director commentary,es-MX"}]
    OnAvailableAudioTracks(signal)
    check_value("A free-form label is not mistaken for a contradictory language tag", true, m.video.audioTrack = "third" and m.autoAudioPicked)
end sub

sub CheckMixedRankTrackEvidence(signal as Object)
    m.vodVariantIdx = 0
    m.vodVariants = [{audioInfo:"en,pt,es-mx"}]
    m.video.availableAudioTracks = [{Track:"en",Language:"en"},{Track:"other",Language:"fr"},{Track:"unknown",Language:"und"}]
    m.video.audioTrack = "en"
    m.autoAudioPicked = false
    OnAvailableAudioTracks(signal)
    check_value("An anchored roster with French versus Portuguese cannot assign Spanish by ordinal", true, not m.autoAudioPicked and m.video.audioTrack = "en")

    m.vodVariants = [{audioInfo:"en,fr,es-mx"}]
    m.video.availableAudioTracks[1].Language = "pt"
    m.video.audioTrack = "en"
    m.autoAudioPicked = false
    OnAvailableAudioTracks(signal)
    check_value("A recognized renderer language versus a foreign catalog language also rejects ordinal mapping", true, not m.autoAudioPicked and m.video.audioTrack = "en")

    m.video.availableAudioTracks[1].Language = "fra"
    m.video.audioTrack = "en"
    m.autoAudioPicked = false
    OnAvailableAudioTracks(signal)
    check_value("Matching foreign aliases and an English anchor still allow ordinal evidence", true, m.autoAudioPicked and m.video.audioTrack = "unknown")
end sub
