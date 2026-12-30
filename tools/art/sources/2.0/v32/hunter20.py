"""Concept recipes for the three Hunter specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project.
Lore: Beast Mastery = Misha, the bear of Rexxar, and his two huge axes; Marksmanship = Rhok'delar, Longbow of the Ancient Keepers,
made by the Ancients; Survival = the wyvern (lion, bat wings, scorpion tail) behind Wyvern Sting, and the hunter's steel traps. The shapes are my own."""
from shaman20 import *
for k in ('BEASTMASTERY','MARKSMANSHIP','SURVIVAL'): STYLES['HUNTER_'+k].update(sigils=False,add=False)
# ---- Beast Mastery: Misha and the axes of Rexxar
BRD=Mat('#080402 #2c180c #5a3820 #b08458','fur',1.2,.2); BRM=Mat('#140a04 #4c2c16 #84582f #dcac74','fur',1.1,.22); BRL=Mat('#3a2614 #94704a #d0ac7c #fff0d0','fur',.8,.2); AXE=Mat('#0c0e12 #485058 #98a2ac #ffffff','brushed',.7,1); AXD=Mat('#050608 #1e2228 #485058 #b4bcc8','hammer',.7,.9); HID=Mat('#0a0502 #3a2210 #6e4826 #c09060','leather',1,.3)
AMB=emit('#c05c08','#ffa828','#fff0b0'); BLD=Mat('#240404 #6c1410 #a83424 #e88870','leather',.6,.3); TON=Mat('#200810 #7c2c34 #c06468 #ffc0b8','smooth',.2,.6)
def slash(p,l=60,n=3,gap=13,w=7,b=6):
    """Claw marks, burning amber."""
    for i in range(n):
        x=(i-(n-1)/2)*gap; k=1-.16*abs(i-(n-1)/2); L=[(x+b,-l*.5*k),(x-b*.3,0),(x-b,l*.5*k)]; p.glow(taper(L,[2,w*1.2,1]),'#ff9410',8,.6,False); p(taper(L,[.8,w*1.25,.6]),DARK,1.5,shadow=0,outline=.8); p(taper(L,[.5,w*.75,.4]),AMB,1.4,shadow=0,outline=0)
def axe3(p,l=190,s=1):
    """One of Rexxar's axes: head at the origin with the edge towards +x, haft down."""
    p=p.to(T(s=s)); p(taper([(0,-26),(1,l*.4),(0,l)],[10,12,11]),LTH,5,eng=[[(-5,y),(6,y+6)] for y in range(44,int(l)-6,9)],ewidth=1.3); p(poly((-8,l-4),(8,l-4),(5,l+12),(0,l+20),(-5,l+12)),AXD,4); p(poly((-7,-22),(7,-22),(0,-46)),AXD,4)
    E_=spline([(30,-50),(50,-28),(56,0),(52,26),(34,54)],n=14); I=spline([(34,54),(25,30),(8,17),(8,-14),(20,-26),(30,-50)],n=14); p(Shape([np.vstack([E_,I])]),AXD,10,eng=[spline([(34,-26),(42,0),(35,30)])],ewidth=1.6)
    p(Shape([np.vstack([E_,spline([(34,54),(44,24),(46,0),(41,-26),(30,-50)],n=14)])]),AXE,4,shadow=.2,outline=.6)
    p(poly((-9,-9),(-20,0),(-9,11)),AXD,5); p(poly((-11,-17),(11,-17),(11,19),(-11,19)),BRZ,5)
    for y in (-8,10): p(circle(0,y,3.4),AXE,2)
    for x,a in ((-5,12),(5,-9)): q=p.to(T(x,28,180+a)); lock(q,26,11,2,BRL)
