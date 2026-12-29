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
    if CheckCueFraction() then CheckFractionalCueTimes()
    if CheckCueClockRange() then CheckClockRange()
    if CheckTimingBoundary() then CheckTimingLineBoundary()
    if CheckBlankCue() then CheckBlankSanitizedCue()
    if CheckLegacyLineEndings() then CheckSubtitleLineEndingForms()
    if CheckSubtitleBom() then CheckLeadingSubtitleBom()
    if CheckCaptionHandoff() then CheckExclusiveCaptionEnd()
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckFractionalCueTimes()
    lineBreak = Chr(10)
    first = "00:00:01,1 --> 00:00:02,050" + lineBreak + "Breve"
    nextCue = "00:00:04.1250 --> 00:00:05.25" + lineBreak + "Preciso"
    m.subCues = ParseSrt(first + lineBreak + lineBreak + nextCue)
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    check_value("Both supported decimal separators still produce cues", 2, m.subCues.Count())
    RenderSubAt(1.05)
    check_value("One decimal digit does not start the cue too early", "", m.subLabel.text)
    RenderSubAt(4.2)
    check_value("An extra fractional digit does not move the cue by seconds", "Preciso", m.subLabel.text)
    RenderSubAt(5.1)
    check_value("Two decimal digits keep the cue visible until its real end", "Preciso", m.subLabel.text)
    RenderSubAt(1.5)
    check_value("An ordinary three digit endpoint still accepts a rewind", "Breve", m.subLabel.text)
end sub

sub CheckClockRange()
    lf = Chr(10)
    badStart = "00:00:60,000 --> 00:01:02,000" + lf + "Inicio inválido"
    badEnd = "00:59:59,900 --> 00:60:00,100" + lf + "Fin inválido"
    rollover = "00:59:59,900 --> 01:00:00,100" + lf + "Cambio de hora"
    check_value("Invalid start seconds cannot shift a cue into another minute", 0, ParseSrt(badStart).Count())
    check_value("Invalid end minutes cannot extend a cue into another hour", 0, ParseSrt(badEnd).Count())
    cues = ParseSrt(rollover)
    check_value("A legal hour rollover retains its cue", "Cambio de hora", cues[0].t)
end sub

sub CheckTimingLineBoundary()
    lf = Chr(10)
    negative = "-00:00:01,000 --> 00:00:02,000" + lf + "Negativo"
    fused = "00:00:01,000 --> 00:00:02,000bad" + lf + "Sufijo fusionado"
    positioned = "  00:00:01,000 --> 00:00:02,000 X1:10 X2:20 Y1:30 Y2:40" + lf + "Posición"
    check_value("Negative timestamps cannot be reinterpreted as positive", 0, ParseSrt(negative).Count())
    check_value("A fused suffix cannot be discarded from an end timestamp", 0, ParseSrt(fused).Count())
    cues = ParseSrt(positioned)
    check_value("Indented timing with separated position fields remains readable", "Posición", cues[0].t)
end sub

sub CheckBlankSanitizedCue()
    lf = Chr(10)
    timing = "00:00:01,000 --> 00:00:04,000" + lf
    blank = timing + "<i>  </i>" + lf + "<b>" + Chr(9) + "</b>"
    visible = timing + "<i>Frase visible</i>" + lf + "Segunda línea"
    check_value("Formatting-only cues cannot mask a real overlapping caption", 0, ParseSrt(blank).Count())
    cues = ParseSrt(visible)
    check_value("Visible multiline captions preserve their line break", "Frase visible" + lf + "Segunda línea", cues[0].t)
end sub

sub CheckSubtitleLineEndingForms()
    cr = Chr(13)
    lf = Chr(10)
    first = "1" + lf + "00:00:01,000 --> 00:00:02,000" + lf + "Línea uno" + lf + "Línea dos"
    second = "2" + lf + "00:00:03,000 --> 00:00:04,000" + lf + "Otro bloque"
    input = first + lf + lf + second
    cues = ParseSrt(input.Replace(lf, cr))
    legacyValid = false
    if cues.Count() = 2
        legacyValid = cues[0].t = "Línea uno" + lf + "Línea dos" and cues[1].t = "Otro bloque"
    end if
    check_value("CR-only subtitles retain block and multiline boundaries", true, legacyValid)
    cues = ParseSrt(input.Replace(lf, cr + lf))
    windowsValid = false
    if cues.Count() = 2
        windowsValid = cues[0].t = "Línea uno" + lf + "Línea dos" and cues[1].t = "Otro bloque"
    end if
    check_value("CRLF remains one line break rather than a block separator", true, windowsValid)
end sub

sub CheckLeadingSubtitleBom()
    bom = Chr(65279)
    lf = Chr(10)
    first = "00:00:01,000 --> 00:00:02,000" + lf + "Primero"
    second = "00:00:03,000 --> 00:00:04,000" + lf + "Segundo"
    cues = ParseSrt(bom + first + lf + lf + second)
    restored = false
    if cues.Count() = 2 then restored = cues[0].t = "Primero" and cues[1].t = "Segundo"
    check_value("Leading BOM cannot hide the first unnumbered subtitle", true, restored)
    cues = ParseSrt(first + lf + lf + bom + second)
    check_value("An embedded BOM is not treated as a file signature", 1, cues.Count())
end sub

sub CheckExclusiveCaptionEnd()
    lf = Chr(10)
    first = "00:00:00,000 --> 00:00:02,000" + lf + "Primero"
    second = "00:00:02,000 --> 00:00:03,000" + lf + "Siguiente"
    m.subCues = ParseSrt(first + lf + lf + second)
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}

    RenderSubAt(1.99)
    check_value("The previous cue is visible before the handoff", "Primero", m.subLabel.text)
    RenderSubAt(2.0)
    check_value("A contiguous cue starts at the shared boundary", "Siguiente", m.subLabel.text)
    RenderSubAt(3.0)
    check_value("The expired caption shadow clears at the end", "", m.subShadow.text)
    RenderSubAt(1.5)
    check_value("A rewind restores the earlier caption", "Primero", m.subLabel.text)
end sub
