function FakeInventoryRegistry() as Object
    return m.registry
end function
function InventoryPrefExists(key as String) as Boolean
    return key = "audio_language"
end function
function InventoryPrefRead(key as String) as String
    return m.mode
end function
function HasAudioInventoryField(field as String) as Boolean
    return m.DoesExist(field)
end function
sub FlashAV(message as String)
    m.notice = message
end sub
sub RenderPlayerMenu()
    if m.renders = invalid then m.renders = 0
    m.renders++
end sub
sub PlayVodUrlAt(index as Integer)
    m.routeWrites++
    m.routeIndex = index
end sub
function SameInventoryVideo(other as Object) as Boolean
    return m.id = other.id
end function
function InventoryNoticeNode() as Object
    return m.node
end function
function InventoryNoticeInfo() as Object
    return {playbackNoticeEpoch:m.epoch}
end function
function InventoryNoticeData() as String
    return m.value
end function
function InventoryNotice(node as Object,epoch as Integer,value as String) as Object
    return {node:node,epoch:epoch,value:value,GetRoSGNode:InventoryNoticeNode,
        GetInfo:InventoryNoticeInfo,GetData:InventoryNoticeData}
end function
function ActiveInventoryId(items as Object) as String
    active = ""
    for each row in items
        if row.active = true
            if active <> "" then return "ambiguous"
            active = row.trackId
        end if
    end for
    return active
end function
sub Main()
    m.failures = 0
    m.registry = {Exists:InventoryPrefExists,Read:InventoryPrefRead}
    m.osdMode = "vod"
    m.top = {vodContentId:"title",vodSeriesContentId:"season"}
    m.vodGen = 3 : m.audioMenuPlaybackSerial = 7
    m.vodPlaybackState = "PLAYBACK_PLAYING" : m.vodSourceInstalled = true
    m.currentAudioTrackHasNoticeEpoch = true
    m.video = {id:1,IsSameNode:SameInventoryVideo,HasField:HasAudioInventoryField,
        content:{},state:"playing",position:90,playbackNoticeEpoch:7,
        currentAudioTrack:"other",audioTrack:"other",
        availableAudioTracks:[{Track:"por",Language:"por"},{Track:"spa",Language:"spa"},
            {Track:"eng",Language:"eng"},{Track:"jpn",Language:"jpn"},
            {Track:"unknown",Language:"und"},{Track:"shared",Language:"fra"},{Track:"shared",Language:"deu"}]}
    for each mode in ["spanish","english"]
        m.registry.mode = mode
        m.video.currentAudioTrack = "other" : m.video.audioTrack = "other"
        m.manualAudioSet = false : m.autoAudioPicked = false
        AutoSelectSpanishAudio()
        rows = GetAudioChoices()
        check_value(mode + ": preference does not filter five uniquely identified native rows", true, rows.Count() = 5 and rows[0].label = "Portugués" and rows[1].label = "Español" and rows[2].label = "Inglés" and rows[3].label = "Japonés" and rows[4].trackId = "unknown")
        check_value(mode + ": automatic request is not a current-track confirmation", true, ActiveInventoryId(rows) = "" and m.video.audioTrack <> "other")
        for each row in rows
            m.video.currentAudioTrack = "other"
            ApplyAudioChoice(row)
            requested = m.video.audioTrack = row.trackId and ActiveInventoryId(GetAudioChoices()) = ""
            m.video.currentAudioTrack = row.trackId
            OnCurrentAudioTrack(InventoryNotice(m.video,7,row.trackId))
            check_value(mode + ": explicit request and effective ID " + row.trackId, true, requested and ActiveInventoryId(GetAudioChoices()) = row.trackId)
        end for
    end for
    CheckTsInventory()
    if CheckBoxedTsIndex() then CheckTsIndexRepresentations()
    if CheckSameLanguageChoices() then CheckEqualLanguageInventory()
    if CheckProvisionalInventory() then CheckEmptyInventoryRetainsRows()
    if CheckLiveNativeInventory() then CheckLiveNativeAudioInventory()
    if CheckAudioTerminalInventory() then CheckRetiredAudioInventory()
    print "FAILURES=";m.failures
end sub

