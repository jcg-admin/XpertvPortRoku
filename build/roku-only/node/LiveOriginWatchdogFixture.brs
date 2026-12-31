sub RecoveryQueue(reason as String)
    m.recoveryReasons.Push(reason)
end sub
sub SetUpStartupWatch()
    SetUpWarmRoute()
    m.NAV = [{id:"vivo"}]
    m.navIdx = 0
    m.liveFullscreen = true
    m.switchingLive = true
    m.recoveryWasPlaying = false
    m.recoveryGeneration = m.liveGen
    m.recoveryState = "LOADING"
    m.recoveryReasons = []
    m.top.visible = true
    m.top.identity = "player"
    m.top.IsSameNode = SameRenderer
    m.player = m.top
    m.player.channelCode = "fixture-live-code"
    m.player.requestGeneration = m.liveGen
    m.items = []
    m.livePreviewOwner = {item:{channelCode:"fixture-live-code"},generation:m.liveGen}
    m.watchTimer = {identity:"watch", IsSameNode:SameRenderer, generation:m.liveGen, kind:"startup", control:"start"}
    m.liveBackupUrls = ["https://fixture.invalid/second", "https://fixture.invalid/third"]
    m.liveBackupHeaders = [{tag:"second"}, {tag:"third"}]
end sub
sub PublishHomeState()
    OnPlayerState({sender:m.player, GetRoSGNode:RendererNoticeNode, value:m.top.state, GetData:RendererNoticeData})
end sub
sub FireStartupWatch(watch as Object)
    OnRecoveryWatch({sender:watch,GetRoSGNode:RendererNoticeNode})
end sub
sub CheckLiveOriginWatchdog()
    SetUpStartupWatch()
    watch = m.watchTimer
    DeliverLiveState("buffering")
    PublishHomeState()
    DeliverLiveState("stopped")
    DeliverLiveState("buffering")
    DeliverLiveState("closed")
    check_value("Two origins consume their matching headers in order", true, m.routes.Count() = 3 and m.routes[1].headers.tag = "second" and m.routes[2].headers.tag = "third")
    check_value("Internal origin changes keep the original startup watchdog and generation", true, m.watchTimer.IsSameNode(watch) and watch.control = "start" and m.top.stateGeneration = m.recoveryGeneration)
    DeliverLiveState("buffering")
    DeliverLiveState("stopped")
    PublishHomeState()
    check_value("Exhausted startup stops stay with the original watchdog", true, m.top.state = "stopped" and m.recoveryReasons.Count() = 0 and m.watchTimer.IsSameNode(watch))
    FireStartupWatch(watch)
    check_value("Original watchdog can still dispatch startup recovery", true, m.recoveryReasons.Count() = 1 and m.recoveryReasons[0] = "timeout_startup")
    SetUpStartupWatch()
    watch = m.watchTimer
    DeliverLiveState("buffering")
    DeliverLiveState("closed")
    DeliverLiveState("playing")
    PublishHomeState()
    FireStartupWatch(watch)
    check_value("Playing from an alternate retires the initial watchdog", true, m.recoveryReasons.Count() = 0 and m.watchTimer = invalid and watch.control = "stop")
end sub
