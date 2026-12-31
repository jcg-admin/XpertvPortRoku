function CurrentWatchScope() as Dynamic
    return m.historyScope
end function
function RegistryExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function RegistryRead(key as String) as String
    value = m.data[key]
    if m.replaceAfterRead <> invalid
        m.data[key] = m.replaceAfterRead
        m.replaceAfterRead = invalid
    end if
    return value
end function
function RegistryWrite(key as String, value as String) as Boolean
    m.data[key] = value
    if m.writes = invalid then m.writes=0
    m.writes++
    if m.writeRejects <> invalid and m.writeRejects > 0
        m.writeRejects--
        return false
    end if
    if m.corruptWrite = true
        m.corruptWrite = false
        m.data[key] = "[]"
    end if
    return true
end function
function RegistryFlush() as Boolean
    if m.flushes = invalid then m.flushes = 0
    m.flushes++
    if m.replaceOnFlush <> invalid
        m.data["historyScopedV1"] = m.replaceOnFlush
        m.replaceOnFlush = invalid
    end if
    return m.rejectFlush <> true
end function
function RegistryDelete(key as String) as Boolean
    m.data.Delete(key)
    return true
end function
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
    m.registry = {data:{}, Exists:RegistryExists, Read:RegistryRead, Write:RegistryWrite, Flush:RegistryFlush, Delete:RegistryDelete}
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
    if IncludeConfirmedLiveHistory()
        m.registry.data = {}
        HistoryAdd({channelCode:"a",name:"A",_historyColumnId:7},"live",true)
        HistoryAdd({channelCode:"b",name:"B",_historyColumnId:8},"live")
        rows=HistoryItems()
        check_value("Only actual playback marks a confirmed history descriptor",true,rows[0]._historyLiveConfirmed=invalid and rows[1]._historyLiveConfirmed=true)
        before=m.registry.data.historyScopedV1
        HistoryAdd({channelCode:"a",name:"Wrong attempt",_historyColumnId:7},"live")
        check_value("Failed repeat attempt preserves previously confirmed order",before,m.registry.data.historyScopedV1)
        HistoryAdd({channelCode:"b",name:"B confirmed",_historyColumnId:8},"live",true)
        rows=HistoryItems()
        check_value("Confirmed successor updates history once",true,rows.Count()=2 and rows[0].name="B confirmed" and rows[0]._historyLiveConfirmed=true)
        HistoryAdd({channelCode:"locked",name:"Protected",_historyColumnId:9,isLock:true},"live",true)
        check_value("Protected rows cannot become confirmed",2,HistoryItems().Count())
        before=m.registry.data.historyScopedV1
        m.registry.rejectFlush=true
        HistoryAdd({channelCode:"c",name:"C",_historyColumnId:7},"live",true)
        check_value("Failed flush restores prior bytes and marks storage uncertain",true,before=m.registry.data.historyScopedV1 and m.homeRecentLiveStorageUncertain=true)
        m.registry.rejectFlush=false
        HistoryAdd({channelCode:"c",name:"C",_historyColumnId:7},"live",true)
        check_value("Confirmed retry clears uncertainty",true,m.homeRecentLiveStorageUncertain=false and HistoryItems()[0].channelCode="c")
    end if
    if IncludeConfirmedHistoryStorageCase()
        m.registry.data = {}
        m.registry.writeRejects=0
        HistoryAdd({channelCode:"first",name:"First",_historyColumnId:7},"live",true)
        prior=m.registry.data.historyScopedV1
        m.registry.writeRejects=1
        m.registry.flushes=0
        HistoryAdd({channelCode:"second",name:"Second",_historyColumnId:7},"live",true)
        check_value("False Write restores old confirmed bytes",true,m.registry.data.historyScopedV1=prior and m.homeRecentLiveStorageUncertain=true)
        check_value("Restoration alone attempts one flush",1,m.registry.flushes)
        m.registry.data={}
        m.registry.writeRejects=1
        m.registry.flushes=0
        HistoryAdd({channelCode:"third",name:"Third",_historyColumnId:7},"live",true)
        check_value("False initial Write restores absence",true,not m.registry.Exists("historyScopedV1") and m.homeRecentLiveStorageUncertain=true)
        check_value("Restored absence flushes once",1,m.registry.flushes)
        m.registry.data.historyScopedV1=prior
        m.registry.writeRejects=2
        m.registry.flushes=0
        HistoryAdd({channelCode:"fourth",name:"Fourth",_historyColumnId:7},"live",true)
        check_value("Unconfirmed restoration never flushes or clears uncertainty",true,m.registry.flushes=0 and m.homeRecentLiveStorageUncertain=true)
        m.historyStorageRecovery=invalid
        m.registry.writeRejects=0
        m.registry.data.historyScopedV1=prior
        m.registry.corruptWrite=true
        m.registry.flushes=0
        HistoryAdd({channelCode:"fifth",name:"Fifth",_historyColumnId:7},"live",true)
        if IncludeLegacyHistoryStorage()
            check_value("Inconsistent write readback restores old bytes",true,m.registry.data.historyScopedV1=prior and m.homeRecentLiveStorageUncertain=true)
            check_value("Only restoration is flushed",1,m.registry.flushes)
        else
            check_value("Unknown history bytes are preserved and not exposed",true,m.registry.data.historyScopedV1="[]" and m.homeRecentLiveStorageUncertain=true and HistoryItems().Count()=0)
            check_value("Unknown history bytes are not flushed",0,m.registry.flushes)
            m.historyStorageRecovery=invalid
            m.registry.data.historyScopedV1=prior
        end if
        HistoryAdd({channelCode:"sixth",name:"Sixth",_historyColumnId:7},"live",true)
        check_value("Verified retry clears uncertainty and records exact owner",true,m.homeRecentLiveStorageUncertain=false and HistoryItems()[0].channelCode="sixth")
    end if
    if IncludeHistoryOverlayCase() then CheckHistoryOverlay()
    if IncludeStorageArtworkCase() then CheckStorageArtwork()
    if IncludeHistoryReadRecoveryCase() then CheckHistoryReadRecovery()
    if IncludeHistoryOwnerCase() then CheckHistoryOwner()
    if IncludeHistoryDescriptorCase() then CheckHistoryDescriptor()
    if IncludeArtworkRestart() then CheckHistoryArtworkRestart()
    if IncludeHistoryFilter() then CheckHistoryCodecFilter()
    if IncludeLegacyRestrictionsCase() then CheckLegacyRestrictions()
    if IncludeRestrictionShapeCase() then CheckRestrictionShapeContract()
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
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub

