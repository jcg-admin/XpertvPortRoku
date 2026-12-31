sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.video = {state:"paused", duration:40}
    m.vodDuration = 200
    m.progressFill = {}
    m.progressKnob = {}
    m.progressKnobHalo = {}
    m.vodPlayIcon = {}
    m.vodPauseIcon = {}
    m.vodPlayPauseHint = {text:"Play/Pausa"}
    m.vodElapsedLbl = {}
    m.vodTotalLbl = {}
    UpdateVodProgress(10.5)
    check_value("Paused Video supplies current duration and paused icon", true, m.vodDuration = 40 and m.vodPlayIcon.visible and not m.vodPauseIcon.visible)
    check_value("Paused control advertises the actual resume action", "Reproducir", m.vodPlayPauseHint.text)
    check_value("Fractional progress projects geometry and whole-second labels", true, m.progressFill.width = 291 and m.vodElapsedLbl.text = "0:10" and m.vodTotalLbl.text = "-0:30")
    m.video.state = "playing"
    UpdateVodProgress(50)
    check_value("Overrun clamps geometry without changing playing state", true, m.progressFill.width = 1112 and m.vodPauseIcon.visible)
    check_value("Playing control advertises pause", "Pausar", m.vodPlayPauseHint.text)
    check_value("Conflicting overrun duration cannot confirm remaining time", "--:--", m.vodTotalLbl.text)
    UpdateVodProgress(-3)
    check_value("Negative position does not move below zero", 0, m.progressFill.width)
    check_value("Negative position hides handles and does not invent elapsed or remaining", true, not m.progressKnob.visible and m.vodElapsedLbl.text = "--:--" and m.vodTotalLbl.text = "--:--")
    UpdateVodProgress(invalid)
    check_value("Missing position hides handles even with known duration", true, not m.progressKnob.visible and m.vodTotalLbl.text = "--:--")
    UpdateVodProgress(40)
    check_value("Matching endpoint gives zero remaining", "-0:00", m.vodTotalLbl.text)
    m.vodDuration = 0
    m.video.state = "buffering"
    UpdateVodProgress(invalid)
    check_value("Unknown duration hides handles and renders placeholder", true, m.progressFill.width = 0 and not m.progressKnob.visible and not m.progressKnobHalo.visible and m.vodTotalLbl.text = "--:--")
    ' El renderer previo puede seguir publicando valores al seleccionar otra fuente.
    m.vodSourceInstalled = false
    m.vodPlaybackState = "PLAYBACK_LOADING"
    m.video.state = "playing"
    m.video.duration = 90
    m.vodDuration = 200
    m.vodNativeDurationConfirmed = false
    UpdateVodProgress(42)
    check_value("Uninstalled source cannot adopt retained native duration", true, m.vodDuration = 200 and m.vodNativeDurationConfirmed = false)
    check_value("Uninstalled source cannot project retained playhead", true, m.progressFill.width = 0 and not m.progressKnob.visible and m.vodElapsedLbl.text = "--:--" and m.vodTotalLbl.text = "--:--")
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    UpdateVodProgress(43)
    check_value("Cancelled owner cannot project retained playing renderer", true, m.vodDuration = 200 and m.vodNativeDurationConfirmed = false and not m.progressKnob.visible and m.vodElapsedLbl.text = "--:--")
    for each terminal in ["PLAYBACK_FAILED","PLAYBACK_FINISHED"]
        m.vodPlaybackState = terminal
        m.vodDuration = 200
        m.vodNativeDurationConfirmed = false
        UpdateVodProgress(44)
        check_value("Terminal owner rejects retained renderer " + terminal, true, m.vodDuration = 200 and m.vodNativeDurationConfirmed = false and not m.progressKnob.visible and m.vodElapsedLbl.text = "--:--")
    end for
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video.duration = 120
    UpdateVodProgress(10)
    check_value("Installed successor restores truthful native duration and bar", true, m.vodDuration = 120 and m.vodNativeDurationConfirmed = true and m.progressFill.width = 92 and m.vodElapsedLbl.text = "0:10" and m.vodTotalLbl.text = "-1:50")
    m.osdMode = "live"
    m.progressFill.width = 123
    UpdateVodProgress(12)
    check_value("VOD progress leaves Live geometry unchanged", 123, m.progressFill.width)
    print "FAILURES="; m.failures.ToStr()
end sub
