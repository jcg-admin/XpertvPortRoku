function NewVisual(kind as String) as Object
    return {kind:kind, children:[], CreateChild:CreateVisual, GetChildren:VisualChildren, RemoveChildren:RemoveVisuals, CallFunc:RecordClear}
end function
function CreateVisual(kind as String) as Object
    child = NewVisual(kind)
    m.children.Push(child)
    return child
end function
function VisualChildren(count as Integer, start as Integer) as Object
    return m.children
end function
sub RemoveVisuals(children as Object)
    m.children = []
end sub
sub RecordClear(name as String, model as Object)
    if name = "PresentCatalogState" then m.clearState = model.state
end sub
function ThemeFont(size as Integer, bold as Boolean) as String
    return "fixture-font"
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub SetupPoster(node as Object, entry as Dynamic, width as Integer, height as Integer, mode as String)
end sub
sub SetupGridPoster(node as Object, item as Dynamic, width as Integer, height as Integer, mode as String, owner = invalid as Dynamic, external = false as Boolean)
    SetupPoster(node,item,width,height,mode)
end sub
function IsVodFilterContext() as Boolean
    return false
end function
function FindVisual(node as Object, kind as String, text as String) as Dynamic
    for each child in node.children
        if child.kind = kind and (text = "" or child.text = text) then return child
        result = FindVisual(child, kind, text)
        if result <> invalid then return result
    end for
    return invalid
end function
function HasLiveLoadingCard(view as Object) as Boolean
    if view.children.Count() <> 1 then return false
    panel = view.children[0]
    spinner = FindVisual(panel, "LoadingIndicator", "")
    return panel.translation[0] >= 40 and panel.translation[1] >= 146 and spinner <> invalid and spinner.control = "start"
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"vivo", label:"TV en vivo"}, {id:"home", label:"Inicio"}]
    m.navIdx = 0
    m.categories = []
    m.catIdx = 0
    m.items = []
    m.rawItems = []
    m.gridState = "loading"
    m.seriesMode = false
    m.uiNotice = ""
    for each key in ["hardwareLabel", "hardwareSummary", "eyebrow", "sectionTitle", "titleAccent",
                     "sectionSub", "catRow", "gridArea"]
        m[key] = NewVisual("fixture")
    end for
    RenderHeader()
    check_value("Live preserves device summary and hides duplicate loading text", true,
                m.hardwareSummary.visible and m.sectionSub.visible = false)
    m.uiNotice = "Aviso de compatibilidad"
    RenderHeader()
    check_value("Live notices use a left band below the hardware summary", true,
                m.sectionSub.visible and m.sectionSub.translation[1] >= 88 and m.sectionSub.width <= 1044 and m.sectionSub.height <= 26 and m.sectionSub.text = m.uiNotice)
    m.navIdx = 1
    RenderHeader()
    check_value("Leaving Live restores shared header dimensions", true,
                m.sectionSub.width = 1200 and m.sectionSub.height = 30)
    m.navIdx=0
    m.gridState="ready"
    m.uiNotice=""
    m.liveItemsPartial=true
    RenderHeader()
    check_value("Partial channel status remains visible in the live header",true,m.sectionSub.visible and Instr(1,m.sectionSub.text,"Canales parciales")=1)
    m.liveColumnsPartial=true
    RenderHeader()
    check_value("Partial category status distinguishes category renewal from channel renewal",true,Instr(1,m.sectionSub.text,"Categorías parciales")=1)
    m.uiNotice="Aviso prioritario"
    RenderHeader()
    check_value("Transient user feedback is not hidden by partial catalog status",m.uiNotice,m.sectionSub.text)
    m.uiNotice=""
    m.gridState="error"
    RenderHeader()
    check_value("Actual error takes precedence over earlier partial status","Error de señal",m.sectionSub.text)
    m.liveColumnsPartial=false : m.liveItemsPartial=false

    m.top = NewVisual("CatalogStateView")
    PresentCatalogState({state:"loading", isLive:true, tileHeight:120, visibleRows:2})
    check_value("Live loading stays below the header and does not draw catalog skeletons", true, HasLiveLoadingCard(m.top))
    check_value("Live loading uses a specific message", true, FindVisual(m.top, "Label", "Cargando canales…") <> invalid)
    spinner = FindVisual(m.top, "LoadingIndicator", "")
    PresentCatalogState({state:"empty", isLive:true, isHistory:false, isFavorites:false})
    if spinner = invalid
        check_value("Leaving loading stops the owned indicator", true, false)
    else
        check_value("Leaving loading stops the owned indicator", true,
                    spinner.control = "stop" and FindVisual(m.top, "LoadingIndicator", "") = invalid)
    end if

    owner = m.gridArea.CreateChild("CatalogStateView")
    m.activeLiveLoadingView = owner
    if IncludeFavoriteIconStates() then m.homeOverviewHeroFrame = m.gridArea.CreateChild("FocusFrame")
    ClearGridArea()
    check_value("Grid retires the loading component before removing it", true,
                m.activeLiveLoadingView = invalid and owner.clearState = "clear" and m.gridArea.children.Count() = 0)
    if IncludeFavoriteIconStates() then check_value("Retiring the grid releases the detached hero focus node",true,m.homeOverviewHeroFrame=invalid)

    live = {categoryStatus:"", activePreview:false, canExpandPreview:false, canFavoritePreview:false,
            playingCode:"", previewTitle:"Canal de prueba", previewArtwork:"", isFavorite:false,
            gridIdx:0, previewCategory:"Prueba", buttonCount:2, region:"preview", previewBtnIdx:0,
            categoryName:"Prueba", rows:[], favoriteSection:false, rowOffset:0, playerVisible:false}
    frame = NewVisual("Group")
    RenderLiveBrowser(frame, live)
    check_value("Untuned preview explains its state and retains explicit tuning", true,
                FindVisual(frame, "Label", "Vista previa sin sintonizar") <> invalid and FindVisual(frame, "Label", "Sintonizar canal") <> invalid)
    frame = NewVisual("Group")
    live.activePreview = true
    live.categoryStatus = "loading"
    RenderLiveBrowser(frame, live)
    check_value("Retained preview does not become untuned while retrieving another category", true,
                FindVisual(frame, "Label", "Vista previa sin sintonizar") = invalid and FindVisual(frame, "Label", "EN VIVO") <> invalid and FindVisual(frame, "Label", "Cargando canales…") <> invalid)
    if IncludeFavoriteTabBands() then CheckFavoriteTabBands()
    if IncludeFavoriteIconStates() then CheckFavoriteIconStates()
    print "FAILURES=";m.failures
