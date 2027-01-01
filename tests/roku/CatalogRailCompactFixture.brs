function FindRailNode(id as String) as Object
    if m.nodes[id] = invalid then m.nodes[id] = {}
    return m.nodes[id]
end function
function ThemeFont(size as Integer, bold as Boolean) as Object
    return {size:size}
end function
sub RenderHeader()
    if m.checkFavoriteComposition = true then m.renderOrigins.Push(m.content.translation[0])
    m.headerRenders++
end sub
sub RenderCategories()
    if m.checkFavoriteComposition = true then m.renderOrigins.Push(m.content.translation[0])
    m.catRenders++
end sub
sub RenderGrid()
    if m.checkFavoriteComposition = true then m.renderOrigins.Push(m.content.translation[0])
    m.gridRenders++
end sub
sub RefreshFavCategoryLabel()
end sub
sub EnterContent()
    m.entered++
end sub
function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
sub Main()
    m.failures = 0
    m.NAV = [{id:"home"},{id:"vivo"},{id:"favs"},{id:"vod"},{id:"search"},{id:"history"},{id:"settings"}]
    m.navIdx = 0 : m.navCursor = m.NAV.Count()-1 : m.region = "nav"
    m.catIdx = 2 : m.gridIdx = 6 : m.rowOffset = 1 : m.pendingEnter = false
    m.railToggleFocused = false : m.railExtraContentWidth = 0
    m.player = {visible:false}
    m.content = {translation:[300,0]}
    m.top = {FindNode:FindRailNode,nodes:{railToggleFrame:{visible:false,frameWidth:0},railToggleBg:{width:0},railToggleLabel:{text:""},railToggleIcon:{translation:[0,0]}}}
    m.navRows = [] : m.navBgs = [] : m.navFocus = [] : m.navIcons = [] : m.navLabels = []
    for i = 0 to m.NAV.Count()-1
        m.navRows.Push({translation:[26,126+i*68]}) : m.navBgs.Push({width:248}) : m.navFocus.Push({}) : m.navIcons.Push({translation:[22,13]}) : m.navLabels.Push({width:180,translation:[62,0]})
    end for
    m.brandGroup = {}
    m.favList = []
    m.headerRenders = 0 : m.catRenders = 0 : m.gridRenders = 0 : m.entered = 0
    if CheckFavoriteComposition()
        CheckTypedFavoritesRail()
        print "FAILURES=";m.failures
        return
    end if
    if CheckSettingsRail()
        m.navIdx=5 : m.navCursor=5
        m.top.settingsOverlayVisible=true
        RenderRail()
        check_value("Settings selected without catalog selection",true,m.navBgs[6].blendColor=THEME_ACCENT() and m.navBgs[5].blendColor="0x00000000")
        check_value("Overlay never shows Home focus frame",true,not m.top.nodes.navFrame5.visible and not m.top.nodes.navFrame6.visible)
        check_value("Overlay preserves catalog context",true,m.navIdx=5 and m.navCursor=5 and m.catIdx=2 and m.gridIdx=6 and m.rowOffset=1)
        m.navCursor=3
        RenderRail()
        check_value("Rerender while overlay remains cannot select stale cursor",true,m.navBgs[6].blendColor=THEME_ACCENT() and m.navBgs[3].blendColor="0x00000000" and not m.top.nodes.navFrame3.visible)
        m.top.settingsOverlayVisible=false
        RenderRail()
        check_value("Close restores section selection and actual cursor",true,m.navBgs[5].blendColor=THEME_ACCENT() and m.top.nodes.navFrame3.visible and m.navBgs[6].blendColor="0x00000000")
        print "FAILURES=";m.failures
        return
    end if
    RenderRail()
    check_value("Visible navigation keeps original content origin",true,m.top.nodes.railBg.width=300 and m.content.translation[0]=300)
    Move("down")
    check_value("Down at last item never focuses an extra toggle",true,m.navCursor=m.NAV.Count()-1 and m.railToggleFocused<>true)
    check_value("Last navigation item retains the rectangular frame",true,m.top.nodes["navFrame"+m.navCursor.ToStr()].visible=true)
    Move("up")
    check_value("Up moves directly to the previous navigation item",true,m.navCursor=m.NAV.Count()-2 and m.entered=0)
    m.railCompactRequested=true
    for i=0 to m.NAV.Count()-1
        m.navIdx=i : m.navCursor=i
        RenderRail()
        allLabels=true
        for each lbl in m.navLabels
            if lbl.visible<>true then allLabels=false
        end for
        check_value("Fixed full rail keeps every label across section "+i.ToStr(),true,m.content.translation[0]=300 and m.railExtraContentWidth=0 and allLabels and m.brandGroup.visible=true)
    end for
    check_value("Rail retains catalog and scroll identities",true,m.catIdx=2 and m.gridIdx=6 and m.rowOffset=1 and m.entered=0)
    check_value("Back on ordinary navigation does not enter a section",true,not MoveBack() and m.entered=0)
    m.navIdx=0 : m.navCursor=2
    RenderRail()
    check_value("Favorite focus uses the common blue accent",true,m.navFocus[2].blendColor=THEME_ACCENT_LT() and m.navBgs[2].blendColor=THEME_ACCENT())
    m.navCursor=0
    RenderRail()
    check_value("Unfocused favorites use common neutral color",true,m.navIcons[2].blendColor=THEME_MUTED() and m.navLabels[2].color=THEME_TEXT())
    m.navCursor=2 : m.navLabels[2].text="Favoritos (100)"
    RenderRail()
    check_value("Favorite count retains two lines and full label",true,m.navLabels[2].wrap=true and m.navLabels[2].maxLines=2 and m.navLabels[2].visible and m.navLabels[1].visible)
    check_value("Icon and label fit the visible row",true,m.navIcons[2].translation[0]+28<=m.navLabels[2].translation[0] and m.navLabels[2].translation[0]+m.navLabels[2].width<=m.navBgs[2].width)
    print "FAILURES=";m.failures
