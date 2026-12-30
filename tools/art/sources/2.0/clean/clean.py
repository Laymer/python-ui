"""No glow: takes the light off that was painted around the shapes, and darkens flames that are brighter than the rest.
Soft dark shadows stay, smoke becomes dark smoke in the color of the spec (pale mist reads as a glow on a dark screen),
white is a little calmer, and the minimap has one ring: the second one behind it is left out. Starts from the pictures of BASE, so that running it twice changes nothing.
In the repository: clean.py [THEME ...]"""
import sys,subprocess
from io import BytesIO
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path[:0]=['tools/art']
import build
from soften import even,STRETCH
BASE='1ea5485'
SKIP={'ButtonGlow','ButtonHover','ButtonPressed','BarPlate','MinimapSigils','ButtonBackdrop','WindowPanel','EyeLids','Living'}
# hue, width of the hue, how much darker
FLAME=dict(WARLOCK_DEMONOLOGY=(105,30,.3),WARLOCK_DESTRUCTION=(24,26,.18),PALADIN_RETRIBUTION=(30,18,.1))
step=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def hsv(c):
    mx,mn=c.max(-1),c.min(-1); d=np.maximum(mx-mn,1e-6); r,g,b=np.moveaxis(c,-1,0)
    return np.where(mx==r,(g-b)/d%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60,(mx-mn)/np.maximum(mx,1e-6),mx
def smoke(a):
    v=a[...,:3].max(-1,keepdims=True); o=a.copy(); o[...,:3]*=.345/(.3+v); return o
def clean(a,k):
    o=a.copy(); A=a[...,3]; solid=ndi.binary_opening(A>.62,iterations=1)|(A>.92)
    far=step(1.2,2.6,ndi.distance_transform_edt(~solid)) # the soft edge of a shape is not a halo
    h,s,v=hsv(a[...,:3]); o[...,3]=A*(1-far*step(.13,.26,v)*(1-step(.7,.9,A)))
    o[...,:3]*=(np.where(v>.7,.7+(v-.7)*.5,v)/np.maximum(v,1e-6)*(1-s)+s)[...,None]
    if k in FLAME:
        x,w,d=FLAME[k]; m=(1-step(w,w+20,np.abs((h-x+180)%360-180)))*step(.3,.55,s)*step(.45,.8,v); o[...,:3]*=1-d*ndi.gaussian_filter(m,1.2)[...,None]
    return o
def go(k):
    D='PythonUI/'+build.folder(build.themes_by_id()[k]).as_posix()
    for p in subprocess.run(['git','ls-tree','--name-only',BASE,D+'/'],capture_output=True,text=True,check=True).stdout.split():
        p=Path(p); n=p.stem; raw=subprocess.run(['git','show',f'{BASE}:{p.as_posix()}'],capture_output=True,check=True).stdout
        if n in SKIP: build.write(p,raw); continue
        im=Image.open(BytesIO(raw)); s=np.asarray(im.convert('RGBA')); a=s.astype(np.float32)/255; b=(np.clip(np.zeros_like(a) if n=='MinimapCrown' else smoke(a) if n in ('BarSmoke','MinimapSmoke') else clean(a,k),0,1)*255+.5).astype(np.uint8); b[(b[...,3]>0)&(b[...,3]<8)]=0
        b=build.pack(b); b=np.asarray(even(Image.fromarray(b),STRETCH[n])) if n in STRETCH else b
        f=BytesIO(); Image.fromarray(b).save(f,'TGA',compression='tga_rle',orientation=im.info.get('orientation',1)); build.write(p,f.getvalue())
    return k
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    K=sys.argv[1:] or [k for k in build.themes_by_id() if not k.endswith('DEFAULT')]
    with ProcessPoolExecutor(6) as p: print(len(list(p.map(go,K))),'specs')
