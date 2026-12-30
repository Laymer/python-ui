"""Softens finished pieces and writes them into the addon: put.py PIECES [--skip NAME] THEME ...
Commit them afterwards and name that commit as BASE in clean.py. Run in the repository."""
import os,sys
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image
sys.path[:0]=['tools/art']
import build
from soften import for_file,even,STRETCH
def opening(a):
    """Nothing in front of the portrait."""
    y,x=np.mgrid[:512,:512]-255.5; a[...,3]=a[...,3]*np.clip((np.hypot(x,y)-87.7)/1.4,0,1); a[a[...,3]==0]=0; return a
def put(pc,k,skip=('windowCrest',)): # distinct/render.py draws that one
    d=Path('PythonUI')/build.folder(build.themes_by_id()[k])
    for f in sorted((Path(pc)/k).glob('*.png')):
        if f.stem in skip: continue
        n=build.cap(f.stem); s=np.asarray(Image.open(f).convert('RGBA')).copy(); s[(s[...,3]>0)&(s[...,3]<8)]=0; a=np.asarray(for_file(n,Image.fromarray(s))).copy(); a[s[...,3]==0]=s[s[...,3]==0]; a=opening(a) if n=='PortraitRing' else a; a=build.pack(a)
        if n in STRETCH: a=np.asarray(even(Image.fromarray(a),STRETCH[n]))
        b=BytesIO(); Image.fromarray(a).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(d/f'{n}.tga',b.getvalue())
if __name__=='__main__':
    for k in sys.argv[2:]: put(sys.argv[1],k)
