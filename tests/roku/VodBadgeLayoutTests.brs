function FakeCreate(kind as String) as Object
    child = {kind:kind}
    m.children.Push(child)
    return child
end function
function ThemeFont(size as Integer, bold as Boolean) as Object
    return {size:size, bold:bold}
end function
sub Main()
    m.failures = 0
    root = {children:[],CreateChild:FakeCreate}
    check_value("Empty badge neither draws nor advances", true, AddVodTag(root, "", 10, 20) = 10 and root.children.Count() = 0)
    nextX = AddVodTag(root, "HD", 10, 20)
    border = root.children[0]
    fill = root.children[1]
    label = root.children[2]
    check_value("Badge layers use original SceneGraph node types", "Poster:Poster:Label", border.kind + ":" + fill.kind + ":" + label.kind)
    check_value("Short badge keeps its minimum width and spacing", 114, nextX)
    check_value("Badge origin and border offset stay aligned", true, border.translation[0] = 9 and border.translation[1] = 19 and fill.translation[0] = 10 and label.translation[1] = 20)
    check_value("Default badge palette remains unchanged", true, fill.blendColor = "0x1A2033E8" and label.color = "0xE8EAF0FF")
    check_value("Default badge text remains centered and bold", true, label.text = "HD" and label.horizAlign = "center" and label.vertAlign = "center" and label.font.bold)
    nextX = AddVodTag(root, "abcdefghijklmnopqrst", 32, 44, "0x111111FF", "0x222222FF")
    check_value("Long badge widens with actual text measurement", 281, nextX)
    check_value("Custom colors affect only their original layers", true, root.children[3].blendColor = "0xFFFFFF2E" and root.children[4].blendColor = "0x111111FF" and root.children[5].color = "0x222222FF")
    print "FAILURES="; m.failures
end sub
