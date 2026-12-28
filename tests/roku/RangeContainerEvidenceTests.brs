function FixtureAscii(bytes as Object) as String
    text = ""
    for each byteValue in bytes
        text = text + Chr(byteValue)
    end for
    return text
end function

sub CheckEvidence(label as String, input as Object, expected as String)
    value = BmffRangeEvidence(input)
    check_value(label, expected, value.container + ":" + value.structure + ":" + value.codec)
end sub

sub Main()
    m.failures = 0
    inputs = BinaryFixtures()
    CheckEvidence("ISO BMFF is separate from codec evidence", inputs[0], "iso_bmff:file_type:H.264/AVC")
    CheckEvidence("Complete fragmented init with trex is identified", inputs[1], "fmp4:fragment_init:")
    CheckEvidence("Complete moof traf and mdat is a fragment without codec evidence", inputs[2], "fmp4:fragment_media:")
    CheckEvidence("A moof without mdat does not establish fragment evidence", inputs[3], "unknown:none:")
    CheckEvidence("HTML with codec text has no container evidence", inputs[4], "unknown:none:")
    CheckEvidence("An incomplete file type string is not a box", inputs[5], "unknown:none:")
    CheckEvidence("Optional styp does not hide a complete media fragment", inputs[6], "fmp4:fragment_media:")
    data = program_table()
    data.Append(video_map())
    data.Push(71)
    data[205] = 15
    CheckEvidence("Audio-only PAT PMT still establishes MPEG TS container", data, "mpegts:transport_tables:")
    data[190] = 1
    CheckEvidence("Sync bytes without matching PMT do not establish container", data, "unknown:none:")
    if inputs.Count() > 7
        CheckEvidence("FFmpeg HLS fragment stays identifiable after styp and sidx", inputs[7], "fmp4:fragment_media:")
        CheckEvidence("An indexed fragment with a truncated payload stays unknown", inputs[8], "unknown:none:")
    end if
    if inputs.Count() = 10
        CheckEvidence("A complete traf cannot hide an incomplete sibling box", inputs[9], "unknown:none:")
    end if
    if inputs.Count() = 11
        CheckEvidence("FFmpeg fragmented MP4 init identifies AVC", inputs[9], "fmp4:fragment_init:H.264/AVC")
        CheckEvidence("Accidental TS sync inside MP4 free preserves AVC evidence", inputs[10], "fmp4:fragment_init:H.264/AVC")
    end if
    print "FAILURES="; m.failures
end sub
