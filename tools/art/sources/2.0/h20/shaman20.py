"""Concept recipes for the three Shaman specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project.
Lore: Elemental = the Windlord of Skywall (Al'Akir, then Thunderaan); Enhancement = the Doomhammer, black metal, with spirit wolves;
Restoration = Sharas'dal, the Scepter of Tides, and the waters of Neptulon the Tidehunter. The shapes are my own."""
from warlock20 import *
for k in ('ELEMENTAL','ENHANCEMENT','RESTORATION'): STYLES['SHAMAN_'+k].update(sigils=False,add=False)
# ---- shared: lightning and flowing strands
ZD=emit('#123c8c','#2c7ce8','#7cc8ff'); ZM=emit('#4cb0ff','#a8e0ff','#ffffff'); ZW=emit('#d8f4ff','#ffffff','#ffffff')
def zap(p,pts,w=9,seed=1,br=2,col='#48a0ff',M=(ZD,ZM,ZW),amp=.16):
    """A bolt of lightning through the given points: jagged, forked, thin at the end, white inside."""
    g=np.random.default_rng(seed); P=[np.array(q,float) for q in pts]
    for _ in range(3 if len(P)<4 else 2):
        Q=[P[0]]
        for a,b in zip(P,P[1:]): d=b-a; Q+=[(a+b)/2+np.array([-d[1],d[0]])*g.uniform(-amp,amp)*1.5,b]
        P=Q
    n=len(P); W=[w*(1-.86*i/(n-1)) for i in range(n)]; t=[tuple(v) for v in P]; p.glow(taper(t,[v*1.1 for v in W],smooth=False),col,w*1.5,.75)
    for k in range(br):
        i=int(n*(.25+.45*k/max(br-1,1))); d=P[min(i+1,n-1)]-P[i-1]; L=np.hypot(*(P[-1]-P[0]))*g.uniform(.22,.34); a=math.atan2(d[1],d[0])+(-1)**k*g.uniform(.6,1); u=np.array([math.cos(a),math.sin(a)]); v=np.array([-u[1],u[0]])
        b=[tuple(P[i]),tuple(P[i]+u*L*.4+v*L*.14),tuple(P[i]+u*L*.6-v*L*.08),tuple(P[i]+u*L)]
        for m,f in ((M[0],.75),(M[1],.42)): p(taper(b,[W[i]*f,W[i]*f*.7,W[i]*f*.6,.5],smooth=False),m,1.4,shadow=0,outline=.4)
    for m,f,o in ((M[0],1,.6),(M[1],.62,0),(M[2],.26,0)): p(taper(t,[max(v*f,.4) for v in W],smooth=False),m,1.6,shadow=.3 if o else 0,outline=o)
def flow(p,pts,w,M,col,lick=None,licks=0,seed=1,side=1,k=(.5,.42,.34,.26,.2)):
    """Twisting strands along a curve; `lick(p,length,width,bend)` grows from one side."""
    c=spline(pts,n=18); n=len(c); g=np.random.default_rng(seed); W=lambda t:max(math.sin(math.pi*min(t*1.05+.04,1))**.7,.04); N=np.gradient(c,axis=0); A=np.degrees(np.arctan2(N[:,0],-N[:,1])); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]*side
    p.glow(taper([tuple(v) for v in c[::3]],[w*.5,w,w,w*.4]),col,w*1.1,.45)
    for j in range(licks): i=int((.1+.84*j/max(licks-1,1))*(n-1)); o=c[i]+N[i]*w*.2; lick(p.to(T(o[0],o[1],A[i]+side*g.uniform(16,40))),w*g.uniform(1.6,3)*W(i/n),w*g.uniform(.6,.9),side*g.uniform(3,9))
    turns=max(1.5,np.hypot(*np.diff(c,axis=0).T).sum()/(w*4.6))
    for h,(ph,q,m) in enumerate(zip((0,2.1,4.2,3.1,1.0),k,(M[0],M[1],M[0],M[1],M[2]))):
        d=[tuple(c[i]+N[i]*w*.46*math.sin(turns*2*math.pi*i/n+ph)*W(i/n)) for i in range(n)]; p(taper(d,[w*q*(W(t)*.85+.05) for t in np.linspace(0,1,n)],smooth=False),m,2.4,shadow=.35 if h<3 else 0,outline=.6 if h<3 else 0)
# ---- Elemental: the Windlord
CLD=Mat('#060a14 #1e2c44 #4a6488 #b8d4f0','stone',.35,.3); CLL=Mat('#101a2c #3c5678 #7c9cc0 #e8f6ff','stone',.3,.3); SKY_=Mat('#0c1a30 #3a609c #7cacea #ecf8ff','stone',.4,.5); SKD_=Mat('#061020 #1c3a68 #4474b0 #b4dcff','stone',.45,.45); WDS=Mat('#24405c #80a8d0 #cce4fa #ffffff','brushed',.4,.4)
WSL=Mat('#0a0e16 #465468 #94a6bc #ffffff','hammer',.5,1); WGD=Mat('#1c1204 #6a4a18 #b48a3c #ffeab0','hammer',.6,1); WBR=Mat('#080c14 #2c3a50 #5c7088 #d0e0f0','hammer',.6,.9); WHN=Mat('#0a0e16 #2c3a50 #64789a #dcecff','grain',.6,.6)
WND=(SKD_,SKY_,WDS)
def puff(p,L,m=None,b=9):
    """One thundercloud from overlapping round heads."""
    p(Shape(sum([circle(x,y,r).polys for x,y,r in L],[])),m or CLD,b,shadow=.7,outline=1)
    for x,y,r in L[::2]: p(taper([polar(a,r*.62) for a in (-70,-30,10,45)],[1,3,3,1]).tf(T(x,y)),CLL,1.6,shadow=0,outline=0)