function ReadVodWatchSnapshot() as Object
    return m.progress
end function

sub CheckHistoryDescriptor()
    a = m.historyScope
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    historical = {_historyScope:b,_historyKind:"vod",contentId:"foreign",name:"Foreign",opaque:{legacy:"unchanged"}}
    ownOld = {_historyScope:a,_historyKind:"vod",contentId:"old",name:"Earlier",opaque:{legacy:"unchanged"}}
    m.registry.data.historyScopedV1 = FormatJson([historical,ownOld])
    item = {contentId:"chapter",name:"Episode",programType:"movie",type:1,_historySeriesMode:true,_historySeriesContentId:"season", posterUrl:"https://fixture.invalid/art.jpg",url:"https://fixture.invalid/route.m3u8",headers:{token:"secret-value"},license:{value:"private-value"},opaque:{deep:[1,2]}}
    HistoryAdd(item,"vod")
    rows = ParseJson(m.registry.data.historyScopedV1)
    check_value("New VOD writes contain display identity, never playback payload", true, rows[0].url = invalid and rows[0].headers = invalid and rows[0].license = invalid and rows[0].opaque = invalid)
    check_value("Exact episode identity, classification and approved art remain", true, rows[0].contentId = "chapter" and rows[0]._historySeriesContentId = "season" and rows[0]._historySeriesMode = true and rows[0].name = "Episode" and rows[0].posterUrl = "https://fixture.invalid/art.jpg")
    check_value("Prior same-scope and foreign rows retain legacy content", true, rows[1].opaque.legacy = "unchanged" and rows[2].opaque.legacy = "unchanged")
    m.progress = [{scope:a,contentId:"chapter",seriesId:"season",position:42}]
    continued = HomeContinueWatchingRows()
    check_value("Actual continuation reads saved descriptor and retains exact parent", true, continued.Count() = 1 and continued[0]._historySeriesContentId = "season" and continued[0]._homeWatchPosition = 42 and continued[0].headers = invalid)
    item.name = "Mutated later"
    check_value("Stored title is independent from original mutable catalog row", "Episode", HistoryItems()[0].name)
    HistoryAdd({channelCode:"live",id:"api-live",name:"Live",_historyColumnId:76182,channelUrl:"https://fixture.invalid/live.m3u8",logo:"https://fixture.invalid/logo.jpg",posterUrl:"https://fixture.invalid/logo.jpg?token=private"},"live")
    rows = HistoryItems()
    check_value("Live identity and category remain but signed art and routes do not", true, rows[0].channelCode = "live" and rows[0].id = "api-live" and rows[0]._historyColumnId = 76182 and rows[0].channelUrl = invalid and rows[0].posterUrl = invalid)
    before = m.registry.data.historyScopedV1
    m.historyScope = b
    HistoryAdd(continued[0],"vod")
    check_value("A stale continuation cannot be rebound to another scope", before, m.registry.data.historyScopedV1)
    check_value("Changed scope only reads its own legacy history", "vod:Foreign", DescribeHistory())
    m.historyScope = a
    before = m.registry.data.historyScopedV1
    HistoryAdd({contentId:"https://fixture.invalid/secret",name:"Not an identifier"},"vod")
    HistoryAdd({contentId:"malformed",name:"Protected shape",restricted:{bad:true}},"vod")
    check_value("URL identities and malformed restriction shapes cannot be stored", before, m.registry.data.historyScopedV1)
    HistoryAdd({contentId:"scope-old",name:"Stale legacy",_historyScope:b},"vod")
    check_value("Foreign history cannot be rebound even without a continuation marker", before, m.registry.data.historyScopedV1)
    HistoryAdd({contentId:"new-movie",title:"Movie via title",posterUrl:"https://fixture.invalid/stream.m3u8",showPosterUrl:"https://fixture.invalid/movie.png",type:"1"},"vod")
    rows = HistoryItems()
    check_value("Name fallback and public image candidate exclude playback-like artwork", true, rows[0].name = "Movie via title" and rows[0].posterUrl = "https://fixture.invalid/movie.png" and rows[0].type = "1")
    HistoryAdd({contentId:"chapter",name:"Another season",_historySeriesMode:true,_historySeriesContentId:"season-two"},"vod")
    check_value("New descriptors with matching child preserve separate parents", true, HistoryItems()[0]._historySeriesContentId = "season-two" and HomeContinueWatchingRows()[0]._historySeriesContentId = "season")
