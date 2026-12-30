function AudioLanguagePreference() as String
    ' El helper real valida el dominio persistido; el doble no usa registro.
    return m.preference
end function
sub StopVodDurTask()
end sub
sub StartVodDurTask(url as String, headers as Dynamic)
    m.durationCalls++
end sub
sub StopTsProxy()
    m.stopCalls++
end sub
sub StartTsAudioProxy(url as String, headers as Dynamic, audioInfo as String, index as Integer)
    m.proxyCalls++
    m.proxyIndex = index
end sub
sub PlayUrl(url as String, headers as Dynamic, live as Boolean, format as String)
    m.nativeCalls++
    m.nativeFormat = format
end sub
sub ArrangeTsPreference(preference as String, index as Integer)
    m.osdMode = "vod"
    m.preference = preference
    m.vodVariants = [{audioInfo:"eng,spa"}]
    m.vodVariantIdx = 0
    m.vodTargetAudioIdx = index
    m.vodDuration = 0
    m.nativeCalls = 0
    m.proxyCalls = 0
    m.stopCalls = 0
    m.durationCalls = 0
    m.proxyIndex = invalid
end sub
sub Main()
    m.failures = 0
    ArrangeTsPreference("automatic",-1)
    LaunchVodStream("http://fixture.invalid/opaque.ts",{},"ts")
    check_value("Automatic preference preserves the existing Spanish heuristic",true,m.proxyCalls=1 and m.nativeCalls=0 and m.proxyIndex=-1)
    ArrangeTsPreference("english",-1)
    LaunchVodStream("http://fixture.invalid/opaque.ts",{},"ts")
    check_value("Explicit English does not start automatic Spanish TS selection",true,m.proxyCalls=0 and m.nativeCalls=1 and m.nativeFormat="ts")
    ArrangeTsPreference("spanish",-1)
    LaunchVodStream("http://fixture.invalid/opaque.ts",{},"ts")
    check_value("Explicit Spanish waits for native evidence instead of ordinal routing",true,m.proxyCalls=0 and m.nativeCalls=1)
    ArrangeTsPreference("english",1)
    LaunchVodStream("http://fixture.invalid/opaque.ts",{},"ts")
    check_value("Explicit manual TS index remains the requested route",true,m.proxyCalls=1 and m.proxyIndex=1 and m.nativeCalls=0)
    ArrangeTsPreference("automatic",-1)
    LaunchVodStream("https://fixture.invalid/opaque.ts",{},"ts")
    check_value("Secure TS remains native with no new proxy eligibility",true,m.proxyCalls=0 and m.nativeCalls=1)
    check_value("Existing duration probe executes once",1,m.durationCalls)
    print "FAILURES=";m.failures
end sub
