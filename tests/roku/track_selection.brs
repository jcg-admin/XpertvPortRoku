sub check_admission()
    m.top = {stopReq: true, srcUrl: "https://media.invalid/", error: ""}
    RunTsProxy()
    check_value("Cancelled before URL check", "", m.top.error)
    m.top.stopReq = false
    RunTsProxy()
    check_value("Unsupported source scheme", "url_no_http", m.top.error)
    m.requestPath = "/new/vod.ts"
    request = "GET /new/vod.ts HTTP/1.1" + Chr(13) + Chr(10)
    check_value("Current path with headers", true, ValidProxyRequest(request))
    query = "GET /new/vod.ts?x HTTP/1.1"
    check_value("Extra query rejected", false, ValidProxyRequest(query))
    stale = "GET /old/vod.ts HTTP/1.1"
    check_value("Old path rejected", false, ValidProxyRequest(stale))
    m.requestPath = "/next/vod.ts"
    check_value("Previous request expires", false, ValidProxyRequest(request))
end sub

sub check_selection()
    m.top = {selectedAudioIdx: -1, detectedTracksJson: ""}
    m.varTokens = []
    m.reportedPmt = false
    m.targetAudioIdx = 1
    m.pmtPid = -1
    m.crcTable = BuildMpeg2CrcTable()
    ScanAndPatchChunk(program_table(), 188)
    check_value("PAT maps PMT PID", 4096, m.pmtPid)
    corrupted = forward_audio_map()
    corrupted[42] = 54
    ScanAndPatchChunk(corrupted, 188)
    check_value("Bad CRC leaves inventory unpublished", false, m.reportedPmt)
    first = forward_audio_map()
    ScanAndPatchChunk(first, 188)
    tracks = ParseJson(m.top.detectedTracksJson)
    check_value("Complete audio inventory", 2, tracks.Count())
    check_value("Manual ordinal", 1, m.top.selectedAudioIdx)
    check_value("Forward PID", 263, tracks[m.top.selectedAudioIdx].pid)
    check_value("Forward output PID low byte", 7, first[19])
    check_value("Forward PMT reduced", 24, first[7])
    check_value("Rewritten CRC", 0, ComputeMpeg2Crc32(first, 5, 27))
    reverse = reverse_audio_map()
    ScanAndPatchChunk(reverse, 188)
    tracks = ParseJson(m.top.detectedTracksJson)
    check_value("Manual ordinal retained", 1, m.top.selectedAudioIdx)
    check_value("Reordered PID", 257, tracks[m.top.selectedAudioIdx].pid)
    check_value("Reordered output PID low byte", 1, reverse[19])
    ScanAndPatchChunk(remaining_audio_map(), 188)
    tracks = ParseJson(m.top.detectedTracksJson)
    check_value("Single survivor PID", 263, tracks[0].pid)
    check_value("Missing ordinal falls back", 0, m.top.selectedAudioIdx)
    ScanAndPatchChunk(video_map(), 188)
    check_value("Video only inventory", "[]", m.top.detectedTracksJson)
    check_value("Video only selection", -1, m.top.selectedAudioIdx)
    m.targetAudioIdx = -1
    ScanAndPatchChunk(forward_audio_map(), 188)
    check_value("Equal language prefers first", 0, m.top.selectedAudioIdx)
end sub

sub Main()
    m.failures = 0
    check_admission()
    check_selection()
    print "FAILURES="; m.failures.ToStr()
end sub
