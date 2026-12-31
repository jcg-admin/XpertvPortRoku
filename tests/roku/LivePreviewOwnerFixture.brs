sub Main()
    m.failures = 0
    PreparePreview(false)
    list = m.items
    m.gridIdx = 1 : m.region = "grid"
    MakeLiveBrowser()
    CheckActiveCard("Browsing a different row keeps the active card", "Active", "FIRST CATEGORY", "active-logo", "Pantalla completa")
    listView = m.gridArea.children[1]
    activeBar = listView.children[3].children[1]
    focusedBar = listView.children[4].children[1]
    check_value("Browsing keeps the highlighted row separate from the playing channel", true, m.gridIdx = 1 and m.player.channelCode = "active" and activeBar.color = THEME_ACCENT_LT() and focusedBar.color = "0xFFFFFFFF")
    m.region = "preview"
    m.gridArea.children = []
    m.items = [list[1]]
    m.catIdx = 1 : m.gridIdx = 0
    MakeLiveBrowser()
    CheckActiveCard("The active card survives when its row is absent", "Active", "FIRST CATEGORY", "active-logo", "Vista previa activa")
    m.previewBtnIdx = 1
    Select_()
    check_value("Preview Favorite stores the active channel and its original category", true, m.favList.Count() = 1 and m.favList[0].channelCode = "active" and m.favList[0]._favColumnId = 10 and m.player.isFavorite)
    m.previewBtnIdx = 0
    Select_()
    check_value("Preview primary cannot retune or maximize against an absent playing row", true, not m.liveFullscreen and m.opened.Count() = 0 and m.player.channelCode = "active")
    m.items = list
    m.catIdx = 0 : m.gridIdx = 1
    Select_()
    check_value("Fullscreen retains the owner and aligns the index used by fullscreen actions", true, m.liveFullscreen and m.player.displayMode = "fullscreen" and m.gridIdx = 0 and m.opened.Count() = 0)
    m.gridIdx = 1
    m.region = "grid_fav"
    Select_()
    check_value("The list favorite action still targets the highlighted channel", true, m.favs.candidate <> invalid)
    m.gridIdx = 1
    m.region = "grid"
    m.opened = []
    Select_()
    check_value("Explicit list OK still targets the highlighted channel", true, m.opened.Count() = 1 and m.opened[0] = "candidate")
    PreparePreview(true)
    m.items = [{channelCode:"candidate",name:"Candidate",logo:"candidate-logo"}]
    m.catIdx = 1 : m.gridIdx = 0 : m.previewBtnIdx = 1
    Select_()
    check_value("Browsing a public category cannot favorite an active protected channel", 0, m.favList.Count())
    m.player.visible = false
    MakeLiveBrowser()
    card = m.gridArea.children[0]
    check_value("Without an active player the preview describes the selected candidate", true, HasCardText(card, "Candidate") and HasCardText(card, "Sintonizar canal") and card.children[3].uri = "candidate-logo")
    CheckPreviewPinOwnership()
    CheckPreviewCategoryLoading()
    CheckLiveEmptyAndError()
    CheckBackFromRetainedLiveStatus()
    CheckLiveCategorySearch()
    if IncludeLiveDialogOwnership() then CheckLiveDialogOwnership()
    CheckLiveSearchRestoredFocus()
    if IncludeLiveDesignFocus() then CheckLiveDesignFocus()
    if IncludeLiveNavigationOwner() then CheckLiveNavigationOwner()
    print "FAILURES="; m.failures
end sub
sub PreparePreview(protected as Boolean)
    m.NAV = [{id:"vivo"}] : m.navIdx = 0
    m.categories = [{id:10,name:"First category",adult:protected},{id:20,name:"Second category"}]
    m.catIdx = 0 : m.gridIdx = 0 : m.rowOffset = 0 : m.gridState = "ready"
    m.region = "preview" : m.previewBtnIdx = 2
    m.liveSearch = invalid : m.liveSearchDialog = invalid
    m.items = [{channelCode:"active",name:"Active",logo:"active-logo"},{channelCode:"candidate",name:"Candidate",logo:"candidate-logo"}]
    m.player = {} : m.content = {} : m.rail = {} : m.liveCatOverlay = {}
    m.gridArea = {children:[],CreateChild:MakeNode,CallFunc:CaptureCatalogState}
    m.favs = {} : m.favList = [] : m.opened = []
    m.favoritesScope = CurrentWatchScope()
    m.favoritesPersistenceSuspended = false
    m.recoveryGeneration = 0 : m.recoveryInternal = false
    PlayLiveItem(0, false)
