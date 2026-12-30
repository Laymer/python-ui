"""Concept recipes for the three Warrior specs, 2.0 look. Calm on purpose: worn steel, leather, iron and scale; hardly any light.
Lore: Arms = Strom'kar, the greatsword of King Thoradin of Arathor; Fury = the two Warswords of the Valarjar, one of Odyn, one of Helya,
and a vrykul's spectacle helm; Protection = the Scale of the Earth-Warder, a scale of Neltharion made into a shield, and a shield wall.
The shapes are my own."""
from rogue27 import *
CLS='v30'; exec(compile(open(HERE+'/edges.py',encoding='utf-8').read(),'edges.py','exec'),globals())
STYLES['WARRIOR_ARMS'].update(kind='mist',smoke=.22,speed=.3,sway=.3,low=.1,high=.16,seconds=6,sigils=False,motes=False,add=False,rim=0)
STYLES['WARRIOR_FURY'].update(kind='smoke',smoke=.42,speed=.5,sway=.7,low=.12,high=.2,seconds=4,sigils=False,motes=False,add=False,rim=0)
STYLES['WARRIOR_PROTECTION'].update(kind='mist',smoke=.2,speed=.25,sway=.2,low=.1,high=.16,seconds=7,sigils=False,motes=False,add=False,rim=0)
STL=Mat('#14181c #4c545c #8c969e #dce4e8','brushed',.3,.6); STD=Mat('#0a0c0f #262b31 #4a525a #8e98a0','hammer',.9,.6); BRS=Mat('#160e06 #46371f #7c6540 #bca880','hammer',.8,.6)
SAD=Mat('#0c0603 #38210f #6a4424 #a87c4c','leather',1,.35); BAN=Mat('#0e0403 #30120f #54231f #85514a','cloth',1,.2); RUND=Mat('#0a0c0e #1c2024 #30363c #586068',amt=.4,spec=.3)
IRN=Mat('#07080a #1e2024 #41454b #868c94','hammer',1.1,.6); OXB=Mat('#0a0202 #300a09 #5c1a16 #985044','leather',.9,.3); COP=Mat('#120602 #3c2014 #6c4228 #a87c58','hammer',.8,.6); BRDC=Mat('#0e0402 #34160c #5e2e1a #986848','fur',1.2,.2)
ODN=Mat('#18120a #5e5038 #a8966c #f0e4c0','brushed',.7,.8); HEL=Mat('#05090b #1a2a2e #3c5458 #88a8a8','brushed',.9,.7)
SCB=Mat('#040406 #15161c #30333e #747c90','stone',.3,.6); SCD=Mat('#030304 #0e0f14 #22242c #545a6a','stone',.7,.6); BLS_=Mat('#080c12 #26323e #4a5c6c #90a4b4','hammer',.9,.6); BRO=Mat('#140b04 #44311b #785b36 #b89a6c','hammer',.8,.65)
def grip(p,l,w,m,y0=6): p(poly((-w*.5,y0),(-w*.58,l*.5),(-w*.5,l),(w*.5,l),(w*.58,l*.5),(w*.5,y0)),m,4.4,eng=[[(-w*.6,y),(w*.6,y+5)] for y in np.arange(y0+4,l-3,7)],ewidth=1.4)
def strom(p,l=190,w=38,s=1,g=54):
    """Strom'kar: one broad, heavy blade of a king. Tip up, guard at the origin, grip down."""
    p=p.to(T(s=s)); H=[(-.42,4),(-.6,-.05*l),(-.62,-.13*l),(-.46,-.19*l),(-.47,-.5*l),(-.54,-.8*l)]; S=lambda k,t:poly(*[(x*w*k,y) for x,y in H],(0,-l+t),*[(-x*w*k,y) for x,y in H[::-1]])
    p(S(1,0),STL,7); p(taper([(0,-6),(0,-l*.4),(0,-l*.8)],[w*.36,w*.3,w*.12],smooth=False),STD,2.6,shadow=.2,outline=.7)
    for i,f in enumerate((.1,.2,.3,.4,.5)): y=-l*f-4; [p(taper(q,[1.7,1.7],smooth=False),RUND if i%2 else BRS,.9,shadow=0,outline=.3) for q in ([[(-2.6,y+5),(-2.6,y-5)],[(-2.6,y-4),(3,y)]] if i%2 else [[(0,y+5),(0,y-5)],[(-3.4,y+2),(3.4,y-2)]])]
    for f,sd in ((.36,1),(.62,-1),(.71,1)): x=sd*w*.5; p(poly((x+sd*2,-l*f-4),(x-sd*4,-l*f),(x+sd*2,-l*f+3)),STD,1.2,shadow=0,outline=.3)
    grip(p,g,12,SAD); both(p,lambda q:(q(poly((0,-9),(30,-7),(47,-15),(54,-4),(45,8),(24,7),(0,11)),BRS,5.5,eng=[spline([(8,0),(28,1),(44,-4)])],ewidth=1.4)))
    p(poly((-13,-12),(13,-12),(16,0),(0,16),(-16,0)),STD,5); p(gem(15,17),BRS,4,shadow=.3); p(circle(0,g+7,12),BRS,6)(circle(0,g+7,6),STD,3,shadow=.2)
