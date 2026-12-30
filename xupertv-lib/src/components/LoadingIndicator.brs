sub init()
    m.busySpinner = m.top.FindNode("busySpinner")
    OnSpinnerSizeChanged()
end sub

sub OnSpinnerSizeChanged()
    ' Sólo se fija el tamaño si el consumidor declara una caja explícita.
    if m.busySpinner = invalid then return
    size = m.top.spinnerSize
    poster = m.busySpinner.poster
    if poster = invalid then return
    if size = invalid or size <= 0
        if m.spinnerSizeOverridden = true
            poster.width = m.nativePosterWidth
            poster.height = m.nativePosterHeight
            m.spinnerSizeOverridden = false
        end if
        return
    end if
    if m.spinnerSizeOverridden <> true
        m.nativePosterWidth = poster.width
        m.nativePosterHeight = poster.height
        m.spinnerSizeOverridden = true
    end if
    poster.width = size
    poster.height = size
end sub
