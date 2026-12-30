import sys, math, numpy as np
sys.path.insert(0, sys.argv[1]+'/tools/art')
from concurrent.futures import ProcessPoolExecutor
from pyart.growth import *
from pyart.theme import Pen
from pyart.render import Canvas, to_image
from PIL import Image
W,H=940,500; RX,BX=-275,185; R=88
BLACK=Mat('#020203 #0c0b10 #211e28 #5a5266','leather',.8,.5); CLOAK=Mat('#020103 #0d090d #241a20 #5c4048','cloth',1,.3)
INNER=Mat('#060003 #26050a #54101a #a03038','cloth',.8,.3); DAG=Mat('#0a0c14 #3a4054 #8a92ac #f4f6ff','brushed',.5,1)
NIGHT=Mat('#05060c #141828 #2c3450 #6a78a4','stone',.8,.4); MOON=Mat('#4a0a0c #b02a22 #ec6a4c #ffe0c0','stone',.5,.5)
CAT=Mat('#120803 #4a2a12 #90561e #dca050','fur',1.2,.15); CATL=Mat('#3a2410 #9a7040 #d8b078 #fff0cc','fur',.7,.15); MANE=Mat('#060302 #21130a #48290f #8a5a26','fur',1.3,.1)
IVORY=Mat('#33261a #9a8560 #dfcfa4 #fffbe6','grain',.4,.6); AMBER=emit('#a84604','#ff9a20','#fff0b0'); RUBY=emit('#6a0206','#ff2a24','#ffd0c8')
def dagger(p,l=86,m=DAG,wrap=INNER,trim=SOOT):
    p(poly((-8,0),(-10,-l*.55),(0,-l),(10,-l*.55),(8,0)),m,6,eng=[[(0,-6),(0,-l*.82)]],ewidth=2.4)
    p(taper([(-26,-8),(-16,3),(0,0),(16,3),(26,-8)],[2,8,10,8,2]),trim,4)
    p(poly((-5,2),(-5,32),(5,32),(5,2)),wrap,4,eng=[[(-5,y),(5,y+5)] for y in (8,15,22)])(circle(0,38,8),trim,5)(circle(0,38,4),RUBY,3,shadow=0)
def hood(p,s=1):
    p=p.to(T(s=s))
    p(blob((0,34),(-66,40),(-78,4),(-56,-50),(-24,-92),(6,-112),(30,-88),(56,-50),(78,4),(66,40)),CLOAK,22,eng=[spline([(-60,34),(-50,-20),(-10,-88)]),spline([(60,34),(48,-20),(14,-86)]),spline([(-70,20),(-62,-20),(-36,-62)]),spline([(70,20),(62,-20),(36,-62)])],ewidth=2.6)
    p(blob((0,36),(-40,22),(-44,-14),(-22,-52),(0,-70),(22,-52),(44,-14),(40,22)),INNER,8)
    p(blob((0,34),(-33,20),(-37,-14),(-18,-46),(0,-60),(18,-46),(37,-14),(33,20)),DARK,10,shadow=0)
    e=poly((-7,-8),(-27,-19),(-22,-6),(-11,-2)).sym(); p.glow(e,'#ff2020',15,1,behind=False); p(e,RUBY,3,shadow=0,outline=0)
    p(taper([(-50,40),(0,31),(50,40)],[14,12,14]),CLOAK,5)
