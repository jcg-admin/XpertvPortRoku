function IsOptionalDeviceBackendEnabled() as Boolean
    return false
end function
function v4a39() as String
    di = CreateObject("roDeviceInfo")
    if di = invalid then return ""
    value = di.GetChannelClientId()
    if value = invalid then return ""
    return value.ToStr()
end function
function ReadDeviceBackendFeatureState() as Object
    return {
        enabled: IsOptionalDeviceBackendEnabled(),
        mode: "legacy_compatible",
        backendConfigured: false
    }
end function
