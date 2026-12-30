"""Concept recipes for the three Warlock specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project.
Lore: Affliction = Ulthalesh, the Deadwind Harvester, the scythe that feeds on souls; Demonology = the skull of Thal'kiel, first of the eredar
summoners, with the crown Archimonde had made for him; Destruction = the falling Infernal and the jeweled Scepter of Sargeras."""
from paladin20 import *
for k in ('AFFLICTION','DEMONOLOGY','DESTRUCTION'): STYLES['WARLOCK_'+k].update(sigils=False,add=False)
BLD_=Mat('#0c0a14 #3a3650 #8a86a8 #f0eaff','brushed',.5,1); EDGE=emit('#7a2cc8','#c884ff','#f8ecff'); BNE=Mat('#1c1610 #75684e #c4b48c #fff8dc','grain',.55,.4); BND=Mat('#0e0a08 #3e3424 #7e6e50 #d8c898','grain',.7,.35)
WOD=Mat('#060408 #1e1622 #40304a #8a7498','grain',1.2,.2); TAT=Mat('#04020a #180c26 #38205a #7a50a8','cloth',.9,.3); SOU=emit('#5c28a4','#b478f8','#f4e8ff'); VIO=emit('#6420b0','#c070ff','#ffffff'); PIR=Mat('#050408 #1a1620 #3c3448 #8c80a0','hammer',.7,.9)
OBS=Mat('#030404 #101412 #28302a #74887a','stone',.6,1); FEI=Mat('#060a06 #1c261c #405044 #a0b8a0','hammer',.7,.9); HRN=Mat('#050403 #1c1612 #40342a #94806a','grain',.9,.6); FL1=emit('#0c5410','#38b818','#90f850'); FL2=emit('#38a010','#8cf83c','#e4ffa8'); FL3=emit('#a0f850','#e8ffb0','#ffffff'); FCR=emit('#1c8c10','#7cff2e','#f4ffd8')
CGD=Mat('#1c1002 #70480c #c0882a #ffe6a0','hammer',.6,1); DSK=Mat('#24120e #8a5846 #d0a088 #fff0de','stone',.45,.5); DSD=Mat('#140806 #562e24 #986652 #e4bca4','stone',.5,.4)
ROK=Mat('#050303 #1c1412 #3e2e28 #8c6a58','stone',1.3,.35); ROL=Mat('#0a0605 #2c1f1a #584038 #a88470','stone',1.2,.35); LAV=emit('#a81c04','#ff6a10','#ffe070'); LVD=emit('#5c0c02','#d83c08','#ff9430'); FR1=emit('#74100a','#d8340c','#ff7c18'); FR2=emit('#d84c0c','#ff9820','#ffdc60'); FR3=emit('#ffb030','#ffe890','#ffffff'); SGM=emit('#6c0420','#f0244c','#ffc0c8')
FEL_=(FL1,FL2,FL3); INF_=(FR1,FR2,FR3)
def flm(p,l,w,b=0,M=FEL_):
    """A lick of fire in three tones, dark outside, white hot inside."""
    p(flame(l,w,b),M[0],4,shadow=.3,outline=.6); p.to(T(0,1))(flame(l*.76,w*.68,b*.7),M[1],3,shadow=0,outline=0); p.to(T(0,1))(flame(l*.48,w*.4,b*.4),M[2],2,shadow=0,outline=0)
def dteeth(p,y,n,w,h,m,up=1):
    for i in range(n):
        x=(i-(n-1)/2)*w; k=1-.10*abs(i-(n-1)/2); p(blob((x-w*.44,y),(x+w*.44,y),(x+w*.36,y+h*k*up),(x-w*.36,y+h*k*up)),m,2.2,shadow=.3,outline=.8)
