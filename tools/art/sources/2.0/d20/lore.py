import sys, math, numpy as np
sys.path.insert(0, sys.argv[1]+'/tools/art'); sys.path.insert(0, sys.argv[2])
from sk import *
from concurrent.futures import ProcessPoolExecutor
C=Pen
WHITE=Mat('#3a3c48 #a4a8b8 #e2e4ee #ffffff','cloth',.5,.4); SHAD=Mat('#06020c #1e0d34 #44206c #9460cc','cloth',.8,.4)
PANTHER=Mat('#030305 #111116 #2a2a34 #60606e','fur',1.2,.2); MUZ=Mat('#0a0a0e #26262e #4a4a56 #8a8a98','fur',.7,.15)
RED=Mat('#1a0204 #6a0c12 #b0242a #f07a70','cloth',.9,.25); VERD=Mat('#04120c #1c4a36 #3f8d6c #a4e0c0','hammer',.7,.7)
VIOLET=Mat('#0c041c #38186c #7040b8 #d0a8ff','cloth',.6,.5); STORMC=Mat('#0a0e18 #2c3850 #5c6e90 #b8cce8','smoke',.7,.3)
CLOUD=Mat('#0c111c #303c54 #64769a #c4d6f0','stone',.7,.3); WATER=Mat('#021418 #0c4a58 #2492a0 #b0fff4','cloth',.7,.9)
BEARF=Mat('#0c0603 #3a2414 #704a2a #b88858','fur',1.2,.12); BEARL=Mat('#2a1a0c #80603c #c0a070 #f0dcb0','fur',.7,.12)
WYV=Mat('#160a02 #5c3410 #a06828 #e8b870','fur',1.1,.15); WYVW=Mat('#120604 #46180e #7c3420 #c07a50','leather',.9,.3)
MAG=Mat('#0a0403 #221310 #40261f #7a5044','stone',1.1,.3); MOONW=Mat('#4c5a80 #a8b8dc #e2ecff #ffffff','stone',.35,.6)
OWL=Mat('#0a1026 #26346a #5468a8 #b8c8f4','cloth',.7,.3); STAG=Mat('#4a463c #a09a88 #dcd6c4 #ffffff','fur',.5,.2)
PAGE=Mat('#5a4a2c #b8a880 #f0e6c8 #ffffff','cloth',.3,.2); ENAM=Mat('#061028 #16337c #2d5dbd #9cc4ff','brushed',.5,.9)
SOUL=Mat('#1c0c30 #5a3490 #a878e8 #f0dcff','cloth',.5,.3,alpha=.85) if 'alpha' in Mat.__init__.__code__.co_varnames else VOIDSKIN
def both(p,fn,x=0,y=0,rot=0,s=1):
    fn(p.to(T(x,y,rot,s))); fn(p.to(T(sx=-1)).to(T(x,y,rot,s)))
def crown(p,m=GOLD,g=RUBY,cut=None,s=1):
    p=p.to(T(s=s)); p(poly((-44,0),(-52,-34),(-34,-20),(-26,-50),(-13,-22),(0,-60),(13,-22),(26,-50),(34,-20),(52,-34),(44,0)),m,6,eng=[[(-43,-9),(43,-9)]])
    for x,y in ((-52,-36),(-26,-52),(0,-62),(26,-52),(52,-36)): p(circle(x,y,5),m,4)
    for x in (-24,0,24): p(gem(11,13).tf(T(x,-14)),g,3)
    if cut: p(taper([(12,-60),(4,-36),(14,-20),(6,2)],[7,4,5,3],smooth=False),DARK,1,shadow=0,outline=0)
def cutlass(p,l=120):
    p(Shape([np.vstack([spline([(-7,0),(-4,-l*.5),(16,-l)]),spline([(16,-l),(19,-l*.55),(9,0)])])]),STEEL,6,eng=[spline([(0,-6),(5,-l*.5),(14,-l*.86)])])
    p(poly((-5,0),(-5,28),(5,28),(5,0)),LEATHER,4); p(taper([(-16,-2),(16,0),(24,14),(8,30)],[8,8,6,5]),BRONZE,4)
def owl(p,s=1):
    p=p.to(T(s=s))
    def antler(q): q(taper([(12,-58),(34,-84),(30,-122)],[10,8,2]),WOOD,4); q(taper([(29,-80),(54,-96),(62,-120)],[8,6,1]),WOOD,3); q(taper([(33,-98),(48,-118)],[6,1]),WOOD,3)
    both(p,antler)
    for a in range(-125,126,18): p.to(T(0,-26,a))(feather(58,24,0),OWL,5,shadow=.5)
    p(blob((0,26),(-34,14),(-46,-22),(-40,-66),(-18,-54),(0,-58),(18,-54),(40,-66),(46,-22),(34,14)),OWL,16)
    p(circle(-17,-24,19).sym(),FEATHER,8); e=circle(-17,-24,10).sym(); p.glow(e,'#cfe0ff',12,.8,False); p(e,ARCANE if 0 else emit('#5a78d0','#dcecff'),5,shadow=0); p(circle(-17,-24,4).sym(),DARK,2,shadow=0)
    p(taper([(-40,-50),(-14,-38),(0,-28)],[3,11,6]).sym(),OWL,4); p(poly((-9,-20),(9,-20),(0,8)),BRONZE,5)
def antlers(p,m=STAG,s=1):
    p=p.to(T(s=s))
    def a(q):
        q(taper([(10,0),(52,-26),(78,-74),(66,-124)],[14,12,9,2]),m,5)
        for x,y,x2,y2 in ((40,-20,50,-62),(68,-50,104,-74),(78,-78,108,-114),(58,-32,92,-34)): q(taper([(x,y),((x+x2)/2+4,(y+y2)/2),(x2,y2)],[9,7,1]),m,4)
    both(p,a)
def batwing(p,m=WYVW,l=130):
    p(Shape([np.vstack([spline([(0,0),(l*.3,-l*.62),(l*.95,-l*.8)]),spline([(l*.95,-l*.8),(l*.86,-l*.4),(l*1.05,-l*.12)])[1:],spline([(l*1.05,-l*.12),(l*.72,-l*.2),(l*.62,l*.14)])[1:],spline([(l*.62,l*.14),(l*.38,-l*.04),(0,l*.16)])[1:]])]),m,7,
      eng=[spline([(l*.3,-l*.6),(l*.7,-l*.42),(l*1.03,-l*.12)]),spline([(l*.3,-l*.6),(l*.5,-l*.2),(l*.61,l*.1)])],ewidth=3)
    p(taper([(0,0),(l*.28,-l*.62),(l*.97,-l*.82)],[14,11,3]),m,5)
