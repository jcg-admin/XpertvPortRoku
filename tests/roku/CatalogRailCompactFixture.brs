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
    RenderRail()
    check_value("Expanded rail remains original content origin", true,m.top.nodes.railBg.width = 300 and m.content.translation[0] = 300)
    Move("down")
    check_value("Down after last row focuses explicit menu toggle", true,m.railToggleFocused = true and m.top.nodes.railToggleFrame.visible = true and m.navCursor = m.NAV.Count()-1)
    if m.railToggleFocused = true then Select_()
    check_value("OK compacts the actual catalog rail", true,m.top.nodes.railBg.width = 152 and m.content.translation[0] = 152 and m.top.nodes.railToggleLabel.text = "Ampliar")
    check_value("Focused compact toggle shows icon and action",true,m.top.nodes.railToggleIcon.translation[0] = 6 and m.top.nodes.railToggleLabel.visible = true)
    Move("up")
    check_value("Unfocused compact toggle centers its icon",true,m.top.nodes.railToggleIcon.translation[0] = 54 and m.top.nodes.railToggleLabel.visible = false)
    check_value("Compact hides labels outside the focused row",true,m.navLabels[0].visible = false and m.navLabels[m.navCursor].visible = true)
    check_value("Focused compact icon and label fit without overlap",true,m.navIcons[m.navCursor].translation[0]+28 <= m.navLabels[m.navCursor].translation[0] and m.navLabels[m.navCursor].translation[0]+m.navLabels[m.navCursor].width <= m.navBgs[m.navCursor].width)
    Move("up")
    check_value("Moving focus transfers the compact label only",true,m.navLabels[m.navCursor].visible = true and m.navLabels[m.navCursor+1].visible = false and m.navIdx = 0 and m.entered = 0)
    Move("down")
    Move("down")
    check_value("Compact adds usable category and tile space",true,m.railExtraContentWidth=148 and m.content.translation[0]+40+1520+m.railExtraContentWidth <= 1920)
    check_value("Toggle and row frames fit their actual background",true,m.top.nodes.railToggleFrame.frameWidth=m.top.nodes.railToggleBg.width and m.top.nodes.navFrame0.frameWidth=m.navBgs[0].width and not m.top.nodes.navFrame0.visible)
    check_value("Compact retains panel and selection identities",true,m.navIdx=0 and m.catIdx=2 and m.gridIdx=6 and m.rowOffset=1 and m.entered=0)
    if m.railToggleFocused = true then Select_()
    check_value("Second OK restores expanded geometry and labels",true,m.top.nodes.railBg.width=300 and m.content.translation[0]=300 and m.navLabels[0].translation[0]=62)
    check_value("Expanded toggle pairs a menu icon with its label",true,m.top.nodes.railToggleIcon.translation[0] = 14 and m.top.nodes.railToggleLabel.visible = true)
    if m.railToggleFocused = true then Select_()
    m.navIdx = 1
    RenderRail()
    check_value("Live retains full rail and absolute content origin",true,m.top.nodes.railBg.width=300 and m.content.translation[0]=300 and m.top.nodes.railToggleLabel.text="Menú fijo")
    check_value("Live disables compact focus and keeps no added content width", true,m.railExtraContentWidth=0 and not m.railToggleFocused and not m.top.nodes.railToggleFrame.visible)
    m.navIdx=2
    RenderRail()
    check_value("Hybrid favorites keeps Live layout",true,m.top.nodes.railBg.width=300 and m.content.translation[0]=300)
    m.navIdx=3
    RenderRail()
    check_value("Returning to VOD restores compact preference",true,m.top.nodes.railBg.width=152 and m.content.translation[0]=152)
    m.railToggleFocused=true
    check_value("Back from toggle restores last navigation row",true,MoveBack() and m.railToggleFocused=false and m.navCursor=m.NAV.Count()-1)
    check_value("Back on toggle does not unexpectedly open a section",0,m.entered)
    m.navIdx = 0 : m.navCursor = 2 : m.railToggleFocused = false
    RenderRail()
    check_value("Favorite focus uses the same blue interaction token",true,m.navFocus[2].blendColor=THEME_ACCENT_LT() and m.navBgs[2].blendColor=THEME_ACCENT())
    m.navCursor = 0
    RenderRail()
    check_value("Unfocused favorites do not use a separate warning color",true,m.navIcons[2].blendColor=THEME_MUTED() and m.navLabels[2].color=THEME_TEXT())
    m.navCursor=1
    m.navLabels[1].text="TV en vivo"
    RenderRail()
    check_value("Compact focused label has two lines without covering content",true,m.navLabels[1].wrap=true and m.navLabels[1].maxLines=2 and m.navLabels[1].height=54 and m.navLabels[1].font.size<=15 and m.navLabels[1].translation[0]+m.navLabels[1].width<=m.navBgs[1].width)
    check_value("Compact icon never covers a visible active accent marker",true,m.navFocus[1].visible=false and m.top.nodes.navFrame1.visible=true and m.navIcons[1].translation[0]+28<=m.navLabels[1].translation[0])
    m.navCursor=2
    m.navLabels[2].text="Favoritos (100)"
    RenderRail()
    check_value("Compact count label reserves the second line and exclusive focus",true,m.navLabels[2].wrap=true and m.navLabels[2].maxLines=2 and m.navLabels[2].visible and not m.navLabels[1].visible and m.navFocus[2].visible=false and m.top.nodes.navFrame2.visible)
    size=m.navLabels[2].font.size
    width=m.navLabels[2].width
    check_value("Theme width bounds fit all rail words and two text baselines",true,TextW("Favoritos",size)<=width and TextW("Películas",size)<=width and TextW("TV en",size)<=width and TextW("vivo",size)<=width and TextW("(100)",size)<=width and ThemeScaledSize(size)*2<=m.navLabels[2].height)
    m.railCompactRequested=false
    RenderRail()
    check_value("Expanded rail keeps counted favorite text and marker",true,m.navLabels[2].wrap=true and m.navLabels[2].maxLines=2 and m.navLabels[2].font.size<=19 and m.navFocus[2].visible=true and m.navLabels[2].translation[0]=62 and m.top.nodes.navFrame2.visible)
    m.navCursor=0 : m.navLabels[0].text="Inicio"
    RenderRail()
    check_value("Expanded ordinary row restores the original one-line format",true,m.navLabels[0].wrap=false and m.navLabels[0].maxLines=1 and m.navLabels[0].font.size=24 and m.navFocus[0].visible=true)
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
    check_value("Live to favorite series restores compact preference before paint",true,m.content.translation[0]=152 and FormatJson(m.renderOrigins)="[152,152,152]" and m.items[0].contentId="series" and m.favoriteShelfIndex=2)
    check_value("Typed favorite transitions preserve scope and never start playback",true,m.favoriteShelfScope=CurrentWatchScope() and m.navIdx=2 and m.region="cats" and m.closeCalls=0 and not m.player.visible and m.entered=0)
end sub
