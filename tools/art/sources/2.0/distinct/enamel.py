"""Runs after put20.py, from the repository. Round controller buttons get an enamel ring in the color of their spec,
Subtlety a redder button border than Feral, and the bar of the Holy Paladin repeats without a step."""
import sys,os,re,numpy as np
from io import BytesIO
from PIL import Image
sys.path.insert(0,'tools/art'); import build; from pyart.kit import SIZES
S,D=os.environ['PIECES_BEFORE'],os.environ['PIECES']
C=dict(ROGUE_SUBTLETY=('#d8141c', 0.85),DRUID_FERAL=('#604020', 0.12),WARLOCK_AFFLICTION=('#8038f0', 0.85),WARLOCK_DEMONOLOGY=('#48c81c',.55),WARLOCK_DESTRUCTION=('#ff6410', 0.95),DRUID_BALANCE=('#90b0ff', 0.8),
 ROGUE_ASSASSINATION=('#c0f028', 0.8),ROGUE_COMBAT=('#ffc840', 0.85),PRIEST_SHADOW=('#c040e8',.5),WARRIOR_PROTECTION=('#c87848',.45),HUNTER_BEASTMASTERY=('#a86c30', 0.3),DRUID_RESTORATION=('#30b880',.45))
def read(k,f): return np.asarray(Image.open(f'{S}/{k}/{f}.png').convert('RGBA')).astype(float)/255
def out(t,k,f,a):
    a=(a.clip(0,1)*255+.5).astype(np.uint8); Image.fromarray(a).save(f'{D}/{k}/{f}.png'); a=a.copy(); a[(a[...,3]>0)&(a[...,3]<8)]=0
    b=BytesIO(); Image.fromarray(build.pack(a)).save(b,'TGA',compression='tga_rle',orientation=-1); build.write(build.ROOT/build.folder(t)/f'{build.cap(f)}.tga',b.getvalue())
def enamel(a,col,k,m=1):
    c=np.array([int(col[i:i+2],16)/255 for i in (1,3,5)]); l=(a[...,:3]*(.3,.59,.11)).sum(-1,keepdims=True); w=k*m; a[...,:3]=a[...,:3]*(1-w)+c*np.clip(.3+1.5*l,0,1.25)*w; return a
for t in build.themes_by_id().values():
    k=t.id
    if k in C:
        a=read(k,'padButton'); h,w=a.shape[:2]; y,x=np.mgrid[:h,:h]-(h-1)/2; r=np.hypot(x,y); al=a[:,:h,3]; q=r[(al>.6)]; r0,r1=np.percentile(q,2),np.percentile(q,98); u=(r-r0)/(r1-r0)
        m=np.clip((u-.1)/.12,0,1)*np.clip((.86-u)/.12,0,1); a[:,:h]=enamel(a[:,:h],*C[k],m[...,None]); out(t,k,'padButton',a)
    if k=='DRUID_FERAL': out(t,k,'buttonBorder',read(k,'buttonBorder'))
    if k=='ROGUE_SUBTLETY': out(t,k,'buttonBorder',enamel(read(k,'buttonBorder'),C[k][0],.2))
    if k=='PALADIN_HOLY':
        from pyart.wrap import Q
        a=read(k,'barFront'); p=a.copy(); p[...,:3]*=p[...,3:]; H=a.shape[0]; n=5; b=p.copy()
        def at(yy): j=int(np.floor(yy)); return p[j]+(p[j+1]-p[j])*(yy-j)
        for d in range(-n,n):
            w=.5*(1-abs(d+.5)/(n+.5)); i=int(round(H/2-Q/2))+d; j=int(round(H/2+Q/2))+d; b[i]=p[i]*(1-w)+at(i+Q)*w; b[j]=p[j]*(1-w)+at(j-Q)*w
        b[...,:3]/=np.maximum(b[...,3:],1e-4); out(t,k,'barFront',b)
