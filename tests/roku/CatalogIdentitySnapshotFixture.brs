function CurrentWatchScope() as Dynamic
    m.scopeReads++
    if m.scopeReads=1 then return m.firstScope
    return m.nextScope
end function
function CurrentPortalCatalogContext() as Dynamic
    m.contextReads++
    if m.contextReads=1 then return m.firstContext
    return m.nextContext
end function
function IsVodSection(id as String) as Boolean
    return id="vod"
end function
function IsHomeShelf(name as String) as Boolean
    return false
end function
sub PrepareIdentity(firstScope as Dynamic,nextScope as Dynamic,firstContext as String,nextContext as String)
    m.scopeReads=0 : m.contextReads=0
    m.firstScope=firstScope : m.nextScope=nextScope
    m.firstContext=firstContext : m.nextContext=nextContext
    m.NAV=[{id:"vod",vodCol:76177}] : m.navIdx=0
    m.categories=[{tag:"Drama"}] : m.catIdx=0 : m.seriesMode=false
end sub
sub Main()
    m.failures=0
    a="v1:"+String(64,"a") : b="v1:"+String(64,"b")
    PrepareIdentity(invalid,a,"provider-a","provider-a")
    ticket=CurrentVodPageIdentity(1)
    check_value("Scope establishment cannot combine direct ticket with scoped cache",true,ticket.scope=invalid and ticket.cacheKey=invalid and m.scopeReads=1 and m.contextReads=1)
    PrepareIdentity(a,b,"provider-a","provider-a")
    ticket=CurrentVodPageIdentity(1)
    check_value("One scope reading supplies ticket and cache key",true,ticket.scope=a and ticket.cacheKey=FormatJson([a,"provider-a","vod",76177,"Drama"]) and m.scopeReads=1 and m.contextReads=1)
    check_value("Later scope change still rejects the earlier coherent ticket",false,VodPageIdentityMatches(ticket,1))
    PrepareIdentity(a,a,"provider-a","provider-b")
    ticket=CurrentVodPageIdentity(1)
    check_value("One provider reading supplies ticket and cache key",true,ticket.catalogContext="provider-a" and ticket.cacheKey=FormatJson([a,"provider-a","vod",76177,"Drama"]) and m.scopeReads=1 and m.contextReads=1)
    check_value("Later provider change still rejects the earlier coherent ticket",false,VodPageIdentityMatches(ticket,1))
    PrepareIdentity(a,a,"provider-a","provider-a")
    check_value("Ordinary cache key preserves exact legacy format",FormatJson([a,"provider-a","vod",76177,"Drama"]),CurrentVodPageCacheKey())
    PrepareIdentity(invalid,invalid,"provider-a","provider-a")
    check_value("Direct access still does not create a persisted cache key",invalid,CurrentVodPageCacheKey())
    print "FAILURES=";m.failures
end sub
