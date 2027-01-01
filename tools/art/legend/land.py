"""Landscapes behind the interface: a height map seen from the ground, all of it computed. land(name, W, H) -> picture 0..1, map from above."""
import numpy as np
from functools import lru_cache
from scipy import ndimage as ndi
N=1024
h=lambda s:np.array([int(s[i:i+2],16)/255 for i in (1,3,5)],np.float32)
# sky top, sky low, sun (x, y, color, size), ground low, ground high, rock, trees, tree density, fog, water, hills
B=dict(
 forest=('#3f78b4','#cfe0e4',(.7,.2,'#fff4d0',.05),'#4a6b28','#7c8a3c','#77705e','#2c4a22',.5,'#b4ccd0',None,1),
 night=('#0b1022','#2c3450',(.3,.18,'#d8e0f4',.035),'#2c4234','#40543f','#4c5060','#1a2e2a',.75,'#2a344c',None,1),
 snow=('#5c84b4','#dce8f2',(.25,.24,'#ffffff',.05),'#c8d8e6','#f2f6fa','#6c7686','#4c6a70',.4,'#ccdcea',None,1.5),
 plains=('#4c84c0','#f0dcb0',(.76,.3,'#fff0c0',.06),'#a88c44','#c8a858','#94704c','#66702c',.1,'#e0cca4',None,.7),
 desert=('#5888b8','#f4dcb0',(.3,.2,'#fffbe0',.06),'#d0a868','#e4c484','#a4683c','#6c7434',0,'#ecd4a8',None,.9),
 fire=('#1c0c0c','#9c3814',(.7,.38,'#ff9840',.05),'#2c1c18','#40302a','#38241e','#1c1210',.16,'#6c2c18','lava',1.5),
 coast=('#3478b8','#c8e4ec',(.72,.24,'#ffffff',.05),'#6c8c40','#8ca050','#8c8470','#3c6430',.3,'#b8dae6','water',.8),
 fel=('#101a10','#4c6c24',(.3,.3,'#c8f060',.045),'#2a3018','#3c3c20','#3a382c','#20261a',.5,'#3c5420','fel',1.1),
 arcane=('#241848','#a884cc',(.72,.24,'#f0d8ff',.05),'#4c4468','#6c5c8c','#5c5474','#583c7c',.4,'#8c74b4','water',1.2),
 dusk=('#2c2c54','#e89860',(.62,.4,'#ffd8a0',.06),'#54502c','#70603a','#605048','#2c3220',.45,'#c08860',None,1.2),
 grove=('#10243c','#5c94a0',(.3,.16,'#e8f4ff',.05),'#23483a','#34604a','#44586a','#16382e',.6,'#4c7c88','water',1),
 gold=('#6c8cb0','#fce8b8',(.5,.26,'#fffbe8',.08),'#8c8c3c','#b0a44c','#a09478','#a87c28',.42,'#f0dcac',None,.9))
def fractal(seed,o=8,p=.5,f=4):
    g=np.random.default_rng(seed); a=np.zeros((N,N),np.float32); s=1
    for i in range(o):
        n=min(f*2**i,N); v=g.random((n,n),np.float32); a+=s*(ndi.zoom(np.pad(v,2,'wrap'),(N/n),order=3)[int(2*N/n):int(2*N/n)+N,int(2*N/n):int(2*N/n)+N] if n<N else v); s*=p
    a-=a.min(); return a/a.max()
@lru_cache(2)
def field(name,seed):
    sky,low,sun,g0,g1,rock,tree,dens,fog,liq,hills=B[name]
    z=fractal(seed)**1.7*170*hills; big=fractal(seed+1,3,.5,2); y,x=np.mgrid[:N,:N]
    path=np.abs(x-N/2-60*np.sin(y/90+seed)-20*np.sin(y/37)); flat=1-np.exp(-(path/125.)**2); z=z*(.1+.9*flat)*(.5+big)
    level=None
    if liq: level=np.quantile(z,.3 if liq=='water' else .2); z=np.maximum(z,level)
    n=fractal(seed+2,7,.75,32); c=h(g0)+(h(g1)-h(g0))*np.clip(n*1.6-.3,0,1)[...,None]; sl=np.hypot(*np.gradient(z)); r=np.clip((sl-.9)/.7,0,1)[...,None]; c=c*(1-r)+h(rock)*(.7+.6*n[...,None])*r
    dirt=np.exp(-(path/7.)**2)[...,None]*(0 if liq else .75); c=c*(1-dirt)+(h(rock)*.6+h(g1)*.4)*dirt
    shine=np.zeros((N,N),np.float32)
    if liq:
        w=(z<=level+.05)&(path>9 if liq!='water' else True); col={'water':h('#204860'),'lava':h('#ff6418'),'fel':h('#6cd028')}[liq]
        m=fractal(seed+5,6,.6,24)[...,None]; crust=np.clip((m-.5)*7,0,1) if liq!='water' else 0*m
        c[w]=(col*(.55+.6*n[...,None])*(1-crust)+h('#1c1210')*crust)[w]; shine[w]=1 if liq!='water' else .5
    gz,gx=np.gradient(z); lit=np.clip(.62+(-gx*.55+-gz*.25)/np.sqrt(1+gx**2+gz**2)*.8,.25,1.25)[...,None]; c=c*np.where(shine[...,None]>0,1,lit)
    # where trees stand: x, y, height, brightness, kind
    g=np.random.default_rng(seed+3); tr=[]
    for _ in range(int(5200*dens)):
        tx,ty=g.integers(0,N,2)
        if path[ty,tx]<20 or sl[ty,tx]>1.2 or (level is not None and z[ty,tx]<=level+.6) or big[ty,tx]<.36: continue
        tr.append((tx,ty,g.uniform(9,19),g.uniform(.75,1.2),g.integers(0,4)))
    return z,c.clip(0,1).astype(np.float32),shine,tr
