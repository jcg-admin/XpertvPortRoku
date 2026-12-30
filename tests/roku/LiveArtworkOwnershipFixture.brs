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
    if IncludeOwnedExtras()
        for i = 0 to 11
            RememberDeadArtworkHost("dead"+i.ToStr()+".invalid")
        end for
        check_value("Dead artwork host inventory is also bounded",true,m.deadImageHosts.Count() = 8 and m.deadImageHostOrder.Count() = 8)
        raw = []
        for i = 0 to 39
            raw.Push("https://raw.invalid/public/"+i.ToStr()+".png")
        end for
        expanded = ExpandPosterFallbacks(raw)
        retained = 0
        for i = 0 to 31
            for each u in expanded
                if u = raw[i] then retained++
            end for
        end for
        check_value("Alternate budget preserves first 32 declared unique sources",32,retained)
        check_value("Fallback list is bounded to 48 distinct candidates",true,expanded.Count() <= 48)
        posters = []
        for i = 0 to 99
            posters.Push({fileUrl:"https://fixture.invalid/art"+i.ToStr()+".png",fileType:"icon"})
        end for
        selected = ImageUrlsForItem({posterList:posters})
        check_value("A long declared image list cannot generate an unbounded set",32,selected.Count())
        RetireGridPosterArtwork()
        ResetLiveArtwork()
        overlay = ArtNode("quick-guide")
        logo = ArtNode("guide-logo")
        SetupGridPoster(logo,{posterUrl:"https://fixture.invalid/guide.png"},50,42,"scaleToFit",overlay,true)
        check_value("Compact logo avoids a clipped busy spinner",true,logo.childCount=0 and m.gridArtworkContent.IsSameNode(overlay))
        overlay.visible = false
        OnGridArtworkVisibility(Notice(overlay,false))
        check_value("Closing full Live guide cancels its regional artwork",true,m.gridArtworkOwners=invalid and logo.observed=invalid and logo.uri="")
        logo.loadStatus = "ready"
        OnGridPosterLoadStatus(Notice(logo,"ready"))
        check_value("A retired full guide callback cannot repopulate hosts",0,m.workingImageHosts.Count())
    end if
    print "FAILURES=";m.failures
end sub