def bigskull(p,s=1,m=None,d=None,eye=None,col='#c070ff',jaw=True,brow=0,fire=None):
    """A carved skull seen from the front, about 92 wide, crown at -56, chin at +56. brow>0 makes it angrier."""
    p=p.to(T(s=s)); m=m or BNE; d=d or BND
    if jaw: p(blob((-27,18),(-25,38),(-15,54),(0,58),(15,54),(25,38),(27,18),(14,34),(-14,34)),d,7,eng=[[(-14,49),(-10,42)],[(14,49),(10,42)]],ewidth=1.2); p(blob((-15,20),(15,20),(13,38),(-13,38)),DARK,2,shadow=0); dteeth(p,43,6,4.6,-9,m)
    p(blob((0,-57),(-27,-52),(-43,-30),(-44,-8),(-37,6),(-39,17),(-28,26),(-19,27),(-16,33),(0,34),(16,33),(19,27),(28,26),(39,17),(37,6),(44,-8),(43,-30),(27,-52)),m,15,eng=[spline([(-6,-54),(-11,-43),(-5,-36),(-9,-27)]),spline([(24,-48),(19,-38),(25,-30)]),spline([(-35,9),(-28,15),(-21,17)]),spline([(35,9),(28,15),(21,17)])],ewidth=1.5)
    both(p,lambda q:(q(blob((5,-4+brow*.4),(15,-14-brow*.2),(29,-17-brow),(35,-7),(29,6),(14,8)),DARK,4,shadow=0,outline=.8),q(taper([(3,-8+brow),(16,-18),(31,-23-brow),(40,-15)],[6,8,7,2]),m,4,shadow=.6,outline=.7),q.glow(circle(20,-4,8),col,12,.95,False),q(blob((13,-3),(20,-9),(27,-7),(22,1)),eye or VIO,3,shadow=0,outline=0)))
    if fire: both(p,lambda q:flm(q.to(T(24,-6,38)),36,12,6,fire))
    p(blob((0,3),(-6.5,15),(-3,19),(0,16),(3,19),(6.5,15)),DARK,2,shadow=0,outline=.6); dteeth(p,27,8,4.8,10,m)
def wraith(p,s=1,sway=1,arms=True):
    """A stolen soul: a screaming face with a long trailing body, going up."""
    p=p.to(T(s=s,sx=sway)); c=[(0,0),(-3,22),(9,44),(4,68),(-12,88),(-6,108)]; p.glow(taper(c,[24,20,15,10,6,1]),'#a050f0',13,.5); p(taper(c,[27,24,17,11,6,1]),SOW,6,shadow=.3,outline=.7,eng=[spline([(-5,20),(2,44),(-2,66)]),spline([(6,18),(14,44),(8,66)])],ewidth=1)
    for x,b_,l in ((-13,-9,40),(13,9,40),(-6,-5,52),(6,6,50),(0,2,60)): p.to(T(x,-14,x*1.3))(taper([(0,4),(b_*.3,-l*.4),(b_,-l*.75),(b_*.4,-l)],[13,10,5,.8]),SOW,3,shadow=.2,outline=.5)
    if arms: both(p,lambda q:(q(taper([(9,22),(25,26),(34,12),(33,-2)],[9,7,5,3.4]),SOW,3,shadow=.3,outline=.6),[q.to(T(33,-1,a_))(taper([(0,2),(1,-8),(0,-15)],[3.4,2.6,.6]),SOW,1.4,shadow=.2,outline=.5) for a_ in (-26,4,32)]))
    bigskull(p.to(T(0,-4,0,.4)),1,SOW,SOD,VIO,'#c070ff',True,3)
