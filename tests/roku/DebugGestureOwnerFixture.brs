function FixtureScene() as Object
    return m.scene
end function
function FixtureHasField(name as String) as Boolean
    return m.DoesExist(name)
end function
function FixtureIsSameNode(node as Object) as Boolean
    return m.nodeId = node.nodeId
end function
sub Main()
    m.failures = 0
    child = {nodeId:"library", showDebug:false, HasField:FixtureHasField}
    host = {nodeId:"host", showDebug:false, librarySignalOwner:child, HasField:FixtureHasField, IsSameNode:FixtureIsSameNode}
    m.top = {scene:host, GetScene:FixtureScene}
    m.lastStar = 100
    m.starCount = 4
    handled = CountStarPress()
    check_value("Hosted gesture signals the library only", true, handled and child.showDebug and not host.showDebug)
    for each owner in [invalid, host, {nodeId:"unsupported", HasField:FixtureHasField}]
        child.showDebug = false
        host.showDebug = false
        host.librarySignalOwner = owner
        m.starCount = 4
        handled = CountStarPress()
        check_value("Invalid hosted destination neither signals nor consumes the gesture", true, not handled and not child.showDebug and not host.showDebug)
    end for
    legacy = {showDebug:false, HasField:FixtureHasField}
    m.top.scene = legacy
    m.starCount = 4
    handled = CountStarPress()
    check_value("Legacy declaring Scene receives the gesture", true, handled and legacy.showDebug)
    legacy.showDebug = false
    handled = CountStarPress()
    check_value("The first press does not signal Debug", true, not handled and not legacy.showDebug)
    print "FAILURES=";m.failures
end sub
