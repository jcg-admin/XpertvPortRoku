function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function SamePoster(other as Object) as Boolean
    return m.identity = other.identity
end function
function EventPoster() as Object
    return m.poster
end function
function EventValue() as String
    return m.loadStatus
end function
function FailedCover(poster as Object) as Object
    return {poster:poster, loadStatus:"failed", GetData:EventValue, GetRoSGNode:EventPoster}
end function
sub Main()
    m.failures = 0
    m.vodCoverUrls = ["fixture-primary", "fixture-alternate"]
    m.vodCoverIdx = 0
    m.vodCoverPoster = {identity:"current", loadStatus:"loading", uri:"fixture-primary", IsSameNode:SamePoster}
    OnVodCoverStatus(FailedCover(m.vodCoverPoster))
    check_value("Queued failure does not skip current loading cover", "fixture-primary", m.vodCoverPoster.uri)
    m.vodCoverIdx = 0
    m.vodCoverPoster.uri = "fixture-primary"
    m.vodCoverPoster.loadStatus = "failed"
    OnVodCoverStatus(FailedCover({identity:"retired", IsSameNode:SamePoster}))
    check_value("Another poster cannot advance current fallback", "fixture-primary", m.vodCoverPoster.uri)
    m.vodCoverIdx = 0
    m.vodCoverPoster.uri = "fixture-primary"
    OnVodCoverStatus(FailedCover(m.vodCoverPoster))
    check_value("Current failure still advances to next cover", "fixture-alternate", m.vodCoverPoster.uri)
    OnVodCoverStatus(FailedCover(m.vodCoverPoster))
    check_value("Exhausted alternatives remain bounded", 1, m.vodCoverIdx)
    print "FAILURES="; m.failures.ToStr()
end sub
