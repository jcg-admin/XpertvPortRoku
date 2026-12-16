' brs necesita un nodo anfitrión para registrar y retirar observadores.
' Sólo se reemplaza la inicialización de la vista y del hardware.
sub run_player_cases()
    _brs_.runInScope([
        "pkg:/check_value.brs"
        "pkg:/player_events.brs"
        "pkg:/active_cases.brs"
    ])
end sub

sub Main()
    _brs_.mockComponentPartial("VideoPlayer", {init: run_player_cases})
    player = CreateObject("roSGNode", "VideoPlayer")
    _brs_.resetMocks()
    if player = invalid then print "FAIL VideoPlayer creation"
end sub
