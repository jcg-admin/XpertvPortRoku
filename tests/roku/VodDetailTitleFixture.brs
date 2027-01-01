sub Main()
    m.failures = 0
    if IncludeRelatedMovies()
        CheckRelatedMovies()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeTechnicalSeasonLabels()
        CheckTechnicalSeasonLabels()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeSeriesResumeAction()
        CheckSeriesResumeAction()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeEpisodeCompactCards()
        CheckEpisodeCompactCards()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeEpisodeProgressCards()
        CheckEpisodeProgressCards()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeCinematicMovie()
        CheckCinematicMovie()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeDetailFavorites()
        CheckDetailFavorites()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeDetailRail()
        CheckDetailRailJourney()
        print "FAILURES=";m.failures
        return
    end if
    if IncludeEpisodeCards()
        CheckHorizontalEpisodeCards()
        print "FAILURES=";m.failures
        return
    end if
    CheckTitle("Movie preserves the selected catalog name", "movie", {name:"Selected"}, {name:"Alternate"}, "Selected")
    CheckTitle("Search title alias remains visible in movie detail", "movie", {title:"Movie title"}, invalid, "Movie title")
    CheckTitle("Owned series details supply a missing catalog title", "series", {contentId:"show",name:"  "}, {contentId:"show",title:"Series title"}, "Series title")
    CheckTitle("Chapter title alias survives missing name", "episode", {title:"Chapter title"}, {}, "Chapter title")
    CheckTitle("A different detail identity cannot name the selected series", "series", {contentId:"series"}, {contentId:"other",name:"Wrong title"}, "Sin título")
    CheckTitle("Structured metadata never becomes chapter title text", "episode", {name:""}, {title:["wrong"]}, "Episodio")
    CheckEpisodeRowAndDetail()
    CheckEpisodeIdentityLabels()
    CheckTechnicalEpisodePattern()
    CheckEpisodeProgressMarker()
    CheckHorizontalSeasonGeometry()
    if IncludeSeasonOptionLabels() then CheckSeasonOptionLabels()
    CheckDetailPosterBorder()
    CheckCinematicDetail()
    CheckCatalogCodecBadge()
    CheckSynopsisProvenance()
    CheckExpandedSynopsis()
    CheckSynopsisReaderOwnership()
    print "FAILURES=";m.failures
end sub
sub CheckTitle(label as String, mode as String, item as Object, data as Dynamic, expected as String)
    m.vodDetailItem = item : m.vodDetailSeries = item : m.vodDetailData = data
    m.vodDetailMode = mode : m.vodDetailRegion = "play"
    m.vodDetailSeasons = [] : m.vodErrorActive = false : m.vodDetailLoading = false
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    check_value(label, expected, FixtureDetailText("title"))
end sub
function NewNode(kind as String) as Object
    if m.nodeSerial = invalid then m.nodeSerial = 0
    m.nodeSerial += 1
    node = {kind:kind,serial:m.nodeSerial,focusCount:0,SetFocus:SynopsisFixtureFocus,CallFunc:FixtureDialogCall}
    m.children.Push(node)
    return node
end function
function EmptyChildren(count as Integer, start as Integer) as Object
    return []
end function
sub DropChildren(children as Object)
    m.children = []
end sub
function ThemeFont(size as Integer, bold as Boolean) as String
    return ""
end function
sub SetupVodDetailPoster(poster as Object, item as Object, data as Dynamic, width as Integer, height as Integer)
    if m.artworkCalls = invalid then m.artworkCalls = 0
    m.artworkCalls++
    m.artworkItem = item
    m.artworkDetail = data
    poster.width = width
    poster.height = height
end sub
sub AddVodTechnicalTags(g as Object, item as Object, data as Dynamic, x as Integer, y as Integer)
end sub

sub SetupPoster(poster as Object, item as Object, width as Integer, height as Integer, displayMode as String)
end sub
sub SetupEpisodePoster(poster as Object, item as Object, width as Integer, height as Integer, displayMode as String, fallback = invalid as Dynamic)
    poster.width = width
    poster.height = height
    poster.loadDisplayMode = displayMode
    poster.episodeArtworkItem = item
    poster.episodeArtworkFallback = fallback
    SetupPoster(poster,item,width,height,displayMode)
end sub
function VodCodecForItem(item as Object) as String
    return SafeStr(item.fixtureCodec)
end function
sub ProbeDetailItemCodec(item as Object, isSeries as Boolean, seriesId as String)
end sub
sub CheckEpisodeRowAndDetail()
    episode = {title:"Chapter alias",contentId:"chapter",seriesNumber:7}
    series = {name:"Series",contentId:"series"}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{name:"Temporada",episodes:[episode],seasonId:"season"}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    rowFound = false
    for each child in m.vodDetailOverlay.children
        if child.text = "E7  ·  Chapter alias" then rowFound = true
    end for
    check_value("Series row shows the chapter title alias with its episode number", true, rowFound)
    m.vodDetailOverlay.children = []
    OpenVodEpisodeDetail(episode)
    check_value("Opening the same row preserves its title and season parent", true, FixtureDetailText("title") = "Chapter alias" and m.vodEpisodeParentId = "season")
end sub

sub CheckSynopsisProvenance()
    m.vodDetailMode = "episode" : m.vodDetailRegion = "play"
    m.vodDetailSeries = {title:"Series"}
    m.vodDetailSeriesData = {description:"Descripción general."}
    m.vodDetailItem = {title:"Episode"} : m.vodDetailData = invalid
    m.vodDetailOverlay.children = []
    RenderVodDetail()
    check_value("Episode labels inherited narrative as a series synopsis", "Sinopsis de la serie: Descripción general.", FixtureDetailText("synopsis"))
    m.vodDetailItem.description = "Descripción del episodio."
    m.vodDetailOverlay.children = []
    RenderVodDetail()
    check_value("An episode synopsis takes precedence and stays unlabeled", "Descripción del episodio.", FixtureDetailText("synopsis"))
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeriesData
    m.vodDetailMode = "series" : m.vodDetailSeasons = []
    m.vodDetailOverlay.children = []
    RenderVodDetail()
    check_value("The original synopsis on the series page stays unchanged", "Descripción general.", FixtureDetailText("synopsis"))
end sub

sub CheckEpisodeIdentityLabels()
    episode = {name:"opaque-chapter-id",contentId:"opaque-chapter-id",episodeNumber:"opaque-chapter-id",seasonNumber:"opaque-season-id"}
    series = {name:"Series",contentId:"series"}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{key:"opaque-season-id",name:"Temporada opaque-season-id",episodes:[episode],seasonId:"season"}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    found = false : leaked = false
    for each child in m.vodDetailOverlay.children
        if child.text = "Episodio" then found = true
        if Instr(1, SafeStr(child.text), "opaque-") > 0 then leaked = true
    end for
    check_value("Series list does not invent episode ordinal or leak technical identifiers", true, found and not leaked)
    m.vodDetailOverlay.children = []
    OpenVodEpisodeDetail(episode)
    leaked = false
    for each child in m.vodDetailOverlay.children
        if Instr(1, SafeStr(child.text), "opaque-") > 0 then leaked = true
    end for
    check_value("Episode detail uses the same fallback, preserving playback parent and child identities", true, not leaked and FixtureDetailText("title") = "Episodio" and m.vodEpisodeParentId = "season" and m.vodDetailItem.contentId = "opaque-chapter-id")
    check_value("Human title alias outranks a technical identifier", "Capítulo real", VodDetailTitle({contentId:"code", name:"code", title:"Capítulo real"}, invalid))
end sub

sub CheckTechnicalEpisodePattern()
    series = {name:"Serie sintética Temporada 2",seasonNumber:2,contentId:"series"}
    generated = {name:"Serie sintética T1_3",episodeNumber:3,seasonNumber:1,contentId:"episode-a"}
    human = {name:"Serie sintética T1_4",title:"Título real",episodeNumber:4,seasonNumber:1,contentId:"episode-b"}
    distinct = {name:"Serie sintética T1_99",episodeNumber:5,seasonNumber:1,contentId:"episode-c"}
    unrelated = {name:"Otra serie T1_6",episodeNumber:6,seasonNumber:1,contentId:"episode-d"}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid : m.vodDetailSeriesData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{key:"1",name:"Temporada 1",seasonId:"season-one",episodes:[generated,human,distinct,unrelated]}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    labels = {}
    for each child in m.vodDetailOverlay.children
        if child.text <> invalid then labels[SafeStr(child.text)] = true
    end for
    check_value("Series heading is distinct from the selected season", true, labels.DoesExist("Serie sintética") and labels.DoesExist("Temporada 1") and not labels.DoesExist("Serie sintética Temporada 2"))
    check_value("A corroborated provider episode pattern becomes an episode label", true, labels.DoesExist("Episodio 3") and not labels.DoesExist("E3  ·  Serie sintética T1_3"))
    check_value("A real title alias survives a technical generated name", true, labels.DoesExist("E4  ·  Título real"))
    check_value("Different number or unrelated prefix is not rewritten", true, labels.DoesExist("E5  ·  Serie sintética T1_99") and labels.DoesExist("E6  ·  Otra serie T1_6"))
    m.vodDetailOverlay.children = []
    OpenVodEpisodeDetail(generated)
    check_value("Episode detail matches the simplified row without changing identity", true, FixtureDetailText("title") = "Episodio 3" and m.vodDetailItem.contentId = "episode-a" and m.vodEpisodeParentId = "season-one")
end sub

function CurrentWatchScope() as Dynamic
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function

function FakeWatchRegistry() as Object
    return m.watchRegistry
end function
function WatchExists(key as String) as Boolean
    return key = "watchProgress"
end function
function WatchRead(key as String) as String
    m.reads += 1
    return m.raw
