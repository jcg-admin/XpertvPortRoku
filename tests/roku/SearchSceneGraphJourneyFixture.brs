' Fixture de Home: los controladores y el filtro se extraen de producción.
' Scene, Group, CallFunc y notificación de campos son del intérprete brs.
' No se dispone de KeyboardDialog, GetScene, Task de red ni renderizador Roku.
x27 Los campos de escritura exclusiva de Dialog tampoco son modelados por brs.
' Las filas entregadas a RenderGrid son observadas; no se validan píxeles.
sub init()
    m.NAV = [{id:"vod"},{id:"search"}]
    m.navIdx = 0 : m.navCursor = 1 : m.region = "nav"
    m.searchViewScopeBound = false
    m.vodFilter = "all" : m.player = {visible:false}
    m.categories = [] : m.sectionTitle = {text:""}
    m.items = [] : m.rawItems = [] : m.gridIdx = 0 : m.rowOffset = 0
    m.gridState = "ready"
    m.renderedIds = []
end sub

function ExecuteSearch(scene as Object, mode as String) as Dynamic
    m.fixtureScene = scene
    if not m.global.HasField("fixtureMode") then m.global.AddField("fixtureMode","string",false)
    if not m.global.HasField("fixtureTask") then m.global.AddField("fixtureTask","node",false)
    m.global.fixtureMode = mode
    m.global.fixtureTask = invalid
    EnterContent()
    dlg = m.searchDlg
    if dlg = invalid then return {failed:"keyboard not created"}
    dlg.text = "movie"
    if mode = "cancel"
        dlg.buttonSelected = 1
    else if mode = "stale-dialog"
        scene.dialog = CreateObject("roSGNode","FixtureKeyboard")
        dlg.buttonSelected = 0
    else
        dlg.buttonSelected = 0
    end if
    stopped = false
    if mode = "retired"
        if m.searchTask = invalid or m.global.fixtureTask = invalid then return {failed:"request not retained"}
        old = m.global.fixtureTask
        RetireSearchTask()
        stopped = old.control = "STOP"
        old.rawResp = FixtureResponse("valid")
        old.error = "late error"
    end if
    return {mode:mode,state:m.gridState,page:m.searchPage,query:m.searchQuery,items:m.items,renderedIds:m.renderedIds,partial:m.searchPartialPageAdvanced,failedPage:m.searchPageFailed,taskRetired:m.searchTask=invalid,dialogRetired:m.searchDlg=invalid,children:m.top.GetChildCount(),allocated:m.global.fixtureTask<>invalid,stopped:stopped}
end function

function HistorySearchSuggestions() as Object
    return []
end function
function SearchSnapshotAvailable() as Boolean
    return false
end function
sub RetireCatalogItemTask()
end sub
function IsLiveSection(id as String) as Boolean
    return false
end function
sub RenderHeader()
end sub
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderGrid()
    m.renderedIds = []
    for each row in m.items
        m.renderedIds.Push(row.contentId)
    end for
end sub
sub EnsureRowVisible()
end sub
function VodCodecForItem(it as Object) as String
    return ""
end function
sub SetGridError(op as String, detail as Dynamic)
    m.gridState = "error"
end sub
sub ClearRetiredSearchView()
    m.gridState = "error"
    RetireSearchTask()
end sub
sub ShowUiNotice(message as String)
    m.gridState = "error"
end sub
function Api_LicenseGone(detail as Dynamic) as Boolean
    return false
end function
