#!/usr/bin/env python3
"""Read-only source audit, apart from writing the evidence files."""
from pathlib import Path
import hashlib, json, re, xml.etree.ElementTree as ET

root = Path(__file__).resolve().parent
ns = {'s': 'http://www.spiritconsortium.org/XMLSchema/SPIRIT/1685-2009'}
component = ET.parse(root/'IP/uBee_soc/component.xml').getroot()
vlnv = ':'.join(component.find('s:'+x, ns).text for x in ['vendor','library','name','version'])
assert vlnv == 'uBee.org:user:uBee_soc:1.0'
missing=[]
for item in component.findall('.//s:file/s:name', ns):
    if not (root/'IP/uBee_soc'/item.text).is_file(): missing.append(item.text)
assert not missing, missing
hex_info={}
for name in ['imem','dmem']:
    p=root/'compiled_assembly_files'/f'{name}.hex'
    tokens=p.read_text().split()
    assert all(re.fullmatch(r'[0-9a-fA-F]{8}', x) for x in tokens)
    assert len(tokens) <= 16384
    hex_info[name]={'words':len(tokens),'bytes':len(tokens)*4,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
    if name=='dmem': data=b''.join(int(x,16).to_bytes(4,'little') for x in tokens)
tb=(root/'RTL_files/sim_1/tb_design_1_hello.sv').read_text()
hello=bytes(int(x,16) for x in re.findall(r'HELLO\[\s*\d+\]\s*=\s*8\x27h([0-9A-Fa-f]{2})',tb))
assert hello == b'Hello from uBee on Arty A7\r\n' and len(hello)==28
assert data[0x300:0x300+28] == hello
manifest={
 'repository':'https://github.com/GSTL-ITU/uBee',
 'commit':'8531207ea2c05bc6ff11bc3ca50293a12df83f52',
 'vlnv':vlnv,'hex':hex_info,'hello_ascii':hello.decode(), 'hello_bytes':len(hello),
 'dmem_message_offset':'0x300','dmem_message_address':'0x20000300',
 'vivado_xsim_run':True,'vivado_project_script_status':'User Windows session passed with the documented corrections; fresh consolidated script not separately rerun',
 'standalone_simulator':'Icarus Verilog 12.0',
 'tests':{'interrupt_binary_vectors':65536,'bram_checks':12},
}
existing_manifest = json.loads((root/'evidence/source_manifest.json').read_text()) if (root/'evidence/source_manifest.json').exists() else {}
existing_manifest.update(manifest)
manifest = existing_manifest
(root/'evidence/source_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
summary=(f'PASS: IP identity {vlnv}; all IP-XACT referenced files exist\n'
 f'PASS: IMEM {hex_info["imem"]["words"]} words; DMEM {hex_info["dmem"]["words"]} words; 32-bit hex format\n'
 'PASS: HELLO array and DMEM at +0x300 match 28 bytes including CR/LF\n'
 'RECORDED USER RUN: Vivado 2023.1 xsim Hello PASS; this audit does not rerun Vivado\n')
(root/'evidence/source_audit.log').write_text(summary)
print(summary,end='')
