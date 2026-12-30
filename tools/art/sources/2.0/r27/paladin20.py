"""Concept recipes for the three Paladin specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project.
Lore: Holy = The Silver Hand (Tyr's hammer) and the Libram of Ancient Kings; Protection = Truthguard and Oathseeker, the Eye of Tyr;
Retribution = the Ashbringer and Avenging Wrath."""
from priest20 import *
for k in ('HOLY','PROTECTION'): STYLES['PALADIN_'+k].update(kind='mist',sigils=False,add=False)
STYLES['PALADIN_RETRIBUTION'].update(sigils=False,add=False)
GLD=Mat('#3a2006 #986416 #dca83e #fff0be','hammer',.4,1); GLDD=Mat('#281604 #6c440e #b07e28 #f4d48c','hammer',.45,.9)
IVP=Mat('#463a30 #ac9a82 #ece0ca #ffffff','stone',.25,.6); ROS=emit('#d04c74','#ffa8bc','#fff4f0'); RSM=Mat('#24060f #6a1c36 #b45470 #ffccd8','leather',.45,.6)
SLR=Mat('#1a1c24 #6c7488 #bcc6d6 #ffffff','brushed',.4,1); STE=Mat('#10131a #48505f #98a4b6 #f0f6ff','brushed',.45,1); STD=Mat('#080a10 #242b38 #56627a #b0c0d8','brushed',.5,.8)
BLU=Mat('#030818 #0e2564 #2c55ac #a4c8fa','hammer',.4,.8); BLD=Mat('#02061a #0a1c50 #1f4394 #86aef0','smooth',.3,.7); SKY=emit('#2c74d0','#a4dcff','#ffffff')
CRI=Mat('#1a0206 #6a0c18 #b4262e #ff9c88','cloth',.55,.35); CRE=Mat('#160205 #5e0b16 #a0242c #f49c8a','hammer',.4,.7); BLA=Mat('#34343e #9a9eac #e8ebf2 #ffffff','brushed',.3,1); FIR=emit('#dc6410','#ffbc3c','#fff6cc'); FIW=emit('#ffc850','#fff0b0','#ffffff')
HLT=Mat('#5c6478 #aab4c8 #eef2fa #ffffff','smooth',.1,1)
def hand(p,s=1,m=None,cuff=None):
    """The silver hand of Tyr: an open gauntlet, palm forward. Wrist at +36, finger tips at -50."""
    o=1 if s>.7 else .45; sh=.6 if s>.7 else .3; p=p.to(T(s=s)); m=m or (SLR if s>.7 else HLT)
    for x0,x1,y in ((-13,-18,-40),(-4.6,-6,-49),(4.4,6,-48),(12.6,17,-39)):
        p(taper([(x0,-6),((x0+x1)/2,(y-6)/2-3),(x1,y)],[9.6,9,6.4]),m,4,eng=[[(x0*1.05-4,-16),(x0*1.05+4,-16)],[(x1*.97-3.6,y+13),(x1*.97+3.6,y+13)]],ewidth=1.1*o,shadow=sh,outline=o)
    p(taper([(12,12),(24,2),(30,-15)],[13,11,6.4]),m,4.5,eng=[[(20,-2),(27,5)]],ewidth=1.1*o,shadow=sh,outline=o); p(blob((-19,-10),(-8,-14),(8,-14),(18,-10),(19,8),(12,24),(-12,24),(-20,8)),m,8,eng=[spline([(-13,-2),(0,-5),(13,-2)]),spline([(-9,18),(-3,6),(2,-3)])],ewidth=1.1*o,shadow=sh,outline=o)
    p(poly((-16,20),(16,20),(21,40),(-21,40)),cuff or GLD,5,eng=[[(-17.5,27),(17.5,27)],[(-19,34),(19,34)]],ewidth=1,shadow=sh,outline=o)
