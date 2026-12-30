function FakeSubtitleRegistry() as Dynamic
    return m.registry
end function
function SubPrefExists(key as String) as Boolean
    return m.values.DoesExist(key)
end function
function SubPrefRead(key as String) as String
    return m.values[key]
end function
function SubPrefWrite(key as String,value as String) as Boolean
    if m.rejectWrite then return false
    m.values[key] = value
    return true
end function
function SubPrefDelete(key as String) as Boolean
    return m.values.Delete(key)
end function
function SubPrefFlush() as Boolean
    return not m.rejectFlush
end function
function FakeSubtitleFont() as Dynamic
    if m.rejectFont then return invalid
    return {}
end function
sub SavePlayerPrefInt(key as String,value as Integer)
    m.registry.Write(key,value.ToStr())
    m.registry.Flush()
end sub
sub FlashAV(message as String)
    m.notice = message
end sub
sub Main()
    m.failures = 0
    m.registry={values:{},rejectWrite:false,rejectFlush:false,Exists:SubPrefExists,Read:SubPrefRead,Write:SubPrefWrite,Delete:SubPrefDelete,Flush:SubPrefFlush}
    m.subOffset = 2.0 : m.subSizeIdx = 1
    m.osdMode = "vod" : m.vodSourceInstalled = true
    m.video = {position:3.5,seek:17,globalCaptionMode:"When mute"}
    m.subLangIdx = 0 : m.subCueIdx = 0
    m.subLabel = {text:""} : m.subShadow = {text:""} : m.subGroup = {visible:true}
    m.subCues = [{s:0.5,e:1.5,t:"Earlier"},{s:2,e:4,t:"Current"}]
    ApplySubItemChoice("subcfg",{kind:"sync",delta:0.5})
    check_value("Actual nudge persists offset and projects cue at fractional observed position", true, m.subOffset = 2.5 and m.registry.values.sub_offset_half_seconds = "5" and m.subLabel.text = "Earlier" and m.subShadow.text = "Earlier")
    m.registry.rejectFlush = true
    ApplySubItemChoice("subcfg",{kind:"syncReset"})
    check_value("Failed reset rolls back offset and retains current cue", true, m.subOffset = 2.5 and m.registry.values.sub_offset_half_seconds = "5" and m.subLabel.text = "Earlier")
    m.registry.rejectFlush = false
    ApplySubItemChoice("subcfg",{kind:"syncReset"})
    check_value("Explicit reset persists zero and reprojects current cue", true, m.subOffset = 0 and m.registry.values.sub_offset_half_seconds = "0" and m.subLabel.text = "Current")
    m.registry.rejectWrite = true
    ApplySubItemChoice("subcfg",{kind:"subsize",idx:2})
    check_value("Rejected size write cannot change actual label size", 1, m.subSizeIdx)
    m.registry.rejectWrite = false
    ApplySubItemChoice("subcfg",{kind:"subsize",idx:0})
    check_value("Valid size updates both caption and shadow but never seeks or writes native mode", true, m.subSizeIdx = 0 and m.subLabel.font.size = 38 and m.subShadow.font.size = 38 and m.video.seek = 17 and m.video.globalCaptionMode = "When mute")
    if CheckSubtitleStorage() then CheckStorageAndTitleSetup()
    print "FAILURES=";m.failures
end sub
sub CheckStorageAndTitleSetup()
    m.registry.values = {}
    check_value("Missing values preserve established defaults", true, SubtitleOffsetPreference() = 2.0 and SubtitleSizePreference() = 1)
    m.registry.values.sub_offset_half_seconds = "9x" : m.registry.values.sub_size = "1x"
    check_value("Malformed stored values cannot coerce to preferences", true, SubtitleOffsetPreference() = 2.0 and SubtitleSizePreference() = 1)
    check_value("Invalid size and out-of-step or out-of-range offset are rejected", true, not SaveSubtitleSizePreference(3) and not SaveSubtitleOffsetPreference(0.25) and not SaveSubtitleOffsetPreference(31))
    check_value("Negative and exact bounded preference persists", true, SaveSubtitleOffsetPreference(-30.0) and SubtitleOffsetPreference() = -30.0)
    m.registry.rejectFlush = true
    check_value("Failed size flush restores exact previous raw preference", true, not SaveSubtitleSizePreference(2) and m.registry.values.sub_size = "1x")
    m.registry.rejectFlush = false
    SaveSubtitleSizePreference(2)
    m.subOffset = 0.0 : m.subSizeIdx = 0
    LoadLocalSubtitlePresentationPreferences()
    check_value("Title setup loads persisted offset and applies both fonts", true, m.subOffset = -30.0 and m.subSizeIdx = 2 and m.subLabel.font.size = 54 and m.subShadow.font.size = 54)
    m.rejectFont = true
    ApplySubItemChoice("subcfg",{kind:"subsize",idx:1})
    check_value("Unavailable font cannot persist or advertise the new size", true, m.subSizeIdx = 2 and SubtitleSizePreference() = 2 and m.subLabel.font.size = 54)
end sub
