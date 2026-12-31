' Propietario de hidratación de temporada para reproducción reanudada.
sub RetireVodResumeSeasonRequest()
    request = m.vodResumeSeasonRequest
    m.vodResumeSeasonRequest = invalid
    if request = invalid then return
    owner = request.owner
    owner.UnobserveField("rawResp")
    owner.UnobserveField("error")
    ReleaseVodDetailRequestOwner(owner)
end sub

sub RetireVodResumeSeason()
    request = m.vodResumeSeasonRequest
    snapshot = m.vodResumeSeasonSnapshot
    m.vodResumeSeasonSnapshot = invalid
    RetireVodResumeSeasonRequest()
    if VodResumePacketOwned(request) or VodResumePacketOwned(snapshot) then m.player.episodeNavigation = {}
end sub

function VodResumePacketOwned(request as Dynamic) as Boolean
    if request = invalid or m.player = invalid then return false
    packet = m.player.episodeNavigation
    if Type(packet) <> "roAssociativeArray" or request.serial = invalid then return false
    return packet.resumeSerial = request.serial and packet.epoch = request.epoch and packet.contentId = request.child and packet.seriesId = request.parent
end function

sub SettleVodResumeLoading(request as Object)
    ' Sólo el aviso que pertenece al ticket retirado puede cambiar de estado.
    if not VodResumePacketOwned(request) or m.player.episodeNavigation.resumeState <> "loading" then return
    if VodResumeSeasonCurrent(request)
        m.player.episodeNavigation = {resumeState:"unavailable",contentId:request.child,seriesId:request.parent,epoch:request.epoch,resumeSerial:request.serial}
    else
        m.player.episodeNavigation = {}
    end if
end sub

function VodResumeSeasonCurrent(request as Dynamic) as Boolean
    if request = invalid or m.player = invalid or not m.player.visible or not m.top.visible then return false
    if request.scope = invalid or request.scope <> CurrentWatchScope() or request.scope <> m.vodPlaybackScope then return false
    if request.catalogContext = invalid or request.catalogContext <> CurrentPortalCatalogContext() then return false
    if request.epoch <> m.vodEpisodeNavigationEpoch or request.child <> m.player.vodContentId or request.parent <> m.player.vodSeriesContentId then return false
    if m.vodDetailMode <> "movie" or m.vodDetailItem = invalid or SafeStr(m.vodDetailItem.contentId) <> request.child then return false
    return m.lastVodPlaybackSeriesMode = true and m.lastVodPlaybackSeriesId = request.parent and m.lastVodPlaybackItem <> invalid and SafeStr(m.lastVodPlaybackItem.contentId) = request.child
end function

sub StartVodResumeSeason(item as Object, parent as String)
    if m.vodResumeSeasonRequest <> invalid or m.vodResumeSeasonSnapshot <> invalid then return
    child = SafeStr(item.contentId)
    if not WatchContextId(child) or not WatchContextId(parent) or child = parent then return
    if item._historySeriesContentId <> parent then return
    if item._historyScope <> invalid and item._historyScope <> m.vodPlaybackScope then return
    if item._homeContinueScope <> invalid and item._homeContinueScope <> m.vodPlaybackScope then return
    if item._historyScope <> m.vodPlaybackScope and item._homeContinueScope <> m.vodPlaybackScope then return
    request = {child:child,parent:parent,epoch:m.vodEpisodeNavigationEpoch,scope:m.vodPlaybackScope,catalogContext:CurrentPortalCatalogContext()}
    if not VodResumeSeasonCurrent(request) then return
    if m.vodResumeSeasonSerial = invalid then m.vodResumeSeasonSerial = 0
    m.vodResumeSeasonSerial++
    request.serial = m.vodResumeSeasonSerial
    m.player.episodeNavigation = {resumeState:"loading",contentId:child,seriesId:parent,epoch:request.epoch,resumeSerial:request.serial}
    owner = CreateVodDetailRequestOwner(parent,"0",invalid,request.scope,request.catalogContext)
    if owner = invalid or not VodResumeSeasonCurrent(request) or not VodResumePacketOwned(request) or m.vodResumeSeasonRequest <> invalid
        if owner <> invalid then ReleaseVodDetailRequestOwner(owner)
        SettleVodResumeLoading(request)
        return
    end if
    request.owner = owner
    m.vodResumeSeasonRequest = request
    responseObserved = owner.ObserveField("rawResp","OnVodResumeSeasonResponse")
    errorObserved = owner.ObserveField("error","OnVodResumeSeasonError")
    if not responseObserved or not errorObserved or not VodResumeSeasonCurrent(request) or not VodResumePacketOwned(request) or owner.CallFunc("StartDetailRequest") <> true
        if m.vodResumeSeasonRequest <> invalid and owner.IsSameNode(m.vodResumeSeasonRequest.owner)
            RetireVodResumeSeasonRequest()
            SettleVodResumeLoading(request)
        end if
    end if
end sub

function ResumeVodSeasonNumber(row as Object) as Dynamic
    number = ""
    for each field in ["seasonNumber","season","seasonNum","seasonNo","seriesNo"]
        value = row[field]
        if value <> invalid
            if not HasPlayableEpisodeId(value)
                if Type(value) <> "String" and Type(value) <> "roString" then return invalid
                if value.Trim() <> "" then return invalid
            else
                key = VodSeasonNumericSortKey({key:SafeStr(value)})
                if key = "" or (number <> "" and number <> key) then return invalid
                number = key
            end if
        end if
    end for
    return number
end function

