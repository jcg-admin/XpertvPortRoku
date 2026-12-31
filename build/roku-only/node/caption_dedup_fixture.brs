function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function LangName(code as String) as String
    return code
end function
function GetSubListForMode(mode as String) as Object
    return GetSubChoices()
end function
sub ApplySubItemChoice(mode as String, item as Object)
    m.applied = item.trackId
    m.appliedKind = item.kind
    if not CheckHistoricalDedup() then ApplySubChoice(item)
end sub
sub SavePlayerPrefInt(key as String, value as Integer)
end sub
sub ApplyScreenFormat()
end sub
function ScreenFormats() as Object
    return []
end function
sub FlashAV(text as String)
end sub
sub NudgeSub(value as Float)
end sub
function ActiveLabelOf(items as Object, label as String) as String
    return label
end function
sub Main()
    m.failures = 0
    if CheckHistoricalDedup()
        CheckHistoricalCaptionDedup()
    else
        CheckCurrentCaptionRoster()
    end if
    print "FAILURES="; m.failures.ToStr()
end sub

sub CheckHistoricalCaptionDedup()
    ' Contrato histórico 59bf3cf0: conservar la primera identidad repetida.
    ' f94c0d4d sustituyó esa política por rechazo de identidades ambiguas.
    m.subLangIdx = -1
    m.nativeSubTrack = "cc-en"
    m.vodSubs = [{url:"http://synthetic.invalid/cue.srt",lang:"en"}]
    m.video = {availableSubtitleTracks:[
        {TrackName:"cc-en",Track:"second-key",Name:"English"},
        {Track:"cc-en",Name:"Duplicate"},
        {TrackName:"cc-es",Name:"Español"},
        {Name:"No native identity"}
    ]}
    choices = GetSubChoices()
    check_value("Repeated native track has one selectable row", 4, choices.Count())
    m.applied = ""
    QuickCycleRow("subs", 1)
    check_value("Quick cycle from English advances to Spanish", "cc-es", m.applied)
    check_value("Off is retained independently", "off", choices[0].kind)
    check_value("External SRT with the same language remains independent", "srt", choices[1].kind)
    check_value("First native row keeps its display label and identity", "English (CC):cc-en", choices[2].label + ":" + choices[2].trackId)
end sub


function FixtureCaptionField(field as String) as Boolean
    return field = "globalCaptionMode" or field = "subtitleTrack"
end function

sub SubOff()
    m.offCalls++
end sub

sub LoadSub(url as String)
    m.loaded = url
end sub

sub PrepareIndependentSrt()
    m.video.globalCaptionMode = "Off"
    m.video.subtitleTrack = ""
    m.subLangIdx = 0
    m.nativeSubTrack = ""
    m.loaded = m.vodSubs[0].url
end sub

sub CheckCurrentCaptionRoster()
    m.osdMode = "vod"
    m.vodSourceInstalled = true
    m.vodPlaybackState = "PLAYBACK_PLAYING"
    m.subLangIdx = -1
    m.offCalls = 0
    m.nativeSubTrack = "cc-en"
    m.vodSubs = [{url:"http://synthetic.invalid/cue.srt",lang:"en"}]
    m.video = {state:"playing",globalCaptionMode:"On",subtitleTrack:"cc-en",currentSubtitleTrack:"cc-en",HasField:FixtureCaptionField,
        availableSubtitleTracks:[
            {TrackName:"cc-en",Track:"second-key",Name:"English"},
            {TrackName:"cc-es",Name:"Español"},
            {Name:"No native identity"}]}
    choices = GetSubChoices()
    check_value("Distinct native tracks each have one selectable row",4,choices.Count())
    m.applied = ""
    QuickCycleRow("subs",1)
    check_value("Quick cycle from effective English requests Spanish",true,m.applied="cc-es" and m.video.subtitleTrack="cc-es")
    check_value("Requested Spanish does not fabricate effective track confirmation", "cc-en", m.video.currentSubtitleTrack)
    check_value("Off is retained independently", "off", choices[0].kind)
    check_value("External SRT with the same language remains independent", "srt", choices[1].kind)
    check_value("First native row keeps its display label and identity", "English (CC):cc-en", choices[2].label + ":" + choices[2].trackId)

    ' El inventario se vuelve ambiguo sin convertir Track en una segunda identidad.
    m.video.availableSubtitleTracks.Push({Track:"cc-en",Name:"Duplicate"})
    choices=GetSubChoices()
    check_value("Ambiguous and missing identities cannot become selectable rows",true,choices.Count()=3 and choices[2].trackId="cc-es")
    PrepareIndependentSrt()
    before=m.offCalls
    ApplySubChoice({kind:"native",trackId:"cc-en",label:"Duplicate"})
    check_value("Direct ambiguous ID cannot discard independent SRT",true,m.subLangIdx=0 and m.video.globalCaptionMode="Off" and m.video.subtitleTrack="" and m.offCalls=before)
    PrepareIndependentSrt()
    before=m.offCalls
    ApplySubChoice({kind:"native",trackId:"second-key",label:"Alias"})
    check_value("Secondary identity of ambiguous track cannot be selected",true,m.subLangIdx=0 and m.video.subtitleTrack="" and m.offCalls=before)
    PrepareIndependentSrt()
    before=m.offCalls
    ApplySubChoice({kind:"native",trackId:"missing",label:"Missing"})
    check_value("Unknown native ID cannot discard independent SRT",true,m.subLangIdx=0 and m.video.subtitleTrack="" and m.offCalls=before)
    PrepareIndependentSrt()
    m.applied=""
    QuickCycleRow("subs",1)
    check_value("Quick cycle skips ambiguous English and requests valid Spanish",true,m.applied="cc-es" and m.video.subtitleTrack="cc-es" and m.subLangIdx=-1)
    m.subLangIdx=-1
    m.nativeSubTrack="cc-es"
    m.video.globalCaptionMode="On"
    m.video.subtitleTrack="cc-es"
    m.video.currentSubtitleTrack="cc-es"
    QuickCycleRow("subs",1)
    check_value("Confirming Spanish still permits cycling independently to Off",true,m.appliedKind="off" and m.video.globalCaptionMode="Off" and m.video.subtitleTrack="")
end sub