def lleaf(p,l,w,m=None): p(Shape([np.vstack([spline([(0,2),(-w*.48,-l*.36),(-w*.34,-l*.72),(0,-l)]),spline([(0,-l),(w*.34,-l*.72),(w*.48,-l*.36),(0,2)])])]),m or GLD,4,eng=[[(0,0),(0,-l*.82)]],ewidth=1,shadow=.6)
def laurel(p,r,a0,a1,st,l=30,w=13):
    """Half a wreath, growing from the bottom to the top on the right side."""
    p(taper([polar(a,r) for a in np.linspace(a0,a1,24)],[4.4,2]),GLDD,2,shadow=.4); n=int(abs(a0-a1)/st)
    for i in range(n+1):
        a=a0+(a1-a0)*i/n; k=1-.25*i/n
        for d,m in ((-36,GLDD if i%2 else GLD),(34,GLD)): lleaf(p.to(T(*polar(a,r),a-90+d)),l*k,w*k,m)
        if i%3==1: q=p.to(T(*polar(a,r))); q(circle(0,0,4.4),GLD,2)(circle(0,0,2.9),ROS,1.6,shadow=0)
    lleaf(p.to(T(*polar(a1,r),a1-90)),l*.8,w*.8)
# ---- Holy: The Silver Hand
def maul(p,s=1,shaft_=150):
    """The Silver Hand: a great two-handed hammer. Head at the origin, about 136 px wide."""
    p=p.to(T(s=s)); p.glow(blob((-64,0),(0,-40),(64,0),(0,40)),'#ffc0b0',18,.35)
    if shaft_:
        p(taper([(0,20),(0,shaft_)],[12,10],smooth=False),IVP,5,eng=[[(-6,y),(6,y+6)] for y in range(40,shaft_-8,11)],ewidth=1.1)
        for y in (38,shaft_*.62): p(blob((-9,y-4),(9,y-4),(9,y+4),(-9,y+4)),GLD,3)
        p(gem(19,26).tf(T(0,shaft_+8)),GLD,4)(gem(9,13).tf(T(0,shaft_+8)),ROS,2,shadow=0)
    both(p,lambda q:(q(poly((12,-25),(44,-27),(48,-24),(48,24),(44,27),(12,25)),SLR,9,eng=[[(20,-14),(41,-15)],[(20,14),(41,15)],[(22,0),(40,0)]],ewidth=1.2),q(poly((46,-31),(55,-34),(68,-29),(70,0),(68,29),(55,34),(46,31)),SLR,8,eng=[spline([(58,-26),(61,0),(58,26)])],ewidth=1.2),q(blob((43,-30),(50,-31),(51,0),(50,31),(43,30),(42,0)),GLD,4)))
    p(poly((-21,-29),(-12,-38),(12,-38),(21,-29),(21,29),(12,38),(-12,38),(-21,29)),GLD,7); p(poly((-9,-37),(0,-60),(9,-37)),GLD,4,eng=[[(0,-40),(0,-54)]],ewidth=1)
    p(circle(0,0,25),GLDD,3.4)(circle(0,0,22),RSM,6,shadow=.3,outline=.5); p.glow(circle(0,0,14),'#ff90a8',8,.45,False); hand(p.to(T(0,2)),.45)
def libram(p,s=1):
    """The Libram of Ancient Kings, closed, with gold corners and a clasp."""
    p=p.to(T(s=s)); p(poly((-29,-35),(31,-35),(34,-31),(34,40),(-26,40),(-29,36)),PAGE,5,eng=[[(-24,37.5),(32,37.5)],[(31.8,-30),(31.8,37)]],ewidth=1); p(poly((-32,-39),(28,-39),(28,35),(-32,35)),RSM,7,eng=[[(-26,-33),(22,-33),(22,29),(-26,29),(-26,-33)]],ewidth=1.2)
    for x,y,a in ((-32,-39,0),(28,-39,90),(28,35,180),(-32,35,270)): p.to(T(x,y,a))(poly((-2,-2),(16,-2),(12,5),(5,12),(-2,16)),GLD,3)
    p.to(T(-2,-2))(gem(30,38),GLD,4)(gem(18,24),ROS,4,shadow=.2); p(poly((20,-7),(34,-7),(34,5),(20,5)),GLD,3)
