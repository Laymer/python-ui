"""Shared parts for the figures away from the action bar. Every figure is drawn in a box: portrait (P) and badge (W) 100 x 100,
minimap top (M) 184 x 90, side piece (F) 112 x 190, all around the origin."""
import math, numpy as np
from pyart.render import Mat
from pyart.shapes import *
from pyart.growth import emit
def lens(l,w,y=0): return Shape([np.vstack([spline([(0,y),(-w*.5,y-l*.55),(-w*.34,y-l*.88),(0,y-l)]),spline([(0,y-l),(w*.34,y-l*.88),(w*.5,y-l*.55),(0,y)])])])
DK=Mat('#010102 #050508 #0c0c12 #22222c',amt=.2,spec=.1)
def both(p,f): f(p); f(p.to(T(sx=-1)))
def ln(p,q,w,m,b=1.6,**k): p(taper(q,w if isinstance(w,list) else [w,w],smooth=False),m,b,**{**dict(shadow=.3,outline=.6),**k})
def cv(p,q,w,m,b=4,**k): p(taper(q,w),m,b,**k)
def pil(w,h,x=0,y=0,r=None):
    r=min(w,h)/2 if r is None else r; q=[]
    for sx,sy,a in ((1,-1,0),(1,1,90),(-1,1,180),(-1,-1,270)): q+=[(x+sx*(w/2-r)+math.sin(math.radians(a+t))*r,y+sy*(h/2-r)-math.cos(math.radians(a+t))*r) for t in range(0,91,15)]
    return Shape([np.array(q)])
def hole(o,*i): return Shape(o.polys,sum([k.polys for k in i],[]))
def orb(p,x,y,r,rim,li,col,k=.72,g=.7):
    p=p.to(T(x,y)); p.glow(circle(0,0,r),col,r*.7,g); p(circle(0,0,r),rim,r*.4); p(circle(0,0,r*k),li,r*.5,shadow=.2); p.glow(circle(0,0,r*.4),col,r*.4,.5,False); p(circle(-r*.24,-r*.28,r*.13),WH,1,shadow=0,outline=0)
WH=emit('#ffffff','#ffffff','#ffffff')
def jew(p,x,y,w,h,rim,li,col): p=p.to(T(x,y)); p(gem(w,h),rim,w*.22); p(gem(w*.66,h*.68),li,w*.2,shadow=.2); p.glow(gem(w*.4,h*.4),col,w*.3,.6,False)
def fea(p,l,w,m,q=None): p(feather(l,w),m,4,eng=[[(0,-2),(0,-l*.88)]]+[[(0,-l*f),(s*w*.36,-l*f-w*.3)] for f in (.25,.45,.65) for s in (-1,1)],ewidth=1.1)
def swd(p,l,w,bl,gd,gr,li=None,col='#fff',gw=1.6,up=0):
    """A straight sword, tip up, guard at the origin."""
    p(poly((-w*.5,2),(-w*.46,-l*.8),(0,-l),(w*.46,-l*.8),(w*.5,2)),bl,w*.26,eng=[[(0,-6),(0,-l*.8)]],ewidth=1.6)
    if li: p.glow(taper([(0,-6),(0,-l*.7)],[w*.2,w*.1]),col,6,.5,False); ln(p,[(0,-6),(0,-l*.72)],[w*.18,w*.06],li,1,shadow=0)
    ln(p,[(0,0),(0,l*.3)],w*.36,gr,3,eng=[[(-w*.2,l*f),(w*.2,l*f+3)] for f in (.08,.15,.22)]); cv(p,[(-w*gw,-5-up),(-w*.7,1),(0,2),(w*.7,1),(w*gw,-5-up)],[4,w*.4,w*.5,w*.4,4],gd,4); p(circle(0,l*.3+3,w*.3),gd,3)
