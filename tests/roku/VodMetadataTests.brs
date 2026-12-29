sub Main()
    m.failures = 0
    keys = ["preferred", "alias"]
    check_value("Primary field wins alias and secondary source", "primary", VodTextValue({preferred:"primary",alias:"ignored"}, {preferred:"secondary"}, keys))
    check_value("Primary alias wins secondary preferred field", "primary-alias", VodTextValue({alias:"primary-alias"}, {preferred:"secondary"}, keys))
    check_value("Missing fields fall back to secondary", "secondary", VodTextValue({preferred:""}, {preferred:"secondary"}, keys))
    check_value("Scalar numeric input stays text-compatible", "0", VodTextValue({preferred:0}, invalid, keys))
    check_value("Array keeps order and omits empty parts", "one · two", VodTextValue({preferred:["one", "", "two"]}, invalid, keys))
    check_value("Explicit empty array retains precedence", "", VodTextValue({preferred:[]}, {preferred:"ignored"}, keys))
    raw = VodRawValue({preferred:[1, 2]}, invalid, keys)
    check_value("Raw projection preserves original array values", 2, raw[1])
    check_value("Missing sources resolve to an empty display string", "", VodTextValue(invalid, invalid, keys))
    if CheckCodecBadges() then VerifyCodecBadgeClaims()
    print "FAILURES="; m.failures
end sub

function Hardware_CodecFromMetadata(value as Dynamic) as String
    if value = invalid then return ""
    return SafeStr(value.codec)
end function
function VodCodecForItem(item as Object) as String
    return SafeStr(item.codec)
end function
function VodAudioForItem(item as Object, data as Dynamic) as String
    return SafeStr(item.audio)
end function
function AddVodTag(root as Object, label as String, x as Integer, y as Integer, background = "" as String, color = "" as String) as Integer
    if label <> "" then m.tagText.Push(label)
    return x + 1
end function
sub VerifyCodecBadgeClaims()
    m.top = {hardwareInfo: {avc:true, hevc:false}}
    m.vodDetailMode = "movie"
    m.tagText = []
    item = {codec:"H.264/AVC", audio:"AAC", duration:"01:52:00", year:"2024", genres:["Drama", "Comedia"]}
    AddVodTechnicalTags({}, item, invalid, 0, 0)
    check_value("Detail does not repeat duration from technical badges", "2024  ·  Drama · Comedia", VodSecondaryLine(item, invalid))
    check_value("An AVC declaration does not promise that playback works", "H.264/AVC · Códec indicado", m.tagText[0])
    check_value("Audio and duration stay visible as details", "AAC:01:52:00", m.tagText[1] + ":" + m.tagText[2])
    m.tagText = []
    AddVodTechnicalTags({}, {codec:"H.265/HEVC"}, invalid, 0, 0)
    check_value("Explicit hardware rejection refers to the device, not a Roku product family", "H.265/HEVC · No admitido en este Roku", m.tagText[0])
    m.top.hardwareInfo = invalid
    m.tagText = []
    AddVodTechnicalTags({}, {codec:"H.265/HEVC"}, invalid, 0, 0)
    check_value("Unknown hardware leaves the declared codec unverified", "H.265/HEVC · Códec indicado", m.tagText[0])
    m.tagText = []
    AddVodTechnicalTags({}, {}, invalid, 0, 0)
    check_value("The empty codec retains the pending indicator", "Verificando códec...", m.tagText[0])
end sub
