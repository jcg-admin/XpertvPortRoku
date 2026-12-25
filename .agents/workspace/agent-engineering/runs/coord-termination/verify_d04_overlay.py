import sys,json,hashlib,subprocess
from collections import Counter
from pathlib import Path
repo, out = map(Path,sys.argv[1:])
rev='6d0781c99b68c715af214cd4af8ddb89d4b04e18'
folder='.agents/workspace/installer-decompilation/runs/w02-as-is-0007/XPR-TSK-ASIS-D04-08'
sha=lambda b:hashlib.sha256(b).hexdigest()
canon=lambda obj:json.dumps(obj,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()
def git(*args):
 return subprocess.check_output(['git','-C',str(repo),*args],stderr=subprocess.DEVNULL)
def raw(path, revision=rev):
 return git('show',f'{revision}:{path}')
def read(name):
 return json.loads(raw(f'{folder}/{name}.json'))
manifest=read('manifest')
for r in manifest['entries']:
 b=raw(f"{folder}/{r['path']}")
 assert len(b)==r['size'] and sha(b)==r['sha256'], r['path']
proposal=read('manifest_locator_proposal')
pre=raw(proposal['manifest_path'])
assert sha(pre)==proposal['manifest_preimage_sha256']
records=json.loads(pre)['artifacts']
disps=read('manifest_locator_dispositions')['artifacts']
assert len(disps)==len(proposal['forward'])==len(proposal['inverse'])==51
overlay={}
def add(step):
 assert step['operation']=='add'
 if step['key'] in overlay: raise ValueError('collision')
 overlay[step['key']]=step['value']
def remove(step):
 assert step['operation']=='remove'
 if step['key'] not in overlay or overlay[step['key']]!=step['expected_value']: raise ValueError('missing or drifted')
 del overlay[step['key']]
for row, step in zip(disps,proposal['forward']):
 idx=row['record_index']
 assert records[idx]==row['historical_record']
 assert step['key']==f'artifact:{idx}' and row['historical_pointer']==f'/artifacts/{idx}'
 assert step['value']['historical_record_sha256']==row['historical_record_sha256']
 assert step['value']['active_candidate']==row['active_candidate']
 assert not row['active_candidate']['retirement_authorized']
 add(step)
try: add(proposal['forward'][0])
except ValueError: pass
else: raise AssertionError('collision not rejected')
wrong=dict(proposal['inverse'][0],expected_value={})
try: remove(wrong)
except ValueError: pass
else: raise AssertionError('drift not rejected')
overlay_sha=sha(canon(overlay))
for step in proposal['inverse']:remove(step)
assert not overlay and pre==raw(proposal['manifest_path'])
try: remove(proposal['inverse'][0])
except ValueError: pass
else: raise AssertionError('missing locator not rejected')
rels=read('residual_consumer_dispositions')
count=Counter(r['prior']['resolution'] for r in rels['relations'])
assert count=={'REFERENCE_REVIEW_PENDING':7,'ACTIVE_CONSUMER_RUNTIME_OR_AUTHORITY_PENDING':15}
assert Counter(r['disposition'] for r in rels['relations'])==rels['counts']
consumers=[]
for r in rels['relations']:
 assert not r['execution_performed'] and r['reason']
 ident=r['consumer_current_identity']
 recovered=None
 for path in dict.fromkeys((r['prior']['consumer'],r['consumer_proposed_location'])):
  try: b=raw(path,r['consumer_current_revision'])
  except subprocess.CalledProcessError: continue
  if sha(b)==ident['sha256']:
   recovered=path; break
 if recovered is None:
  try: b=git('cat-file','blob',ident['git_blob'])
  except subprocess.CalledProcessError:
   consumers.append({'consumer':r['prior']['consumer'],'source':r['prior']['source'],'scope':'unresolved'})
   continue
 consumers.append({'consumer':r['prior']['consumer'],'source':r['prior']['source'],'scope':'revision_and_path' if recovered else 'exact_blob_only','path':recovered})
 assert len(b)==ident['size'] and sha(b)==ident['sha256']
 for site in r['evidence_sites']:
  assert b.decode().splitlines()[site['line']-1].strip()==site['text'].strip(), site
dest=[]
for r in disps:
 c=r['active_candidate']
 try: git('cat-file','-e',c['destination_tree']+'^{tree}')
 except subprocess.CalledProcessError: dest.append(r['historical_pointer'])
prior_folder=folder.replace('w02-as-is-0007/XPR-TSK-ASIS-D04-08','w02-as-is-0006/XPR-TSK-ASIS-D04-07')
retained=[r for r in json.loads(raw(prior_folder+'/migration_inventory.json'))['routes'] if r['disposition']=='RETAINED_WITH_REASON']
assert len(retained)==9 and all(not r['destination'] and r['reason'] for r in retained)
assert {r['active_candidate']['source'] for r in disps if r['active_candidate']['retained']} <= {r['source'] for r in retained}
retained_results=[]
for r in retained:
 b=raw(r['source'])
 identity=r['identity']
 assert len(b)==identity['size'] and sha(b)==identity['sha256'],r['source']
 retained_results.append(r['source'])
receipt={'retentions_verified':retained_results,'review_revision':rev,'task':'XPR-TSK-ASIS-D04-08','manifest_entries_verified':len(manifest['entries']),'relations':dict(count),'relation_dispositions':rels['counts'],'consumer_recovery':consumers,'aggregate_unchanged':True,'reversible_rows':51,'negative_controls':['collision','missing','drift'],'overlay_independent_sha256':overlay_sha,'destination_tree_missing':dest,'historical_consumers_executed':0,'acceptance_granted':False}
out.write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps({**receipt,'destination_tree_missing':len(dest)},indent=2))

