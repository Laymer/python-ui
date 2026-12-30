"""Living art: one slow movement for each specialization, on the figures at both ends of the action bar.
living(spec, caps) -> (picture 256 x 128, layers). Left 128: the glowing parts of the figure at half size. Right: four motifs of 64.
Layers for the left figure in its pixels (256 x 256); the right one is its mirror image.
  G(x, y, w, h, seconds, delay, wait, peak)                       a part of the glow swells and fades
  M(cell, x, y, size, dx, dy, seconds, delay, wait, peak, spin, add)   a motif appears, moves and fades"""
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
S=8
def G(x,y,w,h,t,delay=0,wait=0,peak=.6): return dict(cell=0,x=x,y=y,w=w,h=h,dx=0,dy=0,t=t,delay=delay,wait=wait,peak=peak,spin=0,add=1)
def M(c,x,y,z,dx,dy,t,delay=0,wait=0,peak=.8,spin=0,add=1):
    if z<40: z=round(z*1.5) # a small motif has to be seen at the size of the action bar
    return dict(cell=c,x=round(x-z/2,1),y=round(y-z/2,1),w=z,h=z,dx=dx,dy=dy,t=t,delay=delay,wait=wait,peak=peak,spin=spin,add=add)
rgb=lambda h:tuple(int(h[i:i+2],16) for i in (1,3,5))
# ---- motifs, 64 x 64
def pic(draw,blur=0,halo=None,k=.6,r=4):
    if halo and max(rgb(halo))>60: halo=None # a dark edge yes, a glow no
    im=Image.new('RGBA',(64*S,64*S),(0,0,0,0)); draw(ImageDraw.Draw(im),lambda *p:[(x*S,y*S) for x,y in p]); im=im.resize((64,64),Image.LANCZOS)
    if blur: im=im.filter(ImageFilter.GaussianBlur(blur))
    a=np.asarray(im).astype(float)
    if halo:
        g=np.asarray(im.getchannel('A').filter(ImageFilter.GaussianBlur(r))).astype(float)/255*k; A=a[...,3]/255; O=A+g*(1-A)
        a=np.dstack([(a[...,:3]*A[...,None]+np.array(rgb(halo))*(g*(1-A))[...,None])/np.maximum(O,1e-4)[...,None],O*255])
    y,x=np.mgrid[0:64,0:64]+.5-32; a[...,3]*=np.clip((31-np.maximum(abs(x),abs(y)))/3,0,1); return a
def mote(c,w='#ffffff',r=5): return pic(lambda d,p:(d.ellipse([*p((32-r,32-r),(32+r,32+r))],fill=rgb(c)+(255,)),d.ellipse([*p((32-r*.5,32-r*.5),(32+r*.5,32+r*.5))],fill=rgb(w)+(255,))),1.4,c,.9,7)
def star(c,w='#ffffff',l=26):
    def f(d,p):
        for a in range(4):
            t=a*np.pi/2; u=np.array([np.cos(t),np.sin(t)]); v=np.array([-u[1],u[0]]); e=l if a%2 else l*.62; o=np.array([32,32]); d.polygon(p(tuple(o+u*e),tuple(o+v*2.6),tuple(o-v*2.6)),fill=rgb(w)+(255,))
        d.ellipse([*p((28.5,28.5),(35.5,35.5))],fill=rgb(w)+(255,))
    return pic(f,.5,c,.9,5)