def rpuff(p,w,h,seed):
    g=np.random.default_rng(seed); n=5; puff(p,[((i-(n-1)/2)*w/n,g.uniform(-h*.25,h*.12)+abs(i-(n-1)/2)*h*.12,h*g.uniform(.36,.5)) for i in range(n)],(CLD,CLL)[seed%3==0],h*.3)
def wlord(p,s=1,horns=True,bl=1):
    """The Windlord's head: storm-blue face, great horns, a crown, burning white eyes and a beard of wind."""
    p=p.to(T(s=s)); p.glow(blob((0,-60),(-46,-10),(0,60),(46,-10)),'#4090ff',22,.5)
    if horns: both(p,lambda q:horn2(q,[(26,-34),(60,-38),(88,-62),(92,-98),(78,-128)],30,WHN))
    for i,(x,b,l) in enumerate(((-34,-16,54),(34,16,54),(-22,-14,76),(22,14,76),(-9,6,92),(9,-8,88),(0,5,104))):
        l*=bl; p(taper([(x*.8,18),(x*1.08,24+l*.3),(x*.8+b*.5,24+l*.65),(x*.4+b,20+l)],[17,17,10,1]),(SKD_,SKD_,WDS,WDS,SKY_,SKY_,WDS)[i],5,eng=[spline([(x*.8,22),(x*1.06,24+l*.3),(x*.8+b*.5,24+l*.6)])],ewidth=1.1,shadow=.6)
    p(poly((0,-58),(-24,-54),(-39,-34),(-42,-10),(-36,8),(-34,22),(-20,36),(0,40),(20,36),(34,22),(36,8),(42,-10),(39,-34),(24,-54)),SKY_,15,eng=[spline([(-34,14),(-26,20),(-22,30)]),spline([(34,14),(26,20),(22,30)])],ewidth=1.5)
    both(p,lambda q:(q(blob((5,-3),(15,-12),(32,-18),(36,-8),(28,4),(13,5)),DARK,3,shadow=0,outline=.9),q.glow(circle(20,-6,9),'#70c4ff',14,1,False),q(blob((9,-3),(20,-10),(31,-12),(26,-1),(16,1)),ZW,3,shadow=0,outline=0),zap(q,[(28,-9),(44,-20),(60,-22)],5,int(9),0),q(taper([(1,-7),(15,-17),(32,-25),(46,-24)],[11,14,11,2]),SKD_,6,shadow=.8)))
    p(poly((0,-14),(-6,4),(-9,12),(0,15),(9,12),(6,4)),SKY_,5,shadow=.4,outline=.7); p(blob((-13,24),(0,21),(13,24),(9,32),(0,34),(-9,32)),DARK,2,shadow=0,outline=.8); p.glow(circle(0,28,6),'#80ccff',6,.8,False)
    both(p,lambda q:q(taper([(0,17),(14,17),(28,26),(38,44),(34,58)],[7,12,11,7,1]),WDS,4,eng=[spline([(6,18),(22,22),(33,42)])],ewidth=1,shadow=.7))
    p(taper([(-42,-32),(-24,-42),(0,-46),(24,-42),(42,-32)],[11,13,15,13,11]),WGD,5); p(poly((-13,-38),(-10,-58),(0,-82),(10,-58),(13,-38),(0,-28)),WGD,6); q=p.to(T(0,-48)); q(gem(12,20),ZM,4,shadow=0); q.glow(gem(8,14),'#80d0ff',10,.8,False)
def cyclone(p,w,h,n=6):
    """A whirlwind: tilted rings of cloud, wide on top, a thin tail below."""
    p.glow(taper([(0,0),(0,h)],[w*1.6,8]),'#4090ff',14,.4); p(taper([(0,-h*.12),(3,h*.4),(-3,h*.75),(0,h*1.02)],[w*1.5,w*.95,w*.5,3]),CLD,9,shadow=.6)
    for i in range(n):
        t=i/(n-1); y=h*t; x=5*math.sin(i*1.9); r=w*(1-t)**.85+7; k=h/n*1.25*(1-t*.35); i%2 and zap(p,[(-r*.8,y),(r*.1,y+k*.5),(r*.8,y-2)],5,i+40,0); p.to(T(x,y,(-1)**i*5))(taper([(-r,-k*.3),(-r*.5,k*.18),(r*.3,k*.24),(r,-k*.34)],[k*.3,k,k,k*.2]),(CLD,SKD_,CLL)[i%3],k*.34,eng=[spline([(-r*.86,-k*.2),(0,k*.12),(r*.8,-k*.22)]),spline([(-r*.6,k*.3),(r*.1,k*.44),(r*.6,k*.12)])],ewidth=1.2,shadow=.6)
