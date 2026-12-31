function ItemCode(item as Object) as String
    return item.contentId
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function
sub CodecCache_Save(key as String, codec as String, scoped = false as Boolean)
    m.writes.Push({key:key,codec:codec,scoped:scoped})
end sub
function CodecCache_Load(scoped = false as Boolean) as Object
    return {}
end function
sub Main()
    m.failures = 0
    m.vodCodecCache = {}
    m.writes = []
    a = "v1:" + String(64,"a")
    b = "v1:" + String(64,"b")
    item = {contentId:"same",version:"release"}
    m.scope = a
    keyA = VodCodecKey(item)
    SaveVodCodec(keyA,"same","H.265/HEVC")
    check_value("Same provider may retrieve versioned observation", "H.265/HEVC", VodCodecForItem(item))
    m.scope = b
    keyB = VodCodecKey(item)
    check_value("Different provider has distinct probe identity", true,keyA <> keyB)
    check_value("Different provider cannot inherit catalog codec", "", VodCodecForItem(item))
    check_value("Different provider cannot inherit preflight codec", "", VodCodecForPreflight(item))
    before = m.writes.Count()
    SaveVodCodec(keyA,"same","H.265/HEVC")
    check_value("Retired probe cannot write to the successor provider", before, m.writes.Count())
    SaveVodCodec(keyB,"same","H.264/AVC")
    check_value("Successor provider can record independent codec", "H.264/AVC", VodCodecForItem(item))
    m.scope = a
    check_value("Earlier provider retains its own observation", "H.265/HEVC", VodCodecForItem(item))
    check_value("Writes use isolated storage namespace", true,m.writes[0].scoped and m.writes.Peek().scoped and m.writes[0].key <> m.writes.Peek().key)
    m.scope = invalid
    check_value("Unknown provider never reads codec hint", "", VodCodecForItem(item))
    before = m.writes.Count()
    SaveVodCodec(keyA,"same","H.264/AVC")
    check_value("Unknown provider cannot persist codec hint", before, m.writes.Count())
    m.scope = a
    m.vodCodecCache = {"same":"H.264/AVC","same|release":"H.264/AVC"}
    check_value("Unattributed historical entries are not adopted into a provider", "", VodCodecForItem(item))
    check_value("Explicit metadata still available without cache trust", "H.264/AVC", VodCodecForItem({contentId:"same",videoCodec:"avc"}))
    m.vodCodecCache = {}
    m.codecFixtureContext = FormatJson(["provider","config-a"])
    configA = VodCodecKey(item)
    SaveVodCodec(configA,"same","H.265/HEVC")
    m.codecFixtureContext = FormatJson(["provider","config-b"])
    configB = VodCodecKey(item)
    check_value("Same watch scope and title in new configuration have independent keys", true, configA <> configB)
    check_value("Changed configuration cannot inherit observed codec", "", VodCodecForItem(item))
    before = m.writes.Count()
    SaveVodCodec(configA,"same","H.265/HEVC")
    check_value("Old configuration probe cannot persist", before, m.writes.Count())
    SaveVodCodec(configB,"same","H.264/AVC")
    m.codecFixtureContext = FormatJson(["provider","config-a"])
    check_value("Returning configuration retrieves its own evidence", "H.265/HEVC", VodCodecForItem(item))
    m.codecFixtureContextMissing = true
    check_value("Missing configuration does not inherit cache despite verified scope", "", VodCodecForItem(item))
    before = m.writes.Count()
    SaveVodCodec(configA,"same","H.264/AVC")
    check_value("Missing configuration cannot persist scoped hint", before, m.writes.Count())
    print "FAILURES=";m.failures
end sub
