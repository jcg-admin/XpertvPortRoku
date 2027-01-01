function SamePreferenceVideo(other as Object) as Boolean
    return other.id = m.id
end function
function PreferenceNoticeNode() as Object
    return m.node
end function
function PreferenceNoticeInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
function PreferenceNoticeData() as Dynamic
    return m.value
end function
function MakePreferenceNotice(node as Object, epoch as Integer, value as Dynamic) as Object
    return {node:node,epoch:epoch,value:value,GetRoSGNode:PreferenceNoticeNode,
        GetInfo:PreferenceNoticeInfo,GetData:PreferenceNoticeData}
end function
sub AutoSelectSpanishAudio()
    ' La prueba registra llamadas sin ejecutar la política automática.
    if m.autoCalls = invalid then m.autoCalls=0
    m.autoCalls++
end sub
sub RenderPlayerMenu()
end sub
sub FlashAV(message as String)
    m.feedback = message
end sub
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.top = {vodContentId:"title",vodSeriesContentId:"series"}
    m.vodGen = 3
    m.audioMenuPlaybackSerial = 7
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.audioTracksHaveNoticeEpoch = true
    m.currentAudioTrackHasNoticeEpoch = true
    m.video = {id:1,IsSameNode:SamePreferenceVideo,content:{},playbackNoticeEpoch:7,
        currentAudioTrack:"spa",audioTrack:"spa",
        availableAudioTracks:[{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]}
    ApplyAudioChoice({kind:"native",trackId:"eng",label:"Inglés"})
    check_value("Actual manual entry requests without claiming effective language", true, m.video.audioTrack = "eng" and m.feedback = "Audio solicitado: Inglés" and m.nativeAudioPreference <> invalid and not m.nativeAudioPreference.confirmed)
    m.video.currentAudioTrack = "eng"
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,7,"eng"))
    check_value("Effective renderer notice confirms the owned manual choice", true, m.nativeAudioPreference.confirmed and m.nativeAudioPreference.language = "eng")
    m.audioMenuPlaybackSerial = 8
    m.video.playbackNoticeEpoch = 8
    m.video.audioTrack = "new-spa"
    m.video.currentAudioTrack = "new-spa"
    m.video.availableAudioTracks = [{Track:"new-spa",Language:"spa"},{Track:"new-eng",Language:"eng"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,8,""))
    check_value("Actual successor roster restores requested ID without asserting effective playback", true, m.video.audioTrack = "new-eng" and m.video.currentAudioTrack = "new-spa")
    m.audioMenuPlaybackSerial = 9
    m.video.playbackNoticeEpoch = 9
    m.video.audioTrack = "new-spa"
    m.video.availableAudioTracks = [{Track:"x-eng",Language:"eng"}]
    m.top.vodContentId = "other"
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,9,""))
    check_value("Actual another-title roster cannot restore prior selection", "new-spa", m.video.audioTrack)
    CheckRegionalNativeAudioRestoration()
    CheckOvertakenAudioRequest()
    if CheckTerminalAudioEntry() then CheckRetiredAudioEntry()
    if CheckNumericAudioEntry() then CheckNumericAudioRepresentation()
    print "FAILURES=";m.failures
end sub