def hammer(p,l=120,m=STEEL):
    p(poly((-7,0),(-6,-l),(6,-l),(7,0)),WOOD,5,eng=[[(-7,-y),(7,-y-6)] for y in range(8,l-30,12)])
    p(poly((-50,-l+20),(-54,-l-4),(-46,-l-34),(46,-l-34),(54,-l-4),(50,-l+20)),m,11,eng=[[(-28,-l+18),(-28,-l-32)],[(28,-l+18),(28,-l-32)],[(-18,-l-14),(0,-l+8),(18,-l-14)]],ewidth=2.6)
    p(circle(0,-l-7,11),GOLD,5)(circle(0,-l-7,6),STORM,4)
def eyeball(p,iris,lid,s=1,glow='#ff50d8'):
    p=p.to(T(s=s)); p.glow(circle(0,0,40),glow,24,.5); p(blob((-66,0),(-30,-36),(30,-36),(66,0),(30,36),(-30,36)),lid,10); p(blob((-50,0),(-24,-24),(24,-24),(50,0),(24,24),(-24,24)),PEARL,9)
    p(circle(0,0,22),iris,10); p(blob((0,-20),(-6,0),(0,20),(6,0)),DARK,2,shadow=0)
def fist(p,m=SILVER,s=1):
    p=p.to(T(s=s)); p(poly((-20,34),(-24,2),(24,2),(20,34)),m,6); p(blob((-34,4),(-34,-34),(0,-42),(34,-34),(34,4),(0,12)),m,10)
    for x in (-24,-8,8,24): p(blob((x-8,-10),(x-8,-38),(x+8,-38),(x+8,-10)),m,5)
    p(taper([(-32,-2),(-6,-2),(10,-8)],[15,14,11]),m,5)
def book(p,s=1):
    p=p.to(T(s=s)); p(poly((-66,6),(-62,-46),(0,-38),(62,-46),(66,6),(0,16)),GOLD,5)
    both(p,lambda q:q(Shape([np.vstack([spline([(0,8),(28,-6),(58,-1)]),spline([(55,-42),(26,-48),(0,-34)])])]),PAGE,5,eng=[[(10,y+2),(48,y-4)] for y in (-28,-20,-12,-4)],ewidth=1.6))
    p(poly((-5,-36),(5,-36),(4,30),(0,22),(-4,30)),RED,2)
def scythe(p,m=STEEL,l=250):
    p(taper([(0,40),(6,-l*.4),(0,-l)],[11,10,11]),WOOD,4,eng=[[(-5,-y),(6,-y-5)] for y in range(0,l-20,16)])
    p(Shape([np.vstack([spline([(-6,-l-14),(60,-l-36),(128,-l-2),(158,-l+64)]),spline([(158,-l+64),(110,-l+22),(56,-l+10),(-4,-l+16)])])]),m,9,eng=[spline([(20,-l-6),(74,-l-10),(128,-l+22)])]); p(circle(0,-l,15),SILVER,6)(circle(0,-l,8),WITHER,5)
def wisp(p,m=None,s=1):
    p=p.to(T(s=s)); m=m or SOUL; p.glow(circle(0,-14,14),'#b45cff',16,.5); p(blob((-4,-34),(-18,-22),(-13,-4),(-10,14),(-20,34),(-30,62),(-4,40),(8,14),(15,-6),(14,-26)),m,7,outline=.6); p(poly((-2,-15),(-11,-22),(-9,-13)).sym(),DARK,2,shadow=0); p(blob((0,-8),(-5,-1),(0,9),(5,-1)),DARK,2,shadow=0)
def wolfside(p): wolf(p,Mat('#0a1626 #30587c #78a8cc #e8f8ff','fur',1,.3),Mat('#2a4458 #88b0c8 #d0ecf8 #ffffff','fur',.6,.3),STORM)
def bearhead(p,s=1):
    p=p.to(T(s=s))
    for a in range(-120,121,20): p.to(T(0,-26,a))(leaf(56,24,0),BEARF,6,shadow=.5)
    p(circle(-34,-62,15).sym(),BEARF,7); p(circle(-34,-62,8).sym(),DARK,3,shadow=0)
    p(blob((0,30),(-28,22),(-46,-10),(-42,-46),(-20,-66),(0,-68),(20,-66),(42,-46),(46,-10),(28,22)),BEARF,17,eng=[[(-30,-52),(-18,-38)],[(30,-52),(18,-38)]])
    p(blob((-18,10),(-18,30),(0,42),(18,30),(18,10)),DARK,5); p(taper([(-13,10),(-14,24),(-10,36)],[8,6,1]).sym(),IVORY,2); p(taper([(-7,40),(-9,30)],[6,1]).sym(),IVORY,2)
    p(blob((0,-24),(-20,-10),(-24,8),(-12,17),(0,12),(12,17),(24,8),(20,-10)),BEARL,9); p(blob((-11,-14),(0,-19),(11,-14),(0,-2)),DARK,4,shadow=0)
    p(taper([(-6,-22),(-22,-34),(-38,-40)],[6,10,2]).sym(),MANE,4); e=circle(-19,-25,4.4).sym(); p.glow(e,'#ffb52e',9,.9,False); p(e,AMBER,3,shadow=0)
    both(p,lambda q:[q(taper([(27,-14-i*0+j*9),(42,-18+j*10)],[5,1.5]),RED,1.5,shadow=0) for i in (0,) for j in range(3)])
def bow(p,m=YEW if 'YEW' in globals() else WOOD):
    def limb(q):
        q(taper([(20,-150),(92,-132),(146,-70),(152,10),(130,66),(150,104)],[16,18,15,12,8,3]),m,6,eng=[spline([(40,-146),(98,-122),(140,-60),(146,20)])],ewidth=2.4)
        q(taper([(150,104),(166,96),(168,78)],[7,5,1]),SILVER,3)
        for x,y,a in ((100,-128,30),(140,-82,55),(152,-26,80)): leaves([LEAF2,LEAF],30,16)(q.to(T(x,y,a)),np.random.default_rng(x))
    p(taper([(-150,104),(0,142),(150,104)],[2,2,2],smooth=False),PEARL,1); both(p,limb)
def arrow(p,l=200):
    p(taper([(0,0),(0,-l)],[6,6],smooth=False),WOOD,2); p(poly((0,-l-40),(-15,-l-2),(0,-l-10),(15,-l-2)),SILVER,5); both(p,lambda q:q(poly((2,4),(18,20),(18,-14),(2,-34)),FEATHER,3))
def wave(p,s=1):
    p=p.to(T(s=s)); p(Shape([np.vstack([spline([(-8,40),(0,-30),(38,-72),(82,-56),(86,-28)]),spline([(86,-28),(66,-40),(48,-26),(56,4),(80,22),(92,40)])[1:]])]),WATER,12,eng=[spline([(10,30),(16,-20),(44,-52),(72,-46)]),spline([(26,32),(32,-10),(48,-36)])],ewidth=2.6)
    for x,y,r in ((84,-32,8),(74,-52,7),(92,-20,5),(58,-68,6)): p(circle(x,y,r),PEARL,5)
