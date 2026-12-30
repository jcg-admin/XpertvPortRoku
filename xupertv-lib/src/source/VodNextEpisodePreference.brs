function VodNextEpisodeOfferEnabled() as Boolean
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    if not reg.Exists("vodNextEpisodeOffer") then return false
    return reg.Read("vodNextEpisodeOffer") = "1"
end function

function SaveVodNextEpisodeOffer(enabled as Boolean) as Boolean
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    value = "0"
    if enabled then value = "1"
    if not reg.Write("vodNextEpisodeOffer", value) then return false
    return reg.Flush()
end function

function VodNextEpisodeOfferLabel() as String
    if VodNextEpisodeOfferEnabled() then return "Ofrecer siguiente episodio: Activado"
    return "Ofrecer siguiente episodio: Desactivado"
end function
