function FixtureSamePlayer(other as Object) as Boolean
    return m.id = other.id
end function
function FixtureMenuData() as Dynamic
    return m.action
end function
function FixtureMenuInfo() as Dynamic
    return m.info
end function
function FixtureMenuSender() as Dynamic
    return m.sender
end function
function FixtureMenuEvent(sender as Dynamic, action as String, generation as Dynamic) as Object
    info = {}
    if generation <> invalid then info.menuActionGeneration = generation
    if sender <> invalid and sender.menuActionOwnerEpoch <> invalid then info.menuActionOwnerEpoch = sender.menuActionOwnerEpoch
    return {sender:sender,action:action,info:info,GetRoSGNode:FixtureMenuSender,GetData:FixtureMenuData,GetInfo:FixtureMenuInfo}
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function Tern(condition as Boolean, first as Dynamic, second as Dynamic) as Dynamic
    if condition then return first
    return second
end function
function IsLiveSection(section as String) as Boolean
    return section = "vivo"
end function
sub OpenFullLivePanel(expanded as Boolean)
    m.guides++
end sub
function ToggleFavItem(row as Object, allowCategoryFallback=true as Boolean) as Dynamic
    if m.useRealFavorite=true then return FixtureRealFavorite(row,allowCategoryFallback)
    m.favorites++
    m.favoriteCode = row.channelCode
    m.favoriteColumn = row._favColumnId
    m.favoriteCategory = row._favCategoryName
    return true
end function
sub ShowFavToast(message as String)
end sub
sub ExitLiveFullscreen()
    m.exits++
    m.liveFullscreen = false
end sub
sub ClosePlayer()
    m.closes++
    m.player.visible = false
end sub
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ArrangeMenuOwner(live as Boolean)
    m.player = {id:"current",visible:true,menuActionGeneration:8,menuActionOwnerEpoch:3,requestGeneration:10,channelCode:"channel-a",IsSameNode:FixtureSamePlayer}
    m.NAV = [{id:Tern(live,"vivo","vod")}]
    m.navIdx = 0
    m.liveFullscreen = live
    m.gridIdx = 0
    m.items = [{id:"id-a",channelCode:"channel-a",name:"Fixture A"},{id:"id-b",channelCode:"channel-b",name:"Fixture B"}]
    m.catIdx = 0
    m.categories = [{name:"Fixture"}]
    m.favoritesPersistenceSuspended = false
    m.closes=0 : m.exits=0 : m.guides=0 : m.favorites=0 : m.favoriteCode="" : m.favoriteColumn=invalid : m.favoriteCategory=invalid
    m.recoveryGeneration=10
    m.useRealFavorite=false
    m.scope="v1:"+String(64,"a")
    m.catalogContext="fixture-provider"
    item=m.items[0]
    owner={item:item,identity:item.id,channelCode:item.channelCode,scope:m.scope,catalogContext:m.catalogContext,generation:10,protected:false,columnId:7,categoryName:"Fixture",favoriteColumnVerified:true}
    m.livePreviewOwner={ticket:owner,retired:false,ReadLivePreview:ReadLivePreview,ResolvePreviewRow:ResolvePreviewRow,ConfigureLivePreview:ConfigureLivePreview,CallFunc:FixtureLiveOwnerCall,lastGeneration:10}

end sub
function CurrentWatchScope() as Dynamic
    return m.scope
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.catalogContext
end function
function FixtureLiveOwnerCall(method as String, rows=invalid as Dynamic, code=invalid as Dynamic, generation=invalid as Dynamic, scope=invalid as Dynamic, context=invalid as Dynamic) as Dynamic
    if method = "ReadLivePreview" then return m.ReadLivePreview()
    if method = "ConfigureLivePreview" then return m.ConfigureLivePreview(rows)
    if method = "ResolvePreviewRow" then return m.ResolvePreviewRow(rows,code,generation,scope,context)
    return invalid
