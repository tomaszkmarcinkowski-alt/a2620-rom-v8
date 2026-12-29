"""Retrieve the public upstream U305 archive for the user to inspect locally."""
import argparse, hashlib, io, pathlib, urllib.request, zipfile
URL='https://www.amigawiki.de/lib/exe/fetch.php?media=de%3Aparts%3Aa2620-u301a.zip'
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--output',type=pathlib.Path,default=pathlib.Path('U305-upstream.zip'))
p.add_argument('--sha256',help='Optional independently verified archive SHA-256')
a=p.parse_args()
with urllib.request.urlopen(URL,timeout=30) as r:
    data=r.read(1024*1024+1)
if len(data)>1024*1024: raise SystemExit('Unexpected archive size')
digest=hashlib.sha256(data).hexdigest()
if a.sha256 and digest.lower()!=a.sha256.lower(): raise SystemExit('SHA-256 mismatch; nothing written')
with zipfile.ZipFile(io.BytesIO(data)) as z:
    print('Archive members:',*z.namelist(),sep='\n')
    if z.testzip() is not None: raise SystemExit('Corrupt archive')
print('SHA-256:',digest)
if not a.sha256: print('Unverified observed hash; check exact U305 target separately.')
with a.output.open('xb') as f: f.write(data)
print('Saved:',a.output)
