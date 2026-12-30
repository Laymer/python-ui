from base import *
D.clear()
def swoop(c,a0,a1,r0,r1,w,m,b=None,p=1.4,inn=0,prof=None):
    """A long curved plate that leaves the ring and ends in a point."""
    t=np.linspace(0,1,48); a=a0+(a1-a0)*t; r=r0+(r1-r0)*t**p+inn*(1-t); W=np.interp(t,*(prof or ((0,.12,.35,.7,1),(.5,.86,1,.62,.02))))*w
    q=np.array([polar(x,y) for x,y in zip(a,r)]); n=np.gradient(q,axis=0); n/=np.hypot(*n.T)[:,None]; n=np.c_[-n[:,1],n[:,0]]*(W/2)[:,None]
    c(Shape([np.vstack([q+n,(q-n)[::-1]])]),m,b or w*.5)
def edged(c,a0,a1,r0,r1,w,edge,body,k=.66,out=1,**kw):
    """The same with a bright cutting edge on its outer side."""
    swoop(c,a0,a1,r0,r1,w,edge,w*.3,**kw); swoop(c,a0,a0+(a1-a0)*.93,r0-out*w*.13,r1-out*w*.2-(r1-r0)*.09,w*k,body,w*.34,**kw)
def plate_(p,l,w,m,b=None,foot=.42,belly=.62): p(Shape([np.vstack([spline([(-w*foot*.5,8),(-w*.5,-l*(1-belly)*.9),(-w*.36,-l*.72),(0,-l)]),spline([(0,-l),(w*.36,-l*.72),(w*.5,-l*(1-belly)*.9),(w*foot*.5,8)])])]),m,b or w*.36)
def shard(p,l,w,m,s=.0): p(poly((-w*.34,8),(-w*.5,-l*.62),(s*w,-l),(w*.5,-l*.68),(w*.34,8)),m,w*.5)
def ringed(c,lip,body,n,inlay,off=0,gap=5,w=(98,110.5)):
    """Four tiers: a ribbed lip at the portrait, engraved fields in a sunken bed, a row of beads, and the outer moulding."""
    c(band(86,120.5),body,9); [c(band(w[0]-1.6,w[1]+1,off+i*360/n+gap-.9,off+(i+1)*360/n-gap+.9,40),lip,2.4,raise_=.8) for i in range(n)]
    [c(band(w[0],w[1]-.6,off+i*360/n+gap,off+(i+1)*360/n-gap,40),inlay,2.2,raise_=1.1) for i in range(n)]
    c(band(86.5,91.2),lip,2.3); c(band(91.6,95.4),lip,1.9,lift=.8); c(band(112.4,115.2),body,1.2,raise_=.2,lift=.2)
    [c.to(T(*polar(a,113.8)))(circle(0,0,1.75),lip,1.7,lift=1,shadow=.3) for a in np.arange(0,360,4)]; c(band(115.8,121.6),lip,2.8)