end sub

sub CheckLegacyRestrictions()
    scope = m.historyScope
    malformed = {contentId:"bad",name:"Opaque legacy row",_historyKind:"vod",_historyScope:scope,restricted:{unknown:true},opaque:{legacy:"retained"}}
    valid = {contentId:"good",name:"Prior valid",_historyKind:"vod",_historyScope:scope}
    m.registry.data.historyScopedV1 = FormatJson([malformed,valid])
    check_value("Malformed legacy restriction cannot break or enter history view", "vod:Prior valid", DescribeHistory())
    m.progress = [{scope:scope,contentId:"bad",seriesId:"",position:12}]
    check_value("Malformed legacy row cannot produce a continuation card", 0, HomeContinueWatchingRows().Count())
    HistoryAdd({contentId:"new",name:"New valid"},"vod")
    check_value("A valid new write survives a malformed legacy neighbor", "vod:New valid,vod:Prior valid", DescribeHistory())
    stored = ParseJson(m.registry.data.historyScopedV1)
    preserved = false
    for each row in stored
        if row.contentId = "bad" then preserved = FormatJson(row) = FormatJson(malformed)
    end for
    check_value("Private malformed legacy record is preserved without alteration", true, preserved)
end sub


sub CheckRestrictionShapeContract()
    scope=m.historyScope
    other="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    allowed=[{}, {restricted:"0"}, {restricted:0}, {isLock:false}, {restricted:"0",isLock:false}]
    locked=[{restricted:"1"},{restricted:1},{isLock:true},{restricted:0,isLock:true},{restricted:1,isLock:false}]
    malformed=[{restricted:"unknown"},{restricted:2},{restricted:-1},{restricted:true},{restricted:0.5},{restricted:{}},{isLock:"false"},{isLock:0},{isLock:1},{isLock:[]}]
    for each row in allowed
        check_value("Known public flag shape and availability",true,HasVodSeasonRestrictionShape(row) and IsAvailableVodSeasonRow(row))
    end for
    for each row in locked
        check_value("Known restricted flag shape but unavailable",true,HasVodSeasonRestrictionShape(row) and not IsAvailableVodSeasonRow(row))
    end for
    for each row in malformed
        check_value("Malformed flag is rejected before any availability decision",false,HasVodSeasonRestrictionShape(row) or IsAvailableVodSeasonRow(row))
    end for
    unknown={contentId:"bad",name:"Unknown",_historyKind:"vod",_historyScope:scope,restricted:"unknown",opaque:"retain"}
    conflict={contentId:"foreign",name:"Conflict",_historyKind:"vod",_historyScope:scope,_homeContinueScope:other}
    publicRow={contentId:"good",name:"Public",_historyKind:"vod",_historyScope:scope,restricted:0,isLock:false}
    original=FormatJson([unknown,conflict,publicRow])
    m.registry.data.historyScopedV1=original
    check_value("History hides unknown flags and conflicting explicit scopes","vod:Public",DescribeHistory())
    m.progress=[{scope:scope,contentId:"bad",seriesId:"",position:42},{scope:scope,contentId:"foreign",seriesId:"",position:42},{scope:scope,contentId:"good",seriesId:"",position:42}]
    continued=HomeContinueWatchingRows()
    check_value("Continuar viendo exposes only available owned history",true,continued.Count()=1 and continued[0].contentId="good")
    check_value("Read projection preserves private historical bytes",original,m.registry.data.historyScopedV1)
    HistoryAdd({contentId:"new-bad",name:"Bad",restricted:"unknown"},"vod")
    check_value("Malformed incoming restriction cannot update history",original,m.registry.data.historyScopedV1)
    m.registry.data.historyScopedV1=original
    for i=1 to 11
        HistoryAdd({contentId:"new-"+i.ToStr(),name:"New"},"vod")
    end for
    stored=ParseJson(m.registry.data.historyScopedV1)
    foundUnknown=false : foundConflict=false
    for each row in stored
        if FormatJson(row)=FormatJson(unknown) then foundUnknown=true
        if FormatJson(row)=FormatJson(conflict) then foundConflict=true
    end for
    check_value("Private legacy malformed and conflicting rows survive public cap",true,foundUnknown and foundConflict)
    check_value("Cache rejects malformed root restriction",invalid,VodCacheMetadataRow({contentId:"root",restricted:"unknown"},true))
    check_value("Cache rejects malformed nested restriction",invalid,VodCacheMetadataRow({contentId:"root",simpleProgramList:[{contentId:"child",isLock:"false"}]},true))
    projected=VodCacheMetadataRow({contentId:"root",simpleProgramList:[{contentId:"child",restricted:"1"},{contentId:"public",isLock:false}]},true)
    check_value("Cache retains known flags including locked children",true,projected<>invalid and projected.simpleProgramList.Count()=2 and projected.simpleProgramList[0].restricted="1" and projected.simpleProgramList[1].isLock=false)
