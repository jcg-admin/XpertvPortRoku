function EventData() as String
    return m.value
end function
function FixtureScene() as Object
    return m.scene
end function
sub CountFocus(value as Boolean)
    m.focusCount += 1
end sub
sub FixtureHistoryRefresh(action as String, refresh = false as Boolean)
end sub
function SafeStr(value as Dynamic) as String
    return value
end function
sub RenderRail()
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RunReturnCheck(owner as Integer, section as String)
    m.NAV = [{id:"history"}, {id:"search"}, {id:"settings"}]
    m.region = "nav"
    m.navIdx = owner
    m.section = section
    m.navCursor = 2
    m.items = ["synthetic-row"]
    m.top = {scene:{showSettings:false, supportsSettings:true, HasField:SettingsSignalHasField}, GetScene:FixtureScene}
    m.itemTask = {control:"RUN", UnobserveField:UnobserveSearchField}
    m.searchTask = {control:"RUN", UnobserveField:UnobserveSearchField}
    priorCatalog = m.itemTask
    priorSearch = m.searchTask
    m.homeScreen = {visible:true, focusCount:0, SetFocus:CountFocus, CallFunc:FixtureHistoryRefresh}
    m.settingsScreen = {visible:true, serial:17, IsSameNode:SameSettingsSignalNode}
    EnterContent()
    OnSettingsAction({value:"close",GetData:EventData,owner:m.settingsScreen,GetRoSGNode:SearchEventNode})
    check_value(section + " keeps its content identity", section, m.section)
    check_value(section + " returns rail cursor to active section", owner, m.navCursor)
    check_value(section + " retains catalog rows", "synthetic-row", m.items[0])
    check_value(section + " returns focus once", true, m.homeScreen.focusCount = 1 and not m.settingsScreen.visible)
    check_value(section + " keeps request retirement", true, m.top.scene.showSettings and m.itemTask = invalid and m.searchTask = invalid and priorCatalog.control = "STOP" and priorSearch.control = "STOP")
end sub
sub Main()
    m.failures = 0
    RunReturnCheck(0, "history")
    RunReturnCheck(1, "search")
    CheckInterruptedSearch()
    CheckInterruptedLiveList()
    if IncludeHostedSettings()
        CheckHostedSettings()
        CheckVodPageSettingsHandoff()
    end if
    print "FAILURES="; m.failures
end sub

sub UnobserveSearchField(field as String)
end sub
function ObserveSearchField(field as String, callback as String) as Boolean
    return true
end function
function SameSearchTask(other as Object) as Boolean
    return m.serial = other.serial
end function
function SearchEventNode() as Object
    return m.owner
end function
function Api_OpTask(operation as String, arguments as Object) as Object
    if operation <> "search" then stop
    m.searchStarts.Push(arguments.value)
    return {serial:m.searchStarts.Count(), ObserveField:ObserveSearchField, UnobserveField:UnobserveSearchField, IsSameNode:SameSearchTask}
end function
function Api_ParseOp(raw as String) as Dynamic
    m.parsedSearchResponses += 1
    return invalid
end function
sub LoadItemsForCurrentCategory()
    m.categoryStarts += 1
    if m.NAV[m.navIdx].id = "vivo"
        m.retriedCategory = m.categories[m.catIdx].id
        m.gridState = "loading"
    end if
end sub
sub ShowSearchDialog()
    m.keyboardOpens += 1