end sub
sub CheckActiveCard(label as String, name as String, category as String, logo as String, action as String)
    card = m.gridArea.children[0]
    check_value(label, true, HasCardText(card, name) and HasCardText(card, category) and HasCardText(card, action) and not HasCardText(card, "Sintonizar canal") and card.children[3].uri = logo)
end sub
function HasCardText(card as Object, value as String) as Boolean
    for each child in card.children
        if child.text = value then return true
    end for
    return false
end function
function MakeNode(kind as String) as Object
    node = {kind:kind,children:[],CreateChild:MakeNode,CallFunc:CaptureCatalogState}
    m.children.Push(node)
    return node
end function
sub SetupPoster(node as Object, item as Dynamic, x as Integer, y as Integer, mode as String)
    if Type(item) = "roAssociativeArray" then node.uri = item.logo else node.uri = item
end sub
sub SetupGridPoster(node as Object, item as Dynamic, width as Integer, height as Integer, mode as String)
    SetupPoster(node,item,width,height,mode)
end sub
function FirstImageUrl(item as Object) as String
    return item.logo
end function
function ThemeFont(size as Integer, bold as Boolean) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function IsValidStr(value as String) as Boolean
    return value <> ""
end function
function CategoryDisplayName(cat as Object) as String
    return cat.name
end function
function IsFavCat(cat as Object) as Boolean
    return false
end function
function IsCatAdult(cat as Object) as Boolean
    return cat.adult = true
end function
function CoerceInteger(value as Dynamic) as Integer
    return Int(value)
end function
function IsChannelFav(item as Object) as Boolean
    return m.favs[ItemCode(item)] <> invalid
end function
function IsViewingFavorites(section as String) as Boolean
    return false
end function
function LiveStableId(item as Object) as String
    return item.channelCode
end function
function LiveProviderId() as String
    return "synthetic"
end function
sub OpenItem(index as Integer)
    m.opened.Push(m.items[index].channelCode)
end sub
sub RecoveryCancel()
end sub
sub RecoveryWatch(kind as String, seconds as Integer)
end sub
sub HistoryAdd(item as Object, kind as String)
end sub
function FavSave(candidate = invalid as Dynamic, removedCode = invalid as Dynamic) as Boolean
    return true
end function
sub RefreshFavCategoryLabel()
end sub
sub ShowUiNotice(message as String)
end sub
sub RenderRail()
end sub
sub RenderCategories()
end sub
sub RenderHeader()
end sub
sub ClearGridArea()
    m.gridArea.children = []
end sub
sub MakeLockedState()
end sub
sub MakeNoHevcState()
end sub
sub MakeTileGrid(poster as Boolean)
end sub
function IsVodFilterContext() as Boolean
    return false
end function
function VisRows() as Integer
    return 2
end function

sub CheckPreviewPinOwnership()
    PreparePreview(true)
    m.adultUnlocked = false
    m.previewBtnIdx = 0
    MakeLiveBrowser()
    card = m.gridArea.children[0]
    check_value("Revoked authorization exposes neither fullscreen nor a favorite action", true, HasCardText(card, "Vista previa activa") and HasCardText(card, "Favorito no disponible"))
    Select_()
    check_value("A formerly authorized adult category cannot promote after PIN is revoked", true, not m.liveFullscreen and m.opened.Count() = 0)
    PreparePreview(false)
    replacement = {channelCode:"active",name:"Replacement",isLock:true}
    m.items = [replacement]
    m.adultUnlocked = false
    m.previewBtnIdx = 0
    Select_()
    m.previewBtnIdx = 1
    Select_()
    check_value("A locked replacement row with the same code blocks fullscreen and favorites", true, not m.liveFullscreen and m.opened.Count() = 0 and m.favList.Count() = 0)
    PreparePreview(false)
    m.livePreviewOwner = invalid
    MakeLiveBrowser()
    check_value("Missing favorite owner does not promise an action", true, HasCardText(m.gridArea.children[0], "Favorito no disponible"))