def catface(p,s=1):
    p=p.to(T(s=s)); g=np.random.default_rng(4)
    for i in range(17):
        a=-118+i*236/16; p.to(T(0,-28,a))(leaf(74+g.uniform(-9,12),25,g.uniform(-7,7)),MANE,7,shadow=.5)
    p(blob((-24,-62),(-54,-88),(-62,-60),(-48,-36)).sym(),CAT,7); p(blob((-32,-62),(-51,-77),(-54,-58),(-44,-46)).sym(),DARK,4,shadow=0)
    p(blob((0,34),(-22,30),(-40,10),(-52,-14),(-46,-50),(-20,-70),(0,-72),(20,-70),(46,-50),(52,-14),(40,10),(22,30)),CAT,18,
      eng=[[(-10,-68),(-6,-48)],[(10,-68),(6,-48)],[(-24,-64),(-15,-48)],[(24,-64),(15,-48)],[(-48,-22),(-32,-18)],[(48,-22),(32,-18)],[(-46,-10),(-32,-8)],[(46,-10),(32,-8)]],ewidth=3.4)
    p(blob((-24,6),(-22,30),(0,44),(22,30),(24,6)),DARK,6)
    p(blob((0,42),(-12,33),(0,22),(12,33)),CRIMSON,4,shadow=0)
    p(taper([(-17,8),(-18,26),(-13,43)],[11,8,1]).sym(),IVORY,3); p(taper([(-13,42),(-15,33),(-12,24)],[8,5,1]).sym(),IVORY,2)
    p(blob((0,-8),(-20,-4),(-26,8),(-14,16),(0,10),(14,16),(26,8),(20,-4)),CATL,8,eng=[[(0,-2),(0,10)]])
    p(poly((-8,-42),(8,-42),(12,-10),(-12,-10)),CAT,6,shadow=0,outline=0); p(blob((-12,-12),(0,-15),(12,-12),(0,1)),DARK,4,shadow=0)
    p(taper([(-5,-20),(-22,-36),(-46,-46)],[7,15,3]).sym(),MANE,5)
    e=poly((-9,-17),(-17,-26),(-38,-33),(-30,-19),(-19,-15)).sym(); p.glow(e,'#ff9020',10,.8,behind=False); p(e,AMBER,3,shadow=0); p(circle(-23,-22.5,2.2,4.5).sym(),DARK,2,shadow=0,outline=0)
def bigpaw(p,s=1):
    p=p.to(T(s=s)); p(blob((0,30),(-24,26),(-32,-2),(-24,-20),(24,-20),(32,-2),(24,26)),CAT,12)
    for x,y in ((-25,-20),(-9,-28),(9,-28),(25,-20)):
        p(taper([(x,y-8),(x*1.08,y-26),(x*.95+2,y-42)],[11,8,1]),IVORY,4); p(circle(x,y,12,14),CAT,7)
def ring(cv,mat,trim,w=22,bev=10):
    c=Pen(cv,T(RX,14)); c(band(R,R+w),mat,bev); c(band(R,R+6),trim,3,shadow=.4); return c
def bar(cv,rail,trim,glow):
    p=Pen(cv,T(BX,14)); h,w=44,176
    f=lambda k:Shape([[(-w-k,-h-k),(w+k,-h-k),(w+k,h+k),(-w-k,h+k)]],[[(-w,-h),(w,-h),(w,h),(-w,h)]])
    p(Shape([[(-w,-h),(w,-h),(w,h),(-w,h)]]),DARK,2,shadow=0)
    cols=('#7a1414 #b0322a #d8604a #f0a080','#241a5a #4a3a9a #7a68c8 #b8a8f0','#0e3c44 #1f6a74 #3e98a0 #9ad8dc','#4a3a10 #8a6a20 #c49a40 #f0d890')
    cv.icons=(p,trim,cols,w)
    p(f(13),rail,6); return p,w,h
def live(cv):
    p,trim,cols,w=cv.icons
    for i,c in enumerate(cols):
        x=-w+44+i*88; p(Shape([[(x-37,-37),(x+37,-37),(x+37,37),(x-37,37)]]),Mat(c,amt=.6,spec=.2),4)
        p(Shape([[(x-41,-41),(x+41,-41),(x+41,41),(x-41,41)]],[[(x-36,-36),(x+36,-36),(x+36,36),(x-36,36)]]),trim,3,shadow=.3)
    q=Pen(cv,T(RX,14)); q(circle(0,0,R-1),Mat('#08090c #14161c #22252e #30343e',amt=.2,spec=.1),30,shadow=0)
    q(blob((-34,78),(-44,58),(-28,34),(28,34),(44,58),(34,78)) ,Mat('#101218 #262a34 #3c4250 #5a6274',amt=.2),14,shadow=.3)(circle(0,-6,31,37),Mat('#101218 #262a34 #3c4250 #5a6274',amt=.2),16,shadow=.4)
def pair(p,fn,x,y=0):
    fn(p.to(T(-x,y))); fn(p.to(T(x,y,sx=-1)))
def along(p,fn,xs,h,seed=3):
    g=np.random.default_rng(seed)
    for x in xs: fn(p.to(T(x,-h)),g); fn(p.to(T(x,h,180)),g)
