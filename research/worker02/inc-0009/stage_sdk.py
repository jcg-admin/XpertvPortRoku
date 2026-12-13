"""Prepara entradas declarativas aisladas; no restaura ni ejecuta MSBuild."""
import argparse
import io
import json
import re
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

from build_recipe import ROOT, CHANNEL, blob, identity, sha


PROPERTIES = {
    'TargetFramework': 'net48', 'OutputType': 'WinExe',
    'PlatformTarget': 'AnyCPU', 'Prefer32Bit': 'false',
    'LangVersion': '5', 'Deterministic': 'true',
    'DebugType': 'none', 'DebugSymbols': 'false',
    'GenerateAssemblyInfo': 'false', 'GenerateTargetFrameworkAttribute': 'false',
    'EnableDefaultItems': 'false', 'DisableImplicitFrameworkReferences': 'true',
    'AutomaticallyUseReferenceAssemblyPackages': 'false', 'NoStdLib': 'true',
    'ImplicitUsings': 'disable', 'Nullable': 'disable',
    'EnableNETAnalyzers': 'false', 'RunAnalyzers': 'false',
    'GenerateDocumentationFile': 'false', 'EnableDefaultCompileItems': 'false',
    'AppendTargetFrameworkToOutputPath': 'false',
    'AppendRuntimeIdentifierToOutputPath': 'false',
    'CopyLocalLockFileAssemblies': 'false',
}


def version_source(profile, revision):
    return ('using System.Reflection;\n[assembly: AssemblyVersion("' +
            profile['version'] + '.0")]\n[assembly: AssemblyInformationalVersion("' +
            profile['version'] + '-experimental+' + revision + '")]\n').encode()


def source_bytes(key, revision, profile):
    data = blob(revision, f'{CHANNEL}/installer/XuperTv{key}.cs')
    stamp = f'Experimental {profile["version"]} {revision[:12]}'
    old, new = ((b'v47 Edici', stamp.encode() + b' Edici') if key == 'Bridge'
                else (b'XuperTV - "', b'XuperTV EXP - "'))
    if data.count(old) != 1:
        raise ValueError('Preimagen de etiqueta no coincide')
    return data.replace(old, new)


def project(key, profile, configuration):
    """Propuesta para comparación de Csc efectivo; no presume equivalencia."""
    root = ET.Element('Project', Sdk='Microsoft.NET.Sdk')
    props = ET.SubElement(root, 'PropertyGroup')
    for name, value in {**PROPERTIES, 'AssemblyName': key,
                        'Optimize': str(profile['profiles'][configuration] == '-optimize+').lower()}.items():
        ET.SubElement(props, name).text = value
    items = ET.SubElement(root, 'ItemGroup')
    for name in ['Version.cs', f'XuperTv{key}.cs']:
        ET.SubElement(items, 'Compile', Include=name)
    for name in profile['shared'] + profile[key]:
        ref = ET.SubElement(items, 'Reference', Include=name)
        ET.SubElement(ref, 'HintPath').text = f'refs/{name}.dll'
        ET.SubElement(ref, 'Private').text = 'false'
    if key == 'Installer':
        resource = ET.SubElement(items, 'EmbeddedResource', Include='Channel.zip')
        ET.SubElement(resource, 'LogicalName').text = 'XuperTV-v3-fixed.zip'
    ET.indent(root, space='  ')
    return ET.tostring(root, encoding='utf-8', xml_declaration=True) + b'\n'


