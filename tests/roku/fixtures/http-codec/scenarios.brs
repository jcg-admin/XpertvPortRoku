sub Main()
    m.failures = 0
    CheckTransfer("AVC MPEG-TS", "avc.ts", "H.264/AVC")
    CheckTransfer("HEVC MPEG-TS", "hevc.ts", "H.265/HEVC")
    CheckTransfer("AAC MPEG-TS has no video codec", "audio.ts", "")
    CheckTransfer("short transfer has no video codec", "short.ts", "")
    print "FAILURES="; m.failures
end sub

sub CheckTransfer(label as String, path as String, expected as String)
    bytes = []
    raw = ReadAsciiFile("pkg:/" + path + ".decimal")
    for offset = 1 to Len(raw) step 3
        bytes.Push(Val(Mid(raw, offset, 3)))
    end for
    if bytes.Count() = 0
        check_value(label, true, false)
        return
    end if
    check_value(label, expected, ParseMpegTsCodec(bytes, 0))
end sub
