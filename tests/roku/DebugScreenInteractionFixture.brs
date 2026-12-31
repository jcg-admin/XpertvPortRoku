function Tern(condition as Boolean, yes as Dynamic, no as Dynamic) as Dynamic
    if condition then return yes
    return no
end function
function THEME_ACCENT() as String
    return "active"
end function
function ThemeSecondarySurfaceColor() as String
    return "inactive"
end function
function THEME_TEXT() as String
    return "text"
end function
sub Fill()
    m.fills += 1
end sub
function EventValue() as Dynamic
    return m.value
end function
sub Main()
    m.failures = 0
    m.fills = 0
    m.top = {visible:true, action:""}
    m.items = [{},{},{}]
    m.bgs = [{},{},{}]
    m.frames = [{visible:false},{visible:false},{visible:false}]
    m.note = {text:""}
    m.idx = 0
    m.confirmWipe = false
    OnShown({value:true,GetData:EventValue})
    check_value("Visible diagnostic opens with one default focus and current data", true, m.frames[0].visible and not m.frames[1].visible and not m.frames[2].visible and m.fills = 1)
    onKeyEvent("down",true)
    check_value("Down moves exactly one visible rectangular focus", true,m.idx = 1 and not m.frames[0].visible and m.frames[1].visible and not m.frames[2].visible)
    onKeyEvent("OK",true)
    check_value("Technical reset requires explicit second confirmation", true,m.top.action = "" and m.confirmWipe and m.note.text <> "")
    onKeyEvent("back",true)
    check_value("Back cancels reset without dispatch or leaving", true,m.top.action = "" and not m.confirmWipe and m.note.text = "")
    onKeyEvent("OK",true)
    onKeyEvent("down",true)
    check_value("Moving away retires the provisional reset", true,not m.confirmWipe and m.note.text = "" and m.idx = 2)
    onKeyEvent("OK",true)
    check_value("Close still emits the existing action", "close", m.top.action)
    m.top.action = ""
    onKeyEvent("up",true)
    onKeyEvent("OK",true)
    onKeyEvent("OK",true)
    check_value("Held OK cannot confirm the destructive reset", true,m.top.action = "" and m.confirmWipe)
    onKeyEvent("OK",false)
    onKeyEvent("OK",true)
    check_value("Confirmed technical reset emits the existing action exactly", true,m.top.action = "wipe" and not m.confirmWipe)
    m.top.action = ""
    m.top.visible = false
    OnShown({value:false,GetData:EventValue})
    check_value("Hidden diagnostic retires all focus frames", true,not m.frames[0].visible and not m.frames[1].visible and not m.frames[2].visible)
    check_value("Hidden key cannot issue provider reset or renewal", true,not onKeyEvent("OK",true) and m.top.action = "")
    OnShown({value:true,GetData:EventValue})
    check_value("Late visibility notification cannot fetch hidden state", 1,m.fills)
    m.top.visible = true
    OnShown({value:true,GetData:EventValue})
    check_value("Reopen resets focus and updates data", true,m.idx = 0 and m.frames[0].visible and m.fills = 2)
    onKeyEvent("OK",true)
    check_value("Provider renewal retains its real existing action", "renew",m.top.action)
    m.top.action = ""
    onKeyEvent("down",true)
    onKeyEvent("OK",true)
    OnShown({value:false,GetData:EventValue})
    check_value("Delayed hide cannot cancel the visible owner's confirmation", true,m.top.visible and m.confirmWipe and not m.wipeConfirmArmed and m.note.text <> "" and m.top.action = "")
    check_value("Delayed hide preserves only the selected rectangular focus", true,m.idx = 1 and not m.frames[0].visible and m.frames[1].visible and not m.frames[2].visible and m.fills = 2)
    m.top.visible = false
    OnShown({value:false,GetData:EventValue})
    check_value("Actual hide still retires confirmation and rectangular focus", true,not m.confirmWipe and m.note.text = "" and not m.frames[0].visible and not m.frames[1].visible and not m.frames[2].visible)
    m.top.visible = true
    OnShown({value:true,GetData:EventValue})
    if CheckResetFailureNotice()
        m.top.action=""
        onKeyEvent("down",true)
        onKeyEvent("OK",true)
        ShowTechnicalResetFailure()
        check_value("Rejected reset displays fixed local notice without losing focus",true,m.note.text="No se confirmó el restablecimiento de la sesión técnica. No se inició otra activación." and m.idx=1 and m.frames[1].visible and m.top.action="" and not m.confirmWipe and not m.wipeConfirmArmed)
        m.top.visible=false
        m.note.text="hidden"
        ShowTechnicalResetFailure()
        check_value("Hidden Debug ignores delayed reset failure notice","hidden",m.note.text)
    end if
    print "FAILURES=";m.failures
end sub
