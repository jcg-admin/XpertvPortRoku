function NewVisual(kind as String) as Object
    return {kind:kind,children:[],CreateChild:CreateVisual,GetChildren:VisualChildren,RemoveChildren:RemoveVisuals}
end function
function CreateVisual(kind as String) as Object
    child = NewVisual(kind)
    m.children.Push(child)
    return child
end function
function VisualChildren(count as Integer,start as Integer) as Object
    return m.children
end function
sub RemoveVisuals(children as Object)
    m.children = []
end sub
function ThemeFont(size as Integer,bold as Boolean) as String
    return ""
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub SetupPoster(node as Object,item as Object,w as Integer,h as Integer,mode as String)
    node.width = w : node.height = h
end sub
sub SetupGridPoster(node as Object,item as Object,w as Integer,h as Integer,mode as String, container = invalid as Dynamic, retireOnHide = false as Boolean)
    SetupPoster(node,item,w,h,mode)
end sub
sub RetireGridPosterArtwork()
end sub
sub ScheduleGridCodecProbe()
end sub
function IsLocked(item as Object) as Boolean
    return false
end function
function ItemCode(item as Object) as String
    return item.contentId
end function
function VodCodecKey(item as Object) as String
    return item.contentId
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
function VodFavoriteKey(item as Object) as String
    return item.contentId
end function
function IsHomeShelf() as Boolean
    return false
end function
function IsFavCat(entry as Object) as Boolean
    return false
end function
function IsCatAdult(entry as Object) as Boolean
    return false
end function
function IsChannelFav(entry as Object) as Boolean
    return false
end function
function VisibleFrames(group as Object) as Object
    result = []
    for each child in group.children
        if child.kind = "FocusFrame" and child.visible <> false then result.Push(child)
        if child.kind = "Group"
            for each frame in VisibleFrames(child)
                result.Push(frame)
            end for
        end if
    end for
    return result
end function
function FrameMatches(frame as Object,x as Integer,y as Integer,w as Integer,h as Integer) as Boolean
    return frame.translation[0] = x and frame.translation[1] = y and frame.frameWidth = w and frame.frameHeight = h
end function
sub Main()
    m.failures=0
    m.NAV=[{id:"movies"},{id:"vivo"}] : m.navIdx=0 : m.catIdx=0 : m.vodFilter="" : m.seriesMode=false : m.seriesContentId=""
    m.rowOffset=0 : m.gridIdx=0 : m.region="grid" : m.items=[{contentId:"one",name:"Uno"},{contentId:"two",name:"Dos"}]
    m.gridArea=NewVisual("Group") : m.favs={} : m.vodFavs={} : m.top={}
    MakeTileGrid(true)
    frames=VisibleFrames(m.gridArea.children[0])
    valid=false
    if frames.Count()=1 then valid=FrameMatches(frames[0],-4,-4,TILE_W()+8,POSTER_TILE_H()+TILE_LABEL_H()+8)
    check_value("Catalog renders one rectangular frame outside the selected poster",true,valid)
    check_value("Initially unfocused row has no visible frame",0,VisibleFrames(m.gridArea.children[1]).Count())
    m.gridIdx=1
    MakeTileGrid(true)
    nextFrames=VisibleFrames(m.gridArea)
    check_value("Focus movement reuses rendered nodes and moves the only outline",true,nextFrames.Count()=1 and VisibleFrames(m.gridArea.children[0]).Count()=0 and VisibleFrames(m.gridArea.children[1]).Count()=1)
    m.region="cats"
    MakeTileGrid(true)
    check_value("Leaving grid removes all visible outlines",0,VisibleFrames(m.gridArea).Count())
    m.navIdx=1 : m.categories=[{id:1,name:"Canales"}]
    m.liveCatOverlay=NewVisual("Group") : m.fullPanelWidth=620 : m.fullPanelMode="channels" : m.fullPanelCursor=0 : m.fullPanelFavFocus=false
    m.gridIdx=1
    RenderFullLivePanel()
    frames=VisibleFrames(m.liveCatOverlay)
    valid=false
    if frames.Count()=1 then valid=FrameMatches(frames[0],0,0,516,64)
    check_value("Quick guide outlines the cursor, not active channel",true,valid)
    m.fullPanelFavFocus=true
    RenderFullLivePanel()
    frames=VisibleFrames(m.liveCatOverlay)
    valid=false
    if frames.Count()=1 then valid=FrameMatches(frames[0],522,0,58,64)
    check_value("Right to favorite outlines only the star cell",true,valid)
    check_value("Presentation cannot retune or move active channel",1,m.gridIdx)
    print "FAILURES=";m.failures
end sub
