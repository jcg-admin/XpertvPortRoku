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
    if op <> "channels" and op <> "columns" and op <> "itemData" then stop
    task={requestId:m.requests.Count()+1,operation:op,column:args.columnId,contentId:args.contentId,itemType:args.itemType,control:"",unobserved:0,ObserveField:TaskObserve,UnobserveField:TaskUnobserve,IsSameNode:SameTask}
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
    if IncludeQueueExpansion()
        added=m.requests.Count()=4 and m.requests[3].column=4
        if added then OnHistoryArtworkError(FixtureEvent(m.requests[3],"timeout"))
        check_value("Sequential column queue visits fourth public row without retry",true,added and m.requests.Count()=4 and m.historyArtworkOwner.task=invalid and m.rawItems[4].posterUrl=invalid)
    else
        check_value("Three-column historical budget stops despite fourth eligible row",true,m.requests.Count()=3 and m.historyArtworkOwner.task=invalid and m.rawItems[4].posterUrl=invalid)
    end if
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
    CheckHistoryArtworkOverlay()
    print "FAILURES=";m.failures
end sub


function HistoryItems() as Object
    return ParseJson(m.storage)
end function
sub ClosePlayer(restore as Boolean)
end sub
sub CloseVodDetail(restore as Boolean)
    m.vodDetailMode=""
end sub
sub ApplyVodFilter(preserve as Boolean)
    m.items=[] : m.items.Append(m.rawItems)
end sub
sub RenderHeader()
end sub
sub RenderCategories()
end sub
sub RenderRail()
end sub
sub OverlayFocus(focused as Boolean)
    if focused then m.focusCount++
end sub
sub FixtureResumeArtwork()
    if m.settingsScreen.visible or m.homeScreen.focusCount<>1 then stop
    ResumeHistoryArtwork()
end sub
sub ArrangeHistoryArtworkOverlay()
    ArrangeHistoryArtwork()
    m.rawItems=[MakeRow("a",1),MakeRow("b",1)]
    m.items=[] : m.items.Append(m.rawItems)
    m.historyRenderScope=m.scope : m.historyScopeNeedsReload=false
    m.storage=FormatJson(m.rawItems) : m.historyStorageViewSnapshot=m.storage
    m.top.showSettings=false : m.top.deferLibraryActivation=false
    m.homeScreen={visible:true,focusCount:0,SetFocus:OverlayFocus}
    m.settingsScreen={requestId:-2,visible:false,focusCount:0,SetFocus:OverlayFocus,IsSameNode:SameTask}
    m.debugScreen={visible:false}
    m.homeResumePending=false
end sub
sub CheckHistoryArtworkOverlay()
    ArrangeHistoryArtworkOverlay()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    channels=[{channelCode:"a",id:"a",showIconUrl:"https://fixture.invalid/a.png?sig=synthetic"}]
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    OnShowSettings(FixtureEvent(m.settingsScreen,true))
    check_value("Opening Settings retires signed art without new request",true,m.rawItems[0].posterUrl=invalid and m.requests.Count()=1 and m.settingsScreen.visible)
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    check_value("Owned return restarts artwork after focus",true,m.requests.Count()=2 and m.homeScreen.focusCount=1 and not m.settingsScreen.visible)
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    ResumeHistoryArtwork()
    check_value("Duplicate return does not duplicate a current request",2,m.requests.Count())
    ArrangeHistoryArtworkOverlay()
    StartHistoryArtworkHydration()
    first=m.requests[0]
    OnShowSettings(FixtureEvent(m.settingsScreen,true))
    m.storage=FormatJson([MakeRow("new",1)])
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    OnHistoryArtworkResponse(FixtureEvent(first,{channelList:channels}))
    check_value("Changed persisted rows reject predecessor response",true,m.requests.Count()=2 and m.rawItems[0].channelCode="new" and m.rawItems[0].posterUrl=invalid and first.control="STOP")
    ArrangeHistoryArtworkOverlay()
    OnShowSettings(FixtureEvent(m.settingsScreen,true))
    m.now=1120
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    check_value("Expired category cache prevents restart",0,m.requests.Count())
    ArrangeHistoryArtworkOverlay()
    OnShowSettings(FixtureEvent(m.settingsScreen,true))
    m.context="next-provider"
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    check_value("Different context prevents restart using predecessor cache",0,m.requests.Count())
    ArrangeHistoryArtworkOverlay()
    OnShowSettings(FixtureEvent(m.settingsScreen,true))
    m.navIdx=1
    OnSettingsAction(FixtureEvent(m.settingsScreen,"close"))
    check_value("Other section does not initiate History request",0,m.requests.Count())
