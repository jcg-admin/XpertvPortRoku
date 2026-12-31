function HasVideoField(field as String) as Boolean
    return m.DoesExist(field)
end function
function LangName(code as String) as String
    return code
end function
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.video = {HasField:HasVideoField, currentAudioTrack:"retired", availableAudioTracks:[{Track:"english", Language:"eng"},{Track:"spanish", Language:"spa"}]}
    rows = GetAudioChoices()
    check_value("Unmatched current ID does not mark any track active", true, rows.Count() = 2 and not rows[0].active and not rows[1].active)
    m.video.currentAudioTrack = "spanish"
    rows = GetAudioChoices()
    check_value("Matching native ID selects exactly its own row", true, rows[1].active and not rows[0].active)
    m.video.currentAudioTrack = ""
    rows = GetAudioChoices()
    check_value("Missing effective identity confirms neither Live track", true, not rows[0].active and not rows[1].active)
    if CheckAudioMenuRoster() then CheckReusedAudioRosterLabels()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckReusedAudioRosterLabels()
    m.osdMode = "vod"
    m.vodVariantIdx = 0
    m.vodVariants = [{audioInfo:"eng,de,es-MX"}]
    m.video.availableAudioTracks = [{Track:"first",Language:"en"}, {Track:"second",Language:"de"}, {Track:"third",Language:"und"}]
    m.video.currentAudioTrack = "third"
    rows = GetAudioChoices()
    check_value("Aligned roster can label an unknown current track by position", true, rows[2].label = "es-MX" and rows[2].active)
    ' El mismo nodo ahora publica un inventario que contradice el plan.
    m.video.availableAudioTracks = [{Track:"first",Language:"en"}, {Track:"second",Language:"fr"}, {Track:"third",Language:"und"}]
    rows = GetAudioChoices()
    check_value("A changed roster cannot present a contradicted ordinal language", true, rows[2].label = "Audio 3" and rows[2].trackId = "third" and rows[2].active)
    m.video.availableAudioTracks = [{Track:"first",Language:"en"}, {Track:"third",Language:"und"}]
    rows = GetAudioChoices()
    check_value("An incomplete roster preserves the selectable ID without a positional language", true, rows[1].label = "Audio 2" and rows[1].trackId = "third" and rows[1].active)
end sub