end sub

function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
sub FavLoad(reload as Boolean)
    m.favoritesScope = CurrentWatchScope()
end sub
sub RetireCatalogItemTask()
    m.itemTask = invalid
end sub
function FavItems() as Object
    return [{channelCode:"channel",name:"Canal"}]
end function
function FavoriteVodRows(kind as String) as Object
    return [{contentId:kind,name:"Favorito"}]
end function
sub ApplyVodFilter(keepSelection as Boolean)
    m.items = m.rawItems
    m.gridState = "ready"
end sub
sub EnsureLiveChannelVisible()
end sub
sub MaybeEnterPending()
end sub
sub ClosePlayer(restore = true as Boolean)
    m.player.visible = false
    m.closeCalls++
end sub
sub CheckTypedFavoritesRail()
    m.navIdx = 2 : m.navCursor = 2 : m.region = "cats"
    m.categories = [{name:"Canales",favoriteKind:"live"},{name:"Películas",favoriteKind:"movie"},{name:"Series",favoriteKind:"series"}]
    m.catIdx = 1 : m.railCompactRequested = true : m.favoritesScope = CurrentWatchScope()
    m.closeCalls = 0
    RenderRail()
    m.checkFavoriteComposition = true
    m.renderOrigins = []
    ChooseCat(0)
    check_value("Favorite VOD to Live recomputes rail before any content paint",true,m.content.translation[0]=300 and FormatJson(m.renderOrigins)="[300,300,300]" and m.items[0].channelCode="channel" and m.favoriteShelfIndex=0)
    m.renderOrigins = []
    ChooseCat(2)
    check_value("Live to favorite series retains fixed rail origin before paint",true,m.content.translation[0]=300 and FormatJson(m.renderOrigins)="[300,300,300]" and m.items[0].contentId="series" and m.favoriteShelfIndex=2)
    check_value("Typed favorite transitions preserve scope and never start playback",true,m.favoriteShelfScope=CurrentWatchScope() and m.navIdx=2 and m.region="cats" and m.closeCalls=0 and not m.player.visible and m.entered=0)
end sub
