"""Art that grows with the player: the ring around the portrait and the armor of the dragon at level 1, 20 and 40.
At 60 they wear the full pictures. The ring keeps its design: everything outside of its inner band lies closer to it, and
the figure on top is smaller. The armor gets more plates. grow.py REPO CLASSDIR [SPEC ...], see README.md"""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=os.path.dirname(HERE)
R,CLS,*WHO=sys.argv[1:]; R=os.path.abspath(R); sys.path[:0]=[SRC+'/clean',SRC+'/distinct']
sys.argv=['armor.py',R,'.']; import armor # as a program: it reads the folder of the tools from there
sys.argv=['render.py',R,CLS,'.']; import render
from render import *
from figs import F
from PIL import Image
from io import BytesIO
from pathlib import Path
os.chdir(R)
import build
from bold import finish
IN=87.7; BAND=112 # opening, and the end of the band that never changes
# level: how far the ornaments reach (part of the full way), size of the figure on top, pixels shown, size of the picture
RING={1:(.42,.62,448,256),20:(.62,.76,448,256),40:(.82,.89,512,512)}
ARMOR={1:('neck','headplate'),20:('neck','shoulder','headplate'),40:('spikes','flank','neck','shoulder','tailplates','headplate')}
# The portraits that wear the weapon of the action bar: how it is drawn, whether it lies behind the ring, and its size at each level
OWN={'WARRIOR_ARMS':(lambda c:m.slain2_(c.to(T(0,-128)),168,.62,44,36,-20),False,None),
 'WARRIOR_FURY':(lambda c:m.howl(c.to(T(-42,-42,-44,1.22)),-128,196),True,{1:.8,20:.87,40:.94}),
 'WARRIOR_PROTECTION':(lambda c:m.ward(c.to(T(0,10,0,1.72,sy=.93)),0),True,{1:.8,20:.87,40:.94})}
mul=lambda a:np.dstack([a[...,:3]*a[...,3:],a[...,3:]])
def at(p,y,x): return np.stack([ndi.map_coordinates(p[...,i],[y+255.5,x+255.5],order=1) for i in range(4)],-1)
def layers(k):
    th,w,por,cre=m.TH[k]; P,hide=F[k][0][0],F[k][1]
    c=Canvas(512,512,3,k+'P'); without(por,hide+(() if P else ('stag',)))(c); base=mul(c.finish())
    c=Canvas(512,512,3,k+'P')
    if k in OWN: OWN[k][0](Pen(c,T())); fig=mul(c.finish())
    elif P: P(Pen(c,T(0,-134,0,.92))); fig=mul(c.finish())
    else: without(por,hide)(c); f=mul(c.finish()); fig=f*(ndi.gaussian_filter(ndi.binary_dilation(np.abs(f-base).max(-1)>.03,iterations=2).astype(float),1)[...,None]).clip(0,1)
    return base.astype(float),fig.astype(float)
def ring(base,fig,far,size,view,n,under=False):
    n=512 # thin parts would fade in a smaller one: write() makes it smaller at the end
    y,x=(np.mgrid[:n*3,:n*3]+.5-n*1.5)*view/(n*3); r=np.hypot(x,y); Y,X=np.mgrid[:512,:512]-255.5
    full=max(BAND+22,np.quantile(np.hypot(X,Y)[base[...,3]>.35],.998)+3); end=max(BAND+20,BAND+(full-BAND)*far); d,g=end-BAND,full-BAND
    t=np.maximum(r-BAND,0)/d; s=np.where(r<BAND,r,BAND+d*t+max(0,g-d)*t*t); q=s/np.maximum(r,1e-6)
    a=at(base,y*q,x*q)*(r<IN+300)[...,None]
    low=np.nonzero((fig[...,3]>.5).any(1))[0].max()-255.5 # it stands on its foot
    if under: f=at(fig,y/size,x/size); a=a+f*(1-a[...,3:])
    else: f=at(fig,low+(y-low)/size,x/size); a=f+a*(1-f[...,3:])
    a=a.reshape(n,3,n,3,4).mean((1,3)); a[...,:3]/=np.maximum(a[...,3:],1e-5); return a.clip(0,1)
def write(k,name,a,kind,n=0,view=512):
    b=finish(Image.fromarray((a*255+.5).astype(np.uint8)),kind,k).astype(np.float32)/255
    if n and n<len(b): b=mul(b).reshape(n,2,n,2,4).mean((1,3)); b[...,:3]/=np.maximum(b[...,3:],1e-5)
    n=len(b)
    if kind=='PortraitRing': y,x=np.mgrid[:n,:n]-(n-1)/2; u=view/n; b[...,3]*=np.clip((np.hypot(x,y)*u-IN)/1.4/u,0,1)
    b=(b.clip(0,1)*255+.5).astype(np.uint8); b[b[...,3]<8]=0; f=BytesIO(); Image.fromarray(build.pack(b)).save(f,'TGA',compression='tga_rle',orientation=-1)
    build.write(Path('PythonUI')/build.folder(build.themes_by_id()[k])/f'{name}.tga',f.getvalue())
def go(k):
    b,f=layers(k)
    _,under,sizes=OWN.get(k,(0,False,None))
    for lv,v in RING.items(): write(k,f'PortraitRing{lv}',ring(b,f,v[0],sizes[lv] if sizes else v[1],*v[2:],under),'PortraitRing',v[3],v[2])
    for lv,parts in ARMOR.items():
        d=armor.Armor(k,*armor.SPEC[k],badge=F[k][0][3])
        for p in parts: getattr(d,p)()
        d.eye(d.light,3,0); d.claws(d.horn); write(k,f'PortraitDress{lv}',d.finish(),'PortraitDress')
    return k
if __name__=='__main__': print(*[go(k) for k in WHO or m.TH])