end sub

sub CaptureCatalogState(name as String, model as Object)
    m.state = model.state
end sub

sub CheckPreviewCategoryLoading()
    PreparePreview(false)
    m.gridIdx = 1 : m.catIdx = 1 : m.gridState = "loading"
    RenderGrid()
    preview = m.gridArea.children[0]
    check_value("Pending category preserves active identity and never projects the stale candidate", true, HasCardText(preview, "Active") and HasCardText(preview, "FIRST CATEGORY") and not HasCardText(preview, "Candidate") and m.gridIdx = 1)
    pending = m.gridArea.children.Peek()
    check_value("Pending state exposes no stale preview controls or channel rows", true, m.gridArea.children.Count() = 2 and pending.text = "Cargando canales…" and not HasCardText(preview, "Pantalla completa") and not HasCardText(preview, "Agregar favorito"))
    PreparePreview(true)
    m.adultUnlocked = false
    m.catIdx = 1 : m.gridState = "loading"
    RenderGrid()
    check_value("A revoked protected preview does not project its metadata during loading", true, m.gridArea.children.Count() = 1 and m.gridArea.children[0].state = "loading")
end sub

sub LoadItemsForCurrentCategory()
    m.retries.Push(m.catIdx)
end sub

sub CheckLiveEmptyAndError()
    PreparePreview(false)
    m.vodDetailMode = ""
    m.player.menuOpen = false
    m.region = "grid" : m.catIdx = 1 : m.gridIdx = 0 : m.gridState = "empty"
    m.items = []
    RenderGrid()
    card = m.gridArea.children[0]
    status = m.gridArea.children.Peek()
    check_value("Empty live category retains the public active card and suggests another category", true, HasCardText(card, "Active") and status.text = "No hay canales en esta categoría. Prueba con otra.")
    m.gridState = "error" : m.gridErrorScope = "channelList"
    RenderGrid()
    card = m.gridArea.children[0]
    status = m.gridArea.children.Peek()
    check_value("Category error retains active identity and advertises the actual retry key", true, HasCardText(card, "Active") and status.text = "No pudimos cargar los canales. Presiona OK para reintentar." and not HasCardText(card, "Pantalla completa"))
    m.retries = []
    handled = HandleRemoteKey("OK")
    check_value("Remote OK retries only the current category and never tunes stale rows", true, handled and FormatJson(m.retries) = "[1]" and m.opened.Count() = 0 and m.player.channelCode = "active")
    m.region = "preview" : m.previewBtnIdx = 0
    m.items = [{channelCode:"active",name:"Active"}]
    HandleRemoteKey("OK")
    check_value("Non-ready preview does not act on cached matching rows", true, not m.liveFullscreen and m.opened.Count() = 0)
    PreparePreview(true)
    m.adultUnlocked = false
    m.region = "grid" : m.catIdx = 1 : m.gridState = "error" : m.gridErrorScope = "channelList"
    RenderGrid()
    check_value("A revoked protected preview remains on the normal catalog error path", true, m.gridArea.children.Count() = 1 and m.gridArea.children[0].state = "error")
end sub

