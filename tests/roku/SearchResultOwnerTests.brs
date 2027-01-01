function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function SearchFixtureNode() as Dynamic
    return m.origin
end function
function SearchFixtureData() as String
    return m.data
end function
function SearchFixtureMatch(other as Object) as Boolean
    return m.key = other.key
end function
function Api_ParseOp(value as String) as Object
    m.parseCount += 1
    if value = "admission-payload" then return m.admissionPayload
    if value = "paged_restriction_shapes"
        return {resourceResult:{resourceList:[{contentId:"bad-object", restricted:{unknown:true}}, {contentId:"bad-array",isLock:["unknown"]}, {contentId:"bad-scalar",restricted:"unknown"},{contentId:"bad-lock-scalar",isLock:"false"}, {contentId:"locked",isLock:true}, {contentId:"next-valid",title:"Next valid row"}]}}
    end if
    if value = "unopenable_rows"
        return {resourceResult:{resourceList:[{title:"Missing ID"},{contentId:true,title:"Boolean ID"},{contentId:1.5,title:"Fractional ID"},{contentId:"bad/id",title:"Path ID"},{contentId:"",title:"Empty ID"},{contentId:"m1",title:"Movie"}]},seriesResult:{seriesList:[{contentId:"m1",title:"Series"},{contentId:"s2",title:"Localized series"}]}}
    end if
    if value = "only_unopenable" then return {resourceResult:{resourceList:[{contentId:false,title:"Invalid Boolean ID"},{title:"Missing ID"}]}}
    if value = "duplicate_hits"
        return {resourceResult:{resourceList:[{contentId:"hit",title:"Primary"}, {contentId:"hit",title:"Duplicate"}, {contentId:"HIT",title:"Distinct case"}]}, seriesResult:{seriesList:[{contentId:"hit",title:"Different result kind"}]}}
    end if
    if value = "bad_id_groups" then return {resourceResult:{resourceList:[{contentId:{nested:"bad"}}]}, seriesResult:{seriesList:[{contentId:["bad"]}]}}
    if value = "mixed_id_groups" then return {resourceResult:{resourceList:[{contentId:{nested:"bad"}},{contentId:"valid",title:"Valid movie"}]}, seriesResult:{seriesList:[{contentId:["bad"]},{contentId:"valid",title:"Valid series"}]}}
    if value = "bad_groups" then return {resourceResult:"bad", seriesResult:{seriesList:[17]}}
    if value = "malformed_resources_empty_series" then return {resourceResult:"bad", seriesResult:{seriesList:[]}}
    if value = "empty_resources_malformed_series" then return {resourceResult:{resourceList:[]}, seriesResult:{seriesList:[17]}}
    if value = "new_series_only" then return {seriesResult:{seriesList:[{contentId:"series-1"}]}}
    if value = "fixed_movie_and_series" then return {resourceResult:{resourceList:[{contentId:"movie-new"}]},seriesResult:{seriesList:[{contentId:"series-1"}]}}
    if value = "malformed_resources_valid_series" then return {resourceResult:"bad", seriesResult:{seriesList:[{contentId:"series-1"}]}}
    if value = "explicit_empty" then return {resourceResult:{resourceList:[]}}
    if value = "omitted_groups" then return {}
    if value = "unrelated_object" then return {assetData:{simpleProgramList:[]}}
    if value = "fully_locked" then return {resourceResult:{resourceList:[{isLock:true}]}}
    if value = "blocked_rows"
        return {resourceResult:{resourceList:[{contentId:"film",title:"Pelicula"}, {title:"Bloqueado", isLock:true}]}, seriesResult:{seriesList:[{title:"Restringida", restricted:"1"}, {contentId:"series",title:"Serie"}]}}
    end if
    if value = "mixed_fixture"
        return {resourceResult:{resourceList:[{contentId:"film",title:"Pelicula"}, 17]}, seriesResult:{seriesList:[{contentId:"series",title:"Serie"}]}}
    end if
    if value = "malformed_group"
        return {resourceResult:{resourceList:[{contentId:"film",title:"Pelicula"}]}, seriesResult:{seriesList:{bad:{title:"No es una lista"}}}}
    end if
    return {resourceResult:{resourceList:[{contentId:value.Replace(" ","-"),title:value}]}}
