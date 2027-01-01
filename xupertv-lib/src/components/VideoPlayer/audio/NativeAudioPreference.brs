sub OnCurrentAudioTrack(event as Object)
    if m.osdMode <> "vod" and m.osdMode <> "live" then return
    if m.osdMode = "live" and m.acceptLiveVideoEvents = false then return
    if m.osdMode = "vod"
        if m.vodPlaybackCatalogContext <> invalid
            if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
        end if
        state = m.vodPlaybackState
        if state = "PLAYBACK_FAILED" or state = "PLAYBACK_FINISHED" or state = "PLAYBACK_CANCELLED" then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    end if
    if m.video = invalid or m.video.content = invalid then return
    if NativeAudioSelectionRetired(m.video) then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    if m.currentAudioTrackHasNoticeEpoch = true
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    ' Un aviso antiguo no confirma la selección vigente; sólo proyectar el Video.
    if event.GetData() <> m.video.currentAudioTrack then return
    if m.osdMode = "live"
        if m.menuOpen = true then RenderPlayerMenu()
        return
    end if
    preference = m.nativeAudioPreference
    if preference <> invalid
        if preference.confirmed = true and OwnsNativeAudioPreference(preference) and preference.attempt = m.audioMenuPlaybackSerial
            requested = NativeAudioFieldText(m.video.audioTrack)
            current = NativeAudioFieldText(m.video.currentAudioTrack)
            if requested <> "" and current <> ""
                if requested = current and requested <> preference.trackId
                    tracks = m.video.availableAudioTracks
                    count = 0
                    if Type(tracks) = "roArray"
                        for each track in tracks
                            if NativeAudioTrackId(track) = requested then count += 1
                        end for
                    end if
                    ' Una nueva selección observada revoca la anterior;
                    ' un fallback efectivo sin nueva solicitud no lo hace.
                    if count = 1 then m.nativeAudioPreference = invalid
                end if
            end if
        end if
        ' Si Roku ya recibió otra solicitud no confirmar una preferencia
        ' pendiente mediante el aviso efectivo del cambio anterior.
        if m.nativeAudioPreference <> invalid
            if NativeAudioFieldText(m.video.audioTrack) = m.nativeAudioPreference.trackId then ConfirmNativeAudioPreference()
        end if
    end if
    if m.menuOpen = true then RenderPlayerMenu()
end sub

sub OnAvailableAudioTracks(event as Object)
    if m.osdMode = "live" and m.acceptLiveVideoEvents = false then return
    if m.osdMode = "vod"
        if m.vodPlaybackCatalogContext <> invalid
            if m.vodPlaybackCatalogContext <> CurrentPortalCatalogContext() then return
        end if
        state = m.vodPlaybackState
        if state = "PLAYBACK_FAILED" or state = "PLAYBACK_FINISHED" or state = "PLAYBACK_CANCELLED" then return
        if m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    end if
    ' Una notificación en cola puede llegar después de retirar el contenido.
    if m.video = invalid or m.video.content = invalid then return
    if NativeAudioSelectionRetired(m.video) then return
    src = event.GetRoSGNode()
    if src = invalid then return
    if not src.IsSameNode(m.video) then return
    if m.audioTracksHaveNoticeEpoch = true
        noticeInfo = event.GetInfo()
        if noticeInfo = invalid then return
        if noticeInfo.playbacknoticeepoch <> src.playbackNoticeEpoch then return
    end if
    if m.nativeAudioPreference <> invalid
        preference = m.nativeAudioPreference
        ' El ID efectivo puede notificarse antes del inventario que acredita su idioma.
        ' Sólo una notificación del intento vigente puede completar esa confirmación.
        if m.audioTracksHaveNoticeEpoch = true and preference.confirmed <> true
            if NativeAudioFieldText(m.video.audioTrack) = preference.trackId then ConfirmNativeAudioPreference()
        end if
        RestoreNativeAudioPreference()
    end if
    if m.vodWatchAttemptScope <> invalid and m.audioTracksHaveNoticeEpoch = true then RestoreDurableNativeAudioPreference()
    AutoSelectSpanishAudio()
    if m.menuOpen then RenderPlayerMenu()
