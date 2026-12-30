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
end sub
sub RenderVodPlayableDetail(group as Object)
end sub
sub RenderVodErrorPanel(group as Object)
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
    for each detailMode in ["movie", "series"]
        m.vodDetailMode = detailMode
        m.vodDetailLoading = true
        RenderVodDetail()
        check_value("Pending detail starts a visible indicator: " + detailMode, 1, ActiveIndicators())
    end for
    CheckDetailLoadingGeometry()
    m.vodDetailLoading = false
    RenderVodDetail()
    check_value("Resolved detail removes the pending indicator", 0, ActiveIndicators())
    m.vodErrorActive = true
    m.vodDetailLoading = true
    RenderVodDetail()
    check_value("Playback error presentation does not show a detail spinner", 0, ActiveIndicators())
    m.vodErrorActive = false
    m.vodDetailLoading = false
    m.player = {visible:true}
    m.vodDetailOverlay.visible = false
    RenderVodDetail()
    check_value("Late detail updates cannot reveal the overlay during playback", false, m.vodDetailOverlay.visible)
    m.player.visible = false
    RenderVodDetail()
    check_value("Leaving playback can still reveal the updated detail", true, m.vodDetailOverlay.visible)
    print "FAILURES="; m.failures
end sub

sub CheckDetailLoadingGeometry()
    indicator = invalid : label = invalid
    for each child in m.vodDetailOverlay.children
        if child.kind = "LoadingIndicator" then indicator = child
        if child.kind = "Label" then label = child
    end for
    bounded = false : aligned = false : separated = false
    if indicator <> invalid and label <> invalid
        if indicator.spinnerSize <> invalid and indicator.centerWidth <> invalid and indicator.centerHeight <> invalid
            bounded = indicator.spinnerSize = 48 and indicator.centerWidth = 48 and indicator.centerHeight = 48
            separated = label.translation[0] >= indicator.translation[0] + indicator.centerWidth + 24
        end if
        aligned = label.translation[1] = indicator.translation[1] and label.height = 48 and label.vertAlign = "center"
    end if
    check_value("Detail loading has an explicit spinner box",true,bounded)
    check_value("Detail loading text aligns with the spinner box",true,aligned)
    check_value("Detail loading text stays outside the spinner box",true,separated)
end sub
sub RetireVodDetailPoster()
end sub
