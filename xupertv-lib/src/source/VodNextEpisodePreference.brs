function VodNextEpisodeMode() as String
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return "off"
    ' La ausencia adopta el comportamiento vigente; el valor histórico
    ' Preguntar se interpreta como automático sin escribir otro valor.
    if not reg.Exists("vodNextEpisodeOffer") then return "auto"
    value = reg.Read("vodNextEpisodeOffer")
    if value = "1" or value = "2" then return "auto"
    return "off"
end function

function VodNextEpisodeOfferEnabled() as Boolean
    return VodNextEpisodeMode() <> "off"
end function

function SaveVodNextEpisodeMode(mode as String) as Boolean
    if mode <> "off" and mode <> "auto" then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    hadPrevious = reg.Exists("vodNextEpisodeOffer")
    previous = ""
    if hadPrevious then previous = reg.Read("vodNextEpisodeOffer")
    value = "0"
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
    if mode = "auto" then return "Siguiente episodio: Automático · OK: Desactivar"
    return "Siguiente episodio: Desactivado · OK: Automático"
end function