end function
function Api_LicenseGone(code as String) as Boolean
    m.licenseChecks += 1
    return code = "fixture_renew"
end function
sub SetGridError(section as String, code as String)
    m.gridState = "error"
    m.errorCode = code
end sub
sub ApplyVodFilter(keepSelection as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
sub ConfigureFixture(section as String)
    m.NAV = [{id:section}]
    m.navIdx = 0
    m.searchPendingPage = invalid
    m.searchPage = 0
    m.searchPageFailed = false
    m.searchPartialPageAdvanced = false
    m.searchTask = {key:"new", detachedFields:[], control:"RUN", IsSameNode:SearchFixtureMatch, UnobserveField:UnobserveSearchField}
    m.rawItems = [{title:"Fila actual"}]
    m.items = m.rawItems
    m.gridIdx = 3
    m.gridState = "ready"
    m.parseCount = 0
    m.licenseChecks = 0
    m.errorCode = ""
end sub
function ResultEvent(origin as Object, data as String) as Object
    return {GetRoSGNode:SearchFixtureNode,GetData:SearchFixtureData,origin:origin,data:data}
end function
sub Main()
    m.failures = 0
    ConfigureFixture("search")
    oldTask = {key:"old"}
    OnSearchResp(ResultEvent(oldTask, "Anterior"))
    check_value("Retired response is not parsed", 0, m.parseCount)
    check_value("Retired response cannot overwrite current rows", "Fila actual", m.items[0].title)
    check_value("Retired response cannot move selection", 3, m.gridIdx)
    OnSearchErr(ResultEvent(oldTask, "fixture_renew"))
    check_value("Retired search cannot initiate license handling", 0, m.licenseChecks)

    ConfigureFixture("favs")
    OnSearchResp(ResultEvent(m.searchTask, "Búsqueda anterior"))
    check_value("Search results cannot overwrite Favorites", "Fila actual", m.items[0].title)
    OnSearchErr(ResultEvent(m.searchTask, "http_503"))
    check_value("Search errors cannot overwrite Favorites state", "ready", m.gridState)

    ConfigureFixture("search")
    current = m.searchTask
    OnSearchResp(ResultEvent(current, "Coincidencia"))
    check_value("Current search installs rows", "Coincidencia", m.items[0].title)
    check_value("Current search consumes owner", true, m.searchTask = invalid)
    OnSearchResp(ResultEvent(current, "Duplicado"))
    check_value("Duplicate response leaves current rows intact", "Coincidencia", m.items[0].title)
    OnSearchErr(ResultEvent(current, "http_503"))
    check_value("Late error after delivery is ignored", "ready", m.gridState)

    ConfigureFixture("search")
    OnSearchErr(ResultEvent(m.searchTask, "http_503"))
    check_value("Owned error still reports original code", "http_503", m.errorCode)
    check_value("Owned error consumes owner", true, m.searchTask = invalid)
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "mixed_fixture"))
    check_value("Search renders only objects", 2, m.items.Count())
    check_value("Search preserves valid resource first", "Pelicula", m.items[0].title)
    check_value("Search preserves valid series", "Serie", m.items[m.items.Count() - 1].title)

    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "malformed_group"))
    check_value("Search retains resources if series list is malformed", 1, m.items.Count())
    check_value("Search preserves valid sibling group", "Pelicula", m.items[0].title)
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "blocked_rows"))
    check_value("Search preserves parental exclusions across groups", 2, m.items.Count())
    check_value("Allowed movie still precedes allowed series", "Pelicula", m.items[0].title)
    check_value("Allowed series follows directly", "Serie", m.items[1].title)
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "bad_groups"))
    check_value("Malformed groups report invalid response", "invalid_response", m.errorCode)
    for each name in ["explicit_empty", "omitted_groups", "fully_locked"]
        ConfigureFixture("search")
        OnSearchResp(ResultEvent(m.searchTask, name))
        if name = "omitted_groups"
            check_value("Omitted search groups preserve the prior rows", 1, m.items.Count())
            check_value("Omitted search groups are not evidence of emptiness", "invalid_response", m.errorCode)
        else
            check_value("Search legitimately has no rows: " + name, 0, m.items.Count())
            check_value("Search legitimately has no error: " + name, "", m.errorCode)
        end if
    end for
    CheckSearchRetry()
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "duplicate_hits"))
    check_value("Duplicate identities do not multiply rows within one result kind", 3, m.items.Count())
    check_value("Search keeps first row, case distinction and cross-kind identity", "Primary|Distinct case|Different result kind", m.items[0].title + "|" + m.items[1].title + "|" + m.items[2].title)
    CheckMalformedSearchIdentities()
    CheckPartialSearchGroups()
    CheckFirstPagePartialRecovery()
    CheckRetiredFirstPageRecovery()
    CheckPartialSearchGrowth()
    CheckSearchObserverFailure()
    CheckRestrictionShapeDuringPaging()
    CheckBlockedFirstPageContinuation()
    CheckBlockedLaterPageContinuation()
    CheckSearchObserverRetirement()
    if IncludeOpenableIdentity() then CheckOpenableIdentity()
    if IncludeAdmissionBoundary() then CheckAdmissionBoundary()
    if IncludeSearchEnvelope() then CheckSearchEnvelope()
    print "FAILURES=";m.failures
