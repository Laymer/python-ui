"""The last look of the 2.0 art: sharp and bold. Takes the finished pieces as they were drawn, takes off only the light around the
shapes (clean.py) and the hardest glints, and gives them stronger colors and deeper contrast. The rings of the minimap grow
outward until they fill their room. Always starts from the pieces, so that running it twice changes nothing.
In the repository: bold.py PIECES [THEME ...]. The looks without a specialization start from commit HARD."""
import os,sys,subprocess
from io import BytesIO
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path[:0]=[os.path.dirname(os.path.abspath(__file__)),'tools/art']
import build
from soften import soften,even,STRETCH
from clean import clean
from put import opening
HARD='e85b192'
PARTS='BarBack BarFront BarCaps ButtonBorder FrameBorder MinimapCrest MinimapFlanks MinimapOrnament MinimapRing PadButton PadWrap PortraitDress PortraitRing PortraitSmall SlotFrame WindowCrest WindowHeader WindowWrap'.split()
OPEN,FULL=184,247 # opening of the minimap ring, and how far its art may reach
def crisp(im,name):
    if name in ('ButtonBorder','PadButton'): return soften(im,.95,.7,.2)
    if name in ('BarBack','BarFront','PadWrap'): return soften(im,.8,1,.7) # shown larger than drawn
    return soften(im,.88,.8,.9)
def bold(a,color=1.18,contrast=.55,light=1.06):
    c=a[...,:3]; y=(c@np.float32([.2126,.7152,.0722]))[...,None]; c=np.clip(y+(c-y)*color,0,1); c=c+(c*c*(3-2*c)-c)*contrast
    return np.dstack([np.clip(c*light,0,1),a[...,3:]])
def finish(im,name,k):
    im=im.convert('RGBA'); s=np.asarray(im).copy(); s[(s[...,3]>0)&(s[...,3]<8)]=0
    a=np.asarray(crisp(Image.fromarray(s),name)).astype(np.float32)/255; a[s[...,3]==0]=s[s[...,3]==0]/np.float32(255)
    b=clean(a,k); solid=a[...,3:]>.9; b[...,:3]=np.where(solid,a[...,:3],b[...,:3])
    b=(bold(b).clip(0,1)*255+.5).astype(np.uint8); b[(b[...,3]>0)&(b[...,3]<8)]=0; return b
def reach(L):
    """How much wider the rings of the minimap may become."""
    q=[]
    for a in L:
        n=len(a); y,x=(np.mgrid[:n,:n]-(n-1)/2)*512/n; m=a[...,3]>90; q.append(np.quantile(np.hypot(x,y)[m],.97) if m.any() else OPEN)
    return float(np.clip((FULL-OPEN)/max(max(q)-OPEN,1),1,1.32))
def wider(a,f):
    """Everything outside of the opening moves outward; what would leave the picture is pressed together at its edge."""
    n=len(a); y,x=(np.mgrid[:n,:n]-(n-1)/2)*512/n; r=np.hypot(x,y); t=np.maximum(r-OPEN,0); s=np.where(r<OPEN,r,OPEN+t/f)
    k=np.where(r>0,s/np.maximum(r,1e-6),1)*n/512; p=a.astype(float)/255; p[...,:3]*=p[...,3:]
    o=np.stack([ndi.map_coordinates(p[...,i],[y*k+(n-1)/2,x*k+(n-1)/2],order=1) for i in range(4)],-1)
    o[...,3:]*=np.clip((255.5-np.maximum(abs(x),abs(y)))/3,0,1)[...,None]; o[...,:3]*=np.clip((255.5-np.maximum(abs(x),abs(y)))/3,0,1)[...,None]
    o[...,3]*=(r>=OPEN-.5); o[...,:3]/=np.maximum(o[...,3:],1e-5); return (o.clip(0,1)*255+.5).astype(np.uint8)
def save(b,name,path):
    if name=='PortraitRing' and len(b)==512: b=opening(b.copy())
    b=build.pack(b)
    if name in STRETCH: b=np.asarray(even(Image.fromarray(b),STRETCH[name]))
    f=BytesIO(); Image.fromarray(b).save(f,'TGA',compression='tga_rle',orientation=-1); build.write(path,f.getvalue())
def go(a):
    pc,k=a; d=Path('PythonUI')/build.folder(build.themes_by_id()[k]); done={}
    for n in PARTS:
        if k.endswith('DEFAULT'):
            r=subprocess.run(['git','show',f'{HARD}:{(d/n).as_posix()}.tga'],capture_output=True)
            if r.returncode: continue
            im=Image.open(BytesIO(r.stdout))
        else: im=Image.open(Path(pc)/k/(n[0].lower()+n[1:]+'.png'))
        done[n]=finish(im,n,k)
    R=[n for n in ('MinimapRing','MinimapOrnament') if n in done]
    if not k.endswith('DEFAULT'):
        f=reach([done[n] for n in R]); done.update({n:wider(done[n],f) for n in R})
    for n,b in done.items(): save(b,n,d/f'{n}.tga')
    return k
if __name__=='__main__':
    K=sys.argv[2:] or list(build.themes_by_id())
    with ProcessPoolExecutor(6) as p: print(len(list(p.map(go,[(sys.argv[1],k) for k in K]))),'themes')
