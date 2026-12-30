# Second round for Demonology and Destruction. Runs inside warlock20.py.
SKN=Mat('#140205 #5a0c14 #a42a28 #f49478','leather',.45,.55); SKD=Mat('#0a0103 #34060c #6c161a #d07460','leather',.5,.45); MEM=Mat('#020603 #0c1c10 #20402a #78c080','leather',.8,.45); BNW=Mat('#030504 #141a16 #34423a #a0b8a8','leather',.5,.7); FNG=Mat('#4c4030 #b8a888 #f4ead0 #ffffff','smooth',.2,.6); HOR=Mat('#050406 #1a161c #443c44 #a89ca0','grain',.6,.7)
def dwing(p,l=120,m=None):
    """A demon's bat wing: four long fingers, scalloped skin. Opens to +x, root at the origin."""
    k=l/120; P=lambda *a:[(x*k,y*k) for x,y in a]; w=(34,-74); tips=[(112,-98),(134,-34),(118,24),(74,60)]; root=(0,16)
    E=[np.array([w])]+[]; pts=[w,tips[0]]
    for a,b in zip(tips,tips[1:]+[root]):
        mid=((a[0]+b[0])/2,(a[1]+b[1])/2); c=(mid[0]+(w[0]-mid[0])*.26,mid[1]+(w[1]-mid[1])*.26); E.append(spline([a,((a[0]+c[0])/2+(w[0]-a[0])*.04,(a[1]+c[1])/2+(w[1]-a[1])*.04),c,((b[0]+c[0])/2+(w[0]-b[0])*.04,(b[1]+c[1])/2+(w[1]-b[1])*.04),b]))
    edge=np.vstack([[w]]+E[1:]+[[root]])*k; p.glow(poly(*[tuple(v) for v in edge]),'#50e020',16,.35)
    p(Shape([edge]),m or MEM,7,eng=[spline(P((44+i*16,-62+i*15),(66+i*13,-50+i*20),(88+i*6,-52+i*28))) for i in range(3)]+[spline(P((36,-44),(48,-16),(52,14))),spline(P((26,-36),(30,-8),(26,18)))],ewidth=1.1,shadow=.75)
    for a,b,c_ in (((46,-58),(74,-48),(98,-58)),((46,-52),(78,-22),(104,2)),((42,-48),(62,-8),(80,28))): p(taper(P(a,b,c_),[2.6,2.2,.6]),FCR,1,shadow=0,outline=0); p.glow(taper(P(a,b,c_),[3,3,1]),'#58f020',6,.5,False)
    for i,t in enumerate(tips): b=(w[0]+(t[0]-w[0])*.5+(6,4,-2,-6)[i],w[1]+(t[1]-w[1])*.5-(10,8,4,0)[i]); p(taper(P(w,b,t),[8*k,6*k,1.4]),BNW,3.4,shadow=.6)
    p(taper(P(root,(8,-26),w),[15*k,12*k,10*k]),BNW,5); p(taper(P((30,-70),(34,-88),(48,-102)),[9*k,7*k,1]),FNG,3)
