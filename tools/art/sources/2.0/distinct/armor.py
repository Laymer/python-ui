"""Fitted plate armor for the dragon around the player's portrait: neck and flank plates that overlap like real barding,
a layered shoulder guard, brow plate, sheathed wing bones, claws, back spikes and tail. armor.py REPO OUT [SPEC ...]
Every spec has its own metal, trim, light, wing color, shape of the plate edges and crest. The dragon stays visible."""
import sys,os,math,types
HERE=os.path.dirname(os.path.abspath(__file__))
if os.path.basename(sys.argv[0])=='armor.py': R,OUT,*ONLY=sys.argv[1:]; sys.path[:0]=[os.path.abspath(R)+'/tools/art']
sys.path.insert(0,HERE)
import numpy as np
from pyart.dress import *
from pyart.render import Mat,Canvas
from pyart.shapes import *
from pyart.growth import emit
from pyart.theme import Pen
M=Mat
# ---- crests: along the neck and on the skull. Base at the origin, about 20 high, leaning left (to the tail)
def fang(p,A): p(taper([(1,3),(-1,-8),(-8,-20)],[10,7,.7]),A.crest,4)
def thorn(p,A): p(poly((-5,3),(-6,-6),(-10,-9),(-5,-11),(-7,-21),(2,-10),(5,3)),A.crest,3,eng=[[(-1,0),(-5,-16)]],ewidth=1)
def fin(p,A): p(poly((-6,3),(-13,-9),(-12,-17),(-3,-13),(4,-6),(6,3)),A.crest,3,eng=[[(-1,2),(-9,-13)],[(2,2),(-3,-10)]],ewidth=1.2)
def plume(p,A):
    for r,l in ((-26,19),(-8,23)): p.to(T(0,3,r))(feather(l,9,-2),A.crest,3,eng=[[(0,-2),(-1,-l*.85)]],ewidth=1)
def leafy(p,A):
    for r,l in ((-34,17),(-6,22)): p.to(T(0,3,r))(leaf(l,11,-2),A.crest,4,eng=[[(0,-2),(-1,-l*.8)]],ewidth=1.1)
def crystal(p,A):
    for x,r,l in ((-4,-30,15),(0,-12,23)): p.to(T(x,3,r))(poly((-4,0),(-4.6,-l*.62),(0,-l),(4.6,-l*.62),(4,0)),A.crest,2.4,eng=[[(0,-1),(0,-l*.9)]],ewidth=1)
def blaze(p,A):
    q=p.to(T(0,3,-14)); q.glow(flame(20,11,-4),A.hex,5,.5); q(flame(24,13,-5),A.crest,4,outline=.8); q(flame(14,7,-3),A.light,2.4,shadow=0,outline=0)
def bolt(p,A): p.glow(poly((-2,3),(-8,-9),(-10,-21)),A.hex,5,.4); p(poly((-5,3),(-9,-9),(-5,-9),(-11,-22),(2,-11),(-2,-10),(4,3)),A.crest,2.4)
def merlon(p,A): p(poly((-7,3),(-9,-13),(-4,-14),(-3.6,-10),(-.6,-10.4),(-1,-14.4),(4,-15),(6,3)),A.crest,3,eng=[[(-7,-5),(5,-6)]],ewidth=1.2)
def wave(p,A): p(taper([(3,4),(4,-7),(-2,-16),(-11,-15),(-12,-8),(-7,-7)],[12,11,8,6,4,1]),A.crest,4,eng=[spline([(2,1),(1,-8),(-4,-13),(-9,-12)],n=6)],ewidth=1.1)
def lash(p,A): p(taper([(2,4),(3,-8),(-5,-16),(-14,-19),(-18,-13)],[10,8,5.6,3.6,.7]),A.crest,3.4)
def ray(p,A):
    for r,l,w in ((-32,17,7),(-10,25,8)): p.to(T(0,3,r))(taper([(0,0),(0,-l*.6),(0,-l)],[w,w*.7,.7],smooth=False),A.crest,3)
