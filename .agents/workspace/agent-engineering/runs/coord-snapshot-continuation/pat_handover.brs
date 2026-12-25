sub Main()
    m.failures = 0
    m.crcTable = BuildMpeg2CrcTable()
    m.top = {selectedAudioIdx: -1, detectedTracksJson: ""}
    m.reportedPmt = false
    m.pmtPid = -1
    m.targetAudioIdx = 1
    m.varTokens = []

    ScanAndPatchChunk(program_table(), 188)
    ScanAndPatchChunk(forward_audio_map(), 188)
    inventory = m.top.detectedTracksJson
    check_value("Original PAT owns PMT PID", 4096, m.pmtPid)
    tracks = ParseJson(inventory)
    check_value("Original producer establishes manual ordinal", 263, tracks[1].pid)

    superseding = padded_packet([71, 64, 0, 16, 0, 0, 176, 13, 0, 1, 195, 0, 0, 0, 1, 240, 1, 176, 222, 201, 39])
    ScanAndPatchChunk(superseding, 188)
    check_value("Successor PAT changes authoritative PMT PID", 4097, m.pmtPid)
    stale = reverse_audio_map()
    ScanAndPatchChunk(stale, 188)
    check_value("Stale producer cannot rewrite its PMT", 35, stale[7])
    check_value("Stale producer cannot replace published inventory", inventory, m.top.detectedTracksJson)

    successor = reverse_audio_map()
    successor[2] = 1
    ScanAndPatchChunk(successor, 188)
    tracks = ParseJson(m.top.detectedTracksJson)
    check_value("Successor inventory maps manual ordinal to its own PID", 257, tracks[1].pid)
    check_value("Manual ordinal persists across a valid remap", 1, m.top.selectedAudioIdx)
    check_value("Successor PMT is rewritten for selected PID", 1, successor[19])

    print "FAILURES="; m.failures
end sub
