sub ArrangeLiveStartup()
    m.startupActive = true
    m.startupPlayback = false
    m.startupFallbackUsed = false
    m.startupTriedCats = {}
    m.startupRecord = invalid
    m.resumeLiveOnLoad = false
    m.liveSessionChannelId = ""
    m.categories = [{id:-99, name:"Favoritos"}, {id:2, name:"Restricted", adult:true}, {id:3, name:"First"}, {id:4, name:"Second"}]
    m.favList = []
    m.items = []
    m.catIdx = 0
    m.loaded = []
    m.played = []
    m.gridState = "loading"
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    if Type(value) = "String" then return value
    return value.ToStr()
end function
function IsCatAdult(category as Object) as Boolean
    return category.adult = true
end function
function IsFavCat(category as Object) as Boolean
    return category.id = -99
end function
function GetCatId(category as Object) as Integer
    return category.id
end function
function LiveStableId(item as Object) as String
    return SafeStr(item.id)
end function
function LiveProviderId() as String
    return "fixture-provider"
end function
function IsLocked(item as Object) as Boolean
    return item.locked = true
end function
sub LoadItemsForCurrentCategory()
    m.loaded.Push(m.categories[m.catIdx].id)
end sub
sub PlayLiveItem(index as Integer, fullscreen as Boolean)
    m.played.Push(m.items[index].id)
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RenderRail()
end sub
sub EnsureLiveChannelVisible()
end sub

sub Main()
    m.failures = 0
    ArrangeLiveStartup()
    m.startupRecord = {provider:"fixture-provider", categoryId:"4", channelId:"resume"}
    BeginLiveStartup()
    check_value("Matching provider starts in the retained category", "[4]", FormatJson(m.loaded))
    m.items = [{id:"other",channelCode:"other-code"}, {id:"resume",channelCode:"resume-code"}]
    ContinueLiveStartup()
    check_value("Matching retained channel is selected and startup is consumed", true, not m.startupActive and m.startupPlayback and FormatJson(m.played) = "[""resume""]")

    ArrangeLiveStartup()
    m.startupRecord = {provider:"another-provider", categoryId:"4", channelId:"unrelated"}
    BeginLiveStartup()
    check_value("Foreign provider does not select the retained category", "[3]", FormatJson(m.loaded))
    ContinueLiveStartup()
    ContinueLiveStartup()
    check_value("Empty results try the next eligible category once, then settle", true, FormatJson(m.loaded) = "[3,4]" and not m.startupActive and m.gridState = "empty")

    ArrangeLiveStartup()
    m.startupRecord = {provider:"fixture-provider", categoryId:"2", channelId:"locked"}
    BeginLiveStartup()
    check_value("Startup never selects an adult category", "[3]", FormatJson(m.loaded))
    m.items = [{id:"locked",channelCode:"locked-code",locked:true}, {id:"allowed",channelCode:"allowed-code"}, {id:"fallback",channelCode:"fallback-code"}]
    ContinueLiveStartup()
    firstFallback = TryStartupFallback()
    secondFallback = TryStartupFallback()
    check_value("Playback fallback skips locked items and runs once", true, firstFallback and not secondFallback and FormatJson(m.played) = "[""allowed"",""fallback""]")

    ArrangeLiveStartup()
    m.resumeLiveOnLoad = true
    m.liveSessionChannelId = "resume"
    m.items = [{id:"resume",channelCode:"resume-code",locked:true}]
    ContinueLiveResume()
    check_value("A locked saved channel does not resume", true, m.played.Count() = 0 and not m.resumeLiveOnLoad)
    m.resumeLiveOnLoad = true
    m.items = [{id:"resume",channelCode:"resume-code"}]
    ContinueLiveResume()
    ContinueLiveResume()
    check_value("An allowed saved channel resumes only once", true, m.region = "grid" and FormatJson(m.played) = "[""resume""]")
    CheckMissingLiveRoutes()
    CheckStartupCategoryIdentity()
    print "FAILURES="; m.failures
end sub

sub CheckMissingLiveRoutes()
    ArrangeLiveStartup()
    m.startupRecord = {provider:"fixture-provider", categoryId:"3", channelId:"missing"}
    BeginLiveStartup()
    m.items = [{id:"missing"}, {id:"available",channelCode:"available-code"}]
    ContinueLiveStartup()
    check_value("Startup skips a saved channel without a playable identifier", true, m.played.Count() = 1 and m.played[0] = "available")

    ArrangeLiveStartup()
    BeginLiveStartup()
    m.items = [{id:"no-route",channelCode:""}]
    ContinueLiveStartup()
    check_value("An unusable Live category moves to the next eligible route", true, FormatJson(m.loaded) = "[3,4]" and m.played.Count() = 0)

    ArrangeLiveStartup()
    m.gridIdx = 0
    m.items = [{id:"failing",channelCode:"failing-code"}, {id:"blank",channelCode:""}, {id:"alternate",channelCode:"alternate-code"}]
    TryStartupFallback()
    check_value("Startup fallback skips entries without a channel identifier", true, m.played.Count() = 1 and m.played[0] = "alternate")

    ArrangeLiveStartup()
    m.resumeLiveOnLoad = true
    m.liveSessionChannelId = "restored"
    m.items = [{id:"restored"}]
    ContinueLiveResume()
    check_value("Resuming a missing Live route leaves playback unchanged", true, m.played.Count() = 0 and not m.resumeLiveOnLoad)
end sub

sub CheckStartupCategoryIdentity()
    ArrangeLiveStartup()
    m.categories[2].name = "Shared"
    m.categories[3].name = "Shared"
    m.startupRecord = {provider:"fixture-provider", categoryId:"4", categoryName:"Shared", channelId:"saved"}
    BeginLiveStartup()
    check_value("Retained category ID wins over earlier shared display name", "[4]", FormatJson(m.loaded))
    check_value("Startup cursor stays on the retained category", true, m.savedLiveCatIdx = 3 and m.liveCatCursor = 3)
    ArrangeLiveStartup()
    m.startupRecord = {provider:"fixture-provider", categoryId:"42", categoryName:"sEcOnD", channelId:"saved"}
    BeginLiveStartup()
    check_value("A removed category ID still falls back by name", "[4]", FormatJson(m.loaded))
end sub
