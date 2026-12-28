function SamePoster(other as Object) as Boolean
    return m.identifier = other.identifier
end function
sub AddPosterField(name as String, kind as String, alwaysNotify as Boolean)
end sub
sub ObservePosterField(field as String, callback as String)
    m.observed = callback
end sub
function NewPoster(identifier as String) as Object
    return {identifier:identifier, IsSameNode:SamePoster, AddField:AddPosterField, ObserveField:ObservePosterField}
end function
function StatusSender() as Object
    return m.poster
end function
function StatusValue() as String
    return m.status
end function
function PosterStatus(poster as Object, status as String) as Object
    return {poster:poster, status:status, GetRoSGNode:StatusSender, GetData:StatusValue}
end function
sub Main()
    m.failures = 0
    m.workingImageHostSet = {}
    m.workingImageHosts = []
    m.deadImageHosts = {}
    m.vodDetailOverlay = {visible:true}
    placeholder = "pkg:/images/ui/poster_placeholder.png"
    catalog = "https://catalog.invalid/images/first.png"
    detail = "https://metadata.invalid/images/second.png"
    blank = NewPoster("blank")
    SetupVodDetailPoster(blank, {}, invalid, 400, 600)
    check_value("Missing detail art shows the packaged placeholder without a watcher", true, blank.uri = placeholder and blank.observed = invalid)
    active = NewPoster("active")
    SetupVodDetailPoster(active, {posterUrl:catalog}, {posterUrl:detail}, 260, 390)
    check_value("Known art loads first with a placeholder for loading and failure", true, active.uri = catalog and active.loadingBitmapUri = placeholder and active.failedBitmapUri = placeholder)
    OnPosterLoadStatus(PosterStatus(active, "failed"))
    check_value("Failed catalog art can use artwork from current detail metadata", detail, active.uri)
    OnPosterLoadStatus(PosterStatus(active, "ready"))
    check_value("Metadata artwork does not mark the catalog host dead", true, m.workingImageHostSet["metadata.invalid"] = true and not m.deadImageHosts.DoesExist("catalog.invalid"))
    OnPosterLoadStatus(PosterStatus(active, "failed"))
    OnPosterLoadStatus(PosterStatus(active, "failed"))
    check_value("Exhausted detail fallbacks remain bounded with a visible placeholder", true, active.retried and active.uri = catalog and active.failedBitmapUri = placeholder)
    m.workingImageHostSet = {}
    m.workingImageHosts = []
    prior = NewPoster("prior")
    SetupVodDetailPoster(prior, {posterUrl:"https://retired.invalid/images/old.png"}, invalid, 400, 600)
    SetupVodDetailPoster(NewPoster("replacement"), {}, invalid, 400, 600)
    OnPosterLoadStatus(PosterStatus(prior, "ready"))
    check_value("Late status from a replaced poster cannot mark its host active", 0, m.workingImageHosts.Count())
    print "FAILURES="; m.failures
end sub