# ---- shape of the free edge of a plate: how far it reaches back at t (-1 belly, 1 back)
EDGE=dict(point=lambda t:6.4*(1-abs(t)),round=lambda t:5*math.sqrt(max(0,1-t*t)),leaf=lambda t:7*(1-abs(t))**1.6+1*(1-t*t),square=lambda t:3 if abs(t)<.62 else 0,
 scallop=lambda t:2+3.2*abs(math.cos(math.pi*1.5*t)),jag=lambda t:1.2+6.4*(1-abs((((t+1)*1.25+.25)%1)-.5)*2)*(1 if abs(t)<.7 else .6),flame=lambda t:2+3.4*math.sin((t+1)*math.pi*1.5)**2+2*(t>0)*(1-t),thorn=lambda t:7*max(0,1-abs(t-.35)*1.5)+1)
class Armor(Dress):
    def __init__(self,id,plate,trim,light,cloth,edge,crest,crestm,badge=None):
        self.th=types.SimpleNamespace(id=id); self.g=np.random.default_rng(sum(map(ord,id))); self.cv=Canvas(512,512,3,id+'armor'); self.p=Pen(self.cv,T(2*(OFFSET-128),2*(OFFSET-128),0,2))
        self.plate,self.trim,self.light,self.edge,self.cr,self.crest,self.badge=plate,trim,light,EDGE[edge],crest,crestm,badge
        self.horn=trim if crest in (blaze,bolt,ray) else crestm; self.hex='#%02x%02x%02x'%tuple(int(v*255) for v in light.ramp[1]); self.cloth=Mat(cloth,'cloth',.7,.3,alpha=.72)
    def pl(self,s,s2,b=3.4,eng=(),sh=.6):
        self.p(s,self.trim,2,outline=1.5,shadow=sh); self.p(s2,self.plate,b,shadow=.15,outline=.9,eng=eng,ewidth=1.3)
    def lame(self,a,w,f0,f1,k=1.0,stud=True,ridge=True,cap=0):
        B=lambda da,f:self.body(a+da,INNER+f*(OUTER-INNER)); t=np.linspace(-1,1,37)
        def s(i,g): lo,hi=f0+i,f1-i; return Shape([np.array([B(g-self.edge(u)*k,lo+(u+1)/2*(hi-lo)) for u in t]+[B((w-(g*.8 if cap else 0))+cap*(math.sqrt(max(0,1-u*u*.98))-1),lo+(u+1)/2*(hi-lo)) for u in (t[::-1] if cap else (1,0,-1))])])
        m=(f0+f1)/2; self.pl(s(0,0),s(.085,1.9),eng=[[B(w*.8,m),B(-self.edge(0)*k*.55,m)]] if ridge else ())
        if stud:
            for f in (f0+.17,f1-.17): self.p(circle(*B(w*.42,f),1.25),self.trim,1,shadow=.3,outline=.7)
    def crests(self):
        for a,k in ((338,.66),(349.5,.86),(361,.86),(371.5,.7)): self.cr(self.ring(a,OUTER-3,k,-18),self)
    def wing(self):
        self.p(Shape([np.array(MEMBRANE,float)]),self.cloth,3,shadow=0,outline=0)
        for i in (2,1,0): # the bones in metal, with a joint and a claw
            q=spline(RIBS[i],n=16); n=len(q); self.p(taper(q[:int(n*.97)],[5,4.4,3.4,2.2],smooth=False),self.trim,1.8,shadow=.45,outline=.9); self.p(taper(q[2:int(n*.9)],[2.2,2,1.4,.6],smooth=False),self.plate,1,shadow=0,outline=.3)
        q=spline(RIBS[0],n=20)
        for t in (.62,.47,.32,.17): # plates along the leading edge
            i=int(t*(len(q)-1)); v=q[i-4]-q[i+4]; z=self.at(*q[i],math.degrees(math.atan2(v[0],-v[1])),.9-.35*t)
            z(leaf(-15,11).tf(T(1,-6)) if False else poly((-6,-7),(5,-7),(5.6,3),(0,10),(-6.6,3)),self.trim,1.8,outline=1.4,shadow=.6); z(poly((-4.2,-7),(3.4,-7),(3.8,2.2),(0,6.8),(-4.6,2.2)),self.plate,2.2,shadow=0,outline=.6)
        for i,r in enumerate((192,186,170)): self.at(*RIBS[i][-1],r,.42)(taper([(0,8),(0,-6),(-3,-15)],[8,6,.7]),self.horn,3)
    def spikes(self):
        for q in ([(51,96),(44,102),(39.5,113)],[(62,122),(57,133),(57,146)]): self.p(taper(q,[8.6,6,.8]),self.horn,2.6,outline=1.2)
        self.p(taper([(91,20),(79,16.5),(66,17.5)],[8,6,.8]),self.horn,2.6,outline=1.2)
    def flank(self):
        for i,a in enumerate((214,226,238,250,262)): self.lame(a,14 if i<4 else 13,.3+.05*(i<1),1.0-.05*(i<1),1.05,False,True,5*(i==4))
    def neck(self):
        self.lame(337,12,.6,1.04,.55,False); self.lame(347,11,.52,1.05,.75,False)
        for a in (356,366.5): self.lame(a,12 if a<360 else 7,.1 if a<360 else .16,1.05,.95,False)
    def shoulder(self):
        for a,w,lo,hi,c in ((282,18,.26,1.3,0),(294,18,.18,1.5,0),(307,22,.08,1.5,11)): self.lame(a,w,lo,hi,1.55,False,False,c)
        x,y=self.body(315.5,INNER+.8*(OUTER-INNER)); q=self.at(x,y)
        q.glow(circle(0,0,10),self.hex,6,.35,False); q(circle(0,0,11.4),self.trim,3,outline=1.5); q(circle(0,0,8.9),Mat('#020204 #08080c #16161e #40404c','smooth',.2,.4),2,shadow=.2,outline=.4)
        if self.badge: self.badge(q.to(T(0,0,0,.158)))
    def headplate(self):
        for x,y,r,k in ((160,21,-6,.66),(171,18.5,4,.8),(184,23,14,.56)): self.cr(self.at(x,y,r-22,k),self)
        q=[(163,27),(166,19.5),(174,17.8),(183,21.5),(192,26.5),(200,31.5),(207,37.6),(200,36.6),(194,31.8),(187,28.8),(181.5,31),(179,37),(173,41),(168,36)]
        c=np.array([180,28.]); s=lambda k,d=0:poly(*[tuple((np.array(v)-c)*k+c+[0,d]) for v in q])
        self.p(s((1.03,1.05)),self.trim,2,outline=1.4); i=poly((166.5,27),(168.3,22),(174.4,20.2),(182,23.4),(191,28.4),(186.6,26.7),(180.4,28.6),(176.6,35),(173,37.6),(170.2,34)); self.p(i,self.plate,2.6,shadow=0,outline=.7,eng=[[(171,22.5),(174,34)]],ewidth=1.1)
        self.at(174.5,26,14).glow(gem(6,8),self.hex,5,.5,False); self.at(174.5,26,14)(gem(7,9),self.trim,1.6,shadow=.2)(gem(4.6,6.4),self.light,2,shadow=0,outline=.3)
        for a in (215,250,285,320): x,y=polar(a,10); self.at(HORN[0]+4+x,HORN[1]-1+y,a)(poly((-1.6,-4.6),(1.6,-4.6),(1.6,4.8),(-1.6,4.8)),self.trim,1.5,shadow=.5,outline=.9)
    def tailplates(self):
        c=np.array(LOOP); 
        for t in (.98,.8,.62,.44):
            i=t*(len(c)-1); x,y,h=(np.interp(i,range(len(c)),c[:,j]) for j in range(3)); j=min(int(i),len(c)-2); q=self.at(x,y,math.degrees(math.atan2(c[j+1][1]-c[j][1],c[j+1][0]-c[j][0]))); h*=1.12
            u=np.linspace(-1,1,25); e=lambda i,g:Shape([np.array([(-4+g-self.edge(v)*.62,v*(h-i)) for v in u]+[(6,h-i),(6,-h+i)])]); q(e(0,0),self.trim,1.8,outline=1.4,shadow=.5); q(e(1.3,1.6),self.plate,2.4,shadow=0,outline=.6)
        s=[(78,153),(90,156.5),(103,156.5),(98,161),(101,164.5),(98,167.5),(102,174),(91,168.5),(85,162.5)]; m=np.array([94,162.]); self.p(poly(*s),self.trim,2,outline=1.4); self.p(poly(*[tuple((np.array(v)-m)*(.72,.6)+m) for v in s]),self.plate,2.2,shadow=0,outline=.5)
    def draw(self):
        self.wing(); self.spikes(); self.crests(); self.flank(); self.neck(); self.shoulder(); self.tailplates(); self.headplate(); self.eye(self.light,3,0); self.claws(self.horn); return self
    def finish(self):
        a=self.cv.finish(); a[...,:3]*=a[...,3:]; a=a.reshape(256,2,256,2,4).mean((1,3)); a[...,:3]/=np.maximum(a[...,3:],1e-5)
        y,x=np.mgrid[:256,:256]+.5-OFFSET; dx,dy=x-FACE[0],y-FACE[1]; r=np.hypot(dx,dy); an=np.degrees(np.arctan2(dx,-dy))%360; an=np.where(an<100,an+360,an); lo,hi=(np.interp(an,BODY[:,0],BODY[:,i]) for i in (1,2)); f=(r-lo)/(hi-lo)
        k=np.where((an>200)&(an<378)&(r<100)&(y<140),1-.5*np.clip((.55-f)/.55,0,1)**1.3-.22*np.clip((f-.86)/.3,0,1)*(an<290),1); a[...,:3]*=k[...,None] # the body is round
        cv=self.cv; self.cv=types.SimpleNamespace(finish=lambda:a.astype(np.float32)); o=Dress.finish(self); self.cv=cv; return o
