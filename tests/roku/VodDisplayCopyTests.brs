sub Main()
    m.failures = 0
    m.vodDetailMode = "episode"
    m.vodDetailSeriesData = {summary:"Serie sintética"}
    m.vodDetailSeries = {synopsis:"No prioritaria"}
    check_value("Episode data synopsis outranks item and series", "Dato de episodio", VodSynopsis({synopsis:"Elemento"}, {summary:"Dato de episodio"}))
    check_value("Only an episode may inherit a labeled series synopsis", "Sinopsis de la serie: Serie sintética", VodSynopsis({}, {}))
    m.vodDetailMode = "movie"
    check_value("A movie does not inherit series synopsis", "", VodSynopsis({}, {}))
    check_value("Long viewpoint is accepted as fallback", "1234567890123", VodSynopsis({}, {viewPoint:"1234567890123"}))
    check_value("Twelve character viewpoint is not a synopsis", "", VodSynopsis({}, {viewPoint:"123456789012"}))
    check_value("Director and ordered cast remain localized", "Dirección: Equipo  ·  Reparto: Alfa · Beta", VodSynopsis({}, {director:"Equipo", actors:["Alfa", "Beta"]}))
    check_value("Secondary line trims year and preserves order", "2025  ·  Drama  ·  60 min", VodSecondaryLine({genre:"Drama"}, {releaseTime:"2025-03-01", duration:"60 min"}))
    check_value("Secondary line skips empty sections without separators", "Drama", VodSecondaryLine({}, {genre:"Drama"}))
    check_value("An all-empty secondary line stays empty", "", VodSecondaryLine({}, {}))
    if CheckProviderSynopsis() then VerifyProviderSynopsis()
    print "FAILURES="; m.failures
end sub

sub VerifyProviderSynopsis()
    m.vodDetailMode = "movie"
    check_value("Portal description takes priority over generic synopsis", "Texto del proveedor en español", VodSynopsis({}, {description:"Texto del proveedor en español", synopsis:"Generic text in English"}))
    check_value("Catalog description is retained over an unpreferred detail synopsis", "Historia en español", VodSynopsis({description:"Historia en español"}, {synopsis:"English synopsis"}))
    check_value("A blank description does not erase an available synopsis", "Sinopsis de respaldo", VodSynopsis({synopsis:"Sinopsis de respaldo"}, {description:"   "}))
    check_value("Overview aliases remain available without a language promise", "Alternate overview", VodSynopsis({}, {overview:"Alternate overview"}))
    check_value("Program update text is accepted as an alternate synopsis", "Texto alterno", VodSynopsis({}, {programUpdateContent:"Texto alterno"}))
    check_value("Empty lists let a usable synopsis through", "Texto disponible", VodSynopsis({}, {description:[], synopsis:"Texto disponible"}))
    check_value("Unstructured placeholder objects are not rendered", "Original text", VodSynopsis({}, {description:{unknown:"x"}, synopsis:"Original text"}))
    check_value("Ordered synopsis fragments remain readable", "Una parte · Otra parte", VodSynopsis({}, {description:[" Una parte ", "", "Otra parte"]}))
    m.vodDetailMode = "episode"
    check_value("Episode desc outranks a generic episode synopsis", "Resumen de episodio", VodSynopsis({}, {desc:"Resumen de episodio", synopsis:"Generic episode synopsis"}))
    check_value("Episode short description is used before borrowing from its series", "Descripción del episodio", VodSynopsis({}, {shortDescription:"Descripción del episodio"}))
    check_value("The episode synopsis stays ahead of the series description", "Historia del episodio", VodSynopsis({}, {synopsis:"Historia del episodio"}))
end sub
