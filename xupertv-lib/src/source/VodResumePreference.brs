function VodResumePreference() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid or not reg.Exists("vod_resume_first") then return "resume"
    mode = reg.Read("vod_resume_first")
    if mode = "start" then return "start"
    return "resume"
end function

function SaveVodResumePreference(mode as String) as Boolean
    if mode <> "resume" and mode <> "start" then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("vod_resume_first")
    previous = ""
    if hadPrevious then previous = reg.Read("vod_resume_first")
    if not reg.Write("vod_resume_first", mode) then return false
    if reg.Flush() and VodResumePreference() = mode then return true
    if hadPrevious
        reg.Write("vod_resume_first", previous)
    else
        reg.Delete("vod_resume_first")
    end if
    reg.Flush()
    return false
end function
