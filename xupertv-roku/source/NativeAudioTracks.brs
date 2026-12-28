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

function ResolveEffectiveNativeAudioTrack(video as Dynamic) as String
    if video = invalid then return ""
    if video.HasField("currentAudioTrack")
        cat = video.currentAudioTrack
        if type(cat) = "roString" or type(cat) = "String"
            if cat <> "" then return cat
        else if type(cat) = "roAssociativeArray"
            tid = NativeAudioTrackId(cat)
            if tid <> "" then return tid
        end if
    end if
    ' Si Roku aún no informó la pista reproducida, conservar la selección.
    if video.HasField("audioTrack")
        atId = NativeAudioFieldText(video.audioTrack)
        if atId <> "" then return atId
    end if
    return ""
end function