def cloth(p,l,w,b=0,m=None,seed=1):
    """A torn war banner, hanging down from the origin."""
    g=np.random.default_rng(seed); n=7; e=[(w*.5-w*i/(n-1)+b,l*(.82+.18*(i%2))+g.uniform(-4,4)) for i in range(n)]
    p(Shape([np.vstack([spline([(-w*.5,0),(-w*.46+b*.3,l*.4),(-w*.5+b,l*.8)]),np.array(e[::-1]),spline([(w*.5+b,l*.8),(w*.48+b*.3,l*.4),(w*.5,0)])])]),m or BAN,6,eng=[spline([(x*w,3),(x*w+b*.4,l*.42),(x*w*1.05+b,l*.78)]) for x in (-.27,-.02,.24)],ewidth=2)
def ringplates(c,n,ln,m,trim,r=17,gap=3,skip=()):
    for i in range(n):
        a=i*360/n
        if i in skip: continue
        h=180/n-gap; c(band(R+3,R+ln,a-h,a+h,40),m,6); [c(circle(*polar(a+z*(h-3.4),R+r),3),trim,1.8,shadow=.4) for z in (-1,1)]
def p_ar(cv):
    c=Pen(cv,T()); both(c,lambda q:cloth(q.to(T(72,66,-13)),72,42,6,seed=3)); strom(c.to(T(0,-134,180)).to(T(0,0)),0.01+200,34,.01) if False else None
    both(c,lambda q:strom(q.to(T(122,42,3)),184,31,.9,44)); c(band(R,R+25),SAD,10); ringplates(c,8,22,STL,BRS,12,6,()); c(band(R,R+5),BRS,2.8,shadow=.5)
    for a in range(0,8): q=c.to(T(*polar(a*45+22.5,R+13),a*45+22.5)); [q(taper([(x,-13),(x,12)],[4,4],smooth=False),SAD,2,shadow=.5) for x in (-5.5,0,5.5)]
    q=c.to(T(0,-R-20)); q(poly((-46,20),(-52,-4),(-30,-18),(0,-30),(30,-18),(52,-4),(46,20),(0,28)),STD,9,eng=[spline([(-42,12),(-44,-2),(-26,-11),(0,-21),(26,-11),(44,-2),(42,12)])],ewidth=1.6); [q(circle(x,y,3.2),BRS,2) for x,y in ((-37,6),(37,6),(-20,-6),(20,-6))]; q(gem(26,32),BRS,6)(gem(15,20),BAN,5,shadow=.2)
    q=c.to(T(0,R+22)); q(poly((-24,-12),(24,-12),(19,8),(0,24),(-19,8)),STD,6); q(circle(0,0,8),BRS,4)