def prayer(p,l=40,w=13):
    """A blessing: a strip of parchment under a wax seal."""
    p(Shape([np.array([(-w*.5,0),(-w*.42,l*.5),(-w*.56,l),(-w*.1,l-4),(w*.34,l+2),(w*.52,l*.5),(w*.5,0)])]),PAGE,2.4,eng=[[(-w*.26,y),(w*.28,y+.8)] for y in np.arange(12,l-6,5.4)],ewidth=1.1,shadow=.6); p(blob((-7,0),(-5,-6),(1,-7),(7,-4),(6.6,3),(1,7),(-5,5)),RSM,3.4)(circle(0,0,3.2),RSM,1.6,shadow=.3)
def p_ph(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,120),'#e08c80',30,.32); both(c,lambda q:laurel(q,R+33,158,30,11.6,40,17))
    c(band(R,R+27),IVP,12)(band(R,R+6),GLD,3.2,shadow=.5)(band(R+22,R+28),GLD,3.4,shadow=.4)
    for a in (45,90,135,225,270,315): q=c.to(T(*polar(a,R+14),a)); q(circle(0,0,8),GLD,3)(circle(0,0,5.2),ROS,3,shadow=0)
    for a in (22.5,67.5,112.5,157.5,202.5,247.5,292.5,337.5): c.to(T(*polar(a,R+14),a))(gem(7,15),GLD,2.4,shadow=.4)
    both(c,lambda q:prayer(q.to(T(29,121,-12)),50,17)); libram(c.to(T(0,133)),.78); maul(c.to(T(0,-130)),.8,0)
def c_ph(p): both(p,lambda q:laurel(q.to(T(0,-4)),52,168,42,15,27,12)); maul(p.to(T(0,-8)),.62,62)
def cap_ph(p,side):
    q=p.to(T(-62,-2,0,.92)); both(q,lambda z:laurel(z.to(T(0,20)),76,168,48,11.4,35,15)); maul(q.to(T(0,-58)),.92,184); both(q,lambda z:prayer(z.to(T(27,74,-9)),44,15)); libram(q.to(T(0,46)),.8)
def garland(p,g): lleaf(p.to(T(0,6,44)),31,13); lleaf(p.to(T(3,8,72)),25,11,GLDD)
def rosette(p,g):
    for a in (-52,52,-26,26,0): lleaf(p.to(T(0,3,a)),(24,24,30,30,34)[(-52,52,-26,26,0).index(a)],11,GLD if a in (0,52,-52) else IVP)
    p(circle(0,0,8.4),GLD,3.4)(circle(0,0,5.4),ROS,3,shadow=0)
