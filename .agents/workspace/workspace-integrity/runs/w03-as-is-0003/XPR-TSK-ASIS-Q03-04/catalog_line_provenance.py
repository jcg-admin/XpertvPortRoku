"""Verifica localizadores mediante líneas fuente idénticas, sin afirmar semántica."""
from collections import Counter
from difflib import SequenceMatcher
from pathlib import Path
import hashlib,json,re,subprocess,sys
W=Path(sys.argv[1]);R=W/'reference';J=json.loads((W/'catalog-discriminant.json').read_text());APP='XuperTV Roku vmanguangua fixed/'
sha=lambda b:hashlib.sha256(b).hexdigest()
def gitfile(rev,path):
 r=subprocess.run(['git','-C',str(R),'show',f'{rev}:{APP}{path}'],capture_output=True)
 return r.stdout if r.returncode==0 else None
result=[]
for obs in J['observations']:
 if obs['scope']!='baseline':continue
 rev=obs['revision'];old=obs['catalog_last_commit']; tool=obs['tool']; line_index=1 if tool=='structure' else 2
 files={g['file'] for g in obs['groups']};maps={}; provenance={}
 for f in sorted(files):
  a=gitfile(old,f);b=gitfile(rev,f)
  provenance[f]={'record_source_sha256':None if a is None else sha(a),'observed_source_sha256':None if b is None else sha(b),'identical':a==b and a is not None}
  if a is not None and b is not None:
   aa=a.splitlines();bb=b.splitlines();m={}
   for x,y,n in SequenceMatcher(None,aa,bb,autojunk=False).get_matching_blocks():
    for i in range(n):m[x+i+1]=y+i+1
   maps[f]=m
 counts=Counter();pairs=[]
 for group in obs['groups']:
  if group['cause']!='unique_locator_shift_compatible':continue
  a=group['added'][0];r=group['removed'][0];f=group['file'];old_line=int(r[line_index]);new_line=int(a[line_index]);mapped=maps.get(f,{}).get(old_line)
  # El origen XML con línea cero no permite probar desplazamiento de línea.
  target_relation='not_applicable'
  if tool=='structure':
   x=re.search(r'@(.+):(\d+)$',r[-1]);y=re.search(r'@(.+):(\d+)$',a[-1]);
   if x and y:
    tf=x.group(1)
    if tf not in maps:
     src=gitfile(old,tf);dst=gitfile(rev,tf)
     if src is not None and dst is not None:
      m={}
      for i,j,n in SequenceMatcher(None,src.splitlines(),dst.splitlines(),autojunk=False).get_matching_blocks():
       for z in range(n):m[i+z+1]=j+z+1
      maps[tf]=m
    target_relation='exact_line_mapping' if tf==y.group(1) and maps.get(tf,{}).get(int(x.group(2)))==int(y.group(2)) else 'unresolved_target_mapping'
  status='source_exact_line_mapping' if old_line and mapped==new_line else 'lexical_only_or_unmapped'
  counts[status]+=1;counts['target_'+target_relation]+=1
  pairs.append({'file':f,'relation':group['relation'],'old_line':old_line,'new_line':new_line,'mapped_line':mapped,'origin_status':status,'target_status':target_relation,'signature':group['signature']})
 result.append({'tool':tool,'recorded_catalog_commit':old,'baseline':rev,'source_provenance':provenance,'pair_counts':dict(counts),'pairs':pairs,'limit':'SequenceMatcher establishes exact matching line blocks, not identity of dynamic behavior; repeated lines may align non-uniquely.'})
print(json.dumps(result,indent=2,ensure_ascii=False))