def c_ar(p): both(p,lambda q:cloth(q.to(T(40,2,-6)),52,40,5,seed=5)); strom(p.to(T(-52,-2,90)),158,30,.86,46); p(poly((-19,-21),(19,-21),(22,0),(0,24),(-22,0)),STD,6); p(gem(20,25).tf(T(0,-1)),BRS,5)
def cap_ar(p,side):
    q=p.to(T(-56,0,0,.94)); q(taper([(-54,-74),(54,-74)],[8,8],smooth=False),SAD,3.6); both(q,lambda z:z(circle(56,-74,7.5),BRS,4)); cloth(q.to(T(0,-72)),150,88,0,seed=8); strom(q.to(T(0,-52,180)),168,44,1,48)
def em_ar(p): strom(p.to(T(0,-44,180,.46)),118,40,.9,38)
def cr_ar(p): p(poly((-16,4),(-16,-12),(-8,-19),(8,-19),(16,-12),(16,4)),STL,5); stud(p,6.4,BRS,None,-6)
@edge('WARRIOR_ARMS',cr_ar)
def f(s):
    """Long steel plates over saddle leather, bound with straps: the grip of a greatsword."""
    if s.kind not in ('bar','window'):
        if 'crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo'): return
        s.fog('#0a0806 #1e1812 #3c3228',reach=26,dens=.42,turb=1.2,cell=64,alpha=.45); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
        s.rail(SAD,-8,36,0,8,bevel=12); run(s,lambda p,g,i:[p(poly((-56,3),(-59,-17),(-48,-37),(0,-44),(48,-37),(59,-17),(56,3)),STL,9,eng=[[(-44,-19),(44,-19)]],ewidth=4.6),[p(circle(x,-9,4),BRS,2.4) for x in (-49,49)]],150,'front')
        h=180/round(6.2832*190/150); [Pen(s.front,T()).to(T(*polar(k*2*h+h,190),k*2*h+h))(taper([(x-1,-40),(x+1,6)],[8,8],smooth=False),SAD,3.4,shadow=.6) for k in range(round(180/h)) for x in (-8.4,0,8.4)]; s.rail(BRS,-7.8,-3,0,3,layer='front',bevel=2.6); return
    s.fog('#0a0806 #1e1812 #3c3228',reach=26,dens=.42,turb=1.2,cell=64,alpha=.45); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14); s.rail(SAD,-8,15,0,8,bevel=9)
    run(s,lambda p,g,i:p(poly((-37,4),(-38,-9),(-31,-20),(0,-24),(31,-20),(38,-9),(37,4)),STL,6,eng=[[(-29,-9),(29,-9)]],ewidth=2.6),86,'front',corner=0)
    s.kind=='bar' and run(s,lambda p,g,i:p(poly((-30,10),(-26,-10),(0,-20),(26,-10),(30,10),(0,2)),STL,6)(circle(0,-7,4.4),BRS,2.4),86,'front',top=0,bottom=0,side=0)
    def st(p,g,i): [p(taper([(x-1,-18),(x+1,7)],[5,5],smooth=False),SAD,2.4,shadow=.6) for x in (-5.4,0,5.4)]
    s.kind=='window' or run(s,lambda p,g,i:st(p.to(T(43,0)),g,i),86,'front',corner=0); s.rail(BRS,-7.8,-4.4,0,3,layer='front',bevel=2.2)
    run(s,lambda p,g,i:[p(circle(x,-6,2.8),BRS,1.7,shadow=.4) for x in (-33,33)],86,'front',corner=0)