def mbear(p,s=1,mk=1,mouth=True):
    """Misha, roaring: heavy brow, small ears, broad muzzle, long teeth. About 110 wide."""
    p=p.to(T(s=s)); p.glow(blob((0,-60),(-56,0),(0,70),(56,0)),'#ffa020',24,.5)
    both(p,lambda q:[lock(q.to(T(x,y,a)),l*(mk if y>8 else 1),w,b*mk,m) for x,y,a,l,w,b,m in ((10,44,176,52,32,3,BRD),(28,34,158,56,32,6,BRD),(42,14,142,54,32,8,BRD),(46,-10,122,42,30,7,BRD),(44,-30,98,30,26,5,BRD),(34,-44,58,24,22,4,BRD),(14,38,168,36,26,3,BRM),(30,22,148,40,28,6,BRM),(40,0,130,32,26,6,BRM),(40,-20,106,22,22,4,BRM))])
    both(p,lambda q:(q(blob((26,-44),(30,-66),(44,-72),(55,-61),(52,-42),(40,-34)),BRD,8),q(blob((34,-46),(37,-59),(45,-62),(49,-54),(45,-43)),DARK,3,shadow=0,outline=.6)))
    p(blob((0,-54),(-28,-52),(-47,-30),(-46,-4),(-34,18),(0,28),(34,18),(46,-4),(47,-30),(28,-52)),BRM,17)
    p(poly((0,-54),(-24,-51),(-42,-32),(-27,-29),(-13,-18),(-9,2),(0,6),(9,2),(13,-18),(27,-29),(42,-32),(24,-51)),BRD,7,shadow=.15,outline=0,eng=[spline([(-4,-48),(-6,-34),(-3,-18)]),spline([(4,-48),(6,-34),(3,-18)])],ewidth=1.1)
    both(p,lambda q:(q(blob((10,-8),(20,-19),(35,-21),(33,-8),(19,-2)),DARK,4,shadow=0,outline=.7),q.glow(circle(23,-11,7),'#ffa820',12,1,False),q(blob((15,-9),(22,-16),(31,-17),(27,-9),(20,-6)),AMB,1.6,shadow=0,outline=0),q(taper([(4,-10),(17,-24),(34,-31),(46,-28)],[12,16,13,2]),BRD,7,shadow=.9)))
    p(blob((0,28),(-20,26),(-27,40),(-22,58),(0,68),(22,58),(27,40),(20,26)),DARK,5,shadow=.4); p(taper([(0,36),(0,50),(0,62)],[12,20,14]),TON,5,shadow=0,outline=.6,eng=[[(0,40),(0,58)]],ewidth=1.2)
    p(poly((-25,54),(-15,60),(0,62),(15,60),(25,54),(18,74),(0,81),(-18,74)),BRM,7); lock(p.to(T(-7,76,186)),20*mk,16,0,BRD); lock(p.to(T(7,76,174)),20*mk,16,0,BRD)
    for x,h in ((-19,23),(-11,8),(-4,6),(4,6),(11,8),(19,23)): p(poly((x-3.8,63-abs(x)*.24),(x+3.8,63-abs(x)*.24),(x*.93,63-abs(x)*.24-h)),IVO,2,shadow=.3,outline=.7)
    p(blob((-14,-12),(14,-12),(22,6),(31,22),(29,38),(17,33),(0,28),(-17,33),(-29,38),(-31,22),(-22,6)),BRL,12,eng=[spline([(-24,14),(-15,8),(-11,-2)]),spline([(24,14),(15,8),(11,-2)]),spline([(-27,24),(-17,18),(-12,9)]),spline([(27,24),(17,18),(12,9)]),[(0,14),(0,27)]],ewidth=1.4)
    for x,h in ((-22,30),(-12,11),(-4,8),(4,8),(12,11),(22,30)): p(poly((x-(5 if h>20 else 3.6),30+abs(x)*.16),(x+(5 if h>20 else 3.6),30+abs(x)*.16),(x*.93,30+abs(x)*.16+h)),IVO,2.6,shadow=.4,outline=.7)
    p(blob((-15,-8),(0,-14),(15,-8),(9,8),(0,13),(-9,8)),DARK,6,shadow=.4,outline=.6); p(taper([(-8,-7),(0,-10),(6,-7)],[.8,3,.8]),BRL,1,shadow=0,outline=0)
    for i in range(3): p(taper([(-38+i*7,-42+i*2),(-32+i*7,-24+i*2),(-31+i*7,-6)],[.6,3,.5]),BLD,1,shadow=0,outline=.4)
