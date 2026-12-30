sub SetPlaybackUiState(state as String)
end sub
sub RetireVodSelection()
end sub
sub UpdateVodOsdMeta()
end sub
sub SwitchCase(id as String, capability as Dynamic, direct as Integer, bridge as Integer, position = 5 as Dynamic, expectedSeek = 5 as Integer, hevc = false as Boolean, host = "bridge.invalid" as String)
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:"AV1",score:160}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,hevc:hevc,av1:capability}
    m.host = host
    m.top = {}
    m.video = {control:"play", position: position}
    m.pendingVodSeek = 0
    m.subLangIdx = -1
    m.directCalls = 0
    m.bridgeCalls = 0
    SwitchVodVariantByIndex(1)
    check_value(id + " direct", direct, m.directCalls)
    check_value(id + " bridge", bridge, m.bridgeCalls)
    check_value(id + " resume position", expectedSeek, m.pendingVodSeek)
end sub
sub FlashAV(message as String)
    m.notice = message
end sub
sub RejectUnsupportedWithoutHelper()
    m.osdMode = "vod"
    m.vodVariants = [{codec:"H.264/AVC"},{codec:"AV1",score:20000}]
    m.vodVariantIdx = 0
    m.vodUrlIdx = 1
    m.hardwareInfo = {avc:true,hevc:true,av1:false}
    m.host = ""
    m.top = {detectedVideoCodec:"H.264/AVC"}
    m.video = {control:"play", position:7.5}
    m.playingVod = true
    m.pendingVodSeek = 0
    m.subLangIdx = 0
    m.directCalls = 0
    m.bridgeCalls = 0
    m.notice = ""
    SwitchVodVariantByIndex(1)
    check_value("Unsupported variant never opens a direct or helper route", true, m.directCalls = 0 and m.bridgeCalls = 0)
    check_value("Current source and control remain selected and active", true, m.vodVariantIdx = 0 and m.vodUrlIdx = 1 and m.top.detectedVideoCodec = "H.264/AVC" and m.video.control = "play" and m.playingVod and m.pendingVodSeek = 0 and m.subLangIdx = 0)
    check_value("Incompatibility identifies the selected codec", "Formato incompatible: AV1", m.notice)
end sub

sub CheckRejectedAudioChoice()
    m.osdMode = "vod"
    m.vodVariants = [{codec:"H.264/AVC"},{codec:"AV1"}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true,av1:false}
    m.host = ""
    m.top = {}
    m.video = {control:"pause",position:5}
    m.subLangIdx = -1
    m.manualAudioSet = false
    m.directCalls = 0
    ApplyAudioChoice({kind:"variant",varIdx:0,label:"active"})
    check_value("Selecting the active variant is not a new manual choice", true, not m.manualAudioSet)
    m.manualAudioSet = false
    ApplyAudioChoice({kind:"variant",varIdx:1,label:"unsupported"})
    check_value("Rejected variant does not disable current automatic audio", true, not m.manualAudioSet)
    m.hardwareInfo.av1 = true
    ApplyAudioChoice({kind:"variant",varIdx:1,label:"supported"})
    if IsHistoricalAudioVariantCase()
        check_value("Accepted variant still selects manual audio", true, m.manualAudioSet and m.directCalls = 1 and m.vodVariantIdx = 1)
    else
        check_value("Even a supported variant cannot be selected as a native audio track", true, not m.manualAudioSet and m.directCalls = 0 and m.vodVariantIdx = 0)
    end if
end sub

sub CheckSwitchFormatOwnership()
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:""}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true}
    m.host = ""
    m.top = {detectedVideoCodec:"H.264/AVC", detectedVideoFormat:"avc", detectedAudioFormat:"aac"}
    m.video = {control:"play", position:5}
    m.osdMode = "vod"
    m.subLangIdx = -1
    m.directCalls = 0
    SwitchVodVariantByIndex(1)
    check_value("Unknown quality still switches natively with its resume point", true, m.directCalls = 1 and m.vodVariantIdx = 1 and m.pendingVodSeek = 5)
    check_value("New quality does not inherit unobserved formats from the retired source", true, m.top.detectedVideoCodec = "" and m.top.detectedVideoFormat = "" and m.top.detectedAudioFormat = "")
end sub

sub CheckQualitySeekOwnership()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_FAILED"
    m.vodVariants = [{codec:"H.264/AVC"}, {codec:""}]
    m.vodVariantIdx = 0
    m.hardwareInfo = {avc:true}
    m.host = ""
    m.top = {}
    m.video = {control:"stop", position:1}
    m.pendingVodSeek = 42
    m.subLangIdx = -1
    m.directCalls = 0
    SwitchVodVariantByIndex(1)
    check_value("Manual quality is accepted after the old attempt fails", true, m.directCalls = 1 and m.vodVariantIdx = 1)
    check_value("The new attempt does not inherit an unexecuted seek from the failed source", 0, m.pendingVodSeek)
end sub

function SameDeferredRenderer(other as Object) as Boolean
    return m.id = other.id
