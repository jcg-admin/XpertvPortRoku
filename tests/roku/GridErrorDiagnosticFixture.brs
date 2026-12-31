sub RenderGrid()
    m.renders++
end sub
sub Main()
    m.failures=0
    m.renders=0
    for each status in ["500","501","502","503","504","505","506","507","508","510","511"]
        SetGridError("filter","http_"+status)
        check_value("Known server failure has bounded diagnostic "+status,"Catálogo: El servicio devolvió un error HTTP "+status+". Vuelve a intentarlo más tarde.",m.errorDetail)
    end for
    SetGridError("filter","context_changed")
    check_value("Retired context distinguishes the obsolete view","Catálogo: La solicitud ya no corresponde a esta vista. Vuelve a intentarlo.",m.errorDetail)
    for each detail in ["http_509","http_599","http_5000","HTTP_500","http_503 https://fixture.invalid/?token=SECRET","context_changed SECRET","https://fixture.invalid/?token=SECRET","unrecognized"]
        SetGridError("filter",detail)
        check_value("Unknown input never appears in user detail","Catálogo: No se pudo cargar. Vuelve a intentarlo.",m.errorDetail)
    end for
    SetGridError("filter","timeout_20s")
    check_value("Existing timeout keeps its established classification","Catálogo: El servicio no respondió. Revisa tu conexión y vuelve a intentarlo.",m.errorDetail)
    SetGridError("filter","http_403")
    check_value("Existing access failure remains distinct","Catálogo: El servicio no permitió el acceso. Verifica tu sesión.",m.errorDetail)
    if IncludeMalformedDetail()
        for each detail in [invalid,500,{},["http_503"]]
            SetGridError("filter",detail)
            check_value("Malformed input is not converted to exposed text","Catálogo: No se pudo cargar. Vuelve a intentarlo.",m.errorDetail)
        end for
    end if
    check_value("Diagnostic preserves error context and one render per call",true,m.gridState="error" and m.gridErrorScope="filter" and m.renders=22+Tern(IncludeMalformedDetail(),4,0))
    print "FAILURES=";m.failures
end sub
function Tern(flag as Boolean,yes as Dynamic,no as Dynamic) as Dynamic
    if flag then return yes
    return no
end function