end function
sub CheckEpisodeProgressMarker()
    m.watchRegistry = {raw:FormatJson([{scope:CurrentWatchScope(),contentId:"chapter-a",seriesId:"season-a",position:30},{scope:CurrentWatchScope(),contentId:"chapter-b",seriesId:"season-b",position:40},{scope:CurrentWatchScope(),contentId:"chapter-c",seriesId:"season-a",position:20},{scope:CurrentWatchScope(),contentId:"chapter-c",seriesId:"season-a",position:40},{scope:CurrentWatchScope(),contentId:"chapter-d",seriesId:"season-a",position:0}]),reads:0,Exists:WatchExists,Read:WatchRead}
    series = {name:"Serie sintética",contentId:"series"}
    episodes = [{contentId:"chapter-a",title:"Uno"},{contentId:"chapter-b",title:"Dos"},{contentId:"chapter-c",title:"Tres"},{contentId:"chapter-d",title:"Cuatro"}]
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid : m.vodDetailSeriesData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{key:"1",name:"Temporada 1",seasonId:"season-a",episodes:episodes}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    markers = []
    for each child in m.vodDetailOverlay.children
        if child.text = "Continuar viendo" then markers.Push(child.translation[1])
    end for
    check_value("Only the exact positive episode and season pair receives the marker", true, markers.Count() = 1 and markers[0] = 752)
    check_value("A render reads progress once for all visible rows", 1, m.watchRegistry.reads)
    m.vodDetailSeasons[0].seasonId = invalid
    m.vodDetailOverlay.children = []
    RenderVodDetail()
    markerFound = false
    for each child in m.vodDetailOverlay.children
        if child.text = "Continuar viendo" then markerFound = true
    end for
    check_value("An unknown season never claims progress or reads ambiguous records", true, not markerFound and m.watchRegistry.reads = 1)
    m.watchRegistry = invalid
end sub

sub RetireVodDetailPoster()
    if m.posterRetireCount = invalid then m.posterRetireCount = 0
    m.posterRetireCount += 1
end sub

function FixtureDetailText(kind as String) as String
    x = 560 : y = 104
    if m.vodDetailMode = "series" then x = 410 : y = 96
    if kind = "synopsis"
        y = 238
        if m.vodDetailMode = "series" then y = 212
    end if
    for each child in m.vodDetailOverlay.children
        if child.kind = "Label" and child.translation <> invalid
            if child.id = "vodDetailTitle" and kind = "title" then return child.text
            if child.id = "vodDetailSynopsis" and kind = "synopsis" then return child.text
            if child.translation[0] = x and child.translation[1] = y then return child.text
        end if
    end for
    return ""
end function

sub CheckDetailPosterBorder()
    for each mode in ["movie", "series"]
        m.vodDetailItem = {name:"Poster"} : m.vodDetailSeries = m.vodDetailItem : m.vodDetailData = invalid
        m.vodDetailMode = mode : m.vodDetailRegion = "play"
        m.vodDetailSeasons = [] : m.vodErrorActive = false : m.vodDetailLoading = false
        m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
        RenderVodDetail()
        artX=936 : artY=104 : width=832 : height=468
        if mode="series" then artX=104 : artY=92 : width=260 : height=390
        count = 0 : outer = invalid : inner = invalid : artwork = invalid
        for each child in m.vodDetailOverlay.children
            if child.translation <> invalid and child.translation[0] >= artX-4 and child.translation[0] <= artX and child.translation[1] >= artY-4 and child.translation[1] <= artY
                if child.color = "0x39BBFFFF" or child.color = "0x39BBFFDD" or child.blendColor = "0x39BBFFFF"
                    count += 1
                    outer = child
                else if child.kind = "Rectangle"
                    inner = child
                else if child.kind = "Poster" and child.translation[0] = artX and child.translation[1] = artY
                    artwork = child
                end if
            end if
        end for
        valid = false
        if count = 1 and outer <> invalid and inner <> invalid and artwork <> invalid
            valid = outer.kind = "Rectangle" and outer.color = "0x39BBFFFF" and outer.translation[0] = artX-4 and outer.translation[1] = artY-4 and outer.width = width + 8 and outer.height = height + 8 and inner.translation[0] = artX and inner.translation[1] = artY and inner.width = width and inner.height = height
        end if
        check_value(mode + " poster has one rectangular four-pixel border", true, valid)
    end for
end sub

sub CheckCatalogCodecBadge()
    bg = {} : label = {}
    m.top = {hardwareInfo:{hevc:true}}
    ApplyTileCodecBadge(bg, label, "H.265/HEVC")
    check_value("HEVC-capable device receives a neutral codec label, not a playback check", true, label.text = "HEVC" and label.color = "0xE4E7EDFF")
    m.top.hardwareInfo = invalid
    ApplyTileCodecBadge(bg, label, "H.265/HEVC")
    check_value("Unknown capabilities receive a neutral label without inferred 4K", true, label.text = "HEVC" and label.color = "0xE4E7EDFF")
    m.top.hardwareInfo = {hevc:false}
    ApplyTileCodecBadge(bg, label, "H.265/HEVC")
    check_value("Explicit HEVC rejection retains warning color without asserting 4K", true, label.text = "HEVC" and label.color = "0xFF6B7DFF")
    ApplyTileCodecBadge(bg, label, "H.264/AVC")
    check_value("AVC metadata does not claim playback success either", true, label.text = "H.264" and label.color = "0xE4E7EDFF")
end sub

sub SynopsisFixtureFocus(value as Boolean)
    if value then m.focusCount += 1
end sub
function VodResumePreference() as String
    if m.fixtureResumePreference = "start" then return "start"
    return "resume"
end function
sub PlayVodDetail(choice = "choose" as String, selection = invalid as Dynamic)
    m.playRequests += 1
    m.fixturePlayChoice=choice : m.fixturePlaySelection=selection
end sub
sub CloseVodDetail()
    m.closeRequests += 1
end sub
sub ReturnToVodSeriesDetail()
end sub
sub RememberVodEpisodeFocus()
end sub
sub CancelVodSeasonRequest()
end sub
sub EnterVodSeasonEpisodes()
end sub
function HandleVodErrorKey(key as String) as Boolean
    return true
end function

sub CheckExpandedSynopsis()
    series = {name:"Serie",contentId:"series",description:"Texto sintético de sinopsis para comprobar la lectura completa."}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 1
    m.vodDetailSeasons = [{key:"1",seasonId:"season",episodes:[{contentId:"a"},{contentId:"b"}]}]
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSeasonRequest = invalid
    m.playRequests = 0 : m.closeRequests = 0 : m.top = {focusCount:0,SetFocus:SynopsisFixtureFocus}
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    hintFound = false
    for each child in m.vodDetailOverlay.children
        if child.text = "* Leer sinopsis" then hintFound = true
    end for
    check_value("Loaded narrative offers an explicit reading shortcut", true, hintFound)
    HandleVodDetailKey("options")
    reader = invalid
    for each child in m.vodDetailOverlay.children
        if child.kind = "ScrollableText" then reader = child
    end for
    valid = false
    if reader <> invalid then valid = reader.text = series.description and reader.focusCount = 1
    check_value("Expanded synopsis uses full native scrolling text and receives focus", true, valid)
    handled = HandleVodDetailKey("down")
    HandleVodDetailKey("play")
    check_value("Reader never advances chapter selection or opens playback", true, not handled and m.playRequests = 0 and m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx = 1)
    HandleVodDetailKey("back")
    check_value("Back closes only the reader and restores exact detail focus", true, m.vodSynopsisExpanded = false and m.closeRequests = 0 and m.top.focusCount = 1 and m.vodDetailEpisodeIdx = 1 and m.vodDetailSeasons[0].episodes[1].contentId = "b")
    m.vodDetailSeries.description = ""
    RenderVodDetail()
    HandleVodDetailKey("options")
    check_value("Missing synopsis cannot open an empty reader", true, m.vodSynopsisExpanded = false)
end sub

sub FixtureDialogCall(method as String, code as String, detail as String, choice as Integer)
    if method = "SetPlaybackError" then m.errorShown = code
end sub
function ProbeNode() as Object
    return m.source
end function
function ProbeData() as Object
    return m.payload
end function
function ProbeSame(other as Object) as Boolean
    return m.serial = other.serial
end function
function IsVodFilterContext() as Boolean
    return true
end function
sub SyncGridCodecProbeScope()
end sub
function SaveVodCodec(key as String, id as String, codec as String) as Boolean
    m.codecWrites += 1
    return true
end function
function ItemCode(item as Object) as String
    return SafeStr(item.contentId)
end function
function FixtureSynopsisReader() as Dynamic
    for each child in m.vodDetailOverlay.children
        if child.kind = "ScrollableText" then return child
    end for
    return invalid
end function

sub CheckSynopsisReaderOwnership()
    m.vodDetailMode = "movie" : m.vodDetailRegion = "play"
    m.vodDetailItem = {name:"Película",contentId:"fixture",description:"Texto original."}
    m.vodDetailData = invalid : m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSeasonRequest = invalid
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    m.top = {focusCount:0,SetFocus:SynopsisFixtureFocus}
    m.codecWrites = 0 : m.codecProbeGen = 4 : m.detailProbeGen = 5
    m.codecProbeTaskScope = "fixture" : m.codecGridScope = "fixture"
    m.codecResultOwner = {serial:21,IsSameNode:ProbeSame}
    m.detailProbeTask = {serial:22,IsSameNode:ProbeSame}
    RenderVodDetail()
    HandleVodDetailKey("options")
    original = FixtureSynopsisReader()
    OnCodecProbeResult({source:m.codecResultOwner,payload:{generation:4,id:"fixture",key:"fixture",codec:"H.264/AVC"},GetRoSGNode:ProbeNode,GetData:ProbeData})
    check_value("Owned grid codec refresh retains the same focused reader", true, original <> invalid and FixtureSynopsisReader().serial = original.serial and original.focusCount = 1 and m.codecWrites = 1)
    OnDetailCodecProbeResult({source:m.detailProbeTask,payload:{generation:5,id:"fixture",key:"fixture",codec:"H.264/AVC"},GetRoSGNode:ProbeNode,GetData:ProbeData})
    check_value("Owned detail codec refresh retains the same reader", true, FixtureSynopsisReader().serial = original.serial and m.codecWrites = 2 and original.focusCount = 1)
    m.vodDetailData = {description:"Texto nuevo del mismo contenido."}
    RenderVodDetail()
    current = FixtureSynopsisReader()
    check_value("New owned synopsis updates the same reader without stale text", true, current.serial = original.serial and current.text = "Texto nuevo del mismo contenido." and current.focusCount = 1)
    m.vodErrorActive = true : m.vodErrorCode = "VOD-002" : m.vodErrorDetail = "" : m.vodErrorChoice = 0
    RenderVodDetail()
    errorShown = false
    for each child in m.vodDetailOverlay.children
        if child.kind = "PlaybackErrorDialog" and child.errorShown = "VOD-002" then errorShown = true
    end for
    check_value("A terminal error retires the reader and remains visible", true, not m.vodSynopsisExpanded and FixtureSynopsisReader() = invalid and errorShown)
    m.player = {visible:true}
    before = m.posterRetireCount
    RenderVodDetail()
    check_value("Foreground player keeps poster retirement and hides detail", true, not m.vodDetailOverlay.visible and m.posterRetireCount = before + 1)
    m.player = invalid