def drop(c,w): return pic(lambda d,p:(d.polygon(p((32,12),(25,32),(39,32)),fill=rgb(c)+(255,)),d.ellipse([*p((23,27),(41,47))],fill=rgb(c)+(255,)),d.ellipse([*p((27,32),(32,39))],fill=rgb(w)+(230,))),.4,c,.5,5)
def puff(c,seed,k=.55):
    r=np.random.RandomState(seed); y,x=np.mgrid[0:64,0:64]+.5-32; a=np.zeros((64,64))
    for _ in range(9):
        t,q=r.uniform(0,2*np.pi),r.uniform(0,12); s=r.uniform(5,9); a+=np.exp(-((x-q*np.cos(t))**2+(y-q*np.sin(t)*.8)**2)/(2*s*s))*r.uniform(.3,.7)
    n=np.asarray(Image.fromarray(np.uint8(r.rand(12,12)*255)).resize((64,64),Image.BICUBIC)).astype(float)/255
    a=np.clip(a*k*(.55+.9*n),0,1)*np.clip((30-np.hypot(x,y))/12,0,1); return np.dstack([np.full((64,64,3),rgb(c),float)*(.8+.4*n[...,None]),a*255])
def leaf(c,m): return pic(lambda d,p:(d.polygon(p((32,10),(41,22),(43,34),(32,54),(21,34),(23,22)),fill=rgb(c)+(255,)),d.line(p((32,14),(32,58)),fill=rgb(m)+(255,),width=2*S)),.5,'#081008',.5,2)
def feather(c,m): return pic(lambda d,p:(d.polygon(p((32,6),(39,16),(40,34),(35,50),(29,50),(24,34),(26,16)),fill=rgb(c)+(255,)),d.line(p((32,8),(32,60)),fill=rgb(m)+(255,),width=int(1.8*S)),d.line(p((40,30),(33,38)),fill=(0,0,0,160),width=S)),.5,'#201000',.4,2)
def ember(c,w): return pic(lambda d,p:(d.polygon(p((32,20),(37,32),(32,42),(27,32)),fill=rgb(c)+(255,)),d.polygon(p((32,27),(34.4,33),(32,39),(29.6,33)),fill=rgb(w)+(255,))),.6,c,1,6)
def flake(c):
    def f(d,p):
        for a in range(6):
            t=a*np.pi/3; u=np.array([np.cos(t),np.sin(t)]); o=np.array([32,32.]); d.line(p(tuple(o),tuple(o+u*17)),fill=rgb(c)+(255,),width=int(2.4*S))
            for e in (-1,1): v=np.array([np.cos(t+e*.9),np.sin(t+e*.9)]); d.line(p(tuple(o+u*9),tuple(o+u*9+v*6)),fill=rgb(c)+(255,),width=int(1.8*S))
    return pic(f,.4,'#80c0ff',.6,4)