# ---- Fury
def odin(p,l=170,w=32,s=1):
    """The sword of Odyn: straight, pale and golden, lobed pommel."""
    p=p.to(T(s=s)); p(poly((-w*.5,2),(-w*.47,-l*.82),(0,-l),(w*.47,-l*.82),(w*.5,2)),ODN,6); p(taper([(0,-5),(0,-l*.76)],[w*.34,w*.2],smooth=False),COP,2.2,shadow=.2,outline=.6)
    z=np.arange(-l*.7,-10,13); [p(taper([(-3*(-1)**i,y+6),(3*(-1)**i,y-6)],[1.8,1.8],smooth=False),ODN,.9,shadow=0,outline=.3) for i,y in enumerate(z)]
    grip(p,42,11,OXB); p(pill(62,15,0,0,7),BRS,5); both(p,lambda q:q(circle(27,0,4),STD,2,shadow=.3)); p(pill(34,10,0,42,5),BRS,4); [p(circle(x,50,r),BRS,4) for x,r in ((-11,7),(11,7),(0,9.6))]
def helya(p,l=170,w=32,s=1):
    """The sword of Helya: the same smith, drowned and dark, the edge eaten by the sea."""
    p=p.to(T(s=s)); L=[(-w*.5,2),(-w*.5,-l*.2),(-w*.38,-l*.24),(-w*.52,-l*.3),(-w*.48,-l*.52),(-w*.36,-l*.56),(-w*.5,-l*.63),(-w*.44,-l*.84)]; p(poly(*L,(0,-l),*[(-x*(1 if i%3 else .96),y-3*(i%2)) for i,(x,y) in enumerate(L)][::-1]),HEL,6)
    p(taper([(0,-5),(0,-l*.76)],[w*.34,w*.2],smooth=False),IRN,2.2,shadow=.2,outline=.6); z=np.arange(-l*.7,-10,13); [p(taper([(-3*(-1)**i,y+6),(3*(-1)**i,y-6)],[1.8,1.8],smooth=False),HEL,.9,shadow=0,outline=.3) for i,y in enumerate(z)]
    grip(p,42,11,IRN); p(taper([(-32,-9),(-18,0),(0,3),(18,0),(32,-9)],[6,12,15,12,6]),IRN,5); p(pill(32,10,0,42,5),IRN,4); p(poly((-13,44),(13,44),(8,58),(0,63),(-8,58)),IRN,5)
def braidlock(p,pts,w,m):
    """A plaited strand of beard: lobes that alternate, an iron ring near the end."""
    q=spline(pts,n=10); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; n=int(d[-1]/(w*.5))
    for i in range(n):
        f=d[-1]*i/n; x,y=np.interp(f,d,q[:,0]),np.interp(f,d,q[:,1]); x2,y2=np.interp(f+2,d,q[:,0]),np.interp(f+2,d,q[:,1]); a=math.degrees(math.atan2(x2-x,-(y2-y))); k=1-.42*i/n; z=(-1)**i; v=p.to(T(x,y,a,k)); v(blob((-z*w*.42,-w*.5),(z*w*.1,-w*.56),(z*w*.5,w*.02),(z*w*.2,w*.5),(-z*w*.2,w*.2)),m,w*.24,shadow=.5,eng=[spline([(-z*w*.2,-w*.4),(z*w*.22,-w*.05),(z*w*.14,w*.34)])],ewidth=1.1)
    x,y=q[-1]; v=p.to(T(x,y,a)); v(blob((-4,2),(-6,-9),(0,-20),(6,-9),(4,2)),m,3,shadow=.4); v(pill(13,8,0,3,3),COP,3)