def w_ph(s):
    s.halo('#e0a088',24,.26); s.grow(garland,17.2,seed=4,n=4,spin=0,jitter=0,size=(1,1),bottom=1); s.grow(rosette,129,seed=5,n=5,spin=0,jitter=0,size=(1,1),bottom=.9)
    s.rail(IVP,-6,13,0,8,bevel=9); s.rail(GLD,-6,-1.4,0,3,layer='front',bevel=2.4); s.strand(RSM,4,5,2.4,6,vary=.05,outline=.5,shadow=.3)
    s.grow(lambda p,g:p(circle(0,0,5.2),GLD,3)(circle(0,0,3.4),PRL,2,shadow=0),64.5,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#a86858 #f0b8a0 #fff4ea',reach=28,dens=.3,turb=1.2,cell=70,layer='mist',alpha=.18)
def cr_ph(p): rosette(p.to(T(0,2)),None)
def em_ph(p): maul(p.to(T(0,-32)),.36,64)
# ---- Protection: Truthguard
def tshape(w,h,k=1): return Shape([np.vstack([[(0,-h*.5*k)],spline([(-w*.2*k,-h*.44*k),(-w*.5*k,-h*.46*k),(-w*.5*k,-h*.1*k),(-w*.36*k,h*.22*k),(0,h*.5*k)]),spline([(0,h*.5*k),(w*.36*k,h*.22*k),(w*.5*k,-h*.1*k),(w*.5*k,-h*.46*k),(w*.2*k,-h*.44*k)])])])
def truthguard(p,s=1,core=True):
    """Truthguard: silver rim, blue field, a golden titan ring with the hand of Tyr. 132 x 164 px."""
    p=p.to(T(s=s)); w,h=132,164; p(tshape(w,h),SLR,9)(tshape(w,h,.87),GLD,4,shadow=.5)(tshape(w,h,.81),BLU,13,shadow=.5,eng=[[(0,-64),(0,-42)],[(0,38),(0,62)],[(-50,-6),(-40,-6)],[(50,-6),(40,-6)],[(-43,-52),(-30,-38)],[(43,-52),(30,-38)],[(-30,34),(-24,26)],[(30,34),(24,26)]],ewidth=2)
    for x,y in ((-55,-64),(55,-64),(-58,-20),(58,-20),(-38,38),(38,38)): p(circle(x,y,4.6),GLD,2.6)
    if core:
        q=p.to(T(0,-8)); q.glow(circle(0,0,34),'#8cc8ff',12,.35,False); q(band(31,41),GLD,5,eng=[[polar(a,33),polar(a+7,39)] for a in range(0,360,20)],ewidth=1.4); q(circle(0,0,31),BLD,6,shadow=.4); q.glow(circle(0,0,17),'#8cd4ff',12,.55,False); hand(q.to(T(0,4)),.6,None,SLR)
def oath(p,l=150,g=62):
    """Oathseeker: point down from the origin, hilt up."""
    p(poly((-11,0),(-9,l*.82),(0,l),(9,l*.82),(11,0)),BLA,7,eng=[[(0,6),(0,l*.7)]],ewidth=2.4); p(poly((-5,-4),(-4.4,-38),(4.4,-38),(5,-4)),BLD,4,eng=[[(-5,-y),(5,-y-4)] for y in range(8,36,7)],ewidth=1.2)
    p(taper([(-g*.5,-7),(-g*.24,0),(0,-2),(g*.24,0),(g*.5,-7)],[8,9,14,9,8]),GLD,4); p(circle(0,-43,8.6),GLD,4)(circle(0,-43,5),SKY,2.6,shadow=0); p(gem(12,16).tf(T(0,-1)),SKY,3,shadow=.3)
def plate(m,t):
    """One plate of the armour: a wide rounded scale with a trimmed edge."""
    def f(p,g): S=lambda k:Shape([np.vstack([spline([(-25*k,8),(-24*k,-6*k),(-14*k,-17*k),(0,-20*k)]),spline([(0,-20*k),(14*k,-17*k),(24*k,-6*k),(25*k,8)])])]); p(S(1),t,4.4,shadow=.75)(S(.84),m,7,shadow=.3); p(circle(0,-9,2.6),t,1.6,shadow=.5)
    return f
def p_pr(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,120),'#2c68c8',28,.34); S=lambda k:Shape([np.vstack([[(0,-128*k)],spline([(-50*k,-119*k),(-128*k,-124*k),(-132*k,-20*k),(-98*k,82*k),(0,178*k)]),spline([(0,178*k),(98*k,82*k),(132*k,-20*k),(128*k,-124*k),(50*k,-119*k)])])])
    H=lambda k:Shape(S(k).polys,circle(0,0,R+8).polys); c(H(1),SLR,9)(H(.945),GLD,3.6,shadow=.4)(H(.915),BLU,12,shadow=.5,eng=[[(x*a,y) for x,y in L] for a in (-1,1) for L in ([(106,-96),(88,-78)],[(112,-40),(104,-34)],[(98,38),(90,34)],[(70,84),(62,76)])],ewidth=2)
    for x,y in ((108,-104),(122,-34),(107,40),(66,100)): both(c,lambda q:q(circle(x*.99,y,5),SLR,2.8))
    c(band(R,R+25),STE,12,eng=[[polar(a,R+9),polar(a+(4 if i%2 else -4),R+20)] for i,a in enumerate(range(0,360,12))],ewidth=1.8)(band(R,R+6),GLD,3.2,shadow=.5)(band(R+21,R+26),GLD,3,shadow=.4)
    for a in (60,120,240,300): c.to(T(*polar(a,R+13.5)))(circle(0,0,9),GLD,3.4)(circle(0,0,5.8),SKY,3,shadow=0)
    q=c.to(T(0,133)); q.glow(circle(0,0,16),'#7cc8ff',13,.55,False); q(gem(34,46),GLD,5)(gem(22,32),SKY,7,shadow=.2)
    q=c.to(T(0,-129)); q(band(34,44),GLD,5,eng=[[polar(a,36),polar(a+6,42)] for a in range(0,360,18)],ewidth=1.4)(circle(0,0,35),BLD,7,shadow=.4); q.glow(circle(0,-2,20),'#8cd4ff',12,.5,False); hand(q.to(T(0,5)),.86)
