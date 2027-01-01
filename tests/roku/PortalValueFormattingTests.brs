sub Main()
    m.failures = 0
    slash = Chr(92)
    quote = Chr(34)
    check_value("Escapes quote and backslash in order", slash + slash + slash + quote, JsonEsc(slash + quote))
    check_value("Control whitespace becomes one space each", " A   B ", JsonEsc(" A" + Chr(13) + Chr(10) + Chr(9) + "B "))
    check_value("Empty stays empty", "", JsonEsc(""))
    check_value("Numeric text with spaces", 7, CoerceInteger(" 7.9 "))
    check_value("Negative text floors", -8, CoerceInteger("-7.9"))
    check_value("Missing value becomes zero", 0, CoerceInteger(invalid))
    if CheckJsonControls()
        sample = "Búsqueda" + Chr(1) + Chr(8) + Chr(12) + Chr(31) + " ñ"
        expected = "Búsqueda" + slash + "u0001" + slash + "u0008" + slash + "u000c" + slash + "u001f" + " ñ"
        check_value("Remaining JSON controls are escaped", expected, JsonEsc(sample))
        if CheckJsonRoundTrip()
            decoded = ParseJson("{"+quote+"value"+quote+":"+quote+JsonEsc(sample)+quote+"}")
            check_value("Synthetic query survives JSON round trip",sample,decoded.value)
        end if
    end if
    print "FAILURES=";m.failures
end sub
