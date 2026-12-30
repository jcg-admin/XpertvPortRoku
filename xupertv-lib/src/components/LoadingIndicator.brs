sub init()
    m.busySpinner = m.top.FindNode("busySpinner")
    OnSpinnerSizeChanged()
end sub

sub OnSpinnerSizeChanged()
    ' Sólo se fija el tamaño si el consumidor declara una caja explícita.
    if m.busySpinner = invalid then return
    size = m.top.spinnerSize
    if size = invalid or size <= 0 then return
    poster = m.busySpinner.poster
    if poster = invalid then return
    poster.width = size
    poster.height = size
end sub