def c_pr(p): both(p,lambda q:[plate((BLU,STE,BLU)[i],GLD)(q.to(T(x,y,a,1.05)),None) for i,(x,y,a) in enumerate(((70,14,72),(56,0,50),(38,-10,28)))]); truthguard(p.to(T(0,-2)),.72)
def cap_pr(p,side): q=p.to(T(-62,0,0,.96)); oath(q.to(T(0,-82)),212,74); both(q,lambda z:[plate((STE,BLU,STE)[i],GLD)(z.to(T(x,y,a,1.1)),None) for i,(x,y,a) in enumerate(((58,30,100),(60,-6,84),(52,-40,58)))]); truthguard(q.to(T(0,-4)),.98)
def w_pr(s):
    s.halo('#2c60b8',24,.28); i=[0]
    def pls(p,g): i[0]+=1; plate(BLU if i[0]%2 else STE,GLD if i[0]%2 else SLR)(p,g)
    s.grow(pls,34.5,seed=4,n=4,spin=0,jitter=0,size=(1,1),bottom=1); s.rail(STE,-6,13,0,8,bevel=9); s.rail(GLD,-6,-1.4,0,3,layer='front',bevel=2.4); s.strand(BLU,4.4,5,1.6,4,vary=.05,outline=.5,shadow=.35)
    k=[0]
    def st(p,g): k[0]+=1; p(circle(0,0,6),GLD if k[0]%2 else SLR,3)(circle(0,0,3.6),SKY if k[0]%2 else STD,2,shadow=0)
    s.grow(st,43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#1c3c78 #5c94dc #dcf0ff',reach=28,dens=.3,turb=1.2,cell=70,layer='mist',alpha=.18)
def cr_pr(p): both(p,lambda q:plate(STE,GLD)(q.to(T(8,3,46,.72)),None)); truthguard(p.to(T(0,-8)),.23,False); p(circle(0,-9,5),GLD,2)(circle(0,-9,3.2),SKY,2,shadow=0)
def em_pr(p): truthguard(p.to(T(0,-27)),.38)
# ---- Retribution: the Ashbringer
def hfl(p,l,w,b=0): p(flame(l,w,b),FIR,4,shadow=.25,outline=.5); p.to(T(0,1))(flame(l*.62,w*.56,b*.6),FIW,3,shadow=0,outline=0)
def ashb(p,up=150,down=70,w=34,fire=True):
    """The Ashbringer: broad blade up from the origin, golden sun hub with the hand, winged guard, red grip."""
    if fire:
        p.glow(poly((-w*.6,0),(0,-up),(w*.6,0)),'#ffb030',18,.5)
        for i,y in enumerate(np.linspace(-34,-up*.86,6)): both(p,lambda q:hfl(q.to(T(w*.36,y+10,(34,24,38,22,30,16)[i])),(40,34,44,36,34,30)[i],15,4))
    p(poly((-w*.36,0),(-w*.5,-up*.16),(-w*.42,-up*.74),(0,-up),(w*.42,-up*.74),(w*.5,-up*.16),(w*.36,0)),GLD,5)(poly((-w*.3,-2),(-w*.4,-up*.17),(-w*.32,-up*.72),(0,-up*.95),(w*.32,-up*.72),(w*.4,-up*.17),(w*.3,-2)),BLA,8,shadow=.3); p(taper([(0,-20),(0,-up*.8)],[7,1.4],smooth=False),FIW,2,shadow=0,outline=.5)
    p(poly((-6,8),(-5,down-6),(5,down-6),(6,8)),CRI,4,eng=[[(-6,y),(6,y+5)] for y in range(22,int(down)-8,7)],ewidth=1.3); p(circle(0,down,9.4),GLD,4)(circle(0,down,5.4),ROS if 0 else FIR,3,shadow=0)
    both(p,lambda q:(q(Shape([np.vstack([spline([(8,-8),(28,-9),(46,-19),(60,-40)]),spline([(60,-40),(57,-14),(40,5),(8,11)])])]),GLD,6,eng=[spline([(16,1),(36,-3),(51,-19)])],ewidth=1.2),q(taper([(20,8),(33,9),(44,2)],[7,5,1]),GLDD,3)))
    p(circle(0,0,25),GLD,7,eng=[[polar(a,20),polar(a,23.6)] for a in range(0,360,20)],ewidth=1.4)(circle(0,0,18),CRE,5,shadow=.4); p.glow(circle(0,0,10),'#ffb040',7,.4,False); hand(p.to(T(0,2.4)),.37)
def bladew(p,l=100,n=6):
    """Avenging Wrath: a wing whose feathers are golden sword blades. Opens to +x."""
    for i in range(n): f=i/(n-1); a=118-88*f; L=l*(.56+.44*math.sin(math.pi*(.16+.5*f))); q=p.to(T(5+4*f,14-22*f,a)); q(Shape([np.array([(-5,5),(-7.4,-6),(-6.6,-L*.82),(0,-L),(6.6,-L*.82),(7.4,-6),(5,5)])]),GLD if i%2==0 else BLA,5,eng=[[(0,-4),(0,-L*.8)]],ewidth=1.3,shadow=.7)
def banner(p,l=70,w=26):
    """A torn crimson banner end."""
    p(Shape([np.array([(-w*.5,0),(-w*.46,l*.4),(-w*.6,l*.92),(-w*.34,l*.8),(-w*.16,l*1.04),(w*.06,l*.82),(w*.24,l*.96),(w*.42,l*.7),(w*.56,l*.78),(w*.48,l*.36),(w*.5,0)])]),CRI,5,eng=[spline([(-w*.2,4),(-w*.16,l*.4),(-w*.24,l*.76)]),spline([(w*.18,4),(w*.22,l*.4),(w*.14,l*.72)])],ewidth=1.4,shadow=.7); p(blob((-w*.56,-3),(w*.56,-3),(w*.56,4),(-w*.56,4)),GLD,2.6)
def p_re(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,122),'#d86818',32,.4); both(c,lambda q:[hfl(q.to(T(*polar(a,R+14),a*.72)),l,26,b) for a,l,b in ((152,52,-6),(134,60,6),(30,50,-5))])
    both(c,lambda q:[(lambda z,L:z(Shape([np.array([(-5,5),(-9,-6),(-8,-L*.82),(0,-L),(8,-L*.82),(9,-6),(5,5)])]),GLD if i%2==0 else BLA,5.4,eng=[[(0,-4),(1,-L*.8)]],ewidth=1.4,shadow=.7))(q.to(T(*polar(a,R+10),a-20)),l) for i,(a,l) in enumerate(((122,52),(106,66),(90,78),(74,86),(58,88),(42,80)))])
    q=c.to(T(0,-126,180)); q(poly((-16,-232),(-17,-244),(0,-322),(17,-244),(16,-232)),GLD,5)(poly((-11.5,-232),(-12.5,-246),(0,-312),(12.5,-246),(11.5,-232)),BLA,6,shadow=.3); q(taper([(0,-234),(0,-290)],[5,1.2],smooth=False),FIW,1.8,shadow=0,outline=.5)
    both(c,lambda z:banner(z.to(T(34,100,-14)),58,28)); c(band(R,R+27),CRE,12)(band(R,R+6.5),GLD,3.4,shadow=.5)(band(R+22,R+28),GLD,3.2,shadow=.4)
    for a in range(22,360,45): c.to(T(*polar(a+.5,R+14.5),a))(gem(11,18),GLD,3)(gem(6,10.5),FIW,2,shadow=0)
    ashb(q,34,62,32,False)
