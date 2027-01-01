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
    node.width = w : node.height = h : node.loadDisplayMode = mode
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
    expectedHeight = POSTER_TILE_H()
    if UsesSafeGridLayout() then expectedHeight = 326
    if frames.Count()=1 then valid=FrameMatches(frames[0],-4,-4,TILE_W()+8,expectedHeight+TILE_LABEL_H()+8)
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
    if IncludeSafeGridLayout() then CheckSafePosterGrid()
    if IncludeSearchTileIdentity() then CheckSearchTileIdentity()
    print "FAILURES=";m.failures
end sub

sub CheckSafePosterGrid()
    m.navIdx = 0 : m.region = "grid" : m.gridIdx = 9 : m.rowOffset = 0
    m.items = []
    for index = 0 to 14
        m.items.Push({contentId:index.ToStr(),name:"Título " + index.ToStr()})
    end for
    m.gridArea = NewVisual("Group") : m.gridArea.translation = [40,250]
    m.railLayoutWidth = 300 : m.railExtraContentWidth = 0
    m.tileGridSignature = ""
    MakeTileGrid(true)
    last = m.gridArea.children[9]
    frame = VisibleFrames(last)[0]
    bottom = m.gridArea.translation[1] + last.translation[1] + frame.translation[1] + frame.frameHeight
    check_value("Expanded poster grid maintains the bottom safe margin including focus",true,bottom <= 1040 and m.gridArea.children.Count() = 10)
    check_value("Poster projection retains aspect-preserving fill and identity",true,last.children[2].loadDisplayMode = "scaleToFill" and m.renderedTiles[9].key = "9")
    m.railLayoutWidth = 152 : m.railExtraContentWidth = 148
    MakeTileGrid(true)
    compact = m.gridArea.children[9]
    compactFrame = VisibleFrames(compact)[0]
    compactRight = m.railLayoutWidth + m.gridArea.translation[0] + compact.translation[0] + compactFrame.translation[0] + compactFrame.frameWidth
    check_value("Rail-width change reforms the same ten cards without clipping",true,compact.translation[0] > last.translation[0] and compactRight <= 1880 and m.renderedTiles[9].key = "9" and m.gridArea.children.Count() = 10)
    m.gridArea.translation = [40,270]
    MakeTileGrid(true)
    reflow = m.gridArea.children[9]
    reflowFrame = VisibleFrames(reflow)[0]
    check_value("Grid origin change reduces height and invalidates old render geometry",true,reflowFrame.frameHeight < compactFrame.frameHeight and m.gridArea.translation[1] + reflow.translation[1] + reflowFrame.translation[1] + reflowFrame.frameHeight <= 1040)
    m.rowOffset = 1 : m.gridIdx = 14
    MakeTileGrid(true)
    check_value("Scrolling retains exact row offset and selected identity",true,m.renderedTiles[0].idx = 5 and m.renderedTiles[9].idx = 14 and m.renderedTiles[9].key = "14" and VisibleFrames(m.gridArea).Count() = 1)
end sub

sub CheckSearchTileIdentity()
    m.NAV=[{id:"search"}] : m.navIdx=0 : m.region="grid"
    m.gridIdx=0 : m.rowOffset=0
    m.gridArea=NewVisual("Group") : m.gridArea.translation=[40,250]
    m.railLayoutWidth=300 : m.railExtraContentWidth=0
    m.tileGridSignature="" : m.searchQuery="synthetic"
    m.searchTypeFilter="movies"
    m.items=[{contentId:"one",name:"Movie",_searchResultKind:"resourceList"}]
    MakeTileGrid(true)
    before=m.renderedTiles[0].nameLbl
    m.searchTypeFilter="series"
    m.items=[{contentId:"one",name:"Series",_searchResultKind:"seriesList"}]
    MakeTileGrid(true)
    check_value("Same-count search filter replacement rebuilds the correct visible title",true,m.renderedTiles[0].nameLbl.text="Series" and before.text="Movie")
    m.items=[{contentId:"second",name:"Next series",_searchResultKind:"seriesList"}]
    MakeTileGrid(true)
    check_value("Equal count search replacement changes visible identity and title",true,m.renderedTiles[0].key="second" and m.renderedTiles[0].nameLbl.text="Next series")
    check_value("Search replacement retains rectangular focus at the selected index",1,VisibleFrames(m.gridArea).Count())
end sub
