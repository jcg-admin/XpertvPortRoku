function NativeAudioFieldText(value as Dynamic) as String
    fieldType = Type(value)
    if fieldType = "String" or fieldType = "roString" then return value
    if fieldType = "Integer" or fieldType = "roInt" or fieldType = "roInteger" then return value.ToStr()
    if fieldType = "LongInteger" or fieldType = "roLongInteger" then return value.ToStr()
    return ""
end function

function NativeAudioTrackId(track as Dynamic) as String
    if Type(track) <> "roAssociativeArray" then return ""
    tid = NativeAudioFieldText(track.Track)
    if tid = "" then tid = NativeAudioFieldText(track.TrackName)
    if tid = "" then tid = NativeAudioFieldText(track.Id)
    return tid
end function

function NativeAudioRosterHasIdentities(tracks as Object) as Boolean
    seen = CreateObject("roAssociativeArray")
    seen.SetModeCaseSensitive()
    for each track in tracks
        tid = NativeAudioTrackId(track)
        if tid = "" or seen.DoesExist(tid) then return false
        seen[tid] = true
    end for
    return true
end function

function ResolveEffectiveNativeAudioTrack(video as Dynamic, allowRequested = true as Boolean) as String
    if video = invalid then return ""
    if video.HasField("currentAudioTrack")
        cat = video.currentAudioTrack
        if Type(cat) = "roAssociativeArray"
            tid = NativeAudioTrackId(cat)
        else
            tid = NativeAudioFieldText(cat)
        end if
        if tid <> "" then return tid
    end if
    ' Si Roku aún no informó la pista reproducida, conservar la selección.
    if allowRequested and video.HasField("audioTrack")
        atId = NativeAudioFieldText(video.audioTrack)
        if atId <> "" then return atId
    end if
    return ""
end function

function NativeAudioSelectionRetired(video as Dynamic) as Boolean
    ' El renderer puede terminar antes de que el controlador reciba su aviso.
    if m.osdMode = "vod"
        state = m.vodPlaybackState
        if state = "PLAYBACK_FAILED" or state = "PLAYBACK_CANCELLED" or state = "PLAYBACK_FINISHED" then return true
    end if
    if video = invalid then return false
    state = video.state
    return state = "error" or state = "finished" or state = "stopped"
end function
