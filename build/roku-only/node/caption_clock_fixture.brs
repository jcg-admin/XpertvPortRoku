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
    print "FAILURES="; m.failures.ToStr()
end sub