end sub
sub CheckInterruptedSearch()
    m.NAV = [{id:"search"}, {id:"settings"}]
    m.navIdx = 0
    m.section = "search"
    m.sectionTitle = {text:""}
    m.searchTask = invalid
    m.itemTask = invalid
    m.searchStarts = []
    m.categoryStarts = 0
    m.keyboardOpens = 0
    m.parsedSearchResponses = 0
    m.top = {scene:{showSettings:false, supportsSettings:true, HasField:SettingsSignalHasField}, GetScene:FixtureScene}
    m.homeScreen = {visible:true, focusCount:0, SetFocus:CountFocus, CallFunc:FixtureHistoryRefresh}
    m.settingsScreen = {visible:true, serial:17, IsSameNode:SameSettingsSignalNode}
    term = "Consulta sintética"
    RunSearch(term)
    prior = m.searchTask
    m.region = "nav"
    m.navCursor = 1
    EnterContent()
    OnSettingsAction({value:"close",GetData:EventData,owner:m.settingsScreen,GetRoSGNode:SearchEventNode})
    check_value("Settings stops the interrupted Search task", true, m.searchTask = invalid and prior.control = "STOP")
    check_value("Settings returns HomeScreen focus with the same term", true, m.homeScreen.focusCount = 1 and m.lastSearch = term)
    check_value("Interrupted Search returns to its explicit retry", true, m.gridState = "error" and m.region = "grid" and Instr(1,m.errorDetail,"Ajustes") > 0)
    check_value("Closing Settings does not start another search", 1, m.searchStarts.Count())
    Select_()
    check_value("One OK repeats only the retained Search term", true, m.searchStarts.Count() = 2 and m.searchStarts[1] = term and m.categoryStarts = 0 and m.keyboardOpens = 0)
    OnSearchResp({owner:prior, GetRoSGNode:SearchEventNode, value:"retired", GetData:EventData})
    check_value("Retired response cannot be parsed after return", 0, m.parsedSearchResponses)
end sub

sub CheckInterruptedLiveList()
    m.NAV = [{id:"vivo"}, {id:"settings"}]
    m.navIdx = 0
    m.section = "vivo"
    m.navCursor = 1
    m.region = "nav"
    m.gridState = "loading"
    m.categories = [{id:10},{id:23}]
    m.catIdx = 1
    m.items = [{channelCode:"retained"}]
    m.searchTask = invalid
    m.itemTask = {serial:42, control:"RUN", IsSameNode:SameSearchTask, UnobserveField:UnobserveSearchField}
    m.activeItemCacheKey = "vivo:23"
    m.categoryStarts = 0
    m.retriedCategory = invalid
    m.parsedSearchResponses = 0
    m.top = {scene:{showSettings:false, supportsSettings:true, HasField:SettingsSignalHasField}, GetScene:FixtureScene}
    m.homeScreen = {visible:true, focusCount:0, SetFocus:CountFocus, CallFunc:FixtureHistoryRefresh}
    m.settingsScreen = {visible:true, serial:17, IsSameNode:SameSettingsSignalNode}
    prior = m.itemTask
    EnterContent()
    OnSettingsAction({value:"close",GetData:EventData,owner:m.settingsScreen,GetRoSGNode:SearchEventNode})
    check_value("Settings retires only the interrupted Live item request", true, m.itemTask = invalid and prior.control = "STOP" and m.activeItemCacheKey = invalid)
    check_value("Settings returns focus without discarding Live rows", true, m.homeScreen.focusCount = 1 and m.catIdx = 1 and m.items[0].channelCode = "retained")
    check_value("Interrupted Live list returns to explicit retry", true, m.gridState = "error" and m.gridErrorScope = "channelList" and m.region = "grid")
    check_value("Settings return does not automatically restart Live list", 0, m.categoryStarts)
    Select_()
    check_value("OK retries the same Live category once", true, m.categoryStarts = 1 and m.retriedCategory = 23 and m.gridState = "loading")
    OnItemsResp({owner:prior, GetRoSGNode:SearchEventNode, value:"retired", GetData:EventData})
    check_value("Retired Live callback cannot parse or replace rows", true, m.parsedSearchResponses = 0 and m.items[0].channelCode = "retained")
end sub

function SettingsSignalHasField(field as String) as Boolean
    if field = "showSettings" then return m.supportsSettings = true
    if field = "librarySignalOwner" then return m.hosted = true
    return false
end function
function SameSettingsSignalNode(other as Object) as Boolean
    return m.serial = other.serial
