function DecodeVideoFixture(spec as Object) as Dynamic
    m.specs.Push(spec)
    return m.answer
end function

sub Main()
    m.failures = 0
    spec = {codec:"hevc"}
    device = {CanDecodeVideo:DecodeVideoFixture, specs:[], answer:{result:false, codec:["mpeg4 avc"]}}
    check_value("An explicit HEVC denial remains false despite the suggested AVC", false, Hardware_Decode(device, spec))
    check_value("The hardware API receives the requested HEVC codec", "hevc", device.specs[0].codec)
    device.answer = {result:true}
    check_value("An explicit acceptance remains true", true, Hardware_Decode(device, spec))
    device.answer = {}
    check_value("No result remains unknown", true, Hardware_Decode(device, spec) = invalid)
    device.answer = {result:0}
    check_value("A non-Boolean result is not an explicit rejection", true, Hardware_Decode(device, spec) = invalid)
    device.answer = {result:"false"}
    check_value("Text does not confirm device incompatibility", true, Hardware_Decode(device, spec) = invalid)
    check_value("No device object remains unknown", true, Hardware_Decode(invalid, spec) = invalid)
    print "FAILURES=";m.failures
end sub