end sub

sub CheckHorizontalSeasonGeometry()
    series = {name:"Serie sintética",contentId:"root"}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "seasons"
    m.vodDetailLoading = false : m.vodDetailSeasonIdx = 6 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = []
    for i = 1 to 9
        m.vodDetailSeasons.Push({key:Str(i).Trim(),seasonId:invalid,episodes:[{contentId:"chapter",title:"Capítulo"}]})
    end for
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    rail = []
    safe = true
    for each child in m.vodDetailOverlay.children
        if Type(child.text) = "String" or Type(child.text) = "roString"
            if Left(child.text,10) = "Temporada "
                rail.Push(child.text)
                if child.translation[1] <> 570 or child.translation[0] < 104 or child.translation[0] + child.width > 1710 then safe = false
            end if
        end if
    end for
    check_value("Only five consecutive seasons are drawn within the horizontal rail", true, safe and rail.Join(",") = "Temporada 5,Temporada 6,Temporada 7,Temporada 8,Temporada 9")
    episodeBelow = false
    for each child in m.vodDetailOverlay.children
        if child.text = "Capítulo" then episodeBelow = child.translation[1] >= 676
    end for
    check_value("Selected season chapters appear below the rail", true, episodeBelow)
    m.vodDetailSeasonIdx = 8
    RenderVodDetail()
    rail = []
    for each child in m.vodDetailOverlay.children
        if Type(child.text) = "String" or Type(child.text) = "roString"
            if Left(child.text,10) = "Temporada " then rail.Push(child.text)
        end if
    end for
    check_value("The last season retains five visible consecutive choices", "Temporada 5,Temporada 6,Temporada 7,Temporada 8,Temporada 9", rail.Join(","))
    activeFrame = false
    for each child in m.vodDetailOverlay.children
        if child.kind = "FocusFrame" and child.translation[1] = 570
            activeFrame = child.translation[0] = 1392 and child.frameWidth = 310
        end if
    end for
    check_value("The final season focus stays on the fifth card", true, activeFrame)

end sub

sub CheckCinematicDetail()
    m.vodDetailItem = {name:"Título sintético muy largo",contentId:"owned",posterUrl:"https://fixture.invalid/portrait.jpg",backdropUrl:"https://fixture.invalid/wide.jpg"}
    m.vodDetailSeries = m.vodDetailItem
    m.vodDetailData = {contentId:"other",backdropUrl:"https://fixture.invalid/wrong.jpg"}
    m.vodDetailMode = "movie" : m.vodDetailRegion = "play"
    m.vodDetailSeasons = [] : m.vodErrorActive = false : m.vodDetailLoading = false
    m.vodRetainedDetail = invalid
    m.artworkCalls = 0
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    artwork = invalid : title = invalid : meta = invalid : frame = invalid
    for each child in m.vodDetailOverlay.children
        if child.kind = "Poster" and child.translation <> invalid
            if child.translation[0] = 936 and child.translation[1] = 104 then artwork = child
        end if
        if child.id = "vodDetailTitle" then title = child
        if child.id = "vodDetailMetadata" then meta = child
        if child.kind = "FocusFrame" then frame = child
    end for
    check_value("Explicit landscape uses the same 16:9 aperture as paused video", true, artwork <> invalid and artwork.width = 832 and artwork.height = 468)
    check_value("Wide artwork prioritizes panorama and retains only owned portrait fallback", true, m.artworkCalls = 1 and m.artworkItem.posterUrl = invalid and m.artworkItem.backdropUrl = "https://fixture.invalid/wide.jpg" and m.artworkDetail.backdropUrl = invalid and m.artworkDetail.posterList.Count() = 1 and m.artworkDetail.posterList[0].fileUrl = "https://fixture.invalid/portrait.jpg")
    valid = false
    if title <> invalid and meta <> invalid then valid = title.wrap = true and title.maxLines = 2 and title.translation[1] + title.height < meta.translation[1]
    check_value("Title reserves two lines and a separate metadata region", true, valid)
    valid = false
    if frame <> invalid then valid = frame.translation[0] = 104 and frame.frameWidth = 340 and frame.frameHeight = 72
    check_value("Playable action has one rectangular focus frame", true, valid)

    m.vodDetailMode = "series"
    m.vodDetailData = invalid
    m.vodRetainedDetail = invalid
    RenderVodDetail()
    valid = false
    for each child in m.vodDetailOverlay.children
        if child.id = "vodDetailTitle" then valid = child.translation[0] = 560 and child.wrap = true and child.maxLines = 2
    end for
    check_value("Wide series artwork leaves a separate text column", true, valid)

    m.vodDetailMode = "movie"
    m.vodRetainedDetail = {phase:"paused",previewRect:[104,92,400,225]}
    m.artworkCalls = 0
    RenderVodDetail()
    overlap = false
    for each child in m.vodDetailOverlay.children
        if child.kind = "Rectangle" and child.translation <> invalid
            x = child.translation[0] : y = child.translation[1]
            if x < 504 and x + child.width > 104 and y < 317 and y + child.height > 92 then overlap = true
        end if
    end for
    check_value("Retained mini aperture remains transparent with no artwork request", true, not overlap and m.artworkCalls = 0)
    m.vodRetainedDetail = invalid
end sub

sub RetireVodDetailProbe()
end sub
function EpisodeCardThumbs() as Object
    thumbs = []
    for each child in m.vodDetailOverlay.children
        if child.kind = "Poster" and (child.width = 86 or child.width = 288) then thumbs.Push(child)
    end for
    return thumbs
