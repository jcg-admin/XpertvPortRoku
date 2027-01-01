function FakeScreenRegistry() as Dynamic
    return m.registry
end function
function ScreenRead(key as String) as Dynamic
    value = m.values[key]
    if key = "screen_mode" and m.replaceVerifiedMode = true and value = "1"
        ' Simula otro escritor después de comprobar el guardado, antes
        ' de proyectar la lectura final que se muestra en Ajustes.
        m.values[key] = "3"
        m.replaceVerifiedMode = false
    end if
    return value
end function
function ScreenExists(key as String) as Boolean
    return m.values.DoesExist(key)
end function
function ScreenWrite(key as String,value as String) as Boolean
    if m.rejectWrite then return false
    m.values[key] = value
    return true
end function
function ScreenDelete(key as String) as Boolean
    return m.values.Delete(key)
end function
function ScreenFlush() as Boolean
    return not m.rejectFlush
end function
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function ScreenEventData() as Dynamic
    return m.value
end function
sub FlashAV(message as String)
    m.flash = message
end sub
sub Main()
    m.failures = 0
    m.registry = {values:{}, rejectWrite:false, rejectFlush:false, Read:ScreenRead, Exists:ScreenExists, Write:ScreenWrite, Delete:ScreenDelete, Flush:ScreenFlush}
    m.top = {visible:true,displayMode:"fullscreen"}
    m.categoryIdx = 2
    m.idx = 10
    m.labels = [{},{},{},{},{},{},{},{},{},{},{}]
    m.status = {}
    m.video = {width:1920,height:1080,translation:[0,0]}
    m.videoFrame = {}
    check_value("Missing preference retains original mode",0,ScreenModePreference())
    m.registry.values.screen_mode = "1.5"
    check_value("Malformed numeric mode falls back safely",0,ScreenModePreference())
    m.registry.values.screen_mode = "0"
    ActivateScreenModeSetting()
    check_value("Settings writes player registry key", "1",m.registry.values.screen_mode)
    check_value("Screen label names effective mode",true,InStr(1,m.labels[10].text,"Zoom Cine") > 0)
    check_value("Readback confirms settings screen mode",true,InStr(1,m.status.text,"Formato guardado") > 0)
    OnScreenModeVisible({GetData:ScreenEventData,value:true})
    check_value("Newly visible fullscreen uses actual zoom geometry",true,m.video.width = 2208 and m.screenModeIdx = 1 and m.videoFrame.clippingRect[2] = 1920)
    m.top.displayMode = "embedded"
    m.video.width = 1044
    OnScreenModeVisible({GetData:ScreenEventData,value:true})
    check_value("Embedded player remains bounded",1044,m.video.width)
    m.top.displayMode = "vod-mini"
    m.video.width = 400
    OnScreenModeVisible({GetData:ScreenEventData,value:true})
    check_value("Retained mini remains bounded",400,m.video.width)
    m.registry.rejectWrite = true
    ActivateScreenModeSetting()
    check_value("Write failure preserves applied setting",1,ScreenModePreference())
    check_value("Failed write is not reported as saved",true,InStr(1,m.status.text,"No se pudo") > 0)
    m.registry.rejectWrite = false
    m.registry.rejectFlush = true
    ActivateScreenModeSetting()
    check_value("Failed flush rolls back prior value",1,ScreenModePreference())
    m.registry.rejectFlush = false
    m.categoryIdx = 0
    ActivateScreenModeSetting()
    check_value("Other category cannot change screen setting",1,ScreenModePreference())
    m.top.visible = false
    m.categoryIdx = 2
    ActivateScreenModeSetting()
    check_value("Hidden settings cannot change mode",1,ScreenModePreference())
    check_value("Invalid screen mode cannot be written",false,SaveScreenModePreference(5))
    m.top.visible = true
    m.top.displayMode = "fullscreen"
    m.screenModeIdx = 1
    ApplySubItemChoice("screen",{kind:"screen",idx:2,label:"Llenar Pantalla (134%)"})
    check_value("Player menu shares effective setting",2,ScreenModePreference())
    check_value("Player menu applies actual fullscreen geometry",2572,m.video.width)
    m.registry.rejectWrite = true
    ApplySubItemChoice("screen",{kind:"screen",idx:3,label:"Zoom Máximo (150%)"})
    check_value("Player menu failed save keeps prior format",true,m.screenModeIdx = 2 and m.video.width = 2572)
    check_value("Player reports failed persistence",true,InStr(1,m.flash,"No se pudo") > 0)
    m.registry.rejectWrite = false
    QuickCycleRow("screen",1)
    check_value("Player cycle persists and applies same shared geometry",true,ScreenModePreference() = 3 and m.video.width = 2880)
    m.categoryIdx=2 : m.idx=10 : m.top.visible=true
    m.registry.values.screen_mode="0" : m.registry.replaceVerifiedMode=true
    ActivateScreenModeSetting()
    check_value("Later confirmed format is rendered without overwriting its owner",true,m.registry.values.screen_mode="3" and Instr(1,m.labels[10].text,"Zoom Máximo")>0)
    check_value("A replaced final readback never claims the requested format was saved",true,Instr(1,m.status.text,"No se pudo confirmar")>0)
    print "FAILURES=";m.failures
end sub
