' Módulo de prueba: sólo la red y el renderizador se sustituyen.
function Api_OpTask(operation, parameters)
    m.request = { operation: operation, parameters: parameters }
    return invalid
end function

sub RenderGrid()
end sub

function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value
end function

sub Main()
    m.failures = 0
    ConfigureGenres()
    labels = ["Todas", "Acción", "Drama", "Aventuras", "Crimen", "Ciencia ficción", "Comedia", "Romance", "Animación", "Familia", "Fantasía", "Suspenso", "Horror", "Misterio"]
    tags = ["", "Acción", "Drama", "Aventuras", "Crimen", "Ciencia ficción", "Comedia", "Romántico", "Animación", "Familia", "Fantastico", "Suspenso", "Horror", "Misterio"]
    m.NAV = [{ vodCol: 19 }]
    m.navIdx = 0
    m.categories = m.VOD_GENRES
    m.items = []
    for index = 0 to labels.Count() - 1
        m.catIdx = index
        check_value("Label " + index.ToStr(), labels[index], CategoryDisplayName(m.categories[index]))
        LoadVodPage(2)
        check_value("Provider tag " + index.ToStr(), tags[index], m.request.parameters.tag)
    end for
    check_value("Filter operation", "filter", m.request.operation)
    check_value("Column identity", 19, m.request.parameters.columnId)
    check_value("Page identity", 2, m.request.parameters.page)
    check_value("Index preserves legacy name", "Fantasia", m.categories[10].name)
    check_value("Provider category label unchanged", "Categoría original", CategoryDisplayName({ name: "Categoría original" }))
    SetGridError("Catálogo", "non_json_response")
    check_value("Visible localized error", "Catálogo: El servicio devolvió datos inválidos. Vuelve a intentarlo más tarde.", m.errorDetail)
    print "FAILURES="; m.failures
end sub
