import os,sys,subprocess,json,hashlib,shutil
from pathlib import Path
D=Path('/mnt/data/xpr-worker-02/exec0028');R=Path('/mnt/data/xpr-worker-02/exec0028/integrated/repo');sys.path.insert(0,str(R/'research/worker02/inc-0009'));sys.path.insert(0,str(R/'build/declarative'));import managed_build as mb;import build_recipe as recipe
rev='74992ee0e19e53abe13d359ea3be6316f422666b'; channel=Path('/mnt/data/xpr-worker-02/exec0028/package-probe/Channel.zip');sdk=D/'sdk';dotnet=sdk/'dotnet';csc=sdk/'sdk/8.0.428/Roslyn/bincore/csc.dll';ms=sdk/'sdk/8.0.428/MSBuild.dll';refs=D/'net48/build/.NETFramework/v4.8';profile=json.loads(recipe.blob(rev,'build/profile.json'));env=dict(os.environ,DOTNET_ROOT=str(sdk),DOTNET_CLI_HOME=str(D/'home'),DOTNET_SKIP_FIRST_TIME_EXPERIENCE='1',DOTNET_CLI_TELEMETRY_OPTOUT='1',DOTNET_NOLOGO='1',MSBUILDDISABLENODEREUSE='1',NUGET_PACKAGES=str(D/'nuget-cache'))
def run(args,cwd,log):
    p=subprocess.run(list(map(str,args)),cwd=cwd,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60);log.write_bytes(p.stdout);return p.returncode
results=[]
for conf in ('optimized','diagnostic'):
 for prog in ('Bridge','Installer'):
  for attempt in (1,2):
   label=f'{prog}-{conf}-{attempt}';stage=D/'stages'/label
   auth=R/f'research/runs/coord-0020/channel-authorization-{conf}.json';digest=hashlib.sha256(auth.read_bytes()).hexdigest();v=mb.prepare(prog,rev,conf,stage,channel if prog=='Installer' else None,auth if prog=='Installer' else None,digest if prog=='Installer' else None);work=stage/prog;folder=work/'refs';folder.mkdir();libraries=profile['shared']+profile[prog]
   for lib in libraries:shutil.copyfile(refs/(lib+'.dll'),folder/(lib+'.dll'))
   args=[dotnet,csc,*profile['options'],profile['profiles'][conf],'-out:'+prog+'.exe',*('-r:refs/'+lib+'.dll' for lib in libraries)]
   if prog=='Installer':args.append('-resource:Channel.zip,XuperTV-v3-fixed.zip')
   args+=['Version.cs','XuperTv'+prog+'.cs'];exit=run(args,work,D/(label+'-csc.log'));rec={'label':label,'revision':rev,'profile':conf,'program':prog,'attempt':attempt,'stage':v,'reference_identities':{lib:mb.identity((folder/(lib+'.dll')).read_bytes()) for lib in libraries},'csc_args':list(map(str,args)),'csc_exit':exit}
   if exit==0:
    data=(work/(prog+'.exe')).read_bytes();rec['csc_pe']=recipe.inspect(data);rec['csc_admission']=mb.check_emitted(prog,data,channel.read_bytes() if prog=='Installer' else None,v['channel']);
   # Direct entry point avoids CLI first-time NuGet mutex. Explicit paths and offline config.
   common=[dotnet,ms,prog+'.csproj','/nologo','/m:1','/nr:false','/p:UseSharedCompilation=false','/p:FrameworkPathOverride='+str(refs),'/p:TargetFrameworkRootPath='+str(refs.parent.parent),'/p:RestoreConfigFile='+str(stage/'NuGet.Config'),'/p:NuGetAudit=false']
   # No network sources; exact framework references supplied explicitly.
   restore=run(common+['/t:Restore','/v:minimal'],work,D/(label+'-restore.log'));rec['msbuild_restore_exit']=restore
   if restore==0:
    cmd=common+['/t:Build','/v:diag'];be=run(cmd,work,D/(label+'-msbuild.log'));rec['msbuild_args']=list(map(str,cmd));rec['msbuild_exit']=be
    dest=work/'bin/Debug'/f'{prog}.exe'
    if be==0:
     candidates=list((work/'bin').rglob(prog+'.exe'));assert len(candidates)==1,candidates;data=candidates[0].read_bytes();rec['msbuild_pe']=recipe.inspect(data);rec['msbuild_admission']=mb.check_emitted(prog,data,channel.read_bytes() if prog=='Installer' else None,v['channel']);rec['same_csc_msbuild']=rec.get('csc_pe',{}).get('sha256')==rec['msbuild_pe']['sha256']
   results.append(rec);(D/'build-results.json').write_text(json.dumps(results,indent=2,default=str)+'\n');print(label,exit,restore,rec.get('msbuild_exit'),rec.get('same_csc_msbuild'),flush=True)
