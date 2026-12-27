sub Main()
    m.failures = 0
    check_value("Valid four-byte subtitle code point is UTF-8", true, IsValidUtf8([240,159,152,128],0))
    check_value("Valid highest four-byte code point is UTF-8", true, IsValidUtf8([244,143,191,191],0))
    check_value("Overlong three-byte sequence is not UTF-8", false, IsValidUtf8([224,128,128],0))
    check_value("Encoded surrogate is not valid UTF-8", false, IsValidUtf8([237,160,128],0))
    check_value("Truncated four-byte sequence is not UTF-8", false, IsValidUtf8([240,159,152],0))
    check_value("Out-of-range four-byte sequence is not UTF-8", false, IsValidUtf8([244,144,128,128],0))
    check_value("UTF-8 Latin accent remains valid", true, IsValidUtf8([195,177],0))
    check_value("CP1252 punctuation remains outside UTF-8", false, IsValidUtf8([147,65,148],0))
    print "FAILURES="; m.failures.ToStr()
end sub