SOD=Mat('#240c44 #5c2ca4 #9c6ce0 #ecd8ff','cloth',.35,.5)
SOW=Mat('#3a1668 #8a4ce0 #cfa4ff #ffffff','cloth',.35,.5)
# ---- Affliction: Ulthalesh
def sblade(p,l=170,h=66,m=None):
    """The blade of the harvester: from the origin it sweeps out to +x and down to a long hooked point; its inner edge burns with souls."""
    o=spline([(-8,-20),(l*.24,-h*.52),(l*.58,-h*.5),(l*.86,-h*.08),(l,h*.62)],n=14); i=spline([(l,h*.62),(l*.78,h*.2),(l*.52,-h*.02),(l*.26,h*.04),(-4,14)],n=14); p.glow(taper([tuple(v) for v in i[::4]],[3,8,10,8,4]),'#a040ff',15,.7)
    p(Shape([np.vstack([o,i])]),m or BLD_,11,eng=[spline([(l*.1,-h*.22),(l*.4,-h*.34),(l*.68,-h*.22),(l*.86,h*.1)])],ewidth=1.8)
    for f,a in ((.2,-14),(.4,-2),(.6,16)): k=o[int(f*(len(o)-1))]; p.to(T(k[0],k[1]+3,a))(poly((-10,3),(-3,-15),(3,-20),(9,3)),m or BLD_,5,shadow=.5)
    p(taper([tuple(v) for v in i[::3]],[1,4.4,6,6,5.4,4.4,2]),EDGE,2,shadow=0,outline=.4)
def harvester(p,s=1,l=210,bl=128,h=58):
    """The whole scythe: head at the origin, crooked shaft down."""
    p=p.to(T(s=s)); p(taper([(2,-34),(-3,20),(5,l*.4),(-3,l*.72),(3,l)],[9,14,12,12,9]),WOD,6,eng=[spline([(-1,30),(5,l*.4),(-3,l*.7)])],ewidth=1.4)
    for y in (l*.3,l*.62): p(blob((-9,y-6),(10,y-6),(10,y+6),(-9,y+6)),PIR,4); p.to(T(1,y))(gem(8,9),VIO,2,shadow=0)
    p(poly((-5,l-4),(3,l+34),(10,l-4)),BLD_,5); sblade(p.to(T(4,-18)),bl,h); p.to(T(-6,-20))(taper([(0,2),(-20,-4),(-34,-18),(-38,-34)],[18,14,8,1]),BLD_,6)
def rag(p,l,w,b=0,m=None):
    """A strip of rotten cloak."""
    p(Shape([np.vstack([spline([(-w*.5,0),(-w*.56,l*.4),(-w*.4+b,l*.86)]),[(-w*.22+b,l*.66),(b*1.2,l),(w*.16+b,l*.7),(w*.34+b,l*.84)],spline([(w*.34+b,l*.84),(w*.5+b*.4,l*.4),(w*.5,0)])])]),m or TAT,5,eng=[spline([(-w*.15,3),(-w*.18,l*.35),(b-w*.1,l*.62)]),spline([(w*.2,3),(w*.18,l*.35),(b+w*.12,l*.56)])],ewidth=1.4,shadow=.7)
def hood2(p,s=1):
    """The reaper: a skull deep in a torn hood."""
    p=p.to(T(s=s)); both(p,lambda q:[rag(q.to(T(x,24,a)),l,26,4) for x,a,l in ((42,-22,48),(28,-10,56))]); p(blob((0,-88),(-34,-72),(-56,-34),(-58,8),(-44,44),(-20,34),(20,34),(44,44),(58,8),(56,-34),(34,-72)),TAT,14,eng=[spline([(-50,12),(-48,-32),(-24,-68)]),spline([(50,12),(48,-32),(24,-68)]),spline([(0,-84),(-4,-70),(2,-62)])],ewidth=1.8); p(blob((0,-64),(-28,-50),(-42,-18),(-38,30),(38,30),(42,-18),(28,-50)),DARK,5,shadow=0,outline=.8); bigskull(p.to(T(0,0,0,.82)),1,brow=4)
