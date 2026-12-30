"""The light of 2.0, for every class: rim light, deep creases, crisp highlights, worn edges. Replaces Canvas.add and finish."""
import numpy as np
from scipy import ndimage as ndi
from pyart import render
from pyart.render import Canvas, LIGHT, rgb
RIM=np.array([.74,.42,.38]); RIM/=np.linalg.norm(RIM); COLD=rgb('#7f9cd8')
METAL=('hammer','brushed'); half=LIGHT+np.array([0,0,1]); half/=np.linalg.norm(half); old_finish=Canvas.finish
def add(self,shape,mat,bevel=6,outline=1.3,shadow=.55,engrave=(),ewidth=1.6,raise_=1.0,fade=None):
    ss,pad=self.ss,14*self.ss; box=self.region(shape,pad)
    if not box: return self
    m=self.raster(shape,box)
    if not m.any(): return self
    if shadow:   # a tight dark one and a wide soft one: the part lifts off
        f=m.astype(np.float32); sh=np.maximum(ndi.gaussian_filter(ndi.shift(f,(1.6*ss,1.1*ss),order=0),1.1*ss)*min(1,shadow*1.25),ndi.gaussian_filter(ndi.shift(f,(4*ss,2.8*ss),order=0),3.4*ss)*shadow*.95)*(1 if fade is None else fade[box])
        self.rgb[box]*=(1-sh*(self.a[box]>0))[...,None]
    d=ndi.distance_transform_edt(np.pad(m,1))[1:-1,1:-1].astype(np.float32)/ss; t=np.clip(d/bevel,0,1)
    h=np.sqrt(np.clip(1-(1-t)**2,0,1))*bevel*.95*raise_; bump,val=(v[box] for v in self.texture(mat)); solid=not mat.emit and mat.tex!='smoke'
    h=h+bump*mat.amt*(1.5 if solid else 1.1); g=0
    if len(engrave): g=self.lines(engrave,ewidth,box); h=h-g*2.6
    h=ndi.gaussian_filter(h,ss*.42); gy,gx=np.gradient(h,1/ss); nz=1/np.sqrt(gx**2+gy**2+1)
    dot=lambda L:np.clip((-gx*L[0]-gy*L[1]+L[2])*nz,0,1)
    diff=dot(LIGHT); s=dot(half); spec=(s**34*1.15+s**9*.16)*mat.spec; y=np.linspace(.09,-.12,m.shape[0],dtype=np.float32)[:,None]
    v=diff*.86-.04+val*mat.amt*.3+y-g*.4
    if solid: v=v*(.62+.38*np.clip(d/(bevel*.55),0,1))
    if mat.emit: v=v*(1-mat.emit)+mat.emit*(.4+.6*np.clip(d/max(1,d.max()),0,1)**.8+val*.12)
    v=np.clip(v,0,1)*3; i=np.minimum(v.astype(int),2); f=np.clip((v-i-.5)*1.5+.5,0,1)[...,None]; col=mat.ramp[i]*(1-f)+mat.ramp[i+1]*f
    if solid:
        lum=col.mean(-1,keepdims=True); col=lum+(col-lum)*1.18
        rim=dot(RIM)**5*np.clip(1-d/(bevel*.9+1.5),0,1)*np.clip(d/1.1,0,1); col=col+rim[...,None]*(mat.ramp[3]*.45+COLD*.3)*.75
        if mat.tex in METAL: col=col+(np.exp(-((d-1.9)/.8)**2)*np.clip(.35+self.noise(7,7,31,2)[box],0,1)*np.clip(diff*1.5-.45,0,1))[...,None]*mat.ramp[3]*.5
    col=col+spec[...,None]*(mat.ramp[3]*.65+.4)
    if outline: col=col*(np.clip(d/outline,0,1)[...,None]*.88+.12)
    al=m.astype(np.float32)*mat.alpha
    if mat.tex=='smoke': al*=np.clip(d/(bevel*1.6),0,1)*np.clip(.62+val*.75,0,1)
    if fade is not None: al*=fade[box]
    al3=al[...,None]; self.rgb[box]=np.clip(col,0,1)*al3+self.rgb[box]*(1-al3); self.a[box]=al+self.a[box]*(1-al); return self
def finish(self):
    """Crisper after scaling down, without bright fringes at the edges."""
    a=old_finish(self); al=a[...,3:]; c=a[...,:3]
    for r,k in ((.9,.55),(5,.22)):
        w=ndi.gaussian_filter(al,(r,r,0)); b=ndi.gaussian_filter(c*al,(r,r,0))/np.maximum(w,1e-3); c=np.clip(c+(c-b)*k*np.clip(al*1.2-.2,0,1),0,1)
    return np.dstack([c,al])
Canvas.add,Canvas.finish=add,finish
