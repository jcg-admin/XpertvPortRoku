function NoticeValue() as String
    return m.value
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
sub Main()
    m.failures = 0
    m.top = {displayMode:"fullscreen",statusMessage:""}
    m.liveStatusLabel = {text:""}
    m.liveStatus = {visible:false}
    msg = "synthetic prior channel unavailable"
    OnStatusMessage({GetData:NoticeValue,value:msg})
    check_value("Superseded Live status cannot replace current cleared label", "", m.liveStatusLabel.text)
    check_value("Superseded Live status cannot reopen cleared overlay", false, m.liveStatus.visible)
    m.top.statusMessage = "synthetic current channel status"
    OnStatusMessage({GetData:NoticeValue,value:m.top.statusMessage})
    check_value("Current fullscreen notice still appears", true, m.liveStatus.visible and m.liveStatusLabel.text = m.top.statusMessage)
    m.top.statusMessage = ""
    OnStatusMessage({GetData:NoticeValue,value:""})
    check_value("Current blank notice still dismisses the overlay", false, m.liveStatus.visible)
    print "FAILURES="; m.failures.ToStr()
end sub
