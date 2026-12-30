"""Rich: forged, engraved and worn. Flat chamfers with a ridge instead of round cushions, a groove along every edge, scrollwork in
the fields, barbs, veins and folds, stones cut in facets, and light of two colors."""
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as ndi
from relief import Relief,METAL,GLASS,KEY,FILL,RIM,norm
_c={}
def scrolls(H,W,ss,seed,size=11):
    """Acanthus scrollwork: spirals that branch out of each other, as fine lines with a width."""
    k=(H,W,ss,seed,size)
    if k in _c: return _c[k]
    im=Image.new('L',(W,H)); d=ImageDraw.Draw(im); r=np.random.default_rng(seed); P=size*ss
    for j in range(int(H/P)+2):
        for i in range(int(W/P)+2):
            x,y=(i+.5*(j%2))*P+r.normal(0,1.2*ss),j*P+r.normal(0,1.2*ss); s=1 if (i+j)%2 else -1; a0=r.random()*6.28; t=np.linspace(0,1,40); R=P*.56*(1-t)**.9; a=a0+s*t*7.6
            q=np.c_[x+np.cos(a)*R,y+np.sin(a)*R]; [d.line([tuple(q[n]),tuple(q[n+1])],fill=255,width=max(1,int(ss*size/11*(1.35-.8*n/40)))) for n in range(39)]
            for u in (.12,.3): m=int(u*39); b=a[m]-s*.9; l=P*.3; e=(q[m][0]+np.cos(b)*l,q[m][1]+np.sin(b)*l); d.line([tuple(q[m]),e],fill=255,width=ss); d.ellipse([e[0]-ss*.9,e[1]-ss*.9,e[0]+ss*.9,e[1]+ss*.9],fill=255)
    _c[k]=ndi.gaussian_filter(np.asarray(im,np.float32)/255,ss*.3); return _c[k]
def facets(H,W,ss,seed):
    k=('f',H,W,ss,seed)
    if k in _c: return _c[k]
    from scipy.spatial import cKDTree
    r=np.random.default_rng(seed); n=int(H*W/(8.5*ss)**2); p=r.random((n,2))*[H,W]; g=np.mgrid[:H,:W].reshape(2,-1).T; dd,i=cKDTree(p).query(g+(g[:,::-1]*.0),2); v=r.random(n)[i[:,0]].reshape(H,W); e=(dd[:,1]-dd[:,0]).reshape(H,W)/ss
    _c[k]=(v.astype(np.float32),np.clip(1-e/1.1,0,1).astype(np.float32)); return _c[k]