@lru_cache(None)
def tree(round_,kind):
    """A tree of 192 x 256: shade, how solid."""
    g=np.random.default_rng(kind+10*round_); w,H_=192,256; a=np.zeros((H_,w),np.float32); s=np.zeros((H_,w),np.float32); Y,X=np.mgrid[:H_,:w].astype(np.float32); cx=w/2
    m=(abs(X-cx)<4+3*(Y/H_)**6)&(Y>(120 if round_ else 40)); a[m]=1; s[m]=.35-.12*(X[m]-cx)/8
    if round_:
        for i in range(260):
            t=g.uniform(0,2*np.pi); q=g.uniform(0,1)**.5; x,y=cx+np.cos(t)*70*q,92+np.sin(t)*62*q; R=g.uniform(8,19); m=(X-x)**2+((Y-y)*1.2)**2<R*R*(.7+.3*np.sin(6*np.arctan2(Y-y,X-x)+i))
            a[m]=1; s[m]=(.5+.55*(1-(y-30)/130)+.3*(x-cx)/70+g.uniform(-.14,.14)-.018*(Y[m]-y))
    else:
        for i in range(17):
            y=14+i*12.6; R=6+i*4.6*g.uniform(.85,1.12)
            for k in range(int(12+i*3)):
                u=g.uniform(-1,1); x1=cx+u*R; dy=abs(u)*R*.42+g.uniform(0,10); n=int(abs(u)*R)+6
                for f in np.linspace(0,1,n): px,py=cx+(x1-cx)*f,y+dy*f**1.4; w_=(1-f)*5+1.6; x0,y0=int(px-w_),int(py-w_*.6); q=np.s_[max(y0,0):int(py+w_)+1,max(x0,0):int(px+w_)+1]; a[q]=1; s[q]=.42+.36*u+.3*f+g.uniform(-.05,.05)+.12*(1-i/17)
    a=ndi.gaussian_filter(a,.9); s=ndi.gaussian_filter(s,.8); return s,a
