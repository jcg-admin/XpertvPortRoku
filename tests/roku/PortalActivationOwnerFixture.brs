function v4a26() as Boolean
    return false
end function
function v4a25() as Object
    return {}
end function
sub FixtureRetirePlayback(name as String)
end sub
function MakeActivationNode(id as String) as Object
    return {id:id, IsSameNode:SameFixtureNode, UnobserveField:DetachFixtureField, fields:{rawResp:true,error:true}, detached:[], scene:m}
end function

function SameFixtureNode(other as Object) as Boolean
    return m.id = other.id
end function

sub DetachFixtureField(field as String)
    m.fields.Delete(field)
    m.detached.Push(field)
    m.scene.clearedBeforeDetach = m.scene.clearedBeforeDetach and m.scene.actTask = invalid
end sub

function FixtureEventNode() as Object
    return m.owner
end function

function FixtureEventData() as Object
    return m.payload
end function

function MakeActivationEvent(node as Object, payload as Object) as Object
    return {owner:node, payload:payload, GetRoSGNode:FixtureEventNode, GetData:FixtureEventData}
end function

function Api_ParseOp(data as Object) as Object
    m.parses++
    m.noObserversAtParse = m.candidate.fields.Count() = 0
    return data
end function

function v4a27() as Object
    return {drmId:"fixture",reserve1:"fixture"}
end function

function v4a21_activeKv() as String
    return "fixture"
end function

function v4a23(session as Object) as Boolean
    m.persisted.Push(session.userId)
    return true
end function

sub RenewFailed(reason as String)
    m.failure = reason
    m.renewing = false
end sub

sub ShowHome()
    m.homeStarts++
end sub

sub TryEnterHome()
    m.homeStarts++
end sub

sub ResetActivationOwner()
    m.parses = 0
    m.homeStarts = 0
    m.persisted = []
    m.failure = ""
    m.enteredHome = false
    m.renewing = true
    m.regTask = invalid
    m.candidate = MakeActivationNode("active")
    m.actTask = m.candidate
    m.retryTimer = invalid
    m.homeScreen = {CallFunc:FixtureRetirePlayback}
    m.setupScreen = {}
    m.clearedBeforeDetach = true
    m.noObserversAtParse = false
end sub

sub Main()
    m.failures = 0
    ResetActivationOwner()
    stale = MakeActivationNode("stale")
    OnRenewActive(MakeActivationEvent(stale,{userId:"old-user"}))
    check_value("Stale activation must not parse or persist", true, m.parses = 0 and m.persisted.Count() = 0 and m.actTask.id = "active" and stale.detached.Count() = 0)
    OnRenewActive(MakeActivationEvent(m.candidate,{userId:"current-user"}))
    check_value("Current owner releases both observers before parsing", true, m.noObserversAtParse and m.clearedBeforeDetach and FormatJson(m.candidate.detached) = "[""rawResp"",""error""]")
    check_value("Current valid activation persists and enters Home once", true, m.persisted[0] = "current-user" and m.homeStarts = 1 and m.actTask = invalid)
    OnRenewActive(MakeActivationEvent(m.candidate,{userId:"duplicate"}))
    check_value("Duplicate event does not parse or persist again", true, m.parses = 1 and m.persisted.Count() = 1 and m.homeStarts = 1)
    ResetActivationOwner()
    OnRenewActive(MakeActivationEvent(m.candidate,{}))
    check_value("Invalid payload still releases both observers before parsing", true, m.noObserversAtParse and m.clearedBeforeDetach and m.candidate.detached.Count() = 2)
    check_value("Invalid activation preserves recovery and never persists", true, m.failure = "portal_activation_response_invalid" and m.persisted.Count() = 0 and m.homeStarts = 0 and m.actTask = invalid)
    print "FAILURES="; m.failures.ToStr()
end sub
