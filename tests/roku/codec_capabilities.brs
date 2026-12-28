' brs carece de roByteArray. La prueba entrega bytes TS indexables.
function probe_sample() as Object
    sample = program_table()
    sample.Append(video_map())
    sample.Push(71)
    return sample
end function

sub check_transport_codec()
    sample = probe_sample()
    codec = DetectCodecFromBytes(sample)
    check_value("Transport stream signature", "MPEG-2", codec)
    hw = {avc: true, hevc: false, mpeg2: false}
    supported = Hardware_CodecSupported(hw, codec)
    check_value("Recognized but unsupported", false, supported)
    hw.mpeg2 = true
    check_value("Supported codec", true, Hardware_CodecSupported(hw, codec))
    sample[205] = 27
    codec = DetectCodecFromBytes(sample)
    check_value("AVC stream type", "H.264/AVC", codec)
    check_value("AVC capability", true, Hardware_CodecSupported(hw, codec))
    sample[205] = 36
    codec = DetectCodecFromBytes(sample)
    check_value("HEVC stream type", "H.265/HEVC", codec)
    check_value("HEVC capability", false, Hardware_CodecSupported(hw, codec))
    sample[205] = 15
    check_value("Audio has no video label", "", ParseMpegTsCodec(sample, 0))
    check_value("Incomplete sample", "", DetectCodecFromBytes(video_map()))
    unknown = Hardware_CodecSupported(hw, "unclassified")
    check_value("Unknown capability is indeterminate", true, unknown = invalid)
end sub

sub check_container_labels()
    padding = String(372, ".")
    for each token in ["HeV1", "avc3", "none"]
        sample = []
        text = padding + token
        for i = 1 to Len(text)
            sample.Push(Asc(Mid(text, i, 1)))
        end for
        check_value("Unstructured sample has no codec: " + token, "", DetectCodecFromBytes(sample))
    end for
    check_value("Short entry not scanned", "", DetectCodecFromBytes([97,118,99,49]))
end sub

sub Main()
    m.failures = 0
    m.top = {items: [], generation: 3, done: false}
    RunCodecProbe()
    check_value("Empty probe finishes", true, m.top.done)
    check_value("Empty probe emits nothing", true, m.top.probeResult = invalid)
    check_transport_codec()
    check_container_labels()
    check_transport_alignment()
    print "FAILURES="; m.failures.ToStr()
end sub

' Sólo el PID declarado por la PAT actual aporta un códec a la prueba.
sub check_transport_alignment()
    orphan = video_map()
    check_value("PMT needs PAT", "", ParseMpegTsCodec(orphan, 0))
    foreign = probe_sample()
    foreign[190] = 1
    check_value("Foreign PMT not classified", "", ParseMpegTsCodec(foreign, 0))
    truncated = probe_sample()
    truncated.Pop()
    truncated.Pop()
    check_value("Incomplete PMT withheld", "", ParseMpegTsCodec(truncated, 0))
    shifted = [0, 0, 0]
    shifted.Append(probe_sample())
    check_value("Wrong alignment ignored", "", ParseMpegTsCodec(shifted, 0))
    codec = DetectCodecFromBytes(shifted)
    check_value("Realigned probe", "MPEG-2", codec)
    supported = Hardware_CodecSupported({mpeg2: false}, codec)
    check_value("Realigned unsupported", false, supported)
    supported = Hardware_CodecSupported({mpeg2: true}, codec)
    check_value("Realigned supported", true, supported)
end sub