end function
sub CheckHorizontalEpisodeCards()
    m.vodDetailSeries = {contentId:"series",name:"Synthetic series",posterUrl:"https://fixture.invalid/series-cover.jpg"} : m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "seasons"
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    m.playRequests = 0 : m.closeRequests = 0
    episodes = []
    for i = 1 to 7
        episodes.Push({contentId:"chapter-"+i.ToStr(),name:"Chapter "+i.ToStr(),episodeNumber:i,posterUrl:"https://fixture.invalid/chapter-"+i.ToStr()+".jpg"})
    end for
    episodes[0].posterUrl="https://fixture.invalid/chapter-one.jpg"
    episodes[1].posterUrl="https://fixture.invalid/episode-cover.jpg"
    episodes[2].posterUrl=m.vodDetailSeries.posterUrl
    episodes[2].backdropUrl="https://fixture.invalid/episode-three.jpg"
    m.vodDetailSeasons = [{key:"1",seasonId:"season-a",loaded:true,episodes:episodes},{key:"2",seasonId:"season-b",loaded:true,episodes:[{contentId:"other",name:"Other",posterUrl:"https://fixture.invalid/other.jpg"}]}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    HandleVodDetailKey("OK")
    thumbs = EpisodeCardThumbs()
    sameRow = thumbs.Count() = 5
    previousRight = 0
    for each thumb in thumbs
        if thumb.width * 9 <> thumb.height * 16 or thumb.width <> 288 or thumb.height <> 162 or thumb.translation[1] <> 686 or thumb.translation[0] < 104 or thumb.translation[0] + thumb.width > 1708 or thumb.translation[0] < previousRight then sameRow = false
        previousRight = thumb.translation[0] + thumb.width
    end for
    check_value("Actual series renderer draws five horizontal 16:9 episode images in safe bounds", true, sameRow)
    check_value("Unspecified or portrait artwork fits the card rather than cropping",true,thumbs[0].loadDisplayMode="scaleToFit" and thumbs[1].loadDisplayMode="scaleToFit" and thumbs[2].loadDisplayMode="scaleToFit")
    sharedBadges=[]
    for each child in m.vodDetailOverlay.children
        if child.text="Arte de serie" then sharedBadges.Push(child)
    end for
    check_value("Series artwork is not projected as episode imagery",true,sharedBadges.Count()=0)
    check_value("Own panorama never falls back to the series poster",true,thumbs[2].episodeArtworkItem.backdropUrl="https://fixture.invalid/episode-three.jpg" and thumbs[2].episodeArtworkFallback.posterUrl=invalid)
    frame = invalid
    for each child in m.vodDetailOverlay.children
        if child.kind = "FocusFrame" and child.translation[1] = 676 then frame = child
    end for
    check_value("Selected episode focus is a single rectangular card frame", true, frame <> invalid and frame.frameWidth = 308 and frame.frameHeight = 270 and frame.translation[0] = 104)
    m.vodDetailSeasons[0].ownerUnresolved=true
    m.vodDetailRegion="seasons"
    RenderVodDetail()
    warning=invalid : alternate=invalid
    for each child in m.vodDetailOverlay.children
        if child.text="No se pudo verificar esta temporada. Selecciona otra." then warning=child
        if child.text="Temporada 2" then alternate=child
    end for
    check_value("Unverified season shows a warning instead of actionable episode cards",true,warning<>invalid and EpisodeCardThumbs().Count()=0)
    check_value("Unverified season retains other season choices and their original rows",true,alternate<>invalid and m.vodDetailSeasons[0].episodes.Count()=7 and m.vodDetailSeasons[1].episodes.Count()=1)
    m.vodDetailSeasonIdx=1
    RenderVodDetail()
    check_value("Another verified season still renders its episode card",true,EpisodeCardThumbs().Count()=1)
    m.vodDetailSeasons[0].ownerUnresolved=false
    m.vodDetailSeasonIdx=0 : m.vodDetailRegion="episodes"
    RenderVodDetail()
    HandleVodDetailKey("right")
    check_value("Right browses the next episode without changing season or playing", true, m.vodDetailEpisodeIdx = 1 and m.vodDetailSeasonIdx = 0 and m.vodDetailRegion = "episodes" and m.playRequests = 0)
    m.vodDetailEpisodeIdx = 1
    HandleVodDetailKey("up")
    check_value("Up from any episode returns to the season rail with its exact focus", true, m.vodDetailRegion = "seasons" and m.vodDetailSeasons[0].selectedEpisodeId = "chapter-2" and m.playRequests = 0)
    HandleVodDetailKey("OK")
    check_value("Returning from season rail restores the exact selected card", true, m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx = 1)
    for i = 1 to 5
        HandleVodDetailKey("right")
    end for
    thumbs = EpisodeCardThumbs()
    labels = []
    focusFrame = invalid
    hint = invalid
    for each child in m.vodDetailOverlay.children
        if child.kind = "Label" and child.translation <> invalid and child.translation[1] = 854 then labels.Push(child.text)
        if child.kind = "FocusFrame" and child.translation[1] = 676 then focusFrame = child
        if child.text = "← → Episodios · ↑ Temporadas · OK Abrir ficha" then hint = child
    end for
    check_value("Scrolling reaches the last chapter with five ordered visible cards", true, m.vodDetailEpisodeIdx = 6 and thumbs.Count() = 5 and labels.Join(",") = "E3  ·  Chapter 3,E4  ·  Chapter 4,E5  ·  Chapter 5,E6  ·  Chapter 6,E7  ·  Chapter 7")
    check_value("Rightmost focus and guide stay inside safe area without overlap", true, focusFrame <> invalid and focusFrame.translation[0] = 1400 and focusFrame.translation[0] + focusFrame.frameWidth = 1708 and focusFrame.translation[1] + focusFrame.frameHeight = 946 and hint <> invalid and hint.translation[1] = 954 and hint.translation[1] + hint.height <= 1026)
    HandleVodDetailKey("right")
    HandleVodDetailKey("down")
    check_value("Right boundary and Down never wrap, tune or change selected episode", true, m.vodDetailEpisodeIdx = 6 and m.vodDetailSeasonIdx = 0 and m.playRequests = 0)
    HandleVodDetailKey("left")
    check_value("Left moves one episode within the row rather than exiting the rail", true, m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx = 5)
    HandleVodDetailKey("up")
    HandleVodDetailKey("right")
    HandleVodDetailKey("OK")
    check_value("Adjacent season has its own initial focus", true, m.vodDetailSeasonIdx = 1 and m.vodDetailEpisodeIdx = 0 and m.vodDetailRegion = "episodes")
    HandleVodDetailKey("up")
    HandleVodDetailKey("left")
    HandleVodDetailKey("OK")
    check_value("Return to original season restores chapter identity after viewport shift", true, m.vodDetailSeasonIdx = 0 and m.vodDetailEpisodeIdx = 5 and m.vodDetailSeasons[0].episodes[m.vodDetailEpisodeIdx].contentId = "chapter-6")
    m.watchRegistry = {raw:FormatJson([{scope:CurrentWatchScope(),contentId:"chapter-6",seriesId:"season-a",position:42}]),reads:0,Exists:WatchExists,Read:WatchRead}
    m.vodDetailSeasons[0].episodes[5].fixtureCodec = "H.264/AVC"
    m.vodDetailSeasons[0].episodes[5].backdropUrl = "https://fixture.invalid/wide.jpg"
    m.vodDetailSeasons[0].episodes[5].posterUrl = "https://fixture.invalid/portrait.jpg"
    RenderVodDetail()
    title = invalid : marker = invalid : codec = invalid : image = invalid
    for each child in m.vodDetailOverlay.children
        if child.text = "E6  ·  Chapter 6" then title = child
        if child.text = "Continuar viendo" then marker = child
        if child.text = "H.264/AVC" then codec = child
        if child.episodeArtworkItem <> invalid
            if child.episodeArtworkItem.backdropUrl = "https://fixture.invalid/wide.jpg" then image = child
        end if
    end for
    check_value("Card title, progress and codec occupy distinct in-card geometry with one watch snapshot", true, title <> invalid and title.maxLines = 2 and title.translation[1] + title.height <= marker.translation[1] and marker.translation[0] + marker.width <= codec.translation[0] and codec.translation[1] + codec.height <= 946 and m.watchRegistry.reads = 1)
    check_value("Explicit panorama takes precedence with portrait fallback and aspect-preserving scale", true, image <> invalid and image.loadDisplayMode = "scaleToFit" and image.episodeArtworkFallback.posterUrl = "https://fixture.invalid/portrait.jpg")
    HandleVodDetailKey("OK")
    check_value("Explicit OK opens the exact episode ficha, not playback", true, m.vodDetailMode = "episode" and m.vodDetailItem.contentId = "chapter-6" and m.vodEpisodeParentId = "season-a" and m.playRequests = 0)
    HandleVodDetailKey("back")
    check_value("Back from episode ficha restores the same horizontal row and card without playback", true, m.vodDetailMode = "series" and m.vodDetailRegion = "episodes" and m.vodDetailSeasonIdx = 0 and m.vodDetailEpisodeIdx = 5 and m.playRequests = 0 and EpisodeCardThumbs().Count() = 5)
    HandleVodDetailKey("back")
    check_value("Back from series retains the existing close action without playback", true, m.closeRequests = 1 and m.playRequests = 0)
end sub

sub CheckSeasonOptionLabels()
    series = {name:"Serie sintética",contentId:"root"}
    m.vodDetailSeries=series : m.vodDetailItem=series : m.vodDetailData=invalid
    m.vodDetailMode="series" : m.vodDetailRegion="seasons"
    m.vodDetailLoading=false : m.vodDetailSeasonIdx=0 : m.vodDetailEpisodeIdx=0
    m.vodDetailSeasons=[{key:"1",seasonId:"season-a",episodes:[]},{key:"01",seasonId:"season-b",episodes:[]},{key:"2",seasonId:"season-c",episodes:[]},{key:"3",seasonId:"season-d",episodes:[]},{key:"4",seasonId:"season-e",episodes:[]},{key:"1",seasonId:"season-f",episodes:[]}]
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    labels=[]
    for each child in m.vodDetailOverlay.children
        if Type(child.text)="String" or Type(child.text)="roString"
            if Left(child.text,10)="Temporada " then labels.Push(child.text)
        end if
    end for
    check_value("Distinct normalized season numbers receive stable option positions", "Temporada 1 · opción 1 de 3,Temporada 1 · opción 2 de 3,Temporada 2,Temporada 3,Temporada 4",labels.Join(","))
    m.vodDetailSeasonIdx=5
    RenderVodDetail()
    labels=[] : focused=false
    for each child in m.vodDetailOverlay.children
        if Type(child.text)="String" or Type(child.text)="roString"
            if Left(child.text,10)="Temporada " then labels.Push(child.text)
        end if
        if child.kind="FocusFrame" and child.translation[1]=570 then focused=child.translation[0]=1392
    end for
    check_value("Option numbering spans the entire rail without changing focus or identity",true,labels.Join(",")="Temporada 1 · opción 2 de 3,Temporada 2,Temporada 3,Temporada 4,Temporada 1 · opción 3 de 3" and focused and m.vodDetailSeasons[m.vodDetailSeasonIdx].seasonId="season-f")
    m.vodDetailSeasons=[{key:"1",seasonId:"same",episodes:[]},{key:"01",seasonId:"same",episodes:[]},{key:"2",seasonId:"another",episodes:[]}]
    m.vodDetailSeasonIdx=0
    RenderVodDetail()
    labels=[]
    for each child in m.vodDetailOverlay.children
        if Type(child.text)="String" or Type(child.text)="roString"
            if Left(child.text,10)="Temporada " then labels.Push(child.text)
        end if
    end for
    check_value("Repeated ID alone does not invent another option","Temporada 1,Temporada 1,Temporada 2",labels.Join(","))

end sub

function FindDetailRailNode(id as String) as Object
    if m.nodes[id]=invalid then m.nodes[id]={}
    return m.nodes[id]
end function
sub RefreshFavCategoryLabel()
end sub
sub EnterContent()
    m.railDispatches++
    m.railDispatchedIndex=m.navCursor
    m.railDispatchedRegion=m.region
end sub
sub CheckDetailRailJourney()
    m.NAV=[{id:"vod"},{id:"home"},{id:"search"}]
    m.navIdx=0 : m.navCursor=0 : m.region="grid"
    m.top={FindNode:FindDetailRailNode,nodes:{},SetFocus:SynopsisFixtureFocus,focusCount:0}
    m.rail={visible:false} : m.content={visible:false}
    m.brandGroup={} : m.navRows=[] : m.navBgs=[] : m.navFocus=[] : m.navIcons=[] : m.navLabels=[]
    for i=0 to m.NAV.Count()-1
        m.navRows.Push({}) : m.navBgs.Push({}) : m.navFocus.Push({}) : m.navIcons.Push({}) : m.navLabels.Push({})
    end for
    m.playRequests=0 : m.closeRequests=0 : m.railDispatches=0
    m.vodDetailMode="movie" : m.vodDetailRegion="play"
    m.vodDetailItem={contentId:"title",name:"Movie"} : m.vodDetailData=invalid
    m.vodDetailLoading=false : m.vodErrorActive=false
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    m.player={visible:false}
    RenderVodDetail()
    g=m.vodDetailOverlay
    check_value("Normal detail exposes fixed main rail and scaled FHD viewport",true,m.rail.visible=true and g.translation<>invalid and g.scale<>invalid)
    if g.scale<>invalid and g.translation<>invalid
        check_value("Detail viewport stays within FHD without stretching",true,g.scale[0]=g.scale[1] and g.translation[0]>=300 and g.translation[0]+1920*g.scale[0]<=1920 and g.translation[1]+1080*g.scale[1]<=1080)
    else
        check_value("Detail viewport stays within FHD without stretching",true,false)
    end if
    HandleVodDetailKey("left")
    check_value("Left enters the main navigation rail without starting playback",true,m.vodDetailRailFocused=true and m.navCursor=0 and m.playRequests=0)
    detailFrames=0
    for each child in g.children
        if child.kind="FocusFrame" then detailFrames++
    end for
    check_value("Navigation owns the only focus frame",true,m.top.nodes.navFrame0.visible=true and detailFrames=0)
    HandleVodDetailKey("down")
    check_value("Down changes only navigation selection while detail remains",true,m.navCursor=1 and m.vodDetailMode="movie" and m.playRequests=0 and m.railDispatches=0)
    HandleVodDetailKey("right")
    check_value("Right restores exact movie play focus without dispatch",true,m.vodDetailRailFocused<>true and m.vodDetailRegion="play" and m.navCursor=0 and m.railDispatches=0)
    detailFrames=0
    for each child in g.children
        if child.kind="FocusFrame" then detailFrames++
    end for
    check_value("Returning to detail restores its own frame and retires rail focus",true,m.top.nodes.navFrame0.visible=false and detailFrames=1)
    HandleVodDetailKey("left")
    HandleVodDetailKey("down")
    HandleVodDetailKey("OK")
    check_value("OK on rail retires detail and dispatches selected principal navigation",true,m.closeRequests=1 and m.railDispatches=1 and m.railDispatchedIndex=1 and m.railDispatchedRegion="nav" and m.playRequests=0)
    m.vodRetainedDetail={phase:"paused",previewRect:[104,92,400,225]}
    m.player.visible=true
    RenderVodDetail()
    check_value("Retained native mini viewport keeps its original coordinates",true,m.rail.visible=false and FormatJson(g.translation)="[0,0]" and FormatJson(g.scale)="[1,1]")
end sub

sub CheckEpisodeProgressCards()
    scope=CurrentWatchScope()
    m.watchRegistry={raw:FormatJson([{scope:scope,contentId:"complete",seriesId:"season-a",position:100,duration:100,completed:true},{scope:scope,contentId:"partial",seriesId:"season-a",position:25,duration:100},{scope:scope,contentId:"legacy",seriesId:"season-a",position:30},{scope:scope,contentId:"ambiguous",seriesId:"season-a",position:10,duration:100},{scope:scope,contentId:"ambiguous",seriesId:"season-a",position:20,duration:100},{scope:scope,contentId:"foreign-season",seriesId:"season-b",position:100,duration:100,completed:true}]),reads:0,Exists:WatchExists,Read:WatchRead}
    series={contentId:"root",name:"Serie sintética"}
    m.vodDetailSeries=series : m.vodDetailItem=series : m.vodDetailData=invalid
    m.vodDetailMode="series" : m.vodDetailRegion="episodes"
    m.vodDetailSeasonIdx=0 : m.vodDetailEpisodeIdx=0
    m.vodDetailLoading=false : m.vodErrorActive=false
    m.vodDetailSeasons=[{key:"1",seasonId:"season-a",episodes:[{contentId:"complete",episodeNumber:1,posterUrl:"https://fixture.invalid/complete.jpg"},{contentId:"partial",title:"Título real",posterUrl:"https://fixture.invalid/partial.jpg"},{contentId:"legacy",episodeNumber:3},{contentId:"ambiguous",episodeNumber:4},{contentId:"foreign-season",episodeNumber:5}]}]
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    seen=0 : resume=0 : bars=[] : tracks=0
    for each child in m.vodDetailOverlay.children
        if child.text="Visto" and child.translation[0]=114 then seen++
        if child.text="Continuar viendo" then resume++
        if Left(SafeStr(child.id),19)="episodeProgressFill" then bars.Push(child)
        if Left(SafeStr(child.id),20)="episodeProgressTrack" then tracks++
    end for
    check_value("Only confirmed completion for the exact parent is marked seen",1,seen)
    check_value("Partial and legacy progress show resume while duplicates remain inert",2,resume)
    valid=false
    if bars.Count()=2
        valid=bars[0].width=288 and bars[1].width=72 and bars[0].translation[1]=850 and bars[1].translation[1]=850
    end if
    check_value("Confirmed duration renders full and one-quarter bars",true,valid)
    check_value("Legacy durationless and ambiguous progress have no fabricated track",2,tracks)
    check_value("All five cards share one scoped progress snapshot",1,m.watchRegistry.reads)
end sub

function FixtureMovieNode(id as String) as Dynamic
    for each child in m.vodDetailOverlay.children
        if child.id=id then return child
    end for
    return invalid
end function
sub CheckCinematicMovie()
    scope=CurrentWatchScope()
    m.vodDetailMode="movie" : m.vodDetailRegion="play"
    m.vodDetailItem={contentId:"movie",name:"Film",year:"2024",genres:"Drama",duration:"180",backdropUrl:"https://fixture.invalid/wide.jpg"}
    m.vodDetailData={contentId:"foreign",year:"1999",backdropUrl:"https://fixture.invalid/other.jpg"}
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    m.vodDetailLoading=false : m.vodErrorActive=false
    m.vodDetailContextRetired=false : m.vodSynopsisExpanded=false
    m.fixtureFavoriteContext="provider"
    m.vodDetailViewContext={scope:scope,catalogContext:m.fixtureFavoriteContext}
    m.playRequests=0
    m.top={visible:true,SetFocus:SynopsisFixtureFocus,focusCount:0}
    m.watchRegistry={raw:FormatJson([{scope:scope,contentId:"movie",seriesId:"",position:90,duration:180}]),reads:0,Exists:WatchExists,Read:WatchRead}
    RenderVodDetail()
    artwork=invalid
    for each child in m.vodDetailOverlay.children
        if child.kind="Poster" and child.translation<>invalid
            if child.translation[0]=936 and child.translation[1]=104 then artwork=child
        end if
    end for
    check_value("Movie owns a right 16:9 panorama without duplicate full backdrop",true,artwork<>invalid and artwork.width=832 and artwork.height=468 and m.artworkItem.backdropUrl="https://fixture.invalid/wide.jpg" and FixtureMovieNode("vodCinematicBackdrop")=invalid)
    title=FixtureMovieNode("vodDetailTitle") : meta=FixtureMovieNode("vodDetailMetadata")
    check_value("Movie information uses owned left column and actual metadata",true,title.translation[0]=104 and title.translation[0]+title.width<936 and meta.translation[0]=104 and Instr(1,meta.text,"2024")>0 and Instr(1,meta.text,"Drama")>0 and Instr(1,meta.text,"180")=0 and Instr(1,meta.text,"1999")=0)
    progress=FixtureMovieNode("vodMovieProgress")
    check_value("Confirmed local position and duration render progress without autoplay",true,progress<>invalid and progress.width=380)
    label=FixtureMovieNode("vodMovieResumeLabel")
    check_value("Confirmed movie exposes continue and restart choice",true,label<>invalid and Instr(1,label.text,"Continuar")>0 and Instr(1,label.text,"3 min")>0)
    restart=FixtureMovieNode("vodMovieRestartAction")
    check_value("Confirmed movie renders separate restart action",true,restart<>invalid and restart.text="Reproducir desde el principio")
    HandleVodDetailKey("OK")
    check_value("Play focus dispatches explicit resume with effective owned position",true,m.fixturePlayChoice="resume" and m.fixturePlaySelection<>invalid and m.fixturePlaySelection.position=90 and ResolveExplicitVodResume(m.fixturePlaySelection,"movie","")=90)
    HandleVodDetailKey("right")
    check_value("Right selects restart without dispatch",true,m.vodDetailRegion="restart" and m.playRequests=1)
    HandleVodDetailKey("OK")
    check_value("Restart dispatches explicit start",true,m.fixturePlayChoice="start" and m.playRequests=2)
    m.watchRegistry.raw=FormatJson([{scope:scope,contentId:"movie",seriesId:"",position:100,duration:180}])
    HandleVodDetailKey("OK")
    check_value("Changed progress invalidates the rendered action without dispatch",2,m.playRequests)
    m.fixtureFavoriteContext="foreign"
    HandleVodDetailKey("OK")
    check_value("Changed technical context cannot dispatch restart",2,m.playRequests)
    m.fixtureFavoriteContext="provider"
    m.vodDetailRegion="play"
    RenderVodDetail()
    m.top.visible=false
    HandleVodDetailKey("OK")
    check_value("Hidden host cannot activate the displayed movie action",2,m.playRequests)
    m.top.visible=true
    m.fixtureResumePreference="start"
    m.vodMovieResumeFocusInitialized=false : m.vodDetailRegion="play"
    RenderVodDetail()
    check_value("Initial explicit preference selects restart", "restart",m.vodDetailRegion)
    HandleVodDetailKey("left")
    RenderVodDetail()
    check_value("Rerender preserves manual choice over default preference", "play",m.vodDetailRegion)
    m.fixtureResumePreference="resume"
    m.watchRegistry.raw=FormatJson([{scope:scope,contentId:"movie",seriesId:"",position:90},{scope:scope,contentId:"movie",seriesId:"",position:91}])
    RenderVodDetail()
    check_value("Contradictory progress never displays continue or progress bar",true,FixtureMovieNode("vodMovieProgress")=invalid and FixtureMovieNode("vodMovieResumeLabel")=invalid)
    m.vodDetailItem.duration="02:08:00"
    RenderVodDetail()
    check_value("Explicit movie duration is displayed without foreign detail data",true,Instr(1,FixtureMovieNode("vodDetailMetadata").text,"02:08:00")>0)
    m.vodDetailItem.duration="128:00"
    RenderVodDetail()
    check_value("Unexpected duration format is omitted",0,Instr(1,FixtureMovieNode("vodDetailMetadata").text,"128:00"))
    m.vodDetailItem.duration="02:60:00"
    RenderVodDetail()
    check_value("Malformed duration components are omitted",0,Instr(1,FixtureMovieNode("vodDetailMetadata").text,"02:60:00"))
    m.vodDetailItem.duration=180
    RenderVodDetail()
    check_value("Numeric duration remains omitted without units",0,Instr(1,FixtureMovieNode("vodDetailMetadata").text,"180"))
    m.vodDetailItem.duration="12:34"
    RenderVodDetail()
    check_value("Explicit minutes and seconds are displayed",true,Instr(1,FixtureMovieNode("vodDetailMetadata").text,"12:34")>0)
    m.vodDetailItem.Delete("backdropUrl")
    m.vodDetailItem.posterUrl="https://fixture.invalid/portrait.jpg"
    RenderVodDetail()
    check_value("Portrait is not fabricated into panoramic background",invalid,FixtureMovieNode("vodCinematicBackdrop"))
    m.vodRetainedDetail={phase:"paused",previewRect:[936,104,832,468]}
    m.vodDetailItem.backdropUrl="https://fixture.invalid/wide.jpg"
    RenderVodDetail()
        overlap=false
    for each child in m.vodDetailOverlay.children
        if child.kind="Rectangle" and child.translation<>invalid
            if child.translation[0]<1768 and child.translation[0]+child.width>936 and child.translation[1]<572 and child.translation[1]+child.height>104 then overlap=true
        end if
    end for
    check_value("Retained right mini preserves aperture without backdrop or durable choice",true,not overlap and FixtureMovieNode("vodCinematicBackdrop")=invalid and FixtureMovieNode("vodMovieProgress")=invalid and FixtureMovieNode("vodDetailTitle").translation[0]=104)
    m.vodDetailMode="episode"
    m.vodDetailItem={contentId:"episode",name:"Episode",episodeNumber:2,seasonNumber:1}
    m.vodDetailSeasons=[] : m.vodDetailSeasonIdx=0
    m.vodDetailData=invalid
    RenderVodDetail()
    overlap=false
    for each child in m.vodDetailOverlay.children
        if child.translation<>invalid and child.width<>invalid and child.height<>invalid
            if child.translation[0]<1768 and child.translation[0]+child.width>936 and child.translation[1]<572 and child.translation[1]+child.height>104 then overlap=true
        end if
    end for
    check_value("Retained episode uses left information without overlapping right preview",true,not overlap and FixtureMovieNode("vodDetailTitle").translation[0]=104 and FixtureMovieNode("vodDetailSynopsis").translation[0]=104)
    m.vodRetainedDetail=invalid
    RenderVodDetail()
    check_value("Ordinary episode retains the original information column",560,FixtureMovieNode("vodDetailTitle").translation[0])
    m.vodDetailLoading=true
    for each mode in ["movie","series","episode"]
        m.vodDetailMode=mode
        if mode="series" then m.vodDetailSeries={contentId:"series",name:"Series"}
        RenderVodDetail()
        indicator=invalid : loadingLabel=invalid
        for each visual in m.vodDetailOverlay.children
            if visual.kind="LoadingIndicator" then indicator=visual
            if visual.text="Cargando información..." then loadingLabel=visual
        end for
        centered=false
        if indicator<>invalid and loadingLabel<>invalid
            centered=indicator.translation[0]+indicator.centerWidth/2=960 and loadingLabel.translation[0]+loadingLabel.width/2=960 and loadingLabel.horizAlign="center"
            centered=centered and indicator.translation[1]+indicator.centerHeight<=loadingLabel.translation[1] and loadingLabel.translation[1]+loadingLabel.height<=820
        end if
        check_value("Loading is centered within unoccupied detail area: "+mode,true,centered)
    end for
end sub

sub CheckTechnicalSeasonLabels()
    series = {name:"Serie sintética T1",contentId:"series"}
    generated = {name:"Serie sintética T1_1",episodeNumber:1,seasonNumber:1,contentId:"episode-a"}
    coded = {name:"T1_2",episodeNumber:2,seasonNumber:1,contentId:"episode-b"}
    human = {name:"Serie sintética T1_3",title:"La llegada",episodeNumber:3,seasonNumber:1,contentId:"episode-c"}
    conflict = {name:"Serie sintética T1_99",episodeNumber:4,seasonNumber:1,contentId:"episode-d"}
    m.vodDetailSeries = series : m.vodDetailItem = series : m.vodDetailData = invalid : m.vodDetailSeriesData = invalid
    m.vodDetailMode = "series" : m.vodDetailRegion = "episodes"
    m.vodDetailLoading = false : m.vodErrorActive = false : m.vodSynopsisExpanded = false
    m.vodDetailSeasonIdx = 0 : m.vodDetailEpisodeIdx = 0
    m.vodDetailSeasons = [{key:"1",name:"Temporada 1",seasonId:"season-one",episodes:[generated,coded,human,conflict]}]
    m.vodDetailOverlay = {children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    labels = {}
    for each child in m.vodDetailOverlay.children
        if child.text <> invalid then labels[SafeStr(child.text)] = true
    end for
    check_value("Season-coded series heading does not repeat on every episode", true, labels.DoesExist("Episodio 1") and not labels.DoesExist("E1  ·  Serie sintética T1_1"))
    check_value("Standalone corroborated season code is not a descriptive title", true, labels.DoesExist("Episodio 2") and not labels.DoesExist("E2  ·  T1_2"))
    check_value("Descriptive alias survives generated name with season suffix", true, labels.DoesExist("E3  ·  La llegada"))
    check_value("Conflicting index remains as delivered", true, labels.DoesExist("E4  ·  Serie sintética T1_99"))
    repeated = {name:"Serie sintética T1",episodeNumber:1,seasonNumber:1,contentId:"episode-a"}
    m.vodDetailSeasons[0].episodes[0] = repeated
    RenderVodDetail()
    repeatedLabels = {}
    for each child in m.vodDetailOverlay.children
        if child.text <> invalid then repeatedLabels[SafeStr(child.text)] = true
    end for
    check_value("Repeated exact series and season becomes independently numbered episode", true, repeatedLabels.DoesExist("Episodio 1") and not repeatedLabels.DoesExist("E1  ·  Serie sintética T1"))
    check_value("Repeated season label does not override human chapter alias", "La llegada", VodDetailTitle({name:"Serie sintética T1",title:"La llegada",contentId:"episode-a"},invalid,"Episodio 1","Serie sintética T1","1","1"))
    check_value("Bare series, standalone season and contradictory season remain intact", true, not IsGeneratedVodEpisodeTitle("Serie sintética","Serie sintética","1","1") and not IsGeneratedVodEpisodeTitle("T1","Serie sintética","1","1") and not IsGeneratedVodEpisodeTitle("Serie sintética T2","Serie sintética","1","1") and not IsGeneratedVodEpisodeTitle("Otra serie T1","Serie sintética","1","1") and not IsGeneratedVodEpisodeTitle("Serie sintética T1","Serie sintética","1",""))
    m.vodDetailOverlay.children = []
    OpenVodEpisodeDetail(generated)
    check_value("Simplified detail retains exact selected episode and parent", true, FixtureDetailText("title") = "Episodio 1" and m.vodDetailItem.contentId = "episode-a" and m.vodEpisodeParentId = "season-one")
    check_value("Corroborated zero padded season heading strips technical suffix", "Serie sintética", VodSeriesHeading({name:"Serie sintética T01",seasonNumber:1},invalid))
    check_value("Different or unknown season heading is not silently normalized", true, VodSeriesHeading({name:"Serie sintética T2",seasonNumber:1},invalid) = "Serie sintética T2" and VodSeriesHeading({name:"Serie sintética T1"},invalid) = "Serie sintética T1")
    check_value("Descriptive, foreign and uncorroborated names remain intact", true, not IsGeneratedVodEpisodeTitle("Serie sintética T1_1 El inicio","Serie sintética T1","1","1") and not IsGeneratedVodEpisodeTitle("Otra serie T1_1","Serie sintética T1","1","1") and not IsGeneratedVodEpisodeTitle("T1_1","Serie sintética T1","1",""))
end sub

function CurrentPortalCatalogContext() as Dynamic
    return m.fixtureFavoriteContext
end function
function FixtureDetailFavoriteRegistry() as Object
    return m.detailFavoriteRegistry
end function
function DetailFavoriteExists(key as String) as Boolean
    return m.data.DoesExist(key)
end function
function DetailFavoriteRead(key as String) as String
    return m.data[key]
end function
function DetailFavoriteWrite(key as String,value as String) as Boolean
    m.attempts++
    if m.reject then return false
    m.data[key]=value
    return true
end function
function DetailFavoriteDelete(key as String) as Boolean
    m.data.Delete(key)
    return true
end function
function DetailFavoriteFlush() as Boolean
    return true
end function
function IsHomeShelf(kind = "" as String) as Boolean
    return false
end function
function IsVodFavoriteShelf() as Boolean
    return false
end function
sub LoadFavoriteShelf()
end sub
sub LoadHomeFavoriteShelf()
end sub
function FavoriteDetailIcon() as String
    for each child in m.vodDetailOverlay.children
        if child.id="vodDetailFavoriteIcon" then return child.uri
    end for
    return ""
end function

function FixtureFavoriteAudioGuide() as Object
    return m.favoriteAudioGuide
end function
function RecordFavoriteSpeech(value as String, flush as Boolean, dontRepeat as Boolean) as Integer
    m.spoken.Push(value)
    return m.spoken.Count()
end function
sub CheckDetailFavorites()
    m.fixtureFavoriteContext="provider-config"
    m.favoriteAudioGuide={spoken:[],Say:RecordFavoriteSpeech}
    m.favoritesScope=CurrentWatchScope() : m.vodFavs={}
    foreign="v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    stored=FormatJson([{scope:m.favoritesScope,items:[{channelCode:"live"}],vodItems:[]},{scope:foreign,items:[],vodItems:[{contentId:"foreign"}]}])
    m.detailFavoriteRegistry={data:{favoritesScopedV1:stored},attempts:0,reject:false,Exists:DetailFavoriteExists,Read:DetailFavoriteRead,Write:DetailFavoriteWrite,Delete:DetailFavoriteDelete,Flush:DetailFavoriteFlush}
    m.vodDetailViewContext={scope:m.favoritesScope,catalogContext:m.fixtureFavoriteContext}
    m.vodDetailContextRetired=false : m.favoritesPersistenceSuspended=false
    m.vodDetailItem={contentId:"movie-one",name:"Movie"} : m.vodDetailData=invalid
    m.vodDetailMode="movie" : m.vodDetailRegion="play" : m.vodDetailLoading=false
    m.vodErrorActive=false : m.vodSynopsisExpanded=false : m.playRequests=0 : m.detailFavoriteRegistry.attempts=0
    m.top={visible:true,SetFocus:SynopsisFixtureFocus,focusCount:0}
    m.vodDetailOverlay={visible:true,children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    check_value("Movie detail offers a visible add action","pkg:/images/ui/star_outline.png",FavoriteDetailIcon())
    HandleVodDetailKey("right")
    check_value("Right focuses favorite instead of playback",true,m.vodDetailRegion="favorite" and m.playRequests=0)
    icon=invalid : textButton=false : focusStar=false
    for each child in m.vodDetailOverlay.children
        if child.id="vodDetailFavoriteIcon" then icon=child
        if child.id="vodDetailFavoriteLabel" then textButton=true
        if child.kind="FocusFrame" and child.translation[0]=464 and child.frameWidth=72 and child.frameHeight=72 then focusStar=true
    end for
    check_value("Favorite uses only a compact blue star and rectangular focus",true,icon<>invalid and not textButton and focusStar and icon.width=52 and icon.height=52 and icon.blendColor=THEME_ACCENT_LT())
    check_value("Entering the star announces the actual action through screen reader",true,m.favoriteAudioGuide.spoken.Count()=1 and m.favoriteAudioGuide.spoken[0]="Agregar a Favoritos")
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("OK")
    check_value("Focused OK adds the exact movie and reflects removal",true,m.detailFavoriteRegistry.attempts=1 and FavoriteDetailIcon()="pkg:/images/ui/star_white.png" and m.vodFavs[FormatJson(["movie","movie-one"])]<>invalid)
    check_value("Successful toggle announces the now-filled state action",true,m.favoriteAudioGuide.spoken.Count()=2 and m.favoriteAudioGuide.spoken[1]="Quitar de Favoritos")
    m.detailFavoriteRegistry.reject=true
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("OK")
    check_value("Failed storage keeps the existing removal action",true,m.detailFavoriteRegistry.attempts=2 and FavoriteDetailIcon()="pkg:/images/ui/star_white.png")
    m.detailFavoriteRegistry.reject=false
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("OK")
    check_value("Second confirmed toggle removes the same movie",true,m.detailFavoriteRegistry.attempts=3 and FavoriteDetailIcon()="pkg:/images/ui/star_outline.png")
    HandleVodDetailKey("left")
    check_value("Left returns to Reproducir without starting it",true,m.vodDetailRegion="play" and m.playRequests=0)
    HandleVodDetailKey("right")
    m.fixtureFavoriteContext="different-provider"
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("OK")
    check_value("A retired provider cannot mutate favorites",true,m.detailFavoriteRegistry.attempts=3 and FavoriteDetailIcon()="")
    m.fixtureFavoriteContext="provider-config"
    m.vodDetailRegion="play"
    RenderVodDetail()
    HandleVodDetailKey("right")
    m.fixtureFavoriteContext="different-provider"
    RenderVodDetail()
    visiblePlayFocus=false
    for each visual in m.vodDetailOverlay.children
        if visual.kind="FocusFrame" and visual.translation[1]=820 and visual.frameWidth=340 then visiblePlayFocus=true
    end for
    check_value("Retired favorite restores a visible playback action without dispatch",true,m.vodDetailRegion="play" and visiblePlayFocus and m.playRequests=0)
    m.fixtureFavoriteContext="provider-config"
    m.vodDetailItem={contentId:"protected",name:"Protected",isLock:true}
    m.vodDetailRegion="play" : m.adultUnlocked=true
    RenderVodDetail()
    check_value("Protected movie has no favorite action even with unlock",true,FavoriteDetailIcon()="")
    m.vodDetailItem={contentId:"series-one",name:"Series",programType:"teleplay"} : m.vodDetailSeries=m.vodDetailItem
    m.vodDetailMode="series" : m.vodDetailRegion="seasons"
    m.vodDetailSeasons=[{seasonId:"one",key:"1",episodes:[]},{seasonId:"two",key:"2",episodes:[]}]
    m.vodDetailSeasonIdx=1 : m.vodDetailEpisodeIdx=0
    RenderVodDetail()
    HandleVodDetailKey("up")
    check_value("Series favorite is visible and reachable above its season rail",true,FavoriteDetailIcon()="pkg:/images/ui/star_outline.png" and m.vodDetailRegion="favorite")
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("OK")
    check_value("Series action adds the root not the selected season",true,m.detailFavoriteRegistry.attempts=4 and m.vodFavs[FormatJson(["series","series-one"])]<>invalid and FavoriteDetailIcon()="pkg:/images/ui/star_white.png")
    if m.vodDetailRegion="favorite" then HandleVodDetailKey("down")
    check_value("Down restores exact season selection without playback",true,m.vodDetailRegion="seasons" and m.vodDetailSeasonIdx=1 and m.playRequests=0)
    groups=ParseJson(m.detailFavoriteRegistry.data.favoritesScopedV1)
    preserved=false
    if groups.Count()=2 and groups[0].vodItems.Count()>0
        preserved=groups[0].items[0].channelCode="live" and groups[0].vodItems[0].contentId="series-one" and groups[1].scope=foreign and groups[1].vodItems[0].contentId="foreign"
    end if
    check_value("Favorite transaction preserves live and foreign scope records",true,preserved)
end sub

sub CheckEpisodeCompactCards()
    series={contentId:"series",name:"Series",posterUrl:"https://fixture.invalid/series.jpg"}
    m.vodDetailSeries=series : m.vodDetailItem=series : m.vodDetailData=invalid
    m.vodDetailMode="series" : m.vodDetailRegion="episodes" : m.vodDetailLoading=false : m.vodErrorActive=false
    m.vodDetailSeasonIdx=0 : m.vodDetailEpisodeIdx=1
    m.vodDetailSeasons=[{key:"1",seasonId:"season",episodes:[{contentId:"real",name:"Real art",posterUrl:"https://fixture.invalid/episode.jpg",duration:"00:42:00"},{contentId:"shared",episodeNumber:2,posterUrl:series.posterUrl},{contentId:"missing",episodeNumber:3,duration:999},{contentId:"inherited",episodeNumber:4,posterUrl:"https://fixture.invalid/season.jpg",_episodeArtworkInherited:true}]}]
    m.watchRegistry={raw:FormatJson([{scope:CurrentWatchScope(),contentId:"shared",seriesId:"season",position:60,duration:120}]),reads:0,Exists:WatchExists,Read:WatchRead}
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    RenderVodDetail()
    thumbs=EpisodeCardThumbs()
    check_value("Only episode-owned art creates a poster",true,thumbs.Count()=1)
    frame=invalid : durationCount=0 : confirmed=0 : compactTitle=0
    for each child in m.vodDetailOverlay.children
        if child.kind="FocusFrame" and child.translation[1]=676 then frame=child
        if child.text="00:42:00" then durationCount++
        if child.text="2 min" then confirmed++
        if child.text="Episodio 2" and child.translation[1]=686 then compactTitle++
    end for
    check_value("Missing and inherited art use compact exact focus, not a blank image",true,frame<>invalid and frame.frameHeight=114 and compactTitle=1)
    check_value("Only explicit formatted or confirmed duration becomes visible",true,durationCount=1 and confirmed=1)
    check_value("One scoped progress read still serves all episode cards",1,m.watchRegistry.reads)
end sub

sub CheckSeriesResumeAction()
    scope=CurrentWatchScope()
    m.fixtureFavoriteContext="provider"
    m.vodDetailViewContext={scope:scope,catalogContext:m.fixtureFavoriteContext}
    m.vodDetailContextRetired=false : m.vodDetailLoading=false : m.vodErrorActive=false
    m.top={visible:true,SetFocus:SynopsisFixtureFocus,focusCount:0}
    m.vodDetailOverlay={visible:true,children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    m.vodDetailSeries={contentId:"series",name:"Series"} : m.vodDetailItem=m.vodDetailSeries
    m.vodDetailMode="series" : m.vodDetailRegion="seasons"
    m.vodDetailSeasonIdx=0 : m.vodDetailEpisodeIdx=0 : m.playRequests=0
    m.vodDetailSeasons=[{key:"1",seasonId:"a",loaded:true,episodes:[{contentId:"same",name:"First"}]},{key:"2",seasonId:"b",loaded:true,episodes:[{contentId:"same",name:"Second"}]}]
    m.watchRegistry={raw:FormatJson([{scope:scope,contentId:"same",seriesId:"b",position:40,duration:120},{scope:scope,contentId:"same",seriesId:"a",position:20,duration:120}]),reads:0,Exists:WatchExists,Read:WatchRead}
    RenderVodDetail()
    action=FixtureMovieNode("vodSeriesResumeAction")
    check_value("Series presents latest verified loaded episode action",true,action<>invalid and action.text="Continuar episodio")
    HandleVodDetailKey("up")
    check_value("Up enters explicit resume focus without playback",true,m.vodDetailRegion="series_resume" and m.playRequests=0)
    if m.vodDetailRegion="series_resume" then HandleVodDetailKey("OK")
    check_value("OK uses the latest exact child and season through existing playback entry",true,m.playRequests=1 and m.vodDetailMode="episode" and m.vodDetailSeasonIdx=1 and m.vodEpisodeParentId="b" and m.vodDetailItem.contentId="same")
    m.vodDetailMode="series" : m.vodDetailItem=m.vodDetailSeries : m.vodDetailRegion="seasons"
    RenderVodDetail()
    HandleVodDetailKey("up")
    m.fixtureFavoriteContext="changed"
    if m.vodDetailRegion="series_resume" then HandleVodDetailKey("OK")
    check_value("Changed provider cannot play a previously offered episode",true,m.playRequests=1 and m.vodDetailMode="series")
    m.fixtureFavoriteContext="provider" : m.vodDetailRegion="seasons"
    RenderVodDetail()
    HandleVodDetailKey("up")
    m.watchRegistry.raw="[]"
    RenderVodDetail()
    seasonFocus=false
    for each visual in m.vodDetailOverlay.children
        if visual.kind="FocusFrame" and visual.translation[1]=570 then seasonFocus=true
    end for
    check_value("Retired series resume restores its visible season focus on redraw",true,m.vodDetailRegion="seasons" and seasonFocus and FixtureMovieNode("vodSeriesResumeAction")=invalid and m.playRequests=1)
    m.vodDetailSeasons[1].episodes[0].isLock=true
    m.vodDetailSeasons[0].episodes[0].isLock=true
    RenderVodDetail()
    check_value("Protected saved episodes do not offer a resume action",invalid,FixtureMovieNode("vodSeriesResumeAction"))
end sub


sub CheckRelatedMovies()
    scope=CurrentWatchScope()
    m.fixtureFavoriteContext="related-provider"
    m.vodDetailMode="movie" : m.vodDetailRegion="play"
    m.vodDetailLoading=false : m.vodErrorActive=false
    m.vodDetailContextRetired=false : m.vodSynopsisExpanded=false
    m.vodDetailViewContext={scope:scope,catalogContext:m.fixtureFavoriteContext}
    m.top={visible:true,SetFocus:SynopsisFixtureFocus,focusCount:0}
    m.vodDetailOverlay={children:[],CreateChild:NewNode,GetChildren:EmptyChildren,RemoveChildren:DropChildren}
    m.content={visible:false} : m.rail={visible:true}
    m.watchRegistry={raw:"[]",reads:0,Exists:WatchExists,Read:WatchRead}
    m.NAV=[{id:"vod",vodCol:76177}]
    m.navIdx=0 : m.catIdx=0 : m.categories=[{tag:"all",name:"Todos"}]
    m.gridState="ready" : m.gridIdx=0 : m.rowOffset=0
    root={contentId:"root",name:"Current film",programType:"movie",genres:"Drama, Action",resolution:String(60,"R")}
    action={contentId:"action",name:"Action film",programType:"movie",genre:"Acción"}
    drama={contentId:"drama",name:"Drama film",programType:"movie",genres:["Drama"]}
    unrelated={contentId:"other",name:"Other",programType:"movie",genre:"Comedy"}
    locked={contentId:"locked",name:"Locked",programType:"movie",genre:"Drama",isLock:true}
    category={contentId:"category",name:"Category only",programType:"movie",categoryName:"Drama"}
    ambiguous={contentId:"duplicate",name:"Duplicate",programType:"movie",genre:"Drama"}
    series={contentId:"series",name:"Series",programType:"teleplay",genre:"Drama"}
    foreign={contentId:"foreign",name:"Foreign",programType:"movie",genre:"Drama",_historyScope:"v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"}
    m.rawItems=[root,action,drama,unrelated,locked,category,ambiguous,{contentId:"duplicate",name:"Duplicate again",programType:"movie",genre:"Drama"},series,foreign]
    malformedField=FixtureRelatedMalformedField()
    malformedFields=[]
    if malformedField="both"
        malformedFields=["programType","seriesContentId"]
    else if malformedField<>""
        malformedFields=[malformedField]
    end if
    for each field in malformedFields
        objectRow={contentId:"malformed-object-"+field,name:"Invalid object movie",programType:"movie",genre:"Drama"}
        objectRow[field]={value:"movie"}
        arrayRow={contentId:"malformed-array-"+field,name:"Invalid array movie",programType:"movie",genre:"Drama"}
        arrayRow[field]=["movie"]
        m.rawItems.Push(objectRow)
        m.rawItems.Push(arrayRow)
    end for
    m.items=m.rawItems
    m.vodDetailItem=root
    m.vodPageCache={}
    key=FormatJson([scope,m.fixtureFavoriteContext,"vod",76177,"all"])
    m.vodPageCache[key]={key:key,storedAt:CreateObject("roDateTime").AsSeconds(),rowsJson:FormatJson(m.rawItems)}
    m.vodCacheActiveKey=key
    m.playRequests=0 : m.relatedOpens=0 : m.closeRequests=0
    RenderVodDetail()
    heading=FixtureMovieNode("vodRelatedHeading")
    first=FixtureMovieNode("vodRelatedCard0")
    second=FixtureMovieNode("vodRelatedCard1")
    present=heading<>invalid and first<>invalid and second<>invalid
    labels=false
    if present then labels=heading.text="Del mismo género · catálogo cargado" and first.text="Action film" and second.text="Drama film" and FixtureMovieNode("vodRelatedCard2")=invalid
    check_value("Only explicitly related public unique loaded films appear",true,labels)
    bounds=false
    if present then bounds=first.translation[0]>=936 and first.translation[1]>=572 and second.translation[0]+second.width<=1768 and second.translation[1]+second.height<=1000
    check_value("Related cards remain below panorama away from left actions",true,bounds)
    overlap=false : badgeExtendsRight=false
    if heading<>invalid
        for each child in m.vodDetailOverlay.children
            if child.translation<>invalid and child.width<>invalid and child.height<>invalid
                if child.translation[1]=639 or child.translation[1]=640
                    if child.translation[0]+child.width>936 then badgeExtendsRight=true
                    if child.translation[0]<heading.translation[0]+heading.width and child.translation[0]+child.width>heading.translation[0] and child.translation[1]<heading.translation[1]+heading.height and child.translation[1]+child.height>heading.translation[1] then overlap=true
                end if
            end if
        end for
    end if
    check_value("Related heading stays below the widest real technical badges",true,badgeExtendsRight and not overlap)
    HandleVodDetailKey("down")
    entered=m.vodDetailRegion="related"
    check_value("Down enters related without playback",true,entered and m.playRequests=0)
    if entered then HandleVodDetailKey("right")
    check_value("Right moves actual related focus without playback",true,entered and FixtureMovieNode("vodRelatedFocus1")<>invalid and m.playRequests=0)
    if entered then HandleVodDetailKey("back")
    check_value("Back returns to the originating action without closing detail",true,entered and m.vodDetailRegion="play" and m.closeRequests=0)
    HandleVodDetailKey("down")
    if m.vodDetailRegion="related" then HandleVodDetailKey("OK")
    check_value("OK opens the exact related movie and restores its catalog focus",true,m.relatedOpens=1 and m.relatedOpenedId="action" and m.gridIdx=1 and m.playRequests=0)
    HandleVodDetailKey("back")
    check_value("Real detail close restores the selected catalog grid",true,m.vodDetailMode="" and m.content.visible and m.rail.visible and m.relatedGridRenderedIndex=1 and m.vodRelatedGridFocusPending=invalid)
    m.vodDetailMode="movie" : m.vodDetailContextRetired=false
    m.vodDetailViewContext={scope:scope,catalogContext:m.fixtureFavoriteContext}
    m.vodDetailItem=root : m.gridIdx=0 : m.vodDetailRegion="play"
    RenderVodDetail()
    HandleVodDetailKey("down")
    m.fixtureFavoriteContext="replacement-provider"
    if m.vodDetailRegion="related" then HandleVodDetailKey("OK")
    check_value("A retired technical owner cannot open a related movie",1,m.relatedOpens)
    RenderVodDetail()
    check_value("Retired context hides the related strip",invalid,FixtureMovieNode("vodRelatedHeading"))
    m.fixtureFavoriteContext="related-provider"
    m.vodDetailRegion="play" : m.vodRetainedDetail={phase:"paused",previewRect:[936,104,832,468]}
    RenderVodDetail()
    check_value("Retained mini playback never presents related controls",invalid,FixtureMovieNode("vodRelatedHeading"))
    m.vodRetainedDetail=invalid
    m.vodDetailViewContext={scope:scope,catalogContext:m.fixtureFavoriteContext}
    m.rawItems=[root,{contentId:"action",name:"Action film",programType:"movie",genre:"Acción",isLock:true},drama]
    RenderVodDetail()
    remaining=FixtureMovieNode("vodRelatedCard0")
    check_value("Retired raw restriction cannot survive in a visible candidate",true,remaining<>invalid and remaining.text="Drama film" and FixtureMovieNode("vodRelatedCard1")=invalid)
    m.vodCacheActiveKey=invalid
    RenderVodDetail()
    check_value("Missing confirmed catalog owner hides the related strip",invalid,FixtureMovieNode("vodRelatedHeading"))
    m.vodCacheActiveKey=key
    caseDistinct={contentId:"Action",name:"Distinct-case film",programType:"movie",genre:"Drama"}
    m.rawItems=[root,action,caseDistinct,drama]
    m.items=m.rawItems
    m.vodPageCache[key].rowsJson=FormatJson(m.rawItems)
    RenderVodDetail()
    third=FixtureMovieNode("vodRelatedCard2")
    distinct=FixtureMovieNode("vodRelatedCard1")
    check_value("Exact identity indexes preserve different case and reject only duplicates",true,distinct<>invalid and distinct.text="Distinct-case film" and third<>invalid and third.text="Drama film")
end sub

sub OpenVodDetail(item as Object)
    m.relatedOpens++
    m.relatedOpenedId=item.contentId
    m.vodDetailItem=item
end sub
function GRID_COLS() as Integer
    return 6
end function
function VisRows() as Integer
    return 2
end function

sub RetireVodResumeSeason()
end sub
sub ClosePlayer(restoreFocus=true as Boolean)
end sub
sub RetireEpisodePosterArtwork()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
end sub
function RestoreHomeOverview() as Boolean
    return false
end function
sub LoadHomeContinueShelf()
end sub
sub LoadHomeRecentShelf()
end sub
sub RenderGrid()
    m.relatedGridRenderedIndex=m.gridIdx
end sub

function Hardware_CodecFromMetadata(data as Dynamic) as String
    return "H.265/HEVC"
end function
function Hardware_CodecSupported(info as Dynamic, codec as String) as Boolean
    return false
end function
function VodAudioForItem(item as Object,data as Dynamic) as String
    return String(60,"A")
end function