def smoke(cv,cx,cy,rad,col,n=10,seed=1,k=.5):
    g=np.random.default_rng(seed)
    for i in range(n):
        a=g.uniform(0,360); x,y=polar(a,rad); cv.glow(circle(cx+x,cy+y,g.uniform(12,26)),col,g.uniform(26,42),k)
def A_sub(cv):
    c=ring(cv,BLACK,DAG,26)
    around(c,ragged(CLOAK,66,38),list(range(104,257,15)),R+8,2)
    for s in (1,-1): c.to(T(sx=s))(taper([(26,-108),(74,-92),(108,-44),(112,14),(86,70)],[34,44,40,30,8]),CLOAK,14,eng=[spline([(40,-104),(92,-62),(104,6)]),spline([(50,-90),(84,-52),(98,20)])],ewidth=2.4)
    for s in (1,-1): dagger(c.to(T(s*78,64,s*-152)),92)
    hood(c.to(T(0,-126)),.95)
    p,w,h=bar(cv,BLACK,DAG,'#ff2020'); along(p,ragged(CLOAK,20,30),range(-150,160,50),h+6)
    def cap(q): q.to(T(0,0))(poly((-40,40),(-30,-30),(20,-44),(20,60)),CLOAK,9); dagger(q.to(T(-22,20,-128)),66); hood(q.to(T(-14,8)),.62)
    pair(p,cap,w+22)
def A_fer(cv):
    c=ring(cv,FUR,BRONZE,24)
    around(c,tuft(MANE,34,16,3),[a for a in range(0,360,12)],R+16,5); c(band(R,R+20),CAT,9); c(band(R,R+5),BRONZE,3)
    c(taper([(-70,86),(-24,124),(34,122),(76,84),(104,96),(112,66)],[18,24,22,18,14,12]),CAT,9,eng=[[(x,112),(x+4,132)] for x in (-30,-8,14,36)],ewidth=5); c.to(T(110,74,20))(leaf(44,28),MANE,7)
    for s in (1,-1): bigpaw(c.to(T(s*140,26,s*-74)),.8)
    catface(c.to(T(0,-128)),1.04)
    p,w,h=bar(cv,MANE,BRONZE,'#ff9020'); along(p,tuft(MANE,20,12,3),range(-165,170,30),h+6)
    pair(p,lambda q:bigpaw(q.to(T(-30,0,86)),1.05),w+24)
def B_sub(cv):
    c=Pen(cv,T(RX,14))
    for i,a in enumerate(range(0,360,30)):
        if a!=180: dagger(c.to(T(*polar(a,R+30),a,.74 if i%2 else 1)),78 if i%2 else 74)
    ring(cv,SOOT,DAG,30,12); around(c,stud(DAG,4.5),range(15,360,30),R+17)
    for s in (1,-1): dagger(c.to(T(s*-34,128,s*62)),92)
    chain(cv,[(RX-96,72),(RX-54,134),(RX,120),(RX+54,134),(RX+96,72)],STEEL,8)
    c(gem(44,58).tf(T(0,112)),DAG,5)(gem(32,44).tf(T(0,112)),RUBY,8); c.glow(gem(32,44).tf(T(0,112)),'#ff2020',16,.8,False)
    p,w,h=bar(cv,SOOT,DAG,'#f00'); along(p,lambda q,g:q(blade(20,11,.7),DAG,3),range(-132,140,88),h+10); along(p,stud(DAG,4),range(-176,180,88),h+6)
    def cap(q):
        for a in (-140,-115,-90,-65,-40): dagger(q.to(T(10,0,a).copy() @ np.eye(3)[:3,:3] if False else T(10+math.sin(math.radians(a))*24,-math.cos(math.radians(a))*24,a,.72)),70)
        q(circle(8,0,24),SOOT,7)(circle(8,0,14),RUBY,9)
    pair(p,cap,w+16)
