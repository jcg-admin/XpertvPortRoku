sub Main()
    m.failures = 0
    m.registry = NewProgressRegistry("normal",false,"")
    scope = m.registry.scope
    original = {scope:scope,contentId:"movie",seriesId:"",position:20,duration:100,audioLanguage:"eng",subtitleMode:"language",subtitleLanguage:"spa"}
    projection = ProjectWatchRecord(original)
    check_value("Retains confirmed audio language", "eng", projection.audioLanguage)
    check_value("Retains subtitle selection", "language", projection.subtitleMode)
    check_value("Retains subtitle language", "spa", projection.subtitleLanguage)
    check_value("Initial preference write", true, WriteVodWatchRecord(original))
    update = {scope:scope,contentId:"movie",seriesId:"",position:21,duration:100}
    check_value("Progress update succeeds", true, WriteVodWatchRecord(update))
    saved = ParseJson(m.registry.raw)[0]
    check_value("Progress retains prior audio", "eng", saved.audioLanguage)
    check_value("Progress retains prior subtitles", "spa", saved.subtitleLanguage)
    update.subtitleMode = "off"
    check_value("Explicit subtitle off is saved", true, WriteVodWatchRecord(update))
    saved = ParseJson(m.registry.raw)[0]
    check_value("Subtitle off removes old language", invalid, saved.subtitleLanguage)
    check_value("Subtitle off retained", "off", saved.subtitleMode)
    check_value("Unchanged record does not write", false, WriteVodWatchRecord(update))
    unsafe = ProjectWatchRecord({scope:scope,contentId:"other",seriesId:"",position:2,audioLanguage:"https://invalid",subtitleMode:"language",subtitleLanguage:"../secret"})
    check_value("Unsafe language is not retained", invalid, unsafe.audioLanguage)
    check_value("Unsafe subtitles are not retained", invalid, unsafe.subtitleLanguage)
    other = {scope:scope,contentId:"other",seriesId:"",position:2}
    check_value("Other title saved", true, WriteVodWatchRecord(other))
    saved = ParseJson(m.registry.raw)[0]
    check_value("No cross-title preferences", invalid, saved.audioLanguage)
    check_value("No cross-title subtitle mode", invalid, saved.subtitleMode)
    print "FAILURES="; m.failures
end sub
