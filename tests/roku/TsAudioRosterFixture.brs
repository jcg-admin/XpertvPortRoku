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
    print "FAILURES="; m.failures
end sub
