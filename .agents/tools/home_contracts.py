"""Ensaya reloj, arranque y campos públicos sobre plantillas ficticias."""
import json
from pathlib import Path
import re
import subprocess
import tempfile

from roku.source_locator import current

root = Path(__file__).resolve().parents[2]
app = root / "xupertv-roku"
intro = current(app, "components/29bd4.brs").read_text().split("sub PlayStartupIntro()")[1].split("end sub")[0]
assert "duration = 0.5" in intro and "OnIntroTimeout" in intro and "introAudio" not in intro


def extract(module, name):
    code = current(app, f"source/{module}.brs").read_text()
    return re.search(r"(?ms)^function " + name + r"\(.*?^end function", code)[0] + "\n"


program = "".join(extract(*key) for key in [
    ("ClockDisplay", "FormatClock12h"), ("d29a3", "SafeStr"), ("a7f19", "JsonEsc"), ("72ab4", "v4a32")])
program += '''
function Hours()
    return m.h
end function
function Minutes()
    return m.mn
end function
function v4a21()
    entry = {tpl: "{""type"":""0""}"}
    return {ops: {itemData: entry, other: entry}, key: ""}
end function
function v4a31(args)
    return {}
end function
function v4a28(tpl, args)
    return tpl
end function
function v4a04(payload, key)
    return payload
end function
sub Main()
    for h = 0 to 23
        for minute = 0 to 59
            print FormatClock12h({h: h, mn: minute, GetHours: Hours, GetMinutes: Minutes})
        end for
    end for
    print v4a32("itemData", {})
    print v4a32("itemData", {itemType: ""})
    print v4a32("other", {itemType: "series"})
    print v4a32("itemData", {itemType: "a" + Chr(34) + Chr(92) + "b"})
end sub
'''
with tempfile.TemporaryDirectory() as temp:
    path = Path(temp) / "home.brs"
    path.write_text(program)
    result = subprocess.check_output([root.parent / ".xpr/node_modules/.bin/brs", path], cwd=temp, text=True)
lines = result.splitlines()
assert lines[:1440] == [f"{h % 12 or 12}:{minute:02} {'AM' if h < 12 else 'PM'}" for h in range(24) for minute in range(60)], lines[:5]
assert [json.loads(s) for s in lines[1440:]] == [{"type": "0"}] * 3 + [{"type": 'a"\\b'}], lines
print("Inicio por temporizador, 1440 minutos y 4 plantillas correctas")
