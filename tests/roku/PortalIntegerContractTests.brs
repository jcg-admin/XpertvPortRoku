sub Main()
    m.failures = 0
    check_value("Missing value coerces to zero", 0, FixtureCoerce(invalid))
    check_value("Decimal string keeps integer floor", 7, FixtureCoerce("7.9"))
    check_value("Decimal number keeps integer floor", 7, FixtureCoerce(7.9))
    check_value("Negative number keeps integer floor", -8, FixtureCoerce(-7.9))
    check_value("Interpreter reports NaN for unparseable text", "NaN", FixtureCoerce("unknown").ToStr())
    check_value("Integer remains unchanged", 9, FixtureCoerce(9))
    print "FAILURES=";m.failures
end sub
