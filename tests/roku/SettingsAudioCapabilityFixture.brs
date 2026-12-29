function FixtureReadConnection() as Dynamic
    return invalid
end function

function FixtureReadAudio(spec as Object) as Dynamic
    m.calls.Push(spec.codec)
    return m.answers[spec.codec]
end function

function FindCapabilityFixtureNode(name as String) as Object
    return m.status
end function

sub Main()
    m.failures = 0
    m.audioCapability = {text:""}
    m.top = {FindNode:FindCapabilityFixtureNode, status:{text:""}}
    device = {GetLinkStatus:FixtureReadConnection, GetInternetStatus:FixtureReadConnection, CanDecodeAudio:FixtureReadAudio, calls:[], answers:{aac:{result:true},eac3:{result:false,codec:["aac"]}}}
    ShowConnectionSnapshot(device)
    check_value("A sample names both requested codecs", "aac|eac3", device.calls.Join("|"))
    check_value("A suggested replacement does not accept DD+", "Audio del equipo: AAC Sí · Dolby Digital Plus No", m.audioCapability.text)
    device.answers = {aac:{result:"false"},eac3:{result:true}}
    ShowConnectionSnapshot(device)
    check_value("Refresh rechecks the current output without cache", "aac|eac3|aac|eac3", device.calls.Join("|"))
    check_value("An ambiguous result is not a rejection", "Audio del equipo: AAC No determinado · Dolby Digital Plus Sí", m.audioCapability.text)
    prior = device.calls.Count()
    ShowConnectionSnapshot(invalid)
    check_value("No device makes no further hardware request", prior, device.calls.Count())
    print "FAILURES=";m.failures
end sub