class Rich(Relief):
    def __init__(s,*a,**k): super().__init__(*a,**k); s.id=np.zeros((s.H,s.W),np.int16); s.k=0; s.wear=np.zeros((s.H,s.W),np.float32); s.small=s.w<200
    def add(s,shape,mat,bevel=6,outline=1.3,shadow=.55,engrave=(),ewidth=1.6,raise_=1.0,fade=None,lift=2.2,round_=1.0):
        ss=s.ss; box=s.region(shape,6*ss)
        if not box: return s
        m=s.raster(shape,box)
        if not m.any(): return s
        metal=(mat.tex in METAL and mat.spec>=.75) or (mat.tex=='smooth' and mat.spec>=.95); glass=mat.tex in GLASS
        d=ndi.distance_transform_edt(np.pad(m,1))[1:-1,1:-1].astype(np.float32)/ss; D=float(d.max()); b=min(bevel,D*1.02); t=np.clip(d/b,0,1)
        # a chamfer that is flat, with a fine second step at the edge; full width gives a ridge as on a forged blade
        ro=np.sqrt(np.clip(1-(1-t)**2,0,1)); h=((.74*t+.26*ro) if metal or glass else (.45*t+.55*ro))*b*(1.0 if D>b*1.1 else .92)*raise_*round_
        bump,val=(v[box] for v in s.texture(mat)); h=h+bump*mat.amt*(.5 if metal else 1.1)*np.clip(d/2.5,0,1); val=val*mat.amt; g=np.zeros_like(d)
        if D>3.6 and not glass and raise_>.3: q=np.exp(-((d-1.9)/.5)**2)*(1 if metal else .45); g=np.maximum(g,q*.75); h-=q*.75
        if metal and D>6.5 and b<D*.93: # the field inside of the bevel
            f=np.clip((d-b-.9)/.8,0,1); w=scrolls(s.H,s.W,ss,s.seed%97,19 if D>24 else 12)[box]*f; h=h-f*1.1+w*1.5; g=np.maximum(g,f*(1-w)*.42)
        elif metal and D>5: # hammer and grinding marks along the ridge
            val=val+(s.noise(2.2,4,5,2)[box]-.5)*.34
        if mat.tex=='smooth' and not metal: # hide, cloth, petals: soft folds
            val=val+(s.noise(9,12,9,3)[box]-.5)*.38; h=h+(s.noise(9,12,8,2)[box]-.5)*1.1*np.clip(d/3,0,1)
        if glass and D>3: v,e=facets(s.H,s.W,ss,s.seed%89); val=val+(v[box]-.5)*1.25; g=np.maximum(g,e[box]*.22*np.clip(d/2,0,1)); h=h+(v[box]-.5)*1.3*np.clip(d/3,0,1)
        if len(engrave): q=s.lines(engrave,ewidth,box); g=np.maximum(g,q*.8); h=h-q*2.0
        n2=s.noise(3.2,3.2,77,3)[box]; wear=np.exp(-(d/.85)**2)*np.clip(n2*2.0-.45,0,1)
        h=ndi.gaussian_filter(h,ss*.30); gy,gx=np.gradient(h,1/ss); n=np.dstack([-gx,-gy,np.ones_like(gx)]); n/=np.linalg.norm(n,axis=-1,keepdims=True)
        zz=s.z[box]; base=float(np.percentile(zz[m],80)); base=np.maximum(ndi.gaussian_filter(np.where(m,zz,base),5*ss)*.75,0)+(lift+1.3)*min(1,shadow*2+.15)
        al=m if fade is None else m&(fade[box]>.5)
        s.z[box]=np.where(al,base+h,zz); s.n[box]=np.where(al[...,None],n,s.n[box]); s.ramp[box]=np.where(al[...,None,None],mat.ramp,s.ramp[box]); s.k+=1
        for f,v in ((s.met,float(metal)),(s.gls,float(glass)),(s.emi,mat.emit),(s.spc,mat.spec),(s.val,val),(s.cut,g),(s.wear,wear*(1.0 if metal else .35)),(s.id,s.k)): f[box]=np.where(al,v,f[box])
        s.a[box]=np.maximum(s.a[box],al.astype(np.float32)); return s
    def light(s):
        ss=s.ss; z,n,a=s.z,s.n,s.a>0; zf=z*ss; sh=np.zeros_like(z); k=KEY[2]/np.hypot(KEY[0],KEY[1])
        for i in range(1,30):
            q=i*ss; o=ndi.shift(zf,(-KEY[1]*q/np.hypot(*KEY[:2]),-KEY[0]*q/np.hypot(*KEY[:2])),order=0); sh=np.maximum(sh,np.clip((o-zf-q*k*.52)/(4*ss),0,1)*(1-i/40))
        sh=ndi.gaussian_filter(sh,ss*.55); ao=sum(w*np.clip((ndi.gaussian_filter(z,r*ss)-z)/(r*.7),0,1) for r,w in ((1.6,.45),(4.5,.6),(11,.6))); ao=np.clip(ao*1.2,0,.94)
        dot=lambda l:np.clip((n*l).sum(-1),0,1); key,fill,rim=dot(KEY)*(1-sh*.9),dot(FILL),dot(RIM); sp=dot(norm(KEY+np.array([0,0,1])))*(1-sh)
        R=2*n[...,2:3]*n-np.array([0,0,1],np.float32); up=-R[...,1]*.75-R[...,0]*.42+(s.noise(6,3,21,3)-.5)*.16
        # what the metal reflects: a bright sky, a dark horizon, warm ground
        env=.10+.95*np.clip(up*1.15,0,1)**1.25+.26*np.exp(-((up+.62)/.17)**2)-.24*np.exp(-((up+.10)/.15)**2)+.42*np.exp(-((up-.36)/.06)**2)
        Y,X=(np.mgrid[:s.H,:s.W]+.5)/ss; Y-=s.h/2; X-=s.w/2; big=-.11*Y/(s.h*.36)-.05*X/(s.w*.36); big=np.clip(big,-.16,.16)+(s.noise(26,26,41,2)-.5)*.14; r=np.hypot(X,Y); 
        if not s.small: big=big-.16*np.clip((112-r)/20,0,1)*0+.05*np.clip((r-120)/60,0,1)
        vd=.075+.88*key**1.25+.12*fill+.16*rim+s.val*.34+big; vm=.075+.38*key+.66*env*(1-sh*.6)+.07*fill+s.val*.16+big
        inner=np.clip(.5-(n*KEY).sum(-1)*.5,0,1); vg=.17+.36*key+.62*inner**1.2+.22*np.clip(1-n[...,2],0,1)+s.val*.34
        v=np.where(s.met>0,vm,np.where(s.gls>0,vg,vd)); v=v*(1-ao*np.where(s.gls>0,.6,.92))*(1-s.cut*np.where(s.gls>0,.4,.72)); v=v*(1-s.emi)+s.emi*(.50+.45*np.clip(n[...,2]-.35,0,1)+.12*s.val); v=v+s.wear*(.10+.50*key)*(1-ao)
        v=np.clip((v-.5)*1.10+.5,0,1); v=np.clip(v,0,1)*3; i=np.minimum(v.astype(int),2); f=(v-i)[...,None]; I=np.arange(s.H)[:,None],np.arange(s.W)[None]; c=s.ramp[I[0],I[1],i]*(1-f)+s.ramp[I[0],I[1],i+1]*f
        hue=(s.noise(17,17,55,2)-.5)[...,None]; c=c*(1+hue*np.float32([.20,.02,-.22])); e=(1-s.emi*.8)[...,None]; hi=s.ramp[...,3,:]*.5+.5
        c=c+hi*(sp**70*s.spc*1.15+sp**14*s.spc*.10)[...,None]*e
        edge=np.clip(1-n[...,2],0,1)
        c=c+np.float32([.14,.26,.52])*(edge**1.7*fill*np.where(s.met>0,.34,.55)*(1-ao))[...,None]*e+np.float32([.50,.30,.12])*(edge**2*rim*.22*(1-ao)*(1-sh))[...,None]*e
        if (s.emi>0).any():
            em=(s.emi*s.a)[...,None]*s.ramp[...,1,:]; w=sum(np.dstack([ndi.gaussian_filter(em[...,q],r*ss) for q in range(3)])*g for r,g in ((3,.6),(9,.5))); c=c+w*(.3+.7*v[...,None]/3)*(1-s.emi)[...,None]
        i=s.id.astype(np.float32); q=(ndi.maximum_filter(i,3)!=ndi.minimum_filter(i,3))&a; q=np.clip(ndi.gaussian_filter(q.astype(np.float32),ss*.34)*1.3,0,1); c=np.clip(c*(1-(.2 if s.small else .52)*q[...,None]),0,1); s.rgb=c*s.a[...,None]
        o=np.clip(1.5-ndi.distance_transform_edt(~a)/ss,0,1)*(1-s.a)*(.25 if s.small else .85); s.rgb=s.rgb+o[...,None]*np.float32([.014,.013,.019]); s.a=np.maximum(s.a,o)