ROUND=('gold','plains','coast','dusk','grove')
def land(name,W,H,seed=3):
    sky,low,sun,_,_,_,tree_,_,fog,liq,hills=B[name]; z,c,shine,tr=field(name,seed); hor=int(H*.4); Y,X=np.mgrid[:H,:W].astype(np.float32); t=np.clip(Y/(hor*1.08),0,1)[...,None]**1.3
    im=h(sky)*(1-t)+h(low)*t
    f=ndi.zoom(fractal(seed+9,7,.55,3)[:400,:N],(H/400,W/N),order=1)[:H,:W]; cl=np.clip((f-.46)*3.2,0,1)[...,None]*(1-.55*t)*.55; im=im*(1-cl)+(h(low)*.55+.45*h(sun[2]))*cl
    d=np.hypot(X-sun[0]*W,Y-sun[1]*H)/H; im+=h(sun[2])*(np.clip((sun[3]-d)/.004,0,1)*.9+np.exp(-d/.13)*.45)[...,None]
    if name in ('night','grove','arcane'):
        g=np.random.default_rng(1); s=g.random((H,W))>.9996; im+=ndi.gaussian_filter(s.astype(np.float32),.7)[...,None]*5*(1-t)
    # march outward: the first distance at which the land covers a row of the screen
    D=np.cumsum(1.0012**np.arange(2600)*.16)+1.2; D=D[D<620]; px,pz=N/2+60*np.sin(40/90+seed)+20*np.sin(40/37),40.; eye=ndi.gaussian_filter(z,6)[int(pz),int(px)%N]+7.5
    a=(np.arange(W)+.5-W/2)/H*1.15; foc=H*.87
    xx=px+a[None]*D[:,None]; zz=pz+D[:,None]; zz=np.broadcast_to(zz,xx.shape); hh=ndi.map_coordinates(z,[zz%N,xx%N],order=1,mode='grid-wrap'); row=hor-(hh-eye)*foc/D[:,None]; top=np.minimum.accumulate(row,0); deep=np.full((H,W),1e9,np.float32)
    smooth=ndi.gaussian_filter(c,(.6,.6,0))
    out=im.copy(); far=h(fog)
    for x in range(W):
        k=np.searchsorted(-top[:,x],-np.arange(H,dtype=np.float32)-.5); on=k<len(D); k=k[on]; at=[zz[k,x]%N,xx[k,x]%N]; q=np.stack([ndi.map_coordinates(smooth[...,i],at,order=1,mode='grid-wrap') for i in range(3)],-1); sh=ndi.map_coordinates(shine,at,order=1,mode='grid-wrap')[:,None]
        if liq=='water': # it mirrors the sky, more so far away, with small waves
            wv=np.sin(at[0]*5.1+2*np.sin(at[1]*2.3))*np.sin(at[1]*3.7+at[0]*1.3); f=np.clip(.12+D[k]/130,0,.75)[:,None]*sh*2; q=q*(1-f)+(h(low)*.8+h(sky)*.2)*f*(1+.13*wv[:,None]*np.exp(-D[k]/60)[:,None])
        u=np.exp(-(D[k]/330)**1.5)[:,None]; w_=q*u+far*(1-u); out[on,x]=np.maximum(w_,q*.8*np.clip(sh*2-1,0,1)); deep[on,x]=D[k]
    L=[]
    for tx,ty,th,b,kd in tr:
        for oy in (0,N):
            dz=(ty+oy)-pz; dx=(tx-px+N/2)%N-N/2
            if 16<dz<560 and abs(dx)<dz*1.3: L.append((dz,dx,ty,tx,th,b,kd))
    for dz,dx,ty,tx,th,b,kd in sorted(L,reverse=True):
        s_,a_=tree(name in ROUND,int(kd)); hpx=th*foc/dz; wpx=hpx*.75
        if hpx<3: continue
        X0,Y1=dx/dz*H/1.15+W/2,hor-(z[ty,tx]-.5-eye)*foc/dz; x0,x1,y0,y1=int(X0-wpx/2),int(X0+wpx/2)+1,int(Y1-hpx),int(Y1)+1; xa,xb,ya,yb=max(x0,0),min(x1,W),max(y0,0),min(y1,H)
        if xa>=xb or ya>=yb: continue
        k=256/hpx; yy_,xx_=np.mgrid[ya:yb,xa:xb]; at=[(yy_-Y1+hpx)*k,(xx_-X0+wpx/2)*k]; sm=max(0,k*.45-.5)
        A_=ndi.map_coordinates(ndi.gaussian_filter(a_,sm) if sm else a_,at,order=1); S_=ndi.map_coordinates(ndi.gaussian_filter(s_,sm) if sm else s_,at,order=1)
        A_=A_*(deep[ya:yb,xa:xb]>dz-3); u=np.exp(-(dz/330)**1.5); q=h(tree_)*(S_*1.45*b).clip(.15,2.3)[...,None]*u+far*(1-u); out[ya:yb,xa:xb]=out[ya:yb,xa:xb]*(1-A_[...,None])+q*A_[...,None]
    # grain of the near ground, a soft lens, light from the sun, darker edges
    g=np.random.default_rng(2); n=ndi.gaussian_filter(g.random((H,W)),(.7,.5))-.5; near=np.clip((Y-H*.55)/(H*.45),0,1); out*=1+(n*1.3*near)[...,None]
    out=ndi.gaussian_filter(out,(1.1,1.1,0)); out+=h(sun[2])*(np.exp(-d/.35)*.13)[...,None]
    v=1-.38*np.clip(np.hypot((X/W-.5)*1.25,(Y/H-.5)*1.1)-.25,0,1)[...,None]; top_=c[:700,162:862]
    return (out*v).clip(0,1).astype(np.float32),c
if __name__=='__main__':
    from PIL import Image; import sys
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(6) as p: R=list(p.map(land,B,[960]*12,[540]*12,range(3,15)))
    o=Image.new('RGB',(1920,1440))
    for i,(a,_) in enumerate(R): o.paste(Image.fromarray(np.uint8(a*255)).resize((640,360)),(i%3*640,i//3*360))
    o.save(sys.argv[1])
