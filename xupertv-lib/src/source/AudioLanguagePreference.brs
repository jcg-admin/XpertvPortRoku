function AudioLanguagePreference() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return "automatic"
    if not reg.Exists("audio_language") then return "automatic"
    mode = reg.Read("audio_language")
    if mode = "spanish" or mode = "english" then return mode
    return "automatic"
end function

function SaveAudioLanguagePreference(mode as String) as Boolean
    if mode <> "automatic" and mode <> "spanish" and mode <> "english" then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("audio_language")
    previous = ""
    if hadPrevious then previous = reg.Read("audio_language")
    if not reg.Write("audio_language", mode) then return false
    if reg.Flush() then return true
    ' No presentar un nuevo modo tras un guardado fallido.
    if hadPrevious
        reg.Write("audio_language", previous)
    else
        reg.Delete("audio_language")
    end if
    reg.Flush()
    return false
end function