def coral(p,s=1):
    p=p.to(T(s=s))
    for q in ([(0,6),(-4,-30),(4,-60)],[(-2,-20),(-22,-38),(-22,-60)],[(2,-28),(22,-42),(26,-64)]): p(taper(q,[12,9,6]),CORAL,5)
def spires(c,m,roof,lightm,angs,seed=1):
    for a,l,w in angs:
        q=c.to(T(*polar(a,R+14),a)); q(poly((-w/2,6),(-w/2,-l*.6),(w/2,-l*.6),(w/2,6)),m,4,eng=[[(-w/2,-l*k),(w/2,-l*k)] for k in (.15,.32,.48)]); q(poly((-w*.72,-l*.58),(0,-l),(w*.72,-l*.58)),roof,5); q(poly((-3,-l*.44),(-3,-l*.3),(3,-l*.3),(3,-l*.44)),lightm,1.5,shadow=0)
def jewel(c,m,trim,col,y=112,r=17):
    c(circle(0,y,r+7),trim,6)(circle(0,y,r),m,r*.8); c.glow(circle(0,y,r),col,14,.7,False)
def capat(p,w,fn,x=24): pair(p,lambda q:fn(q.to(T(sx=-1))),w+x)   # fn drawn with +x pointing outward
SPECS=[]
def spec(cls,name,title,col):
    def d(f): SPECS.append((cls,name,title,col,f)); return f
    return d
@spec('Rogue','Assassination','The Kingslayer','#0e2410')
def f(cv):
    c=Pen(cv,T(RX,14)); both(c,lambda q:dagger(q.to(T(s=1.25)),150,VERD,LEATHER),-104,126,34); ring(cv,BLACK,VERD,24); around(c,thorn(VERD,26,12),range(100,261,16),R+18)
    for x,l in ((-46,44),(-18,62),(12,50),(40,66)): c(taper([(x,96+abs(x)*-.25),(x,112+l*.5),(x,108+l)],[9,4,8]),VENOM,3,outline=.5)
    crown(c.to(T(0,-100)),GOLD,VENOM,True,1.4); jewel(c,VENOM,GOLD,'#8ee61e',104,13)
    p,w,h=bar(cv,BLACK,VERD,''); along(p,thorn(VERD,16,9),range(-150,160,50),h+10); capat(p,w,lambda q:(dagger(q.to(T(-22,0,90)),84,VERD,LEATHER),crown(q.to(T(6,6,0)),GOLD,VENOM,True,.55)))
@spec('Rogue','Combat','Bloodsail Captain','#2a1406')
def f(cv):
    c=Pen(cv,T(RX,14))
    for a in range(0,360,45):
        if a: c.to(T(*polar(a,R+10),a))(taper([(0,0),(0,-22),(0,-34),(0,-54)],[11,8,16,8]),WOOD,5)
    both(c,lambda q:cutlass(q,150),-30,-70,46); ring(cv,WOOD,BRONZE,28,11); around(c,stud(GOLD,5),range(22,360,45),R+16)
    q=c.to(T(0,-92,0,1)); head(q,IVORY,REDLIGHT); q(blob((-37,-46),(-32,-74),(0,-86),(32,-74),(37,-46),(0,-56)),RED,8,eng=[spline([(-34,-52),(0,-62),(34,-52)])]); q(poly((33,-56),(62,-70),(56,-50),(70,-38),(36,-46)),RED,4)
    for x,y in ((-34,108),(-12,120),(12,120),(34,108),(0,104),(-22,98),(22,98)): c(circle(x,y,13),GOLD,5,eng=[[(x-4,y-5),(x+4,y+5)]])
    p,w,h=bar(cv,WOOD,BRONZE,''); along(p,stud(GOLD,5),range(-176,180,88),h+7)
    def cap(q): cutlass(q.to(T(-6,34,58)),70); cutlass(q.to(T(-6,-34,122)).to(T(sx=-1)),70); q(circle(4,0,30),WOOD,6)(circle(4,0,21),GOLD,8); skull(q.to(T(4,16,0,.52)),IVORY,REDLIGHT)
    capat(p,w,cap)
@spec('Rogue','Subtlety','Shadow of Ravenholdt','#2a0408')
def f(cv):
    smoke(cv,RX,14,140,'#0a0608',16,3,.9); c=ring(cv,BLACK,DAG,26); around(c,ragged(CLOAK,66,38),list(range(104,257,15)),R+8,2)
    for s in (1,-1): c.to(T(sx=s))(taper([(26,-108),(74,-92),(108,-44),(112,14),(86,70)],[34,44,40,30,8]),CLOAK,14,eng=[spline([(40,-104),(92,-62),(104,6)]),spline([(50,-90),(84,-52),(98,20)])],ewidth=2.4)
    hood(c.to(T(0,-126)),.95)
    both(c,lambda q:perched(q),100,-30)
    for x,l in ((-26,40),(0,58),(24,36)): c(taper([(x,104),(x,104+l*.6),(x,104+l)],[8,4,8]),BLOOD,3)
    jewel(c,RUBY,DAG,'#ff2020',106,13)
    p,w,h=bar(cv,BLACK,DAG,''); along(p,ragged(CLOAK,20,30),range(-150,160,50),h+6); capat(p,w,lambda q:(ragged(CLOAK,60,50)(q.to(T(-6,14,140)),np.random.default_rng(3)),perched(q.to(T(8,30,0,1.1)))))
def perched(p):
    p(blob((0,0),(-14,-14),(-14,-44),(0,-62),(16,-46),(20,-16),(30,26),(14,14)),SOOT,8,eng=[spline([(4,-40),(14,-14),(22,16)]),spline([(-4,-36),(4,-10),(12,8)])]); p(circle(-4,-64,13),SOOT,7); p(taper([(-12,-66),(-26,-62),(-34,-54)],[9,6,1]),STEEL,3); p(circle(-8,-67,3),RUBY,2,shadow=0,outline=0)
@spec('Druid','Balance',"Elune's Chosen",'#0c1434')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,150),'#7088d0',46,.4); c(crescent(162,142,44,0),MOONW,15); ring(cv,OWL,SILVER,24)
    both(c,lambda q:wing(q,[OWL,FEATHER,OWL],78,7,30,120,24),84,30); owl(c.to(T(0,-116)),1.0)
    for x,y,s in ((-150,-110,1),(152,-96,.8),(-120,-150,.6)): c(star(4,5*s,20*s).tf(T(x,y)),emit('#7088d0','#e8f0ff'),4)
    jewel(c,emit('#5a78d0','#dcecff'),SILVER,'#cfe0ff',112)
    p,w,h=bar(cv,OWL,SILVER,''); along(p,lambda q,g:q(star(4,3.5,12),SILVER,3),range(-132,140,88),h+10); capat(p,w,lambda q:(q(crescent(50,42,17,270).tf(T(16,0)),MOONW,8),q(star(4,8,30).tf(T(0,0)),GOLD,5),q(circle(0,0,8),emit('#5a78d0','#dcecff'),5)))
