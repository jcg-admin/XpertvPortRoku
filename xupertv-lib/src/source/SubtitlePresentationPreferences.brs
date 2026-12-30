function SubtitleOffsetPreference() as Float
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return 2.0
    if not reg.Exists("sub_offset_half_seconds") then return 2.0
    raw = reg.Read("sub_offset_half_seconds")
    integerPattern = CreateObject("roRegex", "^-?(0|[1-9][0-9]?)$", "")
    if not integerPattern.IsMatch(raw) then return 2.0
    ticks = Val(raw)
    if ticks < -60 or ticks > 60 then return 2.0
    return ticks / 2.0
end function

function SaveSubtitleOffsetPreference(offset as Float) as Boolean
    if offset < -30.0 or offset > 30.0 then return false
    ticks = Int(offset * 2)
    if ticks / 2.0 <> offset then return false
    return SaveSubtitlePreferenceValue("sub_offset_half_seconds", ticks.ToStr())
end function

function SubtitleSizePreference() as Integer
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return 1
    if not reg.Exists("sub_size") then return 1
    raw = reg.Read("sub_size")
    if raw = "0" then return 0
    if raw = "2" then return 2
    return 1
end function

function SaveSubtitleSizePreference(index as Integer) as Boolean
    if index < 0 or index > 2 then return false
    return SaveSubtitlePreferenceValue("sub_size", index.ToStr())
end function

function SaveSubtitlePreferenceValue(key as String, value as String) as Boolean
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists(key)
    previous = ""
    if hadPrevious then previous = reg.Read(key)
    if not reg.Write(key, value) then return false
    if reg.Flush() then return true
    if hadPrevious
        reg.Write(key, previous)
    else
        reg.Delete(key)
    end if
    reg.Flush()
    return false
end function
