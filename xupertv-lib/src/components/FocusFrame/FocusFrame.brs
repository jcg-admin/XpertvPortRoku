sub init()
    m.frameTop = m.top.FindNode("frameTop")
    m.frameBottom = m.top.FindNode("frameBottom")
    m.frameLeft = m.top.FindNode("frameLeft")
    m.frameRight = m.top.FindNode("frameRight")
    for each edge in [m.frameTop, m.frameBottom, m.frameLeft, m.frameRight]
        edge.color = ThemeFocusColor()
    end for
    UpdateFocusFrame()
end sub

sub UpdateFocusFrame()
    if m.frameTop = invalid then return
    width = m.top.frameWidth
    height = m.top.frameHeight
    valid = width >= 8 and height >= 8
    for each edge in [m.frameTop, m.frameBottom, m.frameLeft, m.frameRight]
        edge.visible = valid
    end for
    if not valid then return
    thickness = 4
    m.frameTop.width = width
    m.frameTop.height = thickness
    m.frameBottom.width = width
    m.frameBottom.height = thickness
    m.frameBottom.translation = [0, height - thickness]
    m.frameLeft.width = thickness
    m.frameLeft.height = height - 2 * thickness
    m.frameLeft.translation = [0, thickness]
    m.frameRight.width = thickness
    m.frameRight.height = height - 2 * thickness
    m.frameRight.translation = [width - thickness, thickness]
end sub
