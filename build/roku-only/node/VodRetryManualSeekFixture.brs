sub SyncVodDurationFromVideo()
    m.vodDuration = 0
    if m.video.duration <> invalid and m.video.duration > 0 then m.vodDuration = Int(m.video.duration)
end sub

sub CharacterizeManualRetry()
    PrepareBoundedRetry()
    InstallBoundedFixture(invalid)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    m.video.position = 5
    SeekBy(15)
    check_value("Explicit transport seek still applies during indefinite duration", 20, m.video.seek)
    m.video.duration = 100
    m.video.position = 6
    OnPosition(VodPortalNotice(m.video, 6))
    check_value("A late duration cannot supersede the user's manual seek", 20, m.video.seek)
    PrepareBoundedRetry()
    InstallBoundedFixture(110)
    OnVideoState(VodPortalNotice(m.video, "playing"))
    m.video.position = 1
    m.video.duration = 0
    OnPosition(VodPortalNotice(m.video, 1))
    m.video.duration = 110
    OnPosition(VodPortalNotice(m.video, 1))
    check_value("Observed duration reset permits the same positive duration anew", 45, m.video.seek)
end sub
