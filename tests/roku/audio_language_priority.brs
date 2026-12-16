' Contraste A-02 entre el selector de VideoPlayer y la PMT del proxy.
' El oráculo es conservar el PID español ante una etiqueta en inglés.
function chosen_pid(audio_info as String, target as Integer) as Integer
    m.top = {selectedAudioIdx: -1, detectedTracksJson: ""}
    m.targetAudioIdx = target
    m.varTokens = ParseAudioInfoTokens(audio_info)
    m.reportedPmt = false
    packet = unknown_language_map()
    PatchPmtPacket(packet, 0)
    if not m.reportedPmt or m.top.selectedAudioIdx < 0 then return -1
    inventory = ParseJson(m.top.detectedTracksJson)
    pid = inventory[m.top.selectedAudioIdx].pid
    ' En este fixture ambos PID comparten el mismo byte alto.
    second_byte = packet[19]
    print "OUTPUT "; audio_info; " index="; m.top.selectedAudioIdx;
    print " pid="; pid; " low="; second_byte
    if packet[18] <> 225 or 256 + second_byte <> pid then return -1
    return pid
end function

sub Main()
    m.failures = 0
    m.crcTable = BuildMpeg2CrcTable()
    plain = "English / spa"
    regional = "American English / spa"
    check_value("English label priority", 800, ProxyAudioPenalty("English"))
    check_value("Plain English leaves Spanish", 263, chosen_pid(plain, -1))
    check_value("Explicit selection respected", 263, chosen_pid(regional, 1))
    check_value("Latin preference", 257, chosen_pid("es-MX / spa", -1))
    check_value("Regional English penalty", 800, ProxyAudioPenalty("American English"))
    check_value("Latin American Spanish penalty", 0, ProxyAudioPenalty("Latin American Spanish"))
    selected = chosen_pid(regional, -1)
    check_value("American English leaves Spanish", 263, selected)
    print "FAILURES="; m.failures.ToStr()
end sub
