from pathlib import Path
import re,sys

body=Path(sys.argv[1]).read_bytes()
settings=Path("settings.brs").read_bytes()
def extract(src, symbol):
    match=re.search(rb"^(function|sub) "+symbol.encode()+rb"\(.*?^end \1\r?\n", src, re.M|re.S)
    assert match, symbol
    return match[0]
default=extract(body,"PcBridge_DefaultHost")
load=extract(body,"PcBridge_LoadHost")
dialog=extract(settings,"OpenBridgeDialog")
old=b'CreateObject("roRegistrySection", "xuper_prefs")'
assert load.count(old)==1
load=load.replace(old,b'FakeRegistry("xuper_prefs")')
old=b'CreateObject("roSGNode", "StandardKeyboardDialog")'
assert dialog.count(old)==1
dialog=dialog.replace(old,b'FakeDialog("StandardKeyboardDialog")')
Path(sys.argv[2]).write_bytes(b'\n'.join([default,load,dialog,Path("doubles.brs").read_bytes()]))