end sub

sub ColdHistorySetup()
    ArrangeHistoryArtwork()
    m.catCache=invalid : m.liveCatalogCacheStamps=invalid
    m.NAV[1].rootCol=76175
    m.rawItems=[MakeRow("a",1),MakeRow("b",1),MakeRow("adult",5)]
    m.items=[] : m.items.Append(m.rawItems)
end sub
sub CheckHistoryArtworkCold()
    ColdHistorySetup()
    StartHistoryArtworkHydration()
    allocated=m.requests.Count()=1
    check_value("Cold History requests provider columns first",true,allocated and m.requests[0].operation="columns" and m.requests[0].column=76175)
    if allocated
        first=m.requests[0]
        OnHistoryArtworkResponse(FixtureEvent(first,{childColumnList:[{id:1,name:"News"},{id:5,name:"18 Adult"}]}))
        check_value("Fresh cold categories authorize only public exact column",true,m.requests.Count()=2 and m.requests[1].operation="channels" and m.requests[1].column=1)
        if m.requests.Count()=2
            OnHistoryArtworkResponse(FixtureEvent(m.requests[1],{channelList:[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/a.png?sig=synthetic"},{channelCode:"b",id:"b",posterUrl:"https://fixture.invalid/b.png"}]}))
        end if
        check_value("Cold results hydrate exact visual rows and never restricted category",true,m.rawItems[0].posterUrl<>invalid and m.rawItems[1].posterUrl<>invalid and m.rawItems[2].posterUrl=invalid)
        check_value("Cold signed art remains transient",invalid,ProjectHistoryDescriptor(m.rawItems[0],"live",m.scope).posterUrl)
        timer=m.historyArtworkOwner.timer
        OnHistoryArtworkDeadline(FixtureEvent(timer,true))
        check_value("Cold deadline retires artwork",true,m.rawItems[0].posterUrl=invalid and m.historyArtworkOwner=invalid)
    end if
    ColdHistorySetup()
    StartHistoryArtworkHydration()
    if m.requests.Count()=1
        first=m.requests[0]
        m.context="replacement"
        OnHistoryArtworkResponse(FixtureEvent(first,{childColumnList:[{id:1,name:"News"}]}))
        check_value("Cold response from replaced provider cannot allocate channels",true,m.requests.Count()=1 and first.control="STOP" and m.parses=0)
    end if
    ColdHistorySetup()
    StartHistoryArtworkHydration()
    if m.requests.Count()=1
        first=m.requests[0]
        OnHistoryArtworkResponse(FixtureEvent(first,{childColumnList:[{id:1,name:"News"}],list:[{id:1,name:"Other"}]}))
        check_value("Conflicting cold category aliases reject before channel lookup",true,m.requests.Count()=1 and m.historyArtworkOwner=invalid)
    end if
end sub

sub VodHistorySetup(episode as Boolean)
    ArrangeHistoryArtwork()
    m.catCache=invalid : m.liveCatalogCacheStamps=invalid
    row={_historyKind:"vod",_historyScope:m.scope,contentId:"title",name:"Fixture title",type:"1",_historySeriesMode:episode}
    if episode then row._historySeriesContentId="parent"
    m.rawItems=[row] : m.items=[] : m.items.Append(m.rawItems)
end sub
sub CheckHistoryArtworkVod()
    if IncludeHistoryIdentityAlias() then CheckHistoryIdentityAlias()
    VodHistorySetup(false)
    StartHistoryArtworkHydration()
    allocated=m.requests.Count()=1
    check_value("Cold VOD requests exact detail without requiring Live categories",true,allocated and m.requests[0].operation="itemData" and m.requests[0].contentId="title" and m.requests[0].itemType="1")
    if allocated
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{assetData:{contentId:"title",posterUrl:"https://fixture.invalid/movie.jpg?sig=synthetic"}}))
        check_value("Exact VOD artwork hydrates presentation rows",true,m.rawItems[0].posterUrl<>invalid and m.items[0].posterUrl=m.rawItems[0].posterUrl and m.renders=1)
        check_value("VOD signed art does not enter history storage",invalid,ProjectHistoryDescriptor(m.rawItems[0],"vod",m.scope).posterUrl)
        RetireHistoryArtwork()
        check_value("VOD retirement removes owned transient URI",invalid,m.rawItems[0].posterUrl)
    end if
    if allocated
        VodHistorySetup(false)
        m.NAV[1].rootCol=76175
        m.rawItems.Push(MakeRow("live",1))
        StartHistoryArtworkHydration()
        first=m.requests[0]
        OnHistoryArtworkResponse(FixtureEvent(first,{childColumnList:"bad"}))
        check_value("A failed optional Live category response does not block VOD",true,m.requests.Count()=2 and m.requests[1].operation="itemData")
        VodHistorySetup(false)
        for each id in ["second","third","fourth"]
            row={_historyKind:"vod",_historyScope:m.scope,contentId:id,type:"1"}
            m.rawItems.Push(row)
        end for
        StartHistoryArtworkHydration()
        for i=0 to 3
            if m.requests.Count()>i then OnHistoryArtworkError(FixtureEvent(m.requests[i],"timeout"))
        end for
        check_value("VOD artwork queue completes four unique attempts without retry",true,m.requests.Count()=4 and m.historyArtworkOwner=invalid)
    end if
    for each kind in ["foreign","scope","locked","provider","type","parent-mismatch","parent-absent","parent-match"]
        episode=Instr(1,kind,"parent-")=1
        VodHistorySetup(episode)
        StartHistoryArtworkHydration()
        if m.requests.Count()=1
            data={contentId:"title",posterUrl:"https://fixture.invalid/movie.jpg?sig=synthetic"}
            if kind="foreign" then data.contentId="different"
            if kind="scope" then data._historyScope="v1:"+String(64,"b")
            if kind="locked" then data.restricted=true
            if kind="type" then data.type="0"
            if kind="provider" then m.changeOnParse=true
            if kind="parent-mismatch" then data.seasonId="different"
            if kind="parent-match" then data.seasonId="parent"
            OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{assetData:data}))
            check_value("VOD current identity and parent admission "+kind,kind="parent-match",m.rawItems[0].posterUrl<>invalid)
        end if
    end for