@spec('Druid','Feral',"Ashamane's Fury",'#241006')
def f(cv):
    global CAT,CATL,MANE
    import sk
    sk.CAT,sk.CATL,sk.MANE=PANTHER,MUZ,SOOT
    c=ring(cv,PANTHER,BRONZE,24); around(c,tuft(PANTHER,30,15,3),list(range(0,360,12)),R+16,5); c(band(R,R+20),PANTHER,9); c(band(R,R+5),BRONZE,3)
    both(c,lambda q:slashes(q,AMBER,96,20,11,3,DARK),118,-58,24); both(c,lambda q:q(taper([(0,0),(14,30),(6,66),(-10,92)],[24,20,12,1]),IVORY,8),60,86,-4)
    both(c,lambda q:bigpaw(q),136,30,-74,.8); catface(c.to(T(0,-128)),1.04); jewel(c,AMBER,BRONZE,'#ff9020',112,14)
    p,w,h=bar(cv,PANTHER,BRONZE,''); along(p,tuft(PANTHER,18,12,3),range(-165,170,30),h+6); pair(p,lambda q:bigpaw(q.to(T(-30,0,86)),1.05),w+24)
@spec('Druid','Restoration','Roots of Nordrassil','#0c200a')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,-40,130),'#7ad050',50,.35); antlers(c.to(T(0,-92)),STAG,1.12)
    def side(q):
        q(taper([(0,-120),(70,-104),(116,-40),(112,40),(66,104),(24,150)],[30,34,30,28,24,4]),BARK,12,eng=[spline([(20,-114),(100,-50),(104,30),(60,100)])],ewidth=3); q(taper([(90,76),(120,110),(150,116)],[20,12,2]),BARK,6); q(taper([(60,106),(76,150),(100,168)],[16,10,2]),BARK,5)
    both(c,side); g=np.random.default_rng(4)
    for i in range(34): x=g.uniform(-104,104); y=-112-34*math.sqrt(max(0,1-(x/108)**2))+g.uniform(-12,34); leaves([LEAF,LEAF2],36,22)(c.to(T(x,y,x*.6)),g)
    ring(cv,BARK,GOLD,14); 
    for x,y in ((-70,-128),(-20,-150),(34,-146),(84,-116)): flower(c.to(T(x,y)),Mat('#7c2c50 #d0769c #ffc0d6 #ffffff',amt=.3,spec=.3),GOLD,13)
    jewel(c,HEAL,GOLD,'#a6f060',112)
    p,w,h=bar(cv,BARK,GOLD,''); along(p,leaves([LEAF,LEAF2],22,13),range(-160,170,40),h+6)
    def cap(q): antlers(q.to(T(-10,0,90)),STAG,.55); leaves([LEAF,LEAF2],38,22,5)(q.to(T(-4,-22,20)),np.random.default_rng(2)); leaves([LEAF,LEAF2],38,22,5)(q.to(T(-4,22,160)),np.random.default_rng(3)); q(circle(0,0,18),GOLD,5)(circle(0,0,12),HEAL,8)
    capat(p,w,cap)
@spec('Mage','Arcane','Eye of the Kirin Tor','#180a30')
def f(cv):
    c=Pen(cv,T(RX,14)); spires(c,VIOLET,GOLD,ARCANE,[(a,l,w) for a,l,w in ((-116,66,22),(-94,92,28),(-72,72,22),(72,72,22),(94,92,28),(116,66,22))])
    c(band(R+30,R+36),GOLD,3); ring(cv,VIOLET,GOLD,26); around(c,rune(ARCANE,None,11),range(15,360,30),R+11)
    q=c.to(T(0,-140))
    for a in range(-75,76,25): q.to(T(*polar(a,30),a))(blade(62 if a%50 else 48,13,.9),GOLD,4)
    for a in (150,180,210): q.to(T(*polar(a,22),a))(blade(40,13,.9),GOLD,4)
    eyeball(q,ARCANE,GOLD,1,'#c070ff'); jewel(c,ARCANE,GOLD,'#e07cff',114)
    p,w,h=bar(cv,VIOLET,GOLD,''); along(p,rune(ARCANE,None,8),range(-132,140,88),h+4)
    def cap(q):
        for a in (30,60,90,120,150): q.to(T(*polar(a,14),a))(blade(52,11,.9),GOLD,3)
        eyeball(q,ARCANE,GOLD,.52,'#c070ff')
    capat(p,w,cap)
@spec('Mage','Fire','The Sunstrider Phoenix','#300c02')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#ff6a10',56,.5); both(c,lambda q:wing(q,[FLAMEMAT,GOLD,MOLTEN],150,10,8,125,30,6),66,-10)
    around(c,fire([FLAMEMAT,MOLTEN],56,24),range(130,235,13),R+8,3); ring(cv,RED,GOLD,24); q=c.to(T(0,-106,0,1.3))
    for a in (-34,-17,0,17,34): q.to(T(0,-44,a))(flame(58,18,a*.3),MOLTEN if a%34 else FLAMEMAT,5)
    q(blob((0,26),(-26,10),(-22,-26),(-26,-52),(0,-66),(26,-52),(22,-26),(26,10)),FLAMEMAT,14); q(poly((-13,-34),(13,-34),(7,-10),(0,6),(-7,-10)),GOLD,6); e=poly((-10,-38),(-26,-48),(-20,-36)).sym(); q.glow(e,'#ffe9a0',10,.9,False); q(e,HOLY,2,shadow=0)
    jewel(c,MOLTEN,GOLD,'#ff8a1c',110)
    p,w,h=bar(cv,RED,GOLD,''); along(p,fire([FLAMEMAT],20,14),range(-160,170,40),h+8); capat(p,w,lambda q:(wing(q.to(T(-20,30)),[FLAMEMAT,GOLD,MOLTEN],84,7,18,112,22,4),q(circle(-4,10,17),GOLD,5),q(circle(-4,10,11),MOLTEN,8)))