end sub


sub CheckHistoryOwner()
    a = "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    prior = FormatJson([{_historyScope:a,_historyKind:"vod",contentId:"one",name:"One"},{_historyScope:b,_historyKind:"vod",contentId:"old",name:"Old"}])
    replacement = FormatJson([{_historyScope:a,_historyKind:"vod",contentId:"one",name:"One"},{_historyScope:b,_historyKind:"vod",contentId:"other",name:"Other"}])
    for each kind in ["live","vod"]
        m.historyScope=a
        m.historyStorageRecovery=invalid
        m.homeRecentLiveStorageUncertain=false
        m.registry.data={historyScopedV1:prior}
        m.registry.writes=0
        m.registry.flushes=0
        item={contentId:"new",channelCode:"new",name:"New",_historyColumnId:7}
        m.registry.replaceAfterRead=replacement
        HistoryAdd(item,kind,kind="live")
        check_value("Stale history read cannot write "+kind,true,m.registry.writes=0 and m.registry.flushes=0 and m.registry.data.historyScopedV1=replacement)
        m.registry.data.historyScopedV1=prior
        m.registry.writes=0
        m.registry.flushes=0
        m.registry.replaceOnFlush=replacement
        HistoryAdd(item,kind,kind="live")
        check_value("History replacement preserves owner bytes "+kind,true,m.registry.data.historyScopedV1=replacement and m.registry.writes=1 and m.registry.flushes=1)
        check_value("History conflict denies consumption "+kind,true,HistoryItems().Count()=0 and m.homeRecentLiveStorageUncertain=true)
        m.historyScope=b
        HistoryAdd(item,kind,kind="live")
        check_value("Successor cannot write through unsettled history "+kind,true,HistoryItems().Count()=0 and m.registry.data.historyScopedV1=replacement and m.registry.writes=1)
        m.historyScope=a
        HistoryAdd(item,kind,kind="live")
        check_value("Predecessor cannot overwrite foreign replacement "+kind,true,m.registry.data.historyScopedV1=replacement and m.registry.writes=1)
        m.historyStorageRecovery=invalid
        m.historyScope=b
        rows=HistoryItems()
        check_value("Fresh runtime reads only actual successor history "+kind,true,rows.Count()=1 and rows[0].contentId="other")
    end for
end sub


sub ReserveWatchStorageGuard()
    m.watchGuardReserved=true
end sub

sub CheckHistoryArtworkRestart()
    scope=m.historyScope
    foreignScope="v1:"+String(64,"b")
    art="https://fixture.invalid/cover.jpg"
    nested={contentId:"episode",name:"Chapter",_historySeriesMode:true,_historySeriesContentId:"season",posterList:[{fileType:"icon",fileUrl:art}],license:{private:"opaque"}}
    other={contentId:"movie",name:"Movie",posterUrl:"https://fixture.invalid/cover.jpg?token=private",picture:"https://fixture.invalid/alternate.webp"}
    m.registry.data={}
    HistoryAdd(nested,"vod")
    check_value("Confirmed watch sample can be durably stored",true,WriteVodWatchRecord({scope:scope,contentId:"episode",seriesId:"season",position:42}))
    HistoryAdd(other,"vod")
    durable=m.registry.data.historyScopedV1
    durableProgress=m.registry.data.watchProgress
    ' Recrear el runtime desde bytes confirmados del mismo contexto.
    m.registry={data:{historyScopedV1:durable,watchProgress:durableProgress},Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,Delete:RegistryDelete}
    m.historyStorageRecovery=invalid
    rows=HistoryItems()
    check_value("History returns newest first after reopen",true,rows.Count()=2 and rows[0].contentId="movie" and rows[1].contentId="episode")
    check_value("Nested public cover persists after reopen",art,rows[1].posterUrl)
    check_value("Safe alternate cover survives a signed first candidate","https://fixture.invalid/alternate.webp",rows[0].posterUrl)
    check_value("Raw nested metadata and signed art never persist",true,rows[1].posterList=invalid and rows[1].license=invalid and Instr(1,durable,"token=private")=0)
    continued=HomeContinueWatchingRows()
    check_value("Continuation after reopen retains nested cover",true,continued.Count()=1 and continued[0].posterUrl=art and continued[0]._homeWatchPosition=42)
    m.historyScope=foreignScope
    check_value("Reopen under another provider cannot see history or progress",true,HistoryItems().Count()=0 and ReadVodWatchSnapshot().Count()=0)
    m.historyScope=scope
    check_value("Returning verified scope recovers same history and progress",true,HistoryItems().Count()=2 and ReadVodWatchSnapshot().Count()=1)