def p_af(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#8a3cd8',30,.5); both(c,lambda q:[rag(q.to(T(*polar(a,R+16),(a-180)*.55)),l,30,5) for a,l in ((112,46),(132,62),(150,60),(166,50))])
    wraith(c.to(T(136,62,14)),.62,-1,False); wraith(c.to(T(-140,48,-12)),.66,1,False)
    c(band(R,R+30),WOD,12,eng=[spline([polar(a+o,R+6+o*.5) for o in range(0,34,6)]) for a in range(0,360,40)],ewidth=1.6)(band(R,R+6),PIR,3,shadow=.5); c(taper([polar(a,R+18+5*math.sin(a*.12)) for a in range(20,341,8)],[4,8,8,4]),WOD,4,shadow=.6)
    for a in range(36,360,36):
        if a not in (180,): c.to(T(*polar(a,R+22),a+14))(taper([(0,8),(2,-8),(8,-22)],[11,8,1]),BNE,3.6)
    sblade(c.to(T(-20,-118,4)),178,74); q=c.to(T(-20,-118)); q(taper([(-4,0),(-34,-4),(-58,12),(-70,40)],[24,20,12,1]),BLD_,7); hood2(c.to(T(-6,-136)),.62)
    q=c.to(T(0,122)); q(gem(38,46),PIR,6)(gem(25,32),VIO,7,shadow=.2); q.glow(gem(14,20),'#d090ff',10,.6,False)
def c_af(p): sblade(p.to(T(8,-14,6)),86,40); sblade(p.to(T(-8,-14,-6,1,sx=-1)),86,40); hood2(p.to(T(0,-6)),.56)
def cap_af(p,side): q=p.to(T(-40,-40,0,.92,sx=-1)); wraith(q.to(T(52,46,-8)),.92,1); wraith(q.to(T(98,66,14)),.6,-1,False); wraith(q.to(T(-22,96,-12)),.55,1,False); harvester(q.to(T(0,-30)),1,192,132,66); bigskull(q.to(T(2,-40)),.5,brow=4)
def wisp2(p,g):
    a=g.uniform(-22,22); l=g.uniform(30,46); p=p.to(T(0,3,a)); p.glow(taper([(0,0),(3,-l*.5),(-3,-l)],[10,7,2]),'#9c48f0',9,.4); p(taper([(0,3),(5,-l*.4),(-4,-l*.75),(2,-l)],[11,8,4,1]),SOW,3,shadow=.2,outline=.5)
def w_af(s):
    s.halo('#8038cc',28,.4); s.fog('#06030c #1c0c30 #4c2680 #b880f8',reach=32,dens=.62,turb=1.4,cell=54,alpha=.75); s.grow(wisp2,43,seed=4,n=4,spin=8,bottom=.7)
    s.grow(lambda p,g:p.to(T(0,3,g.uniform(-16,16)))(taper([(0,5),(3,-10),(10,-24)],[12,9,1]),BNE,4),34.5,seed=7,n=4,spin=6,bottom=.9); s.grow(lambda p,g:rag(p.to(T(0,-2,180)),g.uniform(26,40),20,g.uniform(-4,4)),57.3,seed=8,n=4,spin=0,jitter=.2,top=0,bottom=1,side=0,corner=False)
    s.rail(WOD,-7,16,0,8,bevel=10); s.strand(WOD,4.4,8,4.4,5,vary=.2,outline=.8,shadow=.6); s.strand(PIR,5,3.6,2.4,7,vary=.1,outline=.6,shadow=.4)
    s.grow(lambda p,g:p(gem(12,14),PIR,3)(gem(7,8.6),VIO,2,shadow=0),86,layer='front',seed=9,n=5,spin=0,jitter=0,size=(1,1)); s.fog('#441a78 #9c50e8 #ecd4ff',reach=34,dens=.42,turb=1.5,cell=58,layer='mist',alpha=.26)
def cr_af(p): both(p,lambda q:q(taper([(2,2),(16,-2),(27,-12),(29,-26)],[12,10,6,1]),BLD_,4)); bigskull(p.to(T(0,-6)),.27,brow=3)
def em_af(p): hood2(p.to(T(0,-24)),.5)
# ---- Demonology: the skull of Thal'kiel
def horn2(p,pts,w,m=None):
    """A ridged demon horn along a curve."""
    c=spline(pts,n=16); n=len(c); W=lambda t:w*(1-t)**.75+1; p(taper([tuple(v) for v in c],[W(t) for t in np.linspace(0,1,n)],smooth=False),m or HRN,w*.4,shadow=.75); N=np.gradient(c,axis=0); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]
    for i in range(4,int(n*.8),4): w1=W(i/n)*.5; p(taper([tuple(c[i]-N[i]*w1),tuple(c[i]+N[i]*w1*.1+(c[min(i+1,n-1)]-c[i])*.7),tuple(c[i]+N[i]*w1)],[1.2,2.4,1.2]),OBS,1,shadow=.2,outline=.3)
