sub Init()
    m.status = m.top.FindNode("status")
    m.started = false
    m.top.SetFocus(true)
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if not press or LCase(key) <> "ok" or m.started then return false
    origin = LabOrigin()
    if origin = "" then return true
    m.started = true
    m.duration = CreateObject("roSGNode", "VodDurTask")
    m.srt = CreateObject("roSGNode", "SrtTask")
    m.duration.url = origin + "/media/duration.ts"
    m.duration.headers = {}
    m.duration.ObserveField("duration", "LogDuration")
    m.srt.url = origin + "/media/synthetic.srt"
    m.srt.ObserveField("cues", "LogSrt")
    m.status.text = "Pruebas locales iniciadas; consulta la consola"
    print "XPR_TASK_LAB START"
    m.duration.control = "RUN"
    m.srt.control = "RUN"
    return true
end function

sub LogDuration()
    print "XPR_TASK_LAB DURATION "; m.duration.duration
end sub

sub LogSrt()
    print "XPR_TASK_LAB CUES "; FormatJson(m.srt.cues)
end sub