end sub


function VodCodecForItem(item as Object) as String
    if m.fixtureCodecs=invalid then return ""
    code=m.fixtureCodecs[ItemCode(item)]
    if code=invalid then return ""
    return code
end function

function IsHomeShelf(kind = "continue" as String) as Boolean
    return false
end function

sub EnsureRowVisible()
end sub

sub CheckHistoryCodecFilter()
    m.registry.data={}
    HistoryAdd({channelCode:"Live",name:"Live"},"live",true)
    HistoryAdd({contentId:"unknown",name:"Unknown"},"vod")
    HistoryAdd({contentId:"hevc",name:"HEVC"},"vod")
    HistoryAdd({contentId:"avc",name:"AVC"},"vod")
    m.fixtureCodecs={avc:"H.264/AVC",hevc:"H.265/HEVC"}
    m.NAV=[{id:"history"}] : m.navIdx=0 : m.gridIdx=0 : m.rowOffset=0
    m.rawItems=HistoryItems() : m.items=[]
    m.vodFilter="only_h264"
    ApplyVodFilter(false)
    check_value("H264-only history retains Live beside admitted H264",true,m.items.Count()=2 and m.items[0].contentId="avc" and m.items[1].channelCode="Live")
    check_value("Filter never changes the four persisted history rows",4,HistoryItems().Count())
    m.vodFilter="hide_hevc"
    ApplyVodFilter(false)
    check_value("Hide HEVC filters only known HEVC and keeps others",true,m.items.Count()=3 and m.items[0].contentId="avc" and m.items[1].contentId="unknown" and m.items[2].channelCode="Live")
    m.vodFilter="all"
    ApplyVodFilter(false)
    check_value("All filter restores the exact saved rows",4,m.items.Count())
    m.registry.data={}
    HistoryAdd({channelCode:"Live",name:"Live"},"live",true)
    m.rawItems=HistoryItems() : m.items=[] : m.vodFilter="only_h264"
    ApplyVodFilter(false)
    check_value("A Live-only saved history remains visible under H264-only",true,m.gridState="ready" and m.items.Count()=1 and m.items[0].channelCode="Live")
end sub