def dlord(p,s=1,horns=True):
    """Thal'kiel in the flesh: the red demon lord, crested brow, fel eyes, snarling fangs, horned beard. About 90 wide, 120 high."""
    p=p.to(T(s=s))
    if horns: both(p,lambda q:(horn2(q,[(26,-40),(58,-52),(82,-84),(76,-120),(56,-138)],32,HOR),horn2(q,[(34,-22),(56,-24),(70,-40),(70,-58)],17,HOR)))
    both(p,lambda q:[horn2(q,L,w_,HOR) for L,w_ in (([(36,8),(52,14),(62,6),(66,-10)],14),([(31,26),(46,36),(57,32),(63,20)],13))])
    for x,a,l in ((-17,14,34),(17,-14,34),(0,0,50)): p.to(T(x,44,180+a*1.2))(taper([(0,0),(-x*.06,-l*.5),(x*.2,-l)],[13,10,1]),HOR,4.5)
    p(poly((0,-58),(-22,-56),(-40,-36),(-45,-12),(-40,4),(-41,20),(-31,42),(-15,57),(0,60),(15,57),(31,42),(41,20),(40,4),(45,-12),(40,-36),(22,-56)),SKN,17,eng=[spline([(-38,22),(-31,26),(-27,38)]),spline([(38,22),(31,26),(27,38)]),spline([(-34,-32),(-26,-36),(-20,-32)]),spline([(34,-32),(26,-36),(20,-32)])],ewidth=1.6)
    for i,(y,w) in enumerate(((-24,15),(-37,19),(-50,20))): p(poly((-w,y-5),(-w*.8,y-13),(0,y-7-i),(w*.8,y-13),(w,y-5),(0,y+9)),HOR,5,shadow=.6)
    both(p,lambda q:(q(taper([(41,0),(29,12),(13,13)],[5,11,3]),SKN,5,shadow=.6,outline=.7),q(blob((4,-2),(14,-12),(32,-22),(39,-13),(31,1),(14,6)),DARK,3,shadow=0,outline=.9)))
    both(p,lambda q:(flm(q.to(T(29,-12,40)),50,17,9),flm(q.to(T(21,-9,24)),32,12,6),q.glow(circle(21,-8,9),'#60f020',14,1,False),q(blob((9,-3),(20,-11),(32,-15),(27,-3),(16,2)),FCR,3,shadow=0,outline=0),q.glow(circle(22,-7,4),'#e8ffb0',5,.9,False),q(taper([(0,-7),(15,-18),(33,-30),(46,-27)],[11,15,12,2]),SKD,7,shadow=.8)))
    p(poly((0,-8),(-6,6),(-9,14),(0,17),(9,14),(6,6)),SKN,5,shadow=.4,outline=.7); both(p,lambda q:q(taper([(3,13),(7,11)],[3,1.4]),DARK,1,shadow=0,outline=0))
    p(poly((0,24),(-16,20),(-32,25),(-24,42),(0,49),(24,42),(32,25),(16,20)),DARK,3,shadow=0,outline=1.1); p.glow(blob((0,33),(-18,31),(0,44),(18,31)),'#50e020',9,.9,False)
    for x,h in ((-26,9),(-18,21),(-10,9),(-3.4,8),(3.4,8),(10,9),(18,21),(26,9)): p(poly((x-4,22.6),(x+4,22.6),(x*1.02,24+h)),FNG,2.4,shadow=.3,outline=.8)
    for x,h in ((-22,17),(-11,10),(-4,7),(4,7),(11,10),(22,17)): p(poly((x-3.6,47-abs(x)*.22),(x+3.6,47-abs(x)*.22),(x,46-h-abs(x)*.1)),FNG,2.2,shadow=.3,outline=.8)
def stream(p,pts,w=16,M=FEL_,licks=7,seed=1,side=1):
    '''A stream of fel fire along a curve: dark green outside, bright inside, with flames licking off one side.'''
    c=spline(pts,n=18); n=len(c); g=np.random.default_rng(seed); W=lambda t:max(math.sin(math.pi*min(t*1.05+.04,1))**.7,.04); N=np.gradient(c,axis=0); A=np.degrees(np.arctan2(N[:,0],-N[:,1])); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]*side
    p.glow(taper([tuple(v) for v in c[::3]],[w*.5,w,w,w*.4]),'#48e018',w*1.1,.5)
    for k in range(licks): i=int((.1+.84*k/max(licks-1,1))*(n-1)); o=c[i]+N[i]*w*.2; flm(p.to(T(o[0],o[1],A[i]+side*g.uniform(16,40))),w*g.uniform(1.6,3)*W(i/n),w*g.uniform(.6,.9),side*g.uniform(3,9),M)
    L=len(spline(pts,n=18)); turns=max(1.5,np.hypot(*np.diff(c,axis=0).T).sum()/(w*4.6))
    for h,(ph,q,m) in enumerate(((0,.5,M[0]),(2.1,.42,M[1]),(4.2,.34,M[0]),(3.1,.26,M[1]),(1.0,.2,M[2]))):
        d=[tuple(c[i]+N[i]*w*.46*math.sin(turns*2*math.pi*i/n+ph)*W(i/n)) for i in range(n)]; p(taper(d,[w*q*(W(t)*.85+.05) for t in np.linspace(0,1,n)],smooth=False),m,2.2,shadow=.35 if h<3 else 0,outline=.6 if h<3 else 0)