sub CheckRegionalNativeAudioRestoration()
    m.top.vodContentId = "title"
    m.audioMenuPlaybackSerial = 10
    m.video.playbackNoticeEpoch = 10
    m.video.audioTrack = "old-english"
    m.video.currentAudioTrack = "old-english"
    m.video.availableAudioTracks = [{Track:"old-english",Language:"en-US"}]
    m.manualAudioSet = true
    RememberNativeAudioRequest("old-english")
    m.audioMenuPlaybackSerial = 11
    m.video.playbackNoticeEpoch = 11
    m.video.audioTrack = "default"
    m.video.currentAudioTrack = "default"
    m.video.availableAudioTracks = [{Track:"new-english",Language:"eng-US"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,11,""))
    check_value("Equivalent regional language aliases restore the selected track", "new-english", m.video.audioTrack)
    check_value("Restoration does not claim the renderer switched", "default", m.video.currentAudioTrack)

    m.audioMenuPlaybackSerial = 12
    m.video.playbackNoticeEpoch = 12
    m.video.audioTrack = "default"
    m.video.availableAudioTracks = [{Track:"british",Language:"eng-GB"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,12,""))
    check_value("A different region cannot inherit the selected track", "default", m.video.audioTrack)

    m.audioMenuPlaybackSerial = 13
    m.video.playbackNoticeEpoch = 13
    m.video.availableAudioTracks = [{Track:"first",Language:"en-US"},{Track:"second",Language:"eng-US"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,13,""))
    check_value("Equivalent duplicate language tracks remain ambiguous", "default", m.video.audioTrack)
end sub

sub CheckOvertakenAudioRequest()
    m.top.vodContentId = "title"
    m.audioMenuPlaybackSerial = 20
    m.video.playbackNoticeEpoch = 20
    m.video.audioTrack = "spa"
    m.video.currentAudioTrack = "spa"
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    ApplyAudioChoice({kind:"native",trackId:"eng",label:"Inglés"})
    ' Una selección del sistema puede sustituir la solicitud antes de que
    ' el Video entregue el aviso efectivo del cambio anterior.
    m.video.audioTrack = "spa"
    m.video.currentAudioTrack = "eng"
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,20,"eng"))
    check_value("Effective notice cannot confirm an overtaken request", false, m.nativeAudioPreference.confirmed)
    m.audioMenuPlaybackSerial = 21
    m.video.playbackNoticeEpoch = 21
    m.video.audioTrack = "new-spa"
    m.video.currentAudioTrack = "new-spa"
    m.video.availableAudioTracks = [{Track:"new-spa",Language:"spa"},{Track:"new-eng",Language:"eng"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,21,""))
    check_value("Overtaken language cannot override successor", "new-spa", m.video.audioTrack)
    ApplyAudioChoice({kind:"native",trackId:"new-eng",label:"Inglés"})
    m.video.currentAudioTrack = "new-eng"
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,20,"new-eng"))
    check_value("Retired epoch cannot confirm the new request", false, m.nativeAudioPreference.confirmed)
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,21,"new-eng"))
    check_value("Current matching request and effective notice confirm", true, m.nativeAudioPreference.confirmed)
end sub


sub CheckRetiredAudioEntry()
    choice={kind:"native",trackId:"eng",label:"Inglés"}
    m.top.vodContentId="title"
    m.vodGen=8
    m.audioMenuPlaybackSerial=40
    m.video={id:1,IsSameNode:SamePreferenceVideo,content:{},playbackNoticeEpoch:40,state:"playing",currentAudioTrack:"spa",audioTrack:"spa",availableAudioTracks:[{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]}
    for each state in ["PLAYBACK_CANCELLED","PLAYBACK_FAILED","PLAYBACK_FINISHED"]
        m.vodPlaybackState=state
        m.manualAudioSet=false
        m.feedback=""
        m.nativeAudioPreference=invalid
        m.video.audioTrack="spa"
        ApplyAudioChoice(choice)
        check_value("Retired controller rejects manual audio: "+state,true,m.video.audioTrack="spa" and not m.manualAudioSet and m.feedback="" and m.nativeAudioPreference=invalid)
    end for
    m.vodPlaybackState="PLAYBACK_PLAYING"
    for each state in ["error","finished","stopped"]
        m.video.state="playing"
        m.video.currentAudioTrack="spa"
        m.video.audioTrack="spa"
        ApplyAudioChoice(choice)
        m.video.state=state
        m.video.currentAudioTrack="eng"
        OnCurrentAudioTrack(MakePreferenceNotice(m.video,40,"eng"))
        check_value("Retired renderer cannot confirm an outstanding request: "+state,false,m.nativeAudioPreference.confirmed)
        m.autoCalls=0
        OnAvailableAudioTracks(MakePreferenceNotice(m.video,40,""))
        check_value("Retired renderer cannot dispatch roster policy: "+state,0,m.autoCalls)
        m.video.audioTrack="spa"
        m.feedback=""
        ApplyAudioChoice(choice)
        check_value("Retired renderer rejects direct audio request: "+state,true,m.video.audioTrack="spa" and m.feedback="")
    end for

    ' Un Video recreado posee su propio evento y una selección nueva.
    old=m.video
    m.audioMenuPlaybackSerial=41
    m.video={id:2,IsSameNode:SamePreferenceVideo,content:{},playbackNoticeEpoch:1,state:"playing",audioTrack:"new-spa",currentAudioTrack:"new-spa",availableAudioTracks:[{Track:"new-eng",Language:"eng"},{Track:"new-spa",Language:"spa"}]}
    ApplyAudioChoice({kind:"native",trackId:"new-eng",label:"Inglés"})
    m.video.currentAudioTrack="new-eng"
    OnCurrentAudioTrack(MakePreferenceNotice(old,40,"new-eng"))
    check_value("Recreated renderer rejects old Video confirmation",false,m.nativeAudioPreference.confirmed)
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,1,"new-eng"))
    check_value("Recreated renderer confirms only its own notice",true,m.nativeAudioPreference.confirmed)