def ring(c): return pic(lambda d,p:(d.ellipse([*p((20,20),(44,44))],outline=rgb(c)+(235,),width=int(2.2*S)),d.ellipse([*p((26,25),(31,30))],fill=(255,255,255,235))),.5,c,.5,4)
def soul(c,w): return pic(lambda d,p:(d.polygon(p((24,24),(22,36),(26,46),(23,58),(31,50),(38,54),(37,42),(41,34),(40,24)),fill=rgb(c)+(190,)),d.ellipse([*p((22,12),(42,34))],fill=rgb(c)+(235,)),d.ellipse([*p((26,20),(30.5,26))],fill=(12,4,24,255)),d.ellipse([*p((33.5,20),(38,26))],fill=(12,4,24,255)),d.ellipse([*p((30,28),(34,32))],fill=(12,4,24,255))),1,w,.7,6)
def streak(c): return pic(lambda d,p:d.polygon(p((32,4),(35.4,32),(32,60),(28.6,32)),fill=(255,255,255,255)),1.4,c,.9,5)
NO=np.zeros((64,64,4))
# ---- which pixels of the figure glow: hue from, to (0..1), least saturation and brightness
VEN=(.2,.32,.6,.55); AMB=(.05,.14,.75,.6); FEL=(.24,.38,.55,.5); FIRE=(0,.14,.8,.6); VIO=(.7,.88,.3,.6); ICE=(.47,.6,.25,.7); SEA=(.45,.54,.45,.65); RED=(.97,1.03,.8,.65)
L=dict(
 ROGUE_ASSASSINATION=(VEN,[drop('#90f020','#f0ffc0')],[M(1,140,186,24,0,36,2.6,0,5.4,.95),M(1,167,204,26,0,34,2.6,2.7,5.4,.95),M(1,202,182,24,0,38,2.6,5.2,5.4,.95),G(100,0,146,150,5,1,2,.4)]),
 ROGUE_COMBAT=(AMB,[star('#ffc040','#fff4c0')],[M(1,163,199,30,0,0,1.5,0,6,.95,40),M(1,184,221,34,0,0,1.5,2,6,.95,40),M(1,206,201,28,0,0,1.5,4,6,.95,40),M(1,184,96,30,0,0,1.5,5.6,6,.8,40)]),
 ROGUE_SUBTLETY=(RED,[puff('#181014',3,1.5),puff('#5c1014',5,1),feather('#1c1b28','#7c1018')],[M(3,196,196,26,-22,34,6,1,7,.9,-120,0),M(3,150,176,22,-26,56,7,6.5,6,.9,140,0),M(1,140,185,76,-10,-44,7,0,1,.75,20,0),M(2,224,190,72,8,-46,7,2.6,1,.7,-20,0),M(1,184,70,70,6,-34,7,4.4,1,.7,15,0),M(1,196,215,80,14,-26,7,5.6,1,.65,-15,0)]),
 DRUID_BALANCE=(ICE,[star('#a8c0ff')],[M(1,123,182,46,0,0,3,0,5,.8,20),M(1,101,68,26,0,0,3,2,5,.85,20),M(1,222,184,30,0,0,3,4,5,.85,20),M(1,232,74,22,0,0,3,5.6,5,.85,20)]),
 DRUID_FERAL=(AMB,[puff('#8c7c68',7,.6),puff('#6c5c50',9,.6)],[M(1,140,222,84,34,-6,8,0,0,.5,0,0),M(2,214,226,84,-34,-8,8,3.6,0,.5,0,0),G(180,46,38,42,4,0,4,.7),G(136,154,80,80,4,4,4,.5)]),
 DRUID_RESTORATION=(FEL,[leaf('#38b468','#b8f0b0'),mote('#58f0a8',r=4)],[M(1,112,104,22,16,84,7,0,2,.95,150,0),M(1,206,106,20,-20,88,7.6,3,2,.95,-170,0),M(1,160,100,18,26,96,7,6,2,.95,140,0),M(2,132,150,22,10,-34,6,1.5,2,.7),M(2,196,158,20,-10,-36,6,5,2,.7)]),
 HUNTER_BEASTMASTERY=(AMB,[streak('#d8e8ff'),mote('#ffb030')],[M(1,113,16,54,4,64,2.4,0,6,.75),M(1,232,16,54,-4,64,2.4,1.2,6,.75),G(150,125,52,52,5,2.4,3.4,.5)]),
 HUNTER_MARKSMANSHIP=(ICE,[mote('#70e0ff',r=5)],[M(1,232,127,34,-130,0,2.4,0,6,.95),G(78,100,72,54,2.4,2,6,.7),G(200,10,46,236,1.4,0,7,.5)]),
 HUNTER_SURVIVAL=(VEN,[mote('#c0f030',r=3.4)],[M(1,126,120,26,22,-38,6,0,1.5,.85),M(1,222,190,24,-26,-30,6.6,2.2,1.5,.85),M(1,140,206,22,-18,-34,6,4.2,1.5,.8),G(160,14,40,112,5,0,2.5,.5)]),
 MAGE_ARCANE=(VIO,[mote('#c878ff',r=4)],[G(78,24,170,76,4,0,2,.55),G(78,100,170,86,4,2,2,.55),G(110,184,106,64,4,4,2,.5),M(1,96,120,26,30,-66,4.4,1,1.6,.8),M(1,238,142,26,-34,44,4.4,3.6,1.6,.8)]),
 MAGE_FIRE=(FIRE,[ember('#ff7018','#ffe890')],[M(1,150,60,24,-8,-44,3.4,0,1.8,.95,25),M(1,212,74,22,10,-48,3.8,1.2,1.8,.95,-25),M(1,186,170,22,16,-50,3.8,2.6,1.8,.9,20),M(1,118,196,20,-6,-40,3.4,3.6,1.8,.9,-20),G(150,40,90,110,2.6,0,.6,.35)]),
 MAGE_FROST=(ICE,[flake('#e8f8ff')],[M(1,112,34,18,8,120,8,0,.6,.9,90),M(1,148,16,14,-8,130,9,2.4,.6,.85,-90),M(1,202,24,16,10,120,8.4,4.4,.6,.9,80),M(1,232,48,18,-10,110,8,6.4,.6,.9,-80)]),
 PRIEST_DISCIPLINE=(VIO,[mote('#e0d0ff',r=5)],[M(1,173,214,34,0,-96,3.6,0,5,.9),M(1,173,124,110,0,0,4,3,4.6,.5)]),
 PRIEST_HOLY=(AMB,[mote('#fff0b0',r=4)],[M(1,146,172,26,-6,-48,4.6,0,1.6,.9),M(1,174,170,30,2,-54,4.8,1.6,1.6,.9),M(1,203,172,24,6,-46,4.6,3.2,1.6,.9),M(1,174,176,96,0,0,5,0,1.4,.35)]),
 PRIEST_SHADOW=(VIO,[mote('#c040f0','#f0c0ff',3.4),puff('#381858',11,.6)],[M(1,104,64,26,44,36,4.4,0,1.6,.85),M(1,236,58,26,-40,40,4.4,2,1.6,.85),M(1,118,212,24,34,-52,4.4,3.8,1.6,.85),M(2,174,196,96,0,-20,7,0,1,.5,0,0)]),
 PALADIN_HOLY=(AMB,[mote('#ffe8b0',r=6)],[M(1,144,34,40,0,0,2.4,0,5,.85),M(1,203,34,40,0,0,2.4,1.8,5,.85),M(1,203,136,40,0,0,2.4,3.6,5,.85),M(1,144,136,40,0,0,2.4,5.4,5,.85),M(1,173,84,70,0,0,3.4,.5,4,.4)]),
 PALADIN_PROTECTION=(ICE,[mote('#60c8ff')],[G(122,74,22,26,2,0,6,.95),G(203,74,24,26,2,1.4,6,.95),G(200,142,24,26,2,2.8,6,.95),G(129,142,22,26,2,4.2,6,.95),G(146,92,56,54,2.6,5.6,5.4,.6)]),
 PALADIN_RETRIBUTION=(FIRE,[feather('#f0b840','#fff0b0')],[M(1,98,120,24,14,92,7,0,2,.95,110,0),M(1,232,124,22,-14,90,7.4,3.4,2,.95,-120,0),G(134,8,38,130,1.7,0,.3,.45),G(176,8,38,130,1.9,.6,.2,.45)]),
 WARLOCK_AFFLICTION=(VIO,[soul('#a050f0','#c888ff')],[M(1,96,216,34,18,-70,7,0,2.4,.75,12),M(1,222,140,30,-16,-66,7,3.4,2.4,.7,-12),M(1,156,232,28,-16,-60,7,6,2.4,.7,10),G(68,36,112,48,5,0,3,.55)]),
 WARLOCK_DEMONOLOGY=(FEL,[ember('#58f020','#e8ffb0')],[G(88,176,80,72,1.7,0,.3,.5),G(168,176,78,72,2,.7,.2,.5),M(1,116,190,22,-6,-56,3.8,0,2.2,.9,20),M(1,176,216,20,4,-40,3.6,1.8,2.2,.85,-20),M(1,232,186,22,6,-58,3.8,3.4,2.2,.9,20)]),
 WARLOCK_DESTRUCTION=(FIRE,[NO],[G(100,196,146,58,3,0,2.8,.65),G(100,122,146,76,3,1,2.8,.65),G(100,52,146,72,3,2,2.8,.6),G(100,0,146,54,3,3,2.8,.45)]),
 SHAMAN_ELEMENTAL=(ICE,[puff('#b0d8ff',13,.8)],[G(104,176,44,46,.5,0,7,.9),G(104,176,44,46,.7,.6,6.8,.7),G(212,176,34,46,.5,3.6,7,.9),M(1,128,140,90,0,0,.9,.1,6.6,.5),M(1,214,138,84,0,0,.9,3.7,6.6,.5),M(1,176,228,96,0,0,1.2,6,6.3,.4)]),
 SHAMAN_ENHANCEMENT=(ICE,[NO],[G(98,90,42,164,1.3,0,.3,.5),G(208,90,38,164,1.6,.4,.1,.5),G(112,0,40,30,.6,2,4,.8),G(200,0,40,30,.6,4,4,.8)]),
 SHAMAN_RESTORATION=(SEA,[ring('#70f0f0'),drop('#48e8e8','#f0ffff')],[M(1,146,206,20,-6,-64,5.4,0,1.4,.85,0,1),M(1,204,204,18,8,-70,5.8,2,1.4,.85,0,1),M(1,178,196,15,4,-62,5.2,4,1.4,.8,0,1),M(2,121,116,20,0,40,2.4,1,5,.9),M(2,227,116,20,0,40,2.4,4.6,5,.9),G(112,0,126,136,5,0,1.8,.4)]),
 WARRIOR_ARMS=((.66,.76,.3,.6),[mote('#a090ff',r=5)],[M(1,182,29,44,0,0,2.2,0,5.6,.8),M(1,182,69,48,0,0,2.2,1.1,5.6,.8),G(172,86,22,18,2.2,2.2,5.6,.95),G(172,103,22,20,2.2,3.3,5.6,.95),G(136,120,96,24,2.2,4.4,5.6,.8)]),
 WARRIOR_FURY=(RED,[ember('#f02818','#ffb890'),mote('#ff3020')],[G(146,40,32,36,.8,0,2.6,.9),G(146,40,32,36,1,.9,2.4,.7),G(146,104,34,36,.8,0,2.6,.9),G(146,104,34,36,1,.9,2.4,.7),M(2,186,218,52,0,0,.8,0,2.6,.8),M(2,186,218,52,0,0,1,.9,2.4,.6),M(1,120,90,20,-22,-34,3,.4,2.8,.9,30),M(1,150,196,20,-14,-44,3.2,2.4,2.6,.9,-30)]),
 WARRIOR_PROTECTION=((.03,.12,.7,.45),[mote('#ff8820',r=6)],[G(118,84,126,150,5,0,1.4,.8),M(1,183,71,56,0,0,5,0,1.4,.5)]),
)
def glow(caps,sel):
    a=np.asarray(caps.convert('RGBA').crop((0,0,256,256))).astype(float)/255; c=a[...,:3]; v=c.max(-1); m=c.min(-1); s=(v-m)/np.maximum(v,1e-6); d=np.maximum(v-m,1e-6); r,g,b=c[...,0],c[...,1],c[...,2]
    h=np.where(v==r,((g-b)/d)%6,np.where(v==g,(b-r)/d+2,(r-g)/d+4))/6; lo,hi,ls,lv=sel; h=np.where(h<lo-1e-9,h+1,h) if hi>1 else h
    on=np.clip((s-ls)/.12,0,1)*np.clip((v-lv)/.12,0,1)*(h>=lo)*(h<=hi)*a[...,3]
    M_=Image.fromarray(np.uint8(on*255)); soft=np.asarray(M_.filter(ImageFilter.GaussianBlur(5))).astype(float)/255; core=np.asarray(M_.filter(ImageFilter.GaussianBlur(.8))).astype(float)/255
    w=np.maximum(on,.0)[...,None]; mean=(c*w).sum((0,1))/max(w.sum(),1); mean=mean/mean.max(); A=np.clip(core*.75+soft*.8,0,1); C=mean*.75+.25*np.where(on[...,None]>.2,c,mean)
    y,x=np.mgrid[0:256,0:256]+.5; A*=np.clip((np.minimum(np.minimum(x,256-x),np.minimum(y,256-y))-2)/8,0,1)
    im=np.dstack([C,A]); q=im.reshape(128,2,128,2,4); al=q[...,3:]; o=al.mean((1,3)); return np.dstack([(q[...,:3]*al).sum((1,3))/np.maximum(al.sum((1,3)),1e-6),o])*255
