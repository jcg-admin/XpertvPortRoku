' Instrumentación sólo del perfil de prueba del canal completo. Nunca genera ECP.
sub RunNativeCapabilityProbes()
    device = CreateObject("roDeviceInfo")
    if device = invalid then return
    info = {}
    for each item in [{id:"avc", codec:"mpeg4 avc"}, {id:"hevc", codec:"hevc"}, {id:"av1", codec:"av1"}]
        response = device.CanDecodeVideo({codec:item.codec})
        verdict = "unknown"
        if response <> invalid and response.result <> invalid
            info[item.id] = (response.result = true)
            if info[item.id] then verdict = "yes" else verdict = "no"
        end if
        print "XPR_NATIVE_CAPABILITY " + FormatJson({codec:item.id, supported:verdict})
    end for
    lf = Chr(10)
    quoteChar = Chr(34)
    master = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=4000000,RESOLUTION=3840x2160,CODECS=" + quoteChar + "hvc1.1.6" + quoteChar + lf + "high.m3u8" + lf
    master = master + "#EXT-X-STREAM-INF:BANDWIDTH=2000000,RESOLUTION=1920x1080,CODECS=" + quoteChar + "avc1.640028" + quoteChar + lf + "compatible.m3u8" + lf
    parsed = HlsParseVariants(master)
    FixtureNativeAssert("mixed_manifest", HlsCatalogLabel(parsed) = "Variantes mixtas")
    choice = HlsSelectVariant(master, "https://fixture.invalid/master.m3u8", info, 2160)
    if info.avc = true and info.hevc = false
        FixtureNativeAssert("device_variant_gate", choice.status = "selected" and choice.codec = "H.264/AVC")
    else if info.avc = false and info.hevc = false
        FixtureNativeAssert("device_variant_gate", choice.status = "incompatible")
    else if info.avc = true and info.hevc = true
        FixtureNativeAssert("device_variant_gate", choice.status = "selected" and choice.codec = "H.265/HEVC")
    else
        print "XPR_NATIVE_ASSERT " + FormatJson({check:"device_variant_gate", outcome:"REVIEW"})
    end if
end sub

sub FixtureNativeAssert(check as String, passed as Boolean)
    outcome = "FAIL"
    if passed then outcome = "PASS"
    print "XPR_NATIVE_ASSERT " + FormatJson({check:check, outcome:outcome})
end sub

sub OnNativeFixtureState(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.video = invalid then return
    if not src.IsSameNode(m.video) then return
    state = LCase(SafeStr(event.GetData()))
    if not FixtureVideoStateKnown(state) then return
    m.nativeFixtureLast = -1
    msg = {state:state}
    if state = "error" and m.video.errorCode <> invalid then msg.error_code = m.video.errorCode
    print "XPR_NATIVE_VIDEO " + FormatJson(msg)
end sub

function FixtureVideoStateKnown(state as String) as Boolean
    for each value in ["none","buffering","playing","paused","finished","stopped","error","stopping"]
        if state = value then return true
    end for
    return false
end function

sub OnNativeFixturePosition(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or m.video = invalid then return
    if not src.IsSameNode(m.video) or m.video.state <> "playing" then return
    current = event.GetData()
    if current = invalid or current < 0 or current > 31536000 then return
    seconds = Int(current)
    last = m.nativeFixtureLast
    if last <> -1 and Abs(seconds - last) < 2 then return
    m.nativeFixtureLast = seconds
    print "XPR_NATIVE_VIDEO " + FormatJson({state:"playing", position_s:seconds})
end sub
