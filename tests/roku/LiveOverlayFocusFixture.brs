function MakeNode() as Object
    return {children:[], CreateChild:CreateFixtureNode}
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
    print "FAILURES=";m.failures
end sub
