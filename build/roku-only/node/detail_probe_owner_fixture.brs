function EventNode() as Object
    return m.node
end function
function EventResult() as Object
    return m.result
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
function ProbeNotice(node as Object, generation as Integer) as Object
    return {node:node,result:{generation:generation,key:"synthetic",id:"fixture",codec:"H.264/AVC"},GetRoSGNode:EventNode,GetData:EventResult}
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function SaveVodCodec(key as String, itemId as String, codec as String) as Boolean
    m.projections = m.projections + 1
    return true
end function
sub RenderVodDetail()
    if m.renders = invalid then m.renders = 0
    m.renders += 1
end sub
sub FixtureUnobserve(field as String)
    m.removed = field
end sub
sub ApplyTileCodecBadge(bg as Object, lbl as Object, codec as String)
end sub
sub Main()
    m.failures = 0
    m.detailProbeGen = 11
    m.projections = 0
    m.vodDetailMode = ""
    retired = {tag:"retired",generation:11,IsSameNode:SameProbe}
    current = {tag:"current",generation:11,IsSameNode:SameProbe}
    OnDetailCodecProbeResult(ProbeNotice(retired,11))
    check_value("Closed detail cannot cache a result from its retired probe", 0, m.projections)
    m.projections = 0
    m.detailProbeTask = current
    m.vodDetailMode = "movies"
    OnDetailCodecProbeResult(ProbeNotice(retired,11))
    check_value("Wrong probe cannot cache a same-generation codec", 0, m.projections)
    m.projections = 0
    OnDetailCodecProbeResult(ProbeNotice(current,10))
    check_value("Current owner still rejects an obsolete result generation", 0, m.projections)
    OnDetailCodecProbeResult(ProbeNotice(current,11))
    check_value("Current probe and generation still persist codec evidence", 1, m.projections)
    if IncludeSeriesReturn()
        episodeProbe = {tag:"episode", IsSameNode:SameProbe, UnobserveField:FixtureUnobserve, control:"RUN"}
        m.detailProbeTask = episodeProbe
        m.vodDetailMode = "episode"
        m.vodDetailSeries = {contentId:"series"}
        m.vodDetailSeriesData = {}
        m.projections = 0
        m.renders = 0
        ReturnToVodSeriesDetail()
        check_value("Returning from episode detaches and stops its probe", true, m.detailProbeTask = invalid and episodeProbe.control = "STOP" and episodeProbe.removed = "probeResult")
        OnDetailCodecProbeResult(ProbeNotice(episodeProbe,11))
        check_value("Queued episode result cannot repaint or persist after return", true, m.renders = 1 and m.projections = 0)
        check_value("Series remains focused on episodes", true, m.vodDetailMode = "series" and m.vodDetailRegion = "episodes")
    end if
    print "FAILURES="; m.failures.ToStr()
end sub
