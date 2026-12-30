function CurrentWatchScope() as Dynamic
    return m.historyScope
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    return m.data[key]
end function
function RegistryWrite(key as String, value as String) as Boolean
    m.data[key] = value
    return true
end function
sub RegistryFlush()
end sub
function FixtureRegistry() as Object
    return m.registry
end function
function DescribeHistory() as String
    labels = []
    for each it in HistoryItems()
        labels.Push(it._historyKind + ":" + it.name)
    end for
    return labels.Join(",")
end function
sub Main()
    m.failures = 0
    m.historyScope = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    m.categories = []
    m.catIdx = -1
    m.registry = {data:{}, Exists:RegistryExists, Read:RegistryRead, Write:RegistryWrite, Flush:RegistryFlush}
    HistoryAdd({channelCode:"same-id",name:"Live title"}, "live")
    HistoryAdd({contentId:"same-id",name:"Movie title"}, "vod")
    check_value("A movie cannot evict a channel with the same identifier", "vod:Movie title,live:Live title", DescribeHistory())
    HistoryAdd({channelCode:"same-id",name:"Live updated"}, "live")
    check_value("Revisiting a channel replaces only that channel record", "live:Live updated,vod:Movie title", DescribeHistory())
    m.registry.data = {}
    HistoryAdd({contentId:"rewatched",name:"Earlier movie"}, "vod")
    HistoryAdd({contentId:"rewatched",name:"Watched again"}, "vod")
    check_value("Rewatching the same VOD item does not duplicate it", "vod:Watched again", DescribeHistory())
    for i = 1 to 12
        HistoryAdd({contentId:"item-" + i.ToStr(),name:i.ToStr()}, "vod")
    end for
    rows = HistoryItems()
    check_value("History remains newest-first and capped at ten", true, rows.Count() = 10 and rows[0].contentId = "item-12" and rows[9].contentId = "item-3")
    if IncludeStoredShapeCase()
        m.registry.data.historyScopedV1 = FormatJson([{contentId:"one",name:"First",_historyScope:m.historyScope,_historyKind:"vod"}, "damaged", 17, ["invalid"], {contentId:"two",name:"Second",_historyScope:m.historyScope,_historyKind:"vod"}])
        stored = HistoryItems()
        check_value("Ignore non-record entries in saved history", 2, stored.Count())
        labels = []
        for each row in stored
            if Type(row) = "roAssociativeArray" then labels.Push(row.name)
        end for
        check_value("Keep valid neighboring history rows in order", "First,Second", labels.Join(","))
    end if
    if IncludeMissingKeyCase()
        m.registry.data = {}
        HistoryAdd({name:"First anonymous movie"}, "vod")
        HistoryAdd({name:"Second anonymous movie"}, "vod")
        check_value("Unidentified films are not assumed to be the same entry", "vod:Second anonymous movie,vod:First anonymous movie", DescribeHistory())
    end if
    if IncludeNestedKeyCase()
        m.registry.data.historyScopedV1 = FormatJson([{contentId:{bad:"nested"},name:"Malformed old entry",_historyKind:"vod",_historyScope:m.historyScope}, {contentId:"ok",name:"Valid prior",_historyKind:"vod",_historyScope:m.historyScope}])
        HistoryAdd({contentId:"new",name:"New valid movie"},"vod")
        check_value("Valid write survives a malformed old identity", "vod:New valid movie,vod:Valid prior", DescribeHistory())
    end if
    if IncludeSeriesPairCase()
        m.registry.data = {}
        HistoryAdd({contentId:"shared",name:"Season A chapter",_historySeriesMode:true,_historySeriesContentId:"season-a"}, "vod")
        HistoryAdd({contentId:"shared",name:"Season B chapter",_historySeriesMode:true,_historySeriesContentId:"season-b"}, "vod")
        check_value("Same child in another season keeps both exact history entries", "vod:Season B chapter,vod:Season A chapter", DescribeHistory())
        HistoryAdd({contentId:"shared",name:"Movie using the same code",_historySeriesMode:false}, "vod")
        HistoryAdd({contentId:"shared",name:"Season A revisited",_historySeriesMode:true,_historySeriesContentId:"season-a"}, "vod")
        check_value("Repeating a chapter replaces only its exact parent pair", "vod:Season A revisited,vod:Movie using the same code,vod:Season B chapter", DescribeHistory())
        rows = HistoryItems()
        check_value("Filtering restores the selected season pair rather than first matching child", 2, ResolveCatalogSelection(rows, rows[2], 0, true, true, ItemCode))
        check_value("Filtering restores a movie distinct from an overlapping chapter code", 1, ResolveCatalogSelection(rows, rows[1], 0, true, true, ItemCode))
        HistoryAdd({contentId:"shared",name:"Unknown parent one",_historySeriesMode:true}, "vod")
        HistoryAdd({contentId:"shared",name:"Unknown parent two",_historySeriesMode:true}, "vod")
        check_value("Unresolved episode parents cannot collapse known or unknown rows", "vod:Unknown parent two,vod:Unknown parent one,vod:Season A revisited,vod:Movie using the same code,vod:Season B chapter", DescribeHistory())
    end if
    if IncludeHistoryScopeCase()
        m.registry.data = {}
        a = m.historyScope
        b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
        m.registry.data.history = FormatJson([{contentId:"legacy",name:"Private legacy",_historyKind:"vod",_historyScope:a}])
        legacyRaw = m.registry.data.history
        check_value("Unbound history is not exposed", 0, HistoryItems().Count())
        HistoryAdd({contentId:"same",name:"Account A"}, "vod")
        check_value("Current account sees only its own item", "vod:Account A", DescribeHistory())
        m.historyScope = b
        check_value("Account switch cannot see earlier history", 0, HistoryItems().Count())
        HistoryAdd({contentId:"same",name:"Account B"}, "vod")
        check_value("Same title under another account stays distinct", "vod:Account B", DescribeHistory())
        m.historyScope = a
        check_value("Returning to previous account restores its history", "vod:Account A", DescribeHistory())
        m.historyScope = invalid
        HistoryAdd({contentId:"blocked",name:"No scope"}, "vod")
        check_value("Logout cannot expose or append history", 0, HistoryItems().Count())
        check_value("Private legacy and both account records remain stored", true, m.registry.data.history = legacyRaw and Instr(1,m.registry.data.historyScopedV1,"Account A")>0 and Instr(1,m.registry.data.historyScopedV1,"Account B")>0 and Instr(1,m.registry.data.historyScopedV1,"No scope")=0)
        m.historyScope = a
        m.NAV = [{id:"history"}]
        m.navIdx = 0
        m.historyRenderScope = a
        m.rawItems = [{contentId:"same"}]
        m.items = m.rawItems
        m.player = {visible:true}
        m.vodDetailMode = "movie"
        m.scopePlayerCloses = 0
        m.scopeDetailCloses = 0
        m.scopeRenders = 0
        m.historyScope = b
        RefreshHistoryScope()
        check_value("Scope change revokes rendered rows before next interaction", true, m.rawItems.Count() = 0 and m.items.Count() = 0 and m.historyScopeNeedsReload = true and m.historyRenderScope = b)
        check_value("Scope change retires old detail and player without focus steal", true, m.scopePlayerCloses = 1 and m.scopeDetailCloses = 1 and m.scopeRenders = 1)
        RefreshHistoryScope()
        check_value("Same scope refresh does not retire again", true, m.scopePlayerCloses = 1 and m.scopeDetailCloses = 1)
        m.registry.data.historyScopedV1 = "{}"
        HistoryAdd({contentId:"new",name:"New"}, "vod")
        check_value("Malformed stored bytes are preserved rather than overwritten", "{}", m.registry.data.historyScopedV1)
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

sub CloseVodDetail(restoreFocus = true as Boolean)
    if not restoreFocus then m.scopeDetailCloses++
    m.vodDetailMode = ""
end sub
sub ClosePlayer(restoreFocus = true as Boolean)
    if not restoreFocus then m.scopePlayerCloses++
    m.player.visible = false
end sub
sub RenderGrid()
    m.scopeRenders++
end sub
