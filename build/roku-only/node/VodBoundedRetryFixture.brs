sub PrepareBoundedRetry()
    NewProgressFixture()
    OnPosition(VodPortalNotice(m.video, 45.75))
    ReportFixtureError()
    HandleVodErrorKey("OK")
    ApplyFixtureOpen()
end sub
sub InstallBoundedFixture(duration as Dynamic)
    m.audioMenuPlaybackSerial = m.audioMenuPlaybackSerial + 1
    BindVodRetrySeek(false)
    m.vodSourceInstalled = true
    m.video.content = {}
    m.video.state = "playing"
    m.video.duration = duration
    m.video.seek = -1
end sub
sub CharacterizeBoundedRetry()
    PrepareBoundedRetry()
    InstallBoundedFixture(invalid)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("History does not seek while native duration is unknown", -1, m.video.seek)
    m.video.duration = 36
    m.video.position = 2
    previous = m.video.seek
    foreign = VodPortalTask("retired-renderer")
    OnPosition(VodPortalNotice(foreign, 2))
    foreignSkipped = m.video.seek = previous
    OnPosition(VodPortalNotice(m.video, 2))
    check_value("Only a current notice applies the pending resume inside the native bound", true, foreignSkipped and m.video.seek = 34)
    m.video.seek = -1
    OnPosition(VodPortalNotice(m.video, 2))
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("Subsequent events cannot replay the historical seek", -1, m.video.seek)
    PrepareBoundedRetry()
    InstallBoundedFixture(1.5)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("Very short source consumes without seeking past its end", -1, m.video.seek)
    InstallBoundedFixture(180)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("A replacement source cannot inherit a consumed ticket", -1, m.video.seek)
    PrepareBoundedRetry()
    InstallBoundedFixture(invalid)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    InstallBoundedFixture(180)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("Source change invalidates a still waiting ticket", -1, m.video.seek)
    PrepareBoundedRetry()
    InstallBoundedFixture(invalid)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    StartVodPlayback({contentId:"new-title",name:"New"}, false, "")
    ApplyFixtureOpen()
    InstallBoundedFixture(180)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("Title change invalidates a still waiting ticket", -1, m.video.seek)
    NewProgressFixture()
    m.pendingVodSeek = 16
    InstallBoundedFixture(invalid)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    check_value("Ordinary manual seek keeps the prior unknown-duration behavior", 16, m.video.seek)
    PrepareBoundedRetry()
    InstallBoundedFixture(110)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    m.video.position = 1
    OnPosition(VodPortalNotice(m.video, 1))
    check_value("A retained positive duration and duplicate notices cannot authorize a seek", -1, m.video.seek)
    m.video.duration = 25
    m.video.position = 2
    OnPosition(VodPortalNotice(m.video, 2))
    check_value("Changed duration after source installation authorizes one bounded seek", 23, m.video.seek)
end sub
