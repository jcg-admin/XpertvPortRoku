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
    profile = {codec:"hevc", profile:"main", level:"5.1", width:3840, height:2160}
    device.answer = {result:false, updated:"width,height", width:1920, height:1080}
    check_value("A suggested resolution is not acceptance of 4K", false, Hardware_Decode(device, profile))
    supplied = device.specs[device.specs.Count() - 1]
    check_value("The decoder receives the full requested profile unchanged", true, supplied.codec = "hevc" and supplied.profile = "main" and supplied.level = "5.1" and supplied.width = 3840 and supplied.height = 2160)
    device.answer = {result:true}
    lower = {codec:"hevc", profile:"main", level:"4.1", width:1920, height:1080}
    check_value("A separate 1080p request can be accepted", true, Hardware_Decode(device, lower))
    print "FAILURES=";m.failures
end sub