def cab(p,w,h,rim,st,k=.68,b=None): p(blob((0,-h*.5),(w*.42,-h*.26),(w*.5,h*.04),(w*.3,h*.38),(0,h*.5),(-w*.3,h*.38),(-w*.5,h*.04),(-w*.42,-h*.26)),rim,b or 5); p(blob((0,-h*.5*k),(w*.42*k,-h*.26*k),(w*.5*k,h*.04*k),(w*.3*k,h*.38*k),(0,h*.5*k),(-w*.3*k,h*.38*k),(-w*.5*k,h*.04*k),(-w*.42*k,-h*.26*k)),st,w*.3)
@spec('DRUID_FERAL')
def _(): # the claw of Ashamane under an amber moon
    O=Mat('#07060a #1c1a22 #474250 #a8a0b8','smooth',.2,1); O2=Mat('#050407 #131117 #322e3a #8c849c','smooth',.2,.9); E=Mat('#5c1c02 #c85c08 #ffa828 #fff0b0','smooth',.1,1); B=Mat('#1c0f05 #6a3f14 #c4883a #ffe6a8','hammer',.3,1); I_=Mat('#5c3c1c #c4a070 #f8e8c4 #ffffff','smooth',.1,.9); A=Mat('#6c2402 #e08010 #ffcc48 #fffbe0','crystal',.2,1)
    def back(c):
        edged(c,-24,-128,104,178,40,E,O); edged(c,-66,-164,104,168,36,E,O); edged(c,-108,-196,104,158,30,E,O)
        edged(c,16,64,106,150,24,E,O2)
    def ring(c): ringed(c,B,O2,6,O,30); [[c(taper([polar(a+k-3.4,96),polar(a+k,103),polar(a+k+3.4,110)],[1.4,4.6,1.4]),E,1.8,lift=.5) for k in (-7,0,7)] for a in range(0,360,60)]
    def front(c):
        q=c.to(T(0,-112)); both(q,lambda k:(k.to(T(-9,2,-38))(plate_s:=Shape([np.vstack([spline([(-12,8),(-17,-18),(-4,-40),(12,-58)]),spline([(12,-58),(12,-30),(12,8)])])]),E,6),k.to(T(-8,2,-38))(Shape([np.vstack([spline([(-8,8),(-11,-16),(0,-34),(9,-46)]),spline([(9,-46),(8,-26),(8,8)])])]),O,6))); cab(q.to(T(0,-4)),40,46,B,A)
        z=c.to(T(0,110)); both(z,lambda k:k.to(T(15,2,-160))(plate_t:=Shape([np.vstack([spline([(-8,8),(-10,-12),(8,-36)]),spline([(8,-36),(9,-14),(7,8)])])]),I_,6)); z.to(T(0,4,180))(plate_t2:=Shape([np.vstack([spline([(-9,8),(-9,-20),(0,-48)]),spline([(0,-48),(9,-20),(9,8)])])]),I_,7); cab(z.to(T(0,0)),32,26,B,A)
    return back,ring,front
@spec('ROGUE_SUBTLETY')
def _(): # shadow that turns into blades
    K=Mat('#050409 #17131f #3c3450 #9484b8','smooth',.2,.9); K2=Mat('#030306 #0f0c16 #282238 #6c5c90','smooth',.2,.7); S=Mat('#0a0a10 #30303e #80809a #f4f0ff','smooth',.1,1); C=Mat('#2c0206 #9c0c18 #f03034 #ffc4b8','smooth',.1,1); R=Mat('#3c0004 #c01420 #ff5048 #ffe8e0','crystal',.2,1)
    def blade_(p,l,w): p(poly((-w*.5,6),(-w*.5,-l*.7),(w*.1,-l),(w*.5,-l*.66),(w*.5,6)),C,3.4); p(poly((-w*.5,6),(-w*.5,-l*.7),(w*.02,-l*.97),(w*.12,-l*.6),(w*.12,6)),S,w*.3)
    def back(c):
        swoop(c,20,-96,108,166,44,K2,p=1.2); swoop(c,-60,-176,108,162,42,K2,p=1.2); swoop(c,-130,-232,106,146,32,K2,p=1.2)
        for a,l,w in ((-142,62,19),(-116,78,21),(-90,86,22),(-64,82,22),(-38,68,20)): blade_(c.to(T(*polar(a,104),a-30)),l,w)
        swoop(c,-6,-60,110,138,22,K); swoop(c,-78,-132,110,138,22,K); swoop(c,-128,-186,108,134,20,K); swoop(c,18,62,108,140,20,K)
    def ring(c): ringed(c,S,K2,4,K,0,4); [c(taper([polar(a-26,103),polar(a,103),polar(a+26,103)],[1,5,1]),C,2,lift=.5) for a in (45,135,225,315)]
    def front(c):
        q=c.to(T(0,-112)); both(q,lambda k:(k.to(T(-12,4,-30))(poly((-10,8),(-13,-26),(6,-62),(10,8)),C,3.4),k.to(T(-11,4,-30))(poly((-7,8),(-10,-24),(4,-52),(7,8)),K,6))); q(poly((0,-44),(20,-8),(0,26),(-20,-8)),S,6); q(poly((0,-34),(13,-7),(0,16),(-13,-7)),R,8)
        z=c.to(T(0,112)); both(z,lambda k:k(Shape([np.vstack([spline([(0,-9),(22,-10),(40,-20)]),spline([(40,-20),(26,4),(0,10)])])]),S,6)); z(poly((-8,2),(8,2),(6,38),(0,58),(-6,38)),S,7); z(poly((0,-15),(11,0),(0,15),(-11,0)),R,6)
    return back,ring,front
