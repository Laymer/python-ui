"""Concept recipes for the three Druid specs. Same tools as the addon's art, nothing is written into the project."""
import sys, math, os, numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); ART=sys.argv[1]+'/tools/art'
for q in (ART,HERE): sys.path.insert(0,q)
_a=sys.argv; sys.argv=[_a[0],_a[1],HERE]; import sk, lore; sys.argv=_a
from pyart.growth import *
from pyart.theme import Theme, Pen
import light2
from themes.styles import STYLES
STYLES['DRUID_BALANCE'].update(kind='mist',sigils=False,add=False)
from pyart.render import Canvas, over
from themes.wraps import Wrap, ring_at
from themes.druid import C, ORANGE
from lore import owl, antlers, both
from sk import catface, bigpaw, IVORY, AMBER
R=88
NIGHTF=Mat('#04060f #121a38 #2a3664 #7c90c8','cloth',.8,.35); NIGHTD=Mat('#02030a #0a1024 #1a2444 #4c5c90','cloth',.8,.3); PALEF=Mat('#10121e #4a5068 #9298ac #e4e8f4','cloth',.6,.3)
MOONW=Mat('#2a3350 #7280a8 #b8c6e4 #f6faff','stone',.45,.6); SILV=Mat('#10141f #485470 #8e9cba #eef4ff','brushed',.5,1); LUNE=emit('#4460c0','#c4d6ff','#ffffff')
PANTHER=Mat('#020203 #0c0c10 #20202a #585866','fur',1.2,.2); MUZ=Mat('#08080b #202026 #42424e #84848f','fur',.7,.15); OLDB=Mat('#120903 #45290f #855822 #d8a860','hammer',.7,.8); CLAWG=emit('#7a2402','#ff7a18','#ffd08a')
TRUNK=Mat('#070503 #241a10 #4c3a22 #8e7448','grain',1.3,.15); STAG=Mat('#3a382e #9c9684 #dcd6c4 #ffffff','fur',.5,.25); HORN=Mat('#3a3220 #a0946e #e0d6b4 #ffffff','grain',.6,.4)
L1=Mat('#030d02 #12340c #2e6419 #86c050','grain',.5,.35); L2=Mat('#051004 #1e4514 #4a8026 #aedc74','grain',.5,.4); PETAL=Mat('#5a2040 #b4648a #f0aac6 #fff4f8',amt=.3,spec=.3); LIFE=emit('#2c7a18','#98f060','#f0ffd8'); MGOLD=Mat('#1a0d02 #66460f #b48a30 #ffe8a0','hammer',.6,.9)
lore.OWL,lore.FEATHER,lore.WOOD,lore.BRONZE=NIGHTF,PALEF,Mat('#0a0806 #3a3024 #75654c #c8b48e','grain',1,.2),OLDB
sk.CAT,sk.CATL,sk.MANE=PANTHER,MUZ,Mat('#010102 #07070a #15151c #40404c','fur',1.3,.15)
def base(cv,mat,trim,w=26):
    c=Pen(cv,T()); c(band(R,R+w),mat,11); c(band(R+w-4,R+w+.5),trim,2.2,shadow=.5); c(band(R,R+7),trim,3.4,shadow=.6,eng=[[polar(a,R+1.5),polar(a+2.4,R+5.6)] for a in range(0,360,5)],ewidth=1.1); return c
def moon(p,r=30,m=MOONW,ang=0,k=.86,off=.3): p(crescent(r,r*k,r*off,ang),m,r*.2)
def phases(p,g,i=[0]):
    """One of five moons, from new to full and back."""
    n=i[0]%4; i[0]+=1; p(circle(0,0,8.5),SILV,3)(circle(0,0,6.2),NIGHTD,2,shadow=0)
    if n==2: p(circle(0,0,5.6),LUNE,2,shadow=0,outline=0)
    elif n in (1,3): p(crescent(5.8,5.2,2.6,90 if n==1 else 270),LUNE,1.5,shadow=0,outline=0)
    else: p(star(4,1.6,5.4),LUNE,1,shadow=0,outline=0)
