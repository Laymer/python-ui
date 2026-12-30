"""Calms the bright looks: every specialization whose art is bright gets 15 to 20 % darker, the dark ones stay as they are.
Highlights take the full step and deep shadows half of it, so that the art keeps its depth and nothing turns gray.
Always starts from commit BASE, so that running it twice changes nothing. In the repository: dim.py [--list]"""
import sys,subprocess
from io import BytesIO
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.path[:0]=['tools/art']
import build
from soften import even,STRETCH
BASE='c4ea474'
KEEP=('ButtonGlow','ButtonHover','ButtonPressed') # they say something: a proc, the mouse, a key
MEASURE=('BarBack','BarCaps','FrameBorder','MinimapRing','PortraitRing','WindowWrap','MinimapCrest','ButtonBorder')
COLOR=1.12
BUTTONS=dict(ButtonBorder=1,PadButton=.5)
LUMA=np.float32([.2126,.7152,.0722])
def read(p): im=Image.open(BytesIO(subprocess.run(['git','show',f'{BASE}:{p}'],capture_output=True,check=True).stdout)); return im,np.asarray(im.convert('RGBA'))
def bright(files):
    """How bright the solid art of a look is, 0 to 1: the whole of it, and its highlights."""
    v=[]
    for p in files:
        if Path(p).stem in MEASURE: a=read(p)[1]/np.float32(255); w=a[...,3]>.5; y=(a[...,:3]@LUMA)[w]; v.append((y.mean()+np.quantile(y,.92))/2 if w.any() else 0)
    return float(np.mean(v)) if v else 0
def step(b): return 0 if b<.34 else .15+.05*min(1,(b-.34)/.26)
def dim(a,d):
    c=a[...,:3].astype(np.float32)/255; t=np.clip(c.max(-1,keepdims=True)/.6,0,1); t=t*t*(3-2*t)
    y=(c@LUMA)[...,None]; c=np.clip(y+(c-y)*COLOR,0,1) # a little more color, so that the looks stay apart
    return np.dstack([(c*(1-d*(.5+.5*t))*255+.5).astype(np.uint8),a[...,3]])
def one(j):
    p,d=j; im,a=read(p); n=Path(p).stem; b=BytesIO()
    if n in BUTTONS: # the specializations are told apart by them: those that are dark already stay, the round ones get half a step
        v=(a[...,:3]@LUMA)[a[...,3]>127]/255
        if (v.mean()+np.quantile(v,.92))/2<.34: return
        d*=BUTTONS[n]
    o=build.pack(dim(a,d))
    if n in STRETCH: o=np.asarray(even(Image.fromarray(o),STRETCH[n]))
    Image.fromarray(o).save(b,'TGA',compression=im.info.get('compression'),orientation=im.info.get('orientation',1)); build.write(Path(p),b.getvalue())
if __name__=='__main__':
    looks={}
    for p in subprocess.run(['git','ls-tree','-r','--name-only',BASE,'PythonUI/Media'],capture_output=True,text=True).stdout.split():
        if p.endswith('.tga') and not {'Shared','Resources'}&set(Path(p).parts): looks.setdefault(str(Path(p).parent),[]).append(p)
    with ProcessPoolExecutor(8) as x:
        B=dict(zip(looks,x.map(bright,looks.values())))
        for k,b in sorted(B.items(),key=lambda v:-v[1]): print(f'{k[15:]:24}{b:.3f}  -{step(b):.0%}')
        if '--list' not in sys.argv: print(len(list(x.map(one,[(p,step(B[k])) for k,L in looks.items() if step(B[k]) for p in L if Path(p).stem not in KEEP],chunksize=8))),'pictures')