end sub

function ObserveSearchField(field as String, callback as String) as Boolean
    return m.deniedField <> field
end function
sub UnobserveSearchField(field as String)
    m.detachedFields.Push(field)
end sub
function Api_OpTask(operation as String, args as Object) as Object
    m.searchRequests.Push({operation:operation, term:args.value, page:args.page})
    m.latestSearch = {key:m.searchRequests.Count().ToStr(), deniedField:m.deniedField, control:"INIT", detachedFields:[], IsSameNode:SearchFixtureMatch, ObserveField:ObserveSearchField, UnobserveField:UnobserveSearchField}
    return m.latestSearch
end function
function IsLiveSection(section as String) as Boolean
    return section = "vivo"
end function
sub RenderRail()
end sub
sub LoadItemsForCurrentCategory()
    m.categoryRequests += 1
end sub
sub ShowSearchDialog()
    m.keyboardShows += 1
end sub
sub ConfigureSearchRetry(section as String, term as Dynamic)
    ConfigureFixture(section)
    m.region = "grid"
    m.lastSearch = term
    m.searchRequests = []
    m.sectionTitle = {text:""}
    m.categoryRequests = 0
    m.keyboardShows = 0
    m.deniedField = ""
end sub
sub CheckSearchRetry()
    ConfigureSearchRetry("search", "Título de prueba")
    retired = m.searchTask
    OnSearchErr(ResultEvent(retired, "http_503"))
    check_value("Owned search failure offers recovery", "error", m.gridState)
    Select_()
    Select_()
    check_value("OK retries the retained term only once", true, m.searchRequests.Count() = 1 and m.searchRequests[0].operation = "search" and m.searchRequests[0].term = "Título de prueba" and m.searchRequests[0].page = 1 and m.categoryRequests = 0)
    OnSearchResp(ResultEvent(retired, "Anterior"))
    check_value("Retired search cannot replace the retry", 0, m.parseCount)
    if m.searchTask <> invalid then OnSearchResp(ResultEvent(m.searchTask, "Coincidencia nueva"))
    check_value("New owner updates the search results", "Coincidencia nueva", m.items[0].title)

    ConfigureSearchRetry("search", invalid)
    OnSearchErr(ResultEvent(m.searchTask, "http_503"))
    Select_()
    check_value("Without a term OK opens search instead of loading a category", true, m.keyboardShows = 1 and m.searchRequests.Count() = 0 and m.categoryRequests = 0)

    ConfigureSearchRetry("vod", "Búsqueda anterior")
    m.gridState = "error"
    Select_()
    check_value("VOD grid errors continue retrying the category", true, m.categoryRequests = 1 and m.searchRequests.Count() = 0)