def windking(p,s=1):
    """The Windlord whole: shoulders in silver, fists full of lightning, a storm where legs would be. About 135 wide."""
    p=p.to(T(s=s)); p.glow(blob((-60,-40),(0,-90),(60,-40),(30,70),(-30,70)),'#3c8cff',28,.5); cyclone(p.to(T(0,44)),46,78,6)
    p(blob((0,-30),(-46,-26),(-48,0),(-32,34),(0,52),(32,34),(48,0),(46,-26)),SKD_,14,eng=[spline([(0,4),(1,22),(0,44)]),spline([(-34,14),(-18,22),(-2,16)]),spline([(34,14),(18,22),(2,16)])],ewidth=1.6)
    both(p,lambda q:rpuff(q.to(T(40,-46,16)),52,30,3)); p.glow(circle(0,24,22),'#60b8ff',20,.9,False)
    for sd,L in ((31,[(0,20),(-22,8),(-40,-8)]),(32,[(0,20),(22,8),(40,-8)]),(33,[(0,20),(-16,34),(-20,52)]),(34,[(0,20),(16,34),(20,52)])): zap(p,L,8,sd,1)
    def arm(q):
        q(taper([(44,-16),(61,8),(58,36)],[27,23,18]),SKY_,8); q(taper([(61,12),(58,36)],[27,23],smooth=False),WBR,6,eng=[[(48,20),(74,20)],[(47,30),(71,31)]]); q(blob((43,38),(60,34),(72,42),(70,58),(56,64),(43,56)),SKY_,8,eng=[[(50,48),(49,60)],[(57,48),(57,62)],[(64,47),(65,60)]],ewidth=1.3)
        q(blob((20,-32),(34,-52),(56,-50),(70,-30),(68,-10),(44,-12)),WSL,9,eng=[spline([(28,-30),(48,-38),(66,-22)])]); q(taper([(56,-46),(68,-60),(70,-76)],[13,9,1]),WGD,4); q(circle(47,-28,7),WGD,3)(circle(47,-28,4),ZM,2,shadow=0)
    both(p,arm); zap(p,[(57,52),(68,84),(54,122)],17,3,2); zap(p,[(-57,52),(-70,82),(-52,120)],17,8,2); both(p,lambda q:q.glow(circle(58,50,9),'#80ccff',14,.8,False)); wlord(p.to(T(0,-44)),.72)