def p_bm(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#ff9c18',30,.42)
    both(c,lambda q:axe3(q.to(T(104,-92,8)),214,1.02))
    for i,a in enumerate(range(28,333,9)): lock(c.to(T(*polar(a,R+20),a+(6,-6,2)[i%3])),(36,29,39)[i%3],27,(5,-4)[i%2],(BRD,BRM,BRD)[i%3])
    c(band(R,R+26),HID,11,eng=[[polar(a,R+19),polar(a+4,R+25)] for a in range(30,331,9)],ewidth=2)(band(R,R+6),BRZ,3.2,shadow=.5)
    for a in (60,95,265,300): slash(c.to(T(*polar(a,R+15),a)),17,3,7,3.6,2)
    both(c,lambda q:(fang(q.to(T(*polar(160,R+22),166)),40,17,-5),fang(q.to(T(*polar(141,R+22),148)),34,15,-6))); q=c.to(T(0,R+26)); q(circle(0,0,19),BRZ,6)(circle(0,0,14),AMB,8,shadow=.2); q.glow(circle(0,0,9),'#ffb030',12,.7,False); mbear(c.to(T(0,-136)),.68,.2)
def c_bm(p): both(p,lambda q:axe3(q.to(T(38,-26,38)),80,.62)); mbear(p.to(T(0,-2)),.52,.5)
def cap_bm(p,side):
    q=p.to(T(-60,2,0,.94)); q.glow(blob((-60,-80),(0,-100),(60,-80),(50,110),(-50,110)),'#ff9c18',26,.2); both(q,lambda z:axe3(z.to(T(-34,-96,-19,1,sx=1)).to(T(0,0)),226,.98) if False else axe3(z.to(T(22,-98,11)),226,1.0)); mbear(q.to(T(0,22)),1.14,.95)
def w_bm(s):
    s.halo('#ff9c18',26,.34); s.fog('#4c2c0c #a86820 #ffe0a0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#120802 #3c2008 #885014 #ffc868',reach=30,dens=.5,turb=1.4,cell=54,alpha=.5)
    s.grow(lambda p,g:lock(p.to(T(0,0,g.uniform(-9,9))),g.uniform(32,48),26,g.uniform(-7,7),(BRD,BRM,BRD)[int(g.integers(3))]),14.3,seed=4,n=7,spin=7,bottom=.85); s.grow(lambda p,g:lock(p.to(T(0,1,g.uniform(-9,9))),g.uniform(18,27),20,g.uniform(-5,5),(BRM,BRL)[int(g.integers(4)==0)]),17.2,seed=8,n=7,spin=7,bottom=.95)
    s.grow(lambda p,g:(fang(p.to(T(-9,0,-9)),32,13,-4),fang(p.to(T(9,0,9)),32,13,4),fang(p,40,15,0)),172,seed=6,n=3,spin=0,jitter=0,bottom=.85)
    s.rail(HID,-8,15,0,8,bevel=9); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.grow(lambda p,g:p(taper([(-4,8),(4,14)],[2.6,2.6],smooth=False),IVO,1.4,shadow=.4,outline=.6),14.3,layer='front',seed=3,n=4,spin=0,jitter=0,size=(1,1)); k=[0]
    def st(p,g):
        k[0]+=1
        if k[0]%2: slash(p.to(T(0,2,8)),17,3,7.4,3.8,2)
        else: p(circle(0,2,5.6),BRZ,3)(circle(0,2,2.6),AMB,1.4,shadow=0)
    s.grow(st,57.3,layer='front',seed=5,n=8,spin=0,jitter=0,size=(1,1))
def cr_bm(p): [fang(p.to(T(x,-3,a)),l,12,b) for x,a,l,b in ((-9,-24,27,-3),(9,24,27,3),(0,0,34,0))]; p(circle(0,0,11),HID,4)(circle(0,0,6),AMB,3,shadow=.2)
def em_bm(p): mbear(p.to(T(0,-26)),.44,.3)
# ---- Marksmanship: Rhok'delar, the living longbow
LWD=Mat('#0c0704 #3c2817 #7a5a38 #d4b488','grain',1.1,.35); LWL=Mat('#1e140a #64482a #a88454 #f0dcb0','grain',.8,.4); LFG=Mat('#04140a #14502a #3c9048 #b4e8a0','leather',.4,.5); LFL=Mat('#0c2c10 #34782c #7cb850 #e4ffb8','leather',.4,.5); SLV=Mat('#182028 #7c8c98 #ccd8e0 #ffffff','brushed',.5,1); FEW=Mat('#4c5058 #b4bcc4 #f0f4f8 #ffffff','cloth',.3,.3); FEB=Mat('#101c24 #345060 #6c94a4 #d4f0f8','cloth',.3,.3)
MOO=emit('#2c90b8','#90e4f8','#f0ffff'); MOD=emit('#145070','#38a4cc','#a4ecff')
def rune2(p,s=1):
    p=p.to(T(s=s)); 
    for L in ([(-6,0),(0,-9),(6,0),(0,9),(-6,0)],[(0,-15),(0,-9)],[(0,9),(0,15)]): p(taper(L,[2.4,2.4],smooth=False),MOO,1,shadow=0,outline=.4)
    p.glow(circle(0,0,7),'#50c8f0',8,.6,False)
def limb(p,pts,w=20,seed=1,leaves_=7,side=1,ll=34):
    """One arm of the living bow: carved wood along a curve, a second shoot wound round it, leaves, silver bindings."""
    c=spline(pts,n=16); n=len(c); g=np.random.default_rng(seed); N=np.gradient(c,axis=0); A=np.degrees(np.arctan2(N[:,0],-N[:,1])); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]*side
    for k in range(leaves_): i=int((.14+.74*k/max(leaves_-1,1))*(n-1)); o=c[i]+N[i]*w*.2; [lleaf(p.to(T(o[0],o[1],A[i]+side*a+g.uniform(-10,10))),ll*g.uniform(.8,1.15),ll*.42,m) for a,m in ((68,LFG),(30,LFL))]
    W=lambda t:w*(1-.62*t); T_=np.linspace(0,1,n); p(taper([tuple(v) for v in c],[W(t) for t in T_],smooth=False),LWD,w*.42,eng=[np.array([c[i]+N[i]*W(T_[i])*.2 for i in range(3,n-3)])],ewidth=1.6)
    d=[tuple(c[i]+N[i]*W(T_[i])*.62*math.sin(T_[i]*17)) for i in range(n)]; p(taper(d,[W(t)*.36 for t in T_],smooth=False),LWL,3,shadow=.6,outline=.8)
    for t in (.3,.62): i=int(t*(n-1)); q=p.to(T(c[i][0],c[i][1],A[i])); h=W(t)*.62; q(poly((-h,-5),(h,-5),(h,5),(-h,5)),SLV,3)(gem(6,7),MOO,1.6,shadow=0,outline=.5)
