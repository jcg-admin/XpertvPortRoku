sub Main()
    m.failures = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0
    m.subCues = [{s:1,e:10,t:"Primero"}, {s:3,e:15,t:"Segundo"}]
    RenderSubAt(4)
    check_value("Fresh entry uses the first overlapping cue", "Primero", m.subLabel.text)
    RenderSubAt(11)
    check_value("Forward playback eventually uses the second cue", "Segundo", m.subLabel.text)
    RenderSubAt(4)
    check_value("A backward seek restores the same overlap precedence", "Primero", m.subLabel.text)
    RenderSubAt(11)
    check_value("Returning forward keeps the expected active cue", "Segundo", m.subLabel.text)
    m.subOffset = 7
    RenderSubAt(11)
    check_value("Moving effective subtitle time backwards restores precedence", "Primero", m.subLabel.text)
    RenderSubAt(23)
    check_value("After both cues have elapsed the display clears", "", m.subLabel.text)
    check_value("Subtitle shadow clears with the display", "", m.subShadow.text)
    print "FAILURES="; m.failures
end sub
