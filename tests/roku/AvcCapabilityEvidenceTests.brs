sub Main()
    m.failures = 0
    avc = "H.264/AVC"
    check_value("AVC family alone cannot confirm UHD", invalid, Hardware_VariantSupported({avc:true}, avc, 2160))
    check_value("HD output cannot confirm an AVC UHD stream", invalid, Hardware_VariantSupported({avc:true,videoMode:"2160p"}, avc, 2160))
    check_value("Explicit AVC family rejection remains a rejection", false, Hardware_VariantSupported({avc:false}, avc, 2160))
    check_value("Known Express model still rejects AVC UHD", false, Hardware_VariantSupported({model:"3900X",avc:true}, avc, 2160))
    check_value("A rejected AVC High 1080 probe does not confirm every 1080 stream", invalid, Hardware_VariantSupported({avc:true,avc1080:false}, avc, 1080))
    check_value("A rejected AVC High 720 probe does not confirm every 720 stream", invalid, Hardware_VariantSupported({avc:true,avc720:false}, avc, 720))
    check_value("Contradictory HD acceptance cannot become a definitive rejection", invalid, Hardware_VariantSupported({avc:false,avc1080:true}, avc, 1080))
    check_value("Explicit rejected family and HD probe preserve rejection", false, Hardware_VariantSupported({avc:false,avc1080:false}, avc, 1080))
    check_value("Positive AVC family and probe preserve HD eligibility", true, Hardware_VariantSupported({avc:true,avc1080:true}, avc, 1080))
    variants = [{codec:avc,height:2160},{codec:avc,height:1080}]
    check_value("Unconfirmed UHD remains eligible for a real native attempt", 0, FindNextDirectVodVariant([variants[0]],-1,{avc:true}))
    check_value("Verified model ceiling falls back to delivered HD", 1, FindNextDirectVodVariant(variants,-1,{model:"3900X",avc:true}))
    print "FAILURES=";m.failures
end sub
