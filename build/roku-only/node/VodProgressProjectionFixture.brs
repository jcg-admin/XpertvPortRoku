sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.video = {state:"paused", duration:40}
    m.vodDuration = 200
    m.progressFill = {}
    m.progressKnob = {}
    m.progressKnobHalo = {}
    m.vodPlayIcon = {}
    m.vodPauseIcon = {}
    m.vodElapsedLbl = {}
    m.vodTotalLbl = {}
    UpdateVodProgress(10.5)
    check_value("Paused Video supplies current duration and paused icon", true, m.vodDuration = 40 and m.vodPlayIcon.visible and not m.vodPauseIcon.visible)
    check_value("Fractional progress projects geometry and whole-second labels", true, m.progressFill.width = 291 and m.vodElapsedLbl.text = "0:10" and m.vodTotalLbl.text = "0:40")
    m.video.state = "playing"
    UpdateVodProgress(50)
    check_value("Overrun clamps geometry without changing playing state", true, m.progressFill.width = 1112 and m.vodPauseIcon.visible)
    UpdateVodProgress(-3)
    check_value("Negative position does not move below zero", 0, m.progressFill.width)
    m.vodDuration = 0
    m.video.state = "buffering"
    UpdateVodProgress(invalid)
    check_value("Unknown duration hides handles and renders placeholder", true, m.progressFill.width = 0 and not m.progressKnob.visible and not m.progressKnobHalo.visible and m.vodTotalLbl.text = "--:--")
    m.osdMode = "live"
    m.progressFill.width = 123
    UpdateVodProgress(12)
    check_value("VOD progress leaves Live geometry unchanged", 123, m.progressFill.width)
    print "FAILURES="; m.failures.ToStr()
end sub
