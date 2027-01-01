' Fixture de Home: los controladores y el filtro se extraen de producción.
' Scene, Group, CallFunc y notificación de campos son del intérprete brs.
' No se dispone de KeyboardDialog, GetScene, Task de red ni renderizador Roku.
' Los campos de escritura exclusiva de Dialog tampoco son modelados por brs.
' Las filas entregadas a RenderGrid son observadas; no se validan píxeles.
sub init()
    m.catRow = m.top.FindNode("catRow") : m.liveCatOverlay = m.top.FindNode("liveCatOverlay")
    m.searchScreen = m.top.FindNode("searchScreen")
    m.savedLiveCatIdx = 0
    m.NAV = [{id:"vod"},{id:"search"}]
    m.navIdx = 0 : m.navCursor = 1 : m.region = "nav"
    m.searchViewScopeBound = false
    m.vodFilter = "all" : m.player = {visible:false}
    m.categories = [] : m.sectionTitle = {text:""}
    m.items = [] : m.rawItems = [] : m.gridIdx = 0 : m.rowOffset = 0
    m.gridState = "ready"
    m.vodDetailMode = ""
    m.renderedIds = []
end sub

function ExecuteSearch(scene as Object, mode as String) as Dynamic
    m.fixtureScene = scene
    if not m.global.HasField("fixtureMode") then m.global.AddField("fixtureMode","string",false)
    if not m.global.HasField("fixtureTask") then m.global.AddField("fixtureTask","node",false)
    if not m.global.HasField("fixtureContextChanged") then m.global.AddField("fixtureContextChanged","boolean",false)
    m.global.fixtureContextChanged=false
    m.global.fixtureMode = mode
    m.global.fixtureTask = invalid
    if not m.global.HasField("fixtureQueries") then m.global.AddField("fixtureQueries","array",false)
    m.global.fixtureQueries=[]
    onKeyEvent("OK",true)
    initialAction = m.searchScreen.visible and m.navIdx=1 and m.region="search_entry" and m.searchScreen.GetChildCount()=2
    if initialAction then initialAction = m.searchScreen.GetChild(0).GetChild(2).text="Buscar títulos"
    dlg = m.searchDlg
    if mode = "rejected-presentation"
        if dlg<>invalid or m.global.fixtureTask<>invalid then return {mode:mode,failed:"Rejected presentation retains keyboard owner"}
        m.global.fixtureMode="valid"
        onKeyEvent("OK",true)
        dlg=m.searchDlg
    end if
    if dlg = invalid then return {mode:mode,failed:"keyboard not created"}
    if mode = "foreign-modal"
        foreign=CreateObject("roSGNode","FixtureKeyboard")
        scene.dialog=foreign
        onKeyEvent("OK",true)
        if scene.dialog=invalid or not scene.dialog.IsSameNode(foreign) then return {mode:mode,failed:"Search replaced unrelated modal"}
        scene.dialog=invalid
        onKeyEvent("OK",true)
        dlg=m.searchDlg
        if dlg=invalid or scene.dialog=invalid then return {mode:mode,failed:"Search never recovered after modal dismissal"}
    else if mode = "detached-keyboard"
        stale=dlg
        scene.dialog=invalid
        onKeyEvent("OK",true)
        dlg=m.searchDlg
        if dlg=invalid or dlg.IsSameNode(stale) or scene.dialog=invalid then return {mode:mode,failed:"Stale keyboard blocks focused OK",allocated:m.global.fixtureTask<>invalid}
        ' Un aviso de cierre anterior no debe retirar el teclado nuevo.
        stale.wasClosed=true
        if m.searchDlg=invalid or not m.searchDlg.IsSameNode(dlg) then return {mode:mode,failed:"Stale keyboard retired replacement"}
    end if
    dlg.text = "movie"
    if mode = "accent-query" or (Left(mode,5)="fold-" and mode<>"fold-same") then dlg.text = "PELÍCULA Ágil"
    if mode = "fold-decomposed" then dlg.text = "PELÍCULA Ágil PINGÜINO"
    if mode = "fold-enye" then dlg.text = "NIÑO ÁGIL"
    if mode = "invalid-buttons"
        invalidButton=CreateObject("roInt")
        invalidButton.SetInt(-1)
        OnSearchButton(SearchButtonEvent(dlg,invalidButton))
        OnSearchButton(SearchButtonEvent(dlg,false))
        OnSearchButton(SearchButtonEvent(dlg,"0"))
        OnSearchButton(SearchButtonEvent(dlg,0!))
        OnSearchButton(SearchButtonEvent(dlg,{}))
        if m.searchDecision<>"" or m.searchDlg=invalid then return {mode:mode,failed:"Invalid button accepted",allocated:m.global.fixtureTask<>invalid,dialogRetired:m.searchDlg=invalid}
        dlg.buttonSelected=1
    else if mode = "boxed"
        boxed=CreateObject("roInt")
        boxed.SetInt(0)
        OnSearchButton(SearchButtonEvent(dlg,boxed))
    else if mode = "cancel"
        dlg.buttonSelected = 1
    else if mode = "stale-dialog"
        scene.dialog = CreateObject("roSGNode","FixtureKeyboard")
        dlg.buttonSelected = 0
    else
        dlg.buttonSelected = 0
    end if
    if mode = "event-no-data" or mode = "wrong-close-field"
        if mode = "wrong-close-field"
            OnSearchClosed(SearchCloseEvent(dlg,"text",true))
            if m.searchDlg=invalid or m.global.fixtureTask<>invalid then return {mode:mode,failed:"Wrong field retired keyboard"}
        end if
        OnSearchClosed(SearchCloseEvent(dlg,"wasClosed",invalid))
        if m.searchDlg<>invalid or m.global.fixtureTask=invalid then return {mode:mode,failed:"Event without payload did not submit"}
    end if
    controlHint = ""
    if m.searchScreen.GetChildCount()=5 then controlHint=m.searchScreen.GetChild(4).text
    if mode="fold-page"
        if not RequestMoreSearchResults() then return {mode:mode,failed:"Alternate query continuation unavailable"}
    end if
    stopped = false
    if mode = "retired" or mode="fold-retired"
        if m.searchTask = invalid or m.global.fixtureTask = invalid then return {failed:"request not retained"}
        old = m.global.fixtureTask
        RetireSearchTask()
        stopped = old.control = "STOP"
        if mode="fold-retired"
            old.rawResp = FormatJson({returnCode:"0",data:{resourceResult:{resourceList:[]},seriesResult:{seriesList:[]}}})
        else
            old.rawResp = FixtureResponse("valid")
        end if
        old.error = "late error"
    end if
    ' Geometría de controles reales, sin captura de píxeles del Roku físico.
    controlGeometry = m.searchScreen.visible and not m.catRow.visible
    count = m.searchScreen.GetChildCount()
    if m.searchQuery <> invalid and m.searchQuery <> ""
        controlGeometry = controlGeometry and count=5
        if count=5
            priorEnd=0
            for index=0 to 3
                control=m.searchScreen.GetChild(index)
                area=control.GetChild(0)
                if control.translation[0]<priorEnd or area.height<>56 then controlGeometry=false
                priorEnd=control.translation[0]+area.width
            end for
            hint=m.searchScreen.GetChild(4)
            controlGeometry=controlGeometry and hint.translation[0]>=priorEnd and hint.translation[0]+hint.width<=1500
        end if
    else
        controlGeometry=controlGeometry and count=2
    end if
    editAccessible = true
    if mode="cancel" or mode="stale-dialog" or mode="invalid-buttons"
        if mode="stale-dialog"
            foreign=scene.dialog
            if foreign=invalid then return {mode:mode,failed:"Stale callback replaced modal"}
            onKeyEvent("OK",true)
            if scene.dialog=invalid or not scene.dialog.IsSameNode(foreign) or m.searchDlg<>invalid then return {mode:mode,failed:"Search stole modal focus"}
            scene.dialog=invalid
        end if
        editAccessible = m.region = "search_entry" and HandleSearchTypeKey("OK") and m.searchDlg<>invalid
        if m.searchDlg<>invalid then m.searchDlg.buttonSelected=1
    else if mode="valid"
        editAccessible = HandleSearchTypeKey("up") and m.region="search_filters"
        editAccessible = HandleSearchTypeKey("left") and m.region="search_entry" and editAccessible
        editAccessible = HandleSearchTypeKey("OK") and m.searchDlg<>invalid and editAccessible
        if m.searchDlg<>invalid then m.searchDlg.buttonSelected=1
        editAccessible = editAccessible and m.items.Count()=2 and m.searchQuery="movie"
    end if
    return {queries:m.global.fixtureQueries,controlHint:controlHint,editAccessible:editAccessible,initialAction:initialAction,screenVisible:m.searchScreen.visible,controlGeometry:controlGeometry,mode:mode,state:m.gridState,page:m.searchPage,query:m.searchQuery,items:m.items,renderedIds:m.renderedIds,partial:m.searchPartialPageAdvanced,failedPage:m.searchPageFailed,taskRetired:m.searchTask=invalid,dialogRetired:m.searchDlg=invalid,children:m.top.GetChildCount(),allocated:m.global.fixtureTask<>invalid,stopped:stopped}
