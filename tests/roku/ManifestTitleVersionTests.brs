' Dobles del SDK; la función bajo prueba se toma de las fuentes productivas.
function FixtureTitle() as Dynamic
    return m.title
end function

function FixtureVersion() as Dynamic
    return m.version
end function

sub Main()
    m.failures = 0
    app = {GetTitle: FixtureTitle, GetVersion: FixtureVersion, title: "Título alterno", version: "7.8.90"}
    check_value("Use both native manifest fields", "Título alterno 7.8.90", ReadProductLabel(app))
    app.version = ""
    check_value("Missing version retains manifest title", "Título alterno", ReadProductLabel(app))
    app.title = ""
    check_value("Missing metadata does not invent a product", "Aplicación", ReadProductLabel(app))
    check_value("Missing SDK object does not invent a product", "Aplicación", ReadProductLabel(invalid))
    print "FAILURES=";m.failures
end sub
