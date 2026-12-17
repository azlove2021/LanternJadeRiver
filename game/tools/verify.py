"""Run the deterministic game checks on disposable Linux profiles only.

Usage: python3 tools/verify.py --godot /path/to/godot [--all]
Uses no network, real player data or signing keys.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parent.parent
CORE=["duel_ui","duel_rules","market_journey",'touch','lift_endpoint','reaim_ui_probe','feedback','encore_return','first_touch','lens_and_precision','retake','view_controls','checkpoint_run','first_envelope','lift_safety','levels_and_routes','encore_routes','album','postcards']
EXTRA=['all_stress','opening','opening_sweep','route_tolerance','encore_journey','coach','visible_reach','route_stress','polish_ui','return_balance','lean_local','balance_modes']

def isolated():
    candidates=['XDG_DATA_HOME','XDG_CONFIG_HOME','XDG_CACHE_HOME']
    env={k:v for k,v in os.environ.items() if k in ['PATH','LANG','LC_ALL','HOME','LD_LIBRARY_PATH']}
    work=tempfile.TemporaryDirectory(prefix='lamp-trial-')
    for key in candidates:env[key]=str(Path(work.name)/key)
    env.update(JADERIVER_TEST_PROFILE='isolated',GODOT_SILENCE_ROOT_WARNING='1')
    return work,env

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--all',action='store_true')
    args=parser.parse_args()
    if not os.sys.platform.startswith('linux'):
        raise SystemExit('Please run in Linux or WSL with a Linux Godot executable; user:// profiles must be isolated.')
    engine=shutil.which(args.godot)
    if not engine:raise SystemExit('Godot 4.7.2 not found')
    with tempfile.TemporaryDirectory(prefix='lantern-sources-') as copied:
        demo=Path(copied)/'game'
        ignore=shutil.ignore_patterns('.git','.godot','build','export_credentials.cfg','*.p12','*.keystore','*.jks','__pycache__')
        shutil.copytree(ROOT,demo,ignore=ignore)
        # Extra protection in addition to the OS data directory isolation.
        settings=demo/'project.godot'
        lines=settings.read_text(encoding='utf8').splitlines()
        unique=Path(copied).name
        lines=['config/name="'+unique+'"' if l.startswith('config/name=') else l for l in lines]
        settings.write_text('\n'.join(lines)+'\n',encoding='utf8')
        tests=['import']+CORE+(EXTRA if args.all else [])
        failed=[]
        for test in tests:
            work,env=isolated()
            with work:
                cmd=[engine,'--headless','--path',str(demo)]
                cmd.extend(['--editor','--import'] if test=='import' else ['--script',f'res://checks/{test}.gd'])
                proc=subprocess.run(cmd,cwd=demo,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True,timeout=300)
            text=proc.stdout
            ok=proc.returncode==0 and 'ERROR:' not in text and 'FAIL ' not in text
            print(test,'OK' if ok else 'FAIL','' if test=='import' else text.strip().splitlines()[-1],flush=True)
            if not ok:
                print(text[-3000:])
                failed.append(test)
                if test=='import':break
        if failed:raise SystemExit('Failed: '+str(failed))
if __name__=='__main__': main()
