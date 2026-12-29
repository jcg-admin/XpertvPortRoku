"""Compara rechazo por nodo, cabecera producida por brs y retiro HTTP real."""
import json
from pathlib import Path

from roku.source_locator import current_product, revision_bytes
import subprocess
import tempfile

from bridge import APP, BRS, TASK
from session_race import BASE, ROOT, SOURCE, RACE, run

PLAYER = APP / "components/5ac93.brs"
STUB = r"""
sub FlashAV(text)
end sub
sub PlayUrl(url, headers, isLive, stream)
    m.played = url
end sub
function PcBridge_LoadHost()
    return "changed"
end function
sub SetVodPlaybackState(state)
end sub
function MockWait(ms,port)
    return {code:200, body:"{""ok"":true}",kind:"roUrlEvent"}
end function
sub Main()
    m.top = {}
    m.spinner = {}
    m.vodGen = 7
    m.bridgeTask = {
        bridgeHost:"producer"
        IsSameNode:function(src)
            return src = "new"
        end function
    }
    evt = {
        GetData:function()
            return m.data
        end function
        GetRoSGNode:function()
            return m.node
        end function
    }
    evt.node = "new"
    evt.data = {ok:true,generation:7,sid:"s1",playUrl:"new",encoder:"test"}
    OnBridgeSessionResult(evt)
    evt.node = "old"
    evt.data = {ok:true,generation:7,sid:"s0",playUrl:"old",encoder:"test"}
    OnBridgeSessionResult(evt)
    StopPcBridge()
    m.top = m.bridgeStopTask
    m.fake = {
        SetMessagePort:sub(port)
        end sub
        SetUrl:sub(addr)
            m.addr = addr
        end sub
        AddHeader:sub(k,v)
            if k = "X-XuperTV-Sid" then m.sid = v
        end sub
        AsyncPostFromString:function(b)
            return true
        end function
    }
    RunBridgeTask()
    print "@" + FormatJson({url:m.fake.addr,sid:SafeStr(m.fake.sid),played:m.played})
end sub
"""
STOP = r"""
    void Run(bool original) {
        listener = new TcpListener(IPAddress.Loopback,0);
        listener.Start();
        DefaultPort = ((IPEndPoint)listener.LocalEndpoint).Port;
        try {
            int pid = Publish("s1");
            long owner = sessionEpoch;
            int result = Request("s0");
            bool alive = activeSid=="s1" && sessionEpoch==owner && activeFfmpeg!=null && !activeFfmpeg.HasExited;
            Console.WriteLine($"parada atrasada HTTP {result} productor vigente {alive}");
            Check(alive!=original && result==(original ? 200 : 409),"sid anterior");
            if (!original) Check(Request("s1")==200,"parada vigente");
            Retire("s1",pid);
            int other = Publish("s2");
            Check(Request("")==200,"parada global");
            Retire("s2",other);
            Console.WriteLine($"parada global HTTP 200 EOF {closed} hijos retirados 2");
        } finally { KillActiveStream(); listener.Stop(); }
    }
    static void Main(string[] args) {new LocalBridge().Run(args.Length!=0);}
}
"""


def read(path, original):
    path = Path(path)
    if path.is_relative_to(APP):
        relative = path.relative_to(APP).as_posix()
        return (revision_bytes(ROOT, BASE, relative).decode("utf-8") if original
                else current_product(ROOT, relative).read_text(encoding="utf-8"))
    if original:
        return subprocess.check_output(
            ["git", "show", BASE + ":" + str(path).replace(
                "xupertv-roku", "XuperTV Roku vmanguangua fixed", 1)],
            cwd=ROOT, text=True,
        )
    return path.read_text(encoding="utf-8")


def client(original):
    player = read(PLAYER, original)
    code = player[player.index("sub OnBridgeSessionResult("):player.index("function StreamFormatForUrl(")]
    code = code.replace('CreateObject("roSGNode", "BridgeTask")', '{}')
    task = read(TASK, original)
    code += task[task.index("sub RunBridgeTask"):]
    code = code.replace('CreateObject("roUrlTransfer")', 'm.fake').replace('CreateObject("roMessagePort")', '0')
    code = code.replace('wait(', 'MockWait(').replace('type(msg)', 'msg.kind')
    code = code.replace('msg.GetResponseCode()', 'msg.code').replace('msg.GetString()', 'msg.body')
    safe = read(APP/"source/d29a3.brs", original).split("function SafeStr(", 1)[1]
    code += "\nfunction SafeStr(" + safe.split("end function", 1)[0] + "end function\n" + STUB
    with tempfile.TemporaryDirectory() as tmp:
        Path(tmp, "test.brs").write_text(code)
        lines = subprocess.check_output([BRS, "test.brs"], cwd=tmp, text=True, timeout=20)
    result = json.loads(lines.split('@')[-1])
    print(result)
    expected = ("old", "", "changed") if original else ("new", "s1", "producer")
    if (result["played"],result["sid"],result["url"]) != (expected[0],expected[1],"http://"+expected[-1]+"/stop"):
        raise AssertionError(result)


if __name__ == "__main__":
    control = RACE[:RACE.index("    void Run(")]
    control = control.replace("CountdownEvent reads;", "CountdownEvent reads = new(0);")
    start = control.index("        stream.Write(")
    end = control.index("        using var output")
    control = control[:start]+r'''
        string header = path=="" ? "" : "X-XuperTV-Sid: "+path+"\r\n";
        stream.Write(Encoding.ASCII.GetBytes("POST /stop HTTP/1.1\r\nHost: localhost\r\n"+header+"Content-Length: 2\r\n\r\n{}"));
''' + control[end:] + STOP
    for previous in (True, False):
        client(previous)
        run(read(SOURCE.relative_to(ROOT), previous), previous, control)
