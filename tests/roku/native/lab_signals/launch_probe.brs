' Sólo para overlay de ingeniería. Nunca emite valores de entrada.
sub XprObserveLaunch(args as Dynamic)
    print "XPR_LAB_LIFECYCLE " + FormatJson(XprLaunchCategories(args))
end sub

function XprLaunchCategories(args as Dynamic) as Object
    result = {launch_source: "absent", previous_exit: "absent"}
    if LCase(Type(args)) <> "roassociativearray" then return result
    result.launch_source = XprLaunchCategory(args.source, {
        "homescreen": "home", "homescreen-menu": "home_menu",
        "external-control": "external_control", "auto-run-dev": "developer_autorun",
        "debug-server": "debug_server"
    })
    result.previous_exit = XprLaunchCategory(args.lastExitOrTerminationReason, {
        "exit_user_nav": "user_navigation", "exit_brightscript_crash": "brightscript_crash",
        "exit_unknown": "os_unknown", "exit_user_kill": "user_or_system_shutdown",
        "exit_out_of_memory": "resource_exit", "exit_am_lowresource": "resource_exit",
        "exit_brightscript_timeout": "brightscript_timeout"
    })
    return result
end function

function XprLaunchCategory(value as Dynamic, allowed as Object) as String
    if value = invalid then return "absent"
    if Type(value) <> "String" and Type(value) <> "roString" then return "unrecognized"
    ' Los valores se clasifican sólo por coincidencia literal.
    for each key in allowed
        if LCase(value) = key then return allowed[key]
    end for
    return "unrecognized"
end function
