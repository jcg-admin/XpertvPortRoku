function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function EventOwner() as Object
    return m.node
end function
function EventUrl() as String
    return m.url
end function
function SameProbe(other as Object) as Boolean
    return m.tag = other.tag
end function
sub SetPlaybackUiState(state as String)
    m.projectedState = state
end sub
sub LaunchVodStream(url as String, headers as Dynamic, fmt as String)
    context = "none"
    if headers <> invalid then context = headers.fixture
    m.launches.Push(url + ":" + context + ":" + fmt)
    m.launchUiStates.Push(m.projectedState)
end sub
sub Main()
    m.failures = 0
    m.top = {}
    m.vodGen = 14
    m.vodProbeAttempt = 4
    m.probeTask = {generation:14, attempt:4, tag:"active", IsSameNode:SameProbe}
    m.vodUrls = ["fixture-start","fixture-selected","fixture-index-missing","fixture-list-short"]
    m.vodHeaders = {fixture:"fallback"}
    m.vodUrlHeaders = [{fixture:"initial"},{fixture:"selected"},invalid]
    m.vodVariants = [{format:"mp4"}]
    m.vodVariantIdx = 0
    m.launches = []
    m.launchUiStates = []
    m.projectedState = "loading"
    owner = m.probeTask
    retired = {generation:14, attempt:4, tag:"retired", IsSameNode:SameProbe}
    OnVodHostPicked({node:retired,url:"fixture-selected",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Retired task with same fields and route cannot claim current playback", true, m.launches.Count() = 0 and owner.IsSameNode(m.probeTask))
    owner.attempt = 3
    OnVodHostPicked({node:owner,url:"fixture-selected",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Current node with older attempt cannot consume its result", true, m.launches.Count() = 0 and owner.IsSameNode(m.probeTask))
    owner.attempt = 4
    owner.selectedIndex = 1
    OnVodHostPicked({node:m.probeTask,url:"fixture-selected",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Probe winner keeps the selected route index", 1, m.vodUrlIdx)
    check_value("Probe winner launches with its own synthetic context", "fixture-selected:selected:mp4", m.launches[0])
    OnVodHostPicked({node:owner,url:"fixture-selected",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Duplicate identical route result cannot launch again", true, m.launches.Count() = 1 and m.probeTask = invalid)
    PlayVodUrlAt(0)
    check_value("Explicit retry preserves its own context", "fixture-start:initial:mp4", m.launches[1])
    PlayVodUrlAt(2)
    PlayVodUrlAt(3)
    check_value("Absent entry and a short context list use the same fallback", "fixture-index-missing:fallback:mp4|fixture-list-short:fallback:mp4", m.launches[2] + "|" + m.launches[3])
    PlayVodUrlAt(-1)
    check_value("Invalid route does not launch derivative media", 4, m.launches.Count())
    m.vodUrls = ["fixture-repeat","fixture-repeat"]
    m.vodUrlHeaders = [{fixture:"first-context"},{fixture:"second-context"}]
    owner.selectedIndex = 0
    m.probeTask = owner
    OnVodHostPicked({node:owner,url:"fixture-repeat",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Same URL retains the context of the admitted route", "fixture-repeat:first-context:mp4", m.launches[4])
    owner.selectedIndex = 1
    m.probeTask = owner
    OnVodHostPicked({node:owner,url:"fixture-repeat",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Same URL can select its second route explicitly", "fixture-repeat:second-context:mp4", m.launches[5])
    owner.selectedIndex = 2
    m.probeTask = owner
    OnVodHostPicked({node:owner,url:"fixture-repeat",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Out of range selection does not launch", true, m.launches.Count() = 6 and m.top.state = "error")
    m.probeTask = owner
    m.vodPlaybackState = "PLAYBACK_LOADING"
    OnVodHostPicked({node:owner,url:"",GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Exhausted VOD probe records terminal VOD failure", "PLAYBACK_FAILED", m.vodPlaybackState)
    check_value("Async native or TS handoff retains busy status until playback", "loading", m.launchUiStates[0])
    m.projectedState = "buffering"
    PlayVodUrlAt(0)
    check_value("A retry switches busy feedback back to startup", "loading", m.launchUiStates.Peek())
    if CheckEmptyOwnedRoute()
        m.vodUrls = ["", "https://valid.invalid/video.mp4"]
        m.vodUrlHeaders = [{fixture:"empty-slot"}, {fixture:"second-context"}]
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.top = {}
        m.launches = []
        owner.selectedIndex = 0
        m.probeTask = owner
        emptyNotice = {node:owner,url:"",GetRoSGNode:EventOwner,GetData:EventUrl}
        OnVodHostPicked(emptyNotice)
        check_value("An owned empty probe can use the first viable admitted URL and its index context", true, m.launches.Count() = 1 and m.launches[0] = "https://valid.invalid/video.mp4:second-context:mp4" and m.vodUrlIdx = 1)
        count = m.launches.Count()
        OnVodHostPicked(emptyNotice)
        check_value("A duplicate empty notice cannot start the route twice", count, m.launches.Count())
        m.probeTask = owner
        owner.selectedIndex = 1
        OnVodHostPicked({node:owner,url:"https://unlisted.invalid/video.mp4",GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("A mismatched nonempty result cannot invent a route", true, m.launches.Count() = count and m.top.state = "error")
    end if
    if CheckExplicitRejection()
        m.top = {}
        m.vodPlaybackState = "PLAYBACK_LOADING"
        m.vodUrls = ["https://test.invalid/a"]
        m.vodUrlHeaders = [{fixture:"not-media"}]
        m.probeTask = owner
        owner.sourceOutcome = "non_media"
        m.nextProbeVariant = true
        m.variantRecoveries = 0
        launchCount = m.launches.Count()
        OnVodHostPicked({node:owner,url:"",GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("Explicit non-media never launches the rejected route and can try another admitted variant", true, m.launches.Count() = launchCount and m.variantRecoveries = 1)
        m.probeTask = owner
        owner.sourceOutcome = "access_denied"
        launchCount = m.launches.Count()
        OnVodHostPicked({node:owner,url:"",GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("Explicit access denial stops without opening a route or trying a variant", true, m.launches.Count() = launchCount and m.variantRecoveries = 1 and m.vodPlaybackState = "PLAYBACK_FAILED")
    end if
    if CheckObservedRouteFormat()
        observedOwner = {generation:14, attempt:4, tag:"probe-format", IsSameNode:SameProbe, selectedIndex:0}
        m.vodVariants = [{format:"hls"}]
        m.vodUrlHeaders = [{fixture:"range-context"}]
        m.launches = []
        m.probeTask = observedOwner
        actualRoute = "https://example.invalid/watch"
        m.vodUrls = [actualRoute]
        observedOwner.observedFormat = "mp4"
        OnVodHostPicked({node:observedOwner,url:actualRoute,GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("A recognized response format identifies an extensionless route", actualRoute + ":range-context:mp4", m.launches.Peek())
        m.probeTask = observedOwner
        explicitRoute = "https://example.invalid/playlist.m3u8?fixture=mp4"
        m.vodUrls = [explicitRoute]
        OnVodHostPicked({node:observedOwner,url:explicitRoute,GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("A contradictory response cannot change an explicit manifest path", explicitRoute + ":range-context:hls", m.launches.Peek())
        m.probeTask = observedOwner
        m.vodUrls = [actualRoute]
        observedOwner.observedFormat = "nonsense"
        OnVodHostPicked({node:observedOwner,url:actualRoute,GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("An unknown response format preserves the planned route", actualRoute + ":range-context:hls", m.launches.Peek())
        owner.observedFormat = "mp4"
        count = m.launches.Count()
        m.probeTask = observedOwner
        OnVodHostPicked({node:owner,url:actualRoute,GetRoSGNode:EventOwner,GetData:EventUrl})
        check_value("A retired probe cannot apply its format to the current route", count, m.launches.Count())
    end if
    if CheckPerRouteHandoff() then CheckExactRouteHandoff(owner)
    if CheckManifestRetry() then CheckObservedManifestRetry(owner)
    print "FAILURES="; m.failures.ToStr()
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
end sub

function TryNextVodVariant(reason as String) as Boolean
    if m.variantRecoveries <> invalid then m.variantRecoveries++
    return m.nextProbeVariant = true
end function

sub CheckExactRouteHandoff(owner as Object)
    m.launches = []
    m.vodVariants = [{format:"mp4"}]
    m.vodVariantIdx = 0
    m.vodUrls = ["https://synthetic.invalid/open.mp4", "https://synthetic.invalid/list.m3u8?fixture=mp4", "https://synthetic.invalid/watch"]
    m.vodUrlHeaders = [{fixture:"first"}, {fixture:"playlist"}]
    m.vodHeaders = invalid
    m.vodUrlIdx = 0
    owner.selectedIndex = 1
    owner.observedFormat = "mp4"
    m.probeTask = owner
    OnVodHostPicked({node:owner,url:m.vodUrls[1],GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("Owned probe uses actual path format and the winning map", true, m.launches.Peek() = m.vodUrls[1] + ":playlist:hls" and m.vodUrlIdx = 1)
    PlayVodUrlAt(0)
    check_value("Explicit retry updates the route index and keeps its own map", true, m.launches.Peek() = m.vodUrls[0] + ":first:mp4" and m.vodUrlIdx = 0)
    PlayVodUrlAt(2)
    check_value("A route without a context inherits no previous map", m.vodUrls[2] + ":none:mp4", m.launches.Peek())
    OnVodHostPicked({node:owner,url:m.vodUrls[1],GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("A retired probe cannot reapply its previous route or map", 3, m.launches.Count())
end sub

sub CheckObservedManifestRetry(owner as Object)
    manifestRoute = "https://synthetic.invalid/open"
    m.vodVariants = [{format:"ts"}]
    m.vodUrls = [manifestRoute,manifestRoute]
    m.vodUrlHeaders = [{fixture:"first"},{fixture:"second"}]
    m.vodVariantIdx = 0
    m.launches = []
    m.probeTask = owner
    owner.selectedIndex = 0
    owner.observedFormat = "hls"
    OnVodHostPicked({node:owner,url:manifestRoute,GetRoSGNode:EventOwner,GetData:EventUrl})
    check_value("An owned extensionless HLS response reaches native handoff as HLS", manifestRoute + ":first:hls", m.launches.Peek())
    PlayVodUrlAt(0)
    check_value("Retrying the same owned manifest never treats it as progressive TS", manifestRoute + ":first:hls", m.launches.Peek())
    PlayVodUrlAt(1)
    check_value("An equal URL in another slot does not borrow manifest evidence", manifestRoute + ":second:ts", m.launches.Peek())
    m.vodProbeAttempt = m.vodProbeAttempt + 1
    PlayVodUrlAt(0)
    check_value("Selection replacement cannot reuse an earlier probe format", manifestRoute + ":first:ts", m.launches.Peek())
    if not CheckRouteEvidenceIdentity() then return
    m.vodProbeAttempt = m.vodObservedRouteFormat.attempt
    m.vodGen = m.vodGen + 1
    PlayVodUrlAt(0)
    check_value("A new generation cannot reuse observed format", manifestRoute + ":first:ts", m.launches.Peek())
    m.vodGen = m.vodObservedRouteFormat.generation
    m.vodVariants.Push({format:"ts"})
    m.vodVariantIdx = 1
    PlayVodUrlAt(0)
    check_value("Another variant cannot reuse observed format", manifestRoute + ":first:ts", m.launches.Peek())
    m.vodVariantIdx = 0
    m.vodUrls[0] = "https://synthetic.invalid/other"
    PlayVodUrlAt(0)
    check_value("Another URL cannot reuse observed format", m.vodUrls[0] + ":first:ts", m.launches.Peek())
    m.vodUrls[0] = "https://synthetic.invalid/explicit.mp4"
    m.vodObservedRouteFormat.url = m.vodUrls[0]
    PlayVodUrlAt(0)
    check_value("An explicit format outranks an observed route format", m.vodUrls[0] + ":first:mp4", m.launches.Peek())
end sub
