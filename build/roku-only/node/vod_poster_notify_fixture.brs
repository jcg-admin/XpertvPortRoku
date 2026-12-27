function EventUrls() as Object
    return m.urls
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    m.top = {vodPosterUrls:["fixture-current", "fixture-alt-current"], channelLogo:"fixture-current-logo"}
    m.vodCoverPoster = {uri:"fixture-alt-current"}
    m.vodCoverUrls = m.top.vodPosterUrls
    m.vodCoverIdx = 1
    OnVodPosterUrlsChanged({urls:["fixture-retired"], GetData:EventUrls})
    check_value("Queued poster list cannot replace the current title image", "fixture-alt-current", m.vodCoverPoster.uri)
    check_value("Queued poster list cannot replace the current title alternatives", 2, m.vodCoverUrls.Count())
    m.top.vodPosterUrls = ["fixture-valid-update"]
    OnVodPosterUrlsChanged({urls:m.top.vodPosterUrls, GetData:EventUrls})
    check_value("Current title poster notification still changes the image", "fixture-valid-update", m.vodCoverPoster.uri)
    m.top.vodPosterUrls = []
    OnVodPosterUrlsChanged({urls:m.top.vodPosterUrls, GetData:EventUrls})
    check_value("Clearing current title posters restores its logo", "fixture-current-logo", m.vodCoverPoster.uri)
    print "FAILURES="; m.failures.ToStr()
end sub