end function
sub CheckHostedSettings()
    m.NAV = [{id:"history"}, {id:"settings"}] : m.region = "nav" : m.navIdx = 0 : m.navCursor = 1
    receiver = {serial:2,showSettings:false,supportsSettings:true,HasField:SettingsSignalHasField}
    host = {serial:1,showSettings:false,hosted:true,librarySignalOwner:receiver,HasField:SettingsSignalHasField,IsSameNode:SameSettingsSignalNode}
    m.top = {scene:host,GetScene:FixtureScene}
    m.items = ["retained"]
    EnterContent()
    check_value("Hosted Settings signals only its library owner and keeps the rail on content", true, receiver.showSettings and not host.showSettings and m.navCursor = 0 and m.items[0] = "retained")
    m.navIdx = 1 : m.navCursor = 1
    receiver.showSettings = false : host.showSettings = false
    EnterContent()
    check_value("Already selected Settings uses the same mounted owner", true, receiver.showSettings and not host.showSettings)
    host.librarySignalOwner = invalid : host.showSettings = false
    EnterContent()
    check_value("A declared but pending host never receives a fallback Settings signal", false, host.showSettings)
    unqualified = {serial:3,showSettings:false,HasField:SettingsSignalHasField}
    host.librarySignalOwner = unqualified : host.showSettings = false
    EnterContent()
    check_value("An owner without the Settings field and its host both stay untouched", true, not unqualified.showSettings and not host.showSettings)
    host.librarySignalOwner = host : host.showSettings = false : host.supportsSettings = true
    EnterContent()
    check_value("A self-bound hosted owner does not fall back to the outer scene", false, host.showSettings)
end sub

sub CheckVodPageSettingsHandoff()
    receiver = {serial:2,showSettings:false,supportsSettings:true,HasField:SettingsSignalHasField}
    host = {serial:1,showSettings:false,hosted:true,librarySignalOwner:invalid,HasField:SettingsSignalHasField,IsSameNode:SameSettingsSignalNode}
    for each mode in ["pending", "unsupported", "self", "hosted", "legacy"]
        host.librarySignalOwner = invalid
        if mode = "unsupported" then host.librarySignalOwner = {serial:3,HasField:SettingsSignalHasField}
        if mode = "self" then host.librarySignalOwner = host
        if mode = "hosted" then host.librarySignalOwner = receiver
        host.hosted = mode <> "legacy"
        host.supportsSettings = true : host.showSettings = false : receiver.showSettings = false
        m.NAV = [{id:"vod",vodCol:76177}, {id:"settings"}]
        m.categories = [{tag:"Drama"}] : m.catIdx = 0
        m.fixturePortalContextInvalid = false
        m.vodPageCache = invalid : m.seriesMode = false
        m.vodPageRequestOwner = invalid
        m.region = "nav" : m.navIdx = 0 : m.navCursor = 1
        m.gridState = "ready" : m.gridIdx = 1 : m.rowOffset = 1
        m.items = ["first", "retained"] : m.rawItems = m.items
        m.vodPage = 1 : m.pendingVodPage = 2 : m.vodLoadingMore = true
        m.vodFailedPage = invalid : m.vodRetryInFlight = false
        prior = {serial:4,control:"RUN",IsSameNode:SameSettingsSignalNode,UnobserveField:UnobserveSearchField}
        m.itemTask = prior : m.searchTask = invalid
        m.top = {serial:99,scene:host,GetScene:FixtureScene,IsSameNode:SameSettingsSignalNode,RemoveChild:DetachSettingsPageOwner,removed:0}
        if UsesCatalogPageOwner()
            m.itemTask = invalid
            m.vodPageRequestOwner = MakeSettingsPageOwner(prior, CurrentVodPageIdentity(2), m.top)
            pageOwner = m.vodPageRequestOwner
        end if
        m.homeScreen = {visible:true, focusCount:0, SetFocus:CountFocus, CallFunc:FixtureHistoryRefresh}
        m.settingsScreen = {visible:true, serial:17, IsSameNode:SameSettingsSignalNode}
        EnterContent()
        retained = m.gridIdx = 1 and m.rowOffset = 1 and m.items[1] = "retained" and m.vodPage = 1
        if mode = "hosted" or mode = "legacy"
            OnSettingsAction({value:"close",GetData:EventData,owner:m.settingsScreen,GetRoSGNode:SearchEventNode})
            expectedSignal = (mode = "hosted" and receiver.showSettings and not host.showSettings) or (mode = "legacy" and host.showSettings and not receiver.showSettings)
            ownerRetired = m.itemTask = invalid
            if UsesCatalogPageOwner()
                ownerRetired = ownerRetired and m.vodPageRequestOwner = invalid and pageOwner.parent = invalid and pageOwner.detached.Count() = 2 and pageOwner.detached[0] = "rawResp" and pageOwner.detached[1] = "error" and m.top.removed = 1
            end if
            check_value(mode + " accepts Settings and retires page for exact retry", true, retained and expectedSignal and ownerRetired and prior.control = "STOP" and not m.vodLoadingMore and m.vodFailedPage = 2 and m.homeScreen.focusCount = 1)
        else
            stillOwned = false
            if m.itemTask <> invalid then stillOwned = m.itemTask.IsSameNode(prior)
            if UsesCatalogPageOwner()
                stillOwned = m.vodPageRequestOwner <> invalid and m.vodPageRequestOwner.IsSameNode(pageOwner) and pageOwner.parent <> invalid and pageOwner.detached.Count() = 0 and m.itemTask = invalid and pageOwner.ticket.page = 2
            end if
            check_value(mode + " rejected Settings preserves current VOD page", true, retained and stillOwned and prior.control = "RUN" and m.vodLoadingMore and m.vodFailedPage = invalid and m.pendingVodPage = 2 and not host.showSettings and not receiver.showSettings)
        end if
    end for
    if UsesCatalogPageOwner() then CheckSettingsPageOwnerRejection(pageOwner)