def B_fer(cv):
    c=Pen(cv,T(RX,14))
    for a in list(range(24,150,18)): 
        for s in (1,-1): c.to(T(*polar(s*a,R+14),s*a,sx=s))(taper([(0,6),(4,-24),(18,-46),(40,-54)],[20,17,10,1]),IVORY,7,eng=[spline([(0,-4),(6,-24),(18,-40)])])
    ring(cv,LEATHER,BRONZE,28,12)
    for a in range(0,360,24): c.to(T(*polar(a,R+16),a))(poly((-5,-16),(5,-16),(6,16),(-6,16)),FURTAN,4,eng=[[(0,-14),(0,14)]])
    for a,l in ((-34,86),(-17,96),(0,102),(17,96),(34,86)): c.to(T(*polar(a*.7,R+14),a))(feather(l,26,0),Mat('#1a0a04 #6a2c10 #b0622a #f4c890','cloth',.7,.3) if a%2==0 else FEATHER,6,eng=[[(0,-6),(0,-l*.9)]])
    head(c.to(T(0,-74)),IVORY,AMBER)
    for i,a in enumerate((126,143,160,200,217,234)): c.to(T(*polar(a,R+22),a))(taper([(0,0),(2,-20),(-1,-38)],[13,10,1]),IVORY,5)
    c(circle(0,116,24),BRONZE,6)(circle(0,116,16),AMBER,12); c.glow(circle(0,116,16),'#ff9020',14,.7,False)
    p,w,h=bar(cv,LEATHER,BRONZE,'#f80'); along(p,lambda q,g:q(poly((-6,8),(6,8),(6,-10),(-6,-10)),FURTAN,4),range(-176,180,44),h+6); along(p,lambda q,g:q(taper([(0,0),(1,-12),(0,-24)],[12,9,1]),IVORY,4),range(-154,160,44),h+10)
    def cap(q):
        for y,l in ((-26,70),(0,84),(26,70)): q.to(T(12,y))(taper([(8,0),(-l*.45,-10+y*.2),(-l*.85,8+y*.4),(-l,26+y*.5)],[24,20,12,1]),IVORY,8)
        q(poly((-4,-52),(24,-52),(24,52),(-4,52)),LEATHER,7,eng=[[(-4,y),(24,y+8)] for y in range(-44,48,14)])(circle(10,0,14),BRONZE,5)(circle(10,0,9),AMBER,7)
    pair(p,cap,w+16)
def raven(p,m=SOOT):
    p(blob((0,0),(-26,-16),(-60,-14),(-46,-2),(-52,8),(-34,8),(-36,20),(-14,14),(0,30),(14,14),(36,20),(34,8),(52,8),(46,-2),(60,-14),(26,-16)),m,5,eng=[[(-14,-2),(-44,-4)],[(14,-2),(44,-4)]]); p(taper([(0,6),(3,-12),(16,-16)],[14,12,1]),m,4)
def spire(p,l,w=24):
    p(poly((-w/2,6),(-w/2,-l*.6),(w/2,-l*.6),(w/2,6)),NIGHT,4,eng=[[(-w/2,-l*k),(w/2,-l*k)] for k in (.15,.32,.48)]); p(poly((-w*.72,-l*.58),(0,-l),(w*.72,-l*.58)),SOOT,5)
    p(poly((-3,-l*.44),(-3,-l*.32),(3,-l*.32),(3,-l*.44)),RUBY,1.5,shadow=0)
def C_sub(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,150),'#a01818',50,.45)
    c(crescent(166,150,38,30),MOON,16)
    for a,l,w in ((-118,60,20),(-104,84,24),(-90,66,22),(-76,96,26),(-61,68,20),(-46,54,18)): spire(c.to(T(*polar(a,R+14),a)),l,w)
    ring(cv,NIGHT,DAG,24); around(c,ragged(CLOAK,46,34),range(112,256,14),R+10,6)
    raven(c.to(T(118,72,-16,.9))); raven(c.to(T(-4,-124,8,.72))); raven(c.to(T(70,142,-24,.5)))
    c(circle(0,106,13),DAG,5)(circle(0,106,8),RUBY,6)
    p,w,h=bar(cv,NIGHT,DAG,'#f00')
    for x,l in ((-150,34),(-120,48),(-94,30),(96,32),(124,50),(152,36)): spire(p.to(T(x,-h-8)),l,15)
    along(p,lambda q,g:None,[],h)
    for x in range(-160,170,32): ragged(CLOAK,26,30)(p.to(T(x,h+8,180)),np.random.default_rng(x+500))
    def cap(q): q(crescent(62,54,20,90).tf(T(-6,0)),MOON,9); raven(q.to(T(-4,4,-8,.86)))
    pair(p,cap,w+30)
