
function VodCodecForItem(it as Object) as String
    return it.codec
end function
function Hardware_CodecSupported(hw as Object, codec as String) as Dynamic
    if codec = "HEVC" then return hw.hevc
    return invalid
end function
function PcBridge_LoadHost() as String
    return m.host
end function
sub Ignore(f as String, cb = "" as String)
end sub
function FakeDialog() as Object
    return {ObserveField:Ignore, UnobserveField:Ignore, IsSameNode:FakeSame, id:"warning"}
end function
function FakeSame(other as Object) as Boolean
    return m.id = other.id
end function
function FakeNode() as Object
    return m.dlg
end function
function FakeField() as String
    return "buttonSelected"
end function
sub FakeFocus(value as Boolean)
end sub
function FakeScene() as Object
    return {}
end function
function SafeStr(v as Dynamic) as String
    return v.ToStr()
end function
sub StartVodPlayback(it as Object, seriesPlayback as Boolean, seriesId as String)
    m.calls = m.calls + 1
    m.itemId = it.id
end sub
function FakeChoice() as Integer
    return m.choice
end function
sub CheckResult(label as String, expected as Dynamic, actual as Dynamic)
    if expected = actual
        print "PASS ";label
    else
        print "FAIL ";label
        m.failures=m.failures+1
    end if
end sub
sub Setup(codec as String, capable as Dynamic, host as String)
    m.vodDetailItem = {codec:codec,id:"same-content"}
    m.vodDetailMode = "movie"
    m.vodDetailOverlay = {}
    m.vodDetailWarning = invalid
    m.top = {GetScene:FakeScene,SetFocus:FakeFocus,hardwareInfo:{hevc:capable}}
    m.calls=0
    m.itemId=""
    m.host=host
end sub
sub Main()
    m.failures=0
    Setup("HEVC",false,"")
    PlayVodDetail()
    CheckResult("CTA offers variant search","Buscar variante compatible",m.vodDetailWarning.buttons[0])
    CheckResult("catalog metadata not guaranteed",true,Instr(1,m.vodDetailWarning.message[0],"no se garantiza")>0)
    CheckResult("warning does not start by itself",0,m.calls)
    OnVodDetailWarning({GetData:FakeChoice,GetRoSGNode:FakeNode,GetField:FakeField,dlg:m.vodDetailWarning,choice:0})
    CheckResult("confirm starts unchanged normal pipeline",1,m.calls)
    CheckResult("same content remains selected","same-content",m.itemId)
    Setup("HEVC",false,"")
    PlayVodDetail()
    OnVodDetailWarning({GetData:FakeChoice,GetRoSGNode:FakeNode,GetField:FakeField,dlg:m.vodDetailWarning,choice:1})
    CheckResult("cancel does not start",0,m.calls)
    Setup("HEVC",invalid,"")
    PlayVodDetail()
    CheckResult("unknown capability does not suppress negotiation",1,m.calls)
    Setup("HEVC",false,"bridge.invalid")
    PlayVodDetail()
    CheckResult("explicit bridge keeps normal pipeline",1,m.calls)
    print "FAILURES=";m.failures
end sub