end sub

sub CheckMalformedSearchIdentities()
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "bad_id_groups"))
    check_value("Search rejects groups containing only nested IDs", "invalid_response", m.errorCode)
    check_value("Invalid search identity preserves previous results and selection", true, m.items.Count() = 1 and m.items[0].title = "Fila actual" and m.gridIdx = 3 and m.searchTask = invalid)
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "mixed_id_groups"))
    check_value("Nested IDs do not hide valid resource and series", true, m.errorCode = "" and m.items.Count() = 2 and m.items[0].title = "Valid movie" and m.items[1].title = "Valid series")
end sub

sub CheckPartialSearchGroups()
    for each name in ["malformed_resources_empty_series", "empty_resources_malformed_series"]
        ConfigureFixture("search")
        OnSearchResp(ResultEvent(m.searchTask, name))
        check_value(name + " cannot prove an empty search", "error", m.gridState)
    end for
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "malformed_resources_valid_series"))
    check_value("Malformed sibling preserves valid series", true, m.rawItems.Count() = 1 and m.rawItems[0].contentId = "series-1")
    ConfigureSearchRetry("search", "Consulta sintética")
    m.searchQuery = m.lastSearch
    m.searchPage = 1
    m.searchExhausted = false
    m.searchPendingPage = 2
    m.rawItems = [{contentId:"series-1",_searchResultKind:"seriesList"}]
    m.items = m.rawItems
    m.gridIdx = 0
    OnSearchResp(ResultEvent(m.searchTask, "malformed_resources_valid_series"))
    check_value("A repeated series cannot prove that a broken movie group is exhausted", true, m.searchPageFailed = true and not m.searchExhausted and m.searchPage = 1 and m.items.Count() = 1 and m.gridIdx = 0)
    retried = RequestMoreSearchResults()
    check_value("Continuing retries the same page instead of skipping it", true, retried and m.searchRequests.Count() = 1 and m.searchRequests[0].page = 2)
    if retried then OnSearchResp(ResultEvent(m.searchTask, "duplicate_hits"))
    check_value("A repaired page merges both kinds and allows continuation", true, m.searchPage = 2 and not m.searchExhausted and m.items.Count() = 4 and m.gridIdx = 0)
    retried = RequestMoreSearchResults()
    if retried then OnSearchResp(ResultEvent(m.searchTask, "duplicate_hits"))
    check_value("A repeated well-formed page still ends continuation", true, retried and m.searchPage = 3 and m.searchExhausted)

    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    first = m.searchTask
    OnSearchResp(ResultEvent(first, "mixed_fixture"))
    check_value("Malformed member leaves valid first page rows and an exact retry", true, m.searchPage = 0 and m.searchPageFailed and m.searchPartialPageAdvanced and m.items.Count() = 2)
    requested = RequestMoreSearchResults()
    check_value("First page member recovery requests the same page", true, requested and m.searchRequests.Peek().page = 1)
    if requested then OnSearchResp(ResultEvent(m.searchTask, "duplicate_hits"))
    check_value("Recovered first page retains valid rows and settles cursor", true, m.searchPage = 1 and m.items.Count() = 5 and not m.searchPageFailed)

    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    OnSearchResp(ResultEvent(m.searchTask, "first page"))
    RequestMoreSearchResults()
    OnSearchResp(ResultEvent(m.searchTask, "mixed_id_groups"))
    check_value("Malformed identities in a mixed later page preserve results and retry cursor", true, m.searchPage = 1 and m.searchPageFailed and m.items.Count() = 3)
    requested = RequestMoreSearchResults()
    check_value("Later page member recovery retries the same page", true, requested and m.searchRequests.Peek().page = 2)
end sub

