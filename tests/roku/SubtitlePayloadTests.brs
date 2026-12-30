sub Main()
    m.failures = 0
    lf = Chr(10)
    vtt = "WEBVTT" + lf + lf + "00:01.250 --> 00:02.500 align:start" + lf + "Texto breve"
    cues = ParseSrt(vtt)
    check_value("WebVTT accepts minutes and seconds without hours", 1, cues.Count())
    if cues.Count() = 1
        timing = cues[0].s = 1.25 and cues[0].e = 2.5 and cues[0].t = "Texto breve"
    else
        timing = false
    end if
    check_value("WebVTT fractional time and cue payload are preserved", true, timing)
    m.subLangIdx = 0
    m.subCues = cues
    m.subCueIdx = 0
    m.subOffset = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    RenderSubAt(1.75)
    check_value("Parsed WebVTT payload reaches the application caption and shadow", true, m.subLabel.text = "Texto breve" and m.subShadow.text = "Texto breve")
    RenderSubAt(2.5)
    check_value("WebVTT cue has a half-open end boundary", "", m.subLabel.text)
    full = "00:00:01.000 --> 00:00:03.000" + lf
    vtt = "WEBVTT" + lf + lf + "NOTE Ignorar" + lf + full + "No mostrar" + lf + lf + "ID" + lf + full + "Visible"
    cues = ParseSrt(vtt)
    check_value("WebVTT NOTE cannot become a caption", 1, cues.Count())
    check_value("WebVTT cue identifier preserves its visible cue", "Visible", cues[cues.Count()-1].t)
    vtt = "WEBVTT" + lf + lf + "NOTE" + lf + full + "No mostrar" + lf + lf + "STYLE" + lf + full + "No mostrar" + lf + lf + "REGION" + lf + full + "No mostrar" + lf + lf + full + "Visible"
    check_value("WebVTT metadata blocks are never displayed", 1, ParseSrt(vtt).Count())
    vtt = "WEBVTT" + lf + "X-TIMESTAMP-MAP=LOCAL:00:00:00.000,MPEGTS:900000" + lf + lf + full + "Segment"
    check_value("Segmented WebVTT without timeline context is rejected", 0, ParseSrt(vtt).Count())
    check_value("Short clocks without WebVTT header remain invalid SRT", 0, ParseSrt("00:01.000 --> 00:02.000" + lf + "Texto").Count())
    check_value("SRT hours and fractional commas still parse", 1, ParseSrt("1" + lf + "00:00:01,250 --> 00:00:02,500" + lf + "Texto").Count())
    if RunEncodingChecks() then CheckSubtitleEncoding()
    print "FAILURES=";m.failures
end sub

sub CheckSubtitleEncoding()
    bytes = []
    bytes.Push(239) : bytes.Push(187) : bytes.Push(191)
    payload = "1" + Chr(13) + Chr(10) + "00:00:01,250 --> 00:00:02,500" + Chr(13) + Chr(10)
    for i = 1 to Len(payload)
        bytes.Push(Asc(Mid(payload, i, 1)))
    end for
    ' Texto C3 A9 es UTF-8; C3 final está truncado.
    bytes.Push(195) : bytes.Push(169) : bytes.Push(195)
    check_value("Malformed BOM-declared UTF-8 is not reinterpreted as CP1252", true, BytesToUtf8(bytes) = invalid)
    bytes.Pop()
    decoded = BytesToUtf8(bytes)
    cues = ParseSrt(decoded)
    check_value("Valid UTF-8 BOM and CRLF retain exact cue timing", true, cues.Count() = 1 and cues[0].s = 1.25 and cues[0].e = 2.5)
    expected = []
    expected.Push(195) : expected.Push(169)
    check_value("Valid UTF-8 BOM retains encoded accent payload", FixtureAscii(expected), cues[0].t)
    check_value("BOMless valid UTF-8 preserves bytes", FixtureAscii(expected), BytesToUtf8(expected))
    legacy = []
    legacy.Push(233)
    check_value("BOMless CP1252 retains legacy accent conversion", FixtureAscii(expected), BytesToUtf8(legacy))
end sub

function FixtureAscii(bytes as Object) as String
    value = ""
    for each octet in bytes
        value += Chr(octet)
    end for
    return value
end function
