#!/usr/bin/env python3
"""One-command build of mod 195 from files already in the repo.
python mods/mega-content/build_from_repo.py [--econ original|mega]
Result: mods/mega-content/out/mod_17_master_195_mega_content.kfs (not committed)."""
import os, sys, zipfile, tempfile, subprocess
repo = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
base = os.path.join(repo, 'Mods_ModdingExperiment_kingsbounty')
econ = sys.argv[sys.argv.index('--econ') + 1] if '--econ' in sys.argv else 'original'
tmp = tempfile.mkdtemp(prefix='kb195_')
def unz(p, d):
    os.makedirs(d, exist_ok=True)
    with zipfile.ZipFile(p) as z: z.extractall(d)
unz(os.path.join(base, 'mega mod.zip'), tmp + '/mega')
unz(os.path.join(base, [x for x in os.listdir(base) if x.startswith('\u041c\u041e\u0414')][0], 'reserve', 'ses.kfs'), tmp + '/ses')
unz(os.path.join(base, [x for x in os.listdir(base) if x.startswith('\u041c\u041e\u0414')][0], 'reserve', 'loc_ses.kfs'), tmp + '/loc')
files = os.path.join(tmp, 'mega', 'Kings Bounty Mod', 'Mod', 'Mod', 'Files')
out = os.path.join(repo, 'mods', 'mega-content', 'out', 'pkg')
os.makedirs(out, exist_ok=True)
env = dict(os.environ, MEGA_ECON=econ)
subprocess.check_call([sys.executable, os.path.join(repo, 'mods', 'mega-content', 'build_mega_content.py'), files, tmp + '/ses', out, tmp + '/loc'], env=env)