def thalkiel(p,s=1,horns=True,tend=True):
    """Thal'kiel: an eredar skull with great horns, bony chin tendrils, the crown of Archimonde and fel fire in the eyes."""
    p=p.to(T(s=s)); p.glow(blob((0,-60),(-50,-20),(0,60),(50,-20)),'#58e018',22,.55)
    if horns: both(p,lambda q:horn2(q,[(30,-34),(62,-44),(90,-70),(92,-108),(70,-130)],31))
    if tend: both(p,lambda q:[horn2(q,L,w,DSK) for L,w in (([(32,16),(50,30),(58,54),(50,78)],15),([(20,40),(30,60),(29,84),(18,100)],14))])
    bigskull(p,1,DSK,DSD,FCR,'#70ff28',True,7,FEL_)
    p(taper([(-42,-30),(-24,-41),(0,-45),(24,-41),(42,-30)],[13,14,16,14,13]),CGD,6,eng=[spline([(-38,-34),(-20,-44),(0,-48),(20,-44),(38,-34)])],ewidth=1.4)
    for x,y,a,l in ((-34,-37,-24,24),(-18,-45,-11,32),(18,-45,11,32),(34,-37,24,24)): p.to(T(x,y,a))(Shape([np.array([(-6,5),(-7,-l*.3),(0,-l*1.15),(7,-l*.3),(6,5)])]),CGD,4.5,shadow=.6)
    p(Shape([np.array([(-9,-38),(-11,-58),(0,-98),(11,-58),(9,-38)])]),CGD,6); q=p.to(T(0,-52)); q(gem(20,26),CGD,4)(gem(12,17),FCR,4,shadow=0); q.glow(gem(8,12),'#80ff40',8,.6,False)
    for x,y in ((-29,-39),(29,-39)): p(circle(x,y,4),CGD,2)(circle(x,y,2.5),FCR,1.4,shadow=0)
def frn(p,i,s=1,w=2.2):
    p=p.to(T(s=s))
    for L in RUN[i%4]: p(taper(L,[w,w],smooth=False),FCR,1,shadow=0,outline=.4)
    p.glow(circle(0,0,5),'#68f020',6,.45,False)
