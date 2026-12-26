    reset_catalog()
    LoadVodPage(1)
    OnVodPageResp(event_for(m.itemTask, "session_expired"))
    check_value("only validated session reason arms renewal", 1, m.vodRenewWaitPage)
    MaybeLoadMoreVod()
    m.started = true
    m.top = {sessionRenewed:true}
    OnStart(event_for(invalid, true))
    OnStart(event_for(invalid, true))
    check_value("renewal resumes pending page once", "[1,1]", FormatJson(m.starts))
    OnVodPageResp(event_for(m.itemTask, "session_expired"))
    ResumeVodPageAfterRenewal()
    check_value("repeated expiry cannot loop catalog", "[1,1]", FormatJson(m.starts))
    check_value("repeated expiry opens explicit recovery", 1, m.vodFailedPage)
    check_value("renewed owner never requests a second renewal", 1, m.renewSignals)

    reset_catalog()
    LoadVodPage(1)
    OnVodPageResp(event_for(m.itemTask, "session_expired"))
    ResetVodPageRoute()
    m.catIdx = 1
    ResumeVodPageAfterRenewal()
    check_value("changed category never resumes expired request", "[1]", FormatJson(m.starts))

    reset_catalog()
    LoadVodPage(1)
    old = m.itemTask
    ResetVodPageRoute()
    check_value("navigation stops owned catalog task", "STOP", old.control)
    check_value("navigation clears busy", false, m.vodLoadingMore)

    m.rawItems = [1]
    m.items = m.rawItems
    m.vodPage = 1
    m.vodTotal = 3
    m.gridState = "ready"
    LoadVodPage(2)
    OnVodPageError(event_for(m.itemTask, "timeout_20s"))
    OnVodPageError(event_for(m.itemTask, "timeout_20s"))
    check_value("explicit action retries failed page", true, RetryFailedVodPage())
    OnVodPageResp(event_for(m.itemTask, "{""assetList"":[2]}"))
    check_value("explicit retry preserves items and appends only new page", "[1,2]", FormatJson(m.rawItems))