end sub

sub CheckHistoryArtworkTypeChange()
    for each mode in ["changed","lost","fallback"]
        VodHistorySetup(false)
        if mode="fallback" then m.rawItems[0].Delete("type")
        StartHistoryArtworkHydration()
        if m.requests.Count()=1
            if mode="changed" then m.rawItems[0].type="0"
            if mode="lost" then m.rawItems[0].Delete("type")
            OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{assetData:{contentId:"title",type:"1",posterUrl:"https://fixture.invalid/late.jpg"}}))
            check_value("VOD item type remains owned at application "+mode,mode="fallback",m.rawItems[0].posterUrl<>invalid)
        end if
    end for
end sub

sub CheckHistoryIdentityAlias()
    check_value("Observed integer alias is admitted without unrelated types",true,HistoryDescriptorIdentityType("roInteger") and not HistoryDescriptorIdentityType("Float") and not HistoryDescriptorIdentityType("Boolean"))
    boxed=CreateObject("roInt") : boxed.SetInt(17)
    check_value("History boxed identity survives projection", "17",HistoryDescriptorId(boxed))
    check_value("History malformed identities remain rejected",true,HistoryDescriptorId(1!)=invalid and HistoryDescriptorId(true)=invalid and HistoryDescriptorId(invalid)=invalid and HistoryDescriptorId("a/b")=invalid)
end sub

sub CheckHistoryArtworkEnvelope()
    ArrangeHistoryArtwork()
    StartHistoryArtworkHydration()
    OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{_historyScope:"v1:"+String(64,"b"),channelList:[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/a.png"}]}))
    check_value("Reject foreign Live envelope before image assignment",invalid,m.rawItems[0].posterUrl)
    for each kind in ["outer-type","outer-parent","query-control","query-del","valid"]
        VodHistorySetup(kind="outer-parent")
        StartHistoryArtworkHydration()
        uri="https://fixture.invalid/movie.jpg?sig=synthetic"
        response={assetData:{contentId:"title",type:"1",posterUrl:uri}}
        if kind="outer-type" then response.type="0"
        if kind="outer-parent"
            response.assetData.seasonId="parent"
            response.seasonId="different"
        end if
        if kind="query-control" then response.assetData.posterUrl="https://fixture.invalid/movie.jpg?sig="+Chr(1)+"synthetic"
        if kind="query-del" then response.assetData.posterUrl="https://fixture.invalid/movie.jpg?sig="+Chr(127)+"synthetic"
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],response))
        if kind="valid"
            check_value("Legitimate signed query remains exactly unchanged",uri,m.rawItems[0].posterUrl)
        else
            check_value("Reject malformed or conflicting envelope "+kind,true,m.rawItems[0].posterUrl=invalid)
        end if
    end for
