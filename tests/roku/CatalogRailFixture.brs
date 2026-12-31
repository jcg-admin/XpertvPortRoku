function ClosedEventData() as Boolean
    return true
end function
function SourceOf()
    return m.source
end function
function SameDialog(other)
    return m.id = other.id
end function
sub Unobserve(field)
end sub
sub CountFocus(enabled)
    m.focusCount = m.focusCount + 1
end sub
sub ShowSearchDialog()
    m.searchDlg = {id:"search", IsSameNode:SameDialog, UnobserveField:Unobserve}
end sub
sub RenderRail()
end sub
function FixtureHasSettings(field as String) as Boolean
    return field = "showSettings"
end function
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
end sub
sub RunSearch(term, preserveType = false as Boolean)
    m.previewActiveAtSubmit = m.player.visible
    m.submitted = term
end sub
sub CloseSearch(text, cancel)
    m.searchText = text
    m.searchDlg.text = text
    m.searchCancel = cancel
    m.searchDecision = Tern(cancel, "cancel", "search")
    OnSearchClosed({source:m.searchDlg, GetRoSGNode:SourceOf, GetData:ClosedEventData})
end sub
function IsLiveSection(id as String) as Boolean
    return id = "vivo"
end function
function IsCatAdult(category as Object) as Boolean
    return false
end function
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function FixtureScene() as Object
    return m.scene
end function
sub ClosePlayer()
    m.player.visible = false
    m.previewCloseCount = m.previewCloseCount + 1
end sub
sub LoadCategoriesForSection()
end sub

sub ArmCatalogFixture()
    m.NAV = [{id:"vivo"}, {id:"history"}, {id:"search"}, {id:"settings"}]
    m.region = "nav"
    m.navIdx = 0
    m.section = "vivo"
    m.catIdx = 0
    m.categories = [{id:10}]
    m.player = {visible:false}
    m.previewCloseCount = 0
    m.top = {focusCount:0, SetFocus:CountFocus, GetScene:FixtureScene, scene:{showSettings:false, HasField:FixtureHasSettings}}
    m.savedLiveCatIdx = 0
    m.liveSessionChannelId = ""
    m.itemTask = {control:"RUN",UnobserveField:Unobserve}
    m.searchTask = {control:"RUN", UnobserveField:Unobserve}
    m.activeItemCacheKey = "old-live"
    m.submitted = ""
end sub

sub Main()
    m.failures = 0
    ArmCatalogFixture()
    outgoing = m.itemTask
    SetSection(1)
    check_value("History relinquishes catalog ownership", true, m.itemTask = invalid and outgoing.control = "STOP" and m.activeItemCacheKey = invalid)
    check_value("History preserves its own navigation behavior", "history", m.section)

    ArmCatalogFixture()
    outgoing = m.itemTask
    m.navCursor = 2
    EnterContent()
    CloseSearch("ignored", true)
    check_value("Cancel Search leaves Live item and section alone", true, m.itemTask <> invalid and outgoing.control = "RUN" and m.section = "vivo")
    EnterContent()
    CloseSearch("accepted", false)
    check_value("Confirmed Search relinquishes catalog ownership", true, m.itemTask = invalid and outgoing.control = "STOP" and m.activeItemCacheKey = invalid)
    check_value("Confirmed Search still submits its term", "accepted", m.submitted)
    check_value("Catalog retirement does not stop unrelated search task", "RUN", m.searchTask.control)

    ArmCatalogFixture()
    outgoing = m.itemTask
    m.navCursor = 3
    EnterContent()
    check_value("Settings relinquishes catalog ownership", true, m.itemTask = invalid and outgoing.control = "STOP" and m.activeItemCacheKey = invalid)
    check_value("Settings opens and retains its existing search retirement", true, m.top.scene.showSettings and m.searchTask = invalid)
    if IncludeLivePreviewCases()
        ArmCatalogFixture()
        m.player.visible = true
        m.navCursor = 2
        EnterContent()
        CloseSearch("ignored", true)
        check_value("Canceled Search preserves the live preview", true, m.player.visible and m.previewCloseCount = 0)
        EnterContent()
        CloseSearch("", false)
        check_value("Empty Search preserves the live preview", true, m.player.visible and m.previewCloseCount = 0)
        EnterContent()
        CloseSearch("accepted", false)
        check_value("Confirmed Search closes Live preview exactly once before query", true, not m.previewActiveAtSubmit and m.previewCloseCount = 1)
    end if
    if IncludeBlankQueryCase()
        ArmCatalogFixture()
        m.player.visible = true
        outgoing = m.itemTask
        m.navCursor = 2
        EnterContent()
        CloseSearch("  ", false)
        keptLive = m.player.visible and m.section = "vivo" and outgoing.control = "RUN"
        check_value("Whitespace query does not leave Live or submit search", true, keptLive and m.submitted = "")
    end if
    if IncludeColumnsOwnerCase()
        ArmCatalogFixture()
        columns = {control:"RUN"}
        m.catTask = columns
        m.navCursor = 2
        EnterContent()
        CloseSearch("ignored", true)
        check_value("Canceling Search preserves the in-flight Live columns", true, m.catTask <> invalid and columns.control = "RUN")
        EnterContent()
        CloseSearch("channel", false)
        check_value("Confirmed Search retires the in-flight Live columns", true, m.catTask = invalid and columns.control = "STOP" and m.submitted = "channel")
    end if
    print "FAILURES=";m.failures
end sub
