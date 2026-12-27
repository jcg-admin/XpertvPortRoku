function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    m.osdMode = "vod"
    m.vodVariants = [{audioInfo:"  en | ; es-mx / es-es "}]
    m.vodVariantIdx = 0
    tokens = VodVariantAudioTokens()
    check_value("Variant audio normalizes delimiters and strips empty entries", "en:es-mx:es-es", tokens[0] + ":" + tokens[1] + ":" + tokens[2])
    check_value("Latin Spanish outranks English and Castilian", 0, VodAudioPenalty("en|es-MX;es-es"))
    check_value("Castilian and generic Spanish keep their relative priorities", "200:50", AudioTokenPenalty("es-es").ToStr() + ":" + AudioTokenPenalty("spa").ToStr())
    check_value("Empty metadata preserves its neutral variant score", 0, VodAudioPenalty(""))
    check_value("An empty delimited token retains its historical penalty", 1000, VodAudioPenalty("por;"))
    m.osdMode = "live"
    check_value("Live does not reuse VOD variant audio metadata", 0, VodVariantAudioTokens().Count())
    print "FAILURES="; m.failures.ToStr()
end sub