sub CheckSearchObserverFailure()
    for each deniedField in ["rawResp", "error"]
        ConfigureSearchRetry("search", "")
        m.deniedField = deniedField
        RunSearch("synthetic query")
        rejected = m.latestSearch
        check_value("Search leaves loading when " + deniedField + " registration fails", true, m.gridState = "error" and m.errorCode = "operation_unavailable" and m.searchTask = invalid)
        check_value("Search removes both observers after " + deniedField + " registration fails", true, rejected.control = "STOP" and rejected.detachedFields.Count() = 2)
        OnSearchResp(ResultEvent(rejected, "late synthetic result"))
        check_value("Rejected search owner cannot parse a late result: " + deniedField, 0, m.parseCount)
        m.deniedField = ""
        Select_()
        active = m.searchTask
        OnSearchErr(ResultEvent(rejected, "fixture_renew"))
        OnSearchResp(ResultEvent(active, "fresh synthetic result"))
        check_value("OK restarts the same term and only its new owner publishes: " + deniedField, true, m.searchRequests.Count() = 2 and m.searchRequests[1].term = "synthetic query" and m.searchTask = invalid and m.licenseChecks = 0 and m.parseCount = 1 and m.items.Count() = 1 and m.items[0].title = "fresh synthetic result")
    end for
end sub

sub CheckRestrictionShapeDuringPaging()
    ConfigureFixture("search")
    m.rawItems = [{contentId:"previous-valid",title:"Previously retained",_searchResultKind:"resourceList"}]
    m.items = m.rawItems
    m.gridIdx = 0
    m.searchPage = 1
    m.searchPendingPage = 2
    OnSearchResp(ResultEvent(m.searchTask, "paged_restriction_shapes"))
    check_value("Malformed or locked rows cannot abort a valid catalog continuation", true, m.items.Count() = 2 and m.items[0].contentId = "previous-valid" and m.items[1].contentId = "next-valid")
    check_value("The owned page still completes without losing current focus", true, m.searchPage = 2 and m.searchTask = invalid and not m.searchExhausted and m.gridIdx = 0)
end sub

sub CheckBlockedFirstPageContinuation()
    ConfigureSearchRetry("search", "Consulta sintética")
    m.searchQuery = m.lastSearch
    oldOwner = m.searchTask
    OnSearchResp(ResultEvent(oldOwner, "fully_locked"))
    check_value("A restricted-only first page publishes no rows or automatic requests", true, m.rawItems.Count() = 0 and m.items.Count() = 0 and m.searchRequests.Count() = 0)
    check_value("Restricted-only first page keeps a generic continue affordance", "Sin coincidencias · OK para cargar más", SearchPageNotice())
    requested = RequestMoreSearchResults()
    duplicate = RequestMoreSearchResults()
    check_value("Explicit continuation requests page two exactly once", true, requested and not duplicate and m.searchRequests.Count() = 1 and m.searchRequests[0].page = 2)
    if requested then OnSearchResp(ResultEvent(m.searchTask, "public page two"))
    check_value("Public results can appear on page two without exposing the blocked row", true, m.searchPage = 2 and m.items.Count() = 1 and m.items[0].title = "public page two")
    ConfigureSearchRetry("search", "Consulta vacía")
    OnSearchResp(ResultEvent(m.searchTask, "explicit_empty"))
    check_value("A truly empty first page still stops continuation", true, m.searchExhausted and SearchPageNotice() = "" and not RequestMoreSearchResults())
end sub

sub CheckPartialSearchGrowth()
    for each repaired in ["fixed_movie_and_series", "new_series_only"]
        ConfigureSearchRetry("search", "Consulta sintética")
        RunSearch(m.lastSearch)
        OnSearchResp(ResultEvent(m.searchTask, "first page"))
        first = m.items[0]
        RequestMoreSearchResults()
        partial = m.searchTask
        OnSearchResp(ResultEvent(partial, "malformed_resources_valid_series"))
        check_value("Incomplete page keeps its valid new series without advancing", true, m.searchPage = 1 and m.items.Count() = 2 and m.items[0].title = first.title and m.searchPageFailed and m.searchRequests.Count() = 2)
        requested = RequestMoreSearchResults()
        check_value("Next gesture retries the same incomplete page without automatic requests", true, requested and m.searchRequests.Count() = 3 and m.searchRequests[2].page = 2)
        if requested
            retry = m.searchTask
            OnSearchResp(ResultEvent(partial, "duplicate_hits"))
            if m.searchTask <> invalid and m.searchTask.IsSameNode(retry) then OnSearchResp(ResultEvent(retry, repaired))
        end if
        expectedCount = 2
        if repaired = "fixed_movie_and_series" then expectedCount = 3
        check_value("Corrected page settles without duplicates or loss of cumulative progress", true, m.searchPage = 2 and not m.searchExhausted and not m.searchPageFailed and m.items.Count() = expectedCount and m.items[0].title = first.title)
    end for