@spec('PALADIN_RETRIBUTION')
def _(): # Avenging Wrath, forged in gold
    G=Mat('#4a2004 #b86c10 #ffc840 #fffce0','smooth',.1,1); G2=Mat('#38180a #94500e #dc9c2c #fff0b8','smooth',.1,1); R=Mat('#24020a #840c1c #d42c38 #ffa89c','smooth',.1,.8); L=Mat('#a04c08 #f8a820 #ffec90 #ffffff','crystal',.2,1)
    def back(c):
        A=np.linspace(-158,-26,8)
        for i,a in enumerate(A): f=i/7; plate_(c.to(T(*polar(a,100),a*.62-24)),58+52*f,31,G2)
        for i,a in enumerate(A[:-1]+9): f=i/6; plate_(c.to(T(*polar(a,99),a*.62-24)),40+34*f,27,R)
        for i,a in enumerate(A): f=i/7; plate_(c.to(T(*polar(a,98),a*.62-24)),25+20*f,23,G)
        for a,l,m in ((30,64,G2),(46,48,G2),(37,40,R),(30,30,G),(48,26,G)): plate_(c.to(T(*polar(a,100),a*.7)),l,24,m)
    def ring(c): ringed(c,G,G2,8,R,22.5,5); [c.to(T(*polar(a,103),a))(poly((0,-13),(6.5,0),(0,13),(-6.5,0)),G,4) for a in np.arange(22.5,360,45)]
    def front(c):
        q=c.to(T(0,-112)); [q.to(T(0,0,a))(poly((-w*.5,0),(-w*.42,-l*.55),(0,-l),(w*.42,-l*.55),(w*.5,0)),m,w*.42) for a,l,w,m in ((-62,40,15,G2),(62,40,15,G2),(-36,52,17,G),(36,52,17,G),(0,72,22,G))]; q(circle(0,-2,22),G,6); q(circle(0,-2,14.5),L,8)
        z=c.to(T(0,112)); z(Shape([np.vstack([[(-26,-14),(0,-20),(26,-14)],spline([(26,-14),(23,18),(0,46)]),spline([(0,46),(-23,18),(-26,-14)])])]),G,5.5); z(Shape([np.vstack([[(-19,-8),(0,-13),(19,-8)],spline([(19,-8),(17,14),(0,35)]),spline([(0,35),(-17,14),(-19,-8)])])]),R,6); z(poly((-2.8,-6),(2.8,-6),(2.8,2),(10,2),(10,7),(2.8,7),(2.8,25),(0,29),(-2.8,25),(-2.8,7),(-10,7),(-10,2),(-2.8,2)),G,3)
    return back,ring,front