def ispike(p,l=30,w=15): p(Shape([np.vstack([spline([(-w*.5,5),(-w*.34,-l*.35),(0,-l)]),spline([(0,-l),(w*.34,-l*.35),(w*.5,5)])])]),FEI,5,eng=[[(0,0),(0,-l*.7)]],ewidth=1.2,shadow=.7)
def p_de(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#48d814',30,.5)
    for i,a in enumerate(range(60,301,20)): flm(c.to(T(*polar(a,R+26),a*1 if a<180 else a)),(44,58,38)[i%3],24,(6,-6)[i%2])
    c(band(R,R+38),OBS,12)(band(R,R+6.5),CGD,3.4,shadow=.5)(band(R+31,R+38),FEI,3.6,shadow=.4)(band(R+9,R+28),DARK,3,shadow=.3,outline=.6)
    for i in range(18):
        if i not in (0,9): a=i*20; frn(c.to(T(*polar(a,R+18.5),a)),i,1.1,2.5)
    for a in (75,105,135,225,255,285): ispike(c.to(T(*polar(a,R+34),a)),34,20)
    chain(cv,[(-96,98),(-54,146),(0,156),(54,146),(96,98)],FEI,9); q=c.to(T(0,132)); q(circle(0,0,24),FEI,6)(circle(0,0,17),FCR,9,shadow=.2); q.glow(circle(0,0,11),'#90ff50',12,.7,False); both(q,lambda z:z(taper([(20,10),(18,-6),(6,-16)],[8,7,1]),CGD,3)); q(taper([(-14,20),(0,28),(14,20)],[4,8,4]),CGD,3)
    thalkiel(c.to(T(0,-132)),.76,True,False)
def c_de(p): thalkiel(p.to(T(0,-4)),.55)
def cap_de(p,side):
    q=p.to(T(-64,6,0,.92))
    for a,l,b in ((-46,96,-8),(-20,124,6),(6,136,-6),(30,120,8),(54,94,6)): flm(q.to(T(a*.5,-6,a*.7)),l,40,b)
    thalkiel(q.to(T(0,2)),1.0); chain(q.cv if hasattr(q,'cv') else q.c,[(0,0)],FEI,1) if False else None
def w_de(s):
    s.halo('#48d814',28,.4); s.grow(lambda p,g:flm(p,g.uniform(30,50),g.uniform(17,23),g.uniform(-7,7)),28.7,seed=4,n=4,spin=9,bottom=.6); s.grow(lambda p,g:ispike(p.to(T(0,2)),g.uniform(26,32),17),57.3,seed=6,n=4,spin=0,jitter=0,bottom=.95)
    s.rail(OBS,-8,18,0,8,bevel=9); s.rail(CGD,-7.4,-3.6,0,3,layer='front',bevel=2.4); s.rail(FEI,8,11.6,0,3,layer='front',bevel=2.4); s.rail(DARK,-2.6,7.4,0,4,layer='front',bevel=1.5); k=[0]
    def ru(p,g): k[0]+=1; frn(p.to(T(0,-1)),k[0],.78,2.7)
    s.grow(ru,28.7,layer='front',seed=9,n=8,spin=0,jitter=0,size=(1,1)); s.fog('#0c4408 #48c818 #d8ff90',reach=32,dens=.4,turb=1.4,cell=58,layer='mist',alpha=.22)
def cr_de(p): both(p,lambda q:horn2(q,[(5,-3),(17,-6),(26,-17),(22,-31)],11)); p(circle(0,-3,10),CGD,4)(circle(0,-3,6),FCR,3.4,shadow=0)
def em_de(p): thalkiel(p.to(T(0,-20)),.42,True,False)
# ---- Destruction: the Infernal
def slabs(p,L,b=8):
    for i,q in enumerate(L): p(poly(*q),(ROK,ROL)[i%2],b,shadow=.5,outline=1)
def infernal(p,s=1,fire=True,sh=True):
    """The Infernal: slabs of black rock over a burning heart. About 120 wide."""
    p=p.to(T(s=s))
    if fire:
        p.glow(blob((0,-90),(-56,-30),(0,50),(56,-30)),'#ff5a10',26,.65)
        for a,l,w,b in ((-54,62,34,-8),(54,62,34,8),(-34,86,38,-6),(34,86,38,6),(-13,106,40,5),(13,100,38,-5),(0,84,34,2)): flm(p.to(T(a*.62,-26,a*.62)),l,w,b,INF_)
    if sh: both(p,lambda q:(q(poly((36,26),(58,4),(84,8),(94,36),(78,58),(56,66),(44,54)),LAV,4),slabs(q,[[(38,24),(57,5),(66,20),(54,38),(42,40)],[(61,3),(84,7),(88,20),(70,18)],[(70,24),(93,24),(94,42),(80,66),(60,38)],[(44,44),(56,41),(67,58),(56,74),(46,60)]]),q(poly((62,6),(72,-24),(80,8)),ROL,5)))
    p(poly((-44,-40),(-20,-62),(20,-62),(44,-40),(50,0),(38,34),(20,54),(-20,54),(-38,34),(-50,0)),LAV,6)
    p(poly((-17,-66),(0,-74),(17,-66),(12,-34),(0,-22),(-12,-34)),ROL,9,eng=[spline([(-4,-62),(2,-48),(-3,-36)])],ewidth=1.6)
    def half(q):
        slabs(q,[[(20,-66),(44,-47),(50,-22),(33,-25),(14,-34)],[(3,-19),(14,-30),(34,-21),(51,-18),(52,-8),(38,-9),(10,-5)],[(53,-3),(48,20),(34,14),(39,-1)],[(6,2),(12,-1),(17,8),(30,12),(33,22),(18,20),(7,14)],[(47,24),(38,40),(22,30),(35,25)]]); q(poly((41,-46),(66,-60),(74,-92),(84,-56),(54,-26)),ROK,8)
        q.glow(poly((13,-3),(36,-7),(33,5),(20,5)),'#ffb040',10,.9,False); q(poly((13,-2),(37,-7),(33,5),(20,5)),FR3,3,shadow=0,outline=0)
    both(p,half); slabs(p,[[(-20,32),(-9,38),(9,38),(20,32),(34,42),(23,60),(9,65),(0,76),(-9,65),(-23,60),(-34,42)]],10); p.glow(poly((-20,22),(20,22),(14,34),(-14,34)),'#ff9020',9,.8,False)
    for x in (-15,-7.6,0,7.6,15): p(poly((x-3.6,19),(x+3.6,19),(x,29)),ROL,2,shadow=.3,outline=.7)
    for x in (-11.4,-3.8,3.8,11.4): p(poly((x-3.6,40),(x+3.6,40),(x,30)),ROL,2,shadow=.3,outline=.7)
def boulder(p,r,seed=1,core=True):
    """A lump of burning rock."""
    g=np.random.default_rng(seed); n=8; A=g.uniform(-13,13,n)+np.arange(n)*360/n; P=[polar(a,r*k) for a,k in zip(A,g.uniform(.82,1.12,n))]; p(poly(*P),ROL,r*.45,shadow=.8); t=g.uniform(0,360)
    if core:
        for d,l in ((0,1.0),(150,.75),(255,.6)): e=polar(t+d,r*l*.86); m=polar(t+d+22,r*l*.45); p(taper([(0,0),m,e],[r*.17,r*.12,r*.03],smooth=False),LAV,1,shadow=0,outline=.5)
        p.glow(circle(0,0,r*.3),'#ff7010',r*.4,.4,False)
def p_ds(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,134),'#ff5010',34,.6)
    for i,a in enumerate(range(50,311,16)): flm(c.to(T(*polar(a,R+24),a)),(48,68,56,42)[i%4],30,(8,-7,5)[i%3],INF_)
    c(band(R,R+32),LAV,7); g=np.random.default_rng(5); a=0
    while a<356:
        w=min(g.uniform(15,24),360-a); r0,r1=R+g.uniform(-1,2),R+g.uniform(29,42); m=g.uniform(-3,3); c(poly(polar(a+1.2,r0),polar(a+w-1.2,r0),polar(a+w-1.4,r1-3),polar(a+w*.5+m,r1+3),polar(a+1.2,r1-4)),(ROK,ROL)[int(g.integers(2))],9,eng=[[polar(a+w*.5,r0+7),polar(a+w*.5+m,r1-9)]],ewidth=1.4,shadow=.6); a+=w
    for x,y,r,sd in ((112,84,21,3),(-112,84,22,4),(78,118,17,6),(-80,118,18,8)): boulder(c.to(T(x,y)),r,sd)
    q=c.to(T(0,128)); both(q,lambda z:z(taper([(6,24),(27,16),(30,-8),(17,-26)],[9,10,8,1]),CGD,4)); q(circle(0,0,21),CGD,5)(circle(0,0,16),SGM,9,shadow=.2)(blob((0,-13),(-4,0),(0,13),(4,0)),DARK,1.4,shadow=0,outline=0); q.glow(circle(0,-3,8),'#ff5070',11,.5,False)
    infernal(c.to(T(0,-124)),.72)
