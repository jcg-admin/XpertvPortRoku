sub IgnoreProxyRemoval(field as String)
end sub
function SafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
function match_proxy(other as Object) as Boolean
    return m.id = other.id
end function
function source_node() as Object
    return m.node
end function
function state_data() as String
    return m.data
end function
sub PlayUrl(url as String, headers as Object)
    m.routes.Push({url:url, selected:headers.fixture})
    m.video.playbackNoticeEpoch = m.video.playbackNoticeEpoch + 1
end sub
function IsFormatError() as Boolean
    return false
end function
sub CapturePlaybackError()
end sub
function TryNextVodVariant(reason as String) as Boolean
    return false
end function
sub SetVodPlaybackState(state as String)
    m.vodPlaybackState = state
end sub
sub PlayVodUrlAt(index as Integer)
    m.hostStarts.Push(index)
end sub
sub AutoSelectSpanishAudio()
end sub
sub UpdateVodOsdMeta()
end sub
function CurPos() as Integer
    return 0
end function
sub UpdateVodProgress(position as Integer)
end sub
sub RenderPlayerMenu()
end sub
sub ShowOSD()
end sub

function NoticeContext() as Object
    return {playbacknoticeepoch:m.epoch}
end function
function IsReadable() as Boolean
    return true
end function
function Receive(bytes as Dynamic, offset as Integer, size as Integer) as Integer
    return 1
end function
sub Close()
end sub
function SendManifest(client as Object, body as String) as Boolean
    m.servedBody = body
    return true
