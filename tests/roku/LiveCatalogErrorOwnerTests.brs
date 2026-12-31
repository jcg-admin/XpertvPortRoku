function ErrorSource() as Dynamic
    return m.source
end function
function ErrorData() as String
    return m.code
end function
function SameTask(other as Object) as Boolean
    return m.key = other.key
end function
function Api_LicenseGone(code as String) as Boolean
    m.licenseChecks = m.licenseChecks + 1
    return code = "fixture_license"
end function
function TryNextStartupCategory() as Boolean
    m.startupAttempts = m.startupAttempts + 1
    return false
end function
sub RenderFullLivePanel()
    m.panelUpdates = m.panelUpdates + 1
end sub
sub SetGridError(context as String, code as String)
    m.gridState = "error"
    m.errorCode = code
end sub
sub SetErrorTestState()
    m.itemTask = {key:"current",IsSameNode:SameTask}
    m.activeItemCatalogContext = "fixture"
    m.startupActive = true
    m.fullPanelWaiting = true
    m.fullPanelMode = "items"
    m.gridState = "ready"
    m.errorCode = ""
    m.licenseChecks = 0
    m.startupAttempts = 0
    m.panelUpdates = 0
end sub
sub Main()
    m.failures = 0
    SetErrorTestState()
    OnItemsError({GetRoSGNode:ErrorSource,GetData:ErrorData,source:{key:"retired"},code:"http_503"})
    check_value("Retired Live task preserves ready catalog", "ready", m.gridState)
    check_value("Retired Live task never inspects license", 0, m.licenseChecks)
    check_value("Retired Live task cannot restart category selection", 0, m.startupAttempts)
    check_value("Retired Live task cannot alter full panel", 0, m.panelUpdates)

    SetErrorTestState()
    m.itemTask = invalid
    OnItemsError({GetRoSGNode:ErrorSource,GetData:ErrorData,source:{key:"retired"},code:"fixture_license"})
    check_value("Local cache or favorites cannot trigger license handling", 0, m.licenseChecks)
    check_value("Local rows remain available after retired error", "ready", m.gridState)

    SetErrorTestState()
    OnItemsError({GetRoSGNode:ErrorSource,GetData:ErrorData,source:{key:"current"},code:"http_503"})
    check_value("Current origin still reports its error", "http_503", m.errorCode)
    check_value("Current failure still runs startup recovery decision", 1, m.startupAttempts)
    check_value("Current failure still releases the waiting panel", false, m.fullPanelWaiting)

    SetErrorTestState()
    OnItemsError({GetRoSGNode:ErrorSource,GetData:ErrorData,source:{key:"current"},code:"fixture_license"})
    check_value("Current license outcome retains its original branch", 1, m.licenseChecks)
    check_value("Current handled license outcome leaves grid unchanged", "ready", m.gridState)
    print "FAILURES=";m.failures
end sub
