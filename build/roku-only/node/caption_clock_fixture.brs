sub FlashAV(message as String)
end sub
sub Main()
    m.failures = 0
    m.video = {position:1.75}
    m.subOffset = 0
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subCues = [{s:1.2,e:1.4,t:"fractional"}]
    NudgeSub(0.5)
    check_value("Remote caption sync keeps fractional playhead", "fractional", m.subLabel.text)
    check_value("Shadow tracks exact same caption", "fractional", m.subShadow.text)
    NudgeSub(0.5)
    check_value("Next offset clears ended cue", "", m.subLabel.text)
    check_value("Remote nudge retains selected offset", 1, m.subOffset)
    if CheckUnknownClock()
    m.subOffset = 0
    m.subCues = [{s:0,e:1,t:"Initial cue"}]
    m.video.position = invalid
    m.subLabel.text = "Old"
    m.subShadow.text = "Old"
    check_value("Missing native playhead remains unknown", true, SubtitlePosition() = invalid)
    NudgeSub(0.0)
    check_value("Unknown clock never renders a zero-time cue or retains old text", true, m.subLabel.text = "" and m.subShadow.text = "" and m.lastSubtitleTime = invalid)
    check_value("Unknown position preserves selected cues and offset", true, m.subLangIdx = 0 and m.subCues.Count() = 1 and m.subOffset = 0)
    m.video.position = 0
    NudgeSub(0.0)
    check_value("Observed zero is distinct from unknown and renders initial cue", true, m.subLabel.text = "Initial cue" and m.subShadow.text = "Initial cue")
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