def c_re(p): both(p,lambda q:bladew(q.to(T(14,8)),72,5)); ashb(p.to(T(0,8)),62,32,24)
def cap_re(p,side): q=p.to(T(-62,22,0,.92)); both(q,lambda z:bladew(z.to(T(17,8,-6)),82,6)); both(q,lambda z:banner(z.to(T(30,8,-6)),76,27)); ashb(q,146,84,36)
def w_re(s):
    s.halo('#c86018',26,.32); s.fog('#160402 #4c1006 #a83c0c #ffb040',reach=30,dens=.6,turb=1.3,cell=52,alpha=.7)
    s.grow(lambda p,g:hfl(p,g.uniform(26,46),g.uniform(14,19),g.uniform(-6,6)),28.7,seed=4,n=4,spin=9,bottom=.8); s.grow(lambda p,g:p(Shape([np.array([(-7,6),(-9,-10),(0,-36),(9,-10),(7,6)])]),GLD,5,eng=[[(0,2),(0,-26)]],ewidth=1.2),86,seed=6,n=5,spin=0,jitter=0,size=(1,1),bottom=.9)
    s.rail(CRE,-6,14,0,8,bevel=10); s.rail(GLD,-6,-1.4,0,3,layer='front',bevel=2.4); s.strand(GLD,4.4,5.5,2.8,6,vary=.08,outline=.6,shadow=.4)
    s.grow(lambda p,g:p(gem(12,15),GLD,3)(gem(6.6,8.6),FIW,2,shadow=0),43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#a02c08 #ff9428 #fff0b0',reach=32,dens=.42,turb=1.4,cell=58,layer='mist',alpha=.26)
def cr_re(p):
    for a,m in ((-50,GLD),(50,GLD),(0,BLA)): p.to(T(0,3,a))(Shape([np.array([(-5,3),(-6.4,-10),(0,-(32 if a==0 else 27)),(6.4,-10),(5,3)])]),m,4,eng=[[(0,0),(0,-20)]],ewidth=1.1)
    p(circle(0,0,8.4),GLD,3.4)(circle(0,0,5.2),CRE,3,shadow=0)
def em_re(p): ashb(p.to(T(0,-22,0,.42)),76,44,30)
exec(open(os.path.join(HERE,'pal2.py'),encoding='utf-8').read())
exec(open(os.path.join(HERE,'hol3.py'),encoding='utf-8').read())
TH={
 'PALADIN_HOLY':(Theme('PALADIN','HOLY','Holy',C('#b8586c','#b08c44','#ffd8c0','#fffaf6'),IVP,IVP,GLD,Y,'#f4bc88',lambda t:4.2,cr_ph,em_ph,47),Wrap(w_ph,cap_ph,lambda s:None,IVP),p_ph,c_ph),
 'PALADIN_PROTECTION':(Theme('PALADIN','PROTECTION','Protection',C('#2c5cb4','#b08c3c','#b4dcff','#f6faff'),STE,STE,GLD,Y,'#5c9ce8',lambda t:4.2,cr_pr,em_pr,47),Wrap(w_pr,cap_pr,lambda s:None,STE),p_pr,c_pr),
 'PALADIN_RETRIBUTION':(Theme('PALADIN','RETRIBUTION','Retribution',C('#a42430','#b08030','#ffd478','#fff8ec'),CRE,CRE,GLD,Y,'#f08c30',lambda t:4.2,cr_re,em_re,47),Wrap(w_re,cap_re,lambda s:None,CRE),p_re,c_re)}
