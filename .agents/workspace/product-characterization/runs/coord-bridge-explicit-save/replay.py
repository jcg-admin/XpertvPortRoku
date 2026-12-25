import difflib, pathlib, re, subprocess, sys
repo, rev = sys.argv[1:3]
path = "XuperTV Roku vmanguangua fixed/components/41e70.brs"
before = subprocess.check_output(["git","-C",repo,"show",f"{rev}:{path}"]).decode()
after = before.replace('    if cur = "" then cur = PcBridge_DefaultHost()\n','',1).replace('    if idx = 0\n        PcBridge_SaveHost(textVal)','    if idx = 0\n        if textVal = "" then return\n        PcBridge_SaveHost(textVal)',1)
assert before != after
pathlib.Path('bridge-save.patch').write_text(''.join(difflib.unified_diff(before.splitlines(True),after.splitlines(True),'a/'+path,'b/'+path)))
for name,src in [('red',before),('green',after)]:
 parts=[re.search(r'^sub '+symbol+r'\(.*?^end sub\r?\n',src,re.M|re.S)[0] for symbol in ('OpenBridgeDialog','OnBridgeDlgButton')]
 parts[0]=parts[0].replace('CreateObject("roSGNode", "StandardKeyboardDialog")','FakeDialog()')
 pathlib.Path(name+'.brs').write_text('\n'.join(parts)+pathlib.Path('doubles.brs').read_text())
