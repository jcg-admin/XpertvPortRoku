"""Ejecuta la selección productiva de recuperación bajo proveedores sintéticos."""
from pathlib import Path
import re
import subprocess
import sys

repo, rev, output = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
app = "XuperTV Roku vmanguangua fixed/"
parts = []
for path, kind, name in [("components/17c82.brs", "function", "FindStartupChannel"),
                         ("source/d29a3.brs", "function", "SafeStr")]:
    path = app + path
    src = (repo / path).read_bytes() if rev == "WORKTREE" else subprocess.check_output(
        ["git", "-C", str(repo), "show", f"{rev}:{path}"])
    match = re.search(rb"^" + kind.encode()+rb" "+name.encode()+rb"\(.*?^end "+kind.encode()+rb"\r?\n",
                      src, re.M | re.S)
    if match is None:
        raise ValueError(f"Missing declaration: {name}")
    parts.append(match[0])
parts.append(b"""
function LiveProviderId() as String
    return "current"
end function
function GetCatId(item as Object) as Integer
    return item.id
end function
function LiveStableId(item as Object) as String
    return item.id
end function
function IsLocked(item as Object) as Boolean
    return item.locked = true
end function
sub Fixture(label as String, provider as String, locked as Boolean, expected as Integer)
    m.categories = [{id:1, name:"News"}]
    m.catIdx = 0
    m.items = [{id:"first", locked:false}, {id:"persisted", locked:locked}]
    m.startupRecord = {provider:provider,categoryId:"1",channelId:"persisted"}
    check_value(label, expected, FindStartupChannel())
end sub
sub Main()
    m.failures = 0
    Fixture("foreign provider with same category", "other", false, 0)
    Fixture("current provider recovery", "current", false, 1)
    Fixture("legacy record without provider marker", "", false, 1)
    Fixture("locked recovered channel", "current", true, 0)
    print "FAILURES=";m.failures
end sub
""")
output.write_bytes(b"\n".join(parts))
