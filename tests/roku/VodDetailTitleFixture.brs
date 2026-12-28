sub Main()
    m.failures = 0
    CheckTitle("Movie preserves the selected catalog name", "movie", {name:"Selected"}, {name:"Alternate"}, "Selected")
    CheckTitle("Search title alias remains visible in movie detail", "movie", {title:"Movie title"}, invalid, "Movie title")
    CheckTitle("Owned series details supply a missing catalog title", "series", {contentId:"show",name:"  "}, {contentId:"show",title:"Series title"}, "Series title")
    CheckTitle("Chapter title alias survives missing name", "episode", {title:"Chapter title"}, {}, "Chapter title")
    CheckTitle("A different detail identity cannot name the selected series", "series", {contentId:"series"}, {contentId:"other",name:"Wrong title"}, "Sin título")
    CheckTitle("Structured metadata never becomes chapter title text", "episode", {name:""}, {title:["wrong"]}, "Sin título")
end sub
sub CheckTitle(label as String, mode as String, item as Object, data as Dynamic, expected as String)
    m.vodDetailItem = item : m.vodDetailSeries = item : m.vodDetailData = data
    m.vodDetailMode = mode : m.vodDetailRegion = "play"
    m.vodDetailSeasons = [] : m.vodErrorActive = false : m.vodDetailLoading = false
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    check_value(label, expected, m.vodDetailOverlay.children[7].text)
end sub
function NewNode(kind as String) as Object
    node = {kind:kind}
    m.children.Push(node)
    return node
end function
function EmptyChildren(count as Integer, start as Integer) as Object
    return []
end function
sub DropChildren(children as Object)
end sub
function ThemeFont(size as Integer, bold as Boolean) as String
    return ""
end function
sub SetupVodDetailPoster(poster as Object, item as Object, data as Dynamic, width as Integer, height as Integer)
end sub
function VodSynopsis(item as Object, data as Dynamic) as String
    return ""
end function
sub AddVodTechnicalTags(g as Object, item as Object, data as Dynamic, x as Integer, y as Integer)
end sub
function EpisodeNumberText(item as Object) as String
    return ""
end function
function EpisodeSeasonKey(item as Object) as String
    return ""
end function
