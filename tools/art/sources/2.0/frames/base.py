"""The portraits: one large piece of lore for every specialization, behind the ring and over it. 512 pixels, the middle of the
portrait is the origin, the opening has a radius of 88. The bars cover everything right of x=45 between y=-71 and 71."""
import sys
sys.path[:0]=['tools/art','tools/art/sources/2.0/distinct']
from kit import *
D={}
def spec(id):
    def d(f): D[id]=f(); return f
    return d
def rim(c,body,edge,n=12,stud=None,w=29,inner=6.4,bev=9,off=0,eng=None):
    """The ring itself: a body between two edges, and something on it every few degrees."""
    c(band(88,88+w),body,bev,eng=[[polar(a,96),polar(a,85+w)] for a in np.arange(0,360,360/eng)] if eng else (),ewidth=1.8)
    c(band(88,88+inner),edge,3.4,shadow=.5); c(band(84.5+w,89.5+w),edge,2.6,shadow=.5)
    if stud: [stud(c.to(T(*polar(off+i*360/n,88+w*.56),off+i*360/n)),i) for i in range(n)]
def quill(p,l,w,m):
    """A broad flight feather with a round tip."""
    p(Shape([np.vstack([spline([(-w*.16,4),(-w*.46,-l*.3),(-w*.48,-l*.7),(-w*.1,-l)]),spline([(-w*.1,-l),(w*.3,-l*.9),(w*.46,-l*.6),(w*.38,-l*.2),(w*.16,4)])])]),m,4,eng=[[(0,0),(-w*.02,-l*.55),(-w*.06,-l*.9)]]+[[(0,-l*f),(s*w*.36,-l*f-w*.34)] for f in (.3,.45,.6,.75) for s in (-1,1)],ewidth=1.2,outline=1.6)
def wing(p,arm,lens_,a0,a1,mats,w=20,n=9,back=0):
    """Feathers along the curve arm, turning from a0 to a1; lens_: first and last length."""
    s=spline(arm,n=20)
    for i in range(n):
        f=i/(n-1); k=int(f*(len(s)-1)); l=lens_[0]+(lens_[1]-lens_[0])*f**1.1
        quill(p.to(T(s[k][0],s[k][1],a0+(a1-a0)*f)),l,w,mats[i%len(mats)])
def shaft(p,a,b,w,m,wrap=None,n=8):
    ln(p,[a,b],w,m,w*.4)
    if wrap:
        v=np.subtract(b,a); L=np.hypot(*v); u=v/L; nn=np.array([-u[1],u[0]])
        for i in range(n): z=np.array(a)+u*L*(i+.5)/n; ln(p,[tuple(z-nn*w*.56-u*w*.2),tuple(z+nn*w*.56+u*w*.2)],w*.42,wrap,1.6,shadow=.4)