end sub
sub AutoSelectSpanishAudio()
    if m.osdMode = "vod" and m.vodIgnoreTerminal = true and m.vodSourceInstalled = false then return
    if m.video = invalid or m.video.content = invalid then return
    if NativeAudioSelectionRetired(m.video) then return
    if m.manualAudioSet = true then return
    at = m.video.availableAudioTracks
    if Type(at) <> "roArray" then return
    ' La lista puede crecer después del primer aviso.
    mode = AudioLanguagePreference()
    if at.Count() = 0 then return
    if m.autoAudioPicked = true
        ' Una solicitud automática no se repite mientras su pista permanezca
        ' en el inventario; una variante puede sustituir por completo ese ID.
        if mode <> "spanish" and mode <> "english" then return
        previous = NativeAudioFieldText(m.autoAudioTrackId)
        if previous = "" then return
        requested = NativeAudioFieldText(m.video.audioTrack)
        for each track in at
            tid = NativeAudioTrackId(track)
            if tid = previous then return
            ' No reemplazar una solicitud independiente que Roku ya reconoce.
            if requested <> "" and requested <> previous and tid = requested then return
        end for
    end if
    if mode = "automatic" and at.Count() <= 1 then return
    bestTid = ""
    bestRank = 999
    curTid = GetActiveAudioTrackId()
    varTokens = invalid
    canUseOrdinalMetadata = false
    ' Una ID repetida no identifica qué pista activaría el reproductor.
    identityCounts = CreateObject("roAssociativeArray")
    identityCounts.SetModeCaseSensitive()
    for each track in at
        trackId = NativeAudioTrackId(track)
        if trackId <> ""
            if not identityCounts.DoesExist(trackId) then identityCounts[trackId] = 0
            identityCounts[trackId] += 1
        end if
    end for
    if mode = "spanish" or mode = "english"
        candidate = ""
        matches = 0
        for each track in at
            tid = NativeAudioTrackId(track)
            if tid <> "" and identityCounts[tid] = 1
                language = NativeAudioLanguageIdentity(track.Language)
                primary = ""
                if language <> "" then primary = language.Split("-")[0]
                familyMatch = (mode = "spanish" and (primary = "es" or primary = "esp" or primary = "spa")) or (mode = "english" and (primary = "en" or primary = "eng"))
                if familyMatch
                    candidate = tid
                    matches += 1
                end if
            end if
        end for
        ' No sustituir la preferencia explícita por otro idioma ni adivinar
        ' entre pistas. Un aviso posterior puede completar el inventario.
        if matches <> 1 then return
        m.autoAudioPicked = true
        m.autoAudioTrackId = candidate
        if ResolveEffectiveNativeAudioTrack(m.video, false) <> candidate
            m.video.audioTrack = candidate
            print "[XuperAudio] Solicitud de idioma preferido"
        end if
        return
    end if
    for i = 0 to at.Count() - 1
        t = at[i]
        tid = NativeAudioTrackId(t)
        if tid <> "" and identityCounts[tid] = 1
            evidence = NativeAudioLanguageRank(t)
            rank = evidence.rank
            if rank = 1000 and evidence.unknownLanguage and m.vodVariants <> invalid and m.vodVariants.Count() > 0
                if varTokens = invalid
                    varTokens = VodVariantAudioTokens()
                    canUseOrdinalMetadata = NativeAudioOrdinalMetadataMatches(at, varTokens)
                end if
                if canUseOrdinalMetadata then rank = AudioTokenPenalty(varTokens[i])
            end if
            ' Solo auto-seleccionar si la pista es español/latino/castellano (<= 200)
            if rank <= 200 and (rank < bestRank or (rank = bestRank and tid = curTid))
                bestRank = rank
                bestTid = tid
            end if
        end if
    end for
    if bestTid = "" then return
    m.autoAudioPicked = true
    m.autoAudioTrackId = ""
    if bestTid <> curTid
        m.video.audioTrack = bestTid
        print "[XuperAudio] Auto-seleccionado Español track="; bestTid
    end if
end sub

function NativeAudioLanguageRank(t as Object) as Object
    lang = NativeAudioFieldText(t.Language)
    tName = NativeAudioFieldText(t.Name)
    desc = NativeAudioFieldText(t.Description)
    r1 = AudioTokenPenalty(lang)
    r2 = AudioTokenPenalty(tName)
    r3 = AudioTokenPenalty(desc)
    rank = r1
    unknownLanguage = lang.Trim() = "" or LCase(lang.Trim()) = "und"
    ' La etiqueta describe la pista; no anula su idioma explícito.
    if unknownLanguage
        if r2 < rank then rank = r2
        if r3 < rank then rank = r3
    else if r1 = 50
        if r2 = 0 or r3 = 0
            rank = 0
        else if r2 = 200 or r3 = 200
            rank = 200
        end if
    end if
    return {rank: rank, unknownLanguage: unknownLanguage}