def fan(p,m,l,w,angs,at=(0,0),r=0,eng=True):
    for i,a in enumerate(angs): p.to(T(*at)).to(T(*polar(a,r),a))(feather(l,w,(-1)**i*2),m[i%len(m)],4,eng=[[(0,-3),(0,-l*.86)]]+[[(0,-l*k),(d*w*.3,-l*(k+.16))] for k in (.3,.55) for d in (-1,1)] if eng else [],ewidth=1.2,shadow=.6)
def moonkin(p,s=1):
    """Moonkin from the front: antlers with silver bands, layered feathers, a glowing moon on the brow. Eyes at -24, about 130 px wide."""
    p=p.to(T(s=s))
    def horn(q):
        q(taper([(13,-56),(33,-78),(36,-104),(27,-128)],[12,10,7,1.5]),lore.WOOD,5,eng=[spline([(17,-62),(33,-84),(32,-114)])],ewidth=1.3)
        for a,b,c_ in (((31,-76),(50,-86),(62,-110)),((36,-98),(50,-108),(54,-126)),((52,-90),(66,-94),(76,-108)),((25,-68),(23,-82),(15,-94))): q(taper([a,b,c_],[8,6,1]),lore.WOOD,3.5)
        q(taper([(22,-74),(32,-66)],[5,5],smooth=False),SILV,2)
    both(p,horn); fan(p,(NIGHTF,NIGHTD),66,23,range(-132,133,16),(0,-24)); fan(p,(PALEF,NIGHTF),52,17,range(-124,125,16),(0,-24))
    p(blob((0,30),(-32,20),(-45,-18),(-40,-60),(-19,-56),(0,-62),(19,-56),(40,-60),(45,-18),(32,20)),NIGHTF,15)
    for y,n,l in ((2,5,24),(12,4,22),(20,3,20)):
        for i in range(n): p.to(T((i-(n-1)/2)*15,y-6,180+(i-(n-1)/2)*-7))(leaf(l,15),NIGHTF if (i+n)%2 else PALEF,3.5,eng=[[(0,-3),(0,-l*.8)]],ewidth=1.1,shadow=.6)
    def eye_(q):
        q=q.to(T(18,-25)); fan(q,(PALEF,Mat('#1c2034 #656c8a #b4bace #f8faff','cloth',.5,.3)),23,10,range(0,360,24),(0,0),6,False)
        q(circle(0,0,13),DARK,4)(circle(0,0,10.5),SILV,2.5)(circle(0,0,9),LUNE,5,shadow=0); q(circle(0,0,4.2),DARK,2,shadow=0)(circle(-2.6,-3,1.7),Mat('#ffffff #ffffff #ffffff #ffffff'),1,shadow=0,outline=0)
    both(p,eye_); p.glow(circle(18,-25,9).sym(),'#a8c0ff',11,.7,False)
    both(p,lambda q:[q(taper([(3+i,-32-i*5),(20+i*3,-43-i*6),(44+i*3,-55-i*9)],[5,11-i*2,1.5]),(NIGHTF,PALEF,NIGHTF)[i],4,eng=[spline([(6+i,-34-i*5),(22+i*3,-44-i*6),(38,-52-i*8)])],ewidth=1.1) for i in (2,1,0)])
    p(blob((-9,-24),(0,-31),(9,-24),(6,-8),(0,9),(-6,-8)),OLDB,5,eng=[spline([(-5,-18),(-2,-15)]),spline([(5,-18),(2,-15)]),spline([(0,-27),(0,2)])],ewidth=1.2)
    q=p.to(T(0,-53)); q(crescent(10,8.6,3.4,0),LUNE,3); q.glow(crescent(10,8.6,3.4,0),'#b8ccff',7,.8,False)