sub CheckTsInventory()
    m.video.availableAudioTracks = [{Track:"proxy",Language:"und"}]
    m.video.currentAudioTrack = "proxy"
    m.tsSelectable = true
    m.playingBridge = false
    m.tsAudioTracks = [{idx:0,pid:101,lang:"por"},{idx:1,pid:102,lang:"spa"},
        {idx:2,pid:103,lang:"eng"},{idx:3,pid:104,lang:"jpn"},{idx:4,pid:105,lang:"und"},
        {idx:5,pid:106,lang:"fra"},{idx:6,pid:106,lang:"deu"}]
    m.tsActiveAudioIdx = 1
    m.vodUrlIdx = 2
    m.routeWrites = 0
    rows = GetAudioChoices()
    check_value("TS roster preserves four unique languages and unknown, omits duplicate PID", true, rows.Count() = 5 and rows[0].idx = 0 and rows[1].idx = 1 and rows[2].idx = 2 and rows[3].idx = 3 and rows[4].idx = 4)
    check_value("Unknown TS PID has a neutral selectable label", "Audio 5 (Pista 5)", rows[4].label)
    ApplyAudioChoice(rows[3])
    check_value("Manual Japanese TS request preserves index and resume position without claiming current language", true, m.routeWrites = 1 and m.routeIndex = 2 and m.vodTargetAudioIdx = 3 and m.pendingVodSeek = 90 and m.notice = "Audio solicitado: Japonés (Pista 4)")
    ApplyAudioChoice({kind:"tsidx",idx:5,label:"Francés"})
    check_value("Ambiguous TS PID cannot start a manual route", 1, m.routeWrites)
end sub

sub CheckEqualLanguageInventory()
    m.tsSelectable = false
    m.video.availableAudioTracks = [{Track:"spa-a",Language:"spa"},{Track:"spa-b",Language:"spa"},{Track:"eng",Language:"eng"},{Track:"por",Language:"por"}]
    m.video.currentAudioTrack = "spa-b"
    rows = GetAudioChoices()
    check_value("Two distinct Spanish audio tracks retain independent selectable IDs", true, rows.Count() = 4 and rows[0].trackId = "spa-a" and rows[1].trackId = "spa-b" and ActiveInventoryId(rows) = "spa-b")
    check_value("Equal language track labels are distinguishable without invented locale", true, rows[0].label = "Español · Pista 1" and rows[1].label = "Español · Pista 2")
    check_value("Recognized English and Portuguese use Spanish display labels", true, rows[2].label = "Inglés" and rows[3].label = "Portugués")
    ApplyAudioChoice(rows[0])
    check_value("Track request does not claim effective selection until confirmation", true, m.video.audioTrack = "spa-a" and ActiveInventoryId(GetAudioChoices()) = "spa-b")
    m.video.currentAudioTrack = "spa-a"
    check_value("Actual track identity changes active marker", "spa-a", ActiveInventoryId(GetAudioChoices()))
end sub

sub CheckEmptyInventoryRetainsRows()
    m.tsSelectable = false
    m.video.availableAudioTracks = [{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}]
    m.video.currentAudioTrack = "spa"
    rows = GetAudioChoices()
    check_value("Verified native roster exposes two tracks", true, rows.Count() = 2 and rows[0].active)
    m.video.availableAudioTracks = []
    rows = GetAudioChoices()
    check_value("Transient empty roster retains two pending choices without active claims", true, rows.Count() = 2 and rows[0].kind = "pending" and rows[1].kind = "pending" and not rows[0].active and not rows[1].active)
    oldRequest = m.video.audioTrack
    if rows.Count() > 1 then ApplyAudioChoice(rows[1])
    check_value("Pending native row cannot submit an audio choice", oldRequest, m.video.audioTrack)
    m.video.availableAudioTracks = [{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}]
    m.video.currentAudioTrack = "eng"
    rows = GetAudioChoices()
    check_value("Restored current roster confirms effective track", "eng", ActiveInventoryId(rows))
    m.audioMenuPlaybackSerial++
    m.video.availableAudioTracks = []
    rows = GetAudioChoices()
    check_value("Successor attempt cannot reuse previous native track rows", true, rows.Count() = 1 and rows[0].kind <> "pending")
end sub

