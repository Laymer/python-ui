"""The frames around the portrait: PortraitRing.tga (level 60), PortraitRing40/20/1.tga, PortraitSmall.tga, and what lives in
them: PortraitLids.tga, PortraitLiving.tga, PortraitSway.tga, Skins/LivingPortraits.lua. Run in the repository:
put.py [SPEC ...]     put.py --show DIR [SPEC ...] only draws the pictures into a folder"""
import sys,os,json; H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,'tools/art']
from io import BytesIO
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image,ImageDraw
import build,frames as F
from base import D
from rich import Rich
from pyart.render import to_image
from pyart.theme import Pen
from pyart.shapes import T,Shape,mul,spline
SIZE={60:1,40:.87,20:.75,1:.64}   # of the figures; what lies on the ring stays on it
# the eyes: middle, half width and height, pointed at the ends?, color of the lids
EYES={'MAGE_ARCANE':((0,-116),35,21,1,'#6a5c9c'),'WARLOCK_DESTRUCTION':((0,-122),19.5,19.5,0,'#6c2c18')}
SMALL={'ROGUE_ASSASSINATION':.18,'WARLOCK_AFFLICTION':.12} # party frames: what would reach into the next one
VIEW={60:(512,512),40:(512,256),20:(448,256),1:(448,256)} # pixels of the drawing that are shown, size of the picture
EDGE=100
class Grow(Pen):
    """Draws the figures smaller: everything outside of the ring lies closer to it."""
    def __init__(s,cv,m,k): super().__init__(cv,m); s.k=k
    def near(s,p):
        p=np.asarray(p,float); r=np.maximum(np.hypot(*p.T),1e-6); return p*(np.where(r>EDGE,EDGE+(r-EDGE)*s.k,r)/r)[:,None]
    def __call__(s,shape,mat,bevel=5,eng=(),**kw):
        q=shape.tf(s.m); w=lambda l:[s.near(dense(p)) for p in l]; b=Shape(w(q.polys),w(q.holes))
        s.cv.add(b,mat,bevel=max(1.2,bevel*s.k**.5),engrave=[s.near(np.asarray(l,float)@s.m[:,:2].T+s.m[:,2]) for l in eng],**kw); return s
    def to(s,m):
        M=np.array(mul(s.m,m),float); t=M[:,2]
        if np.hypot(*t)<1e-6: return Grow(s.cv,M,s.k)
        M[:,2]=s.near([t])[0]; M[:,:2]*=s.k; return Pen(s.cv,M)
def dense(p):
    p=np.asarray(p,float); q=np.vstack([p,p[:1]]); return np.concatenate([a+(b-a)*np.linspace(0,1,max(1,int(np.hypot(*(b-a))/8)),endpoint=False)[:,None] for a,b in zip(q,q[1:])]) if len(p)<40 else p
def draw(k,fs,s,n=512):
    c=Rich(n,n,3,k+'P'); [f(Grow(c,T(),s) if g else Pen(c,T())) for f,g in fs]; return np.asarray(to_image(c.finish()).convert('RGBA'),np.float32)/255
def fit(a,view,n,box=None):
    """A part of the drawing at another size."""
    m=a.copy(); m[...,:3]*=m[...,3:]; o=(a.shape[1]-view)//2 if box is None else 0; m=m[o:len(m)-o or None,o:m.shape[1]-o or None]
    if m.shape[0]!=n: m=np.dstack([np.asarray(Image.fromarray(m[...,i]).resize((round(m.shape[1]*n/m.shape[0]),n),Image.LANCZOS)) for i in range(4)])
    m[...,:3]/=np.maximum(m[...,3:],1e-5); return m.clip(0,1)
def lids(m,w,h,almond,color,at):
    """Half closed and closed, 128 x 128 each, beginning at the point at."""
    S=6; out=[]; col=np.array([int(color[i:i+2],16) for i in (1,3,5)]); x=np.linspace(-w,w,40); y=h*(1-(x/w)**2)**(1 if almond else .5)
    for v in (.55,1):
        im=Image.new('RGBA',(128*S,128*S)); d=ImageDraw.Draw(im); put=lambda q:[tuple((np.array(t)+m-at)*S) for t in q]; line=lambda f:np.c_[x,-y+2*y*f*v]
        for a,b,f in ((0,.18,.62),(.18,.45,1.0),(.45,.75,1.3),(.75,.92,1.0),(.92,1,.7)): d.polygon(put(np.r_[line(a),line(b)[::-1]]),fill=tuple(int(t) for t in np.minimum(col*f,255))+(255,))
        d.line(put(line(1)),fill=tuple(int(t*.2) for t in col)+(255,),width=int(1.8*S))
        a=np.asarray(im,np.float32).reshape(128,S,128,S,4); q=a[...,3:].mean((1,3)); c=(a[...,:3]*a[...,3:]).mean((1,3))/np.maximum(q,1e-3); c[q[...,0]<1]=col; out.append(np.dstack([c,q])/255)
    return np.hstack(out)
