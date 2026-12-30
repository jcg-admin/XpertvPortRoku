function MakeNode() as Object
    return {children:[], CreateChild:CreateFixtureNode, GetChildren:FixtureChildren, RemoveChildren:ClearFixtureChildren}
end function
function CreateFixtureNode(kind as String) as Object
    child = MakeNode()
    child.kind = kind
    m.children.Push(child)
    return child
end function
function FixtureChildren(count as Integer, start as Integer) as Object
    return m.children
end function
sub ClearFixtureChildren(nodes as Object)
    m.children = []
end sub
function ThemeFont(size as Integer, bold as Boolean) as Object
    return {size:size, bold:bold}
end function
function THEME_ACCENT() as String
    return "0x123456FF"
end function
sub RenderLiveCategories()
    m.liveRenders += 1
end sub
sub ConfigureRail(section as String, region as String, selected as Integer, categories as Object)
    m.NAV = [{id:section}]
    m.navIdx = 0
    m.region = region
    m.catIdx = selected
    m.categories = categories
    m.catRow = MakeNode()
    m.liveCatOverlay = MakeNode()
    m.liveRenders = 0
end sub
sub Main()
    m.failures = 0
    ConfigureRail("movies", "cats", 1, [{name:"original",displayName:"Uno"}, {name:"Dos"}])
    RenderCategories()
    first = m.catRow.children[0]
    second = m.catRow.children[1]
    check_value("Display names stay separate from category identity", "Uno:Dos", first.children[2].text + ":" + second.children[2].text)
    check_value("Unshifted chips keep measured width and gap", true, first.translation[0] = 0 and second.translation[0] = 91 and first.children[2].width = 79)
    if CheckRectangularCategoryFocus()
        frame=second.children[0]
        check_value("Focused category uses a rectangular frame without ring texture", true, first.children[0].blendColor = "0xFFFFFF2A" and frame.kind="FocusFrame" and frame.uri=invalid)
        check_value("Focus frame preserves four-pixel outer geometry",true,frame.frameWidth=second.children[2].width+8 and frame.frameHeight=56 and frame.translation[0]=-4 and frame.translation[1]=-4)
        fill=second.children[1]
        check_value("Focused category surface aligns to the rectangular frame",true,fill.kind="Rectangle" and fill.width=second.children[2].width and fill.height=48 and fill.color=THEME_ACCENT())
    else
        check_value("Focused selected category gets the ring", true, first.children[0].blendColor = "0xFFFFFF2A" and second.children[0].uri = "pkg:/images/ui/focus_ring.9.png")
    end if
    m.region = "grid"
    RenderCategories()
    check_value("Selected chip outside categories has no focus ring", true, m.catRow.children[1].children[0].blendColor = "0x39BBFF66" and m.catRow.children[1].children[0].uri = "pkg:/images/ui/pill_white.9.png")
    long = String(100, "W")
    ConfigureRail("movies", "cats", 2, [{name:long}, {name:long}, {name:long}, {name:"next"}])
    RenderCategories()
    check_value("Scrolling culls the leading offscreen chip", 3, m.catRow.children.Count())
    if CheckRectangularCategoryFocus()
        clipped=m.catRow.children[1]
        frame=clipped.children[0]
        check_value("Clipping preserves rectangular focus of original absolute selection",true,m.catRow.children[0].children[0].blendColor="0xFFFFFF2A" and frame.kind="FocusFrame" and frame.frameWidth=clipped.children[2].width+8)
    else
        check_value("Clipping preserves focus of original absolute selection", true, m.catRow.children[0].children[0].blendColor = "0xFFFFFF2A" and m.catRow.children[1].children[0].uri = "pkg:/images/ui/focus_ring.9.png")
    end if
    check_value("Selected right edge keeps its viewport margin", 1468, m.catRow.children[1].translation[0] + m.catRow.children[1].children[2].width)
    ConfigureRail("vivo", "cats", 0, [])
    RenderCategories()
    check_value("Live categories still use the dedicated overlay", true, not m.catRow.visible and m.liveRenders = 1)
    ConfigureRail("history", "cats", 0, [])
    RenderCategories()
    check_value("History still hides the category rail", true, not m.catRow.visible and m.liveRenders = 0)
    print "FAILURES="; m.failures
end sub