sub CheckHistoryReadRecovery()
    a = m.historyScope
    b = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    prior = FormatJson([{_historyScope:a,_historyKind:"vod",contentId:"saved",name:"Saved"},{_historyScope:b,_historyKind:"vod",contentId:"foreign",name:"Foreign"}])
    m.registry.data = {historyScopedV1:prior}
    m.registry.rejectFlush = true
    HistoryAdd({contentId:"failed",name:"Failed"},"vod")
    check_value("Rejected flush leaves read recovery pending with exact prior bytes",true,m.historyStorageRecovery<>invalid and m.registry.data.historyScopedV1=prior)
    check_value("Unavailable storage remains fail closed during read recovery",0,HistoryItems().Count())
    m.registry.rejectFlush = false
    m.registry.flushes = 0 : m.registry.writes = 0
    m.historyScope = b
    check_value("Another scope cannot recover or flush pending history",true,HistoryItems().Count()=0 and m.registry.flushes=0 and m.registry.writes=0 and m.historyStorageRecovery<>invalid)
    m.historyScope = a
    rows = HistoryItems()
    check_value("Reading after storage recovery restores previously saved history",true,rows.Count()=1 and rows[0].contentId="saved" and m.historyStorageRecovery=invalid)
    check_value("Reading never recommits failed attempt or modifies foreign records",true,m.registry.data.historyScopedV1=prior and m.registry.writes=0 and m.registry.flushes=1)
    rows = HistoryItems()
    check_value("Repeated successful reads do not repeat recovery flush",true,rows.Count()=1 and m.registry.flushes=1)

    ' Cada caso parte de bytes y guardas independientes del resultado anterior.
    m.historyStorageRecovery=invalid
    m.registry.data={historyScopedV1:prior}
    ' Si los bytes del intento reaparecen, sólo se restaura la representación anterior.
    m.registry.rejectFlush = true
    HistoryAdd({contentId:"retry",name:"Retry"},"vod")
    m.registry.data.historyScopedV1 = m.historyStorageRecovery.encoded
    m.registry.rejectFlush = false
    m.registry.writes=0 : m.registry.flushes=0
    rows=HistoryItems()
    check_value("Read recovery may roll back only its exact attempted bytes",true,rows.Count()=1 and rows[0].contentId="saved" and m.registry.data.historyScopedV1=prior and m.registry.writes=1 and m.registry.flushes=1)

    ' No se concede recuperación a una representación externa o contradictoria.
    m.historyStorageRecovery=invalid
    m.registry.data={historyScopedV1:prior}
    m.registry.rejectFlush = true
    HistoryAdd({contentId:"failure",name:"Failure"},"vod")
    m.registry.rejectFlush = false
    external=FormatJson([{_historyScope:b,_historyKind:"vod",contentId:"replacement",name:"Replacement"}])
    m.registry.data.historyScopedV1=external
    m.registry.writes=0 : m.registry.flushes=0
    check_value("Unknown replacement is preserved and denied during read recovery",true,HistoryItems().Count()=0 and m.registry.data.historyScopedV1=external and m.registry.writes=0 and m.registry.flushes=0 and m.historyStorageRecovery<>invalid)

    ' El reemplazo durante Flush no adquiere propiedad ni acceso implícitos.
    m.historyStorageRecovery=invalid
    m.registry.data={historyScopedV1:prior}
    m.registry.rejectFlush=true
    HistoryAdd({contentId:"failure",name:"Failure"},"vod")
    m.registry.rejectFlush=false
    m.registry.replaceOnFlush=external
    m.registry.writes=0 : m.registry.flushes=0
    check_value("Replacement during recovery flush remains inaccessible and guarded",true,HistoryItems().Count()=0 and m.registry.data.historyScopedV1=external and m.registry.writes=0 and m.registry.flushes=1 and m.historyStorageRecovery<>invalid)
    m.registry.replaceOnFlush=invalid

    ' Reinicio conservador del fixture: operación inicial sin registro previo.
    m.historyStorageRecovery=invalid
    m.registry.data={}
    m.registry.rejectFlush=true
    HistoryAdd({contentId:"initial",name:"Initial"},"vod")
    check_value("Failed initial flush preserves absence under recovery guard",true,m.historyStorageRecovery<>invalid and not m.registry.Exists("historyScopedV1"))
    m.registry.rejectFlush=false
    m.registry.flushes=0 : m.registry.writes=0
    check_value("Reading confirms original absence without writing a false history row",true,HistoryItems().Count()=0 and m.historyStorageRecovery=invalid and not m.registry.Exists("historyScopedV1") and m.registry.writes=0 and m.registry.flushes=1)
end sub


