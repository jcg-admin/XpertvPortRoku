sub ResetLiveArtwork()
    m.workingImageHosts = []
    m.workingImageHostSet = {}
    m.deadImageHosts = {}
    m.deadImageHostOrder = []
    m.content = ArtNode("content")
    m.top = ArtNode("home")
    m.denyTimer = false
end sub
sub Main()
    m.failures = 0
    ResetLiveArtwork()
    denied = ArtNode("denied-live")
    denied.denied = true
    SetupLiveProbe(denied,{posterUrl:"https://fixture.invalid/logo.png"})
    check_value("A refused observer never starts remote artwork", true, denied.uri <> "https://fixture.invalid/logo.png")
    RetireGridPosterArtwork()
    ResetLiveArtwork()
    prior = ArtNode("old-live")
    SetupLiveProbe(prior,{posterUrl:"https://fixture.invalid/previous.png"})
    RetireGridPosterArtwork()
    prior.loadStatus = "ready"
    SendLiveProbe(prior,"ready")
    check_value("Retired Live art cannot populate new host inventory",0,m.workingImageHosts.Count())
    ResetLiveArtwork()
    current = ArtNode("live-current")
    SetupLiveProbe(current,{posterUrl:"https://fixture.invalid/curr.png"})
    check_value("Owned Live art has a bounded deadline",true,m.gridArtworkTimer <> invalid)
    current.loadStatus = "ready"
    SendLiveProbe(current,"ready")
    check_value("Current owned image records only its observed host",1,m.workingImageHosts.Count())
    RetireGridPosterArtwork()
    ResetLiveArtwork()
    for i = 0 to 11
        node = ArtNode("host"+i.ToStr())
        SetupLiveProbe(node,{posterUrl:"https://host"+i.ToStr()+".invalid/public/art.png"})
        node.loadStatus = "ready"
        SendLiveProbe(node,"ready")
        RetireGridPosterArtwork()
    end for
    check_value("Artwork host inventory has a bounded working set",true,m.workingImageHosts.Count() <= 8 and m.workingImageHostSet.Count() <= 8)
    urls = ExpandPosterFallbacks(["https://source.invalid/public/art.png?token=fixture"])
    check_value("A credential-bearing URL is never rewritten to another host",1,urls.Count())
    print "FAILURES=";m.failures
end sub
