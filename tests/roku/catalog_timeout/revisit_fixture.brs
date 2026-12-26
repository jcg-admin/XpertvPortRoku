sub Main()
    m.failures = 0
    reset_catalog()
    m.rawItems = [{id:1}]
    m.items = m.rawItems
    m.vodPage = 1
    m.vodTotal = 9
    LoadVodPage(2)
    OnVodPageError(event_for(m.itemTask,"timeout_20s"))
    OnVodPageError(event_for(m.itemTask,"timeout_20s"))
    check_value("Explicit retry takes the failed page", true, RetryFailedVodPage())
    previous = m.itemTask
    abandoned_origin = m.vodPageOrigin
    check_value("Repeated explicit retry does not dispatch again", false, RetryFailedVodPage())
    check_value("One explicit task after two failed tries", "[2,2,2]", FormatJson(m.starts))
    ResetVodPageRoute()
    m.catIdx = 1
    LoadVodPage(1)
    ResetVodPageRoute()
    m.catIdx = 0
    LoadVodPage(2)
    active = m.itemTask
    check_value("Revisited context matches abandoned route", abandoned_origin, m.vodPageOrigin)
    OnVodPageError(event_for(previous,"timeout_20s"))
    OnVodPageResp(event_for(previous,"{""assetList"":[{""id"":99}]}"))
    check_value("Old response cannot mutate returned category", 1, m.rawItems.Count())
    check_value("Old timeout cannot resubmit returned category", "[2,2,2,1,2]", FormatJson(m.starts))
    check_value("Old callbacks preserve replacement owner", task_label(active), task_label(m.itemTask))
    reply = "{""assetList"":[{""id"":2}],""totalSize"":9}"
    OnVodPageResp(event_for(active,reply))
    OnVodPageResp(event_for(active,reply))
    check_value("Replacement commits the page once", "[{""id"":1},{""id"":2}]", FormatJson(m.rawItems))
    print "FAILURES="; m.failures.ToStr()
end sub
