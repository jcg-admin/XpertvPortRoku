function AddVodTag(root as Object, text as String, x as Integer, y as Integer, bgColor = "0x1A2033E8" as String, txtColor = "0xE8EAF0FF" as String, maxWidth = 0 as Integer) as Integer
    if text = "" then return x
    width = TextW(text, 15) + 36
    if width < 92 then width = 92
    clipped = maxWidth > 0 and width > maxWidth
    if clipped then width = maxWidth
    border = root.CreateChild("Poster")
    border.uri = "pkg:/images/ui/badge_pill.9.png"
    border.translation = [x - 1, y - 1] : border.width = width + 2 : border.height = 40 : border.blendColor = "0xFFFFFF2E"
    bg = root.CreateChild("Poster")
    bg.uri = "pkg:/images/ui/badge_pill.9.png"
    bg.translation = [x, y] : bg.width = width : bg.height = 38 : bg.blendColor = bgColor
    label = root.CreateChild("Label")
    label.translation = [x, y] : label.width = width : label.height = 38
    label.text = text : label.font = ThemeFont(15, true) : label.color = txtColor
    label.horizAlign = "center" : label.vertAlign = "center"
    if clipped then label.ellipsisText = "..."
    return x + width + 12
end function