GOLD=M('#2c1804 #8a5c18 #dca640 #fff0b4','smooth',.3,1); SILV=M('#1c222c #6c7a90 #c0ccdc #ffffff','smooth',.3,1); IRON=M('#060709 #22262e #525a68 #b4c0d0','hammer',.4,.9); BRNZ=M('#1c0c04 #64381a #b47438 #ffd8a0','smooth',.3,.9); BONE=M('#3c2c18 #9c8458 #e0cc9c #fffae8','grain',.4,.5)
h=lambda r,t='hammer',a=.45,s=.9:M(r,t,a,s)
SPEC=dict(
 ROGUE_SUBTLETY=(h('#060509 #201c28 #4c4458 #b8a8c8'),M('#20040a #741018 #c03028 #ffac98','smooth',.3,.8),emit('#6c0408','#f02820','#ffc0a8'),'#08030a #240a12 #54161e #a04848','point',thorn,h('#040406 #18161e #3c3848 #9c94ac')),
 ROGUE_ASSASSINATION=(h('#030a08 #12302a #2c6454 #a0e8cc'),GOLD,emit('#2c7c08','#90ec20','#f0ffb0'),'#04100c #10301c #2c6034 #88c890','thorn',thorn,h('#04120e #1c4c3c #4c9c7c #c8ffe4','smooth')),
 ROGUE_COMBAT=(h('#1c0406 #641218 #ac3030 #ffac98','leather',.6,.6),GOLD,emit('#8c3004','#ff8c20','#fff0b0'),'#1c0408 #601018 #a83038 #f09088','round',fin,h('#200408 #7c141c #c83c3c #ffb4a4','cloth',.5,.4)),
 DRUID_BALANCE=(h('#04061c #161e54 #3c4c9c #c0ccff'),SILV,emit('#3858a8','#b8d4ff','#ffffff'),'#060a28 #1a2464 #4454a8 #b0c0ff','scallop',plume,h('#0c1238 #2c3c84 #6c80cc #e0e8ff','cloth',.3,.5)),
 DRUID_FERAL=(h('#080504 #2a1c14 #5c4430 #cca47c','leather',.8,.5),BONE,emit('#8c3404','#ff9020','#fff0b0'),'#0c0604 #2c1810 #60381c #b88450','jag',fang,BONE),
 DRUID_RESTORATION=(h('#02140c #0e4428 #2c8850 #a8f4c0','grain',.5,.6),GOLD,emit('#0c7c50','#50f0a8','#e8fff0'),'#03180e #0c4428 #2c8c58 #a0ecc0','leaf',leafy,h('#04200c #187034 #4cb85c #d0ffc0','smooth')),
 HUNTER_BEASTMASTERY=(h('#160a04 #54300f #96602c #f0c088','leather',.8,.6),GOLD,emit('#8c4c04','#ffb430','#fff4c0'),'#180c04 #4c2c10 #8c5c2c #dcac74','round',fang,BONE),
 HUNTER_MARKSMANSHIP=(h('#140e08 #4a3824 #8c744c #ecd8ac','grain',.7,.5),SILV,emit('#1c6c98','#70d8ff','#f0ffff'),'#081a10 #1c4c28 #4c8c50 #b4e0a8','point',plume,h('#5c6874 #a8b8c4 #e4f0f4 #ffffff','smooth')),
 HUNTER_SURVIVAL=(h('#0a0c04 #2c3816 #60702f #ccdc90','leather',.7,.5),IRON,emit('#4c7c08','#b8f028','#f8ffc0'),'#0a0c04 #2a3414 #54642c #a8b870','jag',thorn,h('#0c0e10 #3c4448 #849094 #e8f4f4')),
 MAGE_ARCANE=(h('#12042e #40187c #8448d0 #e4c0ff','smooth',.4,1),GOLD,emit('#6c1cc8','#d088ff','#ffffff'),'#14053a #401880 #8048cc #dcb4ff','scallop',crystal,h('#280860 #6c30c8 #b880ff #ffffff','smooth')),
 MAGE_FIRE=(h('#240402 #80180a #d0401a #ffc484','smooth',.4,1),GOLD,emit('#c83c04','#ffb020','#ffffd0'),'#300602 #90200a #e05c1c #ffc070','flame',blaze,emit('#981804','#ff5c10','#ffc040')),
 MAGE_FROST=(h('#06203c #1c5c94 #5cacdc #ecfcff','smooth',.4,1),SILV,emit('#2888c8','#a0ecff','#ffffff'),'#08284c #1c649c #60b4e4 #e0faff','jag',crystal,h('#1060a0 #48a8e0 #b0e8ff #ffffff','smooth')),
 PALADIN_HOLY=(h('#4c3c30 #a89680 #ece0cc #ffffff','smooth',.4,1),GOLD,emit('#9c1c48','#f06890','#ffe0e8'),'#4c1828 #94304c #cc6880 #ffc8d0','round',plume,h('#6c5c4c #c4b4a0 #fff4e4 #ffffff','smooth')),
 PALADIN_PROTECTION=(h('#040c3c #143494 #3468d8 #c0dcff','smooth',.4,1),GOLD,emit('#1c6cc8','#80d0ff','#ffffff'),'#040c38 #10308c #2c5cc8 #a8ccff','square',merlon,SILV),
 PALADIN_RETRIBUTION=(h('#3c2006 #a06c1c #ecb84c #fff4c0','smooth',.35,1),M('#2c0408 #80121a #d03430 #ffb498','smooth',.3,.9),emit('#c85008','#ffb430','#fff8c8'),'#30060a #7c141c #c03430 #ffa890','point',plume,GOLD),
 PRIEST_DISCIPLINE=(h('#343448 #8488a8 #d0d4ec #ffffff','smooth',.4,1),M('#1c0c44 #502c94 #9068d8 #e8d4ff','smooth',.3,1),emit('#6838c0','#b890ff','#ffffff'),'#2c1c58 #5c44a0 #9c88dc #e8e0ff','leaf',plume,h('#241450 #5c3ca4 #a484e4 #f4ecff','smooth')),
 PRIEST_HOLY=(h('#5c4c30 #c0ac80 #f8ecc8 #ffffff','smooth',.35,1),GOLD,emit('#c08c18','#ffe078','#ffffff'),'#5c4818 #b08c38 #ecd078 #fff8d8','scallop',ray,GOLD),
 PRIEST_SHADOW=(h('#07020c #221036 #4c2474 #b47ce4'),M('#1c0630 #5c2090 #a458e0 #ecc8ff','smooth',.3,.9),emit('#6c10a8','#d850ff','#ffe0ff'),'#0a0214 #280c44 #5c2488 #b478e0','jag',lash,h('#0c0418 #341450 #6c3498 #c890f0','smooth')),
 SHAMAN_ELEMENTAL=(h('#061024 #1c4070 #4880c0 #cceaff'),GOLD,emit('#2c80d8','#a0e4ff','#ffffff'),'#081630 #1c4478 #4c88c4 #b8e0ff','round',bolt,emit('#1c6cc0','#80d4ff','#ffffff')),
 SHAMAN_ENHANCEMENT=(IRON,BRNZ,emit('#0c80b0','#50e4ff','#ffffff'),'#06141c #143c50 #30788c #90d0dc','square',merlon,BRNZ),
 SHAMAN_RESTORATION=(h('#022428 #0c6470 #2cb0b4 #c4fff8','smooth',.4,1),GOLD,emit('#0c98a0','#70fff0','#ffffff'),'#032830 #0c6874 #2cacb4 #b0fff4','scallop',wave,h('#0c4c58 #1c98a4 #70e4e0 #ffffff','smooth')),
 WARLOCK_AFFLICTION=(h('#08030e #24123c #4c2c74 #ac84dc'),M('#120820 #44246c #8050b8 #d8b4ff','smooth',.3,.9),emit('#5c18b0','#b468ff','#f4e0ff'),'#0a0416 #2c1048 #5c2c8c #a874d8','jag',fang,h('#0a0610 #2c2038 #5c4c70 #bcaccc')),
 WARLOCK_DEMONOLOGY=(h('#050805 #1a261c #405444 #a4cca4'),M('#200404 #701410 #bc3424 #ffa888','smooth',.3,.8),emit('#2c9c04','#80ff20','#f0ffb8'),'#041004 #103c0c #2c7c1c #90e060','jag',blaze,emit('#1c7c04','#58e018','#c8ff70')),
 WARLOCK_DESTRUCTION=(h('#0a0504 #301c14 #64442f #d0a080','hammer',.8,.6),M('#5c1402 #c84408 #ff8c20 #ffe898','smooth',.3,.6),emit('#c83c04','#ffa820','#ffffd0'),'#1c0602 #601c08 #b04c14 #ffa860','jag',blaze,emit('#981c04','#ff6410','#ffd050')),
 WARRIOR_ARMS=(h('#181c24 #546074 #a0b0c4 #ffffff'),GOLD,emit('#3c2ca8','#8c80ff','#f0ecff'),'#100c30 #302870 #5c54ac #b4b0f0','point',fin,h('#120e34 #382e80 #6c60bc #c8c0ff','cloth',.5,.5)),
 WARRIOR_FURY=(h('#180404 #581212 #9c2c24 #f09c88','leather',.6,.6),IRON,emit('#980c08','#ff3420','#ffd0b8'),'#140404 #4c1010 #882420 #d87c6c','jag',fang,BONE),
 WARRIOR_PROTECTION=(IRON,M('#280e04 #7c3812 #cc7434 #ffd0a0','smooth',.3,.9),emit('#b03c04','#ff9430','#fff0c0'),'#0a0a0c #26282e #50545c #a8b0bc','square',merlon,h('#08090b #2c3036 #60666e #c8d0d8')))
def go(k):
    from pyart.render import to_image
    import figs2; from figs import F
    d=Armor(k,*SPEC[k],badge=F[k][0][3]).draw(); os.makedirs(f'{OUT}/{k}',exist_ok=True); to_image(d.finish()).save(f'{OUT}/{k}/portraitDress.png')
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(5) as p: list(p.map(go,ONLY or SPEC))
