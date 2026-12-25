sub Init()
    m.video = m.top.FindNode("video")
    m.menu = m.top.FindNode("menu")
    m.status = m.top.FindNode("status")
    m.caseId = ""
    m.active = false
    m.cases = [
        { id: "ROKU-LAN-HLS-VIDEO", path: "video/index.m3u8", format: "hls" }
        { id: "ROKU-LAN-HLS-AV", path: "av/index.m3u8", format: "hls" }
        { id: "ROKU-LAN-TS-AV", path: "av.ts", format: "" }
        { id: "ROKU-LAN-SUBRIP", path: "av/index.m3u8", format: "hls" }
    ]
    root = CreateObject("roSGNode", "ContentNode")
    for each row in m.cases
        item = root.CreateChild("ContentNode")
        item.title = row.id
    end for
    m.menu.content = root
    m.menu.ObserveField("itemSelected", "StartCase")
    m.video.ObserveField("state", "ObserveVideo")
    m.menu.SetFocus(true)
end sub

sub StartCase()
    if m.active then return
    idx = m.menu.itemSelected
    if idx < 0 or idx >= m.cases.Count() then return
    base = FixtureOrigin()
    if base = "" then
        m.status.text = "Falta configurar origen LAN"
        return
    end if
    row = m.cases[idx]
    content = CreateObject("roSGNode", "ContentNode")
    content.url = base + "/media/" + row.path
    if row.format <> "" then content.streamFormat = row.format
    if row.id = "ROKU-LAN-SUBRIP"
        subtitle = base + "/media/diagnostic.srt"
        content.SubtitleTracks = [{ Language: "spa", Description: "XPR diagnostico", TrackName: subtitle }]
    end if
    m.caseId = row.id
    m.active = true
    m.menu.visible = false
    m.video.visible = true
    m.video.content = content
    m.video.SetFocus(true)
    print "XPR_DIAGNOSTIC START " + m.caseId
    m.video.control = "play"
end sub

sub ObserveVideo()
    if not m.active then return
    state = m.video.state
    print "XPR_DIAGNOSTIC STATE " + m.caseId + " " + state
    if state = "error"
        print "XPR_DIAGNOSTIC ERROR_CODE " + m.caseId; m.video.errorCode
        ShowMenu("Error observado")
    else if state = "finished"
        ShowMenu("Finalizado; confirma resultado observado")
    end if
end sub

sub ShowMenu(message as String)
    m.active = false
    m.video.visible = false
    m.menu.visible = true
    m.status.text = message
    m.menu.SetFocus(true)
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press and key = "back" and m.active
        print "XPR_DIAGNOSTIC STOP " + m.caseId
        ShowMenu("Detenido por operador")
        m.video.control = "stop"
        return true
    end if
    return false
end function