end function
sub ArrangeDeferredChange()
    m.osdMode = "vod"
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.vodSourceInstalled = true
    m.vodGen = 5
    m.audioMenuPlaybackSerial = 6
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    m.vodVariants = [{codec:"H.264/AVC"},{codec:"H.264/AVC"}]
    m.hardwareInfo = {avc:true}
    m.host = ""
    m.top = {vodContentId:"movie",vodSeriesContentId:"",displayMode:"fullscreen"}
    m.rendererVodTitle = "movie"
    m.rendererVodSeries = ""
    m.video = {id:"renderer",IsSameNode:SameDeferredRenderer,state:"paused",control:"pause",content:{},position:500}
    m.subLangIdx = -1
    m.directCalls = 0
    m.pendingVodSeek = 0
    m.vodManualSeek = {generation:5,attempt:6,origin:100,target:500}
    m.vodRetryProgress = {generation:5,attempt:6,contentId:"movie",seriesId:"",position:100}
    m.vodDeferredSourceChoice = invalid
    m.vodPauseIntent = invalid
    m.tsSelectable = true
    m.tsAudioTracks = [{pid:100,lang:"spa"},{pid:101,lang:"eng"}]
    m.tsCalls = 0
end sub

sub PlayVodUrlAt(index as Integer)
    m.tsCalls++
    m.tsRoute = index
end sub

sub CheckDeferredSourceSwitch()
    ArrangeDeferredChange()
    ApplySubItemChoice("quality",{kind:"variant",varIdx:1,shortLabel:"HD"})
    check_value("Paused quality choice retains the exact paused renderer",true,m.directCalls=0 and m.video.control="pause" and m.vodVariantIdx=0)
    check_value("Deferred quality is not presented as applied", true, m.vodDeferredSourceChoice <> invalid and m.notice <> "Calidad: HD")
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Explicit Play selects the admitted replacement once",true,m.directCalls=1 and m.vodVariantIdx=1 and m.video.control="stop")
    check_value("Unconfirmed seek destination cannot replace confirmed resume point",100,m.pendingVodSeek)
    ArrangeDeferredChange()
    ApplySubItemChoice("quality",{kind:"variant",varIdx:1,shortLabel:"HD"})
    m.audioMenuPlaybackSerial++
    m.video.control="pause"
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Stale choice does not change successor quality",true,m.directCalls=0 and m.video.control="resume" and m.vodVariantIdx=0)
    ArrangeDeferredChange()
    ApplySubItemChoice("quality",{kind:"variant",varIdx:1,shortLabel:"HD"})
    ApplySubItemChoice("quality",{kind:"variant",varIdx:0,shortLabel:"actual"})
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Choosing original quality cancels deferred replacement",true,m.directCalls=0 and m.video.control="resume" and m.vodVariantIdx=0)
    ArrangeDeferredChange()
    ApplyAudioChoice({kind:"tsidx",idx:1,label:"English"})
    check_value("Paused TS selection does not start a replacement",true,m.tsCalls=0 and m.video.control="pause")
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Explicit Play applies admitted TS choice with confirmed position",true,m.tsCalls=1 and m.vodTargetAudioIdx=1 and m.pendingVodSeek=100)
    ArrangeDeferredChange()
    ApplyAudioChoice({kind:"tsidx",idx:1,label:"English"})
    m.tsAudioTracks[1].pid=202
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Changed TS roster cancels the stale choice",true,m.tsCalls=0 and m.video.control="resume")
end sub

sub CheckRejectedDeferredChoice()
    ArrangeDeferredChange()
    m.vodVariants[1].codec="H.265/HEVC"
    m.hardwareInfo.hevc=true
    ApplySubItemChoice("quality",{kind:"variant",varIdx:1,shortLabel:"HEVC"})
    m.hardwareInfo.hevc=false
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Capability rejection does not swallow explicit Play",true,m.directCalls=0 and m.video.control="resume" and m.vodVariantIdx=0 and m.vodDeferredSourceChoice=invalid)
    check_value("Rejected replacement has visible feedback before resume confirmation",true,m.notice<>"Cambio pendiente; pulsa reproducir" and m.notice<>"Reproduciendo")
    ArrangeDeferredChange()
    ApplyAudioChoice({kind:"tsidx",idx:1,label:"English"})
    m.tsSelectable=false
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Revoked TS capability falls back to explicit resume",true,m.tsCalls=0 and m.video.control="resume" and m.vodDeferredSourceChoice=invalid)
    ArrangeDeferredChange()
    ApplySubItemChoice("quality",{kind:"variant",varIdx:1,shortLabel:"HD"})
    m.probeTask={}
    TogglePlaybackPause(m.video,"vod",false,true)
    check_value("Pending replacement does not resume an uncertain owner",true,m.directCalls=0 and m.video.control="pause")
    check_value("Pending replacement rejection is clearly reported",true,m.notice<>"Cambio pendiente; pulsa reproducir" and m.notice<>"Reproduciendo")
end sub