SOLID={'drop','puff','leaf','feather','flake','ring','soul','ember'} # things that move. Lights (mote, star, streak, the glow of the figure) are not used: the user wants no glow
KIND={k:[n for n in v] for k,v in {
 'ROGUE_ASSASSINATION':['drop'],'ROGUE_SUBTLETY':['puff','puff','feather'],'DRUID_FERAL':['puff','puff'],'DRUID_RESTORATION':['leaf','mote'],'MAGE_FIRE':['ember'],'MAGE_FROST':['flake'],'PRIEST_SHADOW':['mote','puff'],'PALADIN_RETRIBUTION':['feather'],
 'WARLOCK_AFFLICTION':['soul'],'WARLOCK_DEMONOLOGY':['ember'],'SHAMAN_ELEMENTAL':['puff'],'SHAMAN_RESTORATION':['ring','drop'],'WARRIOR_FURY':['ember','mote']}.items()}
def living(spec,caps):
    sel,motifs,layers=L[spec]; layers=[dict(l,add=0) for l in layers if l['cell'] and KIND.get(spec,['mote']*4)[l['cell']-1] in SOLID]; im=np.zeros((128,256,4)); 
    if any(l['cell']==0 for l in layers): im[:,:128]=glow(caps,sel)
    for i,m in enumerate(motifs): y,x=i//2*64,128+i%2*64; im[y:y+64,x:x+64]=m
    return Image.fromarray(np.uint8(np.clip(im,0,255)),'RGBA'),layers