end sub

sub CheckBlockedLaterPageContinuation()
    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    OnSearchResp(ResultEvent(m.searchTask, "duplicate_hits"))
    m.gridIdx = 2

    RequestMoreSearchResults()
    second = m.searchTask
    OnSearchResp(ResultEvent(second, "fully_locked"))
    check_value("Restricted-only continuation preserves visible rows and focus", true, m.searchPage = 2 and m.items.Count() = 3 and m.gridIdx = 2 and m.searchRequests.Count() = 2)
    check_value("Restricted-only continuation is not evidence of exhaustion", false, m.searchExhausted)
    requested = RequestMoreSearchResults()
    duplicate = RequestMoreSearchResults()
    check_value("Only explicit demand starts page three, exactly once", true, requested and not duplicate and m.searchRequests.Count() = 3 and m.searchRequests[2].page = 3)
    if requested
        third = m.searchTask
        OnSearchResp(ResultEvent(second, "late synthetic result"))
        if m.searchTask <> invalid and m.searchTask.IsSameNode(third) then OnSearchResp(ResultEvent(third, "public page three"))
    end if
    check_value("Public results from the next page append without revealing restricted rows", true, m.searchPage = 3 and m.items.Count() = 4 and m.items.Peek().title = "public page three" and m.gridIdx = 2)
    requested = RequestMoreSearchResults()
    if requested then OnSearchResp(ResultEvent(m.searchTask, "explicit_empty"))
    check_value("Explicit empty page terminates continuation", true, requested and m.searchPage = 4 and m.searchExhausted and not RequestMoreSearchResults() and m.items.Count() = 4)
end sub

sub CheckSearchObserverRetirement()
    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    former = m.searchTask
    RunSearch("Nueva consulta")
    current = m.searchTask
    check_value("Replacing search detaches both retired response observers", true, former.detachedFields.Count() = 2 and former.detachedFields[0] = "rawResp" and former.detachedFields[1] = "error")
    check_value("Replacing search stops the retired request, not its successor", true, former.control = "STOP" and current.control = "RUN" and current.detachedFields.Count() = 0)
    OnSearchResp(ResultEvent(former, "late synthetic result"))
    OnSearchErr(ResultEvent(former, "fixture_renew"))
    check_value("Late events cannot detach observers from the current owner", true, m.searchTask.IsSameNode(current) and current.detachedFields.Count() = 0 and m.parseCount = 0 and m.licenseChecks = 0)
    OnSearchResp(ResultEvent(current, "fresh synthetic result"))
    check_value("Consumed response detaches both observers without aborting a completed transfer", true, current.detachedFields.Count() = 2 and current.detachedFields[0] = "rawResp" and current.detachedFields[1] = "error" and current.control = "RUN" and m.searchTask = invalid)
    OnSearchErr(ResultEvent(current, "fixture_renew"))
    check_value("A duplicate terminal callback has no effect", true, current.detachedFields.Count() = 2 and m.licenseChecks = 0 and m.items.Count() = 1)
    RequestMoreSearchResults()
    failed = m.searchTask
    OnSearchErr(ResultEvent(failed, "http_503"))
    check_value("Consumed error detaches both observers, preserving prior results", true, failed.detachedFields.Count() = 2 and m.searchTask = invalid and m.searchPageFailed and m.items.Count() = 1)
end sub