def vhelm(p,s=1,beard=True):
    """A Valarjar's spectacle helm with a plaited beard. About 110 wide."""
    p=p.to(T(s=s))
    if beard:
        both(p,lambda q:[braidlock(q.to(T()),z,15,BRDC) for z in ([(32,26),(38,48),(33,76)],)]); both(p,lambda q:q(blob((2,24),(36,18),(42,38),(26,60),(4,66)),BRDC,8,eng=[spline([(x,26),(x*.94,44),(x*.7,58)]) for x in (8,16,24,32)],ewidth=1.4)); braidlock(p,[(0,40),(1,66),(0,98)],20,BRDC)
    p(blob((-34,-6),(34,-6),(30,34),(0,42),(-30,34)),DARK,8,shadow=0,outline=0)
    both(p,lambda q:q(poly((22,0),(49,-6),(50,20),(40,42),(27,32),(25,14)),IRN,6,eng=[spline([(45,0),(45,20),(37,35)])],ewidth=1.4))
    p(blob((-51,2),(-50,-32),(-29,-60),(0,-69),(29,-60),(50,-32),(51,2),(24,-7),(0,-9),(-24,-7)),IRN,15)
    p(taper([(0,-72),(0,-40),(0,-4)],[9,13,14]),COP,4,eng=[[(-5,y),(5,y+7)] for y in range(-63,-12,11)],ewidth=1.2)
    A=np.linspace(-1,1,13); p(taper([(51*t,-3-13*(1-t*t)) for t in A],[15]*13),COP,5,eng=[[(51*t+z*4,-3-13*(1-t*t)-5),(51*t-z*4,-3-13*(1-t*t)+5)] for t in np.linspace(-.86,.86,11) for z in (1,-1)],ewidth=1)
    both(p,lambda q:(q(Shape([spline([(3,-1),(20,-9),(43,-14),(43,5),(29,19),(8,15)],True)],[spline([(9,6),(20,0),(36,-6),(35,4),(26,11),(13,11)],True)]),IRN,4),q(poly((14,8),(31,0),(28,5),(19,9)),BRDC,1.2,shadow=0,outline=.3),q(circle(37,-34,3.2),COP,2)))
    p(poly((-6,-10),(6,-10),(8,22),(0,32),(-8,22)),COP,5)
def p_fu(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,126),'#0a0303',24,.6); odin(c.to(T(118,40,5)),178,31,.92); helya(c.to(T(-118,40,-5)),178,31,.92); c(band(R,R+26),OXB,10)
    knot(c,R+14); c(band(R,R+5),COP,2.8,shadow=.5); q=c.to(T(0,R+22)); q(circle(0,0,19),IRN,6)(band(12,15.4),COP,1.8,shadow=.3)(circle(0,0,8),OXB,4,shadow=.2); vhelm(c.to(T(0,-126)),.68,False)
def knot(c,r,n=11,am=6.4,w=8.4):
    """Iron plaited like a carved knot around the ring."""
    f=lambda a,ph:polar(a,r+am*math.sin(math.radians(a*n)+ph)); st=360/n/2
    for ph,m in ((0,IRN),(math.pi,COP)): c(taper([f(a,ph) for a in np.arange(0,361,3)],[w]*121,smooth=False),m,3.6,shadow=.6)
    for i in range(0,2*n,2): a=i*st; c(taper([f(b,0) for b in np.arange(a-st*.5,a+st*.5,1.5)],[w,w],smooth=False),IRN,3.6,shadow=.6)
def c_fu(p): odin(p.to(T(-44,30,58)),132,26,.86); helya(p.to(T(44,30,-58)),132,26,.86); vhelm(p.to(T(0,2)),.6,False)
def cap_fu(p,side):
    q=p.to(T(-56,0,0,.94)); q.glow(circle(0,10,70),'#0a0303',26,.6); odin(q.to(T(-50,76,26)),198,33,.96); helya(q.to(T(50,76,-26)),198,33,.96); vhelm(q.to(T(0,-4)),1.08)
