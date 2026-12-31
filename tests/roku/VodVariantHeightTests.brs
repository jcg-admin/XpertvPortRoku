function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub Main()
    m.failures = 0
    hevc = "H.265/HEVC"
    candidates = [{codec:hevc, height:2160}, {codec:hevc, height:1080}, {codec:"H.264/AVC", height:1080}]
    hardware = {hevc:true, hevcMain1080:true, hevcMain10At1080:true, hevcMain4k:false, hevcMain10:false, avc:true}
    check_value("Rejected UHD probes preserve confirmed HEVC 1080p", 1, FindNextDirectVodVariant(candidates, -1, hardware))
    check_value("Express hardware limit applies without decoder answer", 1, FindNextDirectVodVariant(candidates, -1, {model:"3930X"}))
    check_value("Express hardware limit overrides contradictory 4K answers", 1, FindNextDirectVodVariant(candidates, -1, {modelNumber:"3930RW", hevc:true, hevcMain4k:true, hevcMain10:true}))
    check_value("Express EU hardware limit is exact", 1, FindNextDirectVodVariant(candidates, -1, {model:"3930EU"}))
    hardware.hevcMain10 = true
    check_value("Disagreeing profiles keep unknown candidates eligible", 0, FindNextDirectVodVariant([candidates[0]], -1, hardware))
    check_value("HDMI output alone is not decoder evidence", 0, FindNextDirectVodVariant(candidates, -1, {videoMode:"1080p"}))
    check_value("A different Express model does not inherit the limit", 0, FindNextDirectVodVariant(candidates, -1, {model:"3940X"}))
    check_value("Family rejection applies without a dimension answer", 2, FindNextDirectVodVariant(candidates, -1, {hevc:false, avc:true}))
    check_value("Missing height keeps family fallback", 0, FindNextDirectVodVariant([{codec:hevc}], -1, {hevc:true}))
    check_value("Unknown hardware keeps the first candidate", 0, FindNextDirectVodVariant(candidates, -1, invalid))
    if CheckAvcHeight()
        mixed = [{codec:hevc, height:2160}, {codec:"H.264/AVC", height:2160}, {codec:"H.264/AVC", height:1080}]
        express = {model:"3930X", hevc:true, avc:true}
        check_value("Known AVC and HEVC above the Express limit are skipped", 2, FindNextDirectVodVariant(mixed, -1, express))
        check_value("Unknown rendition metadata remains eligible", 0, FindNextDirectVodVariant([{codec:"", height:2160}], -1, express))
        check_value("An unrelated model retains its reported AVC capability", 1, FindNextDirectVodVariant([mixed[0],mixed[1]], 0, {model:"3940X", avc:true}))
        if CheckNativeOrder() then check_value("On unrelated model confirmed AVC HD precedes unknown UHD",2,FindNextDirectVodVariant(mixed,0,{model:"3940X",avc:true}))
        if CheckGilbertHeight()
            check_value("Gilbert excludes UHD candidates and keeps delivered AVC HD", 2, FindNextDirectVodVariant(mixed, -1, {modelNumber:"3900RW", hevc:true, avc:true, hevcMain4k:true, hevcMain10:true}))
            check_value("3900X excludes HEVC 4K without decoder evidence", false, Hardware_VariantSupported({model:"3900X"}, hevc, 2160))
            check_value("Gilbert does not infer HEVC HD support from the resolution limit", invalid, Hardware_VariantSupported({model:"3900RW"}, hevc, 1080))
            check_value("Gilbert keeps explicit absence of HEVC HD support", false, Hardware_VariantSupported({model:"3900RW", hevc:false}, hevc, 1080))
        end if
    end if
    if CheckOtherCodecHeight()
        express = {model:"3900X", mpeg2:true, av1:true}
        check_value("Explicit MPEG2 capability cannot bypass Express resolution ceiling", false, Hardware_VariantSupported(express, "MPEG-2", 2160))
        check_value("Explicit AV1 capability cannot bypass Express resolution ceiling", false, Hardware_VariantSupported(express, "AV1", 2160))
        check_value("Declared VP9 UHD is excluded by known hardware ceiling", false, Hardware_VariantSupported(express, "VP9", 2160))
        check_value("Unknown codec metadata stays eligible for evidence collection", invalid, Hardware_VariantSupported(express, "", 2160))
        check_value("Other device keeps its reported AV1 capability", true, Hardware_VariantSupported({model:"3940X", av1:true}, "AV1", 2160))
        check_value("Express MPEG2 HD retains explicit codec answer", true, Hardware_VariantSupported(express, "MPEG-2", 1080))
        mixed = [{codec:"MPEG-2", height:2160}, {codec:"AV1", height:2160}, {codec:"H.264/AVC", height:1080}]
        check_value("Fallback skips every declared UHD codec on Express", 2, FindNextDirectVodVariant(mixed, -1, express))
        if CheckNativeOrder()
            mixed = [{codec:"AV1"},{codec:"H.264/AVC"},{codec:""},{codec:"H.264/AVC"}]
            check_value("Confirmed native beats an earlier unknown",1,FindNextDirectVodVariant(mixed,-1,{avc:true}))
            check_value("Recovery still prefers remaining confirmed options",3,FindNextDirectVodVariant(mixed,1,{avc:true}))
            check_value("Confirmed alternatives preserve their original order",1,FindNextDirectVodVariant(mixed,-1,{av1:false,avc:true}))
            check_value("When none are confirmed the first unknown stays eligible",2,FindNextDirectVodVariant(mixed,1,{avc:false}))
            check_value("Unknown alternatives preserve their original order",0,FindNextDirectVodVariant(mixed,-1,{}))
            check_value("No earlier variant is revisited", -1,FindNextDirectVodVariant(mixed,3,{}))
            check_value("A confirmed HD source precedes disagreeing UHD profiles",1,FindNextDirectVodVariant(candidates,-1,hardware))
            check_value("Confirmed AVC HD precedes unknown AVC UHD",1,FindNextDirectVodVariant([{codec:"H.264/AVC",height:2160},{codec:"H.264/AVC",height:1080}],-1,{avc:true}))
            check_value("After the ordered confirmed alternatives unknown stays available",2,FindNextDirectVodVariant([{codec:"H.264/AVC"},{codec:"H.264/AVC"},{codec:""}],1,{avc:true}))
        end if
    end if
end sub