end function

function HistorySearchSuggestions() as Object
    return []
end function
function RestoreSearchNavigation() as Boolean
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
    ' Representar el retiro de vista productivo, sin dependencias de Video.
    RetireSearchTask()
    m.searchViewScopeBound=false : m.searchQuery="" : m.searchPage=0
    m.items=[] : m.rawItems=[] : m.gridIdx=0 : m.rowOffset=0
    m.gridState="empty" : m.region="search_entry"
    RenderCategories() : RenderGrid()
end sub
sub ShowUiNotice(message as String)
    m.gridState = "error"
end sub
function Api_LicenseGone(detail as Dynamic) as Boolean
    return false
end function
function GRID_COLS() as Integer
    return 5
end function


function SearchButtonEvent(dialog as Object, value as Dynamic) as Object
    return {node:dialog,value:value,GetRoSGNode:SearchButtonEventNode,GetData:SearchButtonEventData}
end function
function SearchButtonEventNode() as Object
    return m.node
end function
function SearchButtonEventData() as Dynamic
    return m.value
end function

function SearchCloseEvent(dialog as Object, field as String, value as Dynamic) as Object
    return {node:dialog,field:field,value:value,GetField:SearchCloseEventField,GetRoSGNode:SearchButtonEventNode,GetData:SearchButtonEventData}
end function
function SearchCloseEventField() as String
    return m.field
end function
