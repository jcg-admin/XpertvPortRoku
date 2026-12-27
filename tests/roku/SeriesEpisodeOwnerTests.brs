function FixtureSameNode(other as Object) as Boolean
    return m.key = other.key
end function
function FixtureSource() as Dynamic
    return m.source
end function
function FixtureData() as String
    return "fixture"
end function
function Api_ParseOp(value as String) as Object
    m.parsed = m.parsed + 1
    return {simpleProgramList:[{name:"Episodio vigente"}]}
end function
function FirstImageUrl(value as Object) as String
    return ""
end function
sub ApplyVodFilter(preserveSelection as Boolean)
    m.items = m.rawItems
end sub
sub RenderHeader()
end sub
sub RenderGrid()
end sub
function Tern(test as Boolean, yes as String, no as String) as String
    if test then return yes
    return no
end function
sub ResetEpisodeProbe()
    m.itemTask = {key:"current",IsSameNode:FixtureSameNode,control:"RUN"}
    m.seriesMode = true
    m.seriesContentId = "fixture-series"
    m.episodeErrorSeriesId = m.seriesContentId
    m.parsed = 0
    m.savedGrid = {rawItems:[{name:"Catálogo anterior"}], items:[{name:"Catálogo anterior"}],
                  gridIdx:3,rowOffset:1,title:"Series"}
    m.rawItems = [{name:"Episodios visibles"}]
    m.items = m.rawItems
    m.sectionTitle = {}
    m.seriesPoster = "fixture-poster"
    m.gridIdx = 2
    m.rowOffset = 1
end sub
sub Main()
    m.failures = 0
    ResetEpisodeProbe()
    OnEpisodesResp({GetRoSGNode:FixtureSource,GetData:FixtureData,source:{key:"retired"}})
    check_value("Retired series node is not parsed", 0, m.parsed)
    check_value("Retired series node cannot replace current episodes", "Episodios visibles", m.rawItems[0].name)
    check_value("Retired series node keeps current selection", 2, m.gridIdx)

    ResetEpisodeProbe()
    outgoing = m.itemTask
    ExitSeries()
    check_value("Exiting series stops the outgoing task", "STOP", outgoing.control)
    check_value("Exiting series invalidates task ownership", true, m.itemTask = invalid)
    OnEpisodesResp({GetRoSGNode:FixtureSource,GetData:FixtureData,source:outgoing})
    check_value("Response after exiting cannot overwrite saved catalog", "Catálogo anterior", m.rawItems[0].name)
    check_value("Response after exiting cannot reset restored selection", 3, m.gridIdx)

    ResetEpisodeProbe()
    OnEpisodesResp({GetRoSGNode:FixtureSource,GetData:FixtureData,source:m.itemTask})
    check_value("Current series response is still parsed", 1, m.parsed)
    check_value("Current series response installs episodes", "Episodio vigente", m.rawItems[0].name)
    check_value("Current episodes inherit series poster when needed", "fixture-poster", m.rawItems[0].posterUrl)
    print "FAILURES=";m.failures
end sub
