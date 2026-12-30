sub MaybeLoadMoreVod()
    m.pagination += 1
    m.paginatedOffset = m.rowOffset
end sub
sub CheckGrid(selection as Integer, offset as Integer, expected as Integer, label as String)
    m.gridIdx = selection
    m.rowOffset = offset
    EnsureRowVisible()
    check_value(label, expected, m.rowOffset)
end sub
sub CheckChannel(selection as Integer, offset as Integer, expected as Integer, label as String)
    m.gridIdx = selection
    m.rowOffset = offset
    EnsureLiveChannelVisible()
    check_value(label, expected, m.rowOffset)
end sub
sub Main()
    m.failures = 0
    m.NAV = [{id:"vod"}]
    m.navIdx = 0
    m.pagination = 0
    m.vodTotal = 100
    CheckGrid(9, 0, 0, "Last tile in visible row does not scroll")
    CheckGrid(10, 0, 1, "First tile below viewport scrolls one row")
    CheckGrid(4, 3, 0, "Movement above viewport restores selected row")
    CheckGrid(24, 0, 3, "Jump forward scrolls just enough")
    check_value("VOD pagination still runs after offset is updated", true, m.pagination = 4 and m.paginatedOffset = 3)
    CheckChannel(10, 0, 0, "Eleventh Live channel remains visible")
    CheckChannel(11, 0, 1, "Twelfth Live channel scrolls one row")
    CheckChannel(2, 4, 2, "Live movement upward restores selected row")
    check_value("Live viewport does not trigger VOD pagination", 4, m.pagination)
    m.vodTotal = invalid
    CheckGrid(10, 0, 1, "Unknown total still keeps the selected tile visible")
    check_value("Unknown totals do not automatically request another page", 4, m.pagination)
    print "FAILURES="; m.failures
end sub