@spec('Mage','Frost',"Alodi's Vigil",'#061a34')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#5aa8e8',46,.35); around(c,shard([ICE,DEEPICE],64,24,3),[a for a in range(24,337,17)],R+14,6); ring(cv,DEEPICE,SILVER,24)
    q=c.to(T(0,-94)); both(q,lambda z:z(taper([(6,0),(44,-20),(58,-70),(26,-118)],[18,17,12,1]),SILVER,7,eng=[spline([(16,-6),(46,-30),(50,-70)])]))
    q(crystal(116,46,.05).tf(T(0,-4)),ICE,10,eng=[[(0,-6),(2,-110)],[(0,-60),(-22,-72)],[(0,-60),(22,-66)]]); q.glow(crystal(116,46),'#a8ecff',16,.4,False); q(circle(0,0,18),SILVER,6)(circle(0,0,11),emit('#2c6cc0','#c8f4ff'),7)
    around(c,lambda p,g:p(taper([(0,-6),(0,34)],[13,1]),ICE,4),(150,165,180,195,210),R+24); jewel(c,emit('#2c6cc0','#c8f4ff'),SILVER,'#a8ecff',108)
    p,w,h=bar(cv,DEEPICE,SILVER,''); g=np.random.default_rng(5)
    for x in range(-160,170,32): p.to(T(x,h+8))(taper([(0,0),(0,g.uniform(16,34))],[13,1]),ICE,4)
    capat(p,w,lambda q:([q.to(T(-10,y,a))(crystal(l,22),m,6,eng=[[(0,0),(1,-l*.9)]]) for y,a,l,m in ((-24,40,60,DEEPICE),(24,140,60,DEEPICE),(-10,66,76,ICE),(12,114,76,ICE),(0,90,88,ICE))],q(circle(-8,0,16),SILVER,5),q(circle(-8,0,10),emit('#2c6cc0','#c8f4ff'),7)))
@spec('Priest','Discipline','Balance of Light and Shadow','#14141e')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX-60,14,90),'#ffe7a0',44,.35); cv.glow(circle(RX+60,14,90),'#7a30c0',44,.45)
    wing(c.to(T(-74,-20,sx=-1)),[WHITE,FEATHER,WHITE],132,9,5,112,27); wing(c.to(T(74,-20)),[SHAD,VOIDSKIN,SHAD],132,9,5,112,27)
    c(band(R,R+26,180,360),PALESTONE,10)(band(R,R+26,0,180),VOIDSKIN,10)(band(R,R+6),GOLD,3)
    q=c.to(T(0,-92)); q(poly((-7,20),(-6,-74),(6,-74),(7,20)),GOLD,4); q(crescent(38,30,14,270).tf(T(0,-62)),GOLD,5); q(crescent(38,30,14,90).tf(T(0,-62)),SILVER,5)
    q(Shape([[(0,-86),(-24,-62),(0,-38)]]),HOLY,8); q(Shape([[(0,-86),(24,-62),(0,-38)]]),SHADOWLIGHT,8); q.glow(gem(40,40).tf(T(0,-62)),'#ffd8ff',18,.5,False)
    both(c,lambda z:None); c(taper([(-70,100),(0,120),(70,100)],[6,8,6]),GOLD,3)
    for s,m in ((-1,HOLY),(1,SHADOWLIGHT)): chain(cv,[(RX+s*66,118),(RX+s*66,140)],GOLD,6); c(Shape([spline([(s*66-26,136),(s*66,164),(s*66+26,136)])]),GOLD,5); c(circle(s*66,136,11),m,8)
    p,w,h=bar(cv,PALESTONE,GOLD,''); p(Shape([[(0,-h-13),(w+13,-h-13),(w+13,h+13),(0,h+13)]],[[(0,-h),(w,-h),(w,h),(0,h)]]),VOIDSKIN,6)
    wing(p.to(T(-w-6,26,sx=-1)),[WHITE,FEATHER,WHITE],80,7,20,110,22); wing(p.to(T(w+6,26)),[SHAD,VOIDSKIN,SHAD],80,7,20,110,22)
    for s,m in ((-1,HOLY),(1,SHADOWLIGHT)): p(circle(s*(w+18),6,17),GOLD,5)(circle(s*(w+18),6,11),m,8)
@spec('Priest','Holy','Spirit of Redemption','#2a2008')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,-60,150),'#ffe7a0',60,.45); both(c,lambda q:wing(q,[WHITE,FEATHER,WHITE],168,11,-6,120,30),50,-40)
    ring(cv,PALESTONE,GOLD,24); q=c.to(T(0,-112)); q.glow(circle(0,-42,44),'#fff0b0',22,.7); q(band(46,53).tf(T(0,-36)),GOLD,3)
    for a in range(-60,61,20): q.to(T(*polar(a,54),a)).to(T(0,-36))(blade(18,7,.9),GOLD,2)
    q(blob((0,30),(-46,32),(-40,-8),(-28,-52),(0,-74),(28,-52),(40,-8),(46,32)),WHITE,14,eng=[spline([(-34,26),(-28,-20),(-8,-66)]),spline([(34,26),(28,-20),(8,-66)])]); q(blob((0,2),(-19,-12),(-20,-36),(0,-56),(20,-36),(19,-12)),HOLY,9,shadow=0); q(taper([(-24,26),(0,12),(24,26)],[10,13,10]),GOLD,4)
    around(c,lambda p,g:p(feather(48,22),WHITE,5,eng=[[(0,0),(0,-42)]]),(145,162,180,198,215),R+14); jewel(c,HOLY,GOLD,'#ffd76e',110)
    p,w,h=bar(cv,PALESTONE,GOLD,''); along(p,stud(GOLD,5),range(-176,180,88),h+7); capat(p,w,lambda q:(wing(q.to(T(-20,28)),[WHITE,FEATHER,WHITE],86,8,10,112,23),q(band(12,17).tf(T(-4,6)),GOLD,3),q(circle(-4,6,12),HOLY,9)))
@spec('Priest','Shadow','Whispers of the Old Gods','#1a0626')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#a020a0',50,.4); around(c,tentacle(VOIDSKIN,SHADOWLIGHT,96,28),[34,58,82,106,130,154,180,206,230,254,278,302,326],R+8,7); ring(cv,VOIDSKIN,SHAD,28,13)
    for a in (40,75,110,145,215,250,285,320): eyeball(c.to(T(*polar(a,R+14),a)),SHADOWLIGHT,VOIDSKIN,.2)
    q=c.to(T(0,-138)); both(q,lambda z:[z(taper([(x,-24),(x*1.4+8,-64),(x*1.1,-l)],[20,13,1]),VOIDSKIN,7) for x,l in ((8,108),(34,86),(54,56))]); eyeball(q,SHADOWLIGHT,VOIDSKIN,1.12); jewel(c,SHADOWLIGHT,VOIDSKIN,'#f03cc8',110,14)
    p,w,h=bar(cv,VOIDSKIN,SHAD,''); along(p,thorn(VOIDSKIN,20,13),range(-160,170,40),h+8)
    def cap(q):
        for y,a in ((-20,50),(0,86),(20,126)): tentacle(VOIDSKIN,SHADOWLIGHT,74,22)(q.to(T(-10,y,a)),np.random.default_rng(int(a)))
        eyeball(q.to(T(-2,0)),SHADOWLIGHT,VOIDSKIN,.52)
    capat(p,w,cap)