def cellbox(l):
    if l['cell']==0: return (l['x']/2,l['y']/2,(l['x']+l['w'])/2,(l['y']+l['h'])/2)
    i=l['cell']-1; return (128+i%2*64,i//2*64,192+i%2*64,64+i//2*64)
def frame(caps,im,layers,time,k=1.0):
    """The left figure at a moment, as the game mixes it."""
    b=np.asarray(caps.crop((0,0,256,256))).astype(float); B=np.dstack([np.full((256,256,3),(60,64,58),float)]); A=b[...,3:]/255; B=B*(1-A)+b[...,:3]*A
    for l in layers:
        u=(time-l['delay'])%(l['t']+l['wait']) if time>=l['delay'] else 99
        if u>l['t']: continue
        p=u/l['t']; e=lambda q:q*q*(3-2*q); al=l['peak']*k*(e(min(1,p/.35)) if p<.35 else e(min(1,(1-p)/.35)))
        t=im.crop(tuple(int(round(v)) for v in cellbox(l))).resize((max(1,round(l['w'])),max(1,round(l['h']))),Image.BILINEAR)
        if l['spin']: t=t.rotate(-l['spin']*p,Image.BILINEAR)
        x,y=round(l['x']+l['dx']*p),round(l['y']+l['dy']*p); c=Image.new('RGBA',(256,256)); c.paste(t,(x,y)); c=np.asarray(c).astype(float); a=c[...,3:]/255*al
        B=np.clip(B+c[...,:3]*a,0,255) if l['add'] else B*(1-a)+c[...,:3]*a
    return Image.fromarray(np.uint8(B))