@spec('MAGE_FROST')
def _(): # a crown that winter grew
    I1=Mat('#0c4484 #3498dc #a0e8ff #ffffff','crystal',.2,1); I2=Mat('#08306c #1c70c0 #64c0f4 #d8f8ff','crystal',.2,1); I3=Mat('#3c88b8 #a8e0f8 #f0fcff #ffffff','crystal',.2,1); S=Mat('#0c1c38 #3c6090 #a8d0f4 #ffffff','smooth',.1,1); N=Mat('#030c24 #0c2c60 #245ca0 #8cc8f4','smooth',.1,.8)
    def cry(p,l,w,m,m2): p(poly((-w*.36,8),(-w*.5,-l*.60),(0,-l),(w*.5,-l*.68),(w*.36,8)),m,3); p(poly((-w*.36,8),(-w*.5,-l*.60),(0,-l),(-w*.02,-l*.52),(-w*.04,8)),m2,2.4,lift=.2)
    def back(c):
        for a,l,w in ((-160,46,24),(-136,66,28),(-112,54,26),(-90,84,31),(-66,64,28),(-44,88,30),(-22,50,24),(30,58,25),(48,38,20)): cry(c.to(T(*polar(a,100),a-8)),l,w,I2,I1)
        for a,l,w in ((-148,38,19),(-124,34,18),(-101,46,20),(-78,40,20),(-55,50,21),(-33,38,18),(39,32,16)): cry(c.to(T(*polar(a,102),a+4)),l,w,I1,I3)
    def ring(c): ringed(c,S,N,6,I2,0,6); [c.to(T(*polar(a,103),a))(poly((0,-13),(7,0),(0,13),(-7,0)),I3,5) for a in range(0,360,60)]
    def front(c):
        q=c.to(T(0,-112)); [cry(q.to(T(x,4,a)),l,w,I2 if abs(a)>30 else I1,I1 if abs(a)>30 else I3) for x,a,l,w in ((-20,-46,44,18),(20,46,44,18),(-11,-22,60,20),(11,22,60,20),(0,0,84,24))]; q(poly((0,-26),(24,-6),(16,18),(-16,18),(-24,-6)),S,6); q(poly((0,-17),(15,-4),(10,11),(-10,11),(-15,-4)),I3,7)
        z=c.to(T(0,112)); [cry(z.to(T(x,2,180+a)),l,w,I2,I1) for x,a,l,w in ((-16,18,34,15),(16,-18,34,15),(0,0,54,19))]; z(poly((-20,-10),(20,-10),(13,10),(0,18),(-13,10)),S,5.5); z(poly((-11,-5),(11,-5),(7,6),(0,10),(-7,6)),I3,5)
    return back,ring,front
@spec('DRUID_RESTORATION')
def _(): # the Emerald Dream in bloom
    W_=Mat('#0e0704 #46301e #946a48 #e8c8a0','grain',.5,.4); L1=Mat('#03240e #0f6c38 #3cc474 #d0ffdc','smooth',.1,.7); L2=Mat('#021810 #0a4830 #238c60 #90f0c4','smooth',.1,.6); L3=Mat('#0c3008 #3c8c24 #98dc50 #f8ffc8','smooth',.1,.7); P_=Mat('#4c1c58 #b45cc0 #f4b8f0 #ffffff','smooth',.1,.7); E=Mat('#04503c #18c088 #90ffd4 #ffffff','crystal',.2,1); G=Mat('#2c1c04 #8c6814 #e8c04c #fff8cc','smooth',.1,1)
    def lf(p,l,w,m,b=0): p(leaf(l,w,b),m,w*.4,eng=[spline([(0,2),(b*.45,-l*.5),(b*.95,-l*.9)],n=6)],ewidth=2.2)
    def back(c):
        A=np.linspace(-164,-22,9)
        for i,a in enumerate(A): lf(c.to(T(*polar(a,96),a-26)),(66,78,86,92,94,92,86,76,62)[i],34,L2,8)
        for i,a in enumerate(A[:-1]+9): lf(c.to(T(*polar(a,96),a-22)),(48,56,62,66,66,62,56,48)[i],29,L1,7)
        for i,a in enumerate(A[::2]+4): lf(c.to(T(*polar(a,98),a-14)),38,21,L3,4)
        for a,l,m in ((58,42,L2),(42,58,L2),(26,66,L2),(50,38,L1),(34,44,L1)): lf(c.to(T(*polar(a,96),a+22)),l,28,m,-7)
        for a,l,m in ((160,44,L2),(142,48,L2),(151,34,L1)): lf(c.to(T(*polar(a,96),a+18)),l,24,m,-5)
    def ring(c):
        for ph,m in ((0,W_),(180,W_)): a=np.linspace(0,360,121); c(taper([polar(t,103+7*math.sin(math.radians(t*6+ph))) for t in a],[17]*121,n=2),m,8,lift=1.4)
        c(band(88,93.6),G,3)
    def front(c):
        q=c.to(T(0,-112)); [plate_(q.to(T(0,6,a)),l,w,m,foot=.7) for a,l,w,m in ((-74,48,25,P_),(74,48,25,P_),(-48,58,27,P_),(48,58,27,P_),(-23,66,28,P_),(23,66,28,P_),(0,70,28,P_))]; [lf(q.to(T(s*10,12,s*100)),50,24,L3,s*5) for s in (-1,1)]; cab(q.to(T(0,-2)),32,36,G,E)
        z=c.to(T(0,112)); [lf(z.to(T(x,0,180+a)),l,w,m) for x,a,l,w,m in ((-14,34,40,21,L1),(14,-34,40,21,L1),(0,0,56,24,L3))]; cab(z,26,28,G,E)
    return back,ring,front
