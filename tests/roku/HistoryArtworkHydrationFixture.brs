function CurrentWatchScope() as Dynamic
    return m.scope
end function
function CurrentPortalCatalogContext() as Dynamic
    return m.context
end function
function FixtureHistoryNow() as Integer
    return m.now
end function
function TaskObserve(field as String, callback as String) as Boolean
    return true
end function
sub TaskUnobserve(field as String)
    m.unobserved++
end sub
function SameTask(other as Object) as Boolean
    return m.requestId = other.requestId
end function
function Api_OpTask(op as String, args as Object) as Dynamic
    if op <> "channels" then stop
    task={requestId:m.requests.Count()+1,column:args.columnId,control:"",unobserved:0,ObserveField:TaskObserve,UnobserveField:TaskUnobserve,IsSameNode:SameTask}
    m.requests.Push(task)
    return task
end function
function EventNode() as Object
    return m.task
end function
function EventValue() as Dynamic
    return m.payload
end function
function FixtureEvent(task as Object,payload as Dynamic) as Object
    return {task:task,payload:payload,GetRoSGNode:EventNode,GetData:EventValue}
end function
function Api_ParseOp(data as Dynamic) as Dynamic
    m.parses++
    if m.changeOnParse = true then m.context = "provider-replaced"
    if m.changeCategoryOnParse = true then m.catCache.vivo[0].name="18 Adult"
    return data
end function
function FixtureArtworkTimer() as Dynamic
    if m.timerMissing = true then return invalid
    return {requestId:-1,control:"",unobserved:0,ObserveField:TaskObserve,UnobserveField:TaskUnobserve,IsSameNode:SameTask}
end function
sub RetireGridPosterArtwork()
end sub
sub RenderGrid()
    m.renders++
end sub
function MakeRow(code as String,column as Integer) as Object
    return {_historyKind:"live",_historyScope:m.scope,channelCode:code,id:code,_historyColumnId:column,name:"Canal "+code}
end function
sub ArrangeHistoryArtwork()
    m.scope="v1:"+String(64,"a")
    m.context="provider-a" : m.now=1000
    m.top={visible:true} : m.player=invalid : m.vodDetailMode=""
    m.NAV=[{id:"history"},{id:"vivo"}] : m.navIdx=0
    m.historyArtworkOwner=invalid : m.requests=[] : m.renders=0 : m.parses=0 : m.changeOnParse=false : m.changeCategoryOnParse=false : m.timerMissing=false
    m.gridIdx=1 : m.rowOffset=0 : m.region="grid" : m.gridState="ready"
    m.catCache={vivo:[{id:1,name:"News"},{id:2,name:"Sports"},{id:3,name:"Music"},{id:4,name:"Kids"},{id:5,name:"18 Adult"}]}
    m.liveCatalogCacheStamps={"categories:vivo":{scope:m.scope,catalogContext:m.context,at:m.now}}
    m.rawItems=[MakeRow("a",1),MakeRow("b",1),MakeRow("c",2),MakeRow("d",3),MakeRow("e",4),MakeRow("f",5)]
    m.items=[] : m.items.Append(m.rawItems)
