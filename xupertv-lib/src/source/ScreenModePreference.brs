function ScreenFormats() as Object
    return [
        { name: "Original (Auto)", x: 0,    y: 0,    w: 1920, h: 1080 },
        { name: "Zoom Cine (115%)", x: -144, y: -81,  w: 2208, h: 1242 },
        { name: "Llenar Pantalla (134%)", x: -326, y: -184, w: 2572, h: 1448 },
        { name: "Zoom Máximo (150%)", x: -480, y: -270, w: 2880, h: 1620 },
        { name: "Compacto (92%)", x: 77,   y: 43,   w: 1766, h: 994 }
    ]
end function
function ScreenModePreference() as Integer
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid or not reg.Exists("screen_mode") then return 0
    raw = reg.Read("screen_mode")
    for index = 0 to ScreenFormats().Count() - 1
        if raw = index.ToStr() then return index
    end for
    return 0
end function

function SaveScreenModePreference(index as Dynamic) as Boolean
    kind = Type(index)
    if kind <> "Integer" and kind <> "roInt" and kind <> "roInteger" and kind <> "LongInteger" and kind <> "roLongInteger" then return false
    if index < 0 or index >= ScreenFormats().Count() then return false
    reg = CreateObject("roRegistrySection", "xuper_prefs")
    if reg = invalid then return false
    previousPresent = reg.Exists("screen_mode")
    previous = ""
    if previousPresent then previous = reg.Read("screen_mode")
    if not reg.Write("screen_mode", index.ToStr()) then return false
    if reg.Flush() and ScreenModePreference() = index then return true
    ' Restituir el valor previo si falla el guardado o la lectura posterior.
    if previousPresent
        reg.Write("screen_mode", previous)
    else
        reg.Delete("screen_mode")
    end if
    reg.Flush()
    return false
end function