@spec('WARLOCK_DEMONOLOGY')
def _(): # the iron of the Burning Legion
    I=Mat('#060807 #1c2420 #505f56 #c4d8cc','smooth',.2,.9); I2=Mat('#030504 #101613 #303c35 #849c8c','smooth',.2,.8); F=Mat('#0c4c04 #38c010 #a4ff3c #fbffdc','smooth',.1,.6); G=Mat('#1c1206 #5c4418 #b8944c #fff0c0','smooth',.1,1); V=Mat('#104c04 #44cc14 #b8ff50 #ffffff','crystal',.2,1)
    def back(c):
        edged(c,-176,-92,104,172,38,F,I,k=.7); edged(c,-138,-54,104,182,42,F,I,k=.7); edged(c,-98,-20,104,176,38,F,I,k=.7)
        edged(c,74,22,104,150,28,F,I2,k=.7); edged(c,150,186,104,140,26,F,I2,k=.7)
    def ring(c):
        ringed(c,G,I2,6,I,0,3); [c(poly(*[tuple(np.array(polar(a,103))+T(rot=a)[:,:2]@np.array(v)) for v in ((0,-9),(6,0),(0,9),(-6,0))]),F,3,lift=.6) for a in range(30,360,60)]; [c(taper([polar(a-13,103),polar(a,103),polar(a+13,103)],[1,3.6,1]),F,1.6,lift=.4) for a in range(0,360,60)]
    def front(c):
        q=c.to(T(0,-112)); both(q,lambda k:(k(Shape([np.vstack([spline([(-6,8),(-34,2),(-48,-24),(-38,-62)]),spline([(-38,-62),(-26,-32),(-4,-22)])])]),F,7),k(Shape([np.vstack([spline([(-6,6),(-31,-1),(-43,-24),(-38,-50)]),spline([(-38,-50),(-27,-27),(-4,-15)])])]),I,8))); q(poly((0,-50),(26,-2),(0,26),(-26,-2)),G,6); q(poly((0,-36),(17,-2),(0,16),(-17,-2)),I2,4,raise_=.4); q(poly((0,-29),(12,-3),(0,10),(-12,-3)),V,8)
        z=c.to(T(0,112)); z(poly((-30,-14),(30,-14),(17,14),(0,50),(-17,14)),F,5); z(poly((-24,-12),(24,-12),(13,12),(0,40),(-13,12)),I,9); z(poly((0,-9),(8,3),(0,18),(-8,3)),V,5)
    return back,ring,front