end sub
function VodPartialPageNotice() as String
    return ""
end function

sub RenderLiveCategories()
end sub
sub CheckFavoriteTabBands()
    m.NAV = [{id:"favs",label:"Favoritos"}]
    m.navIdx=0
    m.categories=[{name:"Canales",favoriteKind:"live"},{name:"Películas",favoriteKind:"movie"},{name:"Series",favoriteKind:"series"}]
    m.catIdx=0 : m.region="cats" : m.items=[] : m.rawItems=[]
    m.gridState="empty" : m.uiNotice=""
    m.liveCatOverlay=NewVisual("fixture")
    m.hardwareCompat1=NewVisual("Label") : m.hardwareCompat1.visible=true
    m.hardwareCompat2=NewVisual("Label") : m.hardwareCompat2.visible=true
    RenderHeader() : RenderCategories()
    chipNode=m.catRow.children[0]
    focus=chipNode.children[0]
    top=m.catRow.translation[1]+chipNode.translation[1]+focus.translation[1]
    bottom=top+focus.frameHeight
    summaryBottom=26+m.sectionSub.translation[1]+m.sectionSub.height
    check_value("Favorite channel summary ends before the focused tab in FHD",true,summaryBottom < top and summaryBottom*2/3 < top*2/3)
    check_value("Favorite tabs end before the preview border in HD and FHD",true,bottom < 142 and bottom*2/3 < 142*2/3)
    check_value("Favorite channel keeps the compact hardware indicators but not overlapping advisory bands",true,m.hardwareSummary.visible and m.hardwareCompat1.visible=false and m.hardwareCompat2.visible=false)
    check_value("Favorite channel has all three tabs with one focused category",true,m.catRow.children.Count()=3 and focus.kind="FocusFrame" and m.catRow.children[1].children[0].kind="Poster")
    m.gridState="ready"
    m.items=[{channelCode:"fixture"}]
    m.favList=[]
    RenderHeader() : RenderCategories()
    check_value("Populated channel favorites preserve summary separation",true,Instr(1,m.sectionSub.text,"1 canal")=1 and 26+m.sectionSub.translation[1]+m.sectionSub.height < m.catRow.translation[1])
    m.gridState="empty" : m.items=[]
    m.catIdx=1
    RenderHeader() : RenderCategories()
    check_value("Movie favorites keep their own title, standard grid and tab focus",true,m.sectionTitle.visible and m.gridArea.translation[1]=250 and m.catRow.translation[1]=160 and m.catRow.children[1].children[0].kind="FocusFrame")
    m.catIdx=2
    RenderHeader() : RenderCategories()
    check_value("Series favorites retain a distinct selected tab without the live geometry",true,m.sectionTitle.visible and m.gridArea.translation[1]=250 and m.catRow.children[2].children[0].kind="FocusFrame")
    check_value("VOD favorites do not show the live hardware summary",false,m.hardwareSummary.visible)
    m.NAV=[{id:"vivo",label:"TV en vivo"}]
    m.categories=[] : m.catIdx=0
    RenderHeader() : RenderCategories()
    check_value("Returning to Live restores both hardware advisory bands and hides the favorites rail",true,m.hardwareSummary.visible and m.hardwareCompat1.visible and m.hardwareCompat2.visible and not m.catRow.visible)

