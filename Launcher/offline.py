"""Bundle the baseline objects beside Meridian.exe for offline installation."""
import hashlib
from pathlib import Path
import sys
import zipfile

exe,cache,target=map(Path,sys.argv[1:])
manifest=Path("baseline.txt").read_text().split()
with zipfile.ZipFile(target,'w') as archive:
    archive.write(exe,'Meridian.exe',compress_type=zipfile.ZIP_DEFLATED)
    archive.write('PLAY-FA.txt')
    for idx in (2,6):
        name=manifest[idx]+'.gz'
        body=(cache/name).read_bytes()
        if hashlib.sha256(body).hexdigest()!=manifest[idx+3]:
            raise ValueError(f'Bad archive: {name}')
        archive.writestr('payload/'+name,body)