@spec('Paladin','Holy','Dawn of the Lightbringer','#2c1c06')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,150),'#ffd070',56,.5)
    for i,a in enumerate(range(0,360,15)): c.to(T(*polar(a,R+16),a))(blade((66 if i%2==0 else 40),18 if i%2==0 else 12,.92),GOLD if i%2==0 else HOLY,5,shadow=.4)
    ring(cv,IVORY,GOLD,28,11); around(c,stud(GOLD,4.5),range(0,360,30),R+16); book(c.to(T(0,-112)),1.12); q=c.to(T(0,-168)); q.glow(circle(0,0,18),'#fff0b0',26,.9); q(circle(0,0,17),HOLY,14)
    jewel(c,HOLY,GOLD,'#ffcf9a',112)
    p,w,h=bar(cv,IVORY,GOLD,''); along(p,lambda q,g:q(blade(14,12,.9),GOLD,3),range(-154,160,44),h+10)
    def cap(q):
        for a in range(0,181,20): q.to(T(-6,0)).to(T(*polar(a,18),a))(blade(54 if a%40==20 else 34,13,.92),GOLD,4)
        q(circle(-6,0,24),IVORY,6)(circle(-6,0,16),HOLY,11)
    capat(p,w,cap)
@spec('Paladin','Protection',"Tyr's Guard",'#081634')
def f(cv):
    c=Pen(cv,T(RX,14)); shield(c.to(T(0,186)),ENAM,SILVER,None,262,312)
    ring(cv,ENAM,GOLD,24); around(c,stud(SILVER,6),range(15,360,30),R+13)
    q=c.to(T(0,-104)); q(band(48,58).tf(T(0,-22)),GOLD,5); q(circle(0,-22,48),ENAM,18); fist(q.to(T(0,-14)),SILVER,1.12); jewel(c,emit('#1c5cc0','#c8e8ff'),GOLD,'#bfe0ff',112)
    p,w,h=bar(cv,ENAM,GOLD,''); along(p,stud(SILVER,5),range(-176,180,44),h+7); capat(p,w,lambda q:(shield(q.to(T(4,50)),ENAM,SILVER,None,84,104),fist(q.to(T(4,2)),SILVER,.6)))
@spec('Paladin','Retribution','The Ashbringer','#300808')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#ffb040',56,.45); q=c.to(T(0,-150,180)); q.glow(blade(330,56),'#ffc860',22,.8); q(blade(350,56,.14),SILVER,11,eng=[[(0,-6),(0,-300)]],ewidth=5); q(blade(338,16,.1),HOLY,3,shadow=0)
    both(c,lambda q:[q(poly((0,0),(l*.3,-w*.5),(l,0),(l*.3,w*.5)),RED,5) for l,w in ()]) ; both(c,lambda q:[q.to(T(R*.84,y,a))(flame(l,28,8),FLAMEMAT,6) for y,a,l in ((-60,52,74),(-20,70,92),(24,92,80),(60,118,58))])
    ring(cv,RED,GOLD,26); around(c,lambda p,g:p(gem(11,17),GOLD,3),range(15,360,30),R+16)
    q=c.to(T(0,-140)); both(q,lambda z:z(taper([(0,6),(44,2),(84,-18),(98,-50)],[34,26,18,2]),GOLD,8,eng=[spline([(16,4),(52,-2),(82,-26)])])); q(poly((-8,-10),(-7,-66),(7,-66),(8,-10)),RED,4,eng=[[(-8,y),(8,y-6)] for y in range(-56,-10,10)]); q(circle(0,-74,14),GOLD,8)
    q(circle(0,4,30),GOLD,8)(circle(0,4,19),HOLY,14); q.glow(circle(0,4,19),'#fff0b0',22,.9,False)
    p,w,h=bar(cv,RED,GOLD,''); along(p,lambda q,g:q(gem(12,16),GOLD,3),range(-132,140,88),h+8); capat(p,w,lambda q:(q.to(T(-14,0,90))(blade(98,26,.25),SILVER,7,eng=[[(0,-6),(0,-76)]],ewidth=3),both(q.to(T(-10,0,90)),lambda z:z(taper([(0,4),(26,0),(46,-22)],[18,14,2]),GOLD,5)),q(circle(-10,0,16),GOLD,5),q(circle(-10,0,10),HOLY,7)))
@spec('Warlock','Affliction','The Deadwind Harvester','#180c24')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#7a30b0',50,.4); scythe(c.to(T(-118,120,0)),STEEL,250)
    ring(cv,OLDBONE,SHAD,24); around(c,rib(OLDBONE,46,13,20),(120,138,156,204,222,240),R+14); around(c,ragged(SHAD,52,34),(168,180,192),R+12)
    wisp(c.to(T(112,-52,24)),None,1.15); wisp(c.to(T(140,30,40)),None,.85); wisp(c.to(T(-146,52,-30)),None,.7)
    q=c.to(T(0,-90)); q(blob((0,20),(-48,22),(-48,-30),(-26,-76),(0,-92),(26,-76),(48,-30),(48,22)),SHAD,14,eng=[spline([(-34,10),(-34,-36),(-10,-82)]),spline([(34,10),(34,-36),(10,-82)])]); head(q.to(T(0,4,0,.82)),OLDBONE,WITHER); jewel(c,WITHER,OLDBONE,'#b45cff',112,14)
    p,w,h=bar(cv,OLDBONE,SHAD,''); along(p,spike(OLDBONE,22,11,5),range(-160,170,40),h+8); capat(p,w,lambda q:(scythe(q.to(T(-20,62,0,.46)),STEEL,230),wisp(q.to(T(26,20)),None,.95)))
@spec('Warlock','Demonology',"The Skull of Thal'kiel",'#0a1e06')
def f(cv):
    c=Pen(cv,T(RX,14)); c.glow(band(R+34,R+42),'#66f020',16,.8); c(band(R+34,R+39),FEL,2,shadow=0,outline=0); c(taper([polar(a,R+36) for a in (0,144,288,72,216,0)],[4,4],smooth=False),FEL,1.5,shadow=0,outline=0)
    for a in (72,144,216,288): c(circle(*polar(a,R+37),17),SOOT,5); rune(FEL,None)(c.to(T(*polar(a,R+31),a)),np.random.default_rng(a))
    ring(cv,SOOT,GOLD,26); around(c,spike(IRON,26,14,4),(100,115,130,160,200,230,245,260),R+20)
    q=c.to(T(0,-92,0,1.12)); q(taper([(18,-52),(58,-54),(84,-88),(66,-132)],[26,22,14,1]).sym(),SOOT,9,eng=[[(38,-68),(42,-44)],[(56,-68),(66,-46)],[(-38,-68),(-42,-44)],[(-56,-68),(-66,-46)]],ewidth=3); head(q,GOLD,FEL); q(gem(13,18).tf(T(0,-56)),FEL,4)
    both(c,lambda z:None); chain(cv,[(RX-88,82),(RX-50,132),(RX,118),(RX+50,132),(RX+88,82)],IRON,8); jewel(c,FEL,GOLD,'#66f020',114)
    p,w,h=bar(cv,SOOT,GOLD,''); along(p,rune(FEL,None,8),range(-132,140,88),h+4)
    def cap(q): q=q.to(T(0,30,0,.72)); q(taper([(18,-52),(58,-54),(84,-88),(66,-132)],[26,22,14,1]).sym(),SOOT,9); head(q,GOLD,FEL)
    capat(p,w,cap,30)
