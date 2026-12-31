
function PcBridge_LoadHost() as String
    return m.host
end function
sub Ignore(f as String, cb = "" as String)
end sub
function FakeDialog() as Object
    return {ObserveField:Ignore, UnobserveField:Ignore, IsSameNode:FakeSame, id:"warning"}
end function
function FakeSame(other as Object) as Boolean
    return m.id = other.id
end function
function FakeNode() as Object
    return m.dlg
end function
function FakeField() as String
    return "buttonSelected"
end function
sub FakeFocus(value as Boolean)
end sub
function FakeScene() as Object
    return {}
end function
sub StartVodPlayback(it as Object, seriesPlayback as Boolean, seriesId as String, retry = invalid as Dynamic)
    m.calls = m.calls + 1
    m.itemId = it.id
end sub
function FakeChoice() as Integer
    return m.choice
end function
sub CheckResult(label as String, expected as Dynamic, actual as Dynamic)
    if expected = actual
        print "PASS ";label
    else
        print "FAIL ";label
        m.failures=m.failures+1
    end if
end sub
sub Setup(codec as String, capable as Dynamic, host as String)
    m.vodDetailItem = {codec:codec,id:"same-content"}
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.vodDetailMode = "movie"
    m.vodDetailOverlay = {}
    m.vodDetailWarning = invalid
    m.top = {GetScene:FakeScene,SetFocus:FakeFocus,hardwareInfo:{hevc:capable}}
    m.calls=0
    m.itemId=""
    m.host=host
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ItemCode(item as Object) as String
    return item.id
end function
sub ShowCodecWarning(index as Integer, codec as String, key as String)
    m.episodeWarning = true
end sub
sub DoOpenItem(index as Integer)
    m.episodeOpened = true
end sub
function IsLocked(item as Object) as Boolean
    return false
end function
sub OpenVodDetail(item as Object)
    m.calls++
end sub
function v4a10() as Boolean
    return false
end function
sub PinShowCreate()
end sub
sub PinShowVerify()
end sub
sub PrepareEpisode()
    Setup("", false, "")
    m.NAV = [{id: "search"}]
    m.navIdx = 0
    m.seriesMode = true
    m.episodeOpened = false
    m.episodeWarning = false
    m.items = [{id: "episode-one", version: "new"}]
end sub
sub Main()
    m.failures = 0
    Setup("",false,"")
    m.vodDetailItem.version = "changed"
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("same-content")+"old"] = "H.265/HEVC"
    m.vodCodecCache[VodCodecScopePrefix("same-content")] = "H.265/HEVC"
    check_value("History remains a catalog display and filter hint", "H.265/HEVC", VodCodecForItem(m.vodDetailItem))
    PlayVodDetail()
    check_value("Old-version hint does not delay direct selection", true, m.vodDetailWarning = invalid and m.calls = 1)
    Setup("",false,"")
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("same-content")] = "H.265/HEVC"
    PlayVodDetail()
    check_value("Versionless history does not trigger warning", true, m.vodDetailWarning = invalid and m.calls = 1)
    Setup("",false,"")
    m.vodDetailItem.version = "current"
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("same-content")+"current"] = "H.265/HEVC"
    PlayVodDetail()
    check_value("A same-version codec observation cannot block a different rendition", true, m.vodDetailWarning = invalid and m.calls = 1)
    Setup("",false,"")
    m.vodCodecCache = {}
    m.vodDetailItem.videoCodec = "hev1"
    PlayVodDetail()
    check_value("Explicit incompatible metadata still warns", true, m.vodDetailWarning <> invalid and m.calls = 0)
    warning = m.vodDetailWarning
    OnVodDetailWarning({GetData:FakeChoice, GetRoSGNode:FakeNode, GetField:FakeField, dlg:warning, choice:0})
    check_value("Warning confirmation hands the same title to selection", "1:same-content", m.calls.ToStr()+":"+m.itemId)
    Setup("",false,"")
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("same-content")] = "H.265/HEVC"
    m.vodDetailItem.videoCodec = "avc1"
    PlayVodDetail()
    check_value("Explicit AVC overrides cached HEVC", 1, m.calls)
    Setup("",false,"")
    m.vodCodecCache = {}
    PlayVodDetail()
    check_value("Unknown codec proceeds to normal selection", 1, m.calls)
    PrepareEpisode()
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("episode-one")] = "H.265/HEVC"
    OpenItem(0)
    check_value("Episode ignores a versionless warning hint", true, m.episodeOpened and not m.episodeWarning)
    PrepareEpisode()
    m.vodCodecCache = {}
    m.vodCodecCache[VodCodecScopePrefix("episode-one")+"new"] = "H.265/HEVC"
    OpenItem(0)
    check_value("Current episode evidence still warns", true, m.episodeWarning and not m.episodeOpened)
    print "FAILURES=";m.failures
end sub
