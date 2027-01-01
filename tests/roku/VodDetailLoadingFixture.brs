function CreateVisual(kind as String) as Object
    child = {kind:kind}
    m.children.Push(child)
    return child
end function
function VisualChildren(count as Integer, start as Integer) as Object
    return m.children
end function
sub RemoveVisuals(children as Object)
    m.children = []
end sub
function THEME_BG() as String
    return "0x000000FF"
end function
function THEME_TEXT() as String
    return "0xFFFFFFFF"
end function
function ThemeFont(size as Integer, bold as Boolean) as String
    return "fixture-font"
end function
sub RenderVodSeriesDetail(group as Object)
    m.seriesRenders++
end sub
sub RenderVodPlayableDetail(group as Object)
    m.movieRenders++
end sub
sub RenderVodErrorPanel(group as Object)
    m.errorRenders++
end sub
sub FixtureFocus(value as Boolean)
    m.focusCalls++
end sub
sub RetireEpisodePosterArtwork()
end sub
sub RenderRail()
end sub
sub RenderVodMiniBackdrop(group as Object, rect as Object)
end sub
function ActiveIndicators() as Integer
    count = 0
    for each child in m.vodDetailOverlay.children
        if child.kind = "LoadingIndicator" and child.control = "start" then count += 1
    end for
    return count
end function
sub Main()
    m.failures = 0
    m.vodDetailOverlay = {children:[], CreateChild:CreateVisual, GetChildren:VisualChildren, RemoveChildren:RemoveVisuals}
    m.vodErrorActive = false
    m.focusCalls = 0 : m.movieRenders = 0 : m.seriesRenders = 0 : m.errorRenders = 0
    m.top = {SetFocus:FixtureFocus}
    m.rail = {visible:false}
    m.vodDetailRailFocused = true
    m.vodDetailRegion = "play"
    for each detailMode in ["movie", "series"]
        m.vodDetailMode = detailMode
        m.vodDetailLoading = true
        RenderVodDetail()
        check_value("Pending detail starts a visible indicator: " + detailMode, 1, ActiveIndicators())
        CheckDetailLoadingGeometry(detailMode)
    end for
    check_value("Loading dispatches both detail renderers without stealing focus",true,m.movieRenders=1 and m.seriesRenders=1 and m.focusCalls=0 and m.vodDetailRegion="play" and m.vodDetailRailFocused=true and m.rail.visible=true)
    m.vodDetailLoading = false
    RenderVodDetail()
    check_value("Resolved detail removes the pending indicator", 0, ActiveIndicators())
    m.vodErrorActive = true
    m.vodDetailLoading = true
    RenderVodDetail()
    check_value("Playback error presentation does not show a detail spinner", 0, ActiveIndicators())
    check_value("Playback error preserves the error renderer",1,m.errorRenders)
    m.vodErrorActive = false
    m.vodDetailLoading = false
    m.player = {visible:true}
    m.vodDetailOverlay.visible = false
    RenderVodDetail()
    check_value("Late detail updates cannot reveal the overlay during playback", false, m.vodDetailOverlay.visible)
    m.player.visible = false
    RenderVodDetail()
    check_value("Leaving playback can still reveal the updated detail", true, m.vodDetailOverlay.visible)
    m.vodDetailMode = ""
    RenderVodDetail()
    check_value("Closed detail retires loading geometry and rail",true,not m.vodDetailOverlay.visible and not m.rail.visible and ActiveIndicators()=0)
    print "FAILURES="; m.failures
end sub

sub CheckDetailLoadingGeometry(detailMode as String)
    indicator = invalid : label = invalid : labels = 0
    for each child in m.vodDetailOverlay.children
        if child.kind = "LoadingIndicator" then indicator = child
        if child.kind = "Label"
            label = child
            labels++
        end if
    end for
    ' La caja anterior de 48x48 con texto lateral no es la interfaz
    ' aprobada. La banda de ficha usa un spinner de 48 centrado y
    ' texto inferior, dentro del lienzo lógico de 1920x1080.
    band = false : textCentered = false : separated = false
    internalCentered = false : scaledBounds = false
    if indicator <> invalid and label <> invalid
        band = indicator.translation[0]=160 and indicator.translation[1]=710 and indicator.spinnerSize=48 and indicator.centerWidth=1600 and indicator.centerHeight=48
        textCentered = labels=1 and label.translation[0]=160 and label.translation[1]=762 and label.width=1600 and label.height=44 and label.horizAlign="center" and label.vertAlign="center" and label.text="Cargando información..."
        separated = label.translation[1] >= indicator.translation[1]+indicator.centerHeight+4 and label.translation[1]+label.height <= 820
        ' Ejecutar la función real que coloca BusySpinner dentro de la banda.
        home = m.top
        m.top = indicator
        m.busySpinner = {poster:{width:64,height:64},translation:[0,0]}
        OnSpinnerSizeChanged()
        internalCentered = m.busySpinner.poster.width=48 and m.busySpinner.poster.height=48 and indicator.translation[0]+m.busySpinner.translation[0]+24=960 and m.busySpinner.translation[1]=0
        m.top = home
        m.busySpinner = invalid
        overlay = m.vodDetailOverlay
        scaledBounds = overlay.translation[0]=300 and overlay.translation[1]=84 and overlay.scale[0]=0.84375 and overlay.scale[1]=0.84375 and indicator.translation[0]>=0 and label.translation[0]>=0 and indicator.translation[0]+indicator.centerWidth<=1920 and label.translation[0]+label.width<=1920 and overlay.translation[1]+(label.translation[1]+label.height)*overlay.scale[1]<=1080 and overlay.translation[0]+(label.translation[0]+label.width)*overlay.scale[0]<=1920
    end if
    check_value("Centered loading band: "+detailMode,true,band)
    check_value("Centered loading text below band: "+detailMode,true,textCentered)
    check_value("Loading band and label do not overlap or enter movie actions: "+detailMode,true,separated)
    check_value("Actual BusySpinner layout centers the 48-pixel artwork: "+detailMode,true,internalCentered)
    check_value("Loading remains inside the scaled content canvas: "+detailMode,true,scaledBounds)
end sub
sub RetireVodDetailPoster()
end sub