def c_ds(p): infernal(p.to(T(0,2)),.6)
def cap_ds(p,side):
    q=p.to(T(-62,40,0,.9)); q.glow(taper([(0,20),(12,-60),(30,-150)],[110,90,30]),'#ff5010',26,.5)
    for x,a,l,w,b in ((-40,-18,112,44,-12),(40,20,120,46,14),(-22,-8,150,50,20),(20,8,142,48,-18),(-2,0,168,54,16),(30,14,92,36,-8),(-32,-12,84,34,8)): flm(q.to(T(x,-8,a)),l,w,b,INF_)
    for x,y,r,sd in ((58,-96,9,3),(-54,-92,7,5),(28,-138,6,7)): boulder(q.to(T(x,y)),r,sd)
    for x,l in ((-44,26),(-22,34),(22,30),(46,38)): q.to(T(x,62,180)).glow(taper([(0,0),(0,l)],[6,2]),'#ff7010',8,.5); q(taper([(x,50),(x+1,58+l*.5),(x,58+l)],[7,4,6]),LAV,2.4,shadow=.3,outline=.7)
    infernal(q.to(T(0,6)),.98,False)
    for x,y,r_,sd in ((-62,82,7,21),): boulder(q.to(T(x,y)),r_,sd)
def w_ds(s):
    s.halo('#ff5010',30,.44); s.fog('#140302 #54100a #b8300c #ff9430',reach=34,dens=.62,turb=1.4,cell=52,alpha=.72); s.grow(lambda p,g:flm(p,g.uniform(36,62),g.uniform(21,30),g.uniform(-10,10),INF_),24.6,seed=4,n=4,spin=11,bottom=.6)
    s.rail(LAV,-7,14,0,6,bevel=6); s.grow(lambda p,g:p.to(T(0,-1,g.uniform(-5,5)))(poly((-12,10),(-13,-6),(-4,-12-g.uniform(0,5)),(7,-10),(12.5,-4),(12,10)),(ROK,ROL)[int(g.integers(2))],7,eng=[[(-2,-7),(1,4)]],ewidth=1.3,shadow=.6),28.7,layer='front',seed=5,n=7,spin=0,jitter=0,size=(.98,1.02),bottom=1)
    s.grow(lambda p,g:boulder(p.to(T(0,2)),g.uniform(14,17),int(g.integers(99))),129,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1)); s.fog('#a42408 #ff7c20 #ffe0a0',reach=36,dens=.44,turb=1.5,cell=58,layer='mist',alpha=.26)