def garrow(p,l=170,s=1,fl=True):
    """The arrow: silver leaf-shaped point, moonlit shaft, white feathers. Nock at the origin, flying towards -y."""
    p=p.to(T(s=s)); p.glow(taper([(0,0),(0,-l)],[10,14],smooth=False),'#48c4f0',14,.6); p(taper([(0,6),(0,-l+20)],[9,9],smooth=False),LWL,3.4); p(taper([(0,-34),(0,-l+20)],[2.8,2.8],smooth=False),MOO,1,shadow=0,outline=0)
    if fl: both(p,lambda q:[q(Shape([np.vstack([spline([(1,y),(13,y+6),(16,y+18)]),spline([(16,y+18),(12,y+15),(1,y+15)])])]),m,2.6,shadow=.4,outline=.7) for y,m in ((-8,FEB),(-18,FEW),(-28,FEB),(-38,FEW))])
    p.glow(lens(58,30,-l+30),'#60d0ff',16,.8); p(poly((0,-l-34),(-11,-l-8),(-17,-l+14),(-7,-l+18),(0,-l+32),(7,-l+18),(17,-l+14),(11,-l-8)),SLV,8,eng=[[(0,-l-22),(0,-l+20)]],ewidth=1.4); p(taper([(0,-l-20),(0,-l+4),(0,-l+20)],[.8,5,1]),MOO,1.4,shadow=0,outline=0)
def gust(p,l,w=8,b=14):
    """A streak of wind along the arrow."""
    p.glow(taper([(b*.4,0),(b,-l*.5),(0,-l)],[1,w,1]),'#58c8f0',7,.45); p(taper([(b*.4,0),(b,-l*.5),(0,-l)],[.6,w,.6]),MOD,2,shadow=.2,outline=.5); p(taper([(b*.4,-l*.12),(b,-l*.5),(0,-l*.9)],[.4,w*.42,.4]),MOO,1,shadow=0,outline=0)
def grip(p,s=1):
    p=p.to(T(s=s)); both(p,lambda q:[lleaf(q.to(T(8,2,a)),l,17,m) for a,l,m in ((112,46,LFG),(76,40,LFL),(142,38,LFL))]); p(poly((-24,-10),(0,-17),(24,-10),(24,11),(0,18),(-24,11)),LTH,6,eng=[[(x-4,-12),(x+4,12)] for x in (-15,-7,1,9,17)],ewidth=1.4); p(gem(30,38),SLV,5)(gem(19,26),MOO,5,shadow=.2); p.glow(gem(12,17),'#80e0ff',11,.7,False)