def panther(p,s=1):
    """Ashamane: snarling panther, fur in layers, scarred brow with a glowing claw mark."""
    p=p.to(T(s=s)); catface(p); g=np.random.default_rng(8); H=Mat('#050508 #16161d #353542 #8a8a9c','fur',.9,.25)
    def tufts(q):
        for x,y,a,l in ((34,18,122,30),(42,4,108,32),(47,-12,96,30),(30,28,140,24),(48,-28,80,26),(36,12,118,22),(42,-4,100,22)): q.to(T(x-6,y,a+g.uniform(-8,8)))(leaf(l,11,4),H if l<24 else sk.MANE,3,eng=[[(0,-3),(1,-l*.8)]],ewidth=1,shadow=.6)
        for x,y,a,l in ((7,-62,8,24),(17,-60,20,22),(12,-50,14,19),(26,-54,34,18)): q.to(T(x,y,a))(leaf(l,9,3),H,3,shadow=.5,eng=[[(0,-2),(0,-l*.8)]],ewidth=1)
        for i in range(3): q(taper([(15,2+i*4),(38,-2+i*8),(60,-5+i*13)],[1.8,1.4,.5]),IVORY,.8,shadow=.4,outline=.5)
        for x,y in ((11,2),(17,4),(13,8)): q(circle(x,y,1.3),DARK,1,shadow=0)
        q(taper([(4,31),(5,38)],[3.4,2]),IVORY,1.2,shadow=.3)
    both(p,tufts)
    for i,(x,l) in enumerate(((15,24),(24,31),(33,22))): k=[(x+6,-56-l*.35),(x+1,-46),(x-4,-46+l*.5)]; p(taper(k,[.6,5,.6]),DARK,1.5,shadow=.4)(taper(k,[.3,2.6,.3]),CLAWG,1.2,shadow=0,outline=0)
    p.glow(poly((14,-68),(42,-66),(32,-30),(10,-30)),'#ff7a18',8,.28,False)
def paw2(p,s=1):
    """A paw with a long forearm, tufts and knuckles. Claws up."""
    p=p.to(T(s=s))
    for i,(x,y,a,l) in enumerate(((-26,34,-160,30),(26,34,160,30),(-12,42,-172,34),(12,42,172,34),(0,44,180,38),(-30,12,-130,20),(30,12,130,20))): p.to(T(x,y-10,a))(leaf(l,15,3),PANTHER,4,eng=[[(0,-3),(0,-l*.8)]],ewidth=1.1)
    p(taper([(-31,24),(0,31),(31,24)],[15,17,15]),OLDB,5,eng=[spline([(-31,20),(0,27),(31,20)]),spline([(-31,29),(0,36),(31,29)])]); 
    for x,y in ((-19,28),(0,31),(19,28)): p(circle(x,y,4.6),CLAWG if x==0 else IVORY,3,shadow=.5)
    p(blob((0,22),(-26,16),(-31,-4),(-23,-20),(23,-20),(31,-4),(26,16)),PANTHER,11,eng=[spline([(x,14),(x*.95,0),(x*.9,-12)]) for x in (-17,-6,6,17)],ewidth=1.4)
    for x,y in ((-25,-19),(-9,-27),(9,-27),(25,-19)): p(taper([(x,y-6),(x*1.12,y-25),(x*.98+3,y-44)],[12,9,1]),IVORY,5,eng=[spline([(x-2,y-12),(x*1.1-2,y-28)])],ewidth=1.1)(circle(x,y,11.5,14),PANTHER,7,eng=[[(x-4,y-3),(x-3,y+7)],[(x+4,y-3),(x+3,y+7)]],ewidth=1.1)
def twig(p,m=TRUNK,s=1):
    p=p.to(T(s=s)); p(taper([(0,4),(3,-16),(-2,-34),(4,-52)],[9,7,5,1]),m,4); p(taper([(1,-20),(13,-30),(17,-44)],[5,4,1]),m,3)
