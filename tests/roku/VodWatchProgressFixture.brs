function CurrentWatchScope() as Dynamic
    if m.fixtureScopeChanged = true then return "v1:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    return "v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
end function
function FakeWatchRegistry() as Object
    return m.registry
end function
function ProgressExists(key as String) as Boolean
    return m.raw <> ""
end function
function ProgressRead(key as String) as String
    return m.raw
end function
function ProgressWrite(key as String, raw as String) as Boolean
    m.raw = raw
    m.writes++
    return true
end function
function ProgressFlush() as Boolean
    return true
end function
sub Main()
    m.failures = 0
    m.vodWatchAttemptScope = CurrentWatchScope()
    m.registry = {raw:"", writes:0, Exists:ProgressExists, Read:ProgressRead, Write:ProgressWrite, Flush:ProgressFlush}
    p = {contentId:"chapter-one",seriesId:"series-one",generation:1,attempt:1,position:0}
    ObserveVodWatchProgress(p,100)
    p.position = 40
    ObserveVodWatchProgress(p,101)
    check_value("Zero and first sample do not persist", 0, m.registry.writes)
    p.position = 41
    ObserveVodWatchProgress(p,102)
    check_value("Owned advance persists one sample", 1, m.registry.writes)
    p.position = 42
    ObserveVodWatchProgress(p,103)
    check_value("Write cadence remains bounded", 1, m.registry.writes)
    p.position = 0
    ObserveVodWatchProgress(p,120)
    check_value("Zero preserves stored positive position", 41, ParseJson(m.registry.raw)[0].position)
    p.attempt = 2
    p.position = 80
    ObserveVodWatchProgress(p,121)
    check_value("New attempt cannot persist first sample", 1, m.registry.writes)
    p.position = 81
    ObserveVodWatchProgress(p,122)
    check_value("Confirmed successor persists current position", 81, ParseJson(m.registry.raw)[0].position)
    p.contentId = "https://fixture.invalid/private"
    p.position = 90
    ObserveVodWatchProgress(p,140)
    p.position = 91
    ObserveVodWatchProgress(p,141)
    check_value("Route-like identities are not persisted", 2, m.registry.writes)
    check_value("No route metadata enters registry", true, Instr(1,m.registry.raw,"https") = 0)
    ' Un proceso/reproductor nuevo conserva sólo la evidencia del registro.
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressLastWrite = invalid
    check_value("Fresh session reads exact title and series", 81, ReadVodWatchPosition("chapter-one", "series-one"))
    check_value("Same episode ID in another series does not match", invalid, ReadVodWatchPosition("chapter-one", "series-other"))
    check_value("Invalid identity cannot retrieve progress", invalid, ReadVodWatchPosition("https://fixture.invalid", ""))
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""chapter-one"",""seriesId"":""series-one"",""position"":86401}]"
    check_value("Out-of-horizon record is not offered", invalid, ReadVodWatchPosition("chapter-one", "series-one"))
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""legacy"",""seriesId"":"""",""position"":12}]"
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.vodWatchProgressLastWrite = invalid
    p = {contentId:"chapter-two",seriesId:"series-one",generation:2,attempt:3,position:94,duration:100}
    ObserveVodWatchProgress(p,200)
    p.position = 95
    ObserveVodWatchProgress(p,201)
    record = ParseJson(m.registry.raw)[0]
    check_value("Consecutive observations preserve exact known duration", true, record.duration = 100 and record.position = 95 and record.completed <> true)
    check_value("Bound position-only record remains readable", 12, ReadVodWatchPosition("legacy",""))
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""finished"",""seriesId"":"""",""position"":99,""duration"":100,""completed"":true}]"
    check_value("Explicit completion is not offered for resume", invalid, ReadVodWatchPosition("finished",""))
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""invalid"",""seriesId"":"""",""position"":99,""duration"":40,""completed"":true}]"
    check_value("Contradictory duration is not offered", invalid, ReadVodWatchPosition("invalid",""))
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""legacy"",""seriesId"":"""",""position"":12}]"
    p.position = 98
    ObserveVodWatchProgress(p,220)
    p.position = 99
    ObserveVodWatchProgress(p,221)
    m.video = {state:"finished",duration:100,content:{}}
    m.top = {vodContentId:"chapter-two",vodSeriesContentId:"series-one"}
    m.rendererVodTitle = "chapter-two"
    m.rendererVodSeries = "series-one"
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodGen = 2
    m.audioMenuPlaybackSerial = 3
    m.videoStateHasNoticeEpoch = true
    ' El fixture original no incluye este contrato; el runner prepara RED.
    if HasWatchTerminal() then
        CompleteFixtureTerminal("finished",222)
    end if
    record = ParseJson(m.registry.raw)[0]
    check_value("Confirmed current finish saves completion", true, record.completed = true and record.duration = 100 and ReadVodWatchPosition("chapter-two","series-one") = invalid)
    before = m.registry.writes
    if HasWatchTerminal() then CompleteFixtureTerminal("finished",223)
    check_value("Duplicate finish cannot write twice", before, m.registry.writes)
    ' Nuevo intento con avance comprobado, pero no se acepta otro propietario.
    m.registry.raw = ""
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressLastWrite = invalid
    p.position = 98
    ObserveVodWatchProgress(p,240)
    p.position = 99
    ObserveVodWatchProgress(p,241)
    before = m.registry.writes
    m.rendererVodTitle = "different"
    CompleteFixtureTerminal("finished",242)
    check_value("A different renderer cannot mark completion", before, m.registry.writes)
    m.rendererVodTitle = "chapter-two"
    m.audioMenuPlaybackSerial = 4
    CompleteFixtureTerminal("finished",243)
    check_value("A retired attempt cannot mark completion", before, m.registry.writes)
    m.audioMenuPlaybackSerial = 3
    m.videoStateHasNoticeEpoch = false
    CompleteFixtureTerminal("finished",244)
    check_value("A finish without notice epoch is not sufficient", before, m.registry.writes)
    m.videoStateHasNoticeEpoch = true
    m.video.duration = 101
    CompleteFixtureTerminal("finished",245)
    check_value("A changed duration cannot mark completion", before, m.registry.writes)
    m.video.duration = 100
    m.vodWatchProgressSample = invalid
    p.position = 40
    ObserveVodWatchProgress(p,250)
    p.position = 41
    ObserveVodWatchProgress(p,251)
    CompleteFixtureTerminal("finished",252)
    check_value("Early terminal never infers completion", before, m.registry.writes)
    m.video.state = "paused"
    CompleteFixtureTerminal("paused",253)
    check_value("Pause flushes the latest confirmed position inside cadence", true, m.registry.writes = before + 1 and ParseJson(m.registry.raw)[0].position = 41)
    afterFirstPause = m.registry.writes
    CompleteFixtureTerminal("paused",254)
    check_value("Repeated pause does not rewrite the same position", afterFirstPause, m.registry.writes)
    CompleteFixtureTerminal("paused",257)
    check_value("Pause saves confirmed advance after cadence", 41, ParseJson(m.registry.raw)[0].position)
    afterPause = m.registry.writes
    CompleteFixtureTerminal("stop",258)
    check_value("Stop does not repeat saved pause or retain owner", true, afterPause = m.registry.writes and m.vodWatchProgressConfirmed = invalid)
    m.registry.raw = "[{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""finished"",""seriesId"":"""",""position"":99,""duration"":100,""completed"":true},{""scope"":""v1:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"",""contentId"":""finished"",""seriesId"":"""",""position"":45}]"
    check_value("Duplicate completed and legacy identity cannot offer resume", invalid, ReadVodWatchPosition("finished",""))
    m.registry.raw = ""
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressConfirmed = invalid
    m.vodWatchProgressLastWrite = invalid
    m.positionHasNoticeEpoch = true
    m.videoStateHasNoticeEpoch = true
    m.video.state = "playing"
    p.position = 40
    ObserveVodWatchProgress(p,300)
    p.position = 41
    ObserveVodWatchProgress(p,301)
    p.position = 42
    ObserveVodWatchProgress(p,302)
    before = m.registry.writes
    CommitVodReturnProgress("other","series-one")
    check_value("A different origin cannot flush on return", before, m.registry.writes)
    m.positionHasNoticeEpoch = false
    CommitVodReturnProgress("chapter-two","series-one")
    check_value("No contextual position notice cannot force exit persistence", before, m.registry.writes)
    m.positionHasNoticeEpoch = true
    CommitVodReturnProgress("chapter-two","series-one")
    check_value("Owned return saves last confirmed advance inside ordinary cadence", true, m.registry.writes = before + 1 and ParseJson(m.registry.raw)[0].position = 42)
    check_value("Return does not fabricate completed content", 42, ReadVodWatchPosition("chapter-two","series-one"))
    before = m.registry.writes
    CommitVodReturnProgress("chapter-two","series-one")
    CompleteFixtureTerminal("stop",304)
    check_value("Return and following STOP cannot write twice", before, m.registry.writes)
    p.position = 43
    ObserveVodWatchProgress(p,320)
    p.position = 44
    ObserveVodWatchProgress(p,321)
    check_value("Queued positions from returned attempt cannot overwrite", before, m.registry.writes)
    p.attempt = 4
    p.position = 50
    ObserveVodWatchProgress(p,322)
    p.position = 51
    ObserveVodWatchProgress(p,323)
    check_value("New genuine attempt can update saved progress", 51, ReadVodWatchPosition("chapter-two","series-one"))
    for each mode in ["owned","retired","stopped","missing-next","changed-owner","early","changed-account","no-position-epoch","cross-season","changed-target-parent","pending-season","retired-pending"]
        m.vodWatchProgressConfirmed = invalid
        m.vodWatchProgressSample = invalid
        m.vodWatchReturned = invalid
        m.vodGen += 1
        m.audioMenuPlaybackSerial += 1
        p.generation = m.vodGen : p.attempt = m.audioMenuPlaybackSerial
        p.position = 98
        if mode = "early" then p.position = 40
        ObserveVodWatchProgress(p,400)
        p.position += 1
        ObserveVodWatchProgress(p,401)
        m.top.episodeNavigation = {epoch:7,contentId:"chapter-two",seriesId:"series-one",nextId:"chapter-three"}
        if mode = "missing-next" then m.top.episodeNavigation.nextId = ""
        if mode = "cross-season" or mode = "changed-target-parent"
            m.top.episodeNavigation.nextId = "chapter-two"
            m.top.episodeNavigation.nextSeriesId = "series-next"
        end if
        if mode = "pending-season" or mode = "retired-pending"
            m.top.episodeNavigation.nextId = ""
            m.top.episodeNavigation.nextSeriesId = "series-next"
            m.top.episodeNavigation.nextPending = true
        end if
        m.vodPlaybackState = "PLAYBACK_PLAYING"
        m.video.state = "finished"
        m.top.state = "finished"
        m.positionHasNoticeEpoch = mode <> "no-position-epoch"
        CompleteFixtureTerminal("finished",402)
        m.vodPlaybackState = "PLAYBACK_FINISHED"
        if mode = "retired" then m.vodGen += 1
        if mode = "stopped" then m.video.state = "stopped"
        if mode = "changed-owner" then m.top.episodeNavigation.epoch = 8
        if mode = "changed-target-parent" then m.top.episodeNavigation.nextSeriesId = "series-other"
        if mode = "retired-pending" then m.top.episodeNavigation.nextPending = false
        m.fixtureScopeChanged = mode = "changed-account"
        receipt = TakeFixtureCompletion()
        m.fixtureScopeChanged = false
        if mode = "owned"
            check_value("Owned completion offers exact next and retires terminal field", true, receipt <> invalid and receipt.targetId = "chapter-three" and receipt.epoch = 7 and m.top.state = "loading")
            check_value("Completion receipt is consumed once", invalid, TakeFixtureCompletion())
        else if mode = "pending-season"
            check_value("Completion carries a season request without invented chapter", true, receipt <> invalid and receipt.targetId = "" and receipt.targetSeriesId = "series-next" and receipt.pending = true)
        else if mode = "cross-season"
            check_value("Completion binds same child to distinct target season", true, receipt <> invalid and receipt.targetId = "chapter-two" and receipt.targetSeriesId = "series-next")
        else
            check_value("Completion refuses " + mode, invalid, receipt)
        end if
    end for
    CheckWatchWriteOwnership()
    print "FAILURES=";m.failures
