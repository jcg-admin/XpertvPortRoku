sub RenderGrid()
end sub

sub Main()
    m.failures = 0
    SetGridError("columns", "SYNTHETIC_PRIVATE_RESPONSE=DO_NOT_DISPLAY")
    check_value("malformed provider copy is private", "Categorías: No se pudo cargar. Vuelve a intentarlo.", m.errorDetail)
    SetGridError("filter", "timeout_11s")
    check_value("timeout has next action", "Catálogo: El servicio no respondió. Revisa tu conexión y vuelve a intentarlo.", m.errorDetail)
    SetGridError("search", "http_403")
    check_value("authorization has next action", "Búsqueda: El servicio no permitió el acceso. Verifica tu sesión.", m.errorDetail)
    SetGridError("SYNTHETIC_PRIVATE_CONTEXT", "invalid_response")
    check_value("untrusted context is not echoed", "Catálogo: El servicio devolvió datos inválidos. Vuelve a intentarlo más tarde.", m.errorDetail)
    print "FAILURES=";m.failures
end sub