@spec('Warlock','Destruction','Fall of the Infernal','#2c0c02')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#ff4c10',56,.5); around(c,fire([FLAMEMAT,MOLTEN],84,34),range(30,331,20),R+6,3); around(c,rock(MAG,EMBER,32),range(0,360,21),R+20,9); ring(cv,MAG,RUST,16)
    q=c.to(T(0,-116))
    for a in (-50,-25,0,25,50): q.to(T(0,-40,a))(flame(82,32,a*.2),FLAMEMAT,6); q.to(T(0,-40,a))(flame(50,18,a*.2),MOLTEN,4,shadow=0,outline=0)
    both(q,lambda z:z(poly((38,-20),(74,-40),(88,-84),(60,-62),(34,-52)),MAG,8)); q(poly((-46,20),(-56,-24),(-34,-64),(0,-74),(34,-64),(56,-24),(46,20),(22,36),(-22,36)),MAG,14,eng=[[(-20,-66),(-8,-44),(-18,-30)],[(28,-60),(18,-40)]],ewidth=3)
    e=poly((-9,-14),(-38,-32),(-34,-12),(-16,-6)).sym(); q.glow(e,'#ffa030',16,1,False); q(e,MOLTEN,3,shadow=0); m=poly((-30,8),(-18,2),(-10,9),(0,2),(10,9),(18,2),(30,8),(20,24),(8,18),(0,25),(-8,18),(-20,24)); q.glow(m,'#ffa030',12,.9,False); q(m,MOLTEN,3,shadow=0)
    p,w,h=bar(cv,MAG,RUST,''); along(p,rock(MAG,EMBER,13),range(-165,170,47),h+12)
    def cap(q): fire([FLAMEMAT,MOLTEN],74,34)(q.to(T(8,-6,76)),np.random.default_rng(1)); fire([FLAMEMAT,MOLTEN],70,30)(q.to(T(4,18,108)),np.random.default_rng(2)); fire([FLAMEMAT,MOLTEN],60,28)(q.to(T(2,-22,40)),np.random.default_rng(4)); [rock(MAG,EMBER,26)(q.to(T(x,y)),np.random.default_rng(x+40)) for x,y in ((-6,-12),(2,34),(-12,16))]
    capat(p,w,cap)
@spec('Shaman','Elemental','Wrath of the Windlord','#0a1628')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#5090e0',50,.4)
    for i,(y,wd) in enumerate(((104,84),(126,62),(146,42),(164,24),(180,10))): c(taper([(-wd,y-5),(-wd*.4,y+8),(wd*.4,y+7),(wd,y-7)],[8,22,22,6]),CLOUD,8,eng=[spline([(-wd*.8,y),(0,y+10),(wd*.8,y-2)])])
    g=np.random.default_rng(2)
    for a in list(range(20,150,13))+list(range(211,341,13)): r=g.uniform(20,32); c(circle(*polar(a,R+22),r),CLOUD,r*.7)
    for a,b in ((52,20),(84,-10),(116,10),(-52,-20),(-84,10),(-116,-10)): bolt(STORM,78,11)(c.to(T(*polar(a,R+16),a+b)),np.random.default_rng(abs(a)))
    ring(cv,BASALT,SILVER,22); q=c.to(T(0,-104)); both(q,lambda z:z(taper([(20,-46),(56,-52),(78,-86),(66,-124)],[24,20,13,1]),CLOUD,8,eng=[spline([(28,-46),(60,-60),(72,-92)])]))
    q(blob((0,26),(-34,18),(-44,-16),(-34,-54),(0,-70),(34,-54),(44,-16),(34,18)),CLOUD,16); q(taper([(-6,-26),(-22,-36),(-42,-38)],[6,13,3]).sym(),BASALT,4); e=poly((-8,-20),(-32,-32),(-26,-18)).sym(); q.glow(e,'#a8e4ff',16,1,False); q(e,STORM,3,shadow=0)
    q(taper([(-4,2),(-20,10),(-30,40)],[10,15,1]).sym(),CLOUD,5); q(taper([(0,8),(0,50)],[20,1]),CLOUD,6)
    p,w,h=bar(cv,BASALT,SILVER,''); along(p,bolt(STORM,16,4),range(-132,140,88),h+12)
    def cap(q): [bolt(STORM,86,12)(q.to(T(0,0,a)),np.random.default_rng(a)) for a in (48,90,132)]; [q(circle(x,y,r),CLOUD,r*.7) for x,y,r in ((-4,-26,22),(-4,26,22),(12,0,27))]; q(circle(4,0,14),SILVER,5)(circle(4,0,9),STORM,6)
    capat(p,w,cap)
@spec('Shaman','Enhancement','Legacy of the Doomhammer','#1c1208')
def f(cv):
    c=Pen(cv,T(RX,14)); hammer(c.to(T(0,-60,0,1.5)),62,IRON); around(c,tuft(FURTAN,38,16,3),range(100,261,13),R+14,4); ring(cv,WOOD,BRONZE,28,11); both(c,lambda q:wolfside(q),124,44,6,1.15)
    for a in range(0,360,24): c.to(T(*polar(a,R+16),a))(poly((-5,-14),(5,-14),(6,14),(-6,14)),LEATHER,4)
    both(c,lambda q:bolt(STORM,64,9)(q,np.random.default_rng(8)),86,-150,70); both(c,lambda q:q(taper([(0,0),(2,20),(-2,42)],[14,11,1]),IVORY,5),34,104); jewel(c,STORM,BRONZE,'#3fe6d0',112)
    p,w,h=bar(cv,WOOD,BRONZE,''); along(p,lambda q,g:q(poly((-6,8),(6,8),(6,-10),(-6,-10)),LEATHER,4),range(-176,180,44),h+6); capat(p,w,lambda q:hammer(q.to(T(-40,0,90)),66,IRON),24)