end sub


sub CheckNumericAudioRepresentation()
    m.top.vodContentId="title"
    m.vodPlaybackState="PLAYBACK_PLAYING"
    m.vodSourceInstalled=true
    m.audioMenuPlaybackSerial=50
    m.video.state="playing"
    m.video.playbackNoticeEpoch=50
    m.video.audioTrack="11"
    m.video.currentAudioTrack=11
    m.video.availableAudioTracks=[{Track:11,Language:"spa"},{Track:22,Language:"eng"}]
    ApplyAudioChoice({kind:"native",trackId:"22",label:"Inglés"})
    check_value("Numeric inventory manual request remains pending",true,m.video.audioTrack="22" and not m.nativeAudioPreference.confirmed and m.feedback="Audio solicitado: Inglés")
    boxed = CreateObject("roInt")
    boxed.SetInt(22)
    m.video.currentAudioTrack=boxed
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,49,boxed))
    check_value("Retired numeric effective event cannot confirm",false,m.nativeAudioPreference.confirmed)
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,50,boxed))
    check_value("Owned numeric current track confirms the same requested ID",true,m.nativeAudioPreference.confirmed and m.nativeAudioPreference.language="eng")
    m.audioMenuPlaybackSerial=51
    m.video.playbackNoticeEpoch=51
    m.video.audioTrack="33"
    m.video.currentAudioTrack=33
    m.video.availableAudioTracks=[{Track:33,Language:"spa"},{Track:44,Language:"eng"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,51,""))
    check_value("Confirmed numeric track restores language on new attempt without claiming playback",true,m.video.audioTrack="44" and m.video.currentAudioTrack=33)
    m.audioMenuPlaybackSerial=52
    m.video.playbackNoticeEpoch=52
    m.video.audioTrack="55"
    m.video.currentAudioTrack=55
    m.video.availableAudioTracks=[{Track:55,Language:"spa"},{Track:66,Language:"eng"}]
    OnAvailableAudioTracks(MakePreferenceNotice(m.video,52,""))
    m.video.audioTrack="55"
    m.video.currentAudioTrack=55
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,52,55))
    check_value("New confirmed numeric native system choice revokes prior preference",invalid,m.nativeAudioPreference)
    ApplyAudioChoice({kind:"native",trackId:"66",label:"Inglés"})
    m.video.currentAudioTrack=true
    OnCurrentAudioTrack(MakePreferenceNotice(m.video,52,true))
    check_value("Unrelated boolean effective field cannot confirm a track",false,m.nativeAudioPreference.confirmed)
end sub
