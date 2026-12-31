sub init()
    m.busySpinner = m.top.FindNode("busySpinner")
    if m.busySpinner <> invalid
        poster = m.busySpinner.poster
        if poster <> invalid then poster.ObserveField("loadStatus", "OnSpinnerArtworkReady")
    end if
    OnSpinnerSizeChanged()
end sub

sub OnSpinnerSizeChanged()
    ' Sólo se fija el tamaño si el consumidor declara una caja explícita.
    if m.busySpinner = invalid then return
    size = m.top.spinnerSize
    poster = m.busySpinner.poster
    if poster = invalid then return
    if size = invalid or size <= 0
        if m.spinnerCentered = true
            m.busySpinner.translation = [0, 0]
            m.spinnerCentered = false
        end if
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
    ' Centrar el nodo interno, no alterar el origen del consumidor ni su foco.
    width = m.top.centerWidth
    height = m.top.centerHeight
    if width <> invalid and height <> invalid and width > 0 and height > 0
        if size > width then size = width
        if size > height then size = height
        m.busySpinner.translation = [(width - size) / 2, (height - size) / 2]
        m.spinnerCentered = true
    else if m.spinnerCentered = true
        m.busySpinner.translation = [0, 0]
        m.spinnerCentered = false
    end if
    poster.width = size
    poster.height = size
end sub

sub OnSpinnerArtworkReady()
    ' Conservar las dimensiones declaradas si el arte nativo termina después.
    if m.busySpinner = invalid then return
    poster = m.busySpinner.poster
    if poster = invalid or poster.loadStatus <> "ready" then return
    if m.top.spinnerSize = invalid or m.top.spinnerSize <= 0 then return
    OnSpinnerSizeChanged()
end sub