sub CheckStorageArtwork()
    scope=m.historyScope
    foreign="v1:"+String(64,"b")
    art="https://fixture.invalid/live.png"
    m.registry.data={}
    HistoryAdd({channelCode:"live",id:"live-api",name:"Live",showIconUrl:art},"live",true)
    HistoryAdd({channelCode:"live",id:"live-api",name:"Live partial"},"live",true)
    HistoryAdd({contentId:"film",name:"Movie",posterUrl:"https://fixture.invalid/movie.jpg"},"vod")
    HistoryAdd({contentId:"film",name:"Movie partial"},"vod")
    check_value("Movie revisit retains the previous public cover","https://fixture.invalid/movie.jpg",HistoryItems()[0].posterUrl)
    check_value("Confirmed Live revisit retains the previous public logo",art,HistoryItems()[1].posterUrl)
    HistoryAdd({channelCode:"live",id:"live-api",name:"Updated",posterUrl:"https://fixture.invalid/new.png"},"live",true)
    check_value("Fresh public logo takes precedence","https://fixture.invalid/new.png",HistoryItems()[0].posterUrl)
    HistoryAdd({channelCode:"live",id:"different-api",name:"Different identity"},"live",true)
    check_value("Conflicting Live API identity cannot inherit earlier logo",invalid,HistoryItems()[0].posterUrl)
    HistoryAdd({contentId:"shared",name:"Episode",_historySeriesMode:true,_historySeriesContentId:"season-a",posterUrl:art},"vod")
    HistoryAdd({contentId:"shared",name:"Other season",_historySeriesMode:true,_historySeriesContentId:"season-b"},"vod")
    check_value("Other season cannot inherit episode art",invalid,HistoryItems()[0].posterUrl)
    HistoryAdd({contentId:"signed",name:"Signed",posterUrl:"https://fixture.invalid/private.jpg?token=private"},"vod")
    HistoryAdd({contentId:"signed",name:"Signed partial"},"vod")
    check_value("Signed art never persists or carries to a later descriptor",true,HistoryItems()[0].posterUrl=invalid and Instr(1,m.registry.data.historyScopedV1,"token=private")=0)
    m.registry.data={}
    HistoryAdd({channelCode:"reused",name:"Foreign",posterUrl:art},"live",true)
    m.historyScope=foreign
    HistoryAdd({channelCode:"reused",name:"Local"},"live",true)
    check_value("Another provider cannot inherit a public logo by matching channel code",invalid,HistoryItems()[0].posterUrl)
    m.historyScope=scope
    m.registry.data.historyScopedV1=FormatJson([{_historyScope:scope,_historyKind:"live",channelCode:"duplicate",name:"A",posterUrl:art},{_historyScope:scope,_historyKind:"live",channelCode:"duplicate",name:"B",posterUrl:"https://fixture.invalid/other.png"}])
    HistoryAdd({channelCode:"duplicate",name:"Duplicate partial"},"live",true)
    check_value("Ambiguous historical records cannot choose an earlier logo",invalid,HistoryItems()[0].posterUrl)
    if IncludeArtworkConflictCase()
    m.registry.data.historyScopedV1=FormatJson([{_historyScope:scope,_historyKind:"live",channelCode:"locked-collision",name:"Public",posterUrl:art},{_historyScope:scope,_historyKind:"live",channelCode:"locked-collision",name:"Restricted",isLock:true}])
    HistoryAdd({channelCode:"locked-collision",name:"Partial"},"live",true)
    check_value("Protected matching legacy identity blocks artwork inheritance",invalid,HistoryItems()[0].posterUrl)
    check_value("Protected matching legacy bytes remain stored",true,ParseJson(m.registry.data.historyScopedV1)[1].isLock=true)
    m.registry.data.historyScopedV1=FormatJson([{_historyScope:scope,_historyKind:"vod",contentId:"contradictory",name:"Public",posterUrl:art},{_historyScope:scope,_homeContinueScope:foreign,_historyKind:"vod",contentId:"contradictory",name:"Contradictory"}])
    HistoryAdd({contentId:"contradictory",name:"Partial"},"vod")
    check_value("Contradictory matching context blocks artwork inheritance",invalid,HistoryItems()[0].posterUrl)
    m.registry.data.historyScopedV1=FormatJson([{_historyScope:scope,_historyKind:"vod",contentId:"shared",_historySeriesMode:true,_historySeriesContentId:"season-a",name:"Public",posterUrl:art},{_historyScope:scope,_historyKind:"vod",contentId:"shared",_historySeriesMode:true,_historySeriesContentId:"season-b",name:"Restricted elsewhere",isLock:true}])
    HistoryAdd({contentId:"shared",_historySeriesMode:true,_historySeriesContentId:"season-a",name:"Partial"},"vod")
    check_value("Another protected season does not block exact public episode art",art,HistoryItems()[0].posterUrl)
    end if
    m.registry.data={}
    HistoryAdd({channelCode:"channel",name:"Live",posterUrl:art},"live",true)
    HistoryAdd({contentId:"movie",name:"Movie"},"vod")
    check_value("Progress is written by the actual storage entry",true,WriteVodWatchRecord({scope:scope,contentId:"movie",seriesId:"",position:45}))
    m.favoritesScope=scope : m.favoritesPersistenceSuspended=false
    check_value("Favorite is written by the actual storage entry",true,FavSave([{channelCode:"channel",name:"Live"}]))
    data=m.registry.data
    m.registry={data:data,Exists:RegistryExists,Read:RegistryRead,Write:RegistryWrite,Flush:RegistryFlush,Delete:RegistryDelete}
    check_value("Recovered history and progress reads agree with scoped storage",true,HistoryItems().Count()=2 and ReadVodWatchSnapshot().Count()=1)
    check_value("Settings diagnostic counts those durable collections exactly","Historial: 2 · Progreso: 1 · Favoritos: 1",BuildSettingsStoragePresentation(m.registry,scope))
    m.historyScope=foreign
    check_value("Different provider sees zero counts, not foreign local data","Historial: 0 · Progreso: 0 · Favoritos: 0",BuildSettingsStoragePresentation(m.registry,foreign))
    check_value("Different provider cannot read earlier history or progress",true,HistoryItems().Count()=0 and ReadVodWatchSnapshot().Count()=0)
    m.historyScope=scope
    check_value("Returning scope restores exact counts","Historial: 2 · Progreso: 1 · Favoritos: 1",BuildSettingsStoragePresentation(m.registry,scope))
end sub


sub FixtureOverlayFocus(value as Boolean)
    if value then m.focusCount++
end sub
function FixtureOverlaySame(other as Object) as Boolean
    return m.serial=other.serial
end function
function FixtureOverlayNode() as Object
    return m.owner
end function
function FixtureOverlayData() as Dynamic
    return m.value
end function
sub OverlayHistoryOpen()
    OnShowSettings({value:true,GetData:FixtureOverlayData})
end sub
sub OverlayHistoryClose(owner as Object)
    OnSettingsAction({value:"close",owner:owner,GetData:FixtureOverlayData,GetRoSGNode:FixtureOverlayNode})
