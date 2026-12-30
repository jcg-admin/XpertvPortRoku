sub Main()
    m.failures = 0
    m.crcTable = BuildMpeg2CrcTable()
    for each scenario in [ {label:"short", tokens:["es-MX"], manual:-1, pid:263, lang:"und"}, {label:"long", tokens:["es-MX","spa","eng"], manual:-1, pid:263, lang:"und"}, {label:"matched", tokens:["es-MX","spa"], manual:-1, pid:257, lang:"es-mx"}, {label:"manual", tokens:["es-MX"], manual:0, pid:257, lang:"und"} ]
        m.top = {selectedAudioIdx:-1, detectedTracksJson:""}
        m.targetAudioIdx = scenario.manual
        m.varTokens = scenario.tokens
        m.reportedPmt = false
        packet = unknown_language_map()
        PatchPmtPacket(packet, 0)
        report = ParseJson(m.top.detectedTracksJson)
        actualPid = ((packet[18] and &h1F) * 256) + packet[19]
        check_value(scenario.label + ": PMT advertises the selected PID", scenario.pid, actualPid)
        check_value(scenario.label + ": inventory reports authoritative language", scenario.lang, report[0].lang)
        length = ((packet[6] and &h0F) * 256) + packet[7]
        check_value(scenario.label + ": output section integrity", 0, ComputeMpeg2Crc32(packet, 5, 3 + length))
    end for
    if RunTsMetadataAnchorCases() then CheckTsMetadataAnchors()
    print "FAILURES="; m.failures
end sub

sub CheckTsMetadataAnchors()
    m.top = {selectedAudioIdx:-1, detectedTracksJson:""}
    m.targetAudioIdx = -1
    m.varTokens = ["es-MX", "eng"]
    m.reportedPmt = false
    packet = unknown_language_map()
    PatchPmtPacket(packet, 0)
    report = ParseJson(m.top.detectedTracksJson)
    check_value("Conflicting explicit language cannot assign a missing PMT language", "und", report[0].lang)
    check_value("Conflicting metadata cannot outrank explicit Spanish", 1, m.top.selectedAudioIdx)
    m.top = {selectedAudioIdx:-1, detectedTracksJson:""}
    m.varTokens = ["eng","spa"]
    m.reportedPmt = false
    packet = unknown_language_map()
    ' Reemplaza descriptor explícito por und, recalculando CRC de la PMT.
    packet[35] = 117 : packet[36] = 110 : packet[37] = 100
    crc = ComputeMpeg2Crc32(packet, 5, 34)
    packet[39] = Int((crc \ 16777216&) and &hFF&)
    packet[40] = Int((crc \ 65536&) and &hFF&)
    packet[41] = Int((crc \ 256&) and &hFF&)
    packet[42] = Int(crc and &hFF&)
    PatchPmtPacket(packet, 0)
    report = ParseJson(m.top.detectedTracksJson)
    check_value("Unanchored PMT preserves unknown languages", true, report[0].lang = "und" and report[1].lang = "und")
    check_value("Unanchored metadata cannot force second track", 0, m.top.selectedAudioIdx)
end sub
