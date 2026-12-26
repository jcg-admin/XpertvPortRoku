sub Main()
    m.failures = 0
    line = Chr(13) + Chr(10)
    input = "1" + line + "00:00:00,250 --> 00:00:00,750" + line + "<b>Alpha</b>" + line + line
    input = input + "2" + line + "00:00:02,750 --> 00:00:02,250" + line + "ignore" + line + line
    input = input + "3" + line + "00:00:03,500 --> 00:00:04,500" + line + "Bravo"
    cues = ParseSrt(input)
    check_value("Reversed cue excluded", 2, cues.Count())
    check_value("Subsecond start preserved", 250, Int(cues[0].s * 1000))
    check_value("Subsecond end preserved", 750, Int(cues[0].e * 1000))
    check_value("Markup projected as plain subtitle", "Alpha", cues[0].t)
    check_value("Last cue works without trailing newline", "Bravo", cues[1].t)
    print "FAILURES="; m.failures.ToStr()
end sub