end sub

sub CheckHistoryOverlay()
    a=m.historyScope
    b="v1:"+String(64,"b")
    m.NAV=[{id:"history"},{id:"search"}]
    m.navIdx=0
    m.gridIdx=0 : m.rowOffset=0 : m.region="grid"
    m.vodFilter="all" : m.vodDetailMode=""
    m.registry.data={historyScopedV1:FormatJson([{_historyKind:"live",_historyScope:a,channelCode:"one",name:"One"}])}
    m.rawItems=HistoryItems() : m.items=m.rawItems
    m.historyStorageViewSnapshot=FormatJson(m.rawItems)
    m.historyRenderScope=a : m.gridState="ready"
    m.scopeRenders=0 : m.scopeDetailCloses=0 : m.scopePlayerCloses=0
    m.player={visible:false}
    m.top={showSettings:false,deferLibraryActivation:false}
    m.homeScreen={visible:true,halt:false,focusCount:0,SetFocus:FixtureOverlayFocus}
    m.settingsScreen={serial:1,visible:false,focusCount:0,SetFocus:FixtureOverlayFocus,IsSameNode:FixtureOverlaySame}
    m.debugScreen={visible:false}
    m.homeResumePending=false
    OverlayHistoryOpen()
    check_value("Opening unchanged History keeps its rows and focus owner",true,m.settingsScreen.visible and m.settingsScreen.focusCount=1 and m.rawItems.Count()=1 and m.scopeRenders=0)
    if IncludeOverlaySnapshotCase()
        m.rawItems[0].posterUrl="https://fixture.invalid/ephemeral.png"
        OverlayHistoryClose(m.settingsScreen)
        check_value("Transient artwork does not look like a persisted history change",true,m.scopeRenders=0 and m.rawItems[0].posterUrl="https://fixture.invalid/ephemeral.png")
        OverlayHistoryOpen()
    end if
    m.registry.data.historyScopedV1="[]"
    check_value("Diagnostic independently reads actual empty scoped storage","Historial: 0 · Progreso: 0 · Favoritos: 0",BuildSettingsStoragePresentation(m.registry,a))
    OverlayHistoryClose({serial:2})
    check_value("Foreign overlay close cannot revalidate or change History",true,m.settingsScreen.visible and m.rawItems.Count()=1 and m.scopeRenders=0)
    OverlayHistoryClose(m.settingsScreen)
    check_value("Owned Settings return retires stale History rows",true,not m.settingsScreen.visible and m.rawItems.Count()=0 and m.items.Count()=0 and m.gridState="empty" and m.homeScreen.focusCount=Tern(IncludeOverlaySnapshotCase(),2,1))
    count=m.scopeRenders
    OverlayHistoryOpen()
    OverlayHistoryClose(m.settingsScreen)
    check_value("Repeated unchanged overlay return does not rebuild History",true,count=m.scopeRenders and m.homeScreen.focusCount=Tern(IncludeOverlaySnapshotCase(),3,2))
    if IncludeOverlaySnapshotCase() then check_value("Empty History returns focus region to its section",true,m.region="nav" and m.navCursor=m.navIdx)

    m.registry.data.historyScopedV1=FormatJson([{_historyKind:"live",_historyScope:a,channelCode:"one",name:"One"},{_historyKind:"live",_historyScope:b,channelCode:"two",name:"Two"}])
    m.rawItems=HistoryItems() : m.items=m.rawItems : m.gridState="ready"
    m.historyStorageViewSnapshot=FormatJson(m.rawItems)
    OverlayHistoryOpen()
    m.historyScope=b
    OverlayHistoryClose(m.settingsScreen)
    check_value("Scope change under Settings retires predecessor and reads only successor",true,m.historyRenderScope=b and m.items.Count()=1 and m.items[0].channelCode="two")
    if IncludeOverlaySnapshotCase()
        OverlayHistoryOpen()
        m.historyScope=a
        RefreshHistoryScope()
        check_value("Renewal under Settings first revokes predecessor rows",true,m.rawItems.Count()=0 and m.historyScopeNeedsReload=true)
        m.homeResumePending=true
        OverlayHistoryClose(m.settingsScreen)
        check_value("Returning after renewal reloads once and consumes deferred start",true,m.historyRenderScope=a and m.items.Count()=1 and m.items[0].channelCode="one" and not m.historyScopeNeedsReload and not m.homeResumePending and m.homeScreen.start=true)
    end if
    m.historyScope=a
    m.navIdx=1
    m.rawItems=[{channelCode:"untouched"}] : m.items=m.rawItems
    count=m.scopeRenders
    OverlayHistoryOpen()
    OverlayHistoryClose(m.settingsScreen)
    check_value("Non-History overlay return retains its own catalog rows",true,m.items.Count()=1 and m.items[0].channelCode="untouched" and m.scopeRenders=count)
end sub
