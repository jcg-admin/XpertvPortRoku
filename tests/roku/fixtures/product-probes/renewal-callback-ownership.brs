sub FixtureUnobserve(field as String)
end sub

function SameNode(other as Object) as Boolean
    return m.id = other.id
end function
function TestNode(id as String) as Object
    return {id:id, IsSameNode:SameNode, UnobserveField:FixtureUnobserve}
end function
function EventSource() as Dynamic
    return m.node
end function
function InertPayload() as String
    return "inert"
end function
function EventFor(node as Dynamic) as Object
    return {node:node, GetRoSGNode:EventSource, GetData:InertPayload}
end function
function Api_ParseOp(raw as String) as Dynamic
    m.parses = m.parses + 1
    return invalid
end function
sub RenewFailed(reason as String)
    m.failSignals = m.failSignals + 1
end sub
sub Main()
    m.failures = 0
    m.parses = 0
    m.failSignals = 0
    m.renewing = true
    reg = TestNode("registration")
    act = TestNode("activation")
    other = TestNode("unrelated")
    m.regTask = reg
    m.actTask = act
    OnRenewSnToken(EventFor(other))
    check_value("Non-owner registration reaches no parser",0,m.parses)
    OnRenewActive(EventFor(act))
    check_value("Outstanding registration bars activation stage",0,m.parses)
    OnRenewSnToken(EventFor(reg))
    check_value("Current registration reaches the inert parser once",1,m.parses)
    check_value("Current registration is consumed",true,m.regTask = invalid)
    OnRenewSnToken(EventFor(reg))
    check_value("Duplicate registration is ignored",1,m.parses)
    OnRenewActive(EventFor(other))
    check_value("Non-owner activation reaches no parser",1,m.parses)
    OnRenewActive(EventFor(act))
    check_value("Current activation reaches the inert parser once",2,m.parses)
    check_value("Current activation is consumed",true,m.actTask = invalid)
    OnRenewActive(EventFor(act))
    check_value("Duplicate activation is ignored",2,m.parses)
    check_value("Only current callbacks signal inert parse failure",2,m.failSignals)
    print "FAILURES="; m.failures
end sub