def em_fu(p): vhelm(p.to(T(0,-14)),.46)
def cr_fu(p): p(pill(30,28,0,-3,11),IRN,5); p(band(7.4,11).tf(T(0,-3)),COP,2); p(circle(0,-3,4),COP,2.4)
@edge('WARRIOR_FURY',cr_fu)
def f(s):
    """Iron and copper plaited like carved northern knotwork, on oxblood leather."""
    if s.kind not in ('bar','window'):
        if 'crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo'): return
        s.fog('#040101 #150504 #30100c',reach=36,dens=.75,turb=1.2,cell=58,alpha=.65); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
        s.rail(OXB,-8,42,0,8,bevel=12); s.braid(IRN,COP,15,17,12,4.2,shadow=.6,bevel=6); s.rail(COP,-7.8,-3,0,3,layer='front',bevel=2.6); return
    s.fog('#040101 #150504 #30100c',reach=36,dens=.75,turb=1.2,cell=58,alpha=.65); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14); s.rail(OXB,-8,19,0,8,bevel=9); s.braid(IRN,COP,9,5,7.4,5,shadow=.6,bevel=4)
    s.rail(COP,-7.8,-4.6,0,3,layer='front',bevel=2.2)
# ---- Protection
def escale(p,s=1,back=True):
    """The Scale of the Earth-Warder: one black dragon scale in a bronze frame. About 120 wide, 170 high, centred."""
    p=p.to(T(s=s)); S=lambda k,y=0:blob((0,-80*k+y),(-34*k,-76*k+y),(-58*k,-52*k+y),(-60*k,-8*k+y),(-42*k,42*k+y),(-12*k,80*k+y),(0,88*k+y),(12*k,80*k+y),(42*k,42*k+y),(60*k,-8*k+y),(58*k,-52*k+y),(34*k,-76*k+y))
    p(S(1),BRO,7); p(S(.86),SCB,15,shadow=.4,eng=[spline([(-46*k,-34+y),(-30*k,18+y),(0,44+y),(30*k,18+y),(46*k,-34+y)]) for k,y in ((1,-30),(.94,0),(.74,28))],ewidth=2.2)
    p(taper([(0,-66),(0,0),(0,70)],[7,10,3]),SCD,4,shadow=.3)
    for x,y,a in ((-52,-46,-52),(52,-46,52),(-51,6,-98),(51,6,98),(-28,60,-140),(28,60,140)): p.to(T(x,y,a))(pill(17,19,0,0,5),BRO,4,shadow=.6)(circle(0,0,4),BLS_,2,shadow=.3)
    p(blob((0,-88),(-17,-82),(-20,-66),(0,-54),(20,-66),(17,-82)),BRO,6); p(circle(0,-71,8),BLS_,4,shadow=.3)
def ssword(p,l=150,w=24,s=1):
    p=p.to(T(s=s)); p(poly((-w*.5,2),(-w*.46,-l*.84),(0,-l),(w*.46,-l*.84),(w*.5,2)),STL,5,eng=[[(0,-6),(0,-l*.78)]],ewidth=2.6); grip(p,34,10,SAD); p(pill(52,11,0,0,5),BRO,4.4); p(circle(0,40,9),BRO,5)
def wallsh(p,w=40,h=25,m=None):
    """One shield of the wall: a low arch with rim and boss."""
    p(poly(*[(math.cos(t)*w,-math.sin(t)*h) for t in np.linspace(0,math.pi,24)],(-w,7),(w,7)),BRO,4.6); k=.84; p(poly(*[(math.cos(t)*w*k,-math.sin(t)*(h-4.6)) for t in np.linspace(0,math.pi,24)],(-w*k,7),(w*k,7)),m or BLS_,7,shadow=.3,eng=[[(x,-h*.7),(x,5)] for x in (-w*.42,w*.42)],ewidth=1.3); p(circle(0,-6,7),BRO,4.4)
def p_pt(cv):
    c=Pen(cv,T())
    for a in (90,270,45,315,135,225): wallsh(c.to(T(*polar(a,R+22),a)),31,21,BLS_ if a in (90,270) else SCB)
    c(band(R,R+25),BLS_,10); [c(circle(*polar(a,R+15),3.4),BRO,2) for a in range(15,360,30)]; c(band(R,R+5),BRO,2.8,shadow=.5)
    q=c.to(T(0,-112)); both(q,lambda z:ssword(z.to(T(-34,24,52)),92,19,.86)); escale(q,.52); q=c.to(T(0,R+22)); q(poly((-24,-12),(24,-12),(20,8),(0,22),(-20,8)),BRO,6); q(circle(0,0,8),SCB,4)