def arcs(r0,r1,a0,a1,n=8): return [polar(a0+(a1-a0)*t,r0+(r1-r0)*t) for t in np.linspace(0,1,n)]
def circ(p,r,n=14):
    """The summoning circle: two burning rings, a star and runes."""
    p.glow(band(r-4,r+4),'#58f018',16,.75); p(circle(0,0,r),Mat('#020402 #081208 #122412 #3c6a3c','stone',.5,.3),3,shadow=.4); p(taper([polar(a,r*.72) for a in (0,144,288,72,216,0)],[3.4,3.4],smooth=False),FCR,1.4,shadow=0,outline=.4); p(band(r-3,r+2),FCR,2,shadow=0,outline=.7)(band(r*.72-1,r*.72+2),FCR,1.6,shadow=0,outline=.5)
    for i in range(n): frn(p.to(T(*polar(i*360/n,r*.86),i*360/n)),i,r/88,2.6)
def claw3(p,s=1):
    """Three demon fingers gripping an edge; tips down."""
    p=p.to(T(s=s))
    for x,l,a in ((-11,30,10),(0,36,0),(11,30,-10)): q=p.to(T(x,0,a)); q(taper([(0,-12),(1,2),(0,l*.5)],[13,12,9]),SKN,5,eng=[[(-5,3),(5,3)]],ewidth=1.1); q(taper([(0,l*.42),(1,l*.72),(-1,l)],[8,6,.8]),HOR,3)
