"""Reproduce el inventario léxico del baseline, sin datos de credenciales."""
from pathlib import Path
import json, hashlib, re, subprocess, collections
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
R = HERE.parents[4]
W = HERE.relative_to(R).as_posix()
old = W.replace('coord-as-is-readiness', 'coord-architecture-as-is')
inv = json.loads((R/old/'source-inventory.json').read_bytes())
B = inv['baseline']

def blob(p):
    return subprocess.check_output(['git','show',B+':'+p],cwd=R)

def dump(p,d):
    expected = json.loads((R/p).read_bytes())
    assert expected == d, 'Inventario léxico distinto'
    print(json.dumps(d['counts'],ensure_ascii=False,indent=2))

rows=[]; events=[]; fields=[]; edges=[]; registry=[]; operations=[]
for x in inv['files']:
 p=x['path'];ext=x['extension']; raw=blob(p)
 if ext=='.xml':
  xml=ET.fromstring(raw);fields.append(dict(path=p,sha256=x['sha256'],component=xml.get('name'),extends=xml.get('extends'),fields=[{k:v for k,v in y.attrib.items() if k in ('id','type','alwaysNotify','onChange','alias')} for y in xml.findall('./interface/field')],functions=[y.get('name') for y in xml.findall('./interface/function')],imports=[y.get('uri') for y in xml.findall('script')],children=[{k:v for k,v in y.attrib.items() if k=='id'}|{'type':y.tag} for y in xml.findall('./children//*') if y.get('id')]))
 if ext not in ('.brs','.cs','.py'):continue
 lines=raw.decode('utf-8-sig').splitlines(); routine=None
 for i,l in enumerate(lines,1):
  if ext=='.brs':m=re.match(r'^\s*(sub|function)\s+(\w+)\s*\(',l,re.I)
  elif ext=='.cs':m=re.match(r'^\s*(?:public|private|protected|internal)\s+(?:(?:static|override|virtual|async|sealed|new)\s+)*(?:[\w.<>,?\[\] ]+?\s+)?(\w+)\s*\([^;]*$',l)
  else:m=re.match(r'^\s*def\s+(\w+)\s*\(',l)
  if m:
   routine=m[2] if ext=='.brs' else m[1];rows.append(dict(path=p,line=i,symbol=routine,kind=m[1].lower() if ext=='.brs' else 'lexical_declaration',sha256=x['sha256'],language=ext))
  if ext=='.brs':
   for m in re.finditer(r'\b(?:observefield(?:scoped)?|unobservefield(?:scoped)?|callfunc)\s*\(\s*"([\w]+)"(?:\s*,\s*"([\w]+)")?',l,re.I):events.append(dict(path=p,line=i,routine=routine,operation=m[0].split('(')[0].strip(),field=m[1],callback=m[2]))
   for m in re.finditer(r'CreateObject\s*\(\s*"roSGNode"\s*,\s*"(\w+)"',l,re.I):edges.append(dict(path=p,line=i,routine=routine,node=m[1]))
   for m in re.finditer(r'CreateObject\s*\(\s*"roRegistrySection"\s*,\s*"([\w]+)"',l,re.I):registry.append(dict(path=p,line=i,routine=routine,section=m[1]))
   for m in re.finditer(r'\b(AsyncGetToString|AsyncPostFromString|AsyncGetToFile|AsyncCancel|SetCertificatesFile|InitClientCertificates|ReadAsciiFile|WriteAsciiFile|DeleteFile|SetMessagePort|wait|roStreamSocket|roUrlTransfer|roByteArray|Flush)\b',l,re.I):operations.append(dict(path=p,line=i,routine=routine,operation=m[1]))
  elif ext=='.cs':
   for m in re.finditer(r'\b(ProcessStartInfo|Process\.Start|BeginInvoke|InvokeRequired|ThreadPool|Thread|TcpListener|TcpClient|File\.Delete|Directory\.Delete|HttpWebRequest|lock)\b',l):operations.append(dict(path=p,line=i,routine=routine,operation=m[1]))
counts=dict(declarations_by_language=dict(collections.Counter(x['language'] for x in rows)),xml_components=len(fields),xml_fields=sum(len(x['fields']) for x in fields),xml_functions=sum(len(x['functions']) for x in fields),event_occurrences=len(events),node_creations=len(edges),registry_occurrences=len(registry),operation_occurrences=len(operations))
dump(W+'/code-relations.json',dict(baseline=B,source_inventory=old+'/source-inventory.json',classification='STATIC_LEXICAL_NOT_CALL_GRAPH',limitations=['No resolución de llamadas dinámicas ni alias','No atribución de causalidad de eventos ni prueba de ejecución','C# declaraciones léxicas, no métrica de equivalencia de métodos','No se extraen valores de credenciales, URLs, cabeceras o configuración'],counts=counts,declarations=rows,interfaces=fields,event_sites=events,node_sites=edges,registry_sites=registry,operation_sites=operations))
