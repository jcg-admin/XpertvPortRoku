' Los dobles no toman decisiones de navegación ni de retiro multimedia.
sub RecoveryCancel()
end sub
sub RetireLivePreviewOwner()
end sub
sub RetireVodDetailWarning()
end sub
sub RetireVodDetailTask()
    if m.changeScopeOnClose then m.scope="v1:"+String(64,"b")
end sub
sub RetireVodDetailProbe()
end sub
sub RetireVodDetailPoster()
end sub
sub RenderVodDetail()
end sub
function FixtureEmptyChildren(count as Integer, start as Integer) as Object
    return []
end function
sub FixtureRemoveChildren(rows as Object)
end sub
function LivePreviewSnapshot() as Dynamic
    return invalid
end function
function TryReturnVodDetailPaused() as Boolean
    return false
end function
function FixturePlayerCall(action as String,key="" as String) as Dynamic
    return false
end function
function MoveBack() as Boolean
    return true
end function
sub ArrangeHistoryReturn()
    ArrangeHistoryArtworkOverlay()
    StartHistoryArtworkHydration()
    RetireHistoryArtwork()
    m.top.SetFocus=OverlayFocus
    m.top.focusCount=0
    m.player={visible:false,CallFunc:FixturePlayerCall}
    m.liveFullscreen=false
    m.categories=[] : m.catIdx=0
    m.content={visible:false} : m.rail={visible:false}
    m.vodDetailOverlay={visible:false,GetChildren:FixtureEmptyChildren,RemoveChildren:FixtureRemoveChildren}
    m.liveCatOverlay={visible:false}
    m.vodRetainedDetail=invalid
    m.vodErrorActive=false : m.vodSynopsisExpanded=false
    m.vodDetailLoading=false : m.closingPlayer=false
    m.homeOverviewReturn=invalid : m.vodDetailItem=invalid
    m.lastVodPlaybackItem=invalid : m.changeScopeOnClose=false
end sub
sub CheckHistoryArtworkReturn()
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    handled=onKeyEvent("back",true)
    check_value("Movie Back restores History artwork",true,handled and m.vodDetailMode="" and m.requests.Count()=2 and m.content.visible and m.top.focusCount=1)
    count=m.requests.Count()
    onKeyEvent("back",true)
    check_value("Another Back cannot duplicate the current artwork request",count,m.requests.Count())
    ArrangeHistoryReturn()
    m.liveFullscreen=true : m.player.visible=true
    handled=onKeyEvent("back",true)
    check_value("Direct Live Back restores History artwork",true,handled and not m.player.visible and m.requests.Count()=2 and m.content.visible)
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    m.player.visible=true
    handled=onKeyEvent("back",true)
    check_value("Back from playback to movie detail does not initiate a request",true,handled and not m.player.visible and m.vodDetailMode="movie" and m.requests.Count()=1)
    handled=onKeyEvent("back",true)
    check_value("A second Back after retained detail returns to History",true,handled and m.vodDetailMode="" and m.requests.Count()=2)
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    m.now=1120
    onKeyEvent("back",true)
    check_value("Expired cache on return allocates no new request",1,m.requests.Count())
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    m.context="replaced"
    onKeyEvent("back",true)
    check_value("Changed technical context cannot use old cache",1,m.requests.Count())
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    m.changeScopeOnClose=true
    onKeyEvent("back",true)
    check_value("Scope changed during detail retirement cannot restart old request",1,m.requests.Count())
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    m.vodSynopsisExpanded=true
    onKeyEvent("back",true)
    check_value("Closing synopsis leaves detail active without artwork restart",true,m.vodDetailMode="movie" and not m.vodSynopsisExpanded and m.requests.Count()=1)
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    predecessor=m.requests[0]
    onKeyEvent("back",true)
    OnHistoryArtworkResponse(FixtureEvent(predecessor,{channelList:[{channelCode:"a",id:"a",posterUrl:"https://fixture.invalid/late.png"}]}))
    check_value("Retired predecessor response remains inert on return",true,m.parses=0 and m.rawItems[0].posterUrl=invalid and predecessor.control="STOP")
    ArrangeHistoryReturn()
    m.vodDetailMode="movie" : m.vodDetailOverlay.visible=true
    handled=onKeyEvent("back",false)
    check_value("Key release does not close detail or start requests",true,not handled and m.vodDetailMode="movie" and m.requests.Count()=1)
end sub