end sub

sub CheckHistoryArtworkQueue()
    VodHistorySetup(false)
    for i=2 to 7
        m.rawItems.Push({_historyKind:"vod",_historyScope:m.scope,contentId:"title-"+i.ToStr(),type:"1"})
    end for
    StartHistoryArtworkHydration()
    for i=0 to 6
        if m.requests.Count()>i
            task=m.requests[i]
            if i=1
                OnHistoryArtworkError(FixtureEvent(task,"timeout"))
                OnHistoryArtworkError(FixtureEvent(task,"duplicate timeout"))
            else
                OnHistoryArtworkResponse(FixtureEvent(task,{assetData:{contentId:task.contentId,type:"1",posterUrl:"https://fixture.invalid/owned.jpg"}}))
            end if
        end if
    end for
    complete=m.requests.Count()=7 and m.rawItems[0].posterUrl<>invalid and m.rawItems[1].posterUrl=invalid and m.rawItems[6].posterUrl<>invalid
    check_value("All seven visible history entries attempted once despite failure",true,complete)
    if m.historyArtworkOwner<>invalid then RetireHistoryArtwork()
    VodHistorySetup(false)
    for i=2 to 12
        m.rawItems.Push({_historyKind:"vod",_historyScope:m.scope,contentId:"title-"+i.ToStr(),type:"1"})
    end for
    StartHistoryArtworkHydration()
    for i=0 to 11
        if m.requests.Count()>i then OnHistoryArtworkError(FixtureEvent(m.requests[i],"timeout"))
    end for
    check_value("Queue never exceeds ten-row history window even on failures",true,m.requests.Count()=10 and m.historyArtworkOwner=invalid)
    ArrangeHistoryArtwork()
    m.rawItems=[]
    m.catCache.vivo=[]
    for i=1 to 6
        m.rawItems.Push(MakeRow("live-"+i.ToStr(),i))
        m.catCache.vivo.Push({id:i,name:"Public "+i.ToStr()})
    end for
    StartHistoryArtworkHydration()
    for i=0 to 5
        if m.requests.Count()>i
            task=m.requests[i]
            code="live-"+task.column.ToStr()
            if i=2
                OnHistoryArtworkError(FixtureEvent(task,"timeout"))
            else
                OnHistoryArtworkResponse(FixtureEvent(task,{channelList:[{channelCode:code,id:code,posterUrl:"https://fixture.invalid/logo.png"}]}))
            end if
        end if
    end for
    check_value("All six distinct Live columns advance past first batch",true,m.requests.Count()=6 and m.rawItems[5].posterUrl<>invalid and m.rawItems[2].posterUrl=invalid)
end sub

sub CheckHistoryArtworkOwnedEnvelope()
    for each mode in ["outer-id","outer-parent","both-absent","conflicting-id","conflicting-parent","missing-parent"]
        episode = mode = "outer-parent" or mode = "conflicting-parent" or mode = "missing-parent"
        VodHistorySetup(episode)
        StartHistoryArtworkHydration()
        uri = "https://fixture.invalid/owned.jpg?sig=synthetic"
        response = {assetData:{posterUrl:uri}}
        if mode = "outer-id" or episode then response.contentId = "title"
        if mode = "outer-parent" or mode = "conflicting-parent" then response.seasonId = "parent"
        if mode = "conflicting-id"
            response.contentId = "title"
            response.assetData.contentId = "different"
        end if
        if mode = "conflicting-parent" then response.assetData.seasonId = "different"
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],response))
        accepted = mode = "outer-id" or mode = "outer-parent"
        check_value("Owned envelope identity and parent "+mode,accepted,m.rawItems[0].posterUrl=uri)
        if accepted then check_value("Owned envelope signed artwork stays transient "+mode,invalid,ProjectHistoryDescriptor(m.rawItems[0],"vod",m.scope).posterUrl)
    end for
end sub