def validate_project(data, key, profile, configuration):
    """Control estático de declaraciones, no evaluación de imports del SDK."""
    node = ET.fromstring(data)
    if node.tag != 'Project' or node.attrib != {'Sdk': 'Microsoft.NET.Sdk'}:
        raise ValueError('SDK no previsto')
    if [x.tag for x in node] != ['PropertyGroup', 'ItemGroup']:
        raise ValueError('Grupos o targets no previstos')
    props = node.find('PropertyGroup')
    values = {x.tag: x.text for x in props}
    expected = {**PROPERTIES, 'AssemblyName': key,
                'Optimize': str(profile['profiles'][configuration] == '-optimize+').lower()}
    if len(values) != len(props) or values != expected or any(x.attrib or len(x) for x in props):
        raise ValueError('Propiedades de compilación incompatibles')
    items = node.find('ItemGroup')
    if any(x.tag not in {'Compile', 'Reference', 'EmbeddedResource'} for x in items):
        raise ValueError('Entrada o tarea no autorizada')
    if [x.attrib for x in items.findall('Compile')] != [{'Include': 'Version.cs'}, {'Include': f'XuperTv{key}.cs'}]:
        raise ValueError('Fuentes distintas')
    refs = items.findall('Reference')
    if [x.attrib for x in refs] != [{'Include': n} for n in profile['shared'] + profile[key]]:
        raise ValueError('Referencias distintas')
    for ref in refs:
        name = ref.attrib['Include']
        if [(x.tag, x.text) for x in ref] != [('HintPath', f'refs/{name}.dll'), ('Private', 'false')]:
            raise ValueError('Resolución de referencia distinta')
    resources = items.findall('EmbeddedResource')
    if key == 'Installer':
        if (len(resources) != 1 or resources[0].attrib != {'Include': 'Channel.zip'}
                or [(x.tag, x.text) for x in resources[0]] != [('LogicalName', 'XuperTV-v3-fixed.zip')]):
            raise ValueError('Recurso distinto')
    elif resources:
        raise ValueError('Recurso no previsto en Bridge')
    return True


def stage(revision, configuration, output, channel=None, channel_sha=None):
    if not re.fullmatch(r'[0-9a-f]{40}', revision):
        raise ValueError('Revisión Git completa requerida')
    profile = json.loads(blob(revision, 'build/profile.json'))
    if configuration not in profile['profiles']:
        raise ValueError('Perfil no declarado')
    output = output.resolve()
    if output == ROOT or ROOT in output.parents or output.exists():
        raise ValueError('Destino nuevo fuera del checkout requerido')
    payload = None
    if channel is not None:
        payload = channel.read_bytes()
        if sha(payload) != channel_sha:
            raise ValueError('Identidad ZIP distinta')
        with zipfile.ZipFile(io.BytesIO(payload)) as zf:
            if zf.testzip() is not None or zf.namelist().count('manifest') != 1:
                raise ValueError('ZIP inválido')
            fields = dict(line.split('=', 1) for line in
                          zf.read('manifest').decode().splitlines() if '=' in line)
            version = '.'.join(fields[k+'_version'] for k in ('major', 'minor', 'build'))
            if version != profile['version']:
                raise ValueError('Versión del ZIP distinta del perfil')
    elif channel_sha is not None:
        raise ValueError('ZIP ausente')
    output.mkdir(parents=True, exist_ok=False)
    manifest = {'revision': revision, 'configuration': configuration,
                'state': 'staged_not_compiled', 'inputs': {},
                'references': {}, 'channel': None if payload is None else identity(payload),
                'limits': ['SDK, refs and authorization must be qualified independently',
                           'Installer blocked without qualified exact Channel.zip',
                           'ZIP check here is identity/version/CRC only; no authenticity or admission qualification',
                           'Compare evaluated Csc command, not only project XML',
                           'No package restore, imports, targets or executable run']}
    config = b'<?xml version="1.0" encoding="utf-8"?>\n<configuration><packageSources><clear /></packageSources></configuration>\n'
    (output / "NuGet.Config").write_bytes(config)
    manifest["inputs"]["NuGet.Config"] = identity(config)
    for key in ('Bridge', 'Installer'):
        folder = output / key
        folder.mkdir()
        files = {'Version.cs': version_source(profile, revision),
                 f'XuperTv{key}.cs': source_bytes(key, revision, profile),
                 f'{key}.csproj': project(key, profile, configuration)}
        validate_project(files[f'{key}.csproj'], key, profile, configuration)
        if key == 'Installer' and payload is not None:
            files['Channel.zip'] = payload
        for name, data in files.items():
            (folder / name).write_bytes(data)
            manifest['inputs'][f'{key}/{name}'] = identity(data)
        manifest['references'][key] = [f'refs/{name}.dll' for name in profile['shared'] + profile[key]]
    (output / 'inputs.json').write_text(json.dumps(manifest, indent=2, sort_keys=True) + '\n')
    return manifest


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--revision', required=True)
    parser.add_argument('--configuration', choices=['optimized', 'diagnostic'], required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--channel', type=Path)
    parser.add_argument('--channel-sha256')
    args = parser.parse_args()
    print(json.dumps(stage(args.revision, args.configuration, args.output,
                           args.channel, args.channel_sha256), indent=2))
