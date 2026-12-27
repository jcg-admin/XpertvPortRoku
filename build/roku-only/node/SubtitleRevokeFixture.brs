function ReadNode() as Object
    return m.node
end function
function ReadCues() as Object
    return m.cues
end function
function SameTask(task as Object) as Boolean
    return task.url = m.url
end function
sub StopObserving(field as String)
    m.observed = field
end sub
sub FlashAV(message as String)
    m.notice = message
end sub

sub FlushDuringUnobserve(field as String)
    if m.flushed = true then return
    m.flushed = true
    OnSrtParsed({GetRoSGNode:ReadNode, GetData:ReadCues, node:m, cues:[{s:0,e:2,t:"Synthetic stale cue"}]})
end sub

sub Main()
    m.failures = 0
    m.subLabel = {text:""}
    m.subShadow = {text:""}
    m.subGroup = {visible:false}
    m.subCache = {}
    m.subCues = []
    m.subLangIdx = 0
    m.subCueIdx = 0
    m.subOffset = 0.0
    m.video = {position:1}
    owner = {url:"retiring", isSameNode:SameTask, UnobserveField:FlushDuringUnobserve}
    m.srtTask = owner
    SubOff()
    check_value("Retired subtitle callback cannot contaminate cache during observer removal", 0, m.subCache.Count())
    check_value("Off keeps captions hidden and ownership retired", true, m.srtTask = invalid and m.subGroup.visible = false)
    print "FAILURES="; m.failures.ToStr()
end sub
