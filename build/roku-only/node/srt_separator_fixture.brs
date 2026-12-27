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
    print "FAILURES="; m.failures.ToStr()
end sub
