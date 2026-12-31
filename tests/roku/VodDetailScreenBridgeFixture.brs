function MakeDetailOwner(component as String) as Dynamic
    if component <> "VodDetailScreen" then return invalid
    m.serial++
    owner={id:m.serial.ToStr(),parent:m,request:invalid,requestState:"idle",transportTask:invalid,providerContext:"provider",watchScope:invalid,requests:[],fixtureTask:FixtureTask(m.serial.ToStr()+"-transport"),observed:[],detached:[],denied:"",rawResp:"",error:"",CallFunc:DetailOwnerCall,GetParent:OwnerParent,IsSameNode:FixtureSameTask,ObserveField:FixtureObserve,UnobserveField:FixtureDetach,ConfigureDetailRequest:ConfigureDetailRequest,GetDetailRequest:GetDetailRequest,StartDetailRequest:StartDetailRequest,RetireDetailRequest:RetireDetailRequest,TakeDetailTransport:TakeDetailTransport,DetailContextCurrent:DetailContextCurrent,CurrentPortalCatalogContext:CurrentPortalCatalogContext,CurrentWatchScope:CurrentWatchScope,Api_OpTask:Api_OpTask,OnDetailTransportResponse:OnDetailTransportResponse,OnDetailTransportError:OnDetailTransportError}
    owner.top=owner
    m.children.Push(owner)
    return owner
end function
function DetailOwnerCall(name as String, ticket = invalid as Dynamic) as Dynamic
    if name="ConfigureDetailRequest" then return m.ConfigureDetailRequest(ticket)
    if name="GetDetailRequest" then return m.GetDetailRequest()
    if name="StartDetailRequest" then return m.StartDetailRequest()
    if name="RetireDetailRequest"
        if m.rejectRetirement=true then return false
        return m.RetireDetailRequest()
    end if
    return invalid
end function
function OwnerParent() as Object
    return m.parent
end function
sub RemoveOwner(owner as Object)
    m.removed++
    owner.parent=invalid
end sub
sub PrepareDetailHome()
    m.top={id:"home",serial:0,children:[],removed:0,CreateChild:MakeDetailOwner,RemoveChild:RemoveOwner,IsSameNode:FixtureSameTask}
    m.providerContext="provider" : m.watchScope=invalid
    m.vodDetailRequestOwner=invalid : m.vodDetailRetirementPending=invalid
    m.vodDetailRequestGeneration=0 : m.vodDetailItem={contentId:"title"}
    m.vodDetailReqType="1" : m.vodDetailLoading=true : m.vodSeasonRequest=invalid
end sub
sub Main()
    m.failures=0
    PrepareDetailHome()
    check_value("Home starts its exact detail owner through SceneGraph",true,StartVodDetailRequest("title","1","key"))
    owner=m.vodDetailRequestOwner : raw=owner.transportTask
    check_value("Separate component owns one raw request",true,owner.requests.Count()=1 and raw<>invalid and owner.observed.Count()=2)
    owner.OnDetailTransportResponse(Reply(raw,"admit"))
    check_value("Only terminal owner can deliver response",true,owner.rawResp="admit" and TakeVodDetailTask(Reply(owner,owner.rawResp)) and m.top.removed=1)
    check_value("Duplicate terminal cannot consume again",false,TakeVodDetailTask(Reply(owner,"duplicate")))
    PrepareDetailHome()
    StartVodDetailRequest("title","1")
    old=m.vodDetailRequestOwner : raw=old.transportTask
    RetireVodDetailTask()
    check_value("Close sends STOP before detaching child",true,raw.control="STOP" and old.transportTask=invalid and m.top.removed=1)
    m.vodDetailItem={contentId:"second"}
    StartVodDetailRequest("second","1")
    successor=m.vodDetailRequestOwner
    old.OnDetailTransportResponse(Reply(raw,"late"))
    check_value("Old title cannot repaint new title",true,old.rawResp="" and not TakeVodDetailTask(Reply(old,"late")) and m.vodDetailRequestOwner.IsSameNode(successor))
    m.providerContext="other"
    check_value("Provider change blocks old response at Home",true,not TakeVodDetailTask(Reply(successor,"foreign")) and successor.transportTask=invalid and m.vodDetailLoading=false)
    PrepareDetailHome()
    StartVodDetailRequest("title","1")
    pending=m.vodDetailRequestOwner : pending.rejectRetirement=true
    RetireVodDetailTask()
    check_value("Unconfirmed retirement retains one hidden child",true,m.vodDetailRetirementPending.IsSameNode(pending) and m.top.removed=0)
    check_value("Blocked retirement cannot allocate another child",true,not StartVodDetailRequest("second","0") and m.top.children.Count()=1)
    pending.rejectRetirement=false
    check_value("Confirmed retirement enables a separate successor",true,StartVodDetailRequest("second","0") and m.top.removed=1 and m.vodDetailRetirementPending=invalid)
    check_value("Contradictory title cannot consume the successor payload",false,TakeVodDetailTask(Reply(m.vodDetailRequestOwner,"wrong title")))
    print "FAILURES=";m.failures
end sub
