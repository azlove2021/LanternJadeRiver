#!/usr/bin/env python3
"""24-match, two-process LAN endurance test of the verified APK's game data.

The private protocol is exercised locally only. The two editors alternate host
roles after four matches and compare a digest of every resting position,
score, heart count, side to play and round. This is not a physical phone test.
"""
import argparse,os,shutil,subprocess,tempfile,time
from pathlib import Path
from compare_export import SHA256

BASE=Path(__file__).resolve().parent.parent
def run():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("apk",type=Path)
    ap.add_argument("--lan",action="store_true",help="allow temporary TCP on the local loopback interface")
    ap.add_argument("--godot",default="godot")
    args=ap.parse_args()
    if not args.lan:raise SystemExit("Explicit --lan flag required for the loopback sockets")
    godot=shutil.which(args.godot)
    if not godot or not os.sys.platform.startswith('linux'):raise SystemExit('Use Linux Godot 4.7.2 and Python 3.9+')
    godot=str(Path(godot).resolve())
    with tempfile.TemporaryDirectory(prefix='river-pair-') as w:
        work=Path(w)
        pack=work/'game.zip'
        subprocess.run([os.sys.executable,str(BASE/'tools'/'apk_payload.py'),str(args.apk.resolve()),str(pack),'--sha256',SHA256],check=True)
        sync=work/'rooms';sync.mkdir()
        children=[];logs=[]
        try:
            for i in (0,1):
                side=work/str(i)
                side.mkdir()
                env={k:v for k,v in os.environ.items() if k in ('HOME','LANG','LC_ALL','PATH','LD_LIBRARY_PATH')}
                env.update({k:str(side/k) for k in ['XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']})
                env.update(JADERIVER_TEST_PROFILE="isolated",TIDE_ID=str(i),TIDE_GATE=str(sync),GODOT_SILENCE_ROOT_WARNING='1')
                log=side/'output.log'
                logs.append(log)
                with log.open('w') as s:
                    children.append(subprocess.Popen([godot,'--headless','--main-pack',str(pack),'--max-fps',str((88,77)[i]),'--script',str(BASE/'checks'/'lan_tides.gd')],cwd=side,env=env,stdout=s,stderr=subprocess.STDOUT))
            start=time.monotonic()
            while any(c.poll() is None for c in children):
                if any(c.returncode not in [0,None] for c in children):break
                if time.monotonic()-start>585:break
                if any("FAIL session=" in p.read_text() or "SCRIPT ERROR" in p.read_text() for p in logs):break
                time.sleep(.25)
        finally:
            for c in children:
                if c.poll() is None:
                    c.terminate()
                    c.wait(timeout=7)
        texts=[log.read_text() for log in logs]
        ok=all(c.returncode==0 for c in children)
        entries=[]
        for i,txt in enumerate(texts):
            lines=txt.splitlines()
            ok &= "failures=0" in txt and "FAIL " not in txt and "ERROR:" not in txt
            entries.append([r for r in lines if r.startswith(("RESULT ","DIGEST "))])
            print("PEER",i)
            for line in lines:
                if line.startswith(("TIDES ","ROOM_END ","DIGEST ","FAIL ","SCRIPT ERROR","ERROR:")) or (i==0 and line.startswith("RESULT ")):print(line)
            if not ok:print(txt[-1100:])
        ok &= entries[0]==entries[1] and len(entries[0])==25
        if not ok:raise SystemExit("TIDES FAILED; compare both process logs")
        print("TIDES PASS: 24 matches, 96 boards, 384 releases, 480 settled snapshots, 6 paired rooms; both ledgers agree.")
if __name__=='__main__':run()
