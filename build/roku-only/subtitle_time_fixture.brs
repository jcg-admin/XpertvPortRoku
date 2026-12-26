sub FlashAV(message as String)
    m.lastNotice = message
end sub

sub Main()
    m.failures = 0
    m.subLangIdx = 0
    m.subOffset = 0
    m.subCueIdx = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subCues = [{s:0.2,e:0.4,t:"first"}, {s:0.7,e:0.9,t:"second"}]
    RenderSubAt(0.25)
    check_value("First fractional cue appears", "first", m.subLabel.text)
    RenderSubAt(0.6)
    check_value("Gap clears cue", "", m.subLabel.text)
    RenderSubAt(0.75)
    check_value("Second fractional cue appears", "second", m.subLabel.text)
    RenderSubAt(0.25)
    check_value("Backward seek restores first cue", "first", m.subShadow.text)
    m.video = {position:0.75}
    m.subLabel.text = ""
    NudgeSub(0.5)
    check_value("Sync control renders at a fractional node position", "first", m.subLabel.text)
    print "FAILURES="; m.failures.ToStr()
end sub
