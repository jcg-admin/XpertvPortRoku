"""Admite entradas y delega la comprobación de PE/CLR a Worker-02."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys

ROOT=Path(__file__).resolve().parents[2]
W02=ROOT/'research/worker02'
for version in ('inc-0009','inc-0010','inc-0011','inc-0012'):
    sys.path.insert(0,str(W02/version))
import stage_sdk
import output_contract_v2 as output_contract


def identity(data):
    return {'bytes':len(data),'sha256':hashlib.sha256(data).hexdigest()}


def approved_resource(revision, profile, contract, digest):
    contract=Path(contract).absolute()
    if contract.resolve()!=contract or not contract.is_file():
        raise ValueError('Autorización indirecta o ausente')
    raw=contract.read_bytes()
    if identity(raw)['sha256']!=digest:
        raise ValueError('Autorización no admitida')
    value=json.loads(raw)
    if (value['id']!='XPR-BLD-RESOURCE-0001-COORD-0020' or
            (value['revision'],value['profile'])!=(revision,profile) or
            profile not in ('optimized','diagnostic')):
        raise ValueError('Revisión o perfil no autorizado')
    contract_raw=(ROOT/'research/runs/coord-0020/resource-build-contract.json').read_bytes()
    if identity(contract_raw)['sha256']!=value['contract_sha256']:
        raise ValueError('Contrato transversal distinto')
    profile_raw=stage_sdk.blob(revision,'build/profile.json')
    if identity(profile_raw)!=value['channel_profile'] or json.loads(profile_raw)['version']!=value['channel_version']:
        raise ValueError('Perfil de canal distinto')
    return value['channel']


def validate_input(channel, expected):
    path=Path(channel).absolute()
    if path.resolve()!=path or not path.is_file():
        raise ValueError('Recurso ausente o indirecto')
    raw=path.read_bytes()
    if identity(raw)!=expected:
        raise ValueError('Identidad de Channel.zip distinta')
    return raw


def prepare(program, revision, profile, output, channel=None, contract=None, digest=None):
    subprocess.run(['git','-C',str(ROOT),'merge-base','--is-ancestor',revision,'HEAD'],check=True)
    output=Path(output).absolute()
    if output.resolve()!=output or output.exists():
        raise ValueError('Destino indirecto o ocupado')
    if program=='Bridge':
        if any((channel,contract,digest)):
            raise ValueError('Bridge no admite recurso')
        expected=None
    elif program=='Installer' and all((channel,contract,digest)):
        expected=approved_resource(revision,profile,contract,digest)
        validate_input(channel,expected)
    else:
        raise ValueError('Installer requiere recurso adjudicado')
    result=stage_sdk.stage(revision,profile,Path(output),Path(channel) if channel else None,
                           expected['sha256'] if expected else None)
    if result['channel']!=expected:
        raise ValueError('Identidad staged distinta')
    result['selected_project']=f'{program}/{program}.csproj'
    return result


def check_emitted(program, exe, channel=None, expected=None):
    if program=='Bridge':
        if channel is not None or expected is not None:
            raise ValueError('Bridge no admite recurso')
        return output_contract.check_bridge(exe)
    if program!='Installer' or channel is None or expected is None or identity(channel)!=expected:
        raise ValueError('Installer requiere canal autorizado')
    return output_contract.check_output(exe,channel)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--program',choices=('Bridge','Installer'),required=True)
    p.add_argument('--revision',required=True)
    p.add_argument('--profile',choices=('optimized','diagnostic'),required=True)
    mode=p.add_mutually_exclusive_group(required=True)
    mode.add_argument('--output',type=Path); mode.add_argument('--emitted',type=Path)
    p.add_argument('--channel',type=Path); p.add_argument('--authorization',type=Path); p.add_argument('--authorization-sha256')
    a=p.parse_args()
    if a.output:
        value=prepare(a.program,a.revision,a.profile,a.output,a.channel,a.authorization,a.authorization_sha256)
    else:
        if a.emitted.absolute().resolve()!=a.emitted.absolute():
            p.error('PE indirecto')
        if a.program=='Installer':
            if not all((a.channel,a.authorization,a.authorization_sha256)): p.error('Recurso no adjudicado')
            expected=approved_resource(a.revision,a.profile,a.authorization,a.authorization_sha256)
            channel=validate_input(a.channel,expected)
        else:
            if any((a.channel,a.authorization,a.authorization_sha256)): p.error('Bridge no admite recurso')
            expected=channel=None
        value=check_emitted(a.program,a.emitted.read_bytes(),channel,expected)
    print(json.dumps(value,indent=2))