def p_de(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#50e018',30,.5); both(c,lambda q:dwing(q.to(T(R*1.12,-12,0)),88)); stream(c,arcs(R+22,R+66,196,306),19,seed=2,side=-1); stream(c,arcs(R+22,R+66,164,54),19,seed=3,side=1); stream(c,arcs(R+28,R+46,40,100),12,licks=5,seed=5,side=-1); stream(c,arcs(R+28,R+46,320,260),12,licks=5,seed=6,side=1)
    c(band(R,R+36),OBS,12)(band(R,R+6),FEI,3.4,shadow=.5)(band(R+30,R+37),SKD,4,shadow=.4)(band(R+8,R+28),DARK,3,shadow=.3,outline=.6)(band(R+9,R+10.6),FCR,1,shadow=0,outline=0); c.glow(band(R+8,R+28),'#48d818',8,.3,False)
    for i in range(18):
        if i not in (0,9): a=i*20; frn(c.to(T(*polar(a,R+18.5),a)),i,1.15,2.8)
    both(c,lambda q:claw3(q.to(T(*polar(142,R+36),-38)),.94)); q=c.to(T(0,130)); both(q,lambda z:z(taper([(6,24),(26,16),(28,-8),(14,-26)],[9,11,9,1]),HOR,4)); q(circle(0,0,20),FCR,10,shadow=.3); q.glow(circle(0,0,12),'#90ff50',14,.7,False)
    stream(c,arcs(R+30,R+12,176,96),9,licks=5,seed=7,side=-1); stream(c,arcs(R+30,R+12,184,264),9,licks=5,seed=8,side=1)
    dlord(c.to(T(0,-130)),.74)
def c_de(p): both(p,lambda q:dwing(q.to(T(14,14)),70)); dlord(p.to(T(0,0)),.54)
def cap_de(p,side):
    q=p.to(T(-62,14,0,.92)); both(q,lambda z:dwing(z.to(T(26,20,-4)),92)); circ(q.to(T(0,26)),68)
    for x,y,a,l,w in ((-66,70,-20,70,24),(-48,88,-10,74,26),(-24,98,-4,52,24),(0,102,0,44,24),(24,98,4,52,24),(48,88,10,74,26),(66,70,20,70,24)): flm(q.to(T(x,y,a)),l,w,(6,-6)[x>0])
    for sx,sd in ((1,3),(-1,4)): stream(q,[(-4*sx,106),(-50*sx,98),(-80*sx,64),(-84*sx,18),(-66*sx,-26)],13,licks=8,seed=sd,side=sx)
    dlord(q.to(T(0,-4)),.98)
def w_de(s):
    s.halo('#48d814',32,.55); s.fog('#041404 #0c4c0c #38b818 #b8ff70',reach=36,dens=.62,turb=1.5,cell=50,alpha=.7); s.grow(lambda p,g:flm(p,g.uniform(24,66),g.uniform(16,27),g.uniform(-9,9)),24.6,seed=4,n=5,spin=12,bottom=.5)
    def hp(p,g): both(p,lambda q:horn2(q,[(5,2),(17,-3),(25,-15),(21,-29)],12,HOR)); p(poly((-8,6),(-9,-6),(0,-15),(9,-6),(8,6)),SKN,5)(gem(7,9).tf(T(0,-3)),FCR,2,shadow=0)
    s.grow(hp,86,seed=6,n=5,spin=0,jitter=0,size=(1,1),bottom=.9); s.rail(OBS,-8,18,0,8,bevel=9); s.rail(SKD,-7.6,-3.4,0,4,layer='front',bevel=2.6); s.rail(FEI,8,11.6,0,3,layer='front',bevel=2.4); s.rail(DARK,-2.6,7.4,0,4,layer='front',bevel=1.5); s.strand(FL1,3,7,6.4,4,vary=.35,outline=.6,shadow=.4); s.strand(FL2,3,7,3.6,4,vary=.35,outline=0,shadow=0); k=[0]
    def ru(p,g): k[0]+=1; frn(p.to(T(0,-1)),k[0],.8,2.9)
    s.grow(ru,28.7,layer='front',seed=9,n=8,spin=0,jitter=0,size=(1,1)); s.fog('#0c4408 #48c818 #d8ff90',reach=38,dens=.6,turb=1.7,cell=50,layer='mist',alpha=.4)
def cr_de(p): both(p,lambda q:horn2(q,[(4,1),(17,-4),(26,-17),(21,-32)],13,HOR)); p(poly((-9,7),(-10,-6),(0,-16),(10,-6),(9,7)),SKN,5)(gem(8,10).tf(T(0,-3)),FCR,2.4,shadow=0)
def em_de(p): dlord(p.to(T(0,-22)),.4)
# ---- Destruction: the whole Infernal
RKA=Mat('#040202 #1a1210 #3c2c28 #a07c6c','stone',.9,.4); RKB=Mat('#060303 #261a17 #503c36 #bc9484','stone',.8,.4)
def chunk(p,pts,cr=(),m=None,b=11):
    """One stone of the giant, with lava glowing in its cracks and at its edge."""
    S=poly(*pts); p.glow(S,'#ff6010',7,.55); p(S,m or RKA,b,shadow=.6,outline=1.1)
    for L in cr: p(taper(L,[6.4]+[5]*(len(L)-2)+[1.2],smooth=False),LAV,1,shadow=0,outline=.5); p.glow(taper(L,[3,1],smooth=False),'#ff8020',5,.5,False)
def ihead(p,s=1,mane=True):
    """A small, heavy stone head with burning slits, sunk between the shoulders; fire for hair."""
    p=p.to(T(s=s))
    if mane:
        p.glow(blob((-30,-20),(0,-80),(30,-20)),'#ff6010',20,.6)
        for a,l,w,b in ((-46,54,28,-10),(46,54,28,10),(-26,78,32,-10),(28,74,32,12),(-8,96,34,12),(12,88,30,-8)): flm(p.to(T(a*.5,-16,a*.7)),l,w,b,INF_)
    chunk(p,[(-32,-16),(-22,-38),(-4,-46),(18,-41),(32,-20),(30,8),(18,30),(-16,31),(-30,10)],([(6,-44),(2,-32),(8,-22)],),RKA,13)
    p(poly((-34,-9),(-30,-22),(-8,-15),(0,-10),(8,-15),(31,-23),(35,-9),(12,-3),(0,2),(-12,-3)),RKB,7,shadow=.9)
    both(p,lambda q:(q.glow(poly((9,-1),(28,-7),(25,4),(13,6)),'#ffa030',12,1,False),q(poly((8,0),(28,-7),(25,4),(13,6)),FR3,2,shadow=0,outline=.4)))
    m=[(-23,12),(-10,16),(0,14),(10,16),(23,12),(20,24),(10,29),(0,27),(-10,29),(-20,24)]; p.glow(poly(*m),'#ff8010',11,1,False); p(poly(*m),FR2,2,shadow=0,outline=.8)
    for x in (-14,-4.6,4.6,14): p(poly((x-4.4,12.4),(x+4.4,12.4),(x,23)),RKB,2,shadow=.3,outline=.7)
    for x in (-9.4,0,9.4): p(poly((x-4.4,30),(x+4.4,30),(x,20)),RKB,2,shadow=.3,outline=.7)
def fistr(p,s=1,sd=0):
    """A fist of boulders."""
    p=p.to(T(s=s)); chunk(p,[(-30,-22),(-8,-32),(20,-28),(33,-8),(30,18),(10,31),(-18,29),(-33,8)],([(-28,-6),(-12,-4),(-4,8),(-8,20)],),RKB,14)
    for x,y,a in ((-17,27,8),(1,31,0),(18,26,-10)): chunk(p.to(T(x,y,a)),[(-9,-9),(0,-11),(9,-8),(9,5),(0,10),(-9,6)],(),RKA,6)
def giant(p,s=1,legs=True):
    """The Infernal, whole: 200 wide, head at -84, feet at +112."""
    p=p.to(T(s=s)); p.glow(blob((-90,-60),(0,-120),(90,-60),(60,0),(0,50),(-60,0)),'#ff5010',26,.55)
    both(p,lambda q:[flm(q.to(T(x,y,a)),l,w,b,INF_) for x,y,a,l,w,b in ((52,-74,14,66,32,8),(76,-66,34,54,28,8),(98,28,40,38,22,6))])
    p(taper([(0,-60),(0,0),(0,44)],[70,56,46]),LAV,4,shadow=.3); both(p,lambda q:(q(taper([(48,-56),(80,-22),(86,20)],[34,26,28]),LAV,4,shadow=.3),legs and q(taper([(16,36),(28,70),(32,96)],[28,24,24]),LAV,4,shadow=.3)))
    if legs: both(p,lambda q:(chunk(q.to(T(24,62)),[(-14,-20),(8,-22),(18,-6),(14,17),(-8,20),(-17,4)],([(-6,-16),(0,0),(-4,12)],),RKA,9),chunk(q.to(T(32,98)),[(-22,-8),(-10,-19),(14,-17),(27,0),(26,15),(-22,15)],(),RKB,9)))
    chunk(p.to(T(0,30)),[(-27,-14),(0,-20),(27,-14),(22,12),(0,22),(-22,12)],([(0,-18),(-4,-4),(3,8)],),RKA,9)
    both(p,lambda q:chunk(q.to(T(24,-26)),[(-21,-24),(8,-34),(30,-22),(28,6),(8,30),(-20,22)],([(28,-14),(12,-8),(4,6),(8,18)],),RKB,12)); q=p.to(T(0,-22)); q.glow(gem(20,48),'#ffb030',14,.9,False); q(gem(13,46),FR3,2,shadow=0,outline=.6)
    both(p,lambda q:(chunk(q.to(T(66,-60)),[(-28,4),(-20,-22),(4,-34),(28,-20),(34,6),(18,27),(-12,26)],([(24,-16),(8,-10),(2,6),(-10,12)],),RKA,14),chunk(q.to(T(86,-10)),[(-17,-14),(4,-20),(18,-10),(17,12),(-2,19),(-18,10)],(),RKB,9),fistr(q.to(T(84,42)),1.12)))
    ihead(p.to(T(0,-68)),.92)
def p_ds(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,134),'#ff5010',34,.6)
    for i,a in enumerate((66,84,104,122,238,256,276,294)): flm(c.to(T(*polar(a,R+26),a*.8 if a<180 else -(360-a)*.8)),(52,74,60,44)[i%4],32,(8,-7)[i%2],INF_)
    c(band(R,R+24),LAV,6)
    for i in range(9):
        a=100+i*20-0; w=9.2; c(poly(polar(a-w,R),polar(a+w,R),polar(a+w-1,R+25+(i*7)%5),polar(a,R+31),polar(a-w+1,R+24+(i*5)%6)),(RKA,RKB)[i%2],9,shadow=.5)
    # the giant holds the portrait: shoulders above, arms down the sides, fists in front
    both(c,lambda q:(chunk(q.to(T(*polar(66,R+19),66)),[(-26,-16),(0,-24),(26,-15),(25,13),(0,19),(-25,13)],([(-14,-17),(-8,-3),(4,4)],),RKB,11),chunk(q.to(T(*polar(98,R+19),98)),[(-25,-14),(2,-22),(25,-13),(24,14),(-2,19),(-24,12)],([(18,-14),(6,-4),(8,10)],),RKA,11),chunk(q.to(T(*polar(35,R+30),32)),[(-32,2),(-24,-24),(2,-35),(28,-23),(36,4),(20,26),(-20,26)],([(24,-20),(10,-10),(4,6),(-10,14)],),RKA,14),fistr(q.to(T(*polar(134,R+26),40)),.86)))
    q=c.to(T(0,128)); both(q,lambda z:z(taper([(6,24),(27,16),(30,-8),(17,-26)],[9,11,9,1]),CGD,4)); q(circle(0,0,22),CGD,5)(circle(0,0,17),SGM,9,shadow=.2); q.glow(circle(0,-3,10),'#ff5070',13,.7,False); q(taper([(-10,-4),(-5,-10),(2,-12)],[1,3,1]),FR3,1,shadow=0,outline=0)
    ihead(c.to(T(0,-124)),.98)
