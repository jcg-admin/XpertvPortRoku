function AsInt(value as Dynamic) as Integer
    if value = invalid then return 0
    return value
end function
sub Main()
    m.failures = 0
    m.catIdx = 0
    m.categories = [{id:10,name:"uno"}, {id:20,name:"dos"}]
    m.items = [{name:"canal"}]
    CalculateFullPanelWidth("channels")
    check_value("Short channel rows keep channel minimum", 460, m.fullPanelWidth)
    check_value("Channel width is cached by category identity", "channels:10", m.fullPanelWidthKey)
    m.items = [{name:String(50, "W")}]
    CalculateFullPanelWidth("channels")
    check_value("Same category preserves cached width", 460, m.fullPanelWidth)
    m.catIdx = 1
    CalculateFullPanelWidth("channels")
    check_value("Another category measures and clamps long channels", 650, m.fullPanelWidth)
    m.items = []
    m.categories[1].displayName = String(30, "H")
    m.fullPanelWidthKey = ""
    CalculateFullPanelWidth("channels")
    check_value("Heading can dominate width without rows", 530, m.fullPanelWidth)
    CalculateFullPanelWidth("categories")
    check_value("Category panel uses its distinct minimum", 390, m.fullPanelWidth)
    check_value("Category panel keeps its distinct cache key", "sections", m.fullPanelWidthKey)
    m.categories = [{id:20,name:String(50, "W")}]
    m.fullPanelWidthKey = ""
    CalculateFullPanelWidth("categories")
    check_value("Long category labels clamp at their own maximum", 540, m.fullPanelWidth)
    m.catIdx = -1
    CalculateFullPanelWidth("channels")
    check_value("No category preserves the shared sections cache", 540, m.fullPanelWidth)
    print "FAILURES="; m.failures
end sub