end function
sub Main()
    m.failures=0
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Current VOD exit closes its owner",1,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Current Live exit retains Live navigation",true,m.exits=1 and m.closes=0)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",7))
    check_value("Delayed VOD exit cannot close successor",0,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",7))
    check_value("Delayed Live exit cannot leave successor fullscreen",0,m.exits)
    ArrangeMenuOwner(false)
    foreign = {id:"foreign",visible:true,menuActionGeneration:8,IsSameNode:FixtureSamePlayer}
    OnPlayerMenuAction(FixtureMenuEvent(foreign,"exitPlayer",8))
    check_value("Foreign node cannot close current owner",0,m.closes)
    OnPlayerMenuAction(FixtureMenuEvent(invalid,"exitPlayer",8))
    check_value("Missing sender cannot close current owner",0,m.closes)
    ArrangeMenuOwner(false)
    m.player.visible=false
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",8))
    check_value("Hidden owner cannot process exit",0,m.closes)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer",invalid))
    check_value("Missing generation cannot close current owner",0,m.closes)
    ArrangeMenuOwner(false)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"exitPlayer","8"))
    check_value("Malformed generation cannot close current owner",0,m.closes)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"openGuide",8))
    check_value("Current Live guide still opens",1,m.guides)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"openGuide",7))
    check_value("Delayed guide cannot modify successor",0,m.guides)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Current favorite action still works",1,m.favorites)
    ArrangeMenuOwner(true)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",7))
    check_value("Delayed favorite action cannot mutate successor",0,m.favorites)
    ArrangeMenuOwner(true)
    m.favoritesPersistenceSuspended=true
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Existing persistence guard still rejects mutation",0,m.favorites)
    if IncludeHomeOwnerCases() then CheckHomeOwnerCases()
    if IncludeMissingOwnerCases() then CheckMissingOwnerCases()
    if IncludeMetadataCases() then CheckDirectMetadata()
    if IncludeMatchedMetadataCases() then CheckMatchedDirectMetadata()
    print "FAILURES=";m.failures
end sub

sub CheckHomeOwnerCases()
    ArrangeMenuOwner(true)
    captured=FixtureMenuEvent(m.player,"toggleFav",8)
    m.player.menuActionOwnerEpoch=4
    m.gridIdx=1 : m.player.requestGeneration=11 : m.player.channelCode="channel-b"
    OnPlayerMenuAction(captured)
    check_value("Home selection retires old favorite before player generation changes",true,m.favorites=0 and m.favoriteCode="")
    ArrangeMenuOwner(true)
    captured=FixtureMenuEvent(m.player,"exitPlayer",8)
    m.player.menuActionOwnerEpoch=4
    m.gridIdx=1
    OnPlayerMenuAction(captured)
    check_value("Home selection retires old exit before renderer restart",0,m.exits)
    ArrangeMenuOwner(true)
    m.gridIdx=1
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Favorite follows the resolved playing owner rather than grid focus","channel-a",m.favoriteCode)
    ArrangeMenuOwner(true)
    m.player.requestGeneration=11
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Unacknowledged Live owner cannot save a favorite",0,m.favorites)
    ArrangeMenuOwner(true)
    m.items.Push({id:"id-a",channelCode:"channel-a",name:"Duplicate"})
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Ambiguous owner identity cannot save a favorite",0,m.favorites)
    ArrangeMenuOwner(true)
    m.livePreviewOwner.ticket.protected=true
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Protected playing owner cannot save a favorite",0,m.favorites)
    ArrangeMenuOwner(true)
    captured=FixtureMenuEvent(m.player,"exitPlayer",8)
    captured.info.Delete("menuActionOwnerEpoch")
    OnPlayerMenuAction(captured)
    check_value("Missing Home owner epoch cannot exit",0,m.exits)
end sub

sub ArrangeDirectMissing(section as String)
    ArrangeMenuOwner(true)
    m.NAV[0].id=section
    m.livePreviewOwner.ticket.directSelection=true
    if section="history"
        m.items=[m.items[1]]
    else
        m.items=[]
    end if
end sub

sub CheckMissingOwnerCases()
    ArrangeDirectMissing("history")
    check_value("Direct History retains the verified owner despite absent row",true,CanFavoriteLivePreview() and ResolveLivePreviewSelection().state="missing")
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct History favorites the owner with its column metadata",true,m.favorites=1 and m.favoriteCode="channel-a" and m.favoriteColumn=7 and m.favoriteCategory="Fixture" and m.livePreviewOwner.ticket.item._favColumnId=invalid and m.items[0].channelCode="channel-b")
    ArrangeDirectMissing("search")
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct Search favorites the owner despite empty results",true,m.favorites=1 and m.favoriteCode="channel-a" and m.favoriteColumn=7 and m.favoriteCategory="Fixture")
    ArrangeDirectMissing("history")
    m.scope="v1:"+String(64,"b")
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct missing owner from another scope cannot save",0,m.favorites)
    ArrangeDirectMissing("search")
    m.catalogContext="next-provider"
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct missing owner from another context cannot save",0,m.favorites)
    ArrangeDirectMissing("history")
    m.recoveryGeneration=11
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct missing owner from another generation cannot save",0,m.favorites)
    ArrangeDirectMissing("search")
    m.livePreviewOwner.ticket.protected=true
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct missing protected owner cannot save",0,m.favorites)
    ArrangeDirectMissing("history")
    m.items.Push({id:"different",channelCode:"channel-a",name:"Ambiguous"})
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct contradictory identity cannot be treated as missing",0,m.favorites)
    ArrangeDirectMissing("history")
    m.livePreviewOwner.ticket.directSelection=false
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Non-direct missing owner does not gain menu authorization",0,m.favorites)
end sub

function GetCatId(category as Object) as Integer
    return category.id