def c_ds(p): crouch(p.to(T(0,2)),.6)
def crouch(p,s=1):
    '''The Infernal just after the impact: hunched, both fists planted in front of him. About 130 wide.'''
    p=p.to(T(s=s)); p.glow(blob((-60,-60),(0,-110),(60,-60),(50,60),(0,90),(-50,60)),'#ff5010',26,.6)
    both(p,lambda q:[flm(q.to(T(x,y,a)),l,w,b,INF_) for x,y,a,l,w,b in ((34,-62,10,70,30,8),(56,-52,28,56,26,8))])
    p(taper([(0,-50),(0,10),(0,66)],[78,66,54]),LAV,4,shadow=.3); both(p,lambda q:q(taper([(44,-40),(58,-4),(38,40)],[32,26,30]),LAV,4,shadow=.3))
    both(p,lambda q:chunk(q.to(T(21,-14)),[(-18,-26),(10,-32),(27,-18),(24,10),(6,30),(-17,22)],([(24,-10),(10,-4),(3,8),(7,20)],),RKB,12)); q=p.to(T(0,-6)); q.glow(gem(18,46),'#ffb030',14,.95,False); q(gem(12,44),FR3,2,shadow=0,outline=.6); chunk(p.to(T(0,42)),[(-24,-14),(0,-20),(24,-14),(20,14),(0,24),(-20,14)],([(0,-18),(-4,-2),(3,10)],),RKA,9)
    both(p,lambda q:(chunk(q.to(T(47,-48)),[(-24,4),(-18,-21),(4,-31),(24,-19),(27,6),(12,24),(-12,23)],([(20,-14),(6,-8),(0,6),(-10,12)],),RKA,14),chunk(q.to(T(57,-4)),[(-15,-14),(3,-20),(15,-9),(14,12),(-3,18),(-16,9)],([(-10,-8),(0,-2),(4,9)],),RKB,9),fistr(q.to(T(37,46)),.98))); ihead(p.to(T(0,-60)),1.02)