def p_el(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#3c8cff',32,.5)
    for a,b,sd in ((62,20,1),(92,6,2),(122,-8,3)):
        zap(c,[polar(a,R+20),polar(a+b*.3,R+54),polar(a+b*.6,R+92)],19,sd,2); zap(c,[polar(-a,R+20),polar(-a-b*.3,R+54),polar(-a-b*.6,R+92)],19,sd+5,2)
    cyclone(c.to(T(0,R+16)),34,58,5)
    for i,a in enumerate(range(34,328,21)): rpuff(c.to(T(*polar(a,R+24),a)),58,34,i+1)
    for a,b,sd in ((46,78,21),(112,142,22),(-46,-78,23),(-112,-142,24)): zap(c,[polar(a,R+30),polar((a+b)/2,R+24),polar(b,R+32)],9,sd,1)
    flow(c,arcs(R+34,R+46,30,150),13,WND,'#60a8ff',None,0,2); flow(c,arcs(R+34,R+46,330,210),13,WND,'#60a8ff',None,0,3,-1)
    c(band(R,R+11),WSL,5)(band(R+9,R+13),WGD,2.4,shadow=.4)
    for a in range(45,316,30): q=c.to(T(*polar(a,R+6),a)); q(gem(9,11),ZM,3,shadow=.2,outline=.7); q.glow(gem(6,8),'#80ccff',7,.6,False)
    wlord(c.to(T(0,-134)),.82,True,.44)
def c_el(p): both(p,lambda q:[rpuff(q.to(T(x,y,r)),50,28,sd) for x,y,r,sd in ((58,14,24,4),(36,6,8,3))]); zap(p,[(44,10),(72,22),(92,16)],9,3,1); zap(p,[(-44,10),(-72,22),(-92,16)],9,4,1); wlord(p.to(T(0,-4)),.58)
def cap_el(p,side):
    q=p.to(T(-62,8,0,.94)); both(q,lambda z:[rpuff(z.to(T(x,y,r)),58,36,sd) for x,y,r,sd in ((44,98,-10,5),(22,108,0,6))]); windking(q.to(T(0,2)),1.02)
def w_el(s):
    s.halo('#3c8cff',30,.45); s.fog('#04070e #14223c #35547e #a8ccf4',reach=36,dens=.66,turb=1.5,cell=54,alpha=.8)
    s.grow(lambda p,g:zap(p.to(T(0,2,g.uniform(-24,24))),[(0,4),(g.uniform(-6,6),-g.uniform(14,20)),(g.uniform(-6,6),-g.uniform(34,48))],10,int(g.integers(999)),1),43,seed=3,n=6,spin=0,jitter=.3,bottom=.7)
    s.rail(SKD_,-6,14,0,6,bevel=8); s.grow(lambda p,g:rpuff(p.to(T(0,1)),g.uniform(40,50),g.uniform(23,30),int(g.integers(99))),28.7,seed=5,n=8,spin=4,jitter=.15,bottom=.85)
    s.rail(WSL,-7.6,-1.6,0,4,layer='front',bevel=3.4); s.strand(ZD,3.6,3,-3,7,vary=.3,outline=.5,shadow=.3); s.strand(ZW,1.5,3,-3,7,vary=.3,outline=0,shadow=0)
    s.grow(lambda p,g:p.to(T(0,-4))(gem(12,14),WGD,3)(gem(7,8.6),ZM,2,shadow=0),86,layer='front',seed=9,n=5,spin=0,jitter=0,size=(1,1)); s.fog('#1c3c68 #4c8cd8 #dcf0ff',reach=36,dens=.45,turb=1.6,cell=56,layer='mist',alpha=.3)
def cr_el(p): rpuff(p.to(T(0,-2)),34,24,3); zap(p,[(-2,-6),(3,-18),(-1,-34)],7,3,0); p.to(T(0,-3))(gem(13,16),WGD,3)(gem(8,10),ZM,2.4,shadow=0)
def em_el(p): wlord(p.to(T(0,-26)),.44)
# ---- Enhancement: the Doomhammer and the spirit wolves
BLK=Mat('#020203 #14141a #34343e #a0a4b4','hammer',.8,.95); BLE=Mat('#08080c #30323c #6c707e #e4e8f4','brushed',.5,1); LTH=Mat('#0a0503 #3a2214 #70482c #c09468','leather',.9,.3); LTR=Mat('#120404 #521a12 #8c3a24 #d88c60','leather',.8,.3); BRZ=Mat('#140a02 #5a3a14 #a4742c #ffdc94','hammer',.6,1); IVO=Mat('#2c2418 #a08c68 #e4d6b4 #ffffff','grain',.3,.5)
EMB=emit('#a83404','#ff8418','#ffeca0'); FRO=Mat('#0a0806 #2c2822 #645c50 #b8b0a0','fur',1.3,.2); FRL=Mat('#14100c #4c453a #8c8270 #dcd4c0','fur',1.2,.2)
SPD=Mat('#042830 #147080 #34b4c4 #b8fcff','fur',.9,.3); SPM=Mat('#0a4450 #30a4b4 #7ce8ec #ffffff','fur',.7,.3); SPL=Mat('#1c7480 #80dce4 #d0ffff #ffffff','fur',.5,.3); SPE=emit('#40e8e0','#c8fffc','#ffffff'); ZT=(emit('#0c5c68','#20b8c0','#70f4ec'),emit('#48e8e0','#b4fff8','#ffffff'),ZW)
SPI=(SPD,SPM,SPL)
def tuft_(p,l,w,b=0,M=None): p(Shape([np.vstack([spline([(-w*.5,4),(-w*.42+b*.3,-l*.5),(b,-l)]),spline([(b,-l),(w*.4+b*.5,-l*.45),(w*.5,4)])])]),M or SPM,4,shadow=.4,outline=.6)
def swolf(p,s=1,M=None,eye=None,fade=True):
    """A Frostwolf spirit seen from the front, snarling: tall ears, thick ruff, long muzzle. About 100 wide."""
    p=p.to(T(s=s)); D,Mi,L=M or SPI; e=eye or SPE; p.glow(blob((0,-60),(-50,0),(0,70),(50,0)),'#30d8e0',22,.55)
    both(p,lambda q:[tuft_(q.to(T(x,y,a)),l,21,5,m) for x,y,a,l,m in ((34,-12,72,34,D),(36,6,94,38,D),(32,24,118,42,D),(24,38,142,46,D),(12,46,164,50,D),(30,-2,84,26,Mi),(30,16,108,30,Mi),(24,32,134,32,Mi),(12,42,158,34,Mi))])
    both(p,lambda q:(q(poly((8,-34),(18,-64),(37,-88),(46,-56),(42,-22)),D,8),q(poly((20,-38),(27,-60),(36,-74),(40,-52),(36,-30)),DARK,3,shadow=0,outline=.6),[tuft_(q.to(T(x,y,a)),l,8,1,Mi) for x,y,a,l in ((22,-34,8,24),(29,-32,14,26))]))
    p(blob((0,-46),(-26,-42),(-42,-16),(-36,10),(-20,26),(0,30),(20,26),(36,10),(42,-16),(26,-42)),Mi,14); both(p,lambda q:q(poly((3,-45),(25,-41),(40,-17),(33,-20),(18,-26),(7,-16)),D,6,shadow=0,outline=0)); p(poly((0,-48),(-9,-30),(-7,-8),(0,2),(7,-8),(9,-30)),D,5,shadow=.2,outline=0)
    both(p,lambda q:(q(poly((11,8),(38,-2),(30,18),(16,26)),L,5,shadow=.2,outline=.4),q(taper([(4,-10),(16,-21),(32,-29)],[7,9,2]),D,4,shadow=.6),q(poly((9,-6),(18,-15),(33,-19),(27,-5),(15,-1)),DARK,3,shadow=0,outline=.6),q.glow(circle(21,-9,6),'#50f8f0',12,1,False),q(poly((12,-6),(20,-13),(30,-16),(24,-6)),e,2,shadow=0,outline=0)))
    p(blob((-17,28),(17,28),(13,50),(0,56),(-13,50)),DARK,4,shadow=.3); p.glow(circle(0,42,7),'#40e8e0',8,.7,False)
    for x,h in ((-8,9),(0,6),(8,9)): p(poly((x-3,50),(x+3,50),(x*.95,50-h)),IVO,1.6,shadow=.2,outline=.6)
    p(blob((-15,48),(15,48),(9,60),(0,63),(-9,60)),Mi,4)
    for x,h in ((-12,19),(-5,8),(5,8),(12,19)): p(poly((x-3.6,29),(x+3.6,29),(x*.98,29+h)),IVO,2,shadow=.3,outline=.7)
    p(blob((-11,-4),(11,-4),(17,16),(19,30),(8,34),(0,30),(-8,34),(-19,30),(-17,16)),L,9,eng=[spline([(-14,12),(-7,17)]),spline([(14,12),(7,17)]),[(0,22),(0,30)]],ewidth=1.2); p(blob((-10,8),(0,5),(10,8),(5,18),(0,21),(-5,18)),DARK,4,shadow=.3,outline=.6)
def doomh(p,s=1,l=150,rune=True):
    """The Doomhammer upright: a huge block of black metal, burning runes, leather grip. Head at the origin, about 124 wide."""
    p=p.to(T(s=s)); p(taper([(0,0),(0,l)],[15,13],smooth=False),LTH,5,eng=[[(-8,y),(8,y+7)] for y in range(40,int(l)-6,9)],ewidth=1.4); p(poly((-11,l-6),(11,l-6),(9,l+8),(0,l+20),(-9,l+8)),BLK,5); p(poly((-13,34),(13,34),(10,48),(-10,48)),BRZ,4)
    both(p,lambda q:(q(poly((20,-29),(43,-34),(43,34),(20,29)),BLK,8,eng=[[(26,-24),(38,-27)],[(26,24),(38,27)]]),q(poly((40,-39),(56,-43),(64,-34),(64,34),(56,43),(40,39)),BLK,9),q(poly((44,-43),(51,-45),(51,45),(44,43)),BRZ,3.4,shadow=.6),[q(circle(57.6,y,3.4),BLE,2) for y in (-26,0,26)]))
    p(poly((-24,-34),(-14,-43),(14,-43),(24,-34),(24,34),(14,43),(-14,43),(-24,34)),BLK,10); p(poly((-9,-42),(0,-66),(9,-42)),BLE,5); both(p,lambda q:q(taper([(20,-36),(20,36)],[5,5],smooth=False),BRZ,2.6))
    if rune:
        for L in ([(0,-28),(0,28)],[(-12,-14),(0,-27),(12,-14)],[(-12,12),(0,-2),(12,12)]): p.glow(taper(L,[5,5],smooth=False),'#ff7010',9,.8,False); p(taper(L,[4.6,4.6],smooth=False),EMB,1.6,shadow=0,outline=.6)
        both(p,lambda q:[q(taper(L,[3.4,3.4],smooth=False),EMB,1.4,shadow=0,outline=.5) for L in ([(32,-16),(32,16)],[(27,-9),(32,-16),(37,-9)],[(27,9),(32,16),(37,9)])]); both(p,lambda q:q.glow(taper([(32,-16),(32,16)],[6,6],smooth=False),'#ff7010',7,.6,False))
def fang(p,l=34,w=12,b=5): p(taper([(0,4),(b*.4,-l*.5),(b,-l)],[w,w*.75,1]),IVO,4); p(taper([(-w*.55,2),(w*.55,2)],[5,5],smooth=False),BRZ,2)
def spl(p,l,w,b): p(Shape([np.vstack([spline([(-w*.5,4),(-w*.5,-l*.45),(b,-l)]),spline([(b,-l),(w*.42,-l*.4),(w*.5,4)])])]),SPM,3,shadow=.2,outline=.5)
def p_en(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#28c8d0',28,.42)
    for i,a in enumerate(range(44,317,8)): p=c.to(T(*polar(a,R+22),a+(5,-6,2)[i%3])); tuft_(p,(34,27,38)[i%3],19,4,(FRO,FRL)[i%2])
    flow(c,arcs(R+52,R+34,16,96),20,SPI,'#38d8e0',spl,6,2,-1); flow(c,arcs(R+52,R+34,344,264),20,SPI,'#38d8e0',spl,6,3,1)
    c(band(R,R+27),BLK,11)(band(R,R+6),BRZ,3.2,shadow=.5)
    for i,a in enumerate(range(36,325,24)):
        q=c.to(T(*polar(a,R+15),a))
        if i%2: q(poly((-10,-14),(10,-14),(9,12),(-9,12)),LTH,4,eng=[[(-9,-6),(9,-2)],[(-9,3),(9,7)]],ewidth=1.4)
        else: q(taper([(0,-8),(0,8)],[4,4],smooth=False),EMB,1.4,shadow=0,outline=.6); q(taper([(-5,-2),(0,-8),(5,-2)],[3,3],smooth=False),EMB,1.2,shadow=0,outline=.5); q.glow(circle(0,0,6),'#ff7010',8,.55,False)
    both(c,lambda q:swolf(q.to(T(*polar(110,R+38),10)),.6)); both(c,lambda q:fang(q.to(T(*polar(156,R+22),160)),36,14,-5)); q=c.to(T(0,R+24)); q(poly((-19,-14),(19,-14),(23,3),(0,27),(-23,3)),BLK,6)(gem(20,24),EMB,5,shadow=.2); q.glow(gem(12,16),'#ff8020',10,.7,False)
    h=c.to(T(0,-132)); zap(h,[(50,-10),(82,-30),(104,-18)],12,4,2,'#30d8e0',ZT); zap(h,[(-50,-10),(-82,-30),(-104,-18)],12,7,2,'#30d8e0',ZT); doomh(h,.86,0) if False else doomhead(h,.86)
def doomhead(p,s=1): doomh(p.to(T(s=s)),1,24)
def c_en(p): zap(p,[(40,-8),(66,6),(90,2)],10,4,1,'#30d8e0',ZT); zap(p,[(-40,-8),(-66,6),(-90,2)],10,5,1,'#30d8e0',ZT); doomhead(p.to(T(0,-12)),.74)
def cap_en(p,side):
    q=p.to(T(-60,0,0,.94)); q.glow(blob((-60,-80),(0,-120),(60,-80),(30,100),(-30,100)),'#28c8d0',26,.4)
    flow(q,[(10,128),(-46,112),(-74,64),(-70,10),(-52,-34)],19,SPI,'#38d8e0',spl,7,3,1); flow(q,[(-10,128),(46,112),(74,64),(70,10),(52,-34)],19,SPI,'#38d8e0',spl,7,4,-1)
    zap(q,[(20,-90),(40,-122),(30,-150)],15,2,2,'#30d8e0',ZT); zap(q,[(-26,-90),(-46,-118),(-50,-146)],15,6,2,'#30d8e0',ZT); doomh(q.to(T(0,-72)),1.0,186); swolf(q.to(T(0,42)),.98)
    zap(q,[(-60,-52),(-70,-14),(-56,14)],9,5,1,'#30d8e0',ZT); zap(q,[(60,-52),(70,-14),(56,14)],9,9,1,'#30d8e0',ZT)
def w_en(s):
    s.halo('#28c8d0',26,.32); s.fog('#021a20 #0c5060 #28b0bc #c0ffff',reach=34,dens=.6,turb=1.5,cell=52,alpha=.7); s.grow(lambda p,g:spl(p,g.uniform(30,46),18,g.uniform(-12,12)),21.5,seed=14,n=6,spin=14,bottom=.75); s.grow(lambda p,g:[tuft_(p.to(T(x,0,g.uniform(-14,14))),g.uniform(14,23),11,g.uniform(-6,6),(FRO,FRL)[int(g.integers(2))]) for x in (-5,5)],14.3,seed=4,n=6,spin=9,bottom=.95); s.grow(lambda p,g:fang(p,g.uniform(30,36),12,g.uniform(4,7)),86,seed=6,n=4,spin=0,jitter=0,bottom=.9)
    s.grow(lambda p,g:zap(p.to(T(0,2,g.uniform(-30,30))),[(0,2),(g.uniform(-6,6),-20),(g.uniform(-6,6),-g.uniform(36,46))],7,int(g.integers(999)),1,'#30d8e0',ZT),129,seed=8,n=4,spin=0,jitter=.3,bottom=.8)
    s.rail(BLK,-8,16,0,8,bevel=10); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6); k=[0]
    def st(p,g):
        k[0]+=1
        if k[0]%2: p(poly((-11,-12),(11,-12),(10,9),(-10,9)),LTH,4,eng=[[(-10,-6),(10,-2)],[(-10,2),(10,6)]],ewidth=1.3,shadow=.7)
        else: p.glow(circle(0,-1,6),'#ff7010',8,.6); p(taper([(0,6),(0,-9)],[3.6,3.6],smooth=False),EMB,1.2,shadow=0,outline=.6); p(taper([(-6,-3),(0,-9),(6,-3)],[3,3],smooth=False),EMB,1,shadow=0,outline=.5)
    s.grow(st,28.7,layer='front',seed=5,n=8,spin=0,jitter=0,size=(1,1)); s.strand(ZT[0],3,5,4,7,vary=.3,outline=.5,shadow=.3); s.strand(ZT[1],1.3,5,4,7,vary=.3,outline=0,shadow=0); s.fog('#0c4450 #28a8b4 #c4ffff',reach=36,dens=.42,turb=1.6,cell=56,layer='mist',alpha=.26)
def cr_en(p): both(p,lambda q:fang(q.to(T(8,-3,34)),25,10,5)); doomhead(p.to(T(0,-4)),.26)
def em_en(p): swolf(p.to(T(0,-22)),.46)
# ---- Restoration: the Scepter of Tides
SEA=Mat('#021420 #06485c #1484948 #80f0e8'.replace('#1484948','#148494'),'smooth',.3,.9); SEL=Mat('#04283a #127c94 #3cc4cc #d8fffc','smooth',.3,.9); SEP=Mat('#0c4858 #44b8c4 #a4f0ec #ffffff','smooth',.2,.8); FOM=Mat('#5c98a8 #c4eaf0 #f4ffff #ffffff','smooth',.2,.4); PRL=Mat('#4c5870 #b4c0d4 #eef4fc #ffffff','smooth',.1,1); GLT=Mat('#1c1204 #7c5818 #cc9c3c #fff0b8','hammer',.5,1); TID=emit('#0c98a0','#50f0e4','#f0ffff'); KEL=Mat('#04140c #125038 #2c8c64 #a0ecc4','leather',.4,.5); CRL=Mat('#3c0c14 #a83c40 #ec8070 #ffdcc8','stone',.4,.5)
SEAS=(SEA,SEL,SEP)
def bwave(p,s=1,curl=1):
    """A great breaking wave: rises from the origin, curls over towards +x, foam fingers at the lip. About 100 high."""
    p=p.to(T(s=s)); p.glow(blob((-20,0),(-10,-70),(40,-100),(60,-50),(20,0)),'#20c8c8',18,.4)
    o=spline([(-8,20),(-26,-6),(-24,-46),(-2,-82),(34,-98),(66,-86),(80,-56)],n=14); i=spline([(80,-56),(64,-70),(42,-66),(24,-46),(18,-22),(20,2),(14,20)],n=14); p(Shape([np.vstack([o,i])]),SEA,13,shadow=.8)
    for a,m,w in (([(-6,16),(-18,-8),(-15,-44),(6,-74),(38,-88),(64,-78)],SEL,9),([(0,16),(-8,-10),(-4,-40),(15,-65),(40,-77),(62,-72)],SEP,5),([(5,14),(2,-10),(7,-36),(24,-56),(44,-67)],SEL,7),([(10,12),(10,-8),(14,-30),(24,-46)],SEP,4)): p(taper(a,[w*.4]+[w]*(len(a)-2)+[1]),m,2.6,shadow=0,outline=0)
    for x,y,a,l,w in ((79,-52,172,30,9),(70,-60,190,25,8),(58,-66,202,22,7),(88,-66,146,22,7),(46,-66,212,15,6)): q=p.to(T(x,y,a)); q(taper([(0,6),(4,-l*.45),(-3,-l*.8),(-9,-l)],[w*1.2,w,w*.55,1]),FOM,2.8,shadow=.35,outline=.6)
    g=np.random.default_rng(3); L=[]
    for t in np.linspace(.4,1,17): k=o[int(t*(len(o)-1))]; L+=circle(k[0]+g.uniform(-2.4,2.4),k[1]+g.uniform(-3,3),2.6+7*(t-.3)*g.uniform(.75,1.25)).polys
    p(Shape(L),FOM,4.5,shadow=.4,outline=.7)
    for x,y,r in ((94,-84,3.2),(100,-64,2.4),(62,-108,3),(28,-109,2.2),(92,-36,2.6),(80,-100,1.8)): p(circle(x,y,r),SEP,2,shadow=.3,outline=.5)
def drop(p,s=1,M=None):
    p=p.to(T(s=s)); p(Shape([np.vstack([spline([(0,-22),(-6,-8),(-12,4),(-9,14),(0,18)]),spline([(0,18),(9,14),(12,4),(6,-8),(0,-22)])])]),M or TID,6,shadow=.4); p(taper([(-6,4),(-5,10)],[1.4,3]),FOM,1,shadow=0,outline=0)
def shell_(p,s=1,m=None):
    """A scallop shell opening upwards with a pearl."""
    p=p.to(T(s=s))
    for i in (-3,3,-2,2,-1,1,0): p.to(T(0,20,i*22))(lens(54-abs(i)*2,21,0),m or PRL,6,eng=[[(0,-10),(0,-42)]],ewidth=1.2,shadow=.6)
    p(blob((-14,16),(14,16),(10,28),(-10,28)),GLT,4)
def sharas(p,s=1,l=150):
    """Sharas'dal: golden three-pronged scepter, a living drop of the sea held in the middle. Orb at the origin."""
    p=p.to(T(s=s)); p.glow(circle(0,0,34),'#40f0e8',26,.75)
    p(taper([(0,20),(0,l)],[11,9],smooth=False),GLT,4.5); l>100 and flow(p,[(0,26),(9,44),(-9,68),(9,92),(-8,116),(0,l)],10,SEAS,'#30d8d8',None,0,2); p(poly((-7,l-4),(7,l-4),(0,l+22)),GLT,4)
    both(p,lambda q:(q(taper([(0,30),(26,26),(39,4),(36,-28),(26,-58),(32,-88)],[15,16,14,12,10,1]),GLT,6,eng=[spline([(12,28),(29,18),(36,-4),(31,-34)])],ewidth=1.4),q(taper([(38,-2),(53,-12),(56,-30)],[11,8,1]),GLT,4),q(taper([(24,24),(42,30),(50,46)],[10,7,1]),GLT,4),q(circle(36,6,5),PRL,3)))
    p(poly((0,-104),(-13,-62),(-7,-30),(7,-30),(13,-62)),GLT,6,eng=[[(0,-92),(0,-40)]]); p(circle(0,0,25),GLT,5)(circle(0,0,21),TID,12,shadow=.2); p(taper([polar(a,13) for a in (200,250,300,350)],[1,5,5,1]),SEP,2,shadow=0,outline=0); p(taper([polar(a,9) for a in (30,80,130)],[1,4,1]),SEP,2,shadow=0,outline=0); p.glow(circle(0,0,15),'#b0fff8',18,.8,False); p(circle(-7,-8,3.6),FOM,2,shadow=0,outline=0); p(poly((-12,24),(12,24),(8,38),(-8,38)),GLT,4)(circle(0,31,4.4),PRL,2.6)
def sspl(p,l,w,b): p(taper([(0,3),(b*.4,-l*.5),(b*1.4,-l*.9)],[w*.9,w*.6,w*.24]),SEP,3,shadow=.3,outline=.5); p(circle(b*1.4,-l*.94,w*.22),FOM,1.6,shadow=.2,outline=.5)
def p_rs(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#20c4c4',32,.5)
    both(c,lambda q:(bwave(q.to(T(108,-14,-6,1,sx=-1)),.7) if False else None,bwave(q.to(T(100,50,18)),.9),bwave(q.to(T(74,92,40)),.68)))
    c(band(R,R+26),SEA,11); 
    for j,(m,w,r) in enumerate(((SEL,15,14),(SEP,8,16),(SEL,10,20),(SEP,5,10))): c(taper([polar(a,R+r+4.6*math.sin(math.radians(a*(9 if j%2 else 9))+j*1.9)) for a in range(4,361,6)],[w*.6]+[w]*56+[w*.6]),m,3,shadow=.35,outline=.5)
    flow(c,arcs(R+18,R+40,206,326),15,SEAS,'#30d0d0',sspl,7,2,-1); flow(c,arcs(R+18,R+40,154,34),15,SEAS,'#30d0d0',sspl,7,3,1)
    c(band(R,R+6.5),GLT,3.4,shadow=.6)
    for a in range(30,331,30): c(circle(*polar(a,R+4),4.6),PRL,3,shadow=.6)
    shell_(c.to(T(0,R+26,180)),.74); c(circle(0,R+24,13),PRL,9,shadow=.6); c.glow(circle(0,R+22,8),'#c0fff8',12,.5,False); sharas(c.to(T(0,-124)),.76,34)
def c_rs(p): both(p,lambda q:bwave(q.to(T(34,22,8)),.52)); sharas(p.to(T(0,0)),.56,34)
def cap_rs(p,side):
    q=p.to(T(-62,0,0,.92)); sharas(q.to(T(0,-52)),.94,178)
    both(q,lambda z:bwave(z.to(T(10,98,-5)),.82)); both(q,lambda z:bwave(z.to(T(4,122,6)),.6))
    flow(q,[(-74,96),(-40,122),(0,112),(40,122),(74,96)],24,SEAS,'#30d8d8',None,0,5,1,(.6,.5,.42,.3,.2)); g=np.random.default_rng(6); q(Shape(sum([circle(x+g.uniform(-3,3),125-abs(x)*.12+g.uniform(-3,3),g.uniform(4,9)).polys for x in range(-58,59,8)],[])),FOM,5,shadow=.5,outline=.7)
def w_rs(s):
    s.halo('#20c4c4',28,.4); s.fog('#02141c #06404c #148894 #a8fff4',reach=32,dens=.55,turb=1.5,cell=54,alpha=.6)
    s.grow(lambda p,g:bwave(p.to(T(-8,8,g.uniform(-6,6))),g.uniform(.34,.44)),43,seed=4,n=5,spin=0,jitter=.12,bottom=.6)
    s.rail(SEA,-7,15,0,8,bevel=9); s.strand(SEL,3.4,4.6,8,5,vary=.3,outline=.7,shadow=.5); s.strand(SEP,3.4,4.6,4,5,vary=.3,outline=.4,shadow=.2); s.strand(FOM,8,5,2.4,7,vary=.4,outline=0,shadow=.2)
    s.rail(GLT,-7.8,-3.4,0,3,layer='front',bevel=2.8); s.grow(lambda p,g:p(circle(0,1,6.4),GLT,3)(circle(0,1,4.8),PRL,3.4,shadow=0),43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#0c5460 #38c8c8 #e4ffff',reach=36,dens=.4,turb=1.5,cell=58,layer='mist',alpha=.26)
def cr_rs(p): shell_(p.to(T(0,-4)),.52); p(circle(0,2,6.4),PRL,4)
def em_rs(p): sharas(p.to(T(0,-14)),.42,60)
exec(open(os.path.join(HERE,'sha2.py'),encoding='utf-8').read())
TH={
 'SHAMAN_ELEMENTAL':(Theme('SHAMAN','ELEMENTAL','Elemental',C('#3c6cb0','#8c7448','#8cd0ff','#f0f8ff'),SKD_,SKD_,WSL,ZM,'#50a0ff',lambda t:4.2,cr_el,em_el,47),Wrap(w_el,cap_el,lambda s:None,SKD_),p_el,c_el),
 'SHAMAN_ENHANCEMENT':(Theme('SHAMAN','ENHANCEMENT','Enhancement',C('#b07434','#3c8c94','#5cf0e4','#fbf4e8'),BLK,BLK,BRZ,EMB,'#38dce0',lambda t:4.2,cr_en,em_en,47),Wrap(w_en,cap_en,lambda s:None,BLK),p_en,c_en),
 'SHAMAN_RESTORATION':(Theme('SHAMAN','RESTORATION','Restoration',C('#1c98a4','#a88438','#a0fff0','#f0fcfc'),SEA,SEA,GLT,TID,'#38dcd8',lambda t:4.2,cr_rs,em_rs,47),Wrap(w_rs,cap_rs,lambda s:None,SEA),p_rs,c_rs)}
