sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.subLangIdx = 0
    m.subOffset = 0
    m.subCueIdx = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subGroup = {visible:false}
    m.subCues = [
        {s:0.0, e:5.0, t:"Dialogue"},
        {s:1.0, e:3.0, t:"On screen"},
        {s:1.0, e:2.0, t:"Second speaker"},
        {s:6.0, e:7.0, t:"Next"}
    ]
    RenderSubAt(0.5)
    check_value("Single cue remains unchanged", "Dialogue", m.subLabel.text)
    RenderSubAt(1.5)
    check_value("Simultaneous cues retain source order", "Dialogue" + Chr(10) + "On screen" + Chr(10) + "Second speaker", m.subLabel.text)
    check_value("Shadow matches simultaneous cues", m.subLabel.text, m.subShadow.text)
    RenderSubAt(2.0)
    check_value("Cue end is exclusive", "Dialogue" + Chr(10) + "On screen", m.subLabel.text)
    RenderSubAt(3.0)
    check_value("Expired cues disappear independently", "Dialogue", m.subLabel.text)
    RenderSubAt(5.5)
    check_value("Gap clears all text", "", m.subLabel.text)
    RenderSubAt(6.5)
    check_value("Later cue is displayed", "Next", m.subLabel.text)
    RenderSubAt(1.5)
    check_value("Backward seek restores simultaneous cues", "Dialogue" + Chr(10) + "On screen" + Chr(10) + "Second speaker", m.subLabel.text)
    m.subOffset = 0.5
    RenderSubAt(1.25)
    check_value("Delay applies to every cue", "Dialogue", m.subLabel.text)
    m.subOffset = 0
    m.subCueIdx = 0
    m.lastSubtitleTime = invalid
    m.subCues = [{s:0.0,e:3.0,t:"A"}, {s:0.0,e:3.0,t:"B"}, {s:0.0,e:3.0,t:"C"}, {s:0.0,e:3.0,t:"D"}, {s:0.0,e:3.0,t:"E"}]
    RenderSubAt(1.0)
    check_value("Anomalous overlaps remain bounded", "A" + Chr(10) + "B" + Chr(10) + "C" + Chr(10) + "D", m.subLabel.text)
    print "FAILURES="; m.failures.ToStr()
end sub