function ResumeVodSeasonDirectory(ad as Object, current as Object) as Object
    ' La relación sólo procede del directorio del padre exacto, nunca de IDs inferidos.
    fallback = {seasons:[current],index:0}
    directory = ad.sameSeasonSeriesList
    if Type(directory) <> "roArray" or directory.Count() = 0 or directory.Count() > 100 then return fallback
    key = current.key
    if key = "" or Len(key) > 5 or Val(key) < 1 then return fallback
    seenIds = {} : seenIds.SetModeCaseSensitive()
    seenNumbers = {}
    found = false
    seasons = [current]
    for each descriptor in directory
        if Type(descriptor) <> "roAssociativeArray" or not HasPlayableEpisodeId(descriptor.contentId) then return fallback
        id = SafeStr(descriptor.contentId)
        number = ResumeVodSeasonNumber(descriptor)
        if not WatchContextId(id) or number = invalid or number = "" or Len(number) > 5 or Val(number) < 1 then return fallback
        if seenIds.DoesExist(id) or seenNumbers.DoesExist(number) then return fallback
        seenIds[id] = true : seenNumbers[number] = true
        if not VodCatalogRowContextAllowed(descriptor) then return fallback
        if id = current.seasonId
            if number <> key or not IsAvailableVodSeasonRow(descriptor) then return fallback
            found = true
        else if Val(number) = Val(key) + 1 and IsAvailableVodSeasonRow(descriptor)
            seasons.Push({seasonId:id,key:number,name:"Temporada "+number,loaded:false,episodes:[]})
        end if
    end for
    if not found then return fallback
    return {seasons:seasons,index:0}
end function

function BuildVodResumeSeasonSnapshot(request as Object, data as Dynamic) as Dynamic
    if Type(data) <> "roAssociativeArray" then return invalid
    ad = data.assetData
    if ad = invalid then ad = data
    if Type(ad) <> "roAssociativeArray" or not HasPlayableEpisodeId(ad.contentId) then return invalid
    if SafeStr(ad.contentId) <> request.parent or not IsAvailableVodSeasonRow(ad) or Type(ad.simpleProgramList) <> "roArray" then return invalid
    if ad.simpleProgramList.Count() = 0 or ad.simpleProgramList.Count() > 500 then return invalid
    seen = {}
    seen.SetModeCaseSensitive()
    rows = []
    currentCount = 0
    orderKeys = {}
    seasonNumber = ResumeVodSeasonNumber(ad)
    if seasonNumber = invalid then return invalid
    for each row in ad.simpleProgramList
        if Type(row) <> "roAssociativeArray" or not HasPlayableEpisodeId(row.contentId) then return invalid
        id = SafeStr(row.contentId)
        if not WatchContextId(id) or id = request.parent or seen.DoesExist(id) then return invalid
        seen[id] = true
        if not VodCatalogRowContextAllowed(row) then return invalid
        if row.seriesContentId <> invalid
            if not HasPlayableEpisodeId(row.seriesContentId) or SafeStr(row.seriesContentId) <> request.parent then return invalid
        end if
        orderKey = VodEpisodeOrderKey(row)
        if orderKey <> ""
            if orderKeys.DoesExist(orderKey) then return invalid
            orderKeys[orderKey] = true
        end if
        rowNumber = ResumeVodSeasonNumber(row)
        if rowNumber = invalid then return invalid
        if seasonNumber = "" and rowNumber <> "" then seasonNumber = rowNumber
        if not VodExplicitSeasonNumberMatches(row,{key:seasonNumber}) then return invalid
        if id = request.child
            if not IsAvailableVodSeasonRow(row) then return invalid
            currentCount++
        end if
        rows.Push(row)
    end for
    if currentCount <> 1 or not VodExplicitSeasonNumberMatches(ad,{key:seasonNumber}) then return invalid
    if orderKeys.Count() > 0 and orderKeys.Count() <> rows.Count() then return invalid
    OrderVisibleVodEpisodes(rows)
    currentIndex = -1
    for i = 0 to rows.Count()-1
        if SafeStr(rows[i].contentId) = request.child then currentIndex = i
    end for
    if currentIndex < 0 then return invalid
    season = {seasonId:request.parent,key:seasonNumber,name:"Episodios",loaded:true,episodes:rows}
    related = ResumeVodSeasonDirectory(ad,season)
    return {child:request.child,parent:request.parent,epoch:request.epoch,serial:request.serial,scope:request.scope,catalogContext:request.catalogContext,detail:ad,season:season,seasons:related.seasons,seasonIndex:related.index,index:currentIndex}
end function

sub OnVodResumeSeasonResponse(event as Object)
    request = m.vodResumeSeasonRequest
    sender = event.GetRoSGNode()
    if request = invalid or sender = invalid or not sender.IsSameNode(request.owner) then return
    RetireVodResumeSeasonRequest()
    if not VodResumeSeasonCurrent(request) or not VodResumePacketOwned(request)
        SettleVodResumeLoading(request)
        return
    end if
    snapshot = BuildVodResumeSeasonSnapshot(request,Api_ParseOp(event.GetData()))
    if snapshot = invalid or not VodResumeSeasonCurrent(request) or not VodResumePacketOwned(request)
        SettleVodResumeLoading(request)
        return
    end if
    m.vodResumeSeasonSnapshot = snapshot
    navigation = BuildVodEpisodeNavigation(request.child,request.parent,request.epoch)
    navigation.resumeSerial = request.serial
    if navigation.nextPending <> true and (navigation.nextId = invalid or navigation.nextId = "") then navigation.resumeState = "no-next"
    m.player.episodeNavigation = navigation
end sub

sub OnVodResumeSeasonError(event as Object)
    request = m.vodResumeSeasonRequest
    sender = event.GetRoSGNode()
    if request = invalid or sender = invalid or not sender.IsSameNode(request.owner) then return
    RetireVodResumeSeasonRequest()
    SettleVodResumeLoading(request)
end sub