end sub

function CurrentWatchScope() as String
    return "v1:"+String(64,"a")
end function
function FindFavoriteVisual(node as Object, kind as String, width as Integer, x as Integer, y as Integer) as Dynamic
    for each child in node.children
        if child.kind = kind and child.width = width and child.translation <> invalid
            if child.translation[0] = x and child.translation[1] = y then return child
        end if
        found = FindFavoriteVisual(child,kind,width,x,y)
        if found <> invalid then return found
    end for
    return invalid
end function
sub CheckFavoriteIconStates()
    live = {categoryStatus:"",activePreview:true,canExpandPreview:true,canFavoritePreview:true,
        playingCode:"channel",previewTitle:"Canal",previewArtwork:"",isFavorite:false,gridIdx:0,
        previewCategory:"Prueba",buttonCount:2,region:"preview",previewBtnIdx:1,categoryName:"Prueba",
        rows:[{channelCode:"channel",name:"Canal"}],favorites:{},favoriteSection:false,rowOffset:0,playerVisible:true}
    frame=NewVisual("Group")
    RenderLiveBrowser(frame,live)
    icon=FindFavoriteVisual(frame,"Poster",24,396,726)
    check_value("Focused preview keeps an unselected favorite hollow",true,icon<>invalid and icon.uri="pkg:/images/ui/star_outline.png")
    live.region="grid_fav"
    frame=NewVisual("Group")
    RenderLiveBrowser(frame,live)
    icon=FindFavoriteVisual(frame,"Poster",28,423,18)
    check_value("Focused grid favorite remains hollow until selected",true,icon<>invalid and icon.uri="pkg:/images/ui/star_outline.png")
    live.isFavorite=true
    live.favorites={channel:true}
    frame=NewVisual("Group")
    RenderLiveBrowser(frame,live)
    icon=FindFavoriteVisual(frame,"Poster",28,423,18)
    check_value("Selected grid favorite uses a filled blue star",true,icon<>invalid and icon.uri="pkg:/images/ui/star_gold.png")
    m.liveCatOverlay=NewVisual("Group")
    m.fullPanelMode="channels" : m.fullPanelWidth=640 : m.fullPanelCursor=0
    m.fullPanelFavFocus=true : m.gridIdx=0 : m.catIdx=0
    m.NAV=[{id:"vivo"}] : m.navIdx=0
    m.categories=[{name:"Prueba"}] : m.items=live.rows
    m.favoritesScope=CurrentWatchScope() : m.favs={}
    RenderFullLivePanel()
    icon=FindFavoriteVisual(m.liveCatOverlay,"Poster",28,557,18)
    check_value("Fullscreen focus does not falsely mark a favorite",true,icon<>invalid and icon.uri="pkg:/images/ui/star_outline.png")
    m.favs={channel:true} : m.fullPanelFavFocus=false
    RenderFullLivePanel()
    cell=FindFavoriteVisual(m.liveCatOverlay,"Rectangle",58,542,0)
    icon=FindFavoriteVisual(m.liveCatOverlay,"Poster",28,557,18)
    check_value("Selected unfocused favorite keeps a blue background",true,cell<>invalid and cell.color=ThemeSecondarySurfaceColor() and icon<>invalid and icon.uri="pkg:/images/ui/star_gold.png")
end sub
