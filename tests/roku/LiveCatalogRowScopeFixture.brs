function v4a21() as Dynamic
    return {}
end function
function v4a21_activeKv() as String
    return m.catalogVersion
end function
function v4a25() as Dynamic
    return {portalCode:"provider"}
end function
function Api_LicenseGone(value as Dynamic) as Boolean
    m.licenseChecks++
    return false
end function
sub DetachColumn(field as String)
    m.detached++
end sub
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
    m.catTask={id:"owned",IsSameNode:SameNode,UnobserveField:DetachColumn,detached:0,control:"RUN"}
    m.activeColumnCatalogContext=CurrentPortalCatalogContext()
    m.error=""
    m.reloads=0
    m.gridState="loading"
end sub
sub ArmItems()
    m.itemTask={id:"owned",IsSameNode:SameNode}
    m.activeItemCatalogContext = CurrentPortalCatalogContext()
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
    m.catalogVersion="config-a"
    m.licenseChecks=0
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
    if IncludeMixedAdmission()
        m.scope=a
        ArmColumns()
        OnCategoriesResp(FixtureEvent({childColumnList:[plain,own]}))
        categorySnapshot=FormatJson(m.catCache.vivo)
        ArmColumns()
        OnCategoriesResp(FixtureEvent({childColumnList:[plain,17,foreign]}))
        check_value("Mixed categories publish only valid siblings and report partial state",true,m.categories.Count()=1 and m.categories[0].id=1 and m.reloads=1 and m.liveColumnsPartial=true)
        check_value("Partial categories preserve last complete cache",true,FormatJson(m.catCache.vivo)=categorySnapshot)
        ArmColumns()
        beforeParses=m.parses
        OnCategoriesResp(FixtureEvent({childColumnList:[own]}, "retired"))
        check_value("Retired columns owner cannot replace partial admission",true,m.parses=beforeParses and m.liveColumnsPartial=true and m.categories.Count()=1)
        OnCategoriesResp(FixtureEvent({childColumnList:[false],list:[own]}))
        check_value("Fully invalid primary permits complete secondary category alias",true,m.categories.Count()=1 and m.categories[0].id=2 and m.liveColumnsPartial=false and m.error="")
        ArmItems()
        OnItemsResp(FixtureEvent({channelList:[markerless,current]}))
        channelSnapshot=FormatJson(m.itemCache["vivo:1"])
        ArmItems()
        OnItemsResp(FixtureEvent({channelList:[markerless,17,other]}))
        check_value("Mixed channels present only admitted siblings with partial status",true,m.items.Count()=1 and m.items[0].id="plain" and m.gridState="ready" and m.liveItemsPartial=true)
        check_value("Partial channels preserve last complete cache",true,FormatJson(m.itemCache["vivo:1"])=channelSnapshot)
        ArmItems()
        beforeParses=m.parses
        OnItemsResp(FixtureEvent({channelList:[current]}, "retired"))
        check_value("Retired channel owner cannot replace partial admission",true,m.parses=beforeParses and m.liveItemsPartial=true and m.items.Count()=1)
        OnItemsResp(FixtureEvent({channelList:[false],liveList:[current]}))
        check_value("Valid secondary channel alias ends partial state without scope leakage",true,m.items.Count()=1 and m.items[0].id="owned" and m.liveItemsPartial=false and m.error="")
        ArmItems()
        OnItemsResp(FixtureEvent({channelList:[],liveList:[false]}))
        check_value("Explicit empty channel alias remains complete and cacheable",true,m.items.Count()=0 and m.liveItemsPartial=false and m.itemCache["vivo:1"].Count()=0 and m.error="")
        ArmItems()
        OnItemsResp(FixtureEvent({channelList:[markerless,17],liveList:[current]}))
        check_value("Complete nonempty alternative retains historical alias priority",true,m.items.Count()=1 and m.items[0].id="owned" and m.liveItemsPartial=false)
        ArmItems()
        m.itemCache={}
        OnItemsResp(FixtureEvent({channelList:[markerless,17],liveList:[]}))
        check_value("Empty alternative cannot erase admitted partial channels",true,m.items.Count()=1 and m.items[0].id="plain" and m.liveItemsPartial=true and m.itemCache["vivo:1"]=invalid)
    end if
    if IncludeColumnProvider()
        for each outcome in ["response","error"]
            m.catalogVersion="config-a"
            ArmColumns()
            owner=m.catTask
            m.catalogVersion="config-b"
            m.categories=[plain] : m.items=[markerless]
            before=m.parses : checks=m.licenseChecks
            if outcome="response"
                OnCategoriesResp(FixtureEvent({childColumnList:[own]}))
            else
                OnCategoriesError({sender:owner,data:"http_503",GetRoSGNode:EventNode,GetData:EventData})
            end if
            check_value("Retired technical columns "+outcome+" never parses or renews",true,m.parses=before and m.licenseChecks=checks and m.reloads=0)
            check_value("Retired technical columns "+outcome+" releases owner into retryable view",true,m.catTask=invalid and owner.detached=2 and m.categories.Count()=0 and m.items.Count()=0 and m.gridState="error")
        end for
        ArmColumns()
        owner=m.catTask
        OnCategoriesResp(FixtureEvent({childColumnList:[plain]},"stale"))
        check_value("Retired node does not consume new provider owner",true,m.catTask.IsSameNode(owner))
        OnCategoriesResp(FixtureEvent({childColumnList:[plain]}))
        check_value("Current provider terminal installs categories once",true,m.catTask=invalid and owner.detached=2 and m.categories.Count()=1 and m.reloads=1)
    end if
    print "FAILURES=";m.failures
end sub
