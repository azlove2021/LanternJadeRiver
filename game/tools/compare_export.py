"""Compare the 2.3.0 release's in-game Godot assets to a fresh local export.

This is NOT a signature check, anti-tamper verdict or whole-APK comparator.
It understands this project's Godot 4.7.2 sparse pack and one-root scene
only. It compares hashes for binaries/scripts, decodes the UID map and index,
and isolates the engine-generated node_ids value of the one root node.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import zipfile

SHA256="46c54bb8e20242caed24df49e4cacd3a57b9fb3d4a531db53c53bd3412e7e7a5"
SPARSE="assets.sparsepck"
UID=".godot/uid_cache.bin"

def expect(ok,what):
    if not ok:raise ValueError(what)

def sha(content):
    return hashlib.sha256(content).hexdigest()

def read_uids(buf):
    n,=struct.unpack_from('<I',buf,0)
    pos=4
    out={}
    for _ in range(n):
        uid,length=struct.unpack_from('<QI',buf,pos)
        pos+=12
        path=buf[pos:pos+length].decode('utf8')
        pos+=length
        expect(uid not in out and path not in out.values() and path.startswith("res://"),"unexpected UID entry")
        out[uid]=path
    expect(n==72 and pos==len(buf),"wrong UID count or data")
    return out

def index(pack,files):
    expect(pack[:4]==b'GDPC' and struct.unpack_from('<IIII',pack,4)==(4,4,7,2),"requires Godot 4.7.2 pack version 4")
    pos,=struct.unpack_from('<Q',pack,32)
    expect(pos==104,"sparse header")
    n,=struct.unpack_from('<I',pack,pos)
    pos+=4
    out={}
    for _ in range(n):
        length,=struct.unpack_from('<I',pack,pos)
        pos+=4
        path=pack[pos:pos+length].rstrip(b'\0').decode('utf8')
        pos+=length
        offset,size,md5,flags=struct.unpack_from('<QQ16sI',pack,pos)
        pos+=36
        expect(path in files and path not in out,"bad path or repeated entry "+path)
        raw=files[path]
        # This field is part of the on-disk engine format only. Identity checks
        # between packages below use SHA-256, not this internal field.
        expect(len(raw)==size and hashlib.md5(raw,usedforsecurity=False).digest()==md5,"invalid internal index "+path)
        out[path]=(offset,size,flags)
    expect(n==139 and pos==len(pack),"unexpected sparse entry count")
    return out

def parse(path):
    files={}
    with zipfile.ZipFile(path) as z:
        for item in z.infolist():
            n=item.filename
            if not n.startswith("assets/") or n.startswith("assets/dexopt/") or item.is_dir():continue
            key=n[7:]
            expect(key not in files and '..' not in key.split('/') and '\\' not in key,"bad game key")
            expect(len(files)<141 and item.file_size<25000000,"unexpected game payload")
            files[key]=z.read(item)
    expect(len(files)==141,"expected 141 game assets")
    scene,=[k for k in files if k.endswith('-River.scn')]
    scn=files[scene]
    marker=b'node_ids\x00'+struct.pack('<II',32,1)
    before,tag,tail=scn.partition(marker)
    expect(tag and scn.count(marker)==1 and b"conn_count\0" in tail[4:24] and len(scn)==671,"unexpected root scene shape")
    script_hashes={k:sha(v) for k,v in files.items() if k.endswith('.gdc')}
    return dict(hashes={k:sha(v) for k,v in files.items()},index=index(files[SPARSE],files),
                uids=read_uids(files[UID]),scripts=script_hashes,scene=scene,node_id=tail[:4].hex(),
                root_except_id=sha(before+tag+tail[4:]),header=sha(files[SPARSE][:104]))

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("original",type=Path)
    p.add_argument("rebuilt",type=Path)
    args=p.parse_args()
    first=sha(args.original.read_bytes())
    expect(first==SHA256,"first argument must be the exact frozen private release")
    a,b=parse(args.original),parse(args.rebuilt)
    expect(a['hashes'].keys()==b['hashes'].keys(),"unmatched payload names")
    expect(a['scripts']==b['scripts'] and len(a['scripts'])==23,"bytecode mismatch")
    expect(a['header']==b['header'] and a['index']==b['index'],"sparse index map mismatch")
    expect(a['uids']==b['uids'],"resource UID assignments changed")
    expect(a['scene']==b['scene'] and a['root_except_id']==b['root_except_id'],"scene changed outside root node ID")
    diff={k for k in a["hashes"] if a["hashes"][k]!=b["hashes"][k]}
    expect(diff.issubset({a['scene'],SPARSE,UID}),"unexpected resource change: "+str(diff))
    print(json.dumps({
        "android_binary_comparison":False,"release_apk_sha256":first,
        "fresh_export_sha256":sha(args.rebuilt.read_bytes()),
        "release_game_resources":len(a['hashes']),"other_game_resources":len(b['hashes']),
        "raw_identical_entries":len(a['hashes'])-len(diff),"raw_differences":sorted(diff),
        "byte_identical_gdc_files":len(a['scripts']),
        "uid_table_same_mappings":len(a['uids']),"index_same_keys_size_offset_flags":len(a["index"]),
        "index_embedded_digests_match_individual_content":True,"root_node_ids_hex":[a["node_id"],b["node_id"]],
        "scene_equal_outside_one_node_id":True,"unexpected_game_differences":0
    },ensure_ascii=False,indent=2,sort_keys=True))

if __name__=='__main__':main()