sub CheckFirstPagePartialRecovery()
    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    old = m.searchTask
    OnSearchResp(ResultEvent(old, "malformed_resources_valid_series"))
    check_value("Incomplete first page retains public row and retry marker", true, m.searchPage = 0 and m.searchPageFailed and m.items.Count() = 1 and Instr(1, SearchPageNotice(), "parciales") > 0)
    requested = RequestMoreSearchResults()
    check_value("Explicit demand retries page one without a concurrent request", true, requested and not RequestMoreSearchResults() and m.searchRequests.Count() = 2 and m.searchRequests[1].page = 1)
    if requested
        current = m.searchTask
        OnSearchResp(ResultEvent(old, "duplicate_hits"))
        check_value("Late incomplete owner does not replace retry", true, m.searchTask <> invalid and m.searchTask.IsSameNode(current) and m.items.Count() = 1)
        OnSearchErr(ResultEvent(current, "http_503"))
    else
        check_value("Late incomplete owner does not replace retry", true, false)
    end if
    check_value("Failed first-page retry retains public results", true, m.searchPage = 0 and m.searchPageFailed and m.items.Count() = 1 and m.gridState <> "error")
    requested = RequestMoreSearchResults()
    if requested then OnSearchResp(ResultEvent(m.searchTask, "fixed_movie_and_series"))
    check_value("Repair merges first-page siblings and settles once", true, m.searchPage = 1 and not m.searchPageFailed and m.items.Count() = 2 and m.items[0].contentId = "series-1" and m.gridIdx = 0)
    requested = RequestMoreSearchResults()
    check_value("Next demand now advances to page two", true, requested and m.searchRequests.Count() = 4 and m.searchRequests[3].page = 2)
end sub

sub CheckRetiredFirstPageRecovery()
    ConfigureSearchRetry("search", "Consulta sintética")
    RunSearch(m.lastSearch)
    OnSearchResp(ResultEvent(m.searchTask, "malformed_resources_valid_series"))
    RequestMoreSearchResults()
    retired = m.searchTask
    RetireSearchTask()
    check_value("Retired partial-first retry preserves retry notice and rows", true, m.searchPageFailed and m.items.Count() = 1 and retired.control = "STOP")
    requested = RequestMoreSearchResults()
    if requested then OnSearchResp(ResultEvent(m.searchTask, "fixed_movie_and_series"))
    check_value("Resuming a retired first-page retry keeps the existing query", true, requested and m.searchRequests.Count() = 3 and m.searchRequests[2].page = 1 and m.searchPage = 1 and m.items.Count() = 2)
end sub

sub RenderCategories()
end sub

sub CheckOpenableIdentity()
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "unopenable_rows"))
    check_value("Only rows with real playable identities can appear as search results",3,m.items.Count())
    preserved = false
    if m.items.Count() = 3 then preserved = m.items[0].contentId = "m1" and m.items[1]._searchResultKind = "seriesList" and m.items[2].contentId = "s2"
    check_value("Distinct kinds and localized identities remain independent",true,preserved)
    ConfigureFixture("search")
    OnSearchResp(ResultEvent(m.searchTask, "only_unopenable"))
    check_value("Only malformed identities are invalid response, not an empty successful search",true,m.gridState = "error" and m.errorCode = "invalid_response")
end sub

