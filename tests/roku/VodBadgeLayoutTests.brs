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
    if IncludeBoundedBadges() and not IncludeCurrentBoundedBadges() then CheckBoundedBadges()
    if IncludeCurrentBoundedBadges() then CheckCurrentBoundedBadges()
    print "FAILURES="; m.failures
end sub

function Hardware_CodecFromMetadata(data as Dynamic) as String
    return "H.265/HEVC"
end function
function VodCodecForItem(item as Object) as String
    return ""
end function
function Hardware_CodecSupported(hardware as Dynamic, codec as String) as Boolean
    return false
end function
function VodAudioForItem(item as Object, data as Dynamic) as String
    if item.audioText <> invalid then return item.audioText
    return item.longText
end function
function VodTextValue(data as Dynamic, item as Object, aliases as Object) as String
    if aliases[0] = "resolution" and item.resolutionText <> invalid then return item.resolutionText
    if aliases[0] = "duration" and item.durationText <> invalid then return item.durationText
    return item.longText
end function
sub CheckBoundedBadges()
    for each mode in ["movie","series"]
        root = {children:[],CreateChild:FakeCreate}
        m.top = {hardwareInfo:{}}
        m.vodDetailMode = mode
        startX = 560
        if mode = "series" then startX = 410
        longText = String(180, "W")
        AddVodTechnicalTags(root, {longText:longText}, {}, startX, 420)
        check_value("All technical badges remain represented: " + mode, 12, root.children.Count())
        contained = true
        previousRight = startX - 2
        for i = 0 to root.children.Count() - 1 step 3
            border = root.children[i]
            if border.translation[0] < previousRight or border.translation[0] + border.width > 1750 then contained = false
            previousRight = border.translation[0] + border.width
        end for
        check_value("Technical badges stay disjoint and inside detail card: " + mode, true, contained)
        check_value("Clipped metadata has explicit ellipsis and retains label text: " + mode, true, root.children[5].ellipsisText = "..." and root.children[5].text = longText)
    end for
end sub

sub CheckCurrentBoundedBadges()
    resolution = String(180, "R")
    audio = String(180, "A")
    duration = String(180, "D")
    for each mode in ["movie","episode","series"]
        root = {children:[],CreateChild:FakeCreate}
        m.top = {hardwareInfo:{}}
        m.vodDetailMode = mode
        startX = 560 : tagY = 552
        if mode = "series" then startX = 410 : tagY = 420
        if mode = "movie" then startX = 104 : tagY = 640
        AddVodTechnicalTags(root, {resolutionText:resolution,audioText:audio,durationText:duration}, {}, startX, tagY)
        expected = ["H.265/HEVC · No admitido en este Roku",resolution,audio]
        if mode <> "movie" then expected.Push(duration)
        check_value("Technical node count reflects permitted badge set: " + mode, 3*expected.Count(), root.children.Count())
        actual = []
        contained = true
        previousRight = startX - 2
        for i = 0 to root.children.Count() - 1 step 3
            border = root.children[i]
            label = root.children[i+2]
            actual.Push(label.text)
            if border.translation[0] < previousRight or border.translation[0] + border.width > 1750 then contained = false
            previousRight = border.translation[0] + border.width
        end for
        check_value("Each permitted technical label is present exactly once: " + mode, FormatJson(expected), FormatJson(actual))
        check_value("Technical badges stay disjoint and inside detail card: " + mode, true, contained)
        clipped = true
        for i = 1 to expected.Count()-1
            label = root.children[3*i+2]
            if label.ellipsisText <> "..." or label.text <> expected[i] then clipped = false
        end for
        check_value("Long labels retain text and explicit ellipsis: " + mode, true, clipped)
    end for
end sub