sub CheckHistoryArtworkOuterPresentation()
    outerUri="https://fixture.invalid/outer.jpg?sig=synthetic"
    innerUri="https://fixture.invalid/inner.jpg?sig=synthetic"
    for each mode in ["movie","episode","inner-priority","outer-no-id","outer-no-parent","wrong-parent","foreign","unsafe"]
        episode=mode="episode" or mode="outer-no-parent" or mode="wrong-parent"
        VodHistorySetup(episode)
        StartHistoryArtworkHydration()
        response={contentId:"title",posterUrl:outerUri,assetData:{contentId:"title"}}
        if episode
            response.seasonId="parent"
            response.assetData.seriesContentId="parent"
        end if
        if mode="inner-priority" then response.assetData.posterUrl=innerUri
        if mode="outer-no-id" then response.Delete("contentId")
        if mode="outer-no-parent" then response.Delete("seasonId")
        if mode="wrong-parent" then response.seasonId="other"
        if mode="foreign" then response._historyScope="v1:"+String(64,"b")
        if mode="unsafe" then response.posterUrl="https://fixture.invalid/video.m3u8?sig=synthetic"
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],response))
        expected=invalid
        if mode="movie" or mode="episode" then expected=outerUri
        if mode="inner-priority" then expected=innerUri
        check_value("Exact outer artwork presentation "+mode,expected,m.rawItems[0].posterUrl)
        if expected<>invalid
            check_value("Outer artwork stays out of persisted descriptor "+mode,invalid,ProjectHistoryDescriptor(m.rawItems[0],"vod",m.scope).posterUrl)
            RetireHistoryArtwork()
            check_value("Owner retirement removes only hydrated artwork "+mode,invalid,m.rawItems[0].posterUrl)
        end if
    end for
end sub

sub CheckHistoryArtworkParentPair()
    VodHistorySetup(true)
    first=m.rawItems[0]
    second=ParseJson(FormatJson(first))
    second._historySeriesContentId="other-parent"
    m.rawItems.Push(second)
    m.items.Append([second])
    StartHistoryArtworkHydration()
    started=m.requests.Count()=1
    check_value("Distinct explicit episode parents admit a bounded artwork request",true,started)
    if started
        uri="https://fixture.invalid/first.jpg?sig=synthetic"
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{assetData:{contentId:"title",seasonId:"parent",posterUrl:uri}}))
    end if
    check_value("Exact parent response decorates only its own episode",true,first.posterUrl="https://fixture.invalid/first.jpg?sig=synthetic" and second.posterUrl=invalid)
    if m.requests.Count()=2
        OnHistoryArtworkResponse(FixtureEvent(m.requests[1],{assetData:{contentId:"title",seasonId:"parent",posterUrl:"https://fixture.invalid/wrong.jpg"}}))
    end if
    check_value("Other parent request cannot borrow verified sibling artwork",true,m.requests.Count()=2 and second.posterUrl=invalid and first.posterUrl="https://fixture.invalid/first.jpg?sig=synthetic")
    check_value("Signed episode artwork remains absent from durable descriptor",invalid,ProjectHistoryDescriptor(first,"vod",m.scope).posterUrl)
    RetireHistoryArtwork()
    check_value("Retirement and descriptor preserve transient-only artwork",true,first.posterUrl=invalid and second.posterUrl=invalid)

    VodHistorySetup(true)
    first=m.rawItems[0]
    second=ParseJson(FormatJson(first))
    second._historySeriesContentId="other-parent"
    m.rawItems.Push(second)
    StartHistoryArtworkHydration()
    if m.requests.Count()=1
        OnHistoryArtworkResponse(FixtureEvent(m.requests[0],{assetData:{contentId:"title",seasonId:"parent",posterUrl:"https://fixture.invalid/first.jpg?sig=synthetic"}}))
    end if
    if m.requests.Count()=2
        OnHistoryArtworkResponse(FixtureEvent(m.requests[1],{assetData:{contentId:"title",seasonId:"other-parent",posterUrl:"https://fixture.invalid/second.jpg?sig=synthetic"}}))
    end if
    check_value("Both explicit parent responses can independently decorate their episodes",true,m.requests.Count()=2 and first.posterUrl="https://fixture.invalid/first.jpg?sig=synthetic" and second.posterUrl="https://fixture.invalid/second.jpg?sig=synthetic")

    for each mode in ["duplicate","unknown-parent","movie-alias"]
        VodHistorySetup(true)
        second=ParseJson(FormatJson(m.rawItems[0]))
        if mode="unknown-parent" then second.Delete("_historySeriesContentId")
        if mode="movie-alias"
            second._historySeriesMode=false
            second.Delete("_historySeriesContentId")
        end if
        m.rawItems.Push(second)
        StartHistoryArtworkHydration()
        check_value("Ambiguous shared episode ID rejects artwork request: "+mode,0,m.requests.Count())
    end for
end sub
