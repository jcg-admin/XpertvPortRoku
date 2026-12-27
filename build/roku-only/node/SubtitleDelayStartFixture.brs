sub Main()
    m.failures = 0
    m.subLangIdx = 0
    m.subCues = [{s:0.0,e:1.0,t:"fixture-zero"}]
    m.subCueIdx = 0
    m.subLabel = {text:"fixture-zero"}
    m.subShadow = {text:"fixture-zero"}
    m.subOffset = 0.5
    RenderSubAt(0.25)
    check_value("Positive delay clears a cue before adjusted time zero", "", m.subLabel.text)
    check_value("Positive delay also clears the visible subtitle shadow", "", m.subShadow.text)
    RenderSubAt(0.5)
    check_value("Cue appears exactly at the delayed boundary", "fixture-zero", m.subLabel.text)
    m.subOffset = -0.5
    RenderSubAt(0.0)
    check_value("Negative offset still advances the cue normally", "fixture-zero", m.subShadow.text)
    print "FAILURES="; m.failures.ToStr()
end sub
