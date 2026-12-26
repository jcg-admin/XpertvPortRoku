from pathlib import Path
import re, subprocess, sys, tempfile
app=Path(sys.argv[1])
theme=(app/"source/VisualTheme.brs").read_bytes()
view=(app/"components/DebugScreen.brs").read_bytes()
highlight,=re.findall(rb"(?ms)^sub Highlight\(\).*?^end sub\r?$",view)
fixture=b"""
sub Main()
    m.bgs = [{}, {}]
    m.items = [{}, {}]
    m.idx = 0
    Highlight()
    if m.bgs[0].color <> "0x4F01A3FF" or m.bgs[1].color <> "0x1B2136F2" then return
    if m.items[0].color <> "0x0D0E12FF" or m.items[1].color <> "0xF8FAFCFF" then return
    print "PASS first selection ";m.bgs[0].color;" ";m.bgs[1].color;" ";m.items[0].color;" ";m.items[1].color
    m.idx = 1
    Highlight()
    if m.bgs[1].color <> "0x4F01A3FF" or m.bgs[0].color <> "0x1B2136F2" then return
    if m.items[1].color <> "0x0D0E12FF" or m.items[0].color <> "0xF8FAFCFF" then return
    print "PASS second selection ";m.bgs[0].color;" ";m.bgs[1].color;" ";m.items[0].color;" ";m.items[1].color
    print "SUMMARY 2 PASS 0 FAIL"
end sub
"""
with tempfile.TemporaryDirectory() as temporary:
    stage=Path(temporary)
    program=stage/"theme_check.brs"
    program.write_bytes(theme+b"\n"+highlight+b"\n"+fixture)
    (stage/"manifest").write_text("title=Visual theme equivalence\nmajor_version=1\n")
    result=subprocess.run([sys.argv[2],"-r",str(stage),str(program)],capture_output=True,text=True,check=True,timeout=20)
    assert not result.stderr, result.stderr
    assert result.stdout.endswith("SUMMARY 2 PASS 0 FAIL\n"), result.stdout
    print(result.stdout,end="")
