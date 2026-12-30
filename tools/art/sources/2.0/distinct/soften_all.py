"""Last step of the 2.0 art: softens every picture of the addon. Always starts from the pictures of BASE, so that running it
twice changes nothing. Run in the repository: soften_all.py [BASE]"""
import sys,os,subprocess
from io import BytesIO
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.path[:0]=['tools/art']
import build
from soften import for_file,even,STRETCH
KEEP=('SmokeFill','ButtonDepth','Halo') # soft already, or repeated without a seam
BASE=sys.argv[1] if len(sys.argv)>1 else 'e85b192'
def one(p):
    b=subprocess.run(['git','show',f'{BASE}:{p}'],capture_output=True,check=True).stdout; im=Image.open(BytesIO(b)); o=im.info.get('orientation',1); comp=im.info.get('compression')
    a=np.asarray(for_file(Path(p).stem,im)).copy(); s=np.asarray(im.convert('RGBA')); a[s[...,3]==0]=s[s[...,3]==0]
    a=build.pack(a); n=Path(p).stem
    if n in STRETCH: a=np.asarray(even(Image.fromarray(a),STRETCH[n]))  # packing may shift a line by a step
    out=BytesIO(); Image.fromarray(a).save(out,'TGA',compression=comp,orientation=o); build.write(Path(p),out.getvalue()); return len(b),len(out.getvalue()),p,float(np.abs(a.astype(float)-s)[s[...,3]>64].mean() if (s[...,3]>64).any() else 0)
if __name__=='__main__':
    L=[p for p in subprocess.run(['git','ls-tree','-r','--name-only',BASE,'PythonUI/Media'],capture_output=True,text=True).stdout.split() if p.endswith('.tga') and Path(p).stem not in KEEP and '/Resources/' not in p]  # resources.py softens its own
    with ProcessPoolExecutor(8) as x: r=list(x.map(one,L,chunksize=8))
    print(len(r),'pictures; MB',round(sum(v[0] for v in r)/1e6,1),'->',round(sum(v[1] for v in r)/1e6,1)); print(sorted((round(v[3],1),v[2][15:]) for v in r)[-6:])
