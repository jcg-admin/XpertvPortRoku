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
    return id="vod" or id="home"
end function
function IsHomeShelf(name as String) as Boolean
    return m.localShelf=true
end function
sub PrepareIdentity(firstScope as Dynamic,nextScope as Dynamic,firstContext as String,nextContext as String)
    m.localShelf=false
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
    if IncludeGuardCases() then CheckRejectedIdentityGuards()
    if IncludeIntegerCases() then CheckOwnedPageIntegerTypes()
    print "FAILURES=";m.failures
end sub

sub CheckRejectedIdentityGuards()
    for each cause in ["page-type","page-value","nav-missing","categories-missing","nav-index","category-index","section","series","local","technical","tag"]
        PrepareIdentity(invalid,invalid,"provider-a","provider-a")
        ticket=CurrentVodPageIdentity(1)
        page=1
        expected="identity_"+cause
        if cause="page-type" then page="1"
        if cause="page-value" then page=0
        if cause="nav-missing" then m.NAV=invalid
        if cause="categories-missing" then m.categories=invalid
        if cause="nav-index" then m.navIdx=1
        if cause="category-index" then m.catIdx=1
        if cause="section" then m.NAV[0].id="search"
        if cause="series" then m.seriesMode=true
        if cause="local" then m.NAV[0].id="home" : m.localShelf=true
        if cause="technical" then m.nextContext=invalid
        if cause="tag" then m.categories[0].tag=invalid
        reason={}
        admitted=VodPageIdentityMatches(ticket,page,reason)
        check_value("View identity guard "+cause+" remains closed with exact bounded reason",true,not admitted and reason.code=expected)
    end for
end sub

function BoxPageInteger(value as Object) as Object
    return value
end function

sub CheckOwnedPageIntegerTypes()
    check_value("Observed firmware integer alias is recognized",true,IsVodCatalogIntegerType("roInteger"))
    check_value("Other numeric and textual type names remain outside page identity",true,not IsVodCatalogIntegerType("LongInteger") and not IsVodCatalogIntegerType("Float") and not IsVodCatalogIntegerType("String"))
    maximum%=2147483647
    for each value in [1,BoxPageInteger(1),maximum%,BoxPageInteger(maximum%)]
        expected%=value
        check_value("Positive page integer preserves exact scalar "+Type(value),expected%,PositiveVodCatalogInteger(value))
    end for
    for each value in [0,-1,BoxPageInteger(0),1&,1!,1#,"1",true,invalid]
        check_value("Page integer contract rejects unrelated or nonpositive "+Type(value),0,PositiveVodCatalogInteger(value))
    end for
    PrepareIdentity(invalid,invalid,"provider-a","provider-a")
    ticket=CurrentVodPageIdentity(BoxPageInteger(1))
    check_value("Boxed Integer identity remains comparable to the dispatched page",true,ticket<>invalid and VodPageIdentityMatches(ticket,BoxPageInteger(1)) and not VodPageIdentityMatches(ticket,BoxPageInteger(2)))
end sub