sub CheckLiveNativeAudioInventory()
    m.osdMode = "live"
    m.acceptLiveVideoEvents = true
    m.nativeAudioPreference = invalid
    m.tsSelectable = false
    m.video.availableAudioTracks = [{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}]
    m.video.currentAudioTrack = ""
    m.video.audioTrack = ""
    check_value("Live roster without an effective report does not invent an active first track", "", ActiveInventoryId(GetAudioChoices()))
    m.video.audioTrack = "spa"
    check_value("Live requested track is not an effective report", "", ActiveInventoryId(GetAudioChoices()))
    m.video.currentAudioTrack = "spa"
    ApplyAudioChoice(GetAudioChoices()[1])
    check_value("Live manual request reports pending while retaining effective track", true, m.video.audioTrack = "eng" and ActiveInventoryId(GetAudioChoices()) = "spa" and m.notice = "Audio solicitado: Inglés")
    m.menuOpen = true
    m.renders = 0
    m.video.currentAudioTrack = "eng"
    OnCurrentAudioTrack(InventoryNotice(m.video,6,"eng"))
    check_value("Live prior epoch cannot refresh the current menu", 0, m.renders)
    OnCurrentAudioTrack(InventoryNotice(m.video,7,"spa"))
    check_value("Live superseded scalar cannot refresh the current menu", 0, m.renders)
    OnCurrentAudioTrack(InventoryNotice(m.video,7,"eng"))
    check_value("Live effective report refreshes menu and confirms only matching identity", true, m.renders = 1 and ActiveInventoryId(GetAudioChoices()) = "eng")
    stale = GetAudioChoices()[0]
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"}]
    ApplyAudioChoice(stale)
    check_value("Removed Live menu identity does not dispatch to renderer", "eng", m.video.audioTrack)
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"},{Track:"spa",Language:"fra"}]
    rows = GetAudioChoices()
    check_value("Ambiguous Live ID is excluded instead of first-match selection", true, rows.Count() = 1 and rows[0].trackId = "eng")
    ApplyAudioChoice(stale)
    check_value("Ambiguous Live identity does not dispatch to renderer", "eng", m.video.audioTrack)
    m.video.availableAudioTracks = [{Track:"eng",Language:"eng"},{Track:"spa",Language:"spa"}]
    m.acceptLiveVideoEvents = false
    rows = GetAudioChoices()
    check_value("Retired Live source exposes only pending inventory", true, rows.Count() = 1 and rows[0].kind = "pending" and not rows[0].active)
    ApplyAudioChoice(stale)
    check_value("Retired Live renderer cannot receive track request", "eng", m.video.audioTrack)
    m.renders = 0
    OnAvailableAudioTracks(InventoryNotice(m.video,7,""))
    check_value("Retired Live inventory notice cannot refresh menu", 0, m.renders)
end sub


sub CheckRetiredAudioInventory()
    m.osdMode="vod"
    m.registry.mode="english"
    m.tsSelectable=false
    m.vodSourceInstalled=true
    m.video.content={}
    m.video.availableAudioTracks=[{Track:"spa",Language:"spa"},{Track:"eng",Language:"eng"}]
    m.video.state="playing"
    for each state in ["PLAYBACK_FAILED","PLAYBACK_FINISHED","PLAYBACK_CANCELLED"]
        m.vodPlaybackState=state
        m.video.audioTrack="spa"
        m.video.currentAudioTrack="spa"
        m.manualAudioSet=false
        m.autoAudioPicked=false
        AutoSelectSpanishAudio()
        rows=GetAudioChoices()
        check_value("Terminal controller offers no effective or selectable audio: "+state,true,rows.Count()=1 and rows[0].kind="unavailable" and not rows[0].active)
        check_value("Terminal controller cannot select automatic English: "+state,"spa",m.video.audioTrack)
    end for
    m.vodPlaybackState="PLAYBACK_PLAYING"
    for each state in ["error","finished","stopped"]
        m.video.state=state
        m.video.audioTrack="spa"
        m.video.currentAudioTrack="spa"
        m.manualAudioSet=false
        m.autoAudioPicked=false
        AutoSelectSpanishAudio()
        rows=GetAudioChoices()
        check_value("Retired renderer offers no effective audio: "+state,true,rows.Count()=1 and rows[0].kind="unavailable" and not rows[0].active)
        check_value("Retired renderer cannot select automatic English: "+state,"spa",m.video.audioTrack)
    end for
    m.video.state="playing"
    m.autoAudioPicked=false
    AutoSelectSpanishAudio()
    rows=GetAudioChoices()
    check_value("Current renderer remains selectable and requests English",true,m.video.audioTrack="eng" and ActiveInventoryId(rows)="spa")
end sub

sub CheckTsIndexRepresentations()
    boxed=CreateObject("roInt"):boxed.SetInt(2)
    before=m.routeWrites
    ApplyAudioChoice({kind:"tsidx",idx:boxed,label:"English"})
    check_value("Boxed TS index changes route with confirmed resume minute",true,m.routeWrites=before+1 and m.vodTargetAudioIdx=2 and Type(m.vodTargetAudioIdx)="Integer" and m.pendingVodSeek=90)
    for each bad in [-1,7,"2",2.0,true,{},2&]
        ApplyAudioChoice({kind:"tsidx",idx:bad,label:"Invalid"})
    end for
    check_value("Malformed TS index cannot alter selected route",true,m.routeWrites=before+1 and m.vodTargetAudioIdx=2 and m.pendingVodSeek=90)
end sub
