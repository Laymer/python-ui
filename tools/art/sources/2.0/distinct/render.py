"""Renders everything that wears a figure away from the action bar. render.py REPO CLASSDIR OUT [SPEC ...]
portraitRing, portraitSmall (small unit frames: no figure, nothing further out than their neighbors), minimapCrest,
minimapFlanks, windowCrest. The action bar keeps its large figure."""
import sys,os,types,importlib
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=os.path.dirname(HERE)
A_=sys.argv[:]; R,CLS,OUT,*ONLY=sys.argv[1:]; R=os.path.abspath(R); OUT=os.path.abspath(OUT)
M=dict(r27='rogue27',h20='hunter20',s20='shaman20',w20='warlock20',d20='druid20',m20='mage20',p20='priest20',l20='paladin20',v32='warrior32')
os.environ['CLS']=CLS; os.chdir(f'{SRC}/{CLS}'); sys.path[:0]=[os.getcwd(),R+'/tools/art']; sys.argv=['x',R]
m=importlib.import_module(M[CLS]); m.CLS=CLS; m.H=SRC+'/edge'
if CLS!='v32':
    for f in ('edges','ports','final'): exec(compile(open(f'{m.H}/{f}.py',encoding='utf-8').read(),f,'exec'),m.__dict__)
sys.path.insert(0,HERE)
import figs2; from figs import F
import numpy as np
from scipy import ndimage as ndi
from pyart.kit import bleed,ground,emblem,header
from pyart.wrap import medallion,flanks,sigils,render_caps
from pyart.render import Canvas,to_image
from pyart.theme import Pen
from pyart.shapes import T
sys.argv=A_
CAPS=dict(ROGUE_SUBTLETY=.95)  # figures at the action bar smaller than those of the others
nop=lambda *a,**k:None
def without(f,names):
    """The same recipe, with these figures left out."""
    g=dict(f.__globals__); g.update({n:nop for n in names if n in g}); return types.FunctionType(f.__code__,g,f.__name__,f.__defaults__,f.__closure__)
def save(k,n,a): to_image(a).save(f'{OUT}/{k}/{n}.png')
CUT,END=112,133   # art further out than CUT is drawn in, so that it ends at END
def compact(a):
    """Everything outside the ring is pressed together toward it. 288 of the 512 pixels, on 256."""
    y,x=(np.mgrid[:256,:256]+.5-128)*288/256; r=np.hypot(x,y); t=np.clip((r-CUT)/(END-CUT),0,1); s=np.where(r<CUT,r,CUT+(r-CUT)*(1+t*1.9)); k=s/np.maximum(r,1e-6)
    p=np.array(a,float); p[...,:3]*=p[...,3:]; o=np.stack([ndi.map_coordinates(ndi.gaussian_filter(p[...,i],.5),[y*k+255.5,x*k+255.5],order=1) for i in range(4)],-1)
    o*=np.clip((END+1.5-r)/4,0,1)[...,None]; o*=np.clip((r-87.7)/1.4,0,1)[...,None]; o[...,:3]/=np.maximum(o[...,3:],1e-4); return o.clip(0,1)
def go(k):
    th,w,por,cre=m.TH[k]; (P,Mi,Fl,Wi),hide=F[k]
    if k in CAPS: z=float(os.environ.get('CAP',CAPS[k])); save(k,'barCaps',bleed(render_caps(lambda p,side:w.cap(p.to(T(0,0,0,z)),side),k)))
    cv=Canvas(512,512,3,k+'P'); without(por,hide+(('stag',) if not P else ()))(cv); save(k,'portraitSmall',bleed(compact(cv.finish())))
    cv=Canvas(512,512,3,k+'P'); without(por,hide)(cv); P and P(Pen(cv,T(0,-134,0,.92))); save(k,'portraitRing',bleed(cv.finish()))
    cv=Canvas(512,512,3,k+'C'); Mi(Pen(cv,T(0,-183,0,.9))); save(k,'minimapCrest',bleed(cv.finish()))
    save(k,'minimapFlanks',bleed(flanks(lambda p,side:Fl(p.to(T(-58,0,0,1.12))),k)))
    th.emblem=lambda p:Wi(p.to(T(0,-27,0,.54))); save(k,'windowCrest',bleed(medallion(th,w,ground(th),emblem(th,184))))
    save(k,'windowHeader',bleed(header(th))); save(k,'minimapSigils',bleed(sigils(th)))
    # The armor of the dragon (portraitDress) has its own recipe: armor.py
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(3) as p: list(p.map(go,ONLY or m.TH))
