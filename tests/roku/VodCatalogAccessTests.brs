sub Main()
    m.failures = 0
    PrepareVod({hevc: false})
    LoadCategoriesForSection()
    check_value("Movies load even if HEVC is unsupported", 1, m.loads)
    check_value("Movies keep the genre list", 9, m.categories.Count())
    OpenItem(0)
    check_value("Movies can open details before compatibility checks", "fixture-vod", m.opened)

    PrepareVod({})
    m.navIdx = 1
    LoadCategoriesForSection()
    check_value("Anime keeps its initial category", 8, m.catIdx)
    check_value("Unreported capabilities do not stop catalog loading", 1, m.loads)
    m.seriesMode = true
    OpenItem(0)
    check_value("Unknown episode support keeps the normal selection", 1, m.selections)
    check_value("Unknown support is not reported as incompatible", 0, m.warnings)

    PrepareVod({hevc: false})
    m.seriesMode = true
    OpenItem(0)
    check_value("A known unsupported episode still warns", 1, m.warnings)
    check_value("The warning prevents automatic episode playback", 0, m.selections)
    print "FAILURES="; m.failures
end sub

sub PrepareVod(hardware as Object)
    m.NAV = [{id:"vod"}, {id:"anime"}]
    m.navIdx = 0
    m.VOD_GENRES = [{id:0}, {id:1}, {id:2}, {id:3}, {id:4}, {id:5}, {id:6}, {id:7}, {id:8}]
    m.top = {hardwareInfo: hardware}
    m.items = [{contentId:"fixture-vod", codec:"H.265/HEVC"}]
    m.loads = 0
    m.warnings = 0
    m.selections = 0
    m.opened = ""
    m.codecWarningAcceptedKey = ""
end sub

sub LoadItemsForCurrentCategory()
    m.loads += 1
end sub

sub OpenVodDetail(item as Object)
    m.opened = item.contentId
end sub

function VodCodecForItem(item as Object) as String
    return item.codec
end function

' El oráculo de acceso inyecta evidencia explícita, no un mapa persistido.
function VodCodecForPreflight(item as Object) as String
    return VodCodecForItem(item)
end function

function VodCodecKey(item as Object) as String
    return item.contentId
end function

function PcBridge_LoadHost() as String
    return ""
end function

sub ShowCodecWarning(index as Integer, codec as String, key as String)
    m.warnings += 1
end sub

function IsLocked(item as Object) as Boolean
    return false
end function

sub DoOpenItem(index as Integer)
    m.selections += 1
end sub

sub RenderHeader()
end sub

sub RenderCategories()
end sub

sub RenderGrid()
end sub