end function
function IsFavCat(category as Object) as Boolean
    return false
end function
function IsValidStr(value as Dynamic) as Boolean
    return value<>invalid and Type(value)="String" and value<>""
end function
function LivePinCategoryIdentity() as String
    return "fixture"
end function
sub RecoveryCancel()
    m.recoveryGeneration++
end sub
function LiveChannelPinGrantMatches(item as Object) as Boolean
    return false
end function
function FirstImageUrl(item as Object) as String
    return ""
end function
function IsChannelFav(item as Object) as Boolean
    return false
end function
function LiveStableId(item as Object) as String
    return item.id
end function
function LiveProviderId() as String
    return "fixture-provider"
end function
sub RecoveryWatch(kind as String,seconds as Integer)
end sub
sub HistoryAdd(item as Object,kind as String)
    m.historyRecord=ProjectHistoryDescriptor(item,kind,m.scope)
end sub
function FavSave(candidate as Object,removedCode=invalid as Dynamic) as Boolean
    m.savedRows=candidate
    return true
end function
sub RefreshFavCategoryLabel()
end sub
sub ArrangeDirectMetadata(section as String,historical as Dynamic,favorite as Dynamic,label as Dynamic)
    ArrangeMenuOwner(true)
    m.NAV[0].id=section
    m.categories=[] : m.catIdx=0 : m.region="grid"
    row={id:"id-a",channelCode:"channel-a",name:"Fixture A",_historyKind:"live"}
    if historical<>invalid then row._historyColumnId=historical
    if favorite<>invalid then row._favColumnId=favorite
    if label<>invalid then row._favCategoryName=label
    m.items=[row]
    m.originalRow=row : m.historyRecord=invalid
    m.recoveryInternal=false
    m.content={visible:true} : m.rail={visible:true}
    m.liveChannelPinGrant=invalid
    m.favoritesScope=m.scope
    m.favList=[] : m.favs={} : m.savedRows=[]
    m.useRealFavorite=true
    PlayLiveItem(0,true)
    m.items=[{id:"id-b",channelCode:"channel-b",name:"Other"}]
end sub
sub CheckDirectMetadata()
    ArrangeDirectMetadata("history",19,invalid,"Historical category")
    owner=LivePreviewSnapshot()
    check_value("Playback route default differs from owned historical metadata",true,owner.columnId=76182 and owner.item._historyColumnId=19 and m.player.columnId=76182)
    check_value("Direct historical snapshot retains column without mutating source row",true,m.originalRow._historyColumnId=19 and m.historyRecord._historyColumnId=19 and m.pendingLiveSave.historyItem._historyColumnId=19)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct favorite preserves owned historical column and category",true,m.savedRows.Count()=1 and m.savedRows[0]._favColumnId=19 and m.savedRows[0]._favCategoryName="Historical category" and m.savedRows[0].channelCode="channel-a")
    ArrangeDirectMetadata("history",19,7,"Favorite category")
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct favorite explicit favorite metadata precedes history",true,m.savedRows.Count()=1 and m.savedRows[0]._favColumnId=7 and m.savedRows[0]._favCategoryName="Favorite category")
    ArrangeDirectMetadata("search",invalid,invalid,invalid)
    check_value("Direct unknown history keeps absence in source and pending snapshot",true,m.originalRow._historyColumnId=invalid and m.historyRecord._historyColumnId=invalid and m.pendingLiveSave.historyItem._historyColumnId=invalid)
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Direct favorite without proven category never persists playback default",true,m.savedRows.Count()=1 and m.savedRows[0]._favColumnId=invalid and m.savedRows[0]._favCategoryName=invalid)
    ArrangeDirectMetadata("history",21,"malformed","Historical category")
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Invalid favorite column cannot override verified historical column",true,m.savedRows.Count()=1 and m.savedRows[0]._favColumnId=21 and m.savedRows[0]._favCategoryName="Historical category")
end sub

sub CheckMatchedDirectMetadata()
    for each section in ["history","search"]
        ArrangeDirectMetadata(section,invalid,invalid,invalid)
        m.items=[m.originalRow]
        OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
        check_value("Matched direct "+section+" without origin does not persist playback fallback",true,m.savedRows.Count()=1 and m.savedRows[0].channelCode="channel-a" and m.savedRows[0]._favColumnId=invalid and m.savedRows[0]._favCategoryName=invalid)
    end for
    ArrangeDirectMetadata("vivo",invalid,invalid,invalid)
    m.items=[m.originalRow]
    OnPlayerMenuAction(FixtureMenuEvent(m.player,"toggleFav",8))
    check_value("Matched regular Live keeps the existing category fallback",true,m.savedRows.Count()=1 and m.savedRows[0].channelCode="channel-a" and m.savedRows[0]._favColumnId=76182 and m.savedRows[0]._favCategoryName="TV en vivo")
end sub
