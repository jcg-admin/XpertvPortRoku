function EventNode() as Object
    return m.source
end function
function EventData() as Dynamic
    return m.data
end function
function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function Api_ParseOp(value as Dynamic) as Dynamic
    m.parses += 1
    return value
end function
function Tern(value as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if value then return yes
    return no
end function
function GetCatId(cat as Object) as Integer
    return cat.id
end function
sub SetGridError(scope as String, reason as String)
    m.error = scope + ":" + reason
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub MaybeEnterPending()
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
sub Deliver(id as Integer, payload as Dynamic, sender = "owned" as String)
    m.categories = [{id:id}]
    m.activeItemCacheKey = "vivo:" + id.ToStr()
    m.activeItemCacheContext = m.activeItemCacheKey
    m.itemTask = {id:"owned", IsSameNode:SameNode}
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    OnItemsResp({source:{id:sender, IsSameNode:SameNode}, data:payload, GetRoSGNode:EventNode, GetData:EventData})
end sub
function v4a21() as Dynamic
    return m.portalConfig
end function
function v4a21_activeKv() as String
    if m.portalConfig = invalid then return ""
    return m.portalConfig.kv
end function
function v4a25() as Dynamic
    return m.portalSession
end function
sub CheckProviderCache()
    m.portalConfig = {kv:"A"}
    m.portalSession = {portalCode:"provider",token:"transient-a"}
    m.itemCache = {}
    m.catCache = {}
    m.itemCacheOrder = []
    m.catCacheOrder = []
    m.liveCatalogCacheStamps = {}
    m.itemCacheOrder = RememberLiveCatalogCacheEntry(m.itemCache,m.itemCacheOrder,"vivo:1",[{id:101}],12,"items",100)
    m.catCacheOrder = RememberLiveCatalogCacheEntry(m.catCache,m.catCacheOrder,"vivo",[{id:1}],4,"categories",100)
    check_value("Provider A restores both cached categories and channels",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",101)[0].id=101 and ReadLiveCatalogCacheEntry(m.catCache,"vivo","categories",101)[0].id=1)
    m.portalSession.token = "transient-b"
    check_value("Session token renewal preserves same context cache",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",102)<>invalid)
    m.portalConfig.kv = "B"
    check_value("Same watch scope new config cannot reuse A channels",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",103)=invalid)
    check_value("Same watch scope new config cannot reuse A columns",true,ReadLiveCatalogCacheEntry(m.catCache,"vivo","categories",103)=invalid)
    check_value("A cache isn't deleted by B lookup",true,m.itemCache.Count()=1 and m.catCache.Count()=1)
    m.portalConfig.kv = "A"
    check_value("A restores its still valid snapshot on return",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",104)<>invalid)
    m.portalConfig = invalid
    check_value("Unavailable configuration cannot reuse retained data",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",104)=invalid)
    m.itemCacheOrder = RememberLiveCatalogCacheEntry(m.itemCache,m.itemCacheOrder,"vivo:2",[{id:202}],12,"items",104)
    check_value("Unavailable configuration can't add an unowned cache",true,m.itemCache["vivo:2"]=invalid)
    m.portalConfig = {kv:"B"}
    m.itemCacheOrder = RememberLiveCatalogCacheEntry(m.itemCache,m.itemCacheOrder,"vivo:1",[{id:201}],12,"items",105)
    check_value("B replaces the category slot with fresh owned data",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",106)[0].id=201 and m.itemCache.Count()=1)
    m.portalConfig.kv = "A"
    check_value("Returning to A can't accept a fresh B response",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",107)=invalid)
    m.portalConfig.kv = "B"
    m.liveCatalogCacheStamps["items:vivo:1"].Delete("catalogContext")
    check_value("Legacy unbound cache stamp requires fresh data",true,ReadLiveCatalogCacheEntry(m.itemCache,"vivo:1","items",108)=invalid)
    check_value("Context identity excludes tokens",true,Instr(1,FormatJson(m.liveCatalogCacheStamps),"transient-")=0)
end sub
sub Main()
    m.portalConfig = {kv:"fixture-config"}
    m.failures = 0
    m.parses = 0
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.catIdx = 0
    m.itemCache = {}
    for id = 1 to 13
        Deliver(id, {channelList:[{id:id}]})
    end for
    check_value("Thirteen owned categories obey twelve-entry bound", 12, m.itemCache.Count())
    check_value("Oldest removed, newest displayed and cached", true, m.itemCache["vivo:1"] = invalid and m.itemCache["vivo:13"][0].id = 13 and m.items[0].id = 13)
    Deliver(2, {channelList:[{id:200}]})
    Deliver(14, {channelList:[{id:14}]})
    check_value("Replacement retains active data and FIFO removes next old entry", true, m.itemCache["vivo:2"][0].id = 200 and m.itemCache["vivo:3"] = invalid and m.itemCache.Count() = 12)
    Deliver(15, {channelList:[{id:15}]}, "retired")
    check_value("Retired response cannot evict valid cache", true, m.itemCache["vivo:15"] = invalid and m.items[0].id = 14)
    m.categories = [{id:16}]
    m.activeItemCacheKey = "vivo:15"
    m.activeItemCacheContext = "vivo:15"
    m.itemTask = {id:"owned", IsSameNode:SameNode}
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
    before = m.parses
    OnItemsResp({source:{id:"owned", IsSameNode:SameNode}, data:{channelList:[{id:15}]}, GetRoSGNode:EventNode, GetData:EventData})
    check_value("Matching node outside current category is ignored", true, m.parses = before and m.itemCache["vivo:15"] = invalid and m.items[0].id = 14)
    Deliver(16, {channelList:[false]})
    check_value("Malformed result retains previous visible valid data", true, m.items[0].id <> 16 and m.itemCache["vivo:16"] = invalid)
    m.itemCache = {}
    Deliver(17, {channelList:[{id:17}]})
    check_value("External account clear never resurrects stale cache", true, m.itemCache.Count() = 1 and m.itemCache["vivo:17"][0].id = 17)
    Deliver(18,{channelList:[{id:18,channelCode:"channel-live",name:"Canal visible",posterUrl:"https://fixture.invalid/live.png",url:"https://fixture.invalid/private.m3u8",license:{token:"private-marker"},restricted:"1"}]})
    retained = m.itemCache["vivo:18"]
    check_value("Live retention excludes playback and license payloads",true,Instr(1,FormatJson(retained),"private-marker")=0 and Instr(1,FormatJson(retained),"private.m3u8")=0)
    check_value("Live retention preserves tune identity, restrictions and public artwork", true, retained[0].channelCode="channel-live" and retained[0].restricted="1" and retained[0].posterUrl="https://fixture.invalid/live.png" and m.items[0].url<>invalid)
    if IncludeProviderCache() then CheckProviderCache()
    print "FAILURES="; m.failures.ToStr()
end sub
