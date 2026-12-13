"""Propuesta de autorización de entradas; ensayo, no publicación canónica."""
import ast, hashlib, json, subprocess, sys
from pathlib import Path
BASE = Path(__file__).resolve().parent
ROOT = BASE/'bld04'
sys.path.insert(0, str(ROOT/'build/declarative'))
import package_channel as target
revision='74992ee0e19e53abe13d359ea3be6316f422666b'
raw = subprocess.check_output(['git','-C',str(ROOT),'show',revision+':build/candidates.py'])
profile = json.loads(subprocess.check_output(['git','-C',str(ROOT),'show',revision+':build/profile.json']))
# Reusar exactamente el staging de la receta vigente para esa revisión.
tree=ast.parse(raw); names={'require','run','sha','describe','stage'}
selected=ast.Module(body=[n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in names],type_ignores=[])
scope={'ROOT':ROOT,'CHANNEL':ROOT/'XuperTV Roku vmanguangua fixed','PROFILE':profile,'hashlib':hashlib,'subprocess':subprocess}
exec(compile(selected,'<staging Git adjudicado>','exec'),scope)
area=BASE/'experimental'; area.mkdir(exist_ok=False)
stage=area/'stage'; sources=scope['stage'](stage,revision)
auth_path=ROOT/'research/runs/coord-0020/channel-authorization-optimized.json'; auth=json.loads(auth_path.read_text()); assert auth['revision']==revision and auth['channel_version']==profile['version']
proposal={'revision':revision,'profile':'optimized','inputs':target.inventory(stage),'output':auth['channel']}
path=BASE/'experimental-input-proposal.json'; path.write_text(json.dumps(proposal,indent=2,sort_keys=True)+'\n')
digest=target.identity(path.read_bytes())['sha256']
# Digest calculado para experimento local, no autorización de Dirección.
actual=target.pack(stage,area/'Channel.zip',path,digest,revision,'optimized')
assert actual==auth['channel']
print(json.dumps({'revision':revision,'profile':'optimized','version':profile['version'],'source_blobs':len(sources),'entries':len(proposal['inputs']),'output':actual,'input_proposal_sha256':digest,'coord_authorization_sha256':target.identity(auth_path.read_bytes())['sha256'],'boundary':'local experimental admission using proposed input manifest; output matches coord-0020, no independent approval of input proposal or consumer qualification'},indent=2))
