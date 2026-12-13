"""Prueba integración independiente y combinada; sin aprobación real de política."""
import hashlib,json,os,subprocess,sys
from pathlib import Path
from register_products import register
BASE=Path(__file__).resolve().parent; REF=BASE/'recovered/repo';U=BASE/'units'
HEAD='8d7b9184ccb448ec190f3d6b4b0e9a32815e2a0b'; OLD='51e035d3ebece63cb7692f02fd37b055ca169ef118b47cb70a152788f7f65786'
ENV=dict(os.environ,GIT_AUTHOR_NAME='Nestor Monroy',GIT_AUTHOR_EMAIL='46802445+NestorMonroy@users.noreply.github.com',GIT_COMMITTER_NAME='jcg-admin',GIT_COMMITTER_EMAIL='169318663+jcg-admin@users.noreply.github.com',PYTHONDONTWRITEBYTECODE='1')

def sha(raw):return hashlib.sha256(raw).hexdigest()
def git(root,*args):return subprocess.check_output(['git','-C',str(root),*args],env=ENV)
def commit(root,subject):
    git(root,'add','-A');git(root,'diff','--cached','--check');git(root,'commit','-m',subject,'-m','Preserve the approved reference and verify candidate identities.')
def verify(root,digest,label,expected=0,needle=None):
    p=subprocess.run([sys.executable,'-B','research/workspace.py','--baseline',HEAD,'--evolution-sha256',digest],cwd=root,env=ENV,text=True,capture_output=True)
    (BASE/(label+'.log')).write_text(p.stdout+p.stderr)
    assert p.returncode==expected,(label,p.returncode,p.stderr)
    if needle:assert needle in p.stdout+p.stderr,(label,needle,p.stderr)
    return p.stdout.strip()

def test_suites(root,ids,label):
    results={}
    def run(args,env,key):
        p=subprocess.run(args,cwd=root,env=env,text=True,capture_output=True);(BASE/(label+'-'+key+'.log')).write_text(p.stdout+p.stderr);assert p.returncode==0,(key,p.stderr);results[key]='PASS'
    if 'AP01-AP05' in ids:
        env=dict(ENV,PYTHONPATH=str(root/'build/toolchain'),XPR_TEST_ROOT=str(root));run([sys.executable,'-B','-m','unittest','discover','-s','build/toolchain','-p','test_legacy_interfaces.py'],env,'ap-new')
        env['PYTHONPATH']+=os.pathsep+str(root/'research/worker03/inc-0006')
        script="import unittest,test_activation,test_profiles; o=test_activation.ActivationTests.setUp\ndef fixture(self):\n o(self); self.cli.chmod(0o700); self.node.chmod(0o700)\ntest_activation.ActivationTests.setUp=fixture\ns=unittest.TestSuite([unittest.defaultTestLoader.loadTestsFromModule(m) for m in (test_activation,test_profiles)])\nraise SystemExit(not unittest.TextTestRunner().run(s).wasSuccessful())"
        run([sys.executable,'-B','-c',script],env,'ap-regression')
    if 'BLD04' in ids:run([sys.executable,'-B','-m','unittest','discover','-s','build/declarative','-p','test_package_facade.py'],dict(ENV,PYTHONPATH=str(root/'build/declarative')),'package')
    if 'BLD03-BLD05' in ids:
        run([sys.executable,'-B','-m','unittest','discover','-s','build/declarative','-p','test_managed_integration.py'],dict(ENV,PYTHONPATH=str(root/'build/declarative')),'managed')
        run([sys.executable,'-B','research/worker02/inc-0011/test_output_contract.py'],ENV,'managed-regression')
    return results

def one(label,ids):
    root=BASE/('verify-'+label);git(BASE,'clone','--no-local',str(REF),str(root));git(root,'remote','remove','origin');git(root,'config','core.hooksPath','.githooks')
    plans=[]
    for id in ids:
        plan=json.loads((U/(id+'.json')).read_text());patch=U/(id+'.patch');assert sha(patch.read_bytes())==plan['patch_sha256']
        for c in plan['changes']:
            p=root/c['path'];assert (not p.exists()) if c['before'] is None else sha(p.read_bytes())==c['before']['sha256']
        git(root,'apply','--check',str(patch));git(root,'apply',str(patch))
        for c in plan['changes']:assert sha((root/c['path']).read_bytes())==c['after']['sha256']
        plans.append(plan)
    commit(root,'Apply candidate integration units')
    registrations=[]
    for plan in plans:
        registrations.append(register(root,plan));commit(root,'Register candidate product identities')
    negative=None
    if 'AP01-AP05' in ids:
        verify(root,OLD,label+'-without-ap-transition',1,'build/node-tools.sh: versión activa no autorizada');negative='PASS'
        git(root,'apply',str(U/'AP-transition.patch'))
    if 'BLD03-BLD05' in ids:
        # Independent rejection of the changed W02 verifier in PE-only tree.
        if 'AP01-AP05' not in ids:verify(root,OLD,label+'-without-pe-transition',1,'output_contract.py: size')
        git(root,'apply',str(U/'PE-transition.patch'))
    digest=sha((root/'research/workspace-evolution.json').read_bytes())
    if digest!=OLD:
        commit(root,'Test proposed evolution identities');verify(root,OLD,label+'-old-digest-rejected',1,'SHA-256 de autorización distinto')
    # Test-only digest; not external coordination authorization.
    global_result=verify(root,digest,label+'-global')
    tests=test_suites(root,ids,label) if label=='combined' else {}
    git(root,'fsck','--full','--strict');assert not git(root,'status','--porcelain')
    return {'ids':ids,'head':git(root,'rev-parse','HEAD').decode().strip(),'registrations':registrations,'policy_sha256':digest,'global':global_result,'tests':tests,'boundary':'candidate policy digest used only for isolated verification; external adjudication pending'}
if __name__=='__main__':
    results={}
    for label,ids in [('ap',['AP01-AP05']),('package',['BLD04']),('pe',['BLD03-BLD05']),('combined',['AP01-AP05','BLD04','BLD03-BLD05'])]:
        results[label]=one(label,ids); print(label,results[label]['global'],flush=True)
        (BASE/'unit-verification.json').write_text(json.dumps(results,indent=2)+'\n')