def stag(p,s=1):
    """The white stag from the front: antlers, ears, long muzzle. Base at the chin, 190 px tall."""
    p=p.to(T(s=s))
    def horn(q):
        q(taper([(11,-78),(34,-100),(58,-128),(60,-166),(50,-190)],[13,12,10,7,1.5]),HORN,5,eng=[spline([(18,-86),(40,-108),(58,-138)])])
        for a,b,c_ in (((28,-94),(26,-114),(16,-132)),((48,-116),(74,-122),(94,-142)),((60,-144),(82,-156),(92,-178)),((60,-162),(44,-168),(34,-184))): q(taper([a,b,c_],[9,7,1]),HORN,4)
    both(p,horn); both(p,lambda q:(q(blob((22,-62),(44,-76),(66,-72),(52,-56),(30,-50)),STAG,6),q(blob((32,-62),(46,-69),(57,-68),(47,-60)),Mat('#1c1210 #4c3430 #7c5a52 #b08a80'),3,shadow=0)))
    p(blob((0,2),(-13,-2),(-17,-16),(-20,-36),(-29,-56),(-22,-78),(0,-86),(22,-78),(29,-56),(20,-36),(17,-16),(13,-2)),STAG,13,eng=[spline([(-9,-72),(-7,-46),(-10,-20)]),spline([(9,-72),(7,-46),(10,-20)])],ewidth=1.6)
    p(blob((0,-4),(-9,-9),(-8,-17),(0,-20),(8,-17),(9,-9)),DARK,4,shadow=0); e=blob((-14,-48),(-21,-54),(-26,-50),(-20,-45)).sym(); p.glow(e,'#90ff60',9,.9,False); p(e,LIFE,2,shadow=0)
    g=np.random.default_rng(2)
    for x in (-1,1):   # moss on the antlers, tufts at the ears and gold inlays on the muzzle
        for a,b in ((26,-94),(50,-120),(60,-150)): leaves([L1,L2],16,10,3)(p.to(T(x*a,b,x*50)),g)
        flower(p.to(T(x*40,-108)),PETAL,MGOLD,7); p(taper([(x*5,-66),(x*13,-60),(x*11,-40),(x*4,-30)],[1,3,3,.8]),MGOLD,1.4,shadow=.4,outline=.7)
        for i in range(4): p.to(T(x*(20-i*2),-34+i*8,x*(118+i*12)))(leaf(15,7,2),STAG,2.4,shadow=.5)
    leaves([L2,L1],18,11,5)(p.to(T(0,-80)),g); p(gem(12,19).tf(T(0,-62)),MGOLD,3)(gem(7,12).tf(T(0,-62)),LIFE,2.5,shadow=0); p.glow(gem(7,12).tf(T(0,-62)),'#90ff60',7,.6,False)
def crownleaf(p,w,h,n,seed,l=34,size=20):
    """A cushion of leaves: wide w, high h, base at the origin."""
    g=np.random.default_rng(seed)
    for i in range(n):
        x=g.uniform(-1,1); y=-g.uniform(.0,1)*math.sqrt(1-x*x); leaves([L1,L2,L1],l,size)(p.to(T(x*w,y*h,x*70+g.uniform(-15,15))),g)
def worldtree(p,s=1,seed=3):
    """Nordrassil: broad crown, twisted trunk, roots. Base of the trunk at the origin, about 150 px tall."""
    p=p.to(T(s=s)); p.glow(circle(0,-94,44),'#8cf060',26,.4)
    for x,b in ((-52,18),(-30,26),(30,26),(52,18)): p(taper([(x*.12,-14),(x*.4,4),(x*.75,4+b*.35),(x,b)],[15,12,8,1]),TRUNK,5)
    p(taper([(0,14),(5,-18),(-4,-46),(2,-78)],[34,24,20,24]),TRUNK,10,eng=[spline([(-9,10),(-3,-20),(-9,-46),(-6,-74)]),spline([(8,10),(10,-20),(3,-46),(9,-74)]),spline([(0,12),(4,-18),(-3,-46)])])
    for x,y in ((-46,-96),(44,-98),(-22,-116),(24,-118)): p(taper([(0,-60),(x*.5,-74),(x,y)],[14,10,2]),TRUNK,5)
    crownleaf(p.to(T(0,-74)),60,58,30,seed,30,19); crownleaf(p.to(T(-8,-88)),46,42,20,seed+9,20,12); k=Mat('#0c2406 #3c7a1c #84c846 #ecffb8','grain',.4,.4); gg=np.random.default_rng(seed)
    for i in range(16): x=gg.uniform(-1,1); leaves([k],15,9,2)(p.to(T(-10+x*44,-92-gg.uniform(.2,1)*38*math.sqrt(1-x*x),x*60)),gg)
    for x,y,l in ((-46,-66,20),(-28,-60,13),(40,-66,17),(24,-60,24)): p(taper([(x,y),(x+1,y+l)],[1.4,1]),L2,.7,shadow=.3); p.glow(circle(x+1,y+l+3,4),'#c8ff90',7,.8); p(circle(x+1,y+l+3,3.4),LIFE,2,shadow=0)
    for x,y in ((-40,-92),(-8,-118),(30,-108),(48,-84),(-22,-78)): flower(p.to(T(x,y,x)),PETAL,MGOLD,8)
    p(blob((0,-30),(-6,-22),(-5,-8),(0,-4),(5,-8),(6,-22)),LIFE,3,shadow=0)
