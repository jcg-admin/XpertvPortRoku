function TestOwner(other as Object) as Boolean
    return m.id = other.id
end function
function TestNode() as Object
    return m.src
end function
function TestField() as String
    return m.field
end function
function TestPayload() as Dynamic
    return m.payload
end function
function TestHasField(field as String) as Boolean
    return true
end function
function TestMs() as Integer
    return m.now
end function
sub TestMark()
end sub
sub DiagnosticsEmitPlayback(row as Object)
    m.emissions.Push(row)
end sub
function TestEvent(src as Object, field as String, payload as Dynamic) as Object
    return {src:src,field:field,payload:payload,GetRoSGNode:TestNode,GetField:TestField,GetData:TestPayload}
end function
sub Main()
    m.failures = 0
    m.emissions = []
    m.top = {}
    m.video = {id:1,IsSameNode:TestOwner,HasField:TestHasField,content:{},state:"buffering",bufferingStatus:{percentage:57,streamUrl:"private"}}
    m.playbackObservationClock = {now:0,Mark:TestMark,TotalMilliseconds:TestMs}
    m.playbackObservationAttempt = 0
    BeginPlaybackObservation(true)
    OnPlaybackObservation(TestEvent(m.video,"downloadedSegment",{Status:0,SegUrl:"private"}))
    check_value("No download is attributed before current state", 0, m.playbackObservationDownloads)
    OnPlaybackObservation(TestEvent(m.video,"state","error"))
    check_value("Queued mismatching state cannot publish", 1, m.emissions.Count())
    OnPlaybackObservation(TestEvent(m.video,"state","buffering"))
    check_value("Buffer percentage survives allowlist", 57, m.top.playbackObservation.buffer_pct)
    check_value("Raw buffering fields are absent", invalid, m.top.playbackObservation.streamUrl)
    OnPlaybackObservation(TestEvent({id:2,IsSameNode:TestOwner},"downloadedSegment",{Status:0}))
    check_value("Foreign node does not count downloads", 0, m.playbackObservationDownloads)
    OnPlaybackObservation(TestEvent(m.video,"downloadedSegment",{Status:0,SegUrl:"private"}))
    OnPlaybackObservation(TestEvent(m.video,"downloadedSegment",{Status:-1,DownloadDuration:123}))
    check_value("Hot path throttles UI emission", 2, m.emissions.Count())
    m.playbackObservationClock.now = 501
    OnPlaybackObservation(TestEvent(m.video,"position",invalid))
    check_value("Counts aggregate between publications", "1:1", m.top.playbackObservation.download_successes.ToStr()+":"+m.top.playbackObservation.download_failures.ToStr())
    check_value("Attempt monotonic sample elapsed", 501, m.top.playbackObservation.elapsed_ms)
    check_value("Last valid segment transfer duration", 123, m.top.playbackObservation.download_ms)
    m.video.state = "playing"
    m.video.position = 4
    m.video.audioFormat = "AAC"
    m.video.videoFormat = "private"
    OnPlaybackObservation(TestEvent(m.video,"state","playing"))
    check_value("Allowlisted format only", "aac", m.top.playbackObservation.audio_format)
    check_value("Unrecognized format never emitted", invalid, m.top.playbackObservation.video_format)
    BeginPlaybackObservation(false)
    check_value("New source resets downloads", 0, m.top.playbackObservation.download_successes)
    check_value("New source does not expose old position", invalid, m.top.playbackObservation.position_s)
    EndPlaybackObservation()
    OnPlaybackObservation(TestEvent(m.video,"state","playing"))
    check_value("Retired source cannot republish", invalid, m.top.playbackObservation)
    print "FAILURES="; m.failures.ToStr()
end sub
