function MakeNode() as Object
    return {children:[], CreateChild:CreateFixtureNode, RemoveChildren:RemoveFixtureChildren, GetChildren:GetFixtureChildren}
end function
sub RemoveFixtureChildren(children as Object)
    m.children=[]
end sub
function GetFixtureChildren(count as Integer, index as Integer) as Object
    return m.children
end function
function CreateFixtureNode(kind as String) as Object
    child=MakeNode()
    child.kind=kind
    m.children.Push(child)
    return child
end function
function ThemeFont(size as Integer,bold as Boolean) as Object
    return {size:size,bold:bold}
end function
function THEME_TEXT() as String
    return "0xFFFFFFFF"
end function
function THEME_MUTED() as String
    return "0xCBD5E1FF"
end function
function THEME_GOLD() as String
    return "0xF0B900FF"
end function
function THEME_ACCENT() as String
    return "0x147BCAFF"
end function
function THEME_ACCENT_LT() as String
    return "0x39BBFFFF"
end function
function IsFavCat(row as Object) as Boolean
    return row.isFavCat=true
end function
function IsCatAdult(row as Object) as Boolean
    return row.adult=true
end function
function CategoryDisplayName(row as Object) as String
    return row.name
end function
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
function OverlayRows() as Object
    rows=[]
    for each child in m.liveCatOverlay.children
        if child.kind="Group" then rows.Push(child)
    end for
    return rows
end function
function Frames(row as Object) as Object
    frames=[]
    for each child in row.children
        if child.kind="FocusFrame" and child.visible<>false then frames.Push(child)
    end for
    return frames
end function
function HasFrame(row as Object) as Boolean
    all=Frames(row)
    if all.Count()<>1 then return false
    frame=all[0]
    return frame.frameWidth=420 and frame.frameHeight=60 and frame.translation[0]=0 and frame.translation[1]=0
end function
function HasFill(row as Object,color as String) as Boolean
    fill=row.children[0]
    return fill.kind="Rectangle" and fill.width=420 and fill.height=60 and fill.color=color
end function
function HasIcon(row as Object,uri as String) as Boolean
    for each child in row.children
        if child.kind="Poster" and child.uri=uri then return true
    end for
    return false
end function
function CaptionColor(row as Object,text as String) as Dynamic
    for each child in row.children
        if child.kind="Label" and child.text=text then return child.color
    end for
    return invalid
end function
sub Configure(cursor as Integer,selected as Integer,region as String)
    m.liveCatOverlay=MakeNode()
    m.liveCatCursor=cursor
    m.catIdx=selected
    m.region=region
end sub
sub Main()
    m.failures=0
    m.categories=[{name:"Favoritos",isFavCat:true},{name:"General"},{name:"Adultos",adult:true}]
    Configure(1,0,"cats")
    RenderLiveCategories()
    rows=OverlayRows()
    check_value("Only cursor has the ordinary rectangular focus",true,not HasFrame(rows[0]) and HasFrame(rows[1]) and not HasFrame(rows[2]))
    check_value("Focused ordinary surface retains dimensions and accent",true,HasFill(rows[1],THEME_ACCENT()))
    check_value("Selected nonfocused favorite keeps pill and gold bar",true,rows[0].children[0].kind="Poster" and rows[0].children[0].blendColor="0x174D76D8" and rows[0].children[1].color=THEME_GOLD())
    check_value("Adult badge remains on original row",THEME_ACCENT_LT(),CaptionColor(rows[2],"+18"))
    Configure(0,1,"cats")
    RenderLiveCategories()
    rows=OverlayRows()
    check_value("Focused favorite also receives rectangular focus",true,HasFrame(rows[0]) and Frames(rows[1]).Count()=0)
    check_value("Focused favorite retains gold surface and dark content",true,HasFill(rows[0],THEME_GOLD()) and HasIcon(rows[0],"pkg:/images/ui/star_dark.png") and CaptionColor(rows[0],"Favoritos")="0x081321FF")
    check_value("Selected ordinary category remains inactive pill and accent bar",true,rows[1].children[0].kind="Poster" and rows[1].children[0].blendColor="0x174D76D8" and rows[1].children[1].color=THEME_ACCENT_LT())
    Configure(1,1,"grid")
    RenderLiveCategories()
    rows=OverlayRows()
    check_value("No category frame outside category navigation",true,Frames(rows[0]).Count()=0 and Frames(rows[1]).Count()=0 and Frames(rows[2]).Count()=0)
    check_value("Inactive selected pill remains unchanged",true,rows[1].children[0].kind="Poster" and rows[1].children[0].blendColor="0x174D76D8")
    m.categories=[]
    for i=0 to 15
        m.categories.Push({name:"Category "+i.ToStr()})
    end for
    Configure(12,2,"cats")
    RenderLiveCategories()
    rows=OverlayRows()
    check_value("Viewport keeps twelve rows and original absolute cursor",true,rows.Count()=12 and CaptionColor(rows[8],"Category 12")="0xFFFFFFFF" and rows[8].translation[1]=716)
    check_value("Clipped viewport still has one focus frame at exact cursor",true,HasFrame(rows[8]) and Frames(rows[7]).Count()=0 and Frames(rows[9]).Count()=0)
    if IncludeFullGuide() then CheckFullGuide()
    print "FAILURES=";m.failures
