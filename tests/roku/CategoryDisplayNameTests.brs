sub Main()
    m.failures = 0
    entry = {displayName:"   ",name:"Categoría histórica",tag:"fixture-tag",id:5}
    check_value("Whitespace display label falls back to category name", "Categoría histórica", CategoryDisplayName(entry))
    entry.displayName = "  Estrenos  "
    check_value("Nonempty customized text remains exact", "  Estrenos  ", CategoryDisplayName(entry))
    check_value("Presentation leaves provider fields untouched", "fixture-tag:5", entry.tag+":"+entry.id.ToStr())
    check_value("Missing presentation falls back to original name", "Infantil", CategoryDisplayName({name:"Infantil"}))
    print "FAILURES=";m.failures
end sub
