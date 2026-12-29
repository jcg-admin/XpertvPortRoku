function ReadAppTitleVersionLabel(appInfo as Object) as String
    if appInfo = invalid then return "Aplicación"
    title = appInfo.GetTitle()
    version = appInfo.GetVersion()
    if title = invalid or title = "" then title = "Aplicación"
    if version = invalid or version = "" then return title
    return title + " " + version
end function
