"""Copy the APK game payload to a Godot ZIP pack for desktop reproduction.

No file is unpacked or transcoded. Recheck compressed source entry SHA-256
against the corresponding destination payload before opening it in the editor.
The resulting desktop checks are not Android device measurements.
"""
import argparse,hashlib,json
from pathlib import Path,PurePosixPath
import zipfile

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("apk",type=Path)
    p.add_argument("target",type=Path)
    p.add_argument("--sha256",required=True)
    args=p.parse_args()
    digest=hashlib.sha256(args.apk.read_bytes()).hexdigest()
    if digest!=args.sha256:raise ValueError("Wrong APK")
    manifest={}
    with zipfile.ZipFile(args.apk) as src,zipfile.ZipFile(args.target,'x') as out:
        for entry in src.infolist():
            key=entry.filename
            if not key.startswith('assets/') or key.startswith('assets/dexopt/') or entry.is_dir():continue
            name=key[7:]
            path=PurePosixPath(name)
            if not name or name in manifest or path.is_absolute() or '..' in path.parts or str(path)!=name:
                raise ValueError("unexpected path")
            content=src.read(key)
            manifest[name]=hashlib.sha256(content).hexdigest()
            out.writestr(name,content,compress_type=zipfile.ZIP_STORED)
    with zipfile.ZipFile(args.target) as pack:
        assert all(hashlib.sha256(pack.read(k)).hexdigest()==d for k,d in manifest.items())
        assert all(k in manifest for k in ['River.gdc','River.tscn.remap','LanWire.gdc','LanTable.gdc','LanDuel.gdc','MenuPaint.gdc','NightVoyage.gdc','project.binary'])
        assert not any(k.startswith("checks/") or k.startswith("tools/") for k in manifest)
    args.target.with_suffix('.json').write_text(json.dumps({"APK":digest,"payload":manifest},sort_keys=True,indent=1))
    print("Verified",len(manifest),"unchanged entries, SHA-256",digest)
if __name__=="__main__":main()

