function VodCodecForItem(item as Object) as String
    if m.unknownRequested then return ""
    return "H.264/AVC"
end function
function IsSameProbe(other as Object) as Boolean
    return m.identity = other.identity
end function
sub RemoveWatch(field as String)
    m.removal = field
end sub
function Sender() as Object
    return m.sender
end function
function Payload() as Object
    return {generation:4, codec:"H.265/HEVC", key:"old", id:"old"}
end function
function SafeStr(v as Dynamic) as String
    return v
end function
function SaveVodCodec(key as String, id as String, codec as String) as Boolean
    m.saved += 1
    return true
end function
sub RenderVodDetail()
    m.renders += 1
end sub
function FakeDetailTask() as Object
    return {control:"STOP", ObserveField:WatchDetailField, traceEvidence:false}
end function
sub WatchDetailField(field as String, callback as String)
end sub
function VodCodecKey(item as Object) as String
    return "synthetic"
end function
function ItemCode(item as Object) as String
    return "synthetic"
end function
function Tern(condition as Boolean, yesValue as Dynamic, noValue as Dynamic) as Dynamic
    if condition then return yesValue
    return noValue
end function
function IsSeries(item as Object) as Boolean
    return false
end function
sub Main()
    m.failures = 0
    m.unknownRequested = false
    m.saved = 0 : m.renders = 0
    m.vodDetailMode = "episode"
    m.detailProbeGen = 4
    old = {identity:3, IsSameNode:IsSameProbe, UnobserveField:RemoveWatch, control:"RUN"}
    m.detailProbeTask = old
    ProbeDetailItemCodec({contentId:"current"})
    check_value("A known codec skips a new probe and releases the previous owner", true, m.detailProbeTask = invalid and old.control = "STOP" and old.removal = "probeResult")
    OnDetailCodecProbeResult({sender:old, GetRoSGNode:Sender, GetData:Payload})
    check_value("Retired probe cannot update the cache or redraw the new detail", true, m.saved = 0 and m.renders = 0)
    if TestDetailTrace()
        m.unknownRequested = true
        ProbeDetailItemCodec({contentId:"synthetic"})
        check_value("Only the foreground detail task requests structural observations", true, m.detailProbeTask.traceEvidence and m.detailProbeTask.control = "RUN")
    end if
    print "FAILURES="; m.failures
end sub
