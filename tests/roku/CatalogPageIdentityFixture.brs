sub Main()
    m.failures=0
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner : task=owner.transportTask
    owner.noTerminalGetter=true
    owner.OnCatalogPageTransportResponse(Reply(task,"owned"))
    ticket=TakeVodPageOwner(Reply(owner,owner.rawResp))
    check_value("Terminal owner retains accepted Home ticket without getter round trip",true,ticket<>invalid and ticket.page=1 and ticket.columnId=76177 and m.failure="")
    PreparePageHome()
    LoadVodPage(1)
    copy=CurrentVodPageTicket()
    copy.tag="altered"
    check_value("Home getter returns only a copy of its immutable ticket",true,CurrentVodPageTicket().tag="Drama")
    for each cause in ["section","column","tag","page","scope","provider","cache"]
        PreparePageHome()
        m.watchScope="v1:"+String(64,"a")
        m.top.homeScope=m.watchScope
        m.cacheKey="cache-a"
        LoadVodPage(1)
        owner=m.vodPageRequestOwner
        if owner<>invalid
            if cause="section" then m.NAV[0].id="anime"
            if cause="column" then m.NAV[0].vodCol=76180
            if cause="tag" then m.categories[0].tag="Other"
            if cause="page" then m.pendingVodPage=2
            if cause="scope" then m.watchScope="v1:"+String(64,"b")
            if cause="provider" then m.providerContext="other"
            if cause="cache" then m.cacheKey="cache-b"
            if cause="page"
                reason={}
                previous=CurrentVodPageTicket()
                if not VodPageIdentityMatches(previous,2,reason)
                    m.failure="context_changed"
                    m.vodPageIdentityMismatch=reason.code
                    ticket=invalid
                end if
                RetireVodPageOwner()
            else
                ticket=TakeVodPageOwner(Reply(owner,"stale"))
            end if
        else
            ticket="missing owner"
        end if
        check_value("Changed "+cause+" remains rejected",true,ticket=invalid and m.failure="context_changed")
        expected=cause
        if cause="tag" then expected="category"
        check_value("Mismatch class is fixed for "+cause,expected,m.vodPageIdentityMismatch)
    end for
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.watchScope="v1:"+String(64,"a")
    m.cacheKey="new-scope-cache"
    ticket=TakeVodPageOwner(Reply(owner,"old direct response"))
    check_value("Late local scope establishment rejects old direct response without new transport",true,ticket=invalid and m.failure="context_changed" and m.vodPageIdentityMismatch="scope" and m.top.children.Count()=1 and m.vodPageRequestOwner=invalid)
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.top.homeState=m
    m.top.replaceOnDetach=true
    ticket=TakeVodPageOwner(Reply(owner,"old"))
    check_value("Retirement cannot turn old callback into successor failure",true,ticket=invalid and m.failure="" and m.pendingVodPage=2 and m.vodPageRequestOwner<>invalid)
    PreparePageHome()
    LoadVodPage(1)
    m.top.homeState=m
    m.top.replaceOnDetach=true
    LoadVodPage(3)
    check_value("Replacement load cannot orphan successor formed during retirement",true,m.pendingVodPage=2 and m.vodPageRequestOwner.id="successor" and m.top.children.Count()=1 and m.failure="" and m.vodLoadingMore and m.vodPageRequestBinding.ticket.page=2)
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.pendingVodPage=invalid
    ticket=TakeVodPageOwner(Reply(owner,"owned current response"))
    check_value("Owned response uses captured page when presentation cursor is absent",true,ticket<>invalid and ticket.page=1 and m.pendingVodPage=1 and m.failure="")
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.pendingVodPage=2
    ticket=TakeVodPageOwner(Reply(owner,"owned current response"))
    check_value("Owned response does not invent a different request from presentation page",true,ticket<>invalid and ticket.page=1 and m.pendingVodPage=1 and m.failure="")
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.NAV[1]=m.NAV[0] : m.navIdx=1
    ticket=TakeVodPageOwner(Reply(owner,"other view"))
    check_value("Distinct navigation index with equal metadata remains a different view",true,ticket=invalid and m.failure="context_changed")
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.categories[1]=m.categories[0] : m.catIdx=1
    ticket=TakeVodPageOwner(Reply(owner,"other category"))
    check_value("Distinct category index with equal tag remains a different view",true,ticket=invalid and m.failure="context_changed")
    for each kind in ["ticket","identity","section","column","category","page","scope","provider","cache"]
        m.vodPageIdentityMismatch=kind
        SetGridError("filter","context_changed")
        check_value("Known mismatch renders bounded reason and consumes it",true,Instr(1,m.errorDetail,"(")>0 and m.vodPageIdentityMismatch=invalid)
    end for
    m.vodPageIdentityMismatch="SECRET://fixture.invalid"
    SetGridError("filter","context_changed")
    check_value("Unknown mismatch never appears in error text","Catálogo: La solicitud ya no corresponde a esta vista. Vuelve a intentarlo.",m.errorDetail)
    PreparePageHome()
    LoadVodPage(1)
    owner=m.vodPageRequestOwner
    m.vodPageRequestBinding.ticket.Delete("page")
    ticket=TakeVodPageOwner(Reply(owner,"secret-payload"))
    SetGridError("filter","context_changed")
    check_value("Visible page probe retains original reason and first boundary",true,ticket=invalid and Instr(1,m.errorDetail,"tipo de página")>0 and Instr(1,m.errorDetail,"A:I1 G:_ g:_ T:_ M:N?")>0 and m.vodPageProbeFailure=invalid)
    PreparePageHome()
    m.top.failCreate=true
    LoadVodPage(1)
    SetGridError("filter","catalog_owner_unavailable")
    check_value("Pre-callback allocation failure has bounded visible probe",true,m.failure="catalog_owner_unavailable" and Instr(1,m.errorDetail,"Diag L:I1 i:I1 C:I1")>0 and m.vodPageProbeFailure=invalid)
    print "FAILURES=";m.failures
end sub

sub RenderGrid()
end sub