end function
sub Main()
    m.failures = 0
    m.osdMode = "live"
    m.acceptLiveVideoEvents = true
    m.liveGen = 11
    m.videoStateHasNoticeEpoch = true
    m.playStartedAt = 0
    m.playingVod = false
    m.video = {id:"active-video",IsSameNode:match_proxy,state:"error", content:{},playbackNoticeEpoch:1}
    lf = Chr(10)
    recoveryKinds = ["master", "missing_map", "fresh_media", "new_promotion", "different_video_url", "ambiguous_url"]
    if CheckWarmRelativeRefresh() then recoveryKinds.Push("relative_refresh")
    for each kind in recoveryKinds
        ResetWindow()
        m.top = {id:"proxy", generation:11, control:"RUN",UnobserveField:IgnoreProxyRemoval}
        m.proxyTask = m.top
        m.video.playbackNoticeEpoch = 1
        m.video.content = {url:"http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"}
        if kind = "different_video_url" then m.video.content.url = "https://nonproxy.invalid/direct"
        m.buf = invalid
        m.hits = 0
        m.playerTop = {state:"error"}
        head = "https://earlier.invalid/video"
        m.liveBackupUrls = [head,m.secondary]
        m.liveBackupHeaders = [{fixture:"earlier"},{fixture:"active"}]
        m.candHeaders = [{fixture:"primary"},{fixture:"active"}]
        if kind = "missing_map" then m.liveBackupHeaders[1] = invalid
        if kind = "ambiguous_url"
            m.liveBackupUrls.Push(m.secondary)
            m.liveBackupHeaders.Push({fixture:"different"})
        end if
        m.routes = []
        m.streamHeaders = {fixture:"primary"}
        client = {IsReadable:IsReadable,Receive:Receive,Close:Close}
        m.first = MediaPlaylist("7")
        ServeOne(client)
        m.first = ""
        m.second = MediaPlaylist("8")
        ServeOne(client)
        check_value(kind + ": backup got promoted by real TS ingestion", true, m.candIdx = 1 and m.srcUrl = m.secondary)
        m.second = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=1200000" + lf + "video/low.m3u8" + lf
        if kind = "relative_refresh" then m.second = MediaPlaylist("9").Replace("https://media.invalid/", "")
        ServeOne(client)
        if kind = "relative_refresh"
            check_value("A relative refresh keeps the absolute window without issuing immediate handoff", true, Instr(1,m.servedBody,"https://media.invalid/live_8.ts") > 0 and Instr(1,m.servedBody,"live_9.ts") = 0 and m.nextIdx = 2 and m.top.error = invalid)
        else
            check_value(kind + ": master served the retained window", true, Instr(1,m.servedBody,"live_8.ts") > 0)
        end if
        if kind = "fresh_media"
            m.second = MediaPlaylist("9")
            ServeOne(client)
        end if
        if kind = "new_promotion"
            m.third = MediaPlaylist("9")
            newOrigin = "https://new.invalid/video"
            m.candUrls.Push(newOrigin)
            m.candHeaders.Push({fixture:"new"})
            m.liveBackupUrls.Push(newOrigin)
            m.liveBackupHeaders.Push({fixture:"new"})
            ServeOne(client)
        end if
        owner = m.top
        m.top = m.playerTop
        notice = {GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error",GetInfo:NoticeContext,epoch:1}
        OnVideoState(notice)
        selected = head + ":earlier"
        expectedRemaining = m.secondary
        if kind = "master" or kind = "relative_refresh"
            selected = m.secondary + ":active"
            expectedRemaining = head
        end if
        check_value(kind + ": native route keeps its own explicit pair", selected, m.routes[0].url + ":" + m.routes[0].selected)
        check_value(kind + ": only attempted route leaves pending queue", expectedRemaining, m.liveBackupUrls[0])
        check_value(kind + ": the proxy was retired", true, owner.control = "STOP" and m.proxyTask = invalid)
        OnVideoState(notice)
        check_value(kind + ": former epoch cannot relaunch", 1, m.routes.Count())
    end for
    ResetWindow()
    m.top = {id:"cold-alt", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval}
    owner = m.top
    m.proxyTask = owner
    m.lastDirectUrl = m.primary
    m.streamHeaders = {fixture:"primary"}
    nextUrl = "https://next.invalid/entry"
    m.liveBackupUrls = [m.secondary, nextUrl]
    m.liveBackupHeaders = [{fixture:"alternate"}, {fixture:"next"}]
    m.candHeaders = [m.streamHeaders,{fixture:"alternate"}]
    m.second = MediaPlaylist("8").Replace("https://media.invalid/", "")
    m.routes = []
    client = {IsReadable:IsReadable,Receive:Receive,Close:Close}
    ServeOne(client)
    check_value("Relative alternate is never exposed through loopback", true, m.servedBody = "" and owner.error = "relative_segments_require_native")
    if CheckPendingNativeHandoff()
        m.second = ""
        m.third = MediaPlaylist("9").Replace("https://media.invalid/", "")
        m.candUrls.Push("https://third.invalid/video")
        m.candHeaders.Push({fixture:"third"})
        requestCount = m.requests.Count()
        ServeOne(client)
        check_value("Repeated loopback request does not replace a pending native handoff", true, m.requests.Count() = requestCount and m.servedBody = "")
    end if
    foreign = {id:"old",generation:11,IsSameNode:match_proxy}
    OnProxyError({GetRoSGNode:source_node,node:foreign})
    owner.generation = 10
    OnProxyError({GetRoSGNode:source_node,node:owner})
    check_value("Foreign or stale proxy cannot trigger the alternate", 0, m.routes.Count())
    owner.generation = 11
    OnProxyError({GetRoSGNode:source_node,node:owner})
    check_value("Cold handoff gives Video the precise alternate URL and headers", m.secondary + ":alternate", m.routes[0].url + ":" + m.routes[0].selected)
    OnProxyError({GetRoSGNode:source_node,node:owner})
    check_value("The retired cold proxy cannot launch again", true, m.routes.Count() = 1 and owner.control = "STOP" and m.proxyTask = invalid)
    if CheckColdQueueConsumption()
        check_value("The attempted source leaves the queue with its headers", true, m.liveBackupUrls.Count() = 1 and m.liveBackupUrls[0] = nextUrl and m.liveBackupHeaders[0].fixture = "next")
        m.top = m.playerTop
        m.video.content = {url:m.secondary}
        notice = {GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error",GetInfo:NoticeContext,epoch:m.video.playbackNoticeEpoch}
        OnVideoState(notice)
        check_value("An error from the attempted source advances to the next pair", nextUrl + ":next", m.routes[1].url + ":" + m.routes[1].selected)
        OnVideoState(notice)
        check_value("The old video epoch cannot spend another source", 2, m.routes.Count())
        for each kind in ["ambiguous", "misaligned"]
            owner = {id:"guarded", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval, coldNativeRequest:{url:m.secondary, headers:{fixture:"alternate"}}}
            m.proxyTask = owner
            m.liveBackupUrls = [m.secondary, nextUrl]
            m.liveBackupHeaders = [{fixture:"alternate"}]
            if kind = "ambiguous"
                m.liveBackupUrls[1] = m.secondary
                m.liveBackupHeaders.Push({fixture:"second"})
            end if
            expectedHeaders = m.liveBackupHeaders.Count()
            OnProxyError({GetRoSGNode:source_node,node:owner})
            check_value(kind + ": no queue entry is consumed without a unique aligned pair", true, m.liveBackupUrls.Count() = 2 and m.liveBackupHeaders.Count() = expectedHeaders)
        end for
    end if
    if CheckWarmPrimary()
        m.coldNativeHandoffPending = false
        ResetWindow()
        m.top = {id:"warm-primary", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval}
        m.proxyTask = m.top
        m.candHeaders = [{fixture:"primary"}, {fixture:"absolute-backup"}]
        m.first = MediaPlaylist("7")
        m.second = ""
        ServeOne(client)
        initialBody = m.servedBody
        m.first = MediaPlaylist("8").Replace("https://media.invalid/", "")
        for attempt = 1 to 2
            ServeOne(client)
            check_value("Primary relative refresh cannot replace retained absolute media", true, m.servedBody = initialBody and m.nextIdx = 1)
            check_value("Primary retention does not claim an exact queued native recovery", true, m.top.nativeRecoveryUrl = "" and m.top.error = invalid and m.candIdx = 0)
        end for
        m.second = MediaPlaylist("9")
        ServeOne(client)
        check_value("Fresh absolute backup can advance the retained window", true, Instr(1,m.servedBody,"https://media.invalid/live_9.ts") > 0 and Instr(1,m.servedBody,"live_8.ts") = 0 and m.nextIdx = 2)
        check_value("Backup promotion preserves source and header identity", true, m.srcUrl = m.secondary and m.headers.fixture = "absolute-backup" and m.top.nativeRecoveryUrl = "")
    end if
    if CheckWarmPrimaryNative()
        ResetWindow()
        m.coldNativeHandoffPending = false
        primaryHeaders = {fixture:"primary"}
        owner = {id:"primary-native", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval, srcUrl:m.primary, headers:primaryHeaders}
        m.top = owner
        m.proxyTask = owner
        m.candHeaders = [primaryHeaders,{fixture:"inert"}]
        m.liveBackupUrls = []
        m.liveBackupHeaders = []
        m.routes = []
        m.first = MediaPlaylist("7")
        ServeOne(client)
        m.first = MediaPlaylist("8").Replace("https://media.invalid/", "")
        ServeOne(client)
        loopback = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"
        m.video.content = {url:loopback}
        m.video.state = "error"
        m.top = m.playerTop
        notice = {GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error",GetInfo:NoticeContext,epoch:m.video.playbackNoticeEpoch}
        owner.generation = 10
        OnVideoState(notice)
        owner.generation = 11
        notice.epoch = m.video.playbackNoticeEpoch - 1
        OnVideoState(notice)
        notice.epoch = m.video.playbackNoticeEpoch
        m.video.content.url = m.secondary
        OnVideoState(notice)
        check_value("Foreign generation, stale epoch and direct content do not consume primary", true, m.routes.Count() = 0 and m.proxyTask <> invalid)
        m.video.content.url = loopback
        OnVideoState(notice)
        launched = ""
        if m.routes.Count() > 0 then launched = m.routes[0].url + ":" + m.routes[0].selected
        check_value("Current loopback terminal error restarts primary natively with its own map", m.primary + ":primary", launched)
        check_value("Warm primary handoff revokes the proxy without spending any backup", true, owner.control = "STOP" and m.proxyTask = invalid and m.liveBackupUrls.Count() = 0)
        OnVideoState(notice)
        notice.epoch = m.video.playbackNoticeEpoch
        OnVideoState(notice)
        check_value("Duplicate and later native errors never relaunch primary", 1, m.routes.Count())
    end if
    if CheckPrimaryExhaustion()
        for each kind in ["last_alternate", "invalid_headers", "missing_flag"]
            ResetWindow()
            m.coldNativeHandoffPending = false
            primaryHeaders = {fixture:"primary"}
            owner = {id:"primary-exhaustion", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval, srcUrl:m.primary, headers:primaryHeaders}
            m.top = owner
            m.proxyTask = owner
            m.candHeaders = [primaryHeaders,{fixture:"alternate"}]
            m.liveBackupUrls = []
            m.liveBackupHeaders = []
            m.routes = []
            m.first = MediaPlaylist("7")
            ServeOne(client)
            m.first = MediaPlaylist("8").Replace("https://media.invalid/", "")
            ServeOne(client)
            check_value(kind + ": relative primary is marked before the terminal notice", true, owner.warmPrimaryNeedsNative = true)
            if kind = "last_alternate"
                m.liveBackupUrls.Push(m.secondary)
                m.liveBackupHeaders.Push({fixture:"alternate"})
            else if kind = "invalid_headers"
                owner.headers = "not-a-map"
            else
                owner.Delete("warmPrimaryNeedsNative")
            end if
            m.top = m.playerTop
            m.video.state = "error"
            m.video.content = {url:"http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"}
            notice = {GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error",GetInfo:NoticeContext,epoch:m.video.playbackNoticeEpoch}
            OnVideoState(notice)
            if kind = "last_alternate"
                check_value("Last queued alternate takes precedence with its own headers", true, m.routes.Count() = 1 and m.routes[0].url = m.secondary and m.routes[0].selected = "alternate" and m.liveBackupUrls.Count() = 0)
                m.video.content = {url:m.secondary}
                notice.epoch = m.video.playbackNoticeEpoch
                OnVideoState(notice)
                check_value("Exhausted alternate cannot revive primary from a retired proxy", true, m.routes.Count() = 1 and m.proxyTask = invalid and owner.control = "STOP")
            else
                check_value(kind + ": invalid recovery field never starts playback", 0, m.routes.Count())
            end if
        end for
    end if
    if CheckLongAlternate()
        for each kind in ["native", "projectable"]
            ResetWindow()
            m.coldNativeHandoffPending = false
            owner = {id:"long-alternate", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval}
            m.top = owner
            m.proxyTask = owner
            m.candHeaders = [{fixture:"primary"},{fixture:"long"}]
            nextUrl = "https://short.invalid/video"
            m.liveBackupUrls = [nextUrl, m.secondary]
            m.liveBackupHeaders = [{fixture:"short"},{fixture:"long"}]
            m.routes = []
            m.first = DurationPlaylist("7", "4", "4")
            ServeOne(client)
            starting = m.servedBody
            m.first = ""
            m.second = DurationPlaylist("8", "5", "4.500")
            if kind = "projectable"
                m.candUrls.Push(nextUrl)
                m.candHeaders.Push({fixture:"short"})
                m.third = DurationPlaylist("9", "4", "4")
            end if
            ServeOne(client)
            if kind = "native"
                check_value("An over-limit alternate cannot change the served playlist", true, m.servedBody = starting and m.nextIdx = 1 and m.candIdx = 0)
                check_value("The original alternate is hinted without issuing a playback error", true, owner.nativeRecoveryUrl = m.secondary and owner.error = invalid)
                m.top = m.playerTop
                m.video.content = {url:"http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"}
                m.video.state = "error"
                notice = {GetRoSGNode:source_node,node:m.video,GetData:state_data,data:"error",GetInfo:NoticeContext,epoch:m.video.playbackNoticeEpoch}
                OnVideoState(notice)
                check_value("Current loopback error chooses the exact longer URL and headers", true, m.routes.Count() = 1 and m.routes[0].url = m.secondary and m.routes[0].selected = "long" and m.liveBackupUrls[0] = nextUrl)
            else
                check_value("A later projectable alternate wins and clears the hint", true, m.candIdx = 2 and m.headers.fixture = "short" and owner.nativeRecoveryUrl = "" and Instr(1,m.servedBody,"live_9.ts") > 0 and Instr(1,m.servedBody,"live_8.ts") = 0)
            end if
        end for
    end if
    if CheckColdMaster()
        for each kind in ["master-only", "with-media"]
            ResetWindow()
            m.coldNativeHandoffPending = false
            owner = {id:"cold-master", generation:11, control:"RUN", IsSameNode:match_proxy, UnobserveField:IgnoreProxyRemoval}
            m.top = owner
            m.proxyTask = owner
            m.lastDirectUrl = m.primary
            m.streamHeaders = {fixture:"primary"}
            m.candHeaders = [m.streamHeaders,{fixture:"master"}]
            m.second = "#EXTM3U" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=1200000" + lf + "video/low.m3u8" + lf
            m.routes = []
            if kind = "with-media"
                m.candUrls.Push("https://third.invalid/video")
                m.candHeaders.Push({fixture:"third"})
                m.third = MediaPlaylist("9")
            end if
            ServeOne(client)
            if kind = "master-only"
                check_value("Only cold master alternate publishes a native delegation and no loopback media", true, m.servedBody = "" and owner.error = "master_playlist_requires_native")
                OnProxyError({GetRoSGNode:source_node,node:owner})
                check_value("The owned handoff opens the master alternate and its own headers", true, m.routes.Count() = 1 and m.routes[0].url = m.secondary and m.routes[0].selected = "master")
            else
                check_value("A later full alternate still wins without a native notice", true, owner.error = invalid and Instr(1,m.servedBody,"live_9.ts") > 0 and m.candIdx = 2)
            end if
        end for
    end if
    if CheckWarmContainerChange() then VerifyWarmContainerChange(client)
    print "FAILURES="; m.failures
end sub
function DurationPlaylist(sequence as String, target as String, duration as String) as String
    return MediaPlaylist(sequence).Replace("#EXTM3U", "#EXTM3U" + Chr(10) + "#EXT-X-TARGETDURATION:" + target).Replace("#EXTINF:6,", "#EXTINF:" + duration + ",")
end function
function MediaPlaylist(sequence as String) as String
    lf = Chr(10)
    return "#EXTM3U" + lf + "#EXT-X-MEDIA-SEQUENCE:" + sequence + lf + "#EXTINF:6," + lf + "https://media.invalid/live_" + sequence + ".ts" + lf
end function
sub ResetWindow()
    m.hasServedMedia = false
    m.primary = "https://main.invalid/video"
    m.secondary = "https://backup.invalid/video"
    m.candUrls = [m.primary, m.secondary]
    m.candHeaders = [{}, {}]
    m.candIdx = 0
    m.srcUrl = m.primary
    m.segmentOrigin = ""
    m.lastSourceSeq = -1
    m.lastSourceDisc = -1
    m.hiNum = -1.0
    m.nextIdx = 0
    m.headerTpl = ""
    m.segKeys = []
    m.segBlk = {}
    m.idxOf = {}
    m.discBefore = {}
    m.discNext = 0
    m.emitDiscSeq = false
    m.requests = []
    m.contexts = []
    m.first = ""
    m.second = ""
    m.windowEnded = false
    m.requiresDirectMaster = false
end sub

function FetchManifest(url as String, headers as Object) as String
    m.requests.Push(url)
    m.contexts.Push(headers.fixture)
    if url = m.primary then return m.first
    if url = m.secondary then return m.second
    return m.third
end function

sub VerifyWarmContainerChange(client as Object)
    lf = Chr(10)
    mapped = MediaPlaylist("8").Replace("#EXTINF:", "#EXT-X-MAP:URI=""init.mp4""" + lf + "#EXTINF:")
    master = "#EXTM3U" + lf + "#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID=""a"",NAME=""audio""" + lf + "#EXT-X-STREAM-INF:BANDWIDTH=1000,AUDIO=""a""" + lf + "video.m3u8" + lf
    for each candidate in [mapped, master]
        ResetWindow()
        m.coldNativeHandoffPending = false
        m.top = {}
        m.first = MediaPlaylist("7")
        m.second = ""
        ServeOne(client)
        warmed = m.servedBody
        m.first = candidate
        ServeOne(client)
        check_value("Warm primary with native-only structure identifies deferred native recovery", true, m.top.warmPrimaryNeedsNative = true and m.top.error = invalid and m.servedBody = warmed and m.candIdx = 0)
        m.second = MediaPlaylist("9")
        ServeOne(client)
        check_value("Playable alternate clears deferred primary recovery", true, m.top.warmPrimaryNeedsNative = false and m.srcUrl = m.secondary and Instr(1, m.servedBody, "live_9.ts") > 0 and m.top.error = invalid)
    end for
end sub
