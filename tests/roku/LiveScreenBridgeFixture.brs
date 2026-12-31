function FixtureCall(name as String, a = invalid as Dynamic, b = invalid as Dynamic, c = invalid as Dynamic, d = invalid as Dynamic, e = invalid as Dynamic, f = invalid as Dynamic, g = invalid as Dynamic) as Dynamic
    if name = "ConfigureLivePreview" then return m.ConfigureLivePreview(a)
    if name = "RetireLivePreview" then return m.RetireLivePreview()
    if name = "ReadLivePreview" then return m.ReadLivePreview()
    if name = "ResolvePreviewRow" then return m.ResolvePreviewRow(a,b,c,d,e)
    if name = "ResolvePreviewReturn" then return m.ResolvePreviewReturn(a,b,c,d,e,f,g)
    return invalid
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.provider
end function
function CurrentWatchScope() as Dynamic
    return m.scope
end function
function LivePinCategoryIdentity() as String
    return m.categoryKey
end function
sub EnsureLiveChannelVisible()
    m.scrolled++
end sub
sub PrepareHomeLive()
    m.livePreviewOwner={lastGeneration:0,retired:false,ticket:invalid,CallFunc:FixtureCall,ConfigureLivePreview:ConfigureLivePreview,RetireLivePreview:RetireLivePreview,ReadLivePreview:ReadLivePreview,ResolvePreviewRow:ResolvePreviewRow,ResolvePreviewReturn:ResolvePreviewReturn,PreviewIdentity:PreviewIdentity,ProjectPreviewItem:ProjectPreviewItem,PreviewScopeAllowed:PreviewScopeAllowed}
    m.provider="provider" : m.scope=invalid : m.categoryKey="5|"
    m.NAV=[{id:"vivo"}] : m.navIdx=0 : m.region="preview"
    m.gridIdx=0 : m.scrolled=0
    m.items=[{id:"other",channelCode:"other"},{id:"channel-id",channelCode:"code"}]
    m.player={channelCode:"code",requestGeneration:7}
end sub
sub Main()
    m.failures=0
    PrepareHomeLive()
    check_value("Home configures its permanent channel owner",true,PublishLivePreviewOwner(FixtureLiveTicket()))
    owner=m.livePreviewOwner
    snapshot=LivePreviewSnapshot()
    snapshot.item.channelCode="foreign change"
    check_value("Home only receives a detached snapshot",true,LivePreviewSnapshot().item.channelCode="code")
    check_value("Home resolves focused playback through node",true,ResolveLivePreviewSelection().index=1)
    m.region="grid"
    RestoreLivePreviewReturn()
    check_value("Return applies exact row and focus once",true,m.region="preview" and m.gridIdx=1 and m.scrolled=1)
    m.region="grid" : m.gridIdx=0 : m.categoryKey="different"
    RestoreLivePreviewReturn()
    check_value("Different category cannot alter current focus",true,m.region="grid" and m.gridIdx=0 and m.scrolled=1)
    m.categoryKey="5|" : m.provider="new-provider"
    check_value("Provider replacement retires navigation eligibility","stale",ResolveLivePreviewSelection().state)
    m.provider="provider"
    m.items.Push({id:"channel-id",channelCode:"code"})
    check_value("Duplicate row cannot be selected by Home","ambiguous",ResolveLivePreviewSelection().state)
    m.items.Pop()
    staleTicket=FixtureLiveTicket() : staleTicket.generation=6
    check_value("Older ticket cannot displace active owner",false,PublishLivePreviewOwner(staleTicket))
    nextTicket=FixtureLiveTicket() : nextTicket.generation=8
    check_value("Same owner admits the successor generation",true,PublishLivePreviewOwner(nextTicket) and owner.lastGeneration=8)
    check_value("Prior renderer generation cannot navigate successor","stale",ResolveLivePreviewSelection().state)
    m.player.requestGeneration=8
    check_value("New renderer generation is admitted",true,LivePreviewSnapshot().generation=8 and ResolveLivePreviewSelection().state="matched")
    check_value("Closing Home retires ticket but retains static component",true,RetireLivePreviewOwner() and m.livePreviewOwner<>invalid and LivePreviewSnapshot()=invalid)
    print "FAILURES=";m.failures
end sub
