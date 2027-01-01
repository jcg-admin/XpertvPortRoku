function FixtureIdentityType(value as Dynamic) as String
    ' brs 0.45 admite roInt pero no construye roInteger. Este seam
    ' cambia únicamente el nombre del tipo de ese objeto real.
    kind = Type(value)
    if LCase(kind) = "roint" then return "roInteger"
    return kind
end function

sub Main()
    m.failures = 0
    integerBox = CreateObject("roInt")
    integerBox.SetInt(17)
    longBox = CreateObject("roLongInteger")
    longBox.SetLongInt(2147483648&)
    row = {contentId:integerBox,seriesContentId:integerBox}
    check_value("A real boxed episode integer is admitted", true, HasPlayableEpisodeId(row.contentId))
    check_value("Boxed parent identity becomes exact decimal", "17", VodEpisodeDeclaredSeasonId(row))
    row = {contentId:longBox,seriesContentId:longBox}
    check_value("A boxed long identity is admitted without truncation", true, HasPlayableEpisodeId(row.contentId) and VodEpisodeDeclaredSeasonId(row) = "2147483648")
    row = ParseJson("{""contentId"":37,""seriesContentId"":2147483649}")
    check_value("Provider JSON integers retain exact decimal identity", true, HasPlayableEpisodeId(row.contentId) and VodEpisodeDeclaredSeasonId(row) = "2147483649")
    row = {contentId:" 0017 ",seriesContentId:" 0017 "}
    check_value("String identity is not normalized", true, HasPlayableEpisodeId(row.contentId) and VodEpisodeDeclaredSeasonId(row) = " 0017 ")
    check_value("Boolean and float cannot become identifiers", true, not HasPlayableEpisodeId(true) and not HasPlayableEpisodeId(17.5) and VodEpisodeDeclaredSeasonId({seriesContentId:true}) = "" and VodEpisodeDeclaredSeasonId({seriesContentId:17.5}) = "")
    check_value("Opaque and empty values cannot become identities", true, not HasPlayableEpisodeId({}) and not HasPlayableEpisodeId("  ") and VodEpisodeDeclaredSeasonId({seriesContentId:{}}) = "" and VodEpisodeDeclaredSeasonId({seriesContentId:"  "}) = "")
end sub
