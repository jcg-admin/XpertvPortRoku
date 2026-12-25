' Registra cada comparación escalar sin depender del código de salida.
sub check_value(label as String, expected as Dynamic, actual as Dynamic)
    status = "PASS"
    if expected <> actual
        status = "FAIL"
        m.failures = m.failures + 1
    end if
    record = {label: label, expected: expected, actual: actual}
    line = FormatJson(record).Replace(Chr(10), "\n")
    print status + " " + line.Replace(Chr(13), "\r")
end sub
