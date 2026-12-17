"""Disposable Linux Godot verification for 《珠落山河·灯游记》 2.3.0.

--all adds the entire regression matrix, including the long 92,160-shot sweep.
--lan explicitly opts into localhost-only TCP tests on 127.0.0.1:40532. No
external service, signing material, player profile or running game is needed.
"""
from __future__ import annotations
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parent.parent
CORE = ['hall','voyage_routes','encore_routes','levels_and_routes','encore_journey',
        'album','postcards','duel_ui','duel_rules','market_journey','touch',
        'lift_endpoint','reaim_ui_probe','feedback','encore_return','first_touch',
        'lens_and_precision','retake','view_controls','checkpoint_run',
        'first_envelope','lift_safety']
EXTRA = ['duel_lab_gate','trial_badge','all_stress','opening','route_tolerance',
         'coach','visible_reach','route_stress','polish_ui','return_balance',
         'lean_local','balance_modes','opening_sweep']
LAN = ['lan_bounds','lan_ui','lan_audit']

def isolated():
    env = {k:v for k,v in os.environ.items() if k in ['PATH','LANG','LC_ALL','HOME','LD_LIBRARY_PATH']}
    work = tempfile.TemporaryDirectory(prefix='lamp-trial-')
    for key in ['XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']:
        env[key] = str(Path(work.name)/key)
    env.update(JADERIVER_TEST_PROFILE='isolated',GODOT_SILENCE_ROOT_WARNING='1')
    return work,env

def pair(engine,game,delay):
    work_a,env_a = isolated()
    work_b,env_b = isolated()
    with work_a,work_b:
        signal = Path(work_a.name)/'room.txt'
        env_a.update(LAN_SYNC=str(signal),LAN_SEAT='host')
        cmd = [engine,'--headless','--path',str(game),'--max-fps','80','--script','res://checks/lan_peer.gd']
        # Files avoid a blocked pipe even on slow hosts. The temporary random
        # room code is never written to the project or test report.
        out_a = Path(work_a.name)/'blue.out'
        out_b = Path(work_b.name)/'red.out'
        with out_a.open('w') as a,out_b.open('w') as b:
            first = subprocess.Popen(cmd,cwd=game,env=env_a,stdout=a,stderr=subprocess.STDOUT)
            second = None
            try:
                until = time.monotonic()+45
                while time.monotonic()<until and first.poll() is None:
                    if signal.exists() and signal.stat().st_size==6:
                        break
                    time.sleep(.05)
                else:
                    print(out_a.read_text()[-1800:])
                    return False
                env_b.update(LAN_CODE=signal.read_text(),LAN_SEAT='guest',LAN_DELAY_GUEST=str(delay))
                second = subprocess.Popen(cmd,cwd=game,env=env_b,stdout=b,stderr=subprocess.STDOUT)
                first.wait(timeout=160+delay)
                second.wait(timeout=160+delay)
            except subprocess.TimeoutExpired:
                return False
            finally:
                for child in (first,second):
                    if child is not None and child.poll() is None:
                        child.terminate()
                        child.wait(timeout=6)
        texts = [f.read_text() for f in (out_a,out_b)]
        logs = [[line for line in t.splitlines() if line.startswith(('ROUND ','REST '))] for t in texts]
        ok = logs[0]==logs[1] and len(logs[0])==25
        for result,text in zip((first,second),texts):
            good = result.returncode==0 and 'ERROR:' not in text and 'FAIL ' not in text and 'failures=0' in text
            ok &= good
            for line in text.splitlines():
                if line.startswith(('DELAY ','ROUND ','DONE ','END ','FAIL ')):print(line)
        return bool(ok)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--all',action='store_true')
    parser.add_argument('--lan',action='store_true',help='open a temporary loopback-only listener and run the two-player tests')
    parser.add_argument('--delay',type=float,default=44.5,help='seconds to hold the guest after the initial ACK in the optional extra pair (0 disables)')
    parser.add_argument('--only',nargs='+',choices=CORE+EXTRA+LAN+['pair'],help='specific tests; network tests still require --lan')
    args=parser.parse_args()
    if not os.sys.platform.startswith('linux'):
        raise SystemExit('Use Linux or WSL with a Linux Godot executable and isolated profiles.')
    if not 0<=args.delay<=60:
        raise SystemExit('--delay must be 0–60')
    engine=shutil.which(args.godot)
    if not engine:raise SystemExit('Godot 4.7.2 not found')
    engine=str(Path(engine).resolve())
    selected=args.only or (CORE+(EXTRA if args.all else [])+(LAN+['pair'] if args.lan else []))
    if not args.lan and set(selected).intersection(LAN+['pair']):raise SystemExit('LAN tests require the explicit --lan flag')
    with tempfile.TemporaryDirectory(prefix='lantern-sources-') as copied:
        demo=Path(copied)/'game'
        ignore=shutil.ignore_patterns('.git','.godot','build','export_credentials.cfg','*.p12','*.keystore','*.jks','__pycache__','*.apk','*.zip','.env')
        shutil.copytree(ROOT,demo,ignore=ignore)
        settings=demo/'project.godot'
        lines=settings.read_text(encoding='utf8').splitlines()
        unique=Path(copied).name
        lines=['config/name="'+unique+'"' if l.startswith('config/name=') else l for l in lines]
        settings.write_text('\n'.join(lines)+'\n',encoding='utf8')
        failed=[]
        for test in ['import']+selected:
            if test=='pair':
                for delay in ([0,args.delay] if args.delay>0 else [0]):
                    ok=pair(engine,demo,delay)
                    print("pair",delay,'OK' if ok else 'FAIL',flush=True)
                    if not ok:failed.append("pair:"+str(delay))
                continue
            work,env=isolated()
            with work:
                cmd=[engine,'--headless','--path',str(demo)]
                if test=='import':cmd+=['--editor','--import']
                else:cmd+=['--script','res://checks/'+test+'.gd']
                if test=='trial_badge':env.update(TEST_SIZE='1280x576',DP_SHORT='320')
                if test=='voyage_routes':env['NIGHT_SAMPLES']='1'
                if test=='duel_lab_gate':env.pop('JADERIVER_TEST_PROFILE',None)
                try:
                    proc=subprocess.run(cmd,cwd=demo,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=1800 if test=='opening_sweep' else 330)
                except subprocess.TimeoutExpired:
                    print(test,"TIMEOUT",flush=True)
                    failed.append(test)
                    continue
            text=proc.stdout
            ok=proc.returncode==0 and 'ERROR:' not in text and 'FAIL ' not in text
            print(test,'OK' if ok else 'FAIL','' if test=='import' else (text.strip().splitlines() or [""])[-1],flush=True)
            if not ok:
                print(text[-3000:])
                failed.append(test)
                if test=='import':break
        if failed:raise SystemExit('Failed: '+str(failed))
        print('VERIFIED groups='+str(len(selected))+' with isolated user data; no player saves or signing keys used.')

if __name__=='__main__':main()