sub CheckBackFromRetainedLiveStatus()
    PreparePreview(false)
    m.vodDetailMode = "" : m.player.menuOpen = false
    m.region = "grid" : m.catIdx = 1 : m.liveCatCursor = 0 : m.navCursor = 0
    m.gridState = "empty" : m.items = []
    HandleRemoteKey("back")
    check_value("Back from an empty Live category focuses the current category picker row", true, m.region = "cats" and m.liveCatCursor = 1 and m.player.channelCode = "active")
    HandleRemoteKey("up")
    check_value("The category picker can browse another category without tuning", true, m.region = "cats" and m.liveCatCursor = 0 and m.opened.Count() = 0)
    m.region = "grid" : m.gridState = "error" : m.gridErrorScope = "channelList"
    HandleRemoteKey("back")
    firstBack = m.region = "cats" and m.liveCatCursor = 1
    HandleRemoteKey("back")
    check_value("Two Back presses from a Live category error reach the sidebar without a loop", true, firstBack and m.region = "nav" and m.player.channelCode = "active")
end sub

sub CheckLiveCategorySearch()
    PreparePreview(false)
    m.region = "grid" : m.gridIdx = 0
    HandleRemoteKey("up")
    check_value("First Live row Up focuses local channel search without tuning", true,m.region = "live_search" and m.player.channelCode = "active" and m.opened.Count() = 0)
    m.top = {GetScene:LiveSearchScene,SetFocus:LiveSearchFocus,focus:false}
    m.top.globalScene = {}
    HandleRemoteKey("OK")
    dlg = m.liveSearchDialog.node
    dlg.text = "CAND"
    OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
    OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("Accepted local query preserves full catalog and selects sole match", true,m.items.Count() = 2 and m.gridIdx = 1 and m.region = "grid" and m.liveSearch.query = "CAND")
    check_value("Local filter leaves playing channel and prior tuning untouched", true,m.player.channelCode = "active" and m.opened.Count() = 0 and m.top.focus)
    HandleRemoteKey("down")
    check_value("Down does not retune or select beyond last matching channel", true,m.gridIdx = 1 and m.opened.Count() = 0)
    HandleRemoteKey("OK")
    check_value("Explicit OK alone opens matching original channel index", true,m.opened.Count() = 1 and m.opened[0] = "candidate")
    HandleRemoteKey("up")
    HandleRemoteKey("OK")
    dlg = m.liveSearchDialog.node
    check_value("Reopening keyboard retains prior query", "CAND",dlg.text)
    dlg.text = "ignored"
    OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:1,GetData:LiveSearchButton})
    OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("Cancel preserves accepted query and active preview", true,m.liveSearch.query = "CAND" and m.player.channelCode = "active")
    HandleRemoteKey("back")
    check_value("Back restores original list selection without retuning", true,m.region = "grid" and m.gridIdx = 0 and m.liveSearch.query = "" and m.items.Count() = 2 and m.player.channelCode = "active")
    ApplyLiveCategorySearch("missing")
    check_value("No matches retains underlying rows and explicit edit focus", true,m.region = "live_search" and m.items.Count() = 2 and LiveCategorySearchProjection().rows.Count() = 0 and m.opened.Count() = 1)
    HandleRemoteKey("OK")
    dlg = m.liveSearchDialog.node
    dlg.text = "foreign"
    m.catIdx = 1
    OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
    OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("Late keyboard result cannot replace another category search", true,m.liveSearch.query = "missing" and not LiveCategorySearchActive() and m.player.channelCode = "active")
    m.catIdx = 0
    HandleRemoteKey("OK")
    oldDlg = m.liveSearchDialog.node
    oldDlg.text = "old scope"
    RetireLiveCategorySearchDialog()
    m.liveSearch = invalid
    m.testScope = "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    HandleRemoteKey("OK")
    newDlg = m.liveSearchDialog.node
    check_value("Replacement scope search has no inherited text", true,newDlg.text = "" and oldDlg.close = true and oldDlg.detached = 2)
    OnLiveCategorySearchButton({node:oldDlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
    OnLiveCategorySearchClosed({node:oldDlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("Old dialog callbacks never accept or retire the replacement owner", true,m.liveSearchDialog.node.IsSameNode(newDlg) and not m.liveSearchDialog.accepted and not newDlg.close)
    newDlg.text = "active"
    OnLiveCategorySearchButton({node:newDlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
    OnLiveCategorySearchClosed({node:newDlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("New scope keyboard admits only new text and restores input focus", true,m.liveSearchDialog = invalid and m.liveSearch.query = "active" and m.gridIdx = 0 and m.top.focus and newDlg.detached = 2)
end sub

function MakeLiveSearchKeyboard() as Object
    if m.keyboardSeq = invalid then m.keyboardSeq = 0
    m.keyboardSeq++
    return {text:"",ObserveField:LiveSearchObserve,UnobserveField:LiveSearchUnobserve,IsSameNode:LiveSearchSameNode,token:m.keyboardSeq,close:false,detached:0}
end function
function LiveSearchObserve(field as String, callback as String) as Boolean
    return true
end function
sub LiveSearchUnobserve(field as String)
    m.detached++
end sub
function LiveSearchSameNode(other as Object) as Boolean
    return m.token = other.token
end function
function LiveSearchScene() as Object
    return m.globalScene
end function
sub LiveSearchFocus(value as Boolean)
    m.focus = value
end sub
function LiveSearchNode() as Object
    return m.node
end function
function LiveSearchButton() as Integer
    return m.button
end function

sub CheckLiveSearchRestoredFocus()
    m.testScope = invalid
    PreparePreview(false)
    m.top = {GetScene:LiveSearchScene,SetFocus:LiveSearchFocus,focus:false,globalScene:{}}
    ApplyLiveCategorySearch("candidate")
    m.gridIdx = 0 : m.region = "grid"
    m.gridArea.children = []
    MakeLiveBrowser()
    list = m.gridArea.children[1]
    searchFocused = false
    for each child in list.children
        if child.kind = "FocusFrame" and child.translation <> invalid
            if child.translation[0] = 218 and child.translation[1] = 2 and child.frameWidth = 178 and child.frameHeight = 30 then searchFocused = true
        end if
    end for
    check_value("Restored nonmatching base row renders search focus without changing owner", true,searchFocused and m.gridIdx = 0 and m.region = "grid" and m.player.channelCode = "active" and m.opened.Count() = 0)
    HandleRemoteKey("OK")
    dialogOpened = m.liveSearchDialog <> invalid
    check_value("OK on rendered search focus opens keyboard directly without tuning", true,dialogOpened and m.gridIdx = 0 and m.opened.Count() = 0)
    if dialogOpened
        dlg = m.liveSearchDialog.node
        OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:1,GetData:LiveSearchButton})
        OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    end if
    HandleRemoteKey("down")
    check_value("Down from reconciled search focus selects first match only", true,m.gridIdx = 1 and m.region = "grid" and m.player.channelCode = "active" and m.opened.Count() = 0)
end sub

function LiveSearchClosedValue() as Boolean
    return m.closed
end function

sub CheckLiveDialogOwnership()
    m.testScope = invalid
    PreparePreview(false)
    m.region = "grid" : m.gridIdx = 0
    m.top = {GetScene:LiveSearchScene,SetFocus:LiveSearchFocus,focus:false,globalScene:{}}
    HandleRemoteKey("up")
    HandleRemoteKey("OK")
    dlg = m.liveSearchDialog.node
    OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:false,GetData:LiveSearchClosedValue})
    check_value("Nonterminal keyboard notification cannot retire the active owner",true,m.liveSearchDialog <> invalid and dlg.detached = 0 and not m.top.focus)
    ' Reopen only if the defective implementation prematurely retired it.
    if m.liveSearchDialog = invalid then HandleRemoteKey("OK")
    dlg = m.liveSearchDialog.node
    dlg.text = "candidate"
    OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
    replacement = MakeLiveSearchKeyboard()
    m.top.globalScene.dialog = replacement
    m.top.focus = false
    OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    check_value("Replaced keyboard cannot steal focus or commit stale filter",true,m.liveSearchDialog = invalid and m.top.globalScene.dialog.IsSameNode(replacement) and not m.top.focus and not LiveCategorySearchActive())

    PreparePreview(false)
    m.fixtureNoWatchScope = true
    m.fixturePortalContext = "provider-one"
    m.region = "grid"
    m.top = {GetScene:LiveSearchScene,SetFocus:LiveSearchFocus,focus:false,globalScene:{}}
    HandleRemoteKey("up")
    check_value("Direct access Live catalog offers local search without persistence identity",true,m.region = "live_search")
    ApplyLiveCategorySearch("candidate")
    check_value("Direct access filters existing channels without tuning",true,LiveCategorySearchActive() and m.gridIdx = 1 and m.items.Count() = 2 and m.opened.Count() = 0)
    HandleRemoteKey("up")
    HandleRemoteKey("OK")
    owner = m.liveSearchDialog
    check_value("Direct access keyboard is owned by current provider",true,owner<>invalid)
    if owner<>invalid
        dlg = owner.node
        dlg.text = "active"
    end if
    m.fixturePortalContext = "provider-two"
    check_value("Different technical provider cannot inherit prior category query",true,not LiveCategorySearchActive())
    m.top.focus = false
    if owner<>invalid
        OnLiveCategorySearchButton({node:dlg,GetRoSGNode:LiveSearchNode,button:0,GetData:LiveSearchButton})
        OnLiveCategorySearchClosed({node:dlg,GetRoSGNode:LiveSearchNode,closed:true,GetData:LiveSearchClosedValue})
    end if
    check_value("Retired provider keyboard cannot publish text or reclaim focus",true,m.liveSearchDialog=invalid and not LiveCategorySearchActive() and not m.top.focus)
    m.fixturePortalUnavailable = true
    ApplyLiveCategorySearch("active")
    check_value("Unavailable provider context cannot start an owned filter",true,not LiveCategorySearchActive())
    m.fixtureNoWatchScope = false
    m.fixturePortalContext = invalid
    m.fixturePortalUnavailable = false
end sub

function CountLiveFocus(group as Object, width as Integer, height as Integer) as Integer
    result = 0
    for each child in group.children
        if child.kind = "FocusFrame" and child.frameWidth = width and child.frameHeight = height then result++
    end for
    return result
end function

sub CheckLiveDesignFocus()
    PreparePreview(false)
    m.region = "preview" : m.previewBtnIdx = 0
    MakeLiveBrowser()
    card = m.gridArea.children[0]
    check_value("Primary action has a single rectangular control focus",1,CountLiveFocus(card,332,56))
    check_value("Preview focus preserves active channel and labelled fullscreen action",true,m.opened.Count() = 0 and m.player.channelCode = "active" and HasCardText(card,"Pantalla completa"))
    m.gridArea.children = []
    m.region = "grid" : m.gridIdx = 1
    MakeLiveBrowser()
    list = m.gridArea.children[1]
    row = list.children[4]
    check_value("Focused channel row owns one rectangular control focus",1,CountLiveFocus(row,400,64))
    check_value("Playing channel does not acquire browsing focus",0,CountLiveFocus(list.children[3],400,64))
    m.gridArea.children = []
    m.region = "grid_fav" : m.favs.candidate = true
    MakeLiveBrowser()
    row = m.gridArea.children[1].children[4]
    check_value("Focused favorite uses the same rectangular focus component",1,CountLiveFocus(row,62,64))
    darkGold = false
    for each child in row.children
        if child.color = "0x2E2410FF" or child.color = "0x382B0FFF" or child.color = "0x362A10FF" then darkGold = true
    end for
    check_value("No brown or gold surface indicates favorite focus",false,darkGold)
    m.gridArea.children = []
    m.region = "live_search"
    MakeLiveBrowser()
    list = m.gridArea.children[1]
    check_value("Search control uses a rectangular focus component",1,CountLiveFocus(list,178,30))
end sub


sub CheckLiveNavigationOwner()
    PreparePreview(false)
    check_value("Live catalog grants navigation hints to the owned player",true,m.player.liveNavigationAvailable = true)
    m.NAV = [{id:"search"}]
    PlayLiveItem(0, true)
    check_value("Direct live playback does not advertise catalog navigation",true,m.player.liveNavigationAvailable = false)
    m.NAV = [{id:"vivo"}]
    PlayLiveItem(0, true)
    check_value("A new live catalog owner restores navigation hints",true,m.player.liveNavigationAvailable = true)
end sub