# ---- portraits
def p_ba(cv):
    c=Pen(cv,T()); cv.glow(circle(0,10,146),'#5870b8',30,.3); c(crescent(158,140,40,0),MOONW,14,eng=[[polar(a,146 if a%20 else 141),polar(a,154)] for a in range(100,261,5)]+[spline([polar(a,157-22*math.sin(math.radians((a-90)))**2*.5) for a in range(112,249,8)])],ewidth=1.4)
    around(c,lambda p,g:p(circle(0,0,3.4),LUNE,2,shadow=.3),(118,134,150,210,226,242),145)
    for s in (1,-1): around(c.to(T(sx=s)),plume([NIGHTF,NIGHTD],58,22),range(38,150,13),R+10,3)
    base(cv,NIGHTD,SILV,28); c(taper([polar(a,R+16.5) for a in range(0,361,4)],[1.7,1.7],smooth=False),SILV,1,shadow=.3); around(c,lambda p,g:p(star(4,1.6,6),LUNE,1.2,shadow=.3),range(18,360,36),R+16.5); g=np.random.default_rng(1)
    for a in (72,108,144,216,252,288): phases(c.to(T(*polar(a,R+16))),g)
    both(c,lambda q:[q.to(T(74+i*9,-78+i*9,58+i*15))(feather(66-i*4,24),(NIGHTF,PALEF,NIGHTF)[i%3],5,eng=[[(0,-3),(0,-54+i*4)]]) for i in (3,2,1,0)])
    for x,y,s in ((-140,-96,.9),(142,-80,.7)): c(star(4,4.4*s,19*s).tf(T(x,y)),LUNE,3)
    c(circle(0,106,19),SILV,6)(circle(0,106,13),LUNE,10); cv.glow(circle(0,106,13),'#a8c0ff',10,.5,False); moonkin(c.to(T(0,-112)),.95)
def p_fe(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,108),'#3a1404',30,.5); around(c,tuft(PANTHER,40,17,3),range(0,360,10),R+14,5)
    both(c,lambda q:slashes(q,CLAWG,104,19,11,3,DARK),128,-52,24)
    both(c,lambda q:q(taper([(0,0),(17,34),(8,74),(-14,108)],[27,23,14,1]),IVORY,9,eng=[spline([(3,8),(11,36),(5,70)])]),58,82,-4); base(cv,PANTHER,OLDB,26)
    both(c,lambda q:q(taper([(0,0),(3,10),(0,20)],[17,20,17]),OLDB,5),57,82,-4)
    around(c,lambda p,g:p(taper([(-4,-9),(2,0),(-3,9)],[1,4.5,1]),OLDB,1.8,shadow=.5),range(9,360,18),R+17); both(c,lambda q:paw2(q),140,24,-76,.8); c(gem(34,40).tf(T(0,108)),OLDB,6)(gem(22,27).tf(T(0,108)),AMBER,6); panther(c.to(T(0,-116)),1.0)