def c_pt(p): both(p,lambda q:ssword(q.to(T(-22,20,66)),112,24,.84)); escale(p.to(T(0,2)),.42)
def cap_pt(p,side): q=p.to(T(-56,0,0,.94)); both(q,lambda z:ssword(z.to(T(-46,82,30)),208,30,.94)); escale(q.to(T(0,8)),1.06)
def em_pt(p): escale(p.to(T(0,-26)),.4)
def cr_pt(p): p(pill(32,30,0,-3,8),BRO,5); p(pill(23,21,0,-3,5),BLS_,4,shadow=.3); p(circle(0,-3,5.4),BRO,3)
@edge('WARRIOR_PROTECTION',cr_pt)
def f(s):
    """A shield wall: low round shields side by side."""
    if s.kind not in ('bar','window'):
        if 'crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo'): return
        s.fog('#05070a #121820 #2a3540',reach=26,dens=.42,turb=1.2,cell=64,alpha=.45); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
        s.rail(SCB,-8,30,0,8,bevel=12); run(s,lambda p,g,i:wallsh(p.to(T(0,-7,0,1.52)),36,25),119,'back'); s.rail(BLS_,-8,5,0,8,layer='back',bevel=7); s.rail(BRO,-7.8,-3,0,3,layer='front',bevel=2.6); return
    s.fog('#05070a #121820 #2a3540',reach=26,dens=.42,turb=1.2,cell=64,alpha=.45); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
    s.kind=='window' or run(s,lambda p,g,i:wallsh(p.to(T(43,0)),36,21,SCB),86,'back',corner=0); run(s,lambda p,g,i:wallsh(p,36,25),86,'front',corner=0) if False else run(s,lambda p,g,i:wallsh(p,37,26),86,'back',corner=0)
    isinstance(s.HW,(int,float)) and s.bar and s.kind=='bar' and [wallsh(Pen(s.back,T(x*(s.HW-7),y*(s.HH-7),r)),31,27) for x,y,r in ((1,-1,45),(1,1,135),(-1,1,225),(-1,-1,315))]; s.rail(BLS_,-8,6,0,8,bevel=7); s.rail(BRO,-7.8,-4.4,0,3,layer='front',bevel=2.2); s.grow(lambda p,g:p(circle(0,1.6,2.6),BRO,1.6,shadow=.4),21.5,layer='front',seed=3,n=0,spin=0,jitter=0,size=(1,1))
N=lambda s:None
TH={
 'WARRIOR_ARMS':(Theme('WARRIOR','ARMS','Arms',C('#7c4a2c','#3c444c','#d8b078','#f4ece0'),SAD,SAD,BRS,BAN,'#a87c4c',lambda t:4.2,cr_ar,em_ar,47),Wrap(N,cap_ar,N,SAD),p_ar,c_ar),
 'WARRIOR_FURY':(Theme('WARRIOR','FURY','Fury',C('#742018','#2c2a2c','#d88860','#f6eae4'),OXB,OXB,COP,OXB,'#9c3420',lambda t:4.2,cr_fu,em_fu,47),Wrap(N,cap_fu,N,OXB),p_fu,c_fu),
 'WARRIOR_PROTECTION':(Theme('WARRIOR','PROTECTION','Protection',C('#34506c','#3c3428','#c8a468','#eef2f6'),BLS_,BLS_,BRO,BLS_,'#5c7c98',lambda t:4.2,cr_pt,em_pt,47),Wrap(N,cap_pt,N,BLS_),p_pt,c_pt)}
for _k,(_f,_c) in E_.items():
    _t,_w,_p,_q=TH[_k]; _w.wrap=_f; _t.corner=_c
