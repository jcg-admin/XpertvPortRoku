sub Main()
    m.failures = 0
    lf = Chr(10)
    tabChar = Chr(9)
    first = "1" + lf + "00:00:00,000 --> 00:00:02,000" + lf + "Uno" + lf
    second = "2" + lf + "00:00:03,000 --> 00:00:04,000" + lf + "Dos"
    cues = ParseSrt(first + " " + tabChar + lf + second)
    check_value("Whitespace-only separator keeps two independent cues", 2, cues.Count())
    check_value("First cue does not display a second cue index or timestamp", true, cues[0].t = "Uno")
    cues = ParseSrt(first + lf + second)
    check_value("Ordinary empty separators remain supported", 2, cues.Count())
    check_value("Final cue still needs no terminating newline", "Dos", cues[1].t)
    if CheckCueOrdering()
        m.subCues = ParseSrt(second + lf + lf + first)
        m.subLangIdx = 0
        m.subCueIdx = 0
        m.subOffset = 0
        m.subLabel = {text:""}
        m.subShadow = {text:""}
        RenderSubAt(1.0)
        check_value("An earlier cue displays despite reversed blocks", "Uno", m.subLabel.text)
        RenderSubAt(3.5)
        check_value("The following cue remains available", "Dos", m.subLabel.text)
        RenderSubAt(1.0)
        check_value("Seeking back reselects the earlier cue", "Uno", m.subLabel.text)
        sameStart = "3" + lf + "00:00:03,000 --> 00:00:06,000" + lf + "Tres"
        equalCues = ParseSrt(second + lf + lf + sameStart)
        check_value("Cues with identical times retain source precedence", "Dos", equalCues[0].t)
        unorderedTies = ParseSrt(second + lf + lf + sameStart + lf + lf + first)
        check_value("Reordering preserves precedence for tied cues", "Dos", unorderedTies[1].t)
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
