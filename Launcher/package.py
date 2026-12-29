"""Write immutable compressed objects and a candidate stable feed."""
from hashlib import sha256
from pathlib import Path
import argparse, gzip, re

cli = argparse.ArgumentParser()
cli.add_argument('version')
cli.add_argument('runtime',type=Path)
cli.add_argument('pack',type=Path)
cli.add_argument('output',type=Path)
a=cli.parse_args()
assert re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+',a.version)
a.output.mkdir(exist_ok=True,parents=True)
fields=['meridian-1',a.version]
for path,magic in [(a.runtime,b'MZ'),(a.pack,b'GDPC')]:
    raw=path.read_bytes()
    if not raw.startswith(magic): raise ValueError(path)
    digest=sha256(raw).hexdigest()
    archive=a.output/(digest+'.gz')
    if not archive.exists():
        archive.write_bytes(gzip.compress(raw,compresslevel=6,mtime=0))
    assert gzip.decompress(archive.read_bytes())==raw
    fields += [digest,str(len(raw)),str(archive.stat().st_size),sha256(archive.read_bytes()).hexdigest()]
(a.output/'release.txt').write_text(' '.join(fields)+'\n',encoding='ascii')
