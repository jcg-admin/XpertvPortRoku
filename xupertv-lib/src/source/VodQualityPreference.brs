function VodQualityModes() as Object
    return ["automatic", "480", "720", "1080", "2160"]
end function

function VodQualityPreference() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid or not reg.Exists("vod_quality") then return "automatic"
    value = reg.Read("vod_quality")
    for each mode in VodQualityModes()
        if value = mode then return mode
    end for
    return "automatic"
end function

function SaveVodQualityPreference(mode as String) as Boolean
    allowed = false
    for each candidate in VodQualityModes()
        if mode = candidate then allowed = true
    end for
    if not allowed then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("vod_quality")
    previous = ""
    if hadPrevious then previous = reg.Read("vod_quality")
    if not reg.Write("vod_quality", mode) then return false
    if reg.Flush() and VodQualityPreference() = mode then return true
    if hadPrevious
        reg.Write("vod_quality", previous)
    else
        reg.Delete("vod_quality")
    end if
    reg.Flush()
    return false
end function

function VodQualityPreferenceRank(mode as String, height as Dynamic) as Integer
    if mode = "automatic" then return 0
    if height = invalid or height <= 0 then return 32768
    target = Val(mode)
    distance = Abs(height - target)
    ' En empate se prefiere no exceder la resolución solicitada.
    rank = distance * 2
    if height > target then rank = rank + 1
    return Int(rank)
end function