def p_re(cv):
    c=Pen(cv,T()); cv.glow(circle(0,-20,130),'#4c9a30',36,.3)
    def side(q):
        q(taper([(0,-118),(66,-102),(110,-42),(108,36),(66,100),(22,140)],[30,34,30,28,24,4]),TRUNK,12,eng=[spline([(20,-112),(92,-52),(100,30),(58,98)]),spline([(34,-116),(108,-50),(114,26),(76,96)])],ewidth=2.6)
        for r in (((92,66),(124,96),(158,98)),((78,86),(102,124),(134,138)),((54,104),(66,140),(92,164)),((26,124),(24,156),(44,182))): q(taper(r,[20,13,2]),TRUNK,6,eng=[spline([r[0],r[1]])])
    both(c,side); c(band(R,R+17),TRUNK,8)(band(R,R+6),MGOLD,3,shadow=.4)
    for ph,m in ((0,TRUNK),(180,L1)): c(taper([polar(a,R+15+5*math.sin(math.radians(a*9+ph))) for a in range(0,361,3)],[6,6],smooth=False),m,3)
    c(taper([polar(a,R+22+7*math.sin(math.radians(a*7))) for a in range(0,361,4)],[7,7],smooth=False),L1,3)
    for s in (1,-1): crownleaf(c.to(T(s*88,-66,s*52)),42,26,15,5+s,32,20)
    crownleaf(c.to(T(0,-98)),70,34,24,9,32,20)
    for x,y,k in ((-112,-58,13),(-72,-112,14),(70,-116,14),(110,-66,12),(104,52,9),(-106,48,9)): flower(c.to(T(x,y,x)),PETAL,MGOLD,k)
    c(circle(0,106,19),MGOLD,6)(circle(0,106,13),LIFE,10); cv.glow(circle(0,106,13),'#90f060',10,.5,False); stag(c.to(T(0,-88)),.86)
# ---- top of the minimap
def c_ba(p): moon(p.to(T(0,-14)),50,MOONW,0,.88,.26); moonkin(p.to(T(0,-14)),.55)
def c_fe(p):
    both(p,lambda q:slashes(q,CLAWG,54,12,7,3,DARK),62,-16,24)
    panther(p.to(T(0,-16)),.62)
def c_re(p):
    both(p,lambda q:crownleaf(q,34,24,15,4,26,17),36,12); stag(p.to(T(0,24)),.56)
    for x in (-50,50): flower(p.to(T(x,-8)),PETAL,MGOLD,10)
# ---- ends of the bar
def cap_ba(p,side):
    q=p.to(T(-62,0)); around(q,plume([NIGHTF,NIGHTD],56,22),range(-160,-19,15),38,3); q(crescent(62,55,18,90),MOONW,9); q.glow(circle(0,0,40),'#5870b8',18,.35); q(circle(4,0,42),NIGHTD,7)(band(37,42).tf(T(4,0)),SILV,2.5); moonkin(q.to(T(4,24)),.72)
    q.to(T(-50,54))(star(4,3.4,14),LUNE,2)
def cap_fe(p,side):
    q=p.to(T(-58,0)); slashes(p.to(T(-34,-74,40)),CLAWG,56,14,8,3,DARK); paw2(p.to(T(-74,78,80)),.74); panther(q.to(T(-14,-6)),.86)
def cap_re(p,side): worldtree(p.to(T(-82,60)),.98,7)
# ---- frames along bars, minimap, windows
def w_ba(s):
    s.halo('#3c58b0',28,.3); s.fog('#02030c #080e24 #16224c #40569a',reach=38,dens=.9,turb=1.1,cell=58)
    s.grow(plume([NIGHTF,NIGHTD],42,25),29,seed=4,n=2,spin=8); s.grow(plume([PALEF,NIGHTF],25,17),58,seed=7,n=5,spin=6); s.rail(NIGHTD,-6,16,1,6,bevel=9); s.rail(SILV,-6,-1,0,3,layer='front',bevel=2)
    s.grow(phases,86,layer='front',seed=9,n=7,spin=0,jitter=0,size=(1.05,1.05)); s.fog('#101c50 #4460b0 #c8d8ff',reach=36,dens=.45,turb=1.4,cell=64,layer='mist',alpha=.32)
