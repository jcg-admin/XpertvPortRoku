' Repite E36–E38 sin transporte, a partir de destinos sintéticos.
sub Main()
    m.failures = 0
    m.workingImageHosts = ["working.invalid"]
    m.deadImageHosts = {"retired.invalid": true}
    urls = ExpandPosterFallbacks(["https://retired.invalid/public/synthetic.png"])
    check_value("E36 public poster origin ordering", "https://working.invalid/public/synthetic.png https://retired.invalid/public/synthetic.png", urls.Join(" "))
    urls = ExpandPosterFallbacks(["https://retired.invalid/private/synthetic.png"])
    check_value("E37 other poster paths do not change origin", "https://retired.invalid/private/synthetic.png", urls.Join(" "))
    urls = ExpandPosterFallbacks(["http://retired.invalid/public/synthetic.png", "http://retired.invalid/public/synthetic.png"])
    check_value("E38 poster scheme preserved and URLs deduplicated", "http://working.invalid/public/synthetic.png http://retired.invalid/public/synthetic.png", urls.Join(" "))
    CheckPosterNodeRecovery()
    print "FAILURES=";m.failures
end sub

function PosterNodeFromFixture() as Object
    return m.poster
end function
function PosterStatusFromFixture() as String
    return m.status
end function
function PosterEvent(poster as Object, status as String) as Object
    return {poster:poster, status:status, GetRoSGNode:PosterNodeFromFixture, GetData:PosterStatusFromFixture}
end function
sub CheckPosterNodeRecovery()
    first = "https://poster.invalid/public/sample.png"
    alternate = "https://backup.invalid/public/sample.png"
    poster = {uri:first, origHost:"poster.invalid", fallbackUrls:[first,alternate], fallbackIdx:0, retried:false}
    m.workingImageHosts = []
    m.workingImageHostSet = {}
    m.deadImageHosts = {}
    OnPosterLoadStatus(PosterEvent(poster, "loading"))
    check_value("Intermediate status keeps the requested poster", first, poster.uri)
    OnPosterLoadStatus(PosterEvent(poster, "failed"))
    check_value("Poster failure selects the next source", true, poster.uri = alternate and poster.fallbackIdx = 1)
    OnPosterLoadStatus(PosterEvent(poster, "ready"))
    OnPosterLoadStatus(PosterEvent(poster, "ready"))
    check_value("Poster readiness remembers one successful host", "backup.invalid", m.workingImageHosts.Join(" "))
    check_value("Alternate readiness records the original host as unavailable", true, m.deadImageHosts["poster.invalid"] = true)
    OnPosterLoadStatus(PosterEvent(poster, "failed"))
    check_value("Poster exhaustion retries the original source once", true, poster.uri = first and poster.retried)
    poster.uri = ""
    OnPosterLoadStatus(PosterEvent(poster, "failed"))
    check_value("Exhausted poster does not start an unbounded retry", "", poster.uri)
end sub