end function

function NativeAudioOrdinalMetadataMatches(tracks as Object, tokens as Object) as Boolean
    if tracks.Count() <> tokens.Count() or not NativeAudioRosterHasIdentities(tracks) then return false
    ' La misma cantidad no demuestra que ambos inventarios tengan el mismo orden.
    hasLanguageAnchor = false
    languageTag = CreateObject("roRegex", "^[a-z]{2,3}(-[a-z0-9]{2,8})*$", "")
    knownAliases = {"fra":"fr", "fre":"fr", "deu":"de", "ger":"de"}
    for i = 0 to tracks.Count() - 1
        track = tracks[i]
        explicitLanguage = LCase(NativeAudioFieldText(track.Language).Trim())
        explicitRank = AudioTokenPenalty(explicitLanguage)
        metadataLanguage = LCase(tokens[i].Trim())
        metadataRank = AudioTokenPenalty(metadataLanguage)
        ' Español genérico no contradice una región; dos regiones opuestas sí.
        if (explicitRank = 0 and metadataRank = 200) or (explicitRank = 200 and metadataRank = 0) then return false
        ' Un idioma explícito fuera del catálogo de preferencias sigue siendo evidencia.
        if explicitRank = 1000 and metadataRank <= 200 and explicitLanguage <> "" and explicitLanguage <> "und" then return false
        ' La misma penalización no vuelve equivalentes dos etiquetas de idioma.
        if (explicitRank = 1000 or metadataRank = 1000) and explicitLanguage <> "und" and metadataLanguage <> "und"
            if languageTag.IsMatch(explicitLanguage) and languageTag.IsMatch(metadataLanguage)
                explicitPrimary = explicitLanguage.Split("-")[0]
                metadataPrimary = metadataLanguage.Split("-")[0]
                if knownAliases.DoesExist(explicitPrimary) then explicitPrimary = knownAliases[explicitPrimary]
                if knownAliases.DoesExist(metadataPrimary) then metadataPrimary = knownAliases[metadataPrimary]
                if explicitPrimary <> metadataPrimary then return false
            end if
        end if
        if explicitRank <> 1000 and metadataRank <> 1000
            if explicitRank > 200 or metadataRank > 200
                if explicitRank <> metadataRank then return false
            end if
            hasLanguageAnchor = true
        else if explicitLanguage <> "" and explicitLanguage <> "und" and explicitLanguage = metadataLanguage
            hasLanguageAnchor = true
        end if
    end for
    return hasLanguageAnchor
end function

' La preferencia se deriva sólo de un idioma explícito, no de un nombre
' de pista, metadato ordinal ni posición de inventario.
function NativeAudioLanguageIdentity(value as Dynamic) as String
    language = LCase(NativeAudioFieldText(value).Trim())
    if language = "" or language = "und" then return ""
    tag = CreateObject("roRegex", "^[a-z]{2,3}(-[a-z0-9]{2,8})*$", "")
    if not tag.IsMatch(language) then return ""
    aliases = {"es":"spa","esp":"spa","en":"eng","fr":"fra","fre":"fra","de":"deu","ger":"deu","pt":"por","ja":"jpn"}
    ' Normalizar sólo el idioma primario conserva la región del proveedor.
    ' Por ejemplo, en-US y eng-US son equivalentes, pero en-GB no lo es.
    primary = language.Split("-")[0]
    if primary = "und" then return ""
    if aliases.DoesExist(primary) then language = aliases[primary] + Mid(language, Len(primary) + 1)
    return language
end function

sub RememberNativeAudioRequest(requested as String)
    m.nativeAudioPreference = invalid
    if m.osdMode <> "vod" or m.top = invalid or m.video = invalid then return
    if m.top.vodContentId = invalid or m.top.vodContentId = "" then return
    tracks = m.video.availableAudioTracks
    if Type(tracks) <> "roArray" then return
    language = ""
    matches = 0
    for each track in tracks
        if NativeAudioTrackId(track) = requested
            matches += 1
            language = NativeAudioLanguageIdentity(track.Language)
        end if
    end for
    if matches <> 1 or language = "" then return
    m.nativeAudioPreference = {generation:m.vodGen, contentId:m.top.vodContentId,
        seriesId:m.top.vodSeriesContentId, attempt:m.audioMenuPlaybackSerial,
        trackId:requested, language:language, confirmed:false, scope:m.vodWatchAttemptScope, catalogContext:m.vodPlaybackCatalogContext}
    ConfirmNativeAudioPreference()