def one(a):
    k,show=a; t=build.themes_by_id()[k]; folder=Path('PythonUI')/build.folder(t); path=lambda f:'Interface/AddOns/PythonUI/'+(build.folder(t)/f).as_posix(); back,ring,front=D[k]; out=[]; rows=[]; sways=[]; files={}
    y,x=np.mgrid[:512,:512]-255.5; hole=np.clip((np.hypot(x,y)-87.7)/1.4,0,1); part=F.PARTS.get(k); drift=F.DRIFT.get(k,[])
    for r,(lv,(view,n)) in enumerate(VIEW.items()):
        s=SIZE[lv]; a=draw(k,((back,1),(ring,0),(front,1)),s); a[...,3]*=hole; name='PortraitRing'+('' if lv==60 else str(lv)); o=(512-view)/2; px=lambda v:(v+256-o)/view; info={}
        files[name]=fit(a,view,n)
        g=Grow(None,T(),s)
        if k in EYES: m,w,h,al,col=EYES[k]; m=g.near([m])[0]; at=np.round(m-64); rows.append(lids(m,w*s+.5,h*s+.5,al,col,at)); info['lids']=dict(x=px(at[0]),y=px(at[1]),size=128/view,top=r/4,bottom=(r+1)/4)
        if drift: info['drift']=[dict(zip(('x','y'),(px(g.near([d[1:3]])[0][i]-32) for i in (0,1))),w=64/view,h=64/view,left=0,right=1,up=0,down=1,dx=d[3]*s/view,dy=d[4]*s/view,spin=d[5],time=d[6]*1.4,delay=d[7]*1.4,wait=.8,peak=.9) for i,d in enumerate(drift)]
        if part:
            q=draw(k,((part[0],1),),s); q[...,3]*=hole; ys,xs=np.nonzero(q[...,3]>.02); x0=max(0,(xs.min()+xs.max())//2-128); y0=max(0,min(512-128,(ys.min()+ys.max())//2-64)); assert xs.max()-x0<256 and ys.min()>=y0 and ys.max()<y0+128,(k,lv,xs.min(),xs.max(),ys.min(),ys.max())
            sways.append(q[y0:y0+128,x0:x0+256]); p=g.near([part[1]])[0]; info['sway']=dict(x=(x0-o)/view,y=(y0-o)/view,w=256/view,h=128/view,up=r/4,down=(r+1)/4,ox=(p[0]+256-x0)/view,oy=(p[1]+256-y0)/view,degrees=part[2],time=part[3])
            if show and lv in show: m=q; z=a[...,3:]; a=np.dstack([(a[...,:3]*z+m[...,:3]*m[...,3:]*(1-z))/np.maximum(z+m[...,3:]*(1-z),1e-5),z+m[...,3:]*(1-z)])
        if show is not None: Image.fromarray((a*255+.5).astype(np.uint8)).save(f'{SHOW}/{k}{lv}.png')
        out.append((path(name+'.tga'),info))
    a=draw(k,((back,1),(ring,0)),SMALL.get(k,.3)); a[...,3]*=hole; files['PortraitSmall']=fit(a,288,256)
    if rows: files['PortraitLids']=np.vstack(rows)
    if drift: files['PortraitLiving']=draw(k,((lambda c:drift[0][0](c.to(T())),0),),1,64)
    if sways: files['PortraitSway']=np.vstack(sways)
    if show is None:
        for f,a in files.items():
            b=(a.clip(0,1)*255+.5).astype(np.uint8); b[b[...,3]<(1 if f=='PortraitLids' else 8)]=0; w=BytesIO(); Image.fromarray(build.pack(b)).save(w,'TGA',compression='tga_rle',orientation=-1); build.write(folder/f'{f}.tga',w.getvalue())
    return k,out,{f:path(f+'.tga') for f in files}
n=lambda v:f'{round(float(v),4):g}'
line=lambda d:', '.join(f'{a} = {n(v)}' for a,v in d.items())
def lua(R):
    o=['-- Made by put.py of the frames: the eyes in the frames around the portrait, and what moves there. As LivingData.lua.','-- sway: a part of the picture that lies behind it and swings around the point ox, oy.','local _, ns = ...','','local data = ns.LivingData']
    for k,out,f in R:
        for p,i in out:
            o.append(f'data["{p}"] = {{')
            if 'lids' in i: o.append(f'\tlids = "{f["PortraitLids"]}", {line(i["lids"])},')
            if 'sway' in i: o.append(f'\tsway = {{ picture = "{f["PortraitSway"]}", {line(i["sway"])} }},')
            if 'drift' in i: o+=[f'\tpicture = "{f["PortraitLiving"]}",']+[f'\t{{ {line(d)} }},' for d in i['drift']]
            o.append('}')
    Path('PythonUI/Skins/LivingPortraits.lua').write_bytes(('\n'.join(o)+'\n').encode())
SHOW=None
def init(s): global SHOW; SHOW=s
if __name__=='__main__':
    a=sys.argv[1:]; show=None
    if a[:1]==['--show']: SHOW=a[1]; os.makedirs(SHOW,exist_ok=True); show=(60,40,20,1); a=a[2:]
    K=a or list(D)
    with ProcessPoolExecutor(8,initializer=init,initargs=(SHOW,)) as p: R=list(p.map(one,[(k,show) for k in K]))
    if show is None and not a: lua(R)
    print(len(R),'frames')
