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
    print "FAILURES="; m.failures.ToStr()
end sub
