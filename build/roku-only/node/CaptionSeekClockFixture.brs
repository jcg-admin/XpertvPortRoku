sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodGen = 5
    m.audioMenuPlaybackSerial = 6
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.video = {state:"playing", content:{}, position:10}
    m.subGroup = {visible:true}
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0
    m.subCues = [{s:9,e:12,t:"Origen"}, {s:19,e:22,t:"Destino"}]
    RenderSubAt(10)
    check_value("Playing displays the current caption", "Origen", m.subLabel.text)
    m.video.state = "buffering"
    m.video.position = 20
    RenderSubAt(20)
    check_value("Buffering cannot project an unconfirmed clock", "", m.subLabel.text)
    check_value("Buffering clears shadow and hides caption group", true, m.subShadow.text = "" and not m.subGroup.visible)
    m.video.state = "playing"
    m.vodWatchTimer = {watchKind:"buffering",vodGeneration:5,playbackAttempt:6}
    RenderSubAt(20)
    check_value("Rebuffer timer owns clock until playback advances", "", m.subLabel.text)
    m.vodWatchTimer = invalid
    m.vodPostSeekSample = {generation:5,attempt:6,position:20}
    RenderSubAt(20)
    check_value("Seek landing cannot display before a playing advance", "", m.subLabel.text)
    m.vodPostSeekSample = {generation:4,attempt:6,position:20}
    RenderSubAt(20)
    check_value("Retired seek evidence cannot hide current captions", "Destino", m.subLabel.text)
    m.vodPostSeekSample = invalid
    m.vodWatchTimer = {watchKind:"startup",vodGeneration:5,playbackAttempt:6}
    RenderSubAt(20)
    check_value("Startup watchdog cannot project a retained clock", "", m.subLabel.text)
    m.vodWatchTimer = invalid
    RenderSubAt(20.5)
    check_value("Confirmed advance restores the selected caption", true, m.subLabel.text = "Destino" and m.subShadow.text = "Destino" and m.subGroup.visible)
    m.video.state = "paused"
    RenderSubAt(20.5)
    check_value("A confirmed paused frame retains its caption", "Destino", m.subLabel.text)
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    RenderSubAt(20.5)
    check_value("Cancelled playback hides the caption", "", m.subLabel.text)
    print "FAILURES="; m.failures
end sub
