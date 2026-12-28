function CurrentSubtitleOsd() as Object
    return m.node
end function

function IsFixtureOsd(other as Object) as Boolean
    return m.id = other.id
end function

sub Main()
    m.failures = 0
    m.osd = {id:1, visible:false, IsSameNode:IsFixtureOsd}
    m.subGroup = {translation:[0, 0], visible:true}
    if HasCaptionLayout() then OnVodOsdVisibilityChanged({node:m.osd, GetRoSGNode:CurrentSubtitleOsd})
    check_value("Captions stay at their original position without VOD controls", 0, m.subGroup.translation[1])
    m.osd.visible = true
    if HasCaptionLayout() then OnVodOsdVisibilityChanged({node:m.osd, GetRoSGNode:CurrentSubtitleOsd})
    check_value("Visible VOD controls leave caption text above the cover area", true, m.subGroup.translation[1] + 968 <= 656)
    check_value("Raising captions does not hide the SRT overlay", true, m.subGroup.visible)
    if HasCaptionLayout() then OnVodOsdVisibilityChanged({node:{id:2, IsSameNode:IsFixtureOsd}, GetRoSGNode:CurrentSubtitleOsd})
    check_value("An unrelated node cannot change the caption position", true, m.subGroup.translation[1] + 968 <= 656)
    m.osd.visible = false
    if HasCaptionLayout() then OnVodOsdVisibilityChanged({node:m.osd, GetRoSGNode:CurrentSubtitleOsd})
    check_value("Hiding the controls returns captions to the bottom", 0, m.subGroup.translation[1])
    print "FAILURES="; m.failures
end sub
