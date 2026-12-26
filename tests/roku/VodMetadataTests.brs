sub Main()
    m.failures = 0
    keys = ["preferred", "alias"]
    check_value("Primary field wins alias and secondary source", "primary", VodTextValue({preferred:"primary",alias:"ignored"}, {preferred:"secondary"}, keys))
    check_value("Primary alias wins secondary preferred field", "primary-alias", VodTextValue({alias:"primary-alias"}, {preferred:"secondary"}, keys))
    check_value("Missing fields fall back to secondary", "secondary", VodTextValue({preferred:""}, {preferred:"secondary"}, keys))
    check_value("Scalar numeric input stays text-compatible", "0", VodTextValue({preferred:0}, invalid, keys))
    check_value("Array keeps order and omits empty parts", "one · two", VodTextValue({preferred:["one", "", "two"]}, invalid, keys))
    check_value("Explicit empty array retains precedence", "", VodTextValue({preferred:[]}, {preferred:"ignored"}, keys))
    raw = VodRawValue({preferred:[1, 2]}, invalid, keys)
    check_value("Raw projection preserves original array values", 2, raw[1])
    check_value("Missing sources resolve to an empty display string", "", VodTextValue(invalid, invalid, keys))
    print "FAILURES="; m.failures
end sub
