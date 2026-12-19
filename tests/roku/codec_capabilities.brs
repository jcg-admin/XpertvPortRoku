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

' Un bloque de 376 bytes no alcanza el tercer sincronismo del camino TS.
function sample_size() as Integer
    return Len(m.text)
end function

function sample_text() as String
    return m.text
end function

sub check_container_labels()
    sample = {Count: sample_size, ToAsciiString: sample_text}
    padding = String(372, ".")
    sample.text = padding + "HeV1"
    check_value("HEVC entry", "H.265/HEVC", DetectCodecFromBytes(sample))
    sample.text = padding + "avc3"
    check_value("AVC sample entry", "H.264/AVC", DetectCodecFromBytes(sample))
    sample.text = padding + "none"
    check_value("Unknown sample entry", "", DetectCodecFromBytes(sample))
    sample.text = "avc1" + String(371, ".")
    check_value("Short entry not scanned", "", DetectCodecFromBytes(sample))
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