def cr_ds(p): [flm(p.to(T(a*.12,-4,a)),l,17,0,INF_) for a,l in ((-40,34),(40,34),(0,42))]; boulder(p.to(T(0,-3)),13,4)
def em_ds(p): infernal(p.to(T(0,-20)),.44,True,False)
exec(open(os.path.join(HERE,'dem2.py'),encoding='utf-8').read())
TH={
 'WARLOCK_AFFLICTION':(Theme('WARLOCK','AFFLICTION','Affliction',C('#6a3ca0','#7c6c50','#cf96ff','#f6f0fc'),WOD,WOD,PIR,VIO,'#a050f0',lambda t:4.2,cr_af,em_af,47),Wrap(w_af,cap_af,lambda s:None,WOD),p_af,c_af),
 'WARLOCK_DEMONOLOGY':(Theme('WARLOCK','DEMONOLOGY','Demonology',C('#3c8c24','#94702c','#9cff5c','#f4fcec'),OBS,OBS,CGD,FCR,'#60e020',lambda t:4.2,cr_de,em_de,47),Wrap(w_de,cap_de,lambda s:None,OBS),p_de,c_de),
 'WARLOCK_DESTRUCTION':(Theme('WARLOCK','DESTRUCTION','Destruction',C('#b03c14','#7c4c34','#ff9448','#fff2e8'),ROK,ROK,ROL,FR2,'#ff6418',lambda t:4.2,cr_ds,em_ds,47),Wrap(w_ds,cap_ds,lambda s:None,ROK),p_ds,c_ds)}
