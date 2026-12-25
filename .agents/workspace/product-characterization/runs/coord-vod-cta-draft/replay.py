"""Verifica el aviso VOD sin red, registro real ni reproducción."""
import difflib,re,subprocess,sys
from pathlib import Path
path="XuperTV Roku vmanguangua fixed/components/17c82.brs"
src=subprocess.check_output(["git","-C",sys.argv[1],"show",sys.argv[2]+":"+path]).decode()
a=src.index('sub PlayVodDetail()'); b=src.index('sub OnVodDetailWarning(',a)
detail=src[a:b].replace('codec + " está confirmado para este contenido, pero este Roku informó que no puede decodificarlo."','"El catálogo o historial indica " + codec + ", que este Roku no admite. Podemos buscar otra variante; no se garantiza que exista."').replace('"Intentar reproducir"','"Buscar variante compatible"')
assert detail!=src[a:b]
after=src[:a]+detail+src[b:]
Path("vod-cta.patch").write_text(''.join(difflib.unified_diff(src.splitlines(True),after.splitlines(True),'a/'+path,'b/'+path)))
for name,raw in [('red',src),('green',after)]:
 parts=[re.search(r'^sub '+symbol+r'\(.*?^end sub\r?\n',raw,re.M|re.S)[0] for symbol in ('StartVodDetailPlayback','PlayVodDetail','OnVodDetailWarning')]
 parts[1]=parts[1].replace('CreateObject("roSGNode", "StandardMessageDialog")','FakeDialog()')
 Path(name+'.brs').write_text('\n'.join(parts)+Path('doubles.brs').read_text())
