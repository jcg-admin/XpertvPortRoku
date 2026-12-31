function FixtureLiveTicket() as Object
    return {item:{id:"channel-id",channelCode:"code",name:"Title",isLock:false,token:"secret",network:{url:"secret"}},protected:false,columnId:5,categoryName:"News",scope:invalid,catalogContext:"provider",generation:7,directSelection:false,navId:"vivo",categoryKey:"5|",originRegion:"preview"}
end function
sub PrepareLiveOwner()
    m.top = {}
    init()
end sub
sub Main()
    m.failures=0
    PrepareLiveOwner()
    ticket=FixtureLiveTicket()
    check_value("Explicit channel ticket admits direct provider without user scope",true,ConfigureLivePreview(ticket))
    ticket.item.channelCode="mutated"
    received=ReadLivePreview()
    received.item.channelCode="outside mutation"
    received=ReadLivePreview()
    check_value("Channel item remains projected independently of caller",true,received.item.channelCode="code" and received.item.token=invalid and received.item.network=invalid)
    check_value("Owner cannot be configured for another generation",false,ConfigureLivePreview(FixtureLiveTicket()))
    rows=[{id:"x",channelCode:"other"},{id:"channel-id",channelCode:"code"}]
    result=ResolvePreviewRow(rows,"code",7,invalid,"provider")
    check_value("Unique identity maps to current channel row",true,result.state="matched" and result.index=1)
    result=ResolvePreviewRow([{id:"different",channelCode:"code"}],"code",7,invalid,"provider")
    check_value("Same code with different identity is ambiguous","ambiguous",result.state)
    rows.Push({id:"channel-id",channelCode:"code"})
    check_value("Duplicate channel cannot become a focused action","ambiguous",ResolvePreviewRow(rows,"code",7,invalid,"provider").state)
    check_value("Retired generation cannot resolve channel","stale",ResolvePreviewRow(rows,"code",6,invalid,"provider").state)
    check_value("Retired provider cannot resolve channel","stale",ResolvePreviewRow(rows,"code",7,invalid,"different").state)
    check_value("Retired local context cannot resolve channel","stale",ResolvePreviewRow(rows,"code",7,"new-scope","provider").state)
    rows.Pop()
    check_value("Absent playing row is distinct from stale owner","missing",ResolvePreviewRow([],"code",7,invalid,"provider").state)
    back=ResolvePreviewReturn(rows,"code",7,invalid,"provider","vivo","5|")
    check_value("Returning restores exact playing index and original focus region",true,back.index=1 and back.region="preview")
    check_value("Different category cannot inherit prior return focus",invalid,ResolvePreviewReturn(rows,"code",7,invalid,"provider","vivo","6|"))
    check_value("Different section cannot inherit prior return focus",invalid,ResolvePreviewReturn(rows,"code",7,invalid,"provider","history","5|"))
    check_value("Retirement is synchronous",true,RetireLivePreview())
    check_value("Retired owner cannot resolve stale queued navigation","stale",ResolvePreviewRow(rows,"code",7,invalid,"provider").state)
    check_value("Retired generation cannot be reused",false,ConfigureLivePreview(FixtureLiveTicket()))
    check_value("Retirement clears exported channel metadata",invalid,ReadLivePreview())
    successor=FixtureLiveTicket()
    successor.generation=8
    check_value("Static owner accepts a newer ticket",true,ConfigureLivePreview(successor))
    check_value("Prior generation is stale after replacement","stale",ResolvePreviewRow(rows,"code",7,invalid,"provider").state)
    check_value("Successor owns the exact generation","matched",ResolvePreviewRow(rows,"code",8,invalid,"provider").state)
    conflict=FixtureLiveTicket()
    conflict.generation=9
    conflict.item._historyScope="foreign"
    check_value("Contradictory explicit scope cannot become channel owner",false,ConfigureLivePreview(conflict))
    check_value("Foreign scoped duplicate row cannot restore focus","ambiguous",ResolvePreviewRow([{id:"channel-id",channelCode:"code",_historyScope:"foreign"}],"code",8,invalid,"provider").state)
    check_value("Duplicate identity with alternate code is ambiguous","ambiguous",ResolvePreviewRow([{id:"channel-id",channelCode:"code"},{id:"channel-id",channelCode:"other"}],"code",8,invalid,"provider").state)
    conflict=FixtureLiveTicket() : conflict.generation=9 : conflict.item.restricted="unknown"
    check_value("Unknown restriction fails closed",false,ConfigureLivePreview(conflict))
    conflict=FixtureLiveTicket() : conflict.generation=10 : conflict.item.isLock="true"
    check_value("Malformed lock fails closed",false,ConfigureLivePreview(conflict))
    check_value("Malformed neighboring code cannot crash or select","matched",ResolvePreviewRow([{id:"other",channelCode:{}},{id:"channel-id",channelCode:"code"}],"code",8,invalid,"provider").state)
    check_value("Malformed matching row fails closed","ambiguous",ResolvePreviewRow([{id:"channel-id",channelCode:"code",restricted:"unknown"}],"code",8,invalid,"provider").state)
    fallback=FixtureLiveTicket() : fallback.generation=11 : fallback.item.id=""
    check_value("Explicit empty identity retains valid code fallback",true,ConfigureLivePreview(fallback))
    check_value("Empty identity still maps to the matching channel","matched",ResolvePreviewRow([{id:"",channelCode:"code"}],"code",11,invalid,"provider").state)
    malformed=FixtureLiveTicket() : malformed.generation=12 : malformed.item.id={}
    check_value("Malformed explicit identity cannot use code fallback",false,ConfigureLivePreview(malformed))
    print "FAILURES=";m.failures
end sub