end sub
sub Main()
    m.failures=0
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    check_value("First valid column allocates only one request",true,m.requests.Count()=1 and m.requests[0].column=1 and m.requests[0].control="RUN")
    first=m.requests[0]
    channels=[{channelCode:"a",id:"a",showIconUrl:"https://fixture.invalid/a.png?sig=synthetic"},{channelCode:"b",id:"b",posterUrl:"https://fixture.invalid/b.png"}]
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("One response hydrates both exact rows in its column",true,m.rawItems[0].posterUrl=channels[0].showIconUrl and m.rawItems[1].posterUrl=channels[1].posterUrl and m.items[0].posterUrl=channels[0].showIconUrl)
    check_value("Hydration preserves selection, offset and ready state",true,m.gridIdx=1 and m.rowOffset=0 and m.region="grid" and m.gridState="ready" and m.renders=1)
    descriptor=ProjectHistoryDescriptor(m.rawItems[0],"live",m.scope)
    check_value("A later history projection cannot persist rehydrated signed art",true,descriptor.posterUrl=invalid and Instr(1,FormatJson(descriptor),"sig=")=0)
    check_value("Next request is sequential and stale first event cannot consume it",true,m.requests.Count()=2 and m.requests[1].column=2)
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Stale predecessor does not parse again",1,m.parses)
    second=m.requests[1]
    OnHistoryArtworkResponse(FixtureEvent(second,{channelList:[{channelCode:"c",id:"c",posterUrl:"https://fixture.invalid/c.png"},{channelCode:"c",id:"different",posterUrl:"https://fixture.invalid/other.png"}]}))
    check_value("Duplicate contradictory channel cannot hydrate its row",invalid,m.rawItems[2].posterUrl)
    third=m.requests[2]
    OnHistoryArtworkError(FixtureEvent(third,"timeout"))
    check_value("Three-column budget stops despite fourth eligible row",true,m.requests.Count()=3 and m.historyArtworkOwner.task=invalid and m.rawItems[4].posterUrl=invalid)
    deadline=m.historyArtworkOwner.timer
    OnHistoryArtworkDeadline(FixtureEvent(deadline,true))
    check_value("View expiry removes in-memory signed and public rehydration and stops timer",true,m.historyArtworkOwner=invalid and m.rawItems[0].posterUrl=invalid and m.items[0].posterUrl=invalid and deadline.control="stop")
    ArrangeHistoryArtwork()
    m.now=1120
    StartHistoryArtworkHydration()
    check_value("Expired category catalog never starts remote hydration",0,m.requests.Count())
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("adult",5)]
    StartHistoryArtworkHydration()
    check_value("Adult category is excluded before request allocation",0,m.requests.Count())
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    m.scope="v1:"+String(64,"b")
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Changed scope stops and rejects response before parse",true,m.parses=0 and first.control="STOP" and m.rawItems[0].posterUrl=invalid)
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    RetireHistoryArtwork()
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Cancellation stops request and delayed response cannot mutate rows",true,first.control="STOP" and m.parses=0 and m.rawItems[0].posterUrl=invalid)
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    m.now=1120
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Expiry during transfer rejects late artwork",true,m.parses=0 and m.rawItems[0].posterUrl=invalid and first.control="STOP")
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:[{channelCode:"a",id:"a",isLock:true,posterUrl:"https://fixture.invalid/locked.png"},{channelCode:"b",id:"b",posterUrl:"https://fixture.invalid/movie.m3u8?token=synthetic"}]}))
    check_value("Locked content and non-image routes cannot hydrate",true,m.rawItems[0].posterUrl=invalid and m.rawItems[1].posterUrl=invalid)
    RetireHistoryArtwork()
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("dup",1),MakeRow("dup",1)]
    StartHistoryArtworkHydration()
    check_value("Ambiguous historical rows do not initiate requests",0,m.requests.Count())
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    m.context="provider-replaced"
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Technical context change rejects before parsing",true,m.parses=0 and first.control="STOP")
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    m.changeOnParse=true
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Context replacement during parse cannot publish or advance",true,m.parses=1 and m.rawItems[0].posterUrl=invalid and m.requests.Count()=1 and m.historyArtworkOwner=invalid)
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    foreign="v1:"+String(64,"b")
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/a.png"},{channelCode:"a",id:"a",_historyScope:foreign,posterUrl:"https://fixture.invalid/foreign.png"}]}))
    check_value("Response with an explicitly foreign row cannot hydrate",invalid,m.rawItems[0].posterUrl)
    RetireHistoryArtwork()
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels,liveList:[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/conflicting.png"}]}))
    check_value("Contradictory response aliases cannot hydrate",invalid,m.rawItems[0].posterUrl)
    RetireHistoryArtwork()
    ArrangeHistoryArtwork()
    m.liveCatalogCacheStamps["categories:vivo"].at=950
    StartHistoryArtworkHydration() : first=m.requests[0]
    m.now=1070
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Category TTL expiry independently prevents publication or additional requests",true,m.parses=0 and m.rawItems[0].posterUrl=invalid and m.requests.Count()=1)
    ArrangeHistoryArtwork()
    m.timerMissing=true
    StartHistoryArtworkHydration()
    check_value("No timer means no optional network request",true,m.requests.Count()=0 and m.historyArtworkOwner=invalid)
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    m.changeCategoryOnParse=true
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Category restriction changed during parse blocks publication",true,m.rawItems[0].posterUrl=invalid and m.rawItems[1].posterUrl=invalid)
    RetireHistoryArtwork()
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration() : first=m.requests[0]
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    m.rawItems[0].posterUrl="https://fixture.invalid/replacement.png"
    RetireHistoryArtwork()
    check_value("Retirement preserves a newer different image while removing owned URI",true,m.rawItems[0].posterUrl="https://fixture.invalid/replacement.png" and m.rawItems[1].posterUrl=invalid)
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("a",1)]
    m.catCache.vivo[0].restricted="1"
    StartHistoryArtworkHydration()
    check_value("Category explicit restriction excludes even neutral name",0,m.requests.Count())
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("a",1)]
    m.catCache.vivo[0].isLock="unknown"
    StartHistoryArtworkHydration()
    check_value("Malformed category restriction fails closed",0,m.requests.Count())
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("a",1)]
    m.catCache.vivo[0].columnId="malformed"
    StartHistoryArtworkHydration()
    check_value("Malformed alias cannot authorize a category",0,m.requests.Count())
    print "FAILURES=";m.failures
end sub
