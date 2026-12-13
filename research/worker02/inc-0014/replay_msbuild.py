import pathlib,subprocess,os,sys,json,hashlib,shutil
D=pathlib.Path('/mnt/data/xpr-worker-02/exec0030');R=D/'integrated/repo';E=D/'msbuild-evidence';S=pathlib.Path('/mnt/data/xpr-worker-02/exec0028/sdk');dotnet=S/'dotnet';refs=S.parent/'net48/build/.NETFramework/v4.8';channel=pathlib.Path('/mnt/data/xpr-worker-02/exec0028/package-probe/Channel.zip');sys.path.insert(0,str(R/'build/declarative'));import managed_build as mb;import build_recipe as recipe
rev='74992ee0e19e53abe13d359ea3be6316f422666b';profile=json.loads(recipe.blob(rev,'build/profile.json'));co=json.loads((R/'research/runs/coord-0028/build-results.json').read_bytes());by={r['label']:r for r in co};out=json.loads((E/'msbuild-results.json').read_text()) if (E/'msbuild-results.json').exists() else []
root=D/'msbuild-replay';root.mkdir(exist_ok=True)
for conf in ('optimized','diagnostic'):
 for prog in ('Bridge','Installer'):
  for attempt in (1,2):
   label=f'{prog}-{conf}-{attempt}'
   if label in {x['label'] for x in out}: continue
   stage=root/label
   if stage.exists(): stage=root/(label+'-retry')
   auth=R/f'research/runs/coord-0020/channel-authorization-{conf}.json';digest=hashlib.sha256(auth.read_bytes()).hexdigest();v=mb.prepare(prog,rev,conf,stage,channel if prog=='Installer' else None,auth if prog=='Installer' else None,digest if prog=='Installer' else None);work=stage/prog;folder=work/'refs';folder.mkdir()
   for lib in profile['shared']+profile[prog]:shutil.copyfile(refs/(lib+'.dll'),folder/(lib+'.dll'))
   env=dict(os.environ,DOTNET_ROOT=str(S),DOTNET_CLI_HOME=str(D/'msbuild-home'),XDG_RUNTIME_DIR=str(D/'msbuild-xdg'),TMPDIR=str(D/'msbuild-tmp'),DOTNET_CLI_TELEMETRY_OPTOUT='1',DOTNET_NOLOGO='1',DOTNET_GENERATE_ASPNET_CERTIFICATE='false',DOTNET_ADD_GLOBAL_TOOLS_TO_PATH='false',MSBUILDDISABLENODEREUSE='1',NUGET_PACKAGES=str(D/'msbuild-nuget'));env.pop('DOTNET_SKIP_FIRST_TIME_EXPERIENCE',None)
   args=[str(dotnet),'msbuild',prog+'.csproj','/nologo','/m:1','/nr:false','/p:UseSharedCompilation=false','/p:FrameworkPathOverride='+str(refs),'/p:TargetFrameworkRootPath='+str(refs.parent.parent),'/p:RestoreConfigFile='+str(stage/'NuGet.Config'),'/p:NuGetAudit=false'];row={'label':label,'revision':rev,'profile':conf,'program':prog,'attempt':attempt,'stage':v,'command':args,'private_env':{k:env[k] for k in ('XDG_RUNTIME_DIR','TMPDIR','DOTNET_CLI_HOME','DOTNET_ROOT','NUGET_PACKAGES')}}
   def run(cmd,name):
    p=subprocess.run(cmd,cwd=work,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=60);(E/(label+'-'+name+'.log')).write_bytes(p.stdout);return p.returncode
   row['restore_exit']=run(args+['/t:Restore','/v:minimal'],'restore'); print(label,'restore',row['restore_exit'],flush=True)
   if row['restore_exit']==0:
    asset=work/'obj/project.assets.json'; row['generated_assets']=mb.identity(asset.read_bytes()) if asset.exists() else None;row['build_exit']=run(args+['/t:Build','/v:diag'],'build');print(label,'build',row['build_exit'],flush=True)
    if row['build_exit']==0:
     candidates=list((work/'bin').rglob(prog+'.exe')); assert len(candidates)==1,candidates; data=candidates[0].read_bytes();row['pe']=recipe.inspect(data);row['admission']=mb.check_emitted(prog,data,channel.read_bytes() if prog=='Installer' else None,v['channel']);row['same_roslyn']=row['pe']['sha256']==by[label]['csc_pe']['sha256'];row['path']=str(candidates[0]);print(label,'same_roslyn',row['same_roslyn'],flush=True)
   out.append(row);(E/'msbuild-results.json').write_text(json.dumps(out,indent=2)+'\n')
   if row['restore_exit']!=0 or row.get('build_exit')!=0: sys.exit(2)
