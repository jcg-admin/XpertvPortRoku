function FindRailNode(id as String) as Object
    if m.nodes[id] = invalid then m.nodes[id] = {}
    return m.nodes[id]
end function
function ThemeFont(size as Integer, bold as Boolean) as Object
    return {size:size}
end function
sub RenderHeader()
    m.headerRenders++
end sub
sub RenderCategories()
    m.catRenders++
end sub
sub RenderGrid()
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
    m.top = {FindNode:FindRailNode,nodes:{railToggleFrame:{visible:false,frameWidth:0},railToggleBg:{width:0},railToggleLabel:{text:""}}}
    m.navRows = [] : m.navBgs = [] : m.navFocus = [] : m.navIcons = [] : m.navLabels = []
    for i = 0 to m.NAV.Count()-1
        m.navRows.Push({translation:[26,126+i*68]}) : m.navBgs.Push({width:248}) : m.navFocus.Push({}) : m.navIcons.Push({translation:[22,13]}) : m.navLabels.Push({width:180,translation:[62,0]})
    end for
    m.brandGroup = {}
    m.favList = []
    m.headerRenders = 0 : m.catRenders = 0 : m.gridRenders = 0 : m.entered = 0
    RenderRail()
    check_value("Expanded rail remains original content origin", true,m.top.nodes.railBg.width = 300 and m.content.translation[0] = 300)
    Move("down")
    check_value("Down after last row focuses explicit menu toggle", true,m.railToggleFocused = true and m.top.nodes.railToggleFrame.visible = true and m.navCursor = m.NAV.Count()-1)
    if m.railToggleFocused = true then Select_()
    check_value("OK compacts the actual catalog rail", true,m.top.nodes.railBg.width = 152 and m.content.translation[0] = 152 and m.top.nodes.railToggleLabel.text = "Ampliar menú")
    check_value("Compact keeps label and icon within focused card",true,m.navLabels[0].visible = true and m.navLabels[0].width <= 136 and m.navLabels[0].width <= m.navBgs[0].width and m.navIcons[0].translation[0]+28 <= m.navBgs[0].width)
    check_value("Compact adds usable category and tile space",true,m.railExtraContentWidth=148 and m.content.translation[0]+40+1520+m.railExtraContentWidth <= 1920)
    check_value("Toggle and row frames fit their actual background",true,m.top.nodes.railToggleFrame.frameWidth=m.top.nodes.railToggleBg.width and m.top.nodes.navFrame0.frameWidth=m.navBgs[0].width and not m.top.nodes.navFrame0.visible)
    check_value("Compact retains panel and selection identities",true,m.navIdx=0 and m.catIdx=2 and m.gridIdx=6 and m.rowOffset=1 and m.entered=0)
    if m.railToggleFocused = true then Select_()
    check_value("Second OK restores expanded geometry and labels",true,m.top.nodes.railBg.width=300 and m.content.translation[0]=300 and m.navLabels[0].translation[0]=62)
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
    print "FAILURES=";m.failures
end sub