end sub

function MakeSettingsPageOwner(task as Object, ticket as Object, parent as Object) as Object
    ' Doble explícito del nodo, no del propietario Home ni de sus validaciones.
    return {serial:task.serial,ticket:ticket,transport:task,parent:parent,detached:[],CallFunc:SettingsPageOwnerCall,GetParent:SettingsPageParent,IsSameNode:SameSettingsSignalNode,UnobserveField:DetachSettingsPageObserver}
end function
function SettingsPageParent() as Dynamic
    return m.parent
end function
sub DetachSettingsPageObserver(field as String)
    m.detached.Push(field)
end sub
sub DetachSettingsPageOwner(owner as Object)
    if owner.parent = invalid then return
    m.removed++
    owner.parent = invalid
end sub
function SettingsPageOwnerCall(name as String, completed = false as Boolean) as Dynamic
    if name = "GetCatalogPageRequest" then return m.ticket
    if name = "RetireCatalogPageRequest"
        if m.transport <> invalid and not completed then m.transport.control = "STOP"
        m.transport = invalid
        m.ticket = invalid
        return true
    end if
    return invalid
end function

sub CheckSettingsPageOwnerRejection(retired as Object)
    check_value("Retired VOD terminal after Settings cannot mutate the retained page", true, TakeVodPageOwner({owner:retired,GetRoSGNode:SearchEventNode}) = invalid and m.items[1] = "retained")
    m.pendingVodPage = 2 : m.vodLoadingMore = true
    task = {serial:45,control:"RUN"}
    successor = MakeSettingsPageOwner(task, CurrentVodPageIdentity(2), m.top)
    m.vodPageRequestOwner = successor
    check_value("Retired node cannot consume a successor page", true, TakeVodPageOwner({owner:retired,GetRoSGNode:SearchEventNode}) = invalid and m.vodPageRequestOwner.IsSameNode(successor) and task.control = "RUN")
    ' Modelar la notificación terminal del nodo: el Task interno ya se retiró.
    successor.transport = invalid
    m.fixturePortalContextInvalid = true
    result = TakeVodPageOwner({owner:successor,GetRoSGNode:SearchEventNode})
    check_value("Context replacement cannot publish the old VOD page or retain its rows", true, result = invalid and m.vodPageRequestOwner = invalid and successor.parent = invalid and successor.detached.Count() = 2 and not m.vodLoadingMore and m.items.Count() = 0 and m.vodFailedPage = invalid)
    m.fixturePortalContextInvalid = false
end sub
