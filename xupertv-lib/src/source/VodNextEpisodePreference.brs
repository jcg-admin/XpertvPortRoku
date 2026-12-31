function VodNextEpisodeMode() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return "off"
    if not reg.Exists("vodNextEpisodeOffer") then return "off"
    value = reg.Read("vodNextEpisodeOffer")
    if value = "1" then return "ask"
    if value = "2" then return "auto"
    return "off"
end function

function VodNextEpisodeOfferEnabled() as Boolean
    return VodNextEpisodeMode() <> "off"
end function

function SaveVodNextEpisodeMode(mode as String) as Boolean
    if mode <> "off" and mode <> "ask" and mode <> "auto" then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("vodNextEpisodeOffer")
    previous = ""
    if hadPrevious then previous = reg.Read("vodNextEpisodeOffer")
    value = "0"
    if mode = "ask" then value = "1"
    if mode = "auto" then value = "2"
    if not reg.Write("vodNextEpisodeOffer", value) then return false
    if reg.Flush() and reg.Exists("vodNextEpisodeOffer") and reg.Read("vodNextEpisodeOffer") = value then return true
    ' No presentar un modo nuevo sin confirmación; conservar también la ausencia.
    if hadPrevious
        reg.Write("vodNextEpisodeOffer", previous)
    else
        reg.Delete("vodNextEpisodeOffer")
    end if
    reg.Flush()
    return false
end function

function VodNextEpisodeOfferLabel() as String
    mode = VodNextEpisodeMode()
    if mode = "ask" then return "Siguiente episodio: Preguntar · OK: Automático"
    if mode = "auto" then return "Siguiente episodio: Automático (10 s) · OK: Desactivar"
    return "Siguiente episodio: Desactivado · OK: Preguntar"
end function
