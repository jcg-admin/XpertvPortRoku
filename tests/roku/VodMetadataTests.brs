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
    if CheckGenreLabels() then VerifyGenreLabels()
    if CheckMalformedGenre() then VerifyMalformedGenre()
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
function AddVodTag(root as Object, label as String, x as Integer, y as Integer, background = "" as String, color = "" as String, maxWidth = 0 as Integer) as Integer
    if label <> "" then m.tagText.Push(label)
    return x + 1
end function
sub VerifyCodecBadgeClaims()
    m.top = {hardwareInfo: {avc:true, hevc:false}}
    m.vodDetailMode = "movie"
    m.tagText = []
    item = {codec:"H.264/AVC", audio:"AAC", duration:"01:52:00", year:"2024", genres:["Drama", "Comedia"]}
    AddVodTechnicalTags({}, item, invalid, 0, 0)
    check_value("Secondary metadata preserves year and genres without duplicate duration", "2024  ·  Drama · Comedia", VodSecondaryLine(item, invalid))
    check_value("An AVC declaration does not promise that playback works", "H.264/AVC · Códec indicado", m.tagText[0])
    check_value("Audio remains technical while explicit movie duration is projected separately", true, FormatJson(m.tagText)=FormatJson(["H.264/AVC · Códec indicado","AAC"]) and VodExplicitDurationLabel(invalid,item)="01:52:00")
    check_value("Opaque numeric movie duration is omitted", "", VodExplicitDurationLabel({duration:112},invalid))
    check_value("Opaque string movie duration is omitted", "", VodExplicitDurationLabel({duration:"112"},invalid))
    check_value("Out of range movie duration is omitted", "", VodExplicitDurationLabel({duration:"01:60:00"},invalid))
    check_value("Malformed and zero durations are omitted", "", VodExplicitDurationLabel({duration:"xx:52:00"},{duration:"00:00"}))
    check_value("Explicit minute and second fallback remains available", "52:03", VodExplicitDurationLabel({duration:"112"},{duration:"52:03"}))
    m.tagText = []
    m.vodDetailMode = "episode"
    AddVodTechnicalTags({}, item, invalid, 0, 0)
    episode = FormatJson(m.tagText)
    m.tagText = []
    m.vodDetailMode = "series"
    AddVodTechnicalTags({}, item, invalid, 0, 0)
    check_value("Episode and series preserve their existing technical duration label", true, episode=FormatJson(["H.264/AVC · Códec indicado","AAC","01:52:00"]) and FormatJson(m.tagText)=episode)
    m.vodDetailMode = "movie"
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

sub VerifyGenreLabels()
    check_value("Known scalar genre is localized in detail", "2024  ·  Acción", VodSecondaryLine({year:"2024",genre:"Action"}, invalid))
    check_value("Comma-separated genre labels are localized and ordered", "Acción · Comedia · Unknown", VodSecondaryLine({}, {tags:"Action, Comedy, Unknown"}))
    check_value("Genre array maps full aliases without translating unknown labels", "Drama · Ciencia ficción · Suspenso · Actionhouse", VodSecondaryLine({}, {genres:["Drama","SCI-FI","Thriller","Actionhouse"]}))
    check_value("Unrecognized compound genre string stays unchanged", "Action/Drama", VodSecondaryLine({}, {genre:"Action/Drama"}))
    row = {contentId:"fixture-id",tags:"Comedy,Animation",year:"2025"}
    before = FormatJson(row)
    projected = VodSecondaryLine(row, invalid)
    check_value("Genre projection never mutates catalog identity or filter tags", before, FormatJson(row))
    check_value("Existing Mexican-Spanish and known English labels coexist", "2025  ·  Comedia · Animación", projected)
end sub

sub VerifyMalformedGenre()
    check_value("Malformed genre object cannot erase a usable catalog fallback", "Acción", VodSecondaryLine({genre:"Action"}, {genre:{unknown:true}}))
    check_value("Malformed nested rows are ignored without inventing labels", "Comedia · Unmapped", VodSecondaryLine({}, {genres:[{}, "Comedy", [], "Unmapped"]}))
    check_value("Explicit empty list retains priority over a lower-priority alias", "", VodSecondaryLine({genre:"ignored"}, {genres:[]}))
    check_value("Nonempty malformed-only array must not mask usable catalog genre", "Acción", VodSecondaryLine({genre:"Action"}, {genres:[{}, [], invalid]}))
end sub
