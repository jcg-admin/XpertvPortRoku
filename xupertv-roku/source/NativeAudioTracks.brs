function NativeAudioTrackId(track as Object) as String
    tid = SafeStr(track.Track)
    if tid = "" then tid = SafeStr(track.TrackName)
    if tid = "" then tid = SafeStr(track.Id)
    return tid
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
        atId = SafeStr(video.audioTrack)
        if atId <> "" then return atId
    end if
    return ""
end function
