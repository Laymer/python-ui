"""Relief: the same shapes as pyart.render.Canvas, but sculpted. Every shape has a height and lies on what is below it; the light
falls once over the finished sculpture: cast shadows, dark joints, reflections on metal, light inside of crystals. No outlines."""
import sys; sys.path[:0]=['tools/art']
import numpy as np
from scipy import ndimage as ndi
from pyart.render import Canvas,rgb
METAL=('hammer','brushed'); GLASS=('crystal',)
def norm(v): v=np.asarray(v,np.float32); return v/np.linalg.norm(v)
KEY,FILL,RIM=norm((-.55,-.72,.62)),norm((.8,.25,.45)),norm((.35,-.85,.12))
class Relief(Canvas):
    def __init__(s,w,h,ss=3,seed='x',**k):
        super().__init__(w,h,ss,seed,**k); n=(s.H,s.W); s.z=np.zeros(n,np.float32); s.n=np.zeros(n+(3,),np.float32); s.n[...,2]=1
        s.ramp=np.zeros(n+(4,3),np.float32); s.met=np.zeros(n,np.float32); s.gls=np.zeros(n,np.float32); s.emi=np.zeros(n,np.float32); s.spc=np.zeros(n,np.float32); s.val=np.zeros(n,np.float32); s.cut=np.zeros(n,np.float32); s.top=0
    def add(s,shape,mat,bevel=6,outline=1.3,shadow=.55,engrave=(),ewidth=1.6,raise_=1.0,fade=None,lift=2.2,round_=1.0):
        ss=s.ss; box=s.region(shape,6*ss)
        if not box: return s
        m=s.raster(shape,box)
        if not m.any(): return s
        d=ndi.distance_transform_edt(np.pad(m,1))[1:-1,1:-1].astype(np.float32)/ss; t=np.clip(d/bevel,0,1)
        h=np.sqrt(np.clip(1-(1-t)**2,0,1))*bevel*1.05*raise_*round_
        bump,val=(v[box] for v in s.texture(mat)); metal=mat.tex in METAL
        fine=s.noise(2.2,2.2,31,2)[box]; h=h+bump*mat.amt*(.8 if metal else 1.25)*np.clip(d/2.5,0,1)+fine*(.10 if metal else .22)
        g=0
        if len(engrave): g=s.lines(engrave,ewidth,box); h=h-g*2.6
        h=ndi.gaussian_filter(h,ss*.42); gy,gx=np.gradient(h,1/ss); n=np.dstack([-gx,-gy,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=-1,keepdims=True)
        zz=s.z[box]; base=float(np.percentile(zz[m],80)) if m.any() else 0; base=np.maximum(ndi.gaussian_filter(np.where(m,zz,base),5*ss)*.75,0)+lift*min(1,shadow*2+.15)
        al=m if fade is None else m&(fade[box]>.5)
        s.z[box]=np.where(al,base+h,zz); s.n[box]=np.where(al[...,None],n,s.n[box]); s.ramp[box]=np.where(al[...,None,None],mat.ramp,s.ramp[box])
        for f,v in ((s.met,float(metal)),(s.gls,float(mat.tex in GLASS)),(s.emi,mat.emit),(s.spc,mat.spec),(s.val,val*mat.amt),(s.cut,g)): f[box]=np.where(al,v,f[box])
        s.a[box]=np.maximum(s.a[box],al.astype(np.float32)); return s
    def glow(s,*a,**k): return s
    def light(s):
        ss=s.ss; z,n,a=s.z,s.n,s.a>0; zf=z*ss
        # cast shadow: walk toward the light over the heights
        sh=np.zeros_like(z); st=2.0; L=KEY; k=L[2]/np.hypot(L[0],L[1])
        for i in range(1,26):
            q=i*st*ss*.5; o=ndi.shift(zf,(-L[1]*q/np.hypot(*L[:2]),-L[0]*q/np.hypot(*L[:2])),order=0); sh=np.maximum(sh,np.clip((o-zf-q*k*.62)/(5*ss),0,1)*(1-i/34))
        sh=ndi.gaussian_filter(sh,ss*.7)
        ao=np.zeros_like(z)
        for r,w in ((2,.5),(5,.5),(12,.55)): ao+=w*np.clip((ndi.gaussian_filter(z,r*ss)-z)/(r*.85),0,1)
        ao=np.clip(ao*1.15+s.cut*.55,0,.95)
        dot=lambda l:np.clip((n*l).sum(-1),0,1)
        key,fill,rim=dot(KEY)*(1-sh*.85),dot(FILL),dot(RIM)
        half=norm(KEY+np.array([0,0,1])); sp=dot(half)*(1-sh)
        R=2*n[...,2:3]*n-np.array([0,0,1],np.float32); up=-R[...,1]*.8-R[...,0]*.35
        env=.18+.62*np.clip(up*1.25,0,1)**.8+.30*np.exp(-((up+.55)/.16)**2)-.20*np.exp(-((up+.05)/.13)**2)+.35*np.exp(-((up-.42)/.07)**2)
        y=np.linspace(.05,-.07,s.H,dtype=np.float32)[:,None]
        vd=.0+.80*key**1.15+.13*fill*(1-ao)+.12*rim+s.val*.30+y
        vm=.02+.34*key+.62*env*(1-sh*.55)+.09*fill+s.val*.12+y
        vg=.20+.36*key+.30*np.clip(1-n[...,2],0,1)+.34*np.clip(-(n*KEY).sum(-1)*.5+.5,0,1)*.9+s.val*.4
        v=np.where(s.met>0,vm,np.where(s.gls>0,vg,vd))*(1-ao*np.where(s.gls>0,.55,.88)); v=v*(1-s.emi)+s.emi*(.52+.45*np.clip(n[...,2]-.35,0,1)+.1*s.val)
        v=np.clip(v,0,1)*3; i=np.minimum(v.astype(int),2); f=(v-i)[...,None]; I=np.arange(s.H)[:,None],np.arange(s.W)[None]
        c=s.ramp[I[0],I[1],i]*(1-f)+s.ramp[I[0],I[1],i+1]*f
        hi=s.ramp[...,3,:]*.55+.45; e=(1-s.emi*.8)[...,None]
        c=c+hi*(sp**38*s.spc*.95+sp**9*s.spc*.13)[...,None]*e
        # cool light from behind on the lower right edges, warm on the upper left: separates the parts
        c=c+np.float32([.16,.24,.42])*(np.clip(1-n[...,2],0,1)**2.2*fill*.55*(1-ao))[...,None]*e
        # light of glowing parts on their neighbors
        if (s.emi>0).any():
            em=(s.emi*s.a)[...,None]*s.ramp[...,1,:]*1.0; w=sum(np.dstack([ndi.gaussian_filter(em[...,q],r*ss) for q in range(3)])*g for r,g in ((4,.55),(11,.5))); c=c+w*(.35+.65*v[...,None]/3)*(1-s.emi)[...,None]
        s.rgb=np.clip(c,0,1)*s.a[...,None]
    def finish(s): s.light(); return super().finish()