sub CheckAdmissionBoundary()
    ConfigureFixture("search")
    shared={contentId:"shared",title:"Shared"}
    m.admissionPayload={resourceResult:{resourceList:[shared]},seriesResult:{seriesList:[shared]}}
    owner=m.searchTask
    OnSearchResp(ResultEvent(owner,"admission-payload"))
    check_value("Search decorations never mutate provider row objects",true,shared._searchResultKind=invalid)
    check_value("Same source identity preserves independent result kinds",true,m.items.Count()=2 and m.items[0]._searchResultKind="resourceList" and m.items[1]._searchResultKind="seriesList")
    for each disposition in ["complete","partial","invalid"]
        ConfigureFixture("search")
        m.searchPage=1 : m.searchPendingPage=2 : m.gridIdx=0
        m.rawItems=[{contentId:"retained",title:"Prior",_searchResultKind:"resourceList"}]
        m.items=m.rawItems
        published=m.items
        incoming={contentId:"next",title:"Next"}
        foreign={contentId:"foreign",title:"Foreign",_historyScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}
        m.admissionPayload={resourceResult:{resourceList:[incoming,foreign]}}
        if disposition="partial" then m.admissionPayload.seriesResult={seriesList:[false]}
        if disposition="invalid" then m.admissionPayload={resourceResult:{resourceList:[foreign]}}
        owner=m.searchTask
        OnSearchResp(ResultEvent({key:"retired"},"admission-payload"))
        check_value("Stale owner cannot admit "+disposition+" page",true,m.parseCount=0 and m.searchTask.IsSameNode(owner) and published.Count()=1)
        OnSearchResp(ResultEvent(owner,"admission-payload"))
        check_value("Published search list remains stable: "+disposition,true,published.Count()=1 and published[0].contentId="retained")
        if disposition="complete"
            check_value("Complete search commits only admissible rows and cursor",true,m.items.Count()=2 and m.items[1].contentId="next" and m.searchPage=2 and not m.searchPageFailed)
        else if disposition="partial"
            check_value("Partial search keeps valid additions without committing cursor",true,m.items.Count()=2 and m.items[1].contentId="next" and m.searchPage=1 and m.searchPageFailed)
        else
            check_value("Rejected scope leaves previously admitted rows and cursor",true,m.items.Count()=1 and m.items[0].contentId="retained" and m.searchPage=1 and m.searchPageFailed)
        end if
    end for
end sub

sub CheckSearchEnvelope()
    ConfigureSearchRetry("search",invalid)
    m.searchQuery="" : m.searchViewScopeBound=false
    m.gridState="empty" : m.rawItems=[] : m.items=[]
    check_value("Initial search explains how to enter a query", "Selecciona Buscar títulos para empezar", SearchPageNotice())
    ConfigureSearchRetry("search","Synthetic term")
    m.searchQuery=m.lastSearch : m.rawItems=[] : m.items=[]
    m.searchExhausted=false
    owner=m.searchTask
    OnSearchResp(ResultEvent(owner,"omitted_groups"))
    check_value("Missing groups make first page retryable, not empty success",true,m.gridState="error" and m.errorCode="invalid_response" and m.searchPage=0 and not m.searchExhausted)
    check_value("First page error exposes the existing OK action","No se pudieron cargar los resultados · OK para reintentar",SearchPageNotice())
    if m.gridState="error"
        Select_()
        Select_()
    end if
    check_value("OK requests the original term and first page once",true,m.searchRequests.Count()=1 and m.searchRequests[0].term="Synthetic term" and m.searchRequests[0].page=1)
    if m.searchTask<>invalid then OnSearchResp(ResultEvent(m.searchTask,"explicit_empty"))
    check_value("Explicit empty array can prove successful exhaustion",true,m.searchRequests.Count()=1 and m.searchPage=1 and m.searchExhausted and m.items.Count()=0)
    ConfigureSearchRetry("search","Continuation")
    m.searchQuery=m.lastSearch
    m.searchPage=1 : m.searchPendingPage=2 : m.searchExhausted=false : m.gridIdx=0
    m.rawItems=[{contentId:"retained",_searchResultKind:"resourceList"}] : m.items=m.rawItems
    owner=m.searchTask
    OnSearchResp(ResultEvent(owner,"unrelated_object"))
    check_value("Unrelated object retains rows, cursor and retryable page",true,m.searchPage=1 and not m.searchExhausted and m.searchPageFailed and m.items.Count()=1 and m.items[0].contentId="retained" and m.gridIdx=0)
    requested=RequestMoreSearchResults()
    check_value("Continuation retries the same page rather than advancing",true,requested and m.searchRequests.Count()=1 and m.searchRequests[0].page=2)
    if requested then OnSearchResp(ResultEvent(m.searchTask,"new_series_only"))
    check_value("Owned retry accepts a valid single group",true,m.searchPage=2 and not m.searchPageFailed and m.items.Count()=2 and m.items[1].contentId="series-1")
end sub
