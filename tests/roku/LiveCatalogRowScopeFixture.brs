function CurrentWatchScope() as Dynamic
    return m.scope
end function
function SameNode(other as Object) as Boolean
    return m.id=other.id
end function
function EventNode() as Object
    return m.sender
end function
function EventData() as Dynamic
    return m.data
end function
function Api_ParseOp(data as Dynamic,status=invalid as Dynamic) as Dynamic
    m.parses++
    return data
end function
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
function InjectFavCategory(rows as Object) as Object
    return rows
end function
function IsFavCat(row as Object) as Boolean
    return false
end function
function GetCatId(row as Object) as Integer
    return row.id
end function
sub SetGridError(op as String,reason as String)
    m.error=op+":"+reason
    m.gridState="error"
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RefreshFavCategoryLabel()
end sub
sub BeginLiveStartup()
end sub
sub LoadItemsForCurrentCategory()
    m.reloads++
end sub
sub MaybeEnterPending()
    m.ownedFocus++
end sub
sub FullCategoryLoaded()
end sub
sub ContinueLiveStartup()
end sub
sub ContinueLiveResume()
end sub
function TryNextStartupCategory() as Boolean
    return false
end function
sub RenderFullLivePanel()
end sub
sub ArmColumns()
    m.catTask={id:"owned",IsSameNode:SameNode}
    m.error=""
    m.reloads=0
    m.gridState="loading"
end sub
sub ArmItems()
    m.itemTask={id:"owned",IsSameNode:SameNode}
    m.activeItemCatalogContext = "fixture"
    m.error=""
    m.ownedFocus=0
    m.activeItemCacheKey="vivo:1"
    m.activeItemCacheContext=invalid
    m.gridState="loading"
end sub
function FixtureEvent(payload as Object,id="owned" as String) as Object
    return {sender:{id:id,IsSameNode:SameNode},data:payload,GetRoSGNode:EventNode,GetData:EventData}
end function
sub Main()
    m.failures=0
    a="v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    b="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    m.scope=a
    m.NAV=[{id:"vivo"}] : m.navIdx=0 : m.catIdx=0 : m.savedLiveCatIdx=0
    m.startupActive=false : m.fullPanelWaiting=false : m.favList=[] : m.parses=0
    m.categories=[{id:99}] : m.items=[{id:"old"}]
    m.catCache={} : m.itemCache={} : m.catCacheOrder=[] : m.itemCacheOrder=[]
    plain={id:1,name:"General"}
    own={id:2,name:"Owned",_historyScope:a}
    foreign={id:3,name:"Foreign",_historyScope:b}
    conflicting={id:4,name:"Wrong",_historyScope:a,_homeContinueScope:b}
    malformed={id:5,name:"Malformed",_homeContinueScope:{scope:a}}
    ArmColumns()
    OnCategoriesResp(FixtureEvent({childColumnList:[plain,own,foreign,conflicting,malformed]}))
    check_value("Live categories preserve real current and markerless rows",true,m.categories.Count()=2 and m.categories[0].id=1 and m.categories[1].id=2 and m.reloads=1)
    check_value("Cache never stages foreign category descriptors",true,m.catCache.vivo<>invalid and m.catCache.vivo.Count()=2)
    prior=FormatJson(m.catCache.vivo)
    ArmColumns()
    OnCategoriesResp(FixtureEvent({childColumnList:[foreign,conflicting,malformed]}))
    check_value("All foreign categories preserve prior view and report invalid list",true,m.error="columns:invalid_list" and m.categories.Count()=2 and m.reloads=0 and FormatJson(m.catCache.vivo)=prior)
    ArmColumns()
    OnCategoriesResp(FixtureEvent({childColumnList:[foreign],list:[plain]}))
    check_value("Invalid scope alias falls back to legitimate category list",true,m.categories.Count()=1 and m.categories[0].id=1 and m.error="")
    markerless={id:"plain",channelCode:"plain",name:"Channel"}
    current={id:"owned",channelCode:"owned",name:"Owned",_historyScope:a,restricted:"1"}
    other={id:"foreign",channelCode:"foreign",name:"Foreign",_historyScope:b}
    contradictory={id:"conflict",channelCode:"conflict",_historyScope:a,_homeContinueScope:b}
    ArmItems()
    OnItemsResp(FixtureEvent({channelList:[markerless,current,other,contradictory]}))
    check_value("Live channels preserve markerless and scoped restricted row policy",true,m.items.Count()=2 and m.items[0].id="plain" and m.items[1].id="owned" and m.items[1].restricted="1")
    check_value("Only admitted channel descriptors are cacheable",true,m.itemCache["vivo:1"]<>invalid and m.itemCache["vivo:1"].Count()=2)
    old=FormatJson(m.itemCache["vivo:1"])
    ArmItems()
    OnItemsResp(FixtureEvent({channelList:[other,contradictory]}))
    check_value("All foreign channel list keeps previous rows cache and focus",true,m.error="channelList:invalid_list" and m.items.Count()=2 and m.ownedFocus=0 and FormatJson(m.itemCache["vivo:1"])=old)
    ArmItems()
    OnItemsResp(FixtureEvent({channelList:[other],liveList:[markerless]}))
    check_value("Foreign channel alias can fall back to markerless list",true,m.items.Count()=1 and m.items[0].id="plain" and m.error="")
    m.scope=invalid
    ArmItems()
    beforeParses=m.parses
    OnItemsResp(FixtureEvent({channelList:[other]},"retired"))
    check_value("Retired owner cannot parse or change channel rows",true,m.parses=beforeParses and m.items.Count()=1)
    OnItemsResp(FixtureEvent({channelList:[markerless,current]}))
    check_value("No local identity required for markerless Live provider rows",true,m.items.Count()=1 and m.items[0].id="plain" and m.error="")
    print "FAILURES=";m.failures
end sub