def ribb(p,l,w,b,m): p(poly((-w*.5,0),(-w*.5+b*.4,l*.5),(-w*.6+b,l),(b,l*.84),(w*.6+b,l),(w*.5+b*.4,l*.5),(w*.5,0)),m,4,eng=[[(-w*.15,2),(b*.4-w*.1,l*.5),(b-w*.1,l*.8)]],ewidth=1.3)
def cord(p,q,w,m): cv(p,q,[w]*len(q),m,w*.4)
def links(p,q,w,m):
    c=spline(q,n=14); d=np.r_[0,np.cumsum(np.hypot(*np.diff(c,axis=0).T))]; n=max(2,int(d[-1]/(w*1.15)))
    for i in range(n):
        k=min(int(np.searchsorted(d,i*d[-1]/(n-1))),len(c)-1); j=max(k-1,0); v=c[k]-c[j] if k else c[1]-c[0]; z=p.to(T(c[k][0],c[k][1],math.degrees(math.atan2(v[0],-v[1])))); z(hole(circle(0,0,w*.5,w*.8),circle(0,0,w*.22,w*.5)),m,2.4,shadow=.6) if i%2==0 else z(pil(w*.36,w*1.5),m,2,shadow=.5)
def bolt_(p,q,w,M,col):
    p.glow(taper(q,[w]*len(q),smooth=False),col,w,.8); W=[w*(1-.8*i/(len(q)-1)) for i in range(len(q))]; ln(p,q,W,M[0],2); ln(p,q,[v*.5 for v in W],M[1],1.4,shadow=0,outline=0)
def flm(p,l,w,b,M):
    p(flame(l,w,b),M[0],4,shadow=.3,outline=.7); p.to(T(0,1))(flame(l*.72,w*.66,b*.7),M[1],3,shadow=0,outline=0); p.to(T(0,1))(flame(l*.42,w*.36,b*.4),M[2],2,shadow=0,outline=0)
def flake(p,r,m,li=None,n=6):
    for i in range(n):
        q=p.to(T(rot=i*360/n)); ln(q,[(0,0),(0,-r)],[r*.13,r*.09],m,3); [ln(q,[(0,-r*f),(s*r*k,-r*f-r*k*.8)],[r*.09,r*.05],m,2) for f,k in ((.42,.24),(.66,.17)) for s in (-1,1)]
    p(star(n,r*.26,r*.14),m,4); li and p(circle(0,0,r*.1),li,2,shadow=.2)
def spiral(p,r,t,w,m,a0=0,b=3,**k): n=int(28*t); p(taper([polar(a0+i/n*360*t,r*(1-i/n)**.8+1) for i in range(n+1)],[w*(.35+.65*(1-i/n)) for i in range(n+1)],n=3),m,b,**k)
def ivy(p,q,w,st,lf,l=22,n=6,seed=1):
    c=spline(q,n=14); cv(p,q,[w]*len(q),st,w*.45); g=np.random.default_rng(seed)
    for i in range(n): k=int((i+.6)/n*(len(c)-1)); v=c[min(k+1,len(c)-1)]-c[k-1]; a=math.degrees(math.atan2(v[0],-v[1])); z=p.to(T(c[k][0],c[k][1],a+(-1)**i*g.uniform(45,70))); z(leaf(l*g.uniform(.85,1.15),l*.5),lf[i%len(lf)],4,eng=[[(0,-2),(0,-l*.8)]],ewidth=1.1)
def drp(p,x,y,s,m,col): q=p.to(T(x,y,0,s)); S=Shape([np.vstack([spline([(0,-22),(-6,-8),(-12,4),(-9,14),(0,18)]),spline([(0,18),(9,14),(12,4),(6,-8),(0,-22)])])]); q.glow(S,col,8,.6); q(S,m,6); q(taper([(-6,3),(-5,9)],[1.6,3]),WH,1,shadow=0,outline=0)
def cloudy(p,L_,m,b=9): p(Shape(sum([circle(x,y,r).polys for x,y,r in L_],[])),m,b,shadow=.7); [p(taper([(x-r*.6,y-r*.1),(x-r*.2,y-r*.55),(x+r*.35,y-r*.5)],[1,2.6,1]),WH,1,shadow=0,outline=0) for x,y,r in ()]
