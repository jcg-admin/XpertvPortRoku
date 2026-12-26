function AppVersionLabel(appInfo as Dynamic) as String
    if appInfo = invalid then return "XuperTV"
    version = appInfo.GetVersion()
    if version = invalid or version = "" then return "XuperTV"
    return "XuperTV " + version
end function