def C_fer(cv):
    c=Pen(cv,T(RX,14)); cv.glow(circle(RX,14,140),'#e07010',50,.4)
    c(circle(0,-50,112),Mat('#6a2a04 #c8701a #f4ae48 #fff0c0','stone',.6,.3),40)
    for s in (1,-1):
        q=c.to(T(sx=s)); q(taper([(26,142),(84,112),(122,44),(118,-34),(84,-96),(30,-132)],[44,48,40,34,26,8]),BARK,14,eng=[spline([(50,130),(108,60),(108,-30),(70,-98)]),spline([(66,132),(126,40),(110,-50)])],ewidth=3)
        q(taper([(112,-40),(146,-70),(150,-104)],[20,12,2]),BARK,6); q(taper([(120,30),(156,10),(168,-18)],[18,11,2]),BARK,6)
        q(taper([(96,100),(138,126),(160,120)],[24,14,3]),BARK,6)
        for x,y,a in ((148,-96,-10),(152,-84,50),(136,-72,96),(166,-14,20),(158,2,80),(84,-100,30),(60,-122,8),(34,-132,-20),(104,-72,60)): leaves([LEAF,LEAF2],40,22)(q.to(T(x,y,a)),np.random.default_rng(int(x+y+400)))
    ring(cv,BARK,BRONZE,16)
    around(c,leaves([LEAF2,LEAF],24,14),(100,118,138,222,242,260),R+12,7)
    c(blob((0,150),(-38,142),(-44,104),(-24,84),(24,84),(44,104),(38,142)),STONE,10); paw(c.to(T(0,140,0,1.15)),AMBER,AMBER); c.glow(circle(0,118,20),'#ff9020',18,.6,False)
    p,w,h=bar(cv,BARK,BRONZE,'#f80'); along(p,leaves([LEAF,LEAF2],24,14),range(-160,170,40),h+6); p(taper([(-w-10,-h-6),(-90,-h-14),(0,-h-4),(90,-h-14),(w+10,-h-6)],[9,7,9,7,9]),VINE,3)
    def cap(q):
        q(taper([(20,-60),(-22,-40),(-34,4),(-18,44),(22,62)],[14,28,34,28,14]),BARK,10,eng=[spline([(6,-54),(-24,0),(6,54)])])
        for y,a in ((-46,-40),(-20,-78),(12,-100),(42,-130)): leaves([LEAF,LEAF2],38,22)(q.to(T(-30,y,a)),np.random.default_rng(y+90))
        q(circle(-20,2,20),STONE,7); paw(q.to(T(-20,16,0,.62)),AMBER,AMBER)
    pair(p,cap,w+14)
J=[(A_sub,'#200408',3),(A_fer,'#241204',4),(B_sub,'#1c0408',5),(B_fer,'#241204',6),(C_sub,'#1c0610',7),(C_fer,'#1c1804',8)]
def go(i):
    f,col,seed=J[i]; cv=Canvas(W,H,2,'c%d'%i); f(cv); live(cv)
    a=to_image(cv.finish()); y,x=np.mgrid[0:H,0:W]; c=np.array([int(col[k:k+2],16) for k in (1,3,5)])
    g=np.clip(1-np.hypot((x-W*.4)/W,(y-H/2)/H)*1.2,0,1)[...,None]; bg=np.array([13,14,19])+c*g*1.2
    im=Image.fromarray(np.dstack([bg.clip(0,255),np.full((H,W),255)]).astype(np.uint8),'RGBA'); im.alpha_composite(a); im.convert('RGB').save(sys.argv[2]+'/%s.png'%f.__name__)
if __name__=='__main__':
    ids=[i for i,j in enumerate(J) if len(sys.argv)<4 or j[0].__name__ in sys.argv[3:]]
    with ProcessPoolExecutor(3) as p: list(p.map(go,ids))
    s=Image.new('RGB',(W*2+10,H*3+20))
    for i,(f,_,_) in enumerate(J): s.paste(Image.open(sys.argv[2]+'/%s.png'%f.__name__),((i%2)*(W+10),(i//2)*(H+10)))
    s.save(sys.argv[2]+'/sheet.png')
