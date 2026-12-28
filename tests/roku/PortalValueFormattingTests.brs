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
    print "FAILURES=";m.failures
end sub
