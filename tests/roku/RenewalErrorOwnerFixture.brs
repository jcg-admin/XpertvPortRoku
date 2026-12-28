sub FixtureUnobserve(field as String)
end sub

function SameNode(other)
    return m.id = other.id
end function
function NodeFor(id)
    return {id:id, IsSameNode:SameNode, UnobserveField:FixtureUnobserve}
end function
function EventSource()
    return m.source
end function
function EventData()
    return m.data
end function
function EventFor(source)
    return {source:source, data:"synthetic_error", GetRoSGNode:EventSource, GetData:EventData}
end function
sub RenewFailed(why)
    m.failed = m.failed + 1
    m.renewing = false
end sub
sub RunCase(label, registration, activation, source, renewing, expected)
    m.regTask = registration
    m.actTask = activation
    m.renewing = renewing
    m.failed = 0
    OnRenewError(EventFor(source))
    check_value(label, expected, m.failed)
end sub
sub Main()
    m.failures = 0
    reg = NodeFor("registration")
    act = NodeFor("activation")
    retired = NodeFor("retired")
    RunCase("retired registration ignored", reg, invalid, retired, true, 0)
    RunCase("retired activation ignored", invalid, act, retired, true, 0)
    RunCase("activation ignored while registration owns renewal", reg, act, act, true, 0)
    RunCase("inactive renewal ignored", reg, invalid, reg, false, 0)
    RunCase("missing source ignored", invalid, act, invalid, true, 0)
    RunCase("current registration fails once", reg, invalid, reg, true, 1)
    RunCase("current activation fails once", invalid, act, act, true, 1)
    OnRenewError(EventFor(act))
    check_value("duplicate activation error ignored", 1, m.failed)
    print "FAILURES=";m.failures
end sub