def w_fe(s):
    s.halo('#5a1c04',24,.35); s.fog('#020101 #0c0604 #22100a #4c2614',reach=36,dens=.85,turb=1.2,cell=54)
    s.grow(tuft(PANTHER,32,13,4),17,seed=2,n=2,spin=14); s.grow(lambda p,g:p(taper([(0,8),(5,-12),(0,-34)],[15,12,1]),IVORY,5,eng=[spline([(1,2),(4,-12),(1,-26)])]),103.4,seed=5,n=4,spin=12,jitter=0,size=(.95,1.05))
    s.rail(PANTHER,-6,15,3,11,bevel=10); s.rail(OLDB,-6,-1,0,3,layer='front',bevel=2)
    s.grow(lambda p,g:slashes(p.to(T(0,2,70)),CLAWG,24,7,4.6,3,DARK),172,layer='front',seed=8,n=9,spin=8,jitter=0,size=(1,1)); s.fog('#200804 #5c240c #c06828',reach=30,dens=.4,turb=1.5,cell=60,layer='mist',alpha=.25)
def w_re(s):
    s.halo('#2c6a18',26,.3); s.fog('#010401 #061006 #10260e #2c5224',reach=34,dens=.8,turb=1.1,cell=58)
    s.grow(leaves([L1,L2],38,21,3),40,seed=2,n=6,bottom=.5,ring=lambda a:1.2-abs(a)/320); s.grow(lambda p,g:p(taper([(0,4),(6,-12),(-2,-26),(8,-42)],[10,7,4,1]),TRUNK,4),74,seed=6,n=7,top=0,side=.8,ring=lambda a:1 if abs(a)>110 else 0)
    s.rail(TRUNK,-6,16,3,7,bevel=10); s.strand(L1,5.5,7,5,8); s.rail(MGOLD,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(lambda p,g:flower(p,PETAL,MGOLD,9),129,layer='front',seed=9,n=9,jitter=.2,size=(.85,1.1)); s.fog('#0c3408 #3c8420 #b8f090',reach=36,dens=.42,turb=1.4,cell=62,layer='mist',alpha=.28)
def cr_ba(p): p.to(T(0,-7))(circle(0,0,12),NIGHTD,4)(band(9.5,12),SILV,1.5)(crescent(8.5,7.4,3.6,0),LUNE,2,shadow=0)
def cr_fe(p): p(taper([(-9,5),(-10,-9),(-3,-27)],[10,8,1]).sym(),IVORY,4)(blob((-16,6),(-11,-4),(0,-2),(11,-4),(16,6)),OLDB,3)
def cr_re(p):
    for a in (-46,46,0): p.to(T(0,4,a))(leaf(27,14),L2 if a==0 else L1,3,eng=[[(0,-3),(0,-20)]])
    flower(p.to(T(0,-3)),PETAL,MGOLD,6)
def em_ba(p): moon(p.to(T(0,-30)),30,MOONW,0,.87,.28); moonkin(p.to(T(0,-26,0,.38)))
def em_fe(p): panther(p.to(T(0,-20,0,.46)))
def em_re(p): stag(p.to(T(0,-3,0,.34)))
Y=ORANGE
TH={
 'DRUID_BALANCE':(Theme('DRUID','BALANCE','Balance',C('#2e4484','#8794b8','#b4c8ff','#eef3ff'),NIGHTD,NIGHTD,SILV,Y,'#86a4f0',lambda t:3+2.6*(1-abs(t)/50),cr_ba,em_ba,46),Wrap(w_ba,cap_ba,lambda s:None,NIGHTD),p_ba,c_ba),
 'DRUID_FERAL':(Theme('DRUID','FERAL','Feral',C('#4c4038','#b07a30','#ff7a1c','#fdf0de'),PANTHER,PANTHER,OLDB,Y,'#e8641a',lambda t:4.6,cr_fe,em_fe,47),Wrap(w_fe,cap_fe,lambda s:None,PANTHER),p_fe,c_fe),
 'DRUID_RESTORATION':(Theme('DRUID','RESTORATION','Restoration',C('#4a8026','#66502c','#a8e470','#f2fbe8'),TRUNK,TRUNK,MGOLD,Y,'#86c84c',lambda t:4.8+1.4*math.sin(t*math.pi/11),cr_re,em_re,47),Wrap(w_re,cap_re,lambda s:None,TRUNK),p_re,c_re)}
exec(compile(open(os.path.join(HERE,'dream.py'),encoding='utf-8').read(),'dream.py','exec'))
