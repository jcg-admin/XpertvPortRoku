sub Main()
    m.failures = 0
    m.vodDetailMode = "episode"
    m.vodDetailSeriesData = {summary:"Serie sintética"}
    m.vodDetailSeries = {synopsis:"No prioritaria"}
    check_value("Episode data synopsis outranks item and series", "Dato de episodio", VodSynopsis({synopsis:"Elemento"}, {summary:"Dato de episodio"}))
    check_value("Only an episode may inherit series synopsis", "Serie sintética", VodSynopsis({}, {}))
    m.vodDetailMode = "movie"
    check_value("A movie does not inherit series synopsis", "", VodSynopsis({}, {}))
    check_value("Long viewpoint is accepted as fallback", "1234567890123", VodSynopsis({}, {viewPoint:"1234567890123"}))
    check_value("Twelve character viewpoint is not a synopsis", "", VodSynopsis({}, {viewPoint:"123456789012"}))
    check_value("Director and ordered cast remain localized", "Dirección: Equipo  ·  Reparto: Alfa · Beta", VodSynopsis({}, {director:"Equipo", actors:["Alfa", "Beta"]}))
    check_value("Secondary line trims year and preserves order", "2025  ·  Drama  ·  60 min", VodSecondaryLine({genre:"Drama"}, {releaseTime:"2025-03-01", duration:"60 min"}))
    check_value("Secondary line skips empty sections without separators", "Drama", VodSecondaryLine({}, {genre:"Drama"}))
    check_value("An all-empty secondary line stays empty", "", VodSecondaryLine({}, {}))
    print "FAILURES="; m.failures
end sub