def strg(p,pts): p.glow(taper(pts,[3,3],smooth=False),'#70d8ff',7,.6,False); p(taper(pts,[2.4,2.4],smooth=False),MOO,1,shadow=.3,outline=.4)
def p_mm(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#40b8e0',30,.42); both(c,lambda q:[quill(q.to(T(*polar(a,R+14),a*.94)),l,20,m,6) for a,l,m in ((168,60,FEW),(152,66,FEB),(136,62,FEW),(120,52,FEB))])
    strg(c,[polar(141,R+66),(0,R+50),polar(219,R+66)])
    for i,a in enumerate(range(28,333,16)): lleaf(c.to(T(*polar(a,R+16),a+(34,-34)[i%2])),30,14,(LFG,LFL)[i%2])
    c(band(R,R+22),LWD,10,eng=[spline([polar(a+o,R+6+3*math.sin(o*.2)+a%5) for o in range(0,50,6)]) for a in range(0,360,45)],ewidth=1.5)(band(R,R+6),SLV,3,shadow=.5)
    for a in range(40,321,28): rune2(c.to(T(*polar(a,R+14),a)),.62)
    both(c,lambda q:limb(q,[polar(8,R+36),polar(36,R+44),polar(70,R+42),polar(102,R+40),polar(126,R+52),polar(141,R+72),polar(136,R+88)],25,3,8,-1,36))
    q=c.to(T(0,R+26)); q(gem(34,42),SLV,6)(gem(22,29),MOO,6,shadow=.2); q.glow(gem(14,20),'#80e0ff',11,.7,False)
    both(c,lambda q:quill(q.to(T(6,-140,38)),46,15,FEW,4)); both(c,lambda q:quill(q.to(T(5,-142,17)),50,15,FEB,3)); garrow(c.to(T(0,-104)),92,1.1,False); grip(c.to(T(0,-126)),1.0)
def c_mm(p): both(p,lambda q:limb(q,[(8,0),(34,-10),(62,2),(84,26),(98,22)],16,4,5,-1,24)); garrow(p.to(T(0,24)),66,.9,False); grip(p.to(T(0,2)),.72)
def cap_mm(p,side):
    q=p.to(T(-37,0,-90,.86)); q.glow(taper([(0,30),(0,-60)],[120,60]),'#40b8e0',26,.2)
    strg(q,[(-142,20),(0,72),(142,20)]); both(q,lambda z:limb(z,[(6,-34),(40,-40),(82,-26),(118,0),(142,24),(158,16),(156,2)],29,5,7,-1,40)); both(q,lambda z:(quill(z.to(T(7,-40,34)),52,17,FEW,4),quill(z.to(T(6,-42,14)),56,17,FEB,3))); garrow(q.to(T(0,66)),128,1.22,False); grip(q.to(T(0,-34)),1.12)
def w_mm(s):
    s.halo('#40b8e0',24,.3); s.fog('#184c5c #58a8c0 #e4fcff',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#041016 #103848 #3888a4 #c8f8ff',reach=30,dens=.45,turb=1.5,cell=56,alpha=.45)
    s.grow(lambda p,g:[lleaf(p.to(T(x,2,a+g.uniform(-12,12))),g.uniform(28,40),16,m) for x,a,m in ((-5,-38,LFG),(5,34,LFL),(0,2,LFG))],34.5,seed=4,n=7,spin=8,bottom=.8); s.grow(lambda p,g:quill(p.to(T(0,2,g.uniform(-14,14))),g.uniform(42,50),15,(FEW,FEB)[int(g.integers(2))],4),86,seed=6,n=5,spin=0,jitter=.2,bottom=.8)
    s.rail(LWD,-7,14,0,8,bevel=9); s.strand(LWL,7,5,3.6,4,vary=.2,outline=.8,shadow=.6); s.strand(LFG,3,8,2,5,vary=.3,outline=.6,shadow=.5); s.rail(SLV,-7.8,-4,0,3,layer='front',bevel=2.6)
    def hd(p,g): p.glow(circle(0,-6,10),'#50c8f0',10,.5); p(poly((0,-34),(-8,-14),(-13,2),(-4,3),(0,11),(4,3),(13,2),(8,-14)),SLV,5,eng=[[(0,-26),(0,4)]],ewidth=1.1); p(gem(6,12),MOO,1.4,shadow=0,outline=.4)
    s.grow(hd,129,layer='front',seed=9,n=3,spin=0,jitter=0,size=(1,1)); s.grow(lambda p,g:rune2(p.to(T(0,3)),.6),43,layer='front',seed=10,n=4,spin=0,jitter=0,size=(1,1))
def cr_mm(p): both(p,lambda q:[lleaf(q.to(T(4,0,a)),l,14,m) for a,l,m in ((64,30,LFG),(34,30,LFL))]); p(poly((0,-36),(-8,-15),(-13,0),(-4,1),(0,10),(4,1),(13,0),(8,-15)),SLV,5); p(gem(6,13),MOO,1.6,shadow=0,outline=.4)
def em_mm(p): q=p.to(T(0,-22,0,.52)); both(q,lambda z:limb(z,[(8,-20),(34,-28),(58,-12),(70,18),(64,42)],19,4,4,-1,24)); strg(q,[(-64,42),(0,54),(64,42)]); garrow(q.to(T(0,54)),92,1.1,False); grip(q.to(T(0,-18)),.8)
# ---- Survival: the wyvern, its sting, and steel traps
TWD=Mat('#1a0c04 #5c3814 #a4702c #f0c878','fur',.9,.25); TWL=Mat('#4c3414 #b48c48 #e8cc8c #fff8dc','fur',.7,.25); MND=Mat('#0c0403 #38140a #6c2c14 #c07040','fur',1.2,.2); MNM=Mat('#1c0a04 #5c2810 #984c20 #e89c58','fur',1.1,.2); SCP=Mat('#0a0404 #381410 #702c1c #d88858','leather',.5,.7); SCL=Mat('#180804 #5a2414 #9c4824 #f0a868','leather',.4,.7); TRP=Mat('#0a0a0b #34383c #74797e #e8ecf0','hammer',.9,1); RUS=Mat('#120804 #44240f #7c4a24 #cc9060','stone',.8,.5)
VEN=emit('#4c9c08','#b0f020','#f8ffb0'); WMB=Mat('#0e0403 #44140c #8c3418 #ec9858','leather',.8,.4); WBN=Mat('#0c0604 #3c2010 #785028 #d8a868','leather',.6,.5)
_t=open(os.path.join(HERE,'dem2.py'),encoding='utf-8').read(); _i=_t.index('def dwing('); _t=_t[_i:_t.index('\ndef dlord',_i)].replace('dwing','wwing').replace("'#50e020',16,.35","'#ff9030',12,.2").replace('m or MEM','m or WMB').replace('BNW','WBN').replace('FNG','IVO').replace(',FCR,1,shadow=0,outline=0)',',SCL,1.4,shadow=0,outline=0)').replace("'#58f020',6,.5,False","'#ff9030',3,.01,False"); exec(_t)
def vdrop(p,s=1): p=p.to(T(s=s)); p.glow(circle(0,3,11),'#a0f020',10,.7); drop(p,1,VEN)
def stail(p,pts,w=26,s=1,n=9,drip=True):
    """The scorpion tail: armoured rings along a curve, a swollen sting with a long barb, venom at the tip."""
    p=p.to(T(s=s)); c=spline(pts,n=24); D=np.r_[0,np.cumsum(np.hypot(*np.diff(c,axis=0).T))]; at=lambda d:np.array([np.interp(d,D,c[:,0]),np.interp(d,D,c[:,1])]); L=D[-1]
    for i in range(n):
        t=i/(n-1); d=t*L*.9; a=at(d); b=at(min(d+4,L)); an=math.degrees(math.atan2(b[0]-a[0],-(b[1]-a[1]))); k=w*(1-.42*t); h=L*.9/(n-1)*.74; q=p.to(T(a[0],a[1],an)); q(blob((-k*.5,h*.55),(-k*.56,-h*.1),(-k*.36,-h*.62),(k*.36,-h*.62),(k*.56,-h*.1),(k*.5,h*.55),(0,h*.8)),(SCP,SCL)[i%2],k*.3,eng=[spline([(-k*.4,h*.3),(0,h*.5),(k*.4,h*.3)])],ewidth=1.3); both(q,lambda z:z(poly((k*.44,h*.2),(k*.78,-h*.34),(k*.42,-h*.36)),SCP,2.4,shadow=.4))
    a=at(L*.94); b=at(L); an=math.degrees(math.atan2(b[0]-a[0],-(b[1]-a[1]))); q=p.to(T(a[0],a[1],an)); q.glow(circle(0,-w*.5,w*.6),'#a0f020',14,.5); q(blob((-w*.32,4),(-w*.56,-w*.34),(-w*.34,-w*.86),(0,-w*1.02),(w*.34,-w*.86),(w*.56,-w*.34),(w*.32,4)),SCL,w*.32,eng=[spline([(-w*.3,-w*.1),(-w*.36,-w*.42),(-w*.14,-w*.8)])]); q(blob((-w*.2,-w*.24),(0,-w*.12),(w*.2,-w*.24),(w*.16,-w*.62),(0,-w*.74),(-w*.16,-w*.62)),VEN,3,shadow=0,outline=.7); q(taper([(0,-w*.84),(w*.12,-w*1.3),(w*.02,-w*1.9)],[w*.42,w*.26,.8]),HOR,4)
    if drip: r=q.to(T(w*.02,-w*1.98,-an)); r.glow(circle(0,4,7),'#a0f020',9,.7,False); vdrop(r.to(T(0,14)),.62)
def wyv(p,s=1,mk=1,horns=True):
    """The wyvern's head: a lion with swept horns, dark mane, venom-green eyes, fangs bared. About 105 wide."""
    p=p.to(T(s=s)); p.glow(blob((0,-60),(-56,0),(0,70),(56,0)),'#e88c28',22,.4)
    if horns: both(p,lambda q:horn2(q,[(22,-40),(46,-56),(70,-58),(86,-78),(84,-102)],24,HOR))
    both(p,lambda q:[lock(q.to(T(x,y,a)),l*(mk if y>8 else 1),w,b*mk,m) for x,y,a,l,w,b,m in ((8,40,177,66,30,3,MND),(25,34,162,66,30,6,MND),(38,16,146,62,30,9,MND),(42,-6,126,52,28,9,MND),(40,-26,102,42,26,7,MND),(30,-42,70,36,24,6,MND),(14,-48,30,28,22,4,MND),(12,36,172,48,26,3,MNM),(27,22,152,48,26,6,MNM),(36,2,134,40,24,7,MNM),(36,-18,112,30,22,5,MNM),(24,-38,62,24,20,4,MNM))])
    both(p,lambda q:q(taper([(27,-33),(42,-40),(52,-38)],[17,14,1]),TWD,5)); p(blob((0,-46),(-25,-42),(-38,-20),(-35,4),(-24,20),(0,26),(24,20),(35,4),(38,-20),(25,-42)),TWD,15,eng=[spline([(-5,-42),(-3,-32),(-6,-24)]),spline([(5,-42),(3,-32),(6,-24)]),spline([(0,-44),(0,-28)])],ewidth=1.4)
    both(p,lambda q:(q(poly((11,8),(25,0),(37,1),(31,17),(17,26)),TWL,5,shadow=.15,outline=.3),q(poly((8,-4),(17,-14),(33,-18),(28,-4),(16,0)),DARK,3,shadow=0,outline=.8),q.glow(circle(21,-8,7),'#a8f020',12,1,False),q(poly((11,-5),(19,-12),(30,-15),(25,-5),(17,-2)),VEN,1.4,shadow=0,outline=0),q(taper([(21,-12),(21,-3)],[2.6,1],smooth=False),DARK,.6,shadow=0,outline=0),q(taper([(3,-7),(15,-18),(32,-25),(41,-21)],[10,12,9,1]),TWD,6,shadow=.9)))
    p(poly((-9,-26),(9,-26),(12,-2),(15,10),(-15,10),(-12,-2)),TWL,6,shadow=.25,outline=.4)
    p(poly((0,25),(-16,26),(-27,40),(-21,52),(-13,61),(0,64),(13,61),(21,52),(27,40),(16,26)),DARK,4,shadow=.3); p(taper([(0,38),(0,52),(0,60)],[10,17,12]),TON,4,shadow=0,outline=.6,eng=[[(0,42),(0,56)]],ewidth=1.1)
    p(poly((-20,51),(-12,57),(0,58),(12,57),(20,51),(14,68),(0,73),(-14,68)),TWL,5); lock(p.to(T(0,68,180)),28*mk,20,0,MND); lock(p.to(T(-7,67,190)),20*mk,13,0,MNM); lock(p.to(T(7,67,170)),20*mk,13,0,MNM)
    for x,h in ((-15,18),(-8.5,7),(-3,5),(3,5),(8.5,7),(15,18)): p(poly((x-3.2,59-abs(x)*.28),(x+3.2,59-abs(x)*.28),(x*.94,59-abs(x)*.28-h)),IVO,1.6,shadow=.2,outline=.6)
    p(blob((0,6),(-15,6),(-28,20),(-28,37),(-16,35),(0,27),(16,35),(28,37),(28,20),(15,6)),TWL,10,eng=[[(0,16),(0,26)]]+[spline([(sx*(9+i*2),20+i*4),(sx*(17+i*2),19+i*4),(sx*(23+i),22+i*4)]) for sx in (-1,1) for i in range(3)],ewidth=1.1)
    for x,h in ((-20,28),(-12,9),(-4,6),(4,6),(12,9),(20,28)): p(poly((x-(4.4 if h>20 else 3.2),28+abs(x)*.26),(x+(4.4 if h>20 else 3.2),28+abs(x)*.26),(x*.95,28+abs(x)*.26+h)),IVO,2.4,shadow=.4,outline=.7)
    p(poly((-12,3),(12,3),(7,13),(0,18),(-7,13)),MND,5,shadow=.4,outline=.7); both(p,lambda q:q(taper([(3,12),(8,10)],[2.4,1]),DARK,1,shadow=0,outline=0))
def jaw(p,w=120,d=34,n=7,h=26):
    """One jaw of a steel trap: a bowed iron bar with teeth pointing up."""
    A=np.linspace(-1,1,17); y=lambda t:d*(1-t*t)
    for i in range(n): t=(i-(n-1)/2)/(n/2)*.9; p.to(T(t*w*.5,y(t)-2,t*24))(poly((-8,4),(-4,-h*.5),(0,-h),(4,-h*.5),(8,4)),TRP,4,shadow=.6)
    p(taper([(t*w*.5,y(t)) for t in A],[13]*17),TRP,5); p(taper([(t*w*.5,y(t)+1) for t in A],[4]*17),RUS,1.4,shadow=0,outline=.4)
    for t in (-.96,.96): p(circle(t*w*.5,y(t),9),TRP,4)(circle(t*w*.5,y(t),4),RUS,2,shadow=0)
def tooth(p,g,l=34): p(poly((-9.5,5),(-5,-l*.45),(0,-l),(5,-l*.45),(9.5,5)),TRP,5,eng=[[(0,-l*.8),(0,0)]],ewidth=1.2,shadow=.6)
def p_sv(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#e08c20',28,.36); both(c,lambda q:wwing(q.to(T(R*1.16,-24,2)),108))
    for a in range(64,297,16):
        if a not in (): tooth(c.to(T(*polar(a,R+22),a)),None,(36,30)[(a//16)%2])
    c(band(R,R+25),TRP,11)(band(R,R+6),RUS,3.2,shadow=.5)(band(R+13,R+17),RUS,1.6,shadow=0,outline=.6)
    for a in range(40,321,28): c(circle(*polar(a,R+15),5),RUS,3)
    stail(c,[polar(112,R+22),polar(140,R+27),polar(170,R+30),polar(200,R+32),polar(226,R+42),polar(246,R+60),polar(260,R+64)],31,1,13,False); wyv(c.to(T(0,-133)),.68,.2)
def c_sv(p): both(p,lambda q:wwing(q.to(T(16,16)),66)); wyv(p.to(T(0,-2)),.5,.5)
def cap_sv(p,side):
    q=p.to(T(-60,4,0,.94)); q.glow(blob((-60,-60),(0,-120),(60,-60),(50,110),(-50,110)),'#a0d828',22,.16)
    stail(q,[(34,60),(64,10),(64,-54),(42,-98),(12,-120),(-12,-120),(-27,-106)],27,1,12); wyv(q.to(T(0,14)),1.04,.95,True); jaw(q.to(T(0,92)),136,30,8,30)
def w_sv(s):
    s.halo('#90d020',22,.26); s.fog('#34400c #88a030 #f0ffb0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#0c0a02 #2c2c08 #64781c #d8f060',reach=30,dens=.45,turb=1.4,cell=54,alpha=.45)
    s.grow(lambda p,g:lock(p.to(T(0,0,g.uniform(-9,9))),g.uniform(26,38),24,g.uniform(-7,7),(MND,MNM)[int(g.integers(2))]),17.2,seed=4,n=7,spin=7,bottom=.85); s.grow(lambda p,g:tooth(p.to(T(0,-1)),g,g.uniform(30,36)),43,seed=6,n=4,spin=0,jitter=0,bottom=.9)
    s.rail(TRP,-8,15,0,8,bevel=9); s.rail(RUS,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.rail(DARK,.4,8.6,0,3,layer='front',bevel=1.4); s.strand(SCL,6.4,2.2,4.4,5,vary=.2,outline=.8,shadow=.5)
    s.grow(lambda p,g:p(circle(0,4.4,5.4),TRP,3)(circle(0,4.4,2.4),RUS,1.4,shadow=0),43,layer='front',seed=9,n=5,spin=0,jitter=0,size=(1,1))
    s.grow(lambda p,g:(p.to(T(0,3))(gem(17,20),RUS,4)(gem(10,13),VEN,3,shadow=.2),p.glow(gem(8,10).tf(T(0,3)),'#a0f020',9,.6,False)),172,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1))
def cr_sv(p): both(p,lambda q:tooth(q.to(T(8,-3,34)),None,26)); tooth(p.to(T(0,-3)),None,34); p(circle(0,0,11),TRP,4)(circle(0,0,6),VEN,3,shadow=.2)
def em_sv(p): wyv(p.to(T(0,-22)),.44,.3)
exec(open(os.path.join(HERE,'nobeast.py'),encoding='utf-8').read())
TH={
 'HUNTER_BEASTMASTERY':(Theme('HUNTER','BEASTMASTERY','Beast Mastery',C('#a8682c','#7c5c3c','#ffb440','#fff4e0'),HID,HID,BRZ,AMB,'#ffa020',lambda t:4.2,cr_bm,em_bm,47),Wrap(w_bm,cap_bm,lambda s:None,HID),p_bm,c_bm),
 'HUNTER_MARKSMANSHIP':(Theme('HUNTER','MARKSMANSHIP','Marksmanship',C('#4c8c4c','#8c9ca8','#a0ecff','#f4fcf4'),LWD,LWD,SLV,MOO,'#60ccf0',lambda t:4.2,cr_mm,em_mm,47),Wrap(w_mm,cap_mm,lambda s:None,LWD),p_mm,c_mm),
 'HUNTER_SURVIVAL':(Theme('HUNTER','SURVIVAL','Survival',C('#5c6c30','#6c7278','#c0f040','#fbf6e4'),TRP,TRP,RUS,VEN,'#a8e828',lambda t:4.2,cr_sv,em_sv,47),Wrap(w_sv,cap_sv,lambda s:None,TRP),p_sv,c_sv)}