def cap_ds(p,side):
    q=p.to(T(-60,22,0,.94))
    for x,a,l,w in ((-62,-26,58,28),(-34,-10,70,30),(0,0,60,28),(34,10,70,30),(62,26,58,28)): flm(q.to(T(x,88,a)),l,w,0,INF_)
    crouch(q.to(T(0,-2)),1.0)
    for x,y,r_,sd in ((-68,92,13,3),(-44,96,16,5),(-14,98,17,8),(18,98,18,9),(47,96,16,2),(69,92,13,11)): boulder(q.to(T(x,y)),r_,sd)
    for x,l in ((-30,16),(2,20),(33,15)): q(taper([(x,108),(x+1,110+l*.5),(x,110+l)],[7,4,6]),LAV,2.4,shadow=.3,outline=.7)
def w_ds(s):
    s.halo('#ff5010',30,.44); s.fog('#140302 #54100a #b8300c #ff9430',reach=34,dens=.62,turb=1.4,cell=52,alpha=.72); s.grow(lambda p,g:flm(p,g.uniform(28,74),g.uniform(20,34),g.uniform(-14,14),INF_),24.6,seed=4,n=6,spin=15,bottom=.45); s.rail(LAV,-7,14,0,6,bevel=6)
    def st(p,g):
        h=g.uniform(0,7); p.to(T(0,-1,g.uniform(-5,5)))(poly((-12.6,10),(-13,-6-h*.4),(-4,-12-h),(7,-10-h*.6),(12.8,-4),(12.6,10)),(RKA,RKB)[int(g.integers(2))],8,shadow=.6); p(taper([(g.uniform(-6,6),-8),(g.uniform(-3,3),0),(g.uniform(-6,6),8)],[1,2.6,.8],smooth=False),LAV,1,shadow=0,outline=.3)
    s.grow(st,28.7,layer='front',seed=5,n=8,spin=0,jitter=0,size=(.98,1.02),bottom=1); s.grow(lambda p,g:(boulder(p.to(T(-13,4)),13,int(g.integers(99))),boulder(p.to(T(12,5)),14,int(g.integers(99))),boulder(p.to(T(0,-4)),18,int(g.integers(99)))),129,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1))
    s.fog('#a42408 #ff7c20 #ffe0a0',reach=36,dens=.44,turb=1.5,cell=58,layer='mist',alpha=.26)
def cr_ds(p): [flm(p.to(T(a*.12,-4,a)),l,17,0,INF_) for a,l in ((-46,30),(44,36),(-4,44))]; boulder(p.to(T(-7,2)),10,4); boulder(p.to(T(8,1)),11,7); boulder(p.to(T(0,-5)),12,9)
def em_ds(p): ihead(p.to(T(0,-20)),.66)