end sub

function FixtureReturnNow() as Integer
    return 303
end function

sub CheckWatchWriteOwnership()
    m.registry.raw = ""
    m.vodWatchProgressSample = invalid
    m.vodWatchProgressLastWrite = invalid
    m.vodWatchReturned = invalid
    m.vodWatchAttemptScope = CurrentWatchScope()
    p = {contentId:"episode-a",seriesId:"series-a",generation:90,attempt:90,position:10}
    ObserveVodWatchProgress(p,500)
    p.position = 11
    ObserveVodWatchProgress(p,501)
    before = m.registry.writes
    p.position = 12
    ObserveVodWatchProgress(p,502)
    check_value("Same identity retains bounded cadence", before, m.registry.writes)
    p.contentId = "episode-b"
    p.generation = 91
    p.attempt = 91
    p.position = 20
    ObserveVodWatchProgress(p,503)
    check_value("Next title cannot save first observation", before, m.registry.writes)
    p.position = 21
    ObserveVodWatchProgress(p,504)
    check_value("Next title saves confirmed advance within previous cadence", 21, ReadVodWatchPosition("episode-b","series-a"))
    before = m.registry.writes
    p.position = 22
    ObserveVodWatchProgress(p,505)
    check_value("Next title establishes its own bounded cadence", before, m.registry.writes)
    p.seriesId = "series-b"
    p.generation = 92
    p.attempt = 92
    p.position = 30
    ObserveVodWatchProgress(p,506)
    p.position = 31
    ObserveVodWatchProgress(p,507)
    check_value("Same episode ID in another season has independent cadence", 31, ReadVodWatchPosition("episode-b","series-b"))
    m.fixtureScopeChanged = true
    m.vodWatchAttemptScope = CurrentWatchScope()
    p.generation = 93
    p.attempt = 93
    p.position = 40
    ObserveVodWatchProgress(p,508)
    p.position = 41
    ObserveVodWatchProgress(p,509)
    check_value("Replacement private scope has independent cadence", 41, ReadVodWatchPosition("episode-b","series-b"))
    m.fixtureScopeChanged = false
    check_value("Previous scope keeps its own saved position", 31, ReadVodWatchPosition("episode-b","series-b"))
end sub