end sub

sub RetireGridPosterArtwork()
end sub
sub SetupGridPoster(logo as Object, entry as Object, width as Integer, height as Integer, mode as String, owner as Object, owned as Boolean)
    logo.width=width : logo.height=height
end sub
function IsChannelFav(entry as Object) as Boolean
    return entry.isFavCat=true
end function
function SafeStr(value as Dynamic) as String
    return value
end function
function TextW(value as String, size as Integer) as Integer
    return Len(value)*11
end function
function GuideBounds(node as Object, parentX as Integer, parentY as Integer) as Boolean
    x=parentX : y=parentY
    if node.translation<>invalid
        x+=node.translation[0] : y+=node.translation[1]
    end if
    w=node.width : h=node.height
    if node.kind="FocusFrame"
        w=node.frameWidth : h=node.frameHeight
    else if node.kind="ScrollingLabel"
        w=node.maxWidth
    end if
    if w=invalid or h=invalid then return false
    ' Cinco por ciento de margen en coordenadas FHD y su escala HD 2/3.
    return x>=96 and y>=54 and x+w<=1824 and y+h<=1026 and x*2/3>=64 and y*2/3>=36 and (x+w)*2/3<=1216 and (y+h)*2/3<=684
end function
function GuideGeometryValid(offset as Integer) as Boolean
    for each node in m.liveCatOverlay.children
        if node.kind="Label"
            if not GuideBounds(node,offset,0) then return false
        else if node.kind="Group"
            for each child in node.children
                if child.kind="Label" or child.kind="ScrollingLabel" or child.kind="FocusFrame" or child.kind="Poster"
                    if not GuideBounds(child,node.translation[0]+offset,node.translation[1]) then return false
                end if
            end for
        end if
    end for
    return true
end function
sub CheckFullGuide()
    m.NAV=[{id:"vivo"}] : m.navIdx=0
    m.fullPanelWidth=540 : m.fullPanelMode="categories" : m.fullPanelCursor=8
    m.fullPanelFavFocus=false
    RenderFullLivePanel()
    rows=OverlayRows()
    check_value("Fullscreen category title, rows, focus and footer fit settled safe area", true,GuideGeometryValid(0))
    check_value("Fullscreen category controls fit safe area at slide entry", true,GuideGeometryValid(GuideSlideOffset()))
    check_value("Category viewport keeps nine rows and one rectangular owner",true,rows.Count()=9 and Frames(rows[4]).Count()=1 and Frames(rows[3]).Count()=0 and Frames(rows[5]).Count()=0)
    m.items=[]
    for i=0 to 15
        m.items.Push({name:"Long channel name for testing scrolling "+i.ToStr()})
    end for
    m.gridIdx=2 : m.fullPanelCursor=8 : m.fullPanelMode="channels" : m.fullPanelWidth=650
    RenderFullLivePanel()
    rows=OverlayRows()
    check_value("Fullscreen scrolling channel label and row controls fit safe area",true,GuideGeometryValid(0) and GuideGeometryValid(GuideSlideOffset()))
    check_value("Channel focus excludes favorite control",true,Frames(rows[4]).Count()=1 and Frames(rows[4])[0].translation[0]=0 and Frames(rows[4])[0].frameWidth=546)
    m.fullPanelFavFocus=true
    RenderFullLivePanel()
    rows=OverlayRows()
    check_value("Favorite-only focus fits safe area and keeps its own rectangle",true,GuideGeometryValid(0) and GuideGeometryValid(GuideSlideOffset()) and Frames(rows[4]).Count()=1 and Frames(rows[4])[0].translation[0]=552 and Frames(rows[4])[0].frameWidth=58)
    m.fullPanelWidth=460
    RenderFullLivePanel()
    check_value("Minimum channel width preserves safe selected favorite",true,GuideGeometryValid(0) and GuideGeometryValid(GuideSlideOffset()))
end sub