@spec('Shaman','Restoration',"The Tidehunter's Gift",'#04222a')
def f(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,130),'#30c0c0',46,.35); both(c,lambda q:wave(q,1.15),72,60,8); both(c,lambda q:wave(q,.95),78,-26,-14); both(c,lambda q:coral(q,.8),52,-88,26); ring(cv,WATER,PEARL,24); around(c,stud(PEARL,5.5),range(15,360,30),R+15)
    q=c.to(T(0,-88)); q(taper([(0,20),(0,-88)],[12,10],smooth=False),GOLD,4); both(q,lambda z:z(taper([(0,-46),(32,-54),(40,-86),(30,-124)],[14,13,10,1]),GOLD,5)); q(poly((0,-142),(-13,-100),(0,-84),(13,-100)),GOLD,5); q(circle(0,-62,23),GOLD,6)(circle(0,-62,17),TIDE,13); q.glow(circle(0,-62,17),'#a0fff0',20,.8,False)
    for i in range(-3,4): c.to(T(0,132,i*20))(leaf(56,22),PEARL,5,eng=[[(0,-6),(0,-48)]])
    c(circle(0,128,12),TIDE,8)
    p,w,h=bar(cv,WATER,PEARL,''); along(p,stud(PEARL,5),range(-176,180,44),h+8); capat(p,w,lambda q:(wave(q.to(T(-24,14)),.86),q(circle(-8,4,14),GOLD,5),q(circle(-8,4,9),TIDE,6)))
@spec('Hunter','Beast Mastery','The Pack of Rexxar','#22140a')
def f(cv):
    c=Pen(cv,T(RX,14)); both(c,lambda q:axe(q,STEEL,WOOD,BRONZE,190),-40,110,-50,.95); around(c,tuft(BEARF,34,17,3),range(90,271,12),R+14,4); ring(cv,BEARF,BRONZE,26,12); both(c,lambda q:q(taper([(0,0),(2,22),(-3,46)],[15,12,1]),IVORY,5),28,106); both(c,lambda q:q(taper([(0,0),(2,18),(-3,38)],[13,10,1]),IVORY,5),58,90)
    bearhead(c.to(T(0,-126)),1.18); jewel(c,AMBER,BRONZE,'#ffa826',110,14)
    p,w,h=bar(cv,BEARF,BRONZE,''); along(p,tuft(BEARF,18,12,3),range(-165,170,30),h+6)
    def cap(q): axe(q.to(T(-26,40,58,.62)),STEEL,WOOD,BRONZE,100); q=q.to(T(8,30)); paw(q.to(T(0,0,0,1.35)),BEARF,IVORY)
    capat(p,w,cap)
@spec('Hunter','Marksmanship','Bow of the Ancient Keepers','#0e1c10')
def f(cv):
    c=Pen(cv,T(RX,14)); bow(c); ring(cv,BARK,SILVER,22); around(c,stud(SILVER,4.5),range(15,360,30),R+13); both(c,lambda q:wing(q,[FEATHER,WHITE,FEATHER],86,7,24,104,22),22,-112); arrow(c.to(T(0,-108,0,1)),92)
    q=c.to(T(0,-112)); q(gem(40,52),SILVER,6); q(leaf(34,22).tf(T(0,17)),LEAF2,4,eng=[[(0,14),(0,-12)]]); leaves([LEAF,LEAF2],38,22,5)(c.to(T(0,124,180)),np.random.default_rng(3)); jewel(c,emit('#2c6cc0','#c8f4ff'),SILVER,'#dff2ff',110,13)
    p,w,h=bar(cv,BARK,SILVER,''); along(p,leaves([LEAF2],16,10,1),range(-154,160,44),h+8); capat(p,w,lambda q:(q(taper([(-14,-70),(26,-46),(36,0),(26,46),(-14,70)],[4,12,15,12,4]),WOOD,5),q(taper([(-14,-70),(-14,70)],[2,2],smooth=False),PEARL,1),arrow(q.to(T(-26,0,90,.8)),66),leaves([LEAF,LEAF2],26,15)(q.to(T(34,-26,60)),np.random.default_rng(1)),leaves([LEAF,LEAF2],26,15)(q.to(T(34,26,120)),np.random.default_rng(2))))
@spec('Hunter','Survival',"The Wyvern's Sting",'#201406')
def f(cv):
    import sk
    sk.CAT,sk.CATL,sk.MANE=WYV,BEARL,BEARF
    c=Pen(cv,T(RX,14)); both(c,lambda q:batwing(q,WYVW,128),62,-30); ring(cv,IRON,RUST,24)
    for a in range(112,250,17): c.to(T(*polar(a,R+18),a))(poly((-10,6),(0,-34),(10,6)),STEEL,5)
    pts=spline([(-60,96),(-10,142),(66,132),(118,84),(138,26)],n=5)
    for i,(x,y) in enumerate(pts): c(circle(x,y,19-i*.32),WYV,8)
    c(circle(138,18,16),WYVW,9); c(taper([(138,10),(150,-14),(132,-44)],[18,12,1]),SOOT,5); c.glow(circle(132,-44,5),'#a0ea28',10,.9); c(circle(132,-46,4.5),VENOM,3)
    catface(c.to(T(0,-128)),1.0); both(c,lambda q:q(taper([(24,-176),(46,-196),(44,-224)],[14,10,1]),IVORY,5))
    p,w,h=bar(cv,IRON,RUST,''); along(p,lambda q,g:q(poly((-7,4),(0,-20),(7,4)),STEEL,3),range(-160,170,40),h+10)
    def cap(q): [q(circle(x,y,r),WYV,7) for x,y,r in ((-10,28,17),(10,34,16),(28,26,15),(38,8,14))]; q(taper([(40,0),(36,-28),(8,-44)],[19,14,1]),SOOT,6); q(circle(8,-44,5),VENOM,3)
    capat(p,w,cap)
def go(i):
    cls,name,title,col,fn=SPECS[i]; cv=Canvas(W,H,2,'l%d'%i); fn(cv); live(cv)
    a=to_image(cv.finish()); y,x=np.mgrid[0:H,0:W]; k=np.array([int(col[j:j+2],16) for j in (1,3,5)])
    g=np.clip(1-np.hypot((x-W*.4)/W,(y-H/2)/H)*1.2,0,1)[...,None]; bg=np.array([13,14,19])+k*g*1.2
    im=Image.fromarray(np.dstack([bg.clip(0,255),np.full((H,W),255)]).astype(np.uint8),'RGBA'); im.alpha_composite(a); im.convert('RGB').save(f'{sys.argv[2]}/L{i:02d}.png')
if __name__=='__main__':
    ids=[int(v) for v in sys.argv[3:]] or list(range(len(SPECS)))
    with ProcessPoolExecutor(4) as p: list(p.map(go,ids))
    for n in range(2):
        s=Image.new('RGB',(3*620+20,4*340))
        for k in range(12): s.paste(Image.open(f'{sys.argv[2]}/L{n*12+k:02d}.png').resize((620,330),3),((k%3)*630,(k//3)*340))
        s.save(f'{sys.argv[2]}/lore{n}.png')