end sub

function OwnsNativeAudioPreference(preference as Object) as Boolean
    if m.osdMode <> "vod" or m.top = invalid or m.video = invalid then return false
    if m.top.vodContentId = invalid or m.top.vodContentId = "" then return false
    if preference.scope <> invalid
        if preference.scope <> m.vodWatchAttemptScope or preference.scope <> CurrentWatchScope() then return false
    end if
    if preference.catalogContext <> invalid
        if preference.catalogContext <> m.vodPlaybackCatalogContext or preference.catalogContext <> CurrentPortalCatalogContext() then return false
    end if
    return preference.generation = m.vodGen and preference.contentId = m.top.vodContentId and preference.seriesId = m.top.vodSeriesContentId
end function

sub ConfirmNativeAudioPreference()
    preference = m.nativeAudioPreference
    if preference = invalid or not OwnsNativeAudioPreference(preference) then return
    if preference.attempt <> m.audioMenuPlaybackSerial then return
    ' El mismo ID efectivo puede llegar como entero o cadena del Video.
    current = NativeAudioFieldText(m.video.currentAudioTrack)
    if current = "" or current <> preference.trackId then return
    tracks = m.video.availableAudioTracks
    if Type(tracks) <> "roArray" then return
    count = 0
    language = ""
    for each track in tracks
        if NativeAudioTrackId(track) = current
            count += 1
            language = NativeAudioLanguageIdentity(track.Language)
        end if
    end for
    if count = 1 and language = preference.language then preference.confirmed = true
end sub

sub RestoreNativeAudioPreference()
    preference = m.nativeAudioPreference
    if preference = invalid or not OwnsNativeAudioPreference(preference) then return
    if m.manualAudioSet <> true or preference.confirmed <> true or preference.attempt = m.audioMenuPlaybackSerial then return
    if m.audioTracksHaveNoticeEpoch <> true then return
    tracks = m.video.availableAudioTracks
    if Type(tracks) <> "roArray" then return
    candidate = ""
    matches = 0
    for each track in tracks
        tid = NativeAudioTrackId(track)
        if tid <> "" and NativeAudioLanguageIdentity(track.Language) = preference.language
            candidate = tid
            matches += 1
        end if
    end for
    if matches <> 1 then return
    identityCount = 0
    for each track in tracks
        if NativeAudioTrackId(track) = candidate then identityCount += 1
    end for
    if identityCount <> 1 then return
    ' La confirmación histórica acredita el idioma elegido, no la pista
    ' que está reproduciéndose ahora. Sólo una solicitud por intento.
    preference.attempt = m.audioMenuPlaybackSerial
    preference.trackId = candidate
    current = NativeAudioFieldText(m.video.currentAudioTrack)
    if current <> candidate then m.video.audioTrack = candidate
end sub

sub RestoreDurableNativeAudioPreference()
    owner = CurrentVodTrackOwner()
    if owner = invalid then return
    prior = m.nativeAudioPreference
    if m.manualAudioSet = true
        ' Sólo una solicitud durable sin confirmar puede reintentarse en otro intento.
        if prior = invalid or prior.durable <> true or not OwnsNativeAudioPreference(prior) then return
        if prior.attempt = owner.attempt then return
    end if
    if prior <> invalid and OwnsNativeAudioPreference(prior)
        if prior.attempt = owner.attempt then return
    end if
    record = ReadOwnedVodTrackRecord(owner)
    if record = invalid or record.audioLanguage = invalid then return
    tracks = m.video.availableAudioTracks
    if Type(tracks) <> "roArray" then return
    candidate = ""
    count = 0
    for each track in tracks
        tid = NativeAudioTrackId(track)
        if tid <> "" and NativeAudioLanguageIdentity(track.Language) = record.audioLanguage
            candidate = tid
            count += 1
        end if
    end for
    if count <> 1 then return
    count = 0
    for each track in tracks
        if NativeAudioTrackId(track) = candidate then count += 1
    end for
    if count <> 1 or not SameWatchAttempt(owner,CurrentVodTrackOwner()) or owner.catalogContext <> m.vodPlaybackCatalogContext then return
    owner.trackId = candidate
    owner.language = record.audioLanguage
    owner.confirmed = false
    owner.durable = true
    m.nativeAudioPreference = owner
    m.manualAudioSet = true
    m.video.audioTrack = candidate
    ConfirmNativeAudioPreference()
end sub
