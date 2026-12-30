"""All 27 frames. Every one has its own outline, taken from its lore: a sword, a wheel, a bow, a wave, a moon..."""
from first import *
KEEP={k:D[k] for k in ('DRUID_FERAL','MAGE_FROST','DRUID_RESTORATION','WARLOCK_DEMONOLOGY','PALADIN_RETRIBUTION')}; D.clear()
PARTS={}; DRIFT={}; NOTE={}
S_=lambda a,k='smooth',m=.1,g=1:Mat(a,k,m,g)
GOLD=S_('#1c0d04 #84501a #dca548 #fff2c4'); PALE=S_('#2c2010 #8c7444 #e4cf94 #fffcec'); STEEL=S_('#0b0d11 #40464f #a4aebc #fbfdff'); IRON=S_('#060608 #22242a #565c66 #bfc6d0'); BRONZE=S_('#160a04 #5a3416 #ac7838 #ffe0a8'); LEATH=S_('#0c0603 #341e10 #6c4628 #b88c5c','smooth',.3,.5); WOOD=S_('#1c0e05 #5c3414 #a06c34 #ecc48c','grain',.3,.5); BONE=S_('#2c2014 #927a54 #dccba4 #fffaea','smooth',.1,.8); DARK=S_('#050507 #15151b #34343e #84848e','smooth',.2,.8)
RED=S_('#160308 #640c16 #b4262e #f49088','smooth',.1,.7); BLUE=S_('#030818 #10306c #3068b8 #a8d4fc'); STONE=S_('#141210 #443e38 #8a8074 #d8d0c0','hammer',.5,.3)
def cry_(m): return Mat(m,'crystal',.2,1)
def P_(*p): return Shape([np.vstack(p)])
def drift(k,f,tracks,**kw): DRIFT[k]=[(f,)+t for t in tracks]
RISE=[(-140,62,-12,-104,30,5.2,0),(-104,112,-44,-70,-30,6,1.7),(-64,-122,8,-64,30,4.6,.9),(46,-122,10,-60,-25,5,2.8),(-152,4,14,-92,-30,5.6,3.4),(34,122,12,38,20,5,2.2)]
FALL=[(-150,-104,-8,120,60,6.4,0),(-122,-132,-34,96,-70,7,2.2),(-160,-20,20,118,60,6,3.8),(-58,112,-8,72,-50,5.6,1.2),(36,112,10,66,60,6,3),(60,-176,26,62,-60,5,4.4)]
def line(p,pts,w,m,b=None): p(taper([tuple(q) for q in pts],[w]*len(pts)),m,b or w*.45)
def arc(a0,a1,r,n=40): return [polar(a,r) for a in np.linspace(a0,a1,n)]
def hang(p,l,w,m,fork=1):
    """A cloth that hangs, with a cleft end."""
    p(P_(spline([(-w*.5,0),(-w*.56,l*.4),(-w*.42,l*.75),(-w*.5,l)]),[(0,l*.82) if fork else (0,l*1.1)],spline([(w*.5,l),(w*.58,l*.72),(w*.44,l*.35),(w*.5,0)])),m,5)
def gem(p,w,h,rim_,st): p(poly((0,-h/2),(w/2,0),(0,h/2),(-w/2,0)),rim_,4.4); p(poly((0,-h*.33),(w*.32,0),(0,h*.33),(-w*.32,0)),st,w*.22)
def orb(p,r,rim_,st): p(circle(0,0,r),rim_,r*.36); p(circle(0,0,r*.68),st,r*.6)
def grip_(p,l,w,m,wr,pom): line(p,[(0,0),(0,l)],w,m); [line(p,[(-w*.55,y+3),(w*.55,y-3)],3.4,wr) for y in np.linspace(8,l-8,5)]; p.to(T(0,l+5))(circle(0,0,w*.78),pom,5)
def blade(p,L,w,e,m): p(P_([(-w*.5,4),(-w*.5,-L*.78)],spline([(-w*.5,-L*.78),(-w*.34,-L*.92),(0,-L)]),spline([(0,-L),(w*.34,-L*.92),(w*.5,-L*.78)]),[(w*.5,4)]),e,w*.5); p(poly((-w*.17,4),(-w*.17,-L*.74),(0,-L*.86),(w*.17,-L*.74),(w*.17,4)),m,3,raise_=.4)
def curl(p,x,y,r,w,m,s=1,turns=1.25,a0=0):
    t=np.linspace(0,1,60); th=a0+t*turns*2*np.pi*s; R=r*(1-t*.86); q=[(x+math.cos(a)*b,y+math.sin(a)*b) for a,b in zip(th,R)]; p(taper(q,list(np.interp(t,[0,.3,1],[.5,1,.35])*w)),m,w*.4)
def quill_(p,l,w,m,sp=None):
    p(P_(spline([(-w*.12,4),(-w*.5,-l*.3),(-w*.48,-l*.72),(0,-l)]),spline([(0,-l),(w*.48,-l*.72),(w*.5,-l*.3),(w*.12,4)])),m,w*.36,eng=[[(0,4),(0,-l*.9)]],ewidth=2)
def lame(c,a0,a1,r0,r1,m,trim,n=3):
    """Overlapping armor plates along the ring, each with a riveted trim."""
    da=(a1-a0)/n
    for i in range(n):
        x=a0+da*i; t=np.linspace(0,1,16); o=lambda d,e:P_([polar(x-e+(da*1.16+2*e)*u,r1+d+7*math.sin(u*np.pi)) for u in t],[polar(x-e+(da*1.16+2*e)*u,r0) for u in t[::-1]])
        c(o(0,0),trim,3); c(o(-5,-1.6),m,7); [c.to(T(*polar(x+da*u,r1-1)))(circle(0,0,2.3),trim,2,shadow=.3) for u in (.18,.5,.82)]
def chain(c,a0,a1,r,m,s=1):
    n=int(abs(a1-a0)*r*np.pi/180/(8.5*s))
    for i in range(n):
        a=a0+(a1-a0)*i/n; q=c.to(T(*polar(a,r),a+90)); o=[np.array([(w*math.cos(t),h_*math.sin(t)) for t in np.linspace(0,2*np.pi,20)]) for w,h_ in (((4.6*s,7*s),(1.9*s,3.9*s)) if i%2 else ((2.6*s,7*s),(.3*s,.6*s)))]; q(Shape([o[0]],[o[1]]),m,2,lift=.8)
def acan(p,l,w,m,s=1):
    """An acanthus leaf that rolls up at its end: the metalwork between the large pieces."""
    t=np.linspace(0,1,30); q=[(s*w*(.1+.9*u**1.8),-l*math.sin(u*2.2)/1.0*.98) for u in t]; p(taper(q,[l*.16,l*.34,l*.30,l*.2,l*.1]),m,l*.14); curl(p,q[-1][0]-s*l*.10,q[-1][1]+l*.02,l*.19,l*.13,m,s,1.1,-.4 if s>0 else 3.5)
def F(k,note):
    NOTE[k]=note
    def d(f): D[k]=f(); return f
    return d

# ------------------------------------------------------------------ Warrior
@F('WARRIOR_ARMS',"Strom'kar, the Warbreaker: King Thoradin's greatsword, with the red of Stromgarde")
def _():
    def ring(c): ringed(c,BRONZE,IRON,8,STEEL,0,4); [c.to(T(*polar(a,103)))(circle(0,0,6),BRONZE,4) for a in range(0,360,45)]
    def back(c):
        lame(c,-176,-14,112,147,STEEL,BRONZE,6); lame(c,16,64,112,142,STEEL,BRONZE,2); lame(c,-168,-22,108,130,IRON,BRONZE,6); lame(c,144,176,112,136,IRON,BRONZE,1)
    def front(c):
        s=c.to(T(-143,66,16)); blade(s,240,33,STEEL,S_('#2c0408 #90141c #e04840 #ffd0b8')); s(P_([(-13,-10),(13,-10)],spline([(13,-10),(34,-14),(48,-34)]),spline([(48,-34),(44,2),(12,14)]),[(-12,14)],spline([(-12,14),(-44,2),(-48,-34)]),spline([(-48,-34),(-34,-14),(-13,-10)])),BRONZE,7); grip_(s.to(T(0,12)),44,13,LEATH,BRONZE,BRONZE); gem(s.to(T(0,0)),22,26,GOLD,cry_('#3c0004 #c01420 #ff5048 #ffe8e0'))
        q=c.to(T(0,-116)); [q(poly((x*.92-7,6),(x-5,-h_*.6),(x*1.12,-h_),(x+5,-h_*.6),(x*.92+7,6)),GOLD,6) for x,h_ in ((-34,36),(34,36),(-18,46),(18,46),(0,60))]; [orb(q.to(T(x*1.12,-h_-2)),5,GOLD,RED) for x,h_ in ((-34,36),(34,36),(-18,46),(18,46),(0,60))]; q(P_(spline([(-42,16),(-43,-8),(0,-2),(43,-8),(42,16)]),spline([(42,16),(0,22),(-42,16)])),GOLD,5); gem(q.to(T(0,4)),24,32,BRONZE,cry_('#3c0004 #c01420 #ff5048 #ffe8e0'))
    PARTS['WARRIOR_ARMS']=(lambda p:(hang(p.to(T(14,104,4)),82,38,RED),hang(p.to(T(-16,106,-5)),66,30,S_('#1c0206 #640a14 #a82028 #f08c80','smooth',.1,.6))),(0,106),4,5.5)
    drift('WARRIOR_ARMS',lambda p:p(poly((0,-9),(4,0),(0,9),(-4,0)),S_('#8c3008 #f08c28 #ffe08c #ffffff'),3),RISE)
    return back,ring,front
@F('WARRIOR_FURY',"The Warswords of the Valarjar, forged for Odyn, over the golden wings of Skyhold")
def _():
    R=S_('#1c0406 #6c1014 #b02c28 #f49c84','smooth',.3,.6); W=S_('#3c1c04 #a86414 #f0b440 #fff4c8')
    def ring(c):
        ringed(c,W,DARK,6,R,0,7); [c(taper([polar(a-20+x*4,103+6*math.sin(x*1.05)) for x in range(11)],[4]*11),W,2,lift=.4) for a in range(0,360,60)]
    def back(c):
        for s in (-1,1):
            b=c.to(T(-s*84,108,s*35)); blade(b,336,34,STEEL,S_('#0c1c3c #2c68b8 #7cc4ff #ffffff')); b(P_(spline([(-30,-6),(0,-12),(30,-6)]),spline([(30,-6),(24,10),(0,6),(-24,10),(-30,-6)])),W,6); grip_(b.to(T(0,6)),34,12,LEATH,W,W)
        for i,a in enumerate((-66,-79,-92,-105,-118,-131)): quill_(c.to(T(*polar(a,100),a+22)),(92,88,80,70,58,46)[i],25,W if i%2 else BRONZE)
        for i,a in enumerate((-60,-74,-88,-102,-116)): quill_(c.to(T(*polar(a,100),a+16)),(58,56,52,46,38)[i],20,RED if i%2 else GOLD)
        for s in (-1,1): acan(c.to(T(s*70,-96,s*20)),46,30,W,s)
        for i,a in enumerate((66,16)[:0]): quill_(c.to(T(*polar(a,100),a-6)),(52,62)[i],23,W if i%2 else BRONZE)
    def front(c):
        q=c.to(T(0,-112)); [quill_(q.to(T(s*14,2,s*a)),l,17,W if a%2 else BONE) for s in (-1,1) for a,l in ((78,54),(61,60),(44,58))]; q=q.to(T(0,0,0,1.18)); q(P_([(-20,12),(-22,-12),(0,-28),(22,-12),(20,12),(0,22)]),W,7); gem(q,20,28,BRONZE,cry_('#0c2c5c #2c88e0 #8cdcff #ffffff'))
        z=c.to(T(0,110)); z(P_([(-24,-12),(24,-12),(16,14),(0,28),(-16,14)]),W,7); gem(z,18,22,BRONZE,cry_('#0c2c5c #2c88e0 #8cdcff #ffffff'))
    PARTS['WARRIOR_FURY']=(lambda p:[(line(p,[(x,112),(x*1.25,150+(0 if x else 18))],7,R),[p(poly((x*1.25-6,146+(0 if x else 18)),(x*1.25+6,146+(0 if x else 18)),(x*1.25,168+(0 if x else 18))),BONE,4)]) for x in (-18,0,18)],(0,110),5,5)
    drift('WARRIOR_FURY',lambda p:p(P_(spline([(0,12),(-8,2),(-1,-14)]),spline([(-1,-14),(7,-2),(0,12)])),S_('#8c0c08 #f04020 #ffb868 #fff4d0'),4),RISE)
    return back,ring,front
@F('WARRIOR_PROTECTION',"The Scale of the Earth-Warder: a shield of Neltharion's own scales, with the heat of the deep in its seams")
def _():
    O=S_('#08090c #1f242c #4c5866 #b8c8dc','smooth',.2,1); O2=S_('#050609 #13161c #323a46 #8494a8'); H=S_('#7c1c02 #f06408 #ffb430 #fff4b8','smooth',.1,.3)
    def scale(p,w,l,m): p(P_(spline([(-w*.5,10),(-w*.54,-l*.4),(-w*.26,-l*.84),(0,-l)]),spline([(0,-l),(w*.26,-l*.84),(w*.54,-l*.4),(w*.5,10)])),H,3); p(P_(spline([(-w*.44,10),(-w*.47,-l*.38),(-w*.22,-l*.76),(0,-l*.92)]),spline([(0,-l*.92),(w*.22,-l*.76),(w*.47,-l*.38),(w*.44,10)])),m,w*.32,eng=[[(0,6),(0,-l*.7)]],ewidth=2)
    def back(c):
        for r,l,w,m,o in ((112,44,46,O2,0),(100,40,44,O,11)):
            for i,a in enumerate(np.arange(-176,-14,22)+o): scale(c.to(T(*polar(a,r),a-6)),w,l,m)
        for a,r,m in ((52,108,O2),(30,108,O2),(41,98,O),(160,100,O2)): scale(c.to(T(*polar(a,r),a)),40,34,m)
    def ring(c): ringed(c,STEEL,O2,10,O,18,3); [c(taper([polar(a,96),polar(a+2,103),polar(a-1,110)],[4,5,4]),H,2) for a in range(0,360,36)]
    def front(c):
        q=c.to(T(0,-112)); chain(c,-170,-24,126,STEEL,1.05)
        for s in (-1,1): h_=spline([(s*10,6),(s*44,2),(s*66,-22),(s*62,-58)],n=12); q(taper([tuple(v) for v in h_],[25,23,17,9,1.5]),O2,13); [line(q,[tuple(h_[k]+np.array([-s*2,-w])),tuple(h_[k]+np.array([s*2,w]))],3.4,H,1.6) for k,w in ((9,10),(15,9),(21,7))]
        [scale(q.to(T(x,10,a)),30,l,O) for x,a,l in ((-22,-44,44),(22,44,44),(-11,-20,56),(11,20,56))]; q(P_([(-24,-20),(0,-28),(24,-20)],spline([(24,-20),(22,8),(0,28)]),spline([(0,28),(-22,8),(-24,-20)])),STEEL,6); q(P_([(-16,-13),(0,-19),(16,-13)],spline([(16,-13),(14,5),(0,18)]),spline([(0,18),(-14,5),(-16,-13)])),H,7)
        z=c.to(T(0,112)); [scale(z.to(T(x,0,180+a)),30,l,O) for x,a,l in ((-16,28,38),(16,-28,38),(0,0,52))]; gem(z,24,24,STEEL,H)
    drift('WARRIOR_PROTECTION',lambda p:p(circle(0,0,5.5),H,4),RISE)
    return back,ring,front

# ------------------------------------------------------------------ Paladin
@F('PALADIN_HOLY',"Dawn over the Cathedral of Light: the rays of the Light, an open libram and prayer ribbons")
def _():
    I=S_('#6c5c50 #c8b8a4 #fbf2e0 #ffffff','smooth',.1,.8); R=S_('#4c0c24 #b03c60 #f08ca0 #ffe4e4','smooth',.1,.6); L=cry_('#b06008 #ffc030 #fff4a8 #ffffff')
    def ray(c,a,h,R_,m,m2):
        t=np.linspace(-1,1,17); o=lambda k,d:P_([polar(a-h*k,104)],[polar(a+h*k*x,R_-d-11*abs(x)**2.4) for x in t],[polar(a+h*k,104)])
        c(o(1,0),m,5); c(o(.6,8),m2,5,raise_=.4)
    def back(c):
        for i,a in enumerate(np.arange(-174,66,15)): ray(c,a,7.4,(150 if i%2 else 170)+(6 if -110<a<10 else -4),GOLD if i%2 else PALE,cry_('#4c0c28 #b03464 #f08cac #fff0f0') if i%2 else cry_('#7c4c10 #e0a838 #fff0b4 #ffffff'))
    def ring(c): ringed(c,GOLD,I,4,PALE,45,11); [orb(c.to(T(*polar(a,103))),8,GOLD,R) for a in range(45,360,90)]
    def front(c):
        q=c.to(T(0,-114)); [quill_(q.to(T(s*16,6,s*a)),l,18,I if a%2 else GOLD) for s in (-1,1) for a,l in ((95,48),(76,58),(57,62))]; q(circle(0,0,28),GOLD,6); q(circle(0,0,21),I,3); q(circle(0,0,16),L,10)
        z=c.to(T(0,112)); both(z,lambda k:(k(P_(spline([(0,-8),(-16,-18),(-40,-12)]),[(-40,18)],spline([(-40,18),(-16,12),(0,24)])),GOLD,4),k(P_(spline([(0,-10),(-16,-19),(-36,-14)]),[(-36,12)],spline([(-36,12),(-16,7),(0,18)])),I,5,eng=[[(-30,y),(-8,y-1)] for y in (-7,-1,5)],ewidth=1.8))); line(z,[(0,-12),(0,24)],6,GOLD)
    PARTS['PALADIN_HOLY']=(lambda p:(hang(p.to(T(-24,118,7)),62,20,R),hang(p.to(T(24,118,-7)),62,20,R)),(0,112),4,6)
    drift('PALADIN_HOLY',lambda p:(p(poly((0,-9),(3,-3),(9,0),(3,3),(0,9),(-3,3),(-9,0),(-3,-3)),L,3)),RISE)
    return back,ring,front
@F('PALADIN_PROTECTION',"A tower shield of the Silver Hand behind you: Truthguard and the blue of Lordaeron's knights")
def _():
    B=S_('#040a28 #123078 #2c62c4 #9cc8ff'); SV=S_('#2c3440 #8494a8 #dce6f4 #ffffff')
    out=lambda k:P_([(-126*k,-128*k)],spline([(-126*k,-128*k),(-60*k,-142*k),(0,-164*k)]),spline([(0,-164*k),(60*k,-142*k),(126*k,-128*k)]),spline([(126*k,-128*k),(140*k,-10),(104*k,104*k),(0,184*k)]),spline([(0,184*k),(-104*k,104*k),(-140*k,-10),(-126*k,-128*k)]))
    def back(c):
        c(out(1.07),GOLD,8); c(out(1),SV,5); c(out(.94),B,9)
        for s in (-1,1): c(poly((s*4,-150),(s*10,-146),(s*10,150),(s*4,160)),SV,3)
        for x,y in ((-118,-118),(118,-118),(-124,-40),(-120,40),(-70,128),(70,128)): c.to(T(x,y))(circle(0,0,7.5),GOLD,5)
    def ring(c): ringed(c,GOLD,B,8,SV,22.5,6); [gem(c.to(T(*polar(a,103),a)),12,22,GOLD,cry_('#04246c #2478e8 #90d4ff #ffffff')) for a in np.arange(22.5,360,45)]
    def front(c):
        q=c.to(T(0,-122)); q(P_([(-30,16),(-34,-18),(-17,-10),(0,-38),(17,-10),(34,-18),(30,16)]),GOLD,7); orb(q.to(T(0,2)),13,SV,cry_('#04246c #2478e8 #90d4ff #ffffff'))
        z=c.to(T(0,126)); [line(z,[(x,8),(x*1.12,-13-(3 if i in(1,2) else 0))],6.6,SV,3) for i,x in enumerate((-10.5,-3.5,3.5,10.5))]; z(blob((-15,2),(0,-2),(15,2),(13,17),(0,24),(-13,17)),SV,7); line(z,[(12,14),(21,4)],7,SV,3); z(poly((-13,22),(13,22),(16,33),(-16,33)),GOLD,4)
    drift('PALADIN_PROTECTION',lambda p:(p(poly((0,-10),(7,0),(0,10),(-7,0)),GOLD,3),p(poly((0,-5),(3.4,0),(0,5),(-3.4,0)),cry_('#2478e8 #64b4ff #c0e8ff #ffffff'),2)),RISE)
    return back,ring,front
b0,r0,f0=KEEP['PALADIN_RETRIBUTION']
@F('PALADIN_RETRIBUTION',"The wings of Avenging Wrath, and the Ashbringer pointing down at the guilty")
def _():
    L=cry_('#c86008 #ffc038 #fff4b0 #ffffff')
    def front(c):
        q=c.to(T(0,-112)); q(P_(spline([(-30,10),(-34,-16),(-18,-34),(0,-50)]),spline([(0,-50),(18,-34),(34,-16),(30,10)]),spline([(30,10),(0,24),(-30,10)])),GOLD,8); q(circle(0,-8,17),S_('#38180a #94500e #dc9c2c #fff0b8'),4); q(circle(0,-8,12.5),L,8)
        z=c.to(T(0,108,180)); blade(z,92,25,GOLD,L); z(P_([(-10,-12),(10,-12)],spline([(10,-12),(26,-14),(38,-26)]),spline([(38,-26),(34,4),(10,10)]),[(-10,10)],spline([(-10,10),(-34,4),(-38,-26)]),spline([(-38,-26),(-26,-14),(-10,-12)])),GOLD,6); orb(z.to(T(0,0)),12,GOLD,RED)
    drift('PALADIN_RETRIBUTION',lambda p:quill_(p.to(T(0,12)),26,11,GOLD),FALL)
    return b0,r0,front

# ------------------------------------------------------------------ Hunter
def feather(p,l,w,m,tip): quill_(p,l,w,m); p(P_(spline([(-w*.5,-l*.64),(-w*.34,-l*.86),(0,-l)]),spline([(0,-l),(w*.34,-l*.86),(w*.5,-l*.64)]),[(0,-l*.56)]),tip,3)
@F('HUNTER_BEASTMASTERY',"Rexxar and the Mok'Nathal: a great carved horn, laced hide, bone and eagle feathers")
def _():
    H=S_('#241206 #7c4c22 #d8a868 #fff0d0','smooth',.2,.8); TQ=S_('#04302c #148078 #54d0c0 #e0fff8')
    def back(c):
        t=np.linspace(0,1,60); a=-8-172*t; r=126+24*np.sin(t*np.pi)+14*t**3; w=46*(1-t)**.75+5; c(taper([polar(x,y) for x,y in zip(a,r)],list(w)),H,17)
        for i,x in enumerate((.10,.2,.36)): k=int(x*59); q=[polar(a[k]+d,r[k]+e*w[k]*.53) for e,d in ((-1,0),(0,1.5),(1,0))]; line(c,q,11 if i else 13,BRONZE if i!=1 else TQ,4)
        for aa in (28,46,64): feather(c.to(T(*polar(aa,104),aa-6)),58-abs(aa-46)*.5,21,RED if aa==46 else BONE,DARK)
    def ring(c):
        c(band(88,117),LEATH,11); c(band(88,94),BONE,3.3)
        for a in range(0,360,20): line(c,[polar(a-5,97),polar(a+5,115)],5,H,2); line(c,[polar(a+5,97),polar(a-5,115)],5,H,2)
        for a in range(10,360,60): orb(c.to(T(*polar(a,105))),8,BRONZE,TQ)
    def front(c):
        q=c.to(T(0,-112)); both(q,lambda k:k(P_(spline([(-6,8),(-30,2),(-42,-22),(-32,-52)]),spline([(-32,-52),(-24,-24),(-4,-14)])),BONE,8)); [acan(q.to(T(s*12,12,s*58)),40,26,BRONZE,s) for s in (-1,1)]; orb(q,23,BRONZE,TQ)
        orb(c.to(T(0,110)),18,BRONZE,TQ)
    PARTS['HUNTER_BEASTMASTERY']=(lambda p:[(line(p,[(x*.5,112),(x,136)],4,LEATH),p.to(T(x,134))(circle(0,0,5.5),TQ,4),feather(p.to(T(x,140,180-x*.5)),46,17,m,DARK)) for x,m in ((-24,BONE),(24,BONE),(0,RED))],(0,110),6,4.6)
    drift('HUNTER_BEASTMASTERY',lambda p:feather(p.to(T(0,11)),24,9,BONE,DARK),FALL[:4])
    return back,ring,front
@F('HUNTER_MARKSMANSHIP',"Thas'dorah, the Windrunner bow, cut from the mother tree of Eversong Woods")
def _():
    WW=S_('#2c2018 #846c50 #e0ccA0 #ffffff'.lower(),'grain',.2,.8); LG=S_('#3c1804 #b05c0c #f8b030 #fff4b0','smooth',.1,.7); SK=cry_('#043c50 #18a8c8 #84f0ff #ffffff')
    def back(c):
        t=np.linspace(-1,1,80); a=-78+88*t; r=134+22*np.cos(t*np.pi)*(1-abs(t))+30*np.abs(t)**5; w=11+20*(1-np.abs(t))**.9
        line(c,[polar(a[0],r[0]),polar(a[-1],r[-1])],3,S_('#6c90a0 #b8dcec #ffffff #ffffff'))
        c(taper([polar(x,y) for x,y in zip(a,r)],list(w)),WW,9)
        for s in (-1,1): c(taper([polar(x,y) for x,y in zip(a[abs(t-s*.5)<.36],r[abs(t-s*.5)<.36])],list(np.linspace(6,6,(abs(t-s*.5)<.36).sum()))),GOLD,2.6,lift=.5)
        for k in (3,14,65,76): v=c.to(T(*polar(a[k],r[k]))); orb(v,10 if k in(3,76) else 9,GOLD,SK)
        for aa,l in ((-112,50),(-94,56),(-62,56),(-44,50)): c.to(T(*polar(aa,146),aa+(34 if aa>-78 else -34)))(leaf(l,22,5),LG,8,eng=[[(0,0),(2,-l*.8)]],ewidth=2)
        for aa in (32,48): c.to(T(*polar(aa,104),aa+14))(leaf(56,25,-5),LG,9,eng=[[(0,0),(-2,-44)]],ewidth=2)
        orb(c.to(T(*polar(-78,153))),17,GOLD,SK)
    def ring(c):
        c(band(88,117),S_('#04141c #0c3c4c #1c7488 #84d8e8'),9); c(band(88,94),GOLD,3.3); c(band(111.5,118),GOLD,3.2)
        for a in range(0,360,45): c.to(T(*polar(a-9,103),a+90))(leaf(28,11,0),PALE,4); c.to(T(*polar(a+9,103),a-90))(leaf(28,11,0),PALE,4)
        for a in np.arange(0,360,45): gem(c.to(T(*polar(a,103),a)),12,20,GOLD,SK)
    def front(c):
        q=c.to(T(0,-110)); line(q,[(0,20),(0,-46)],6,WW); q(poly((0,-78),(15,-42),(0,-50),(-15,-42)),STEEL,5); [q.to(T(s*6,10,s*52))(leaf(46,22,s*4),LG,8,eng=[[(0,0),(s*2,-36)]],ewidth=2) for s in (-1,1)]; gem(q,28,34,GOLD,SK)
        z=c.to(T(0,110)); [z.to(T(s*5,0,s*128))(leaf(44,21,s*4),LG,8,eng=[[(0,0),(s*2,-34)]],ewidth=2) for s in (-1,1)]; z.to(T(0,4,180))(leaf(52,22,0),LG,8); gem(z,24,28,GOLD,SK)
    drift('HUNTER_MARKSMANSHIP',lambda p:p.to(T(0,11))(leaf(23,11,3),LG,4,eng=[[(0,0),(1,-18)]],ewidth=1.6),FALL)
    return back,ring,front
@F('HUNTER_SURVIVAL',"Talonclaw, the spear given by the eagle Ohn'ahra, with the iron trap and snare of a survivalist")
def _():
    G=S_('#0c1c08 #34581c #78a83c #e4ffa8','smooth',.2,.6); MO=S_('#141c0e #3c4c24 #748848 #d0e0a0','smooth',.3,.4); V=cry_('#1c5c04 #5cc818 #ccff60 #ffffff')
    def back(c):
        s=c.to(T(-22,22,38)); line(s,[(0,196),(0,-140)],12,WOOD); [line(s,[(-7,y+3),(7,y-3)],5,LEATH) for y in (150,160,170,-128,-118,-108)]
        s(P_(spline([(-10,-136),(-28,-158),(-20,-190),(0,-236)]),spline([(0,-236),(20,-190),(28,-158),(10,-136)])),STEEL,11); s(poly((0,-214),(5,-160),(0,-146),(-5,-160)),V,3); s.to(T(0,190,180))(poly((-8,0),(8,0),(0,-26)),STEEL,5)
        for a in np.arange(-176,-28,17): plate_(c.to(T(*polar(a,108),a)),34,30,IRON,foot=.85,belly=.35)
        c(band(110,123,-184,-26),IRON,6)
    def ring(c):
        c(band(88,117),MO,10); c(band(88,94),BRONZE,3.3); c(band(112,118),IRON,3.2)
        for a in range(0,360,15): line(c,[polar(a-4,97),polar(a+4,111)],5.4,LEATH if a%30 else G,2.4)
    def front(c):
        orb(c.to(T(*polar(-104,112))),17,IRON,V); 
        q=c.to(T(0,-112)); [feather(q.to(T(x,4,a)),l,19,m,G) for x,a,l,m in ((-10,-50,50,BONE),(10,50,50,BONE),(-5,-22,60,BRONZE),(5,22,60,BRONZE))]; orb(q,18,BRONZE,V)
        orb(c.to(T(0,110)),15,IRON,V)
    PARTS['HUNTER_SURVIVAL']=(lambda p:([p.to(T(0,124+i*12))(Shape([np.array([(6*math.cos(t)*(1 if i%2 else .45),8.5*math.sin(t)) for t in np.linspace(0,2*np.pi,24)])]),IRON,3) for i in range(4)],p.to(T(0,166))(P_(spline([(-15,-2),(-19,14),(-6,30)]),[(-9,8),(9,8)],spline([(6,30),(19,14),(15,-2)])),STEEL,5)),(0,110),7,4.4)
    drift('HUNTER_SURVIVAL',lambda p:p.to(T(0,10))(leaf(21,10,2),G,4,eng=[[(0,0),(1,-16)]],ewidth=1.6),FALL[:4])
    return back,ring,front

# ------------------------------------------------------------------ Rogue
@F('ROGUE_ASSASSINATION',"The Kingslayers: Garona's pair of daggers, on Ravenholdt leather soaked in venom")
def _():
    V=S_('#0c3c04 #34a80c #98f830 #fbffd0','smooth',.1,1); LE=S_('#060a08 #18241c #3c5444 #94b49c','smooth',.3,.6); SV=S_('#0c1410 #42564a #a4bcac #ffffff')
    def dag(p):
        p(P_(spline([(-15,4),(-24,-40),(-14,-84),(16,-122)]),spline([(16,-122),(14,-80),(15,-40),(15,4)])),V,4); p(P_(spline([(-10,4),(-17,-40),(-9,-78),(13,-110)]),spline([(13,-110),(10,-76),(10,-40),(10,4)])),SV,16)
        p(P_(spline([(-34,-16),(-22,2),(0,-3),(22,2),(34,-16)]),spline([(34,-16),(26,16),(0,12),(-26,16),(-34,-16)])),SV,5); grip_(p.to(T(0,10)),30,11,LE,V,SV); orb(p.to(T(0,3)),9,SV,V)
    def back(c): lame(c,-176,-20,110,136,LE,SV,6); lame(c,18,62,110,136,LE,SV,2); dag(c.to(T(-118,-6,-14))); dag(c.to(T(-50,106,-128))); 0
    def ring(c):
        ringed(c,SV,LE,6,S_('#030504 #0f1612 #28382e #7c9884'),30,8); [c(taper([polar(a-19,103),polar(a,105),polar(a+19,103)],[2,6,2]),V,2.4,lift=.3) for a in range(0,360,60)]
        for a in range(30,360,60): c(band(93,113,a-5,a+5),SV,4)
    def front(c):
        for a,l in ((-150,17),(-128,12),(140,13),(118,18)): x,y=polar(a,117); c(P_(spline([(x-5,y-7),(x-5,y+l*.5),(x,y+l+4)]),spline([(x,y+l+4),(x+5,y+l*.5),(x+5,y-7)])),V,4)
        q=c.to(T(0,-112)); both(q,lambda k:k(P_(spline([(0,14),(-26,10),(-40,-10),(-34,-34)]),spline([(-34,-34),(-22,-14),(0,-10)])),LE,7)); q(P_(spline([(-7,-42),(-7,-22),(-20,-6),(-16,16),(0,22)]),spline([(0,22),(16,16),(20,-6),(7,-22),(7,-42)])),SV,5); q(P_(spline([(-13,-1),(-12,12),(0,17)]),spline([(0,17),(12,12),(13,-1)])),V,6); q(poly((-9,-40),(9,-40),(8,-48),(-8,-48)),BRONZE,3)
    drift('ROGUE_ASSASSINATION',lambda p:(p(P_(spline([(0,-13),(-7,1),(0,9)]),spline([(0,9),(7,1),(0,-13)])),V,4)),[(-101,84,0,62,0,3.4,0),(-92,98,0,54,0,3.8,1.6),(-150,40,0,64,0,4,2.4),(76,100,0,56,0,3.6,.8),(103,62,0,0,0,3.6,9),(-28,120,0,52,0,3.6,2.8)][:4]+[(-28,120,0,52,0,3.6,2.8)])
    return back,ring,front
@F('ROGUE_COMBAT',"The Dreadblades of a cursed pirate captain: a ship's wheel, cutlasses and Bloodsail red")
def _():
    WD=S_('#1c0c04 #64340f #b0702c #f4c888','grain',.35,.6)
    def cut(p,s=1):
        p(P_(spline([(-13*s,4),(-20*s,-50),(-10*s,-104),(26*s,-140)]),spline([(26*s,-140),(20*s,-96),(14*s,-48),(13*s,4)])),STEEL,20); p(taper([(-9*s,2),(-14*s,-50),(-5*s,-98),(16*s,-126)],[2.4,3,3,1]),S_('#2c2440 #6c4ca0 #b494f0 #ffffff'),1.6,lift=.4)
        p(P_(spline([(-24*s,-3),(0,-9),(24*s,-3)]),spline([(24*s,-3),(30*s,22),(9*s,44)]),spline([(9*s,44),(20*s,20),(14*s,8)]),spline([(14*s,8),(0,3),(-24*s,8)])),GOLD,5); grip_(p.to(T(0,6)),30,11,LEATH,GOLD,GOLD)
    def back(c):
        for a in range(-180,180,30):
            if a in (60,90,120,-90): continue
            q=c.to(T(*polar(a,112),a)); q(poly((-7,6),(-6,-14),(6,-14),(7,6)),WD,5); q(P_(spline([(-5,-14),(-11,-30),(-6,-46),(0,-49)]),spline([(0,-49),(6,-46),(11,-30),(5,-14)])),WD,8); q(poly((-8,-10),(8,-10),(8,-16),(-8,-16)),GOLD,3)
    def ring(c):
        c(band(88,121),WD,11); c(band(88,94),GOLD,3.3); c(band(115,122),GOLD,3.2)
        for a in range(0,360,30): c(band(95,114,a-4,a+4),GOLD,3.4); 
        for a in range(15,360,30): c.to(T(*polar(a,104.5)))(circle(0,0,4.6),GOLD,3)
    def front(c):
        chain(c,-172,-108,126,GOLD,1.05); cut(c.to(T(-142,44,6,1.08)))
        for a,r_ in ((-166,136),(-158,142),(-150,137),(-154,130),(-143,142)): q=c.to(T(*polar(a,r_))); q(circle(0,0,8.5),GOLD,2.4); q(circle(0,0,5),BRONZE,2,raise_=.4)
        q=c.to(T(0,-114)); q(P_(spline([(-42,4),(-30,-26),(0,-40)]),spline([(0,-40),(30,-26),(42,4)]),spline([(42,4),(0,-10),(-42,4)])),RED,9); q(P_(spline([(-42,8),(0,-8),(42,8)]),spline([(42,8),(0,8),(-42,8)])),GOLD,3); orb(q.to(T(0,-12)),15,GOLD,cry_('#2c1450 #7c3cd0 #d0a0ff #ffffff'))
        q=c.to(T(0,112)); orb(q,17,GOLD,GOLD)
    PARTS['ROGUE_COMBAT']=(lambda p:(hang(p.to(T(-9,114,12)),68,26,RED),hang(p.to(T(11,114,-9)),80,28,S_('#1c0208 #6c0a14 #b0242c #f49484','smooth',.1,.6))),(0,112),7,3.8)
    drift('ROGUE_COMBAT',lambda p:(p(circle(0,0,9.5),GOLD,3),p(circle(0,0,5),S_('#38180a #94500e #dc9c2c #fff0b8'),2)),FALL[:4])
    return back,ring,front
@F('ROGUE_SUBTLETY',"Shadows that close around you and the crimson edge of the Fangs of the Devourer")
def _():
    K=S_('#050409 #18141f #3e3450 #9c8cc0','smooth',.2,.8); K2=S_('#030306 #100d17 #2a2438 #706094','smooth',.2,.6); C=S_('#2c0206 #a80c18 #f43438 #ffc4b8'); SV=S_('#0a0a10 #30303e #80809a #f4f0ff'); R=cry_('#3c0004 #c01420 #ff5048 #ffe8e0')
    pr=((0,.15,.45,.8,1),(.35,.8,1,.55,.03))
    def back(c):
        for a0,a1,r1,w in ((40,-86,172,46),(-30,-140,178,52),(-86,-190,166,48),(-140,-236,150,38)): swoop(c,a0,a1,104,r1,w,K2,p=1.5,prof=pr)
        for a0,a1,r1,w in ((14,-60,146,26),(-52,-118,150,30),(-104,-168,146,28),(22,74,144,24)): swoop(c,a0,a1,106,r1,w,K,p=1.4,prof=pr)
        for a0,a1,r1 in ((-10,-72,154),(-66,-126,160),(-116,-172,152)): swoop(c,a0,a1,112,r1,7,C,p=1.5,prof=pr)
    def ring(c): ringed(c,SV,K2,4,K,45,4); [c(taper([polar(a-28,103),polar(a,103),polar(a+28,103)],[1,6,1]),C,2.4,lift=.5) for a in (0,90,180,270)]
    def fang(p): p(P_(spline([(-13,6),(-20,-34),(-8,-70),(16,-96)]),spline([(16,-96),(11,-60),(12,-30),(12,6)])),C,4); p(P_(spline([(-6,6),(-11,-34),(-2,-64),(14,-86)]),spline([(14,-86),(8,-58),(8,-30),(8,6)])),SV,6)
    def front(c):
        q=c.to(T(0,-116))
        for s_ in (-1,1):
            k=q.to(T(-s_*50,24,s_*60)); k(P_([(-9,-4),(-9,-30),(-14,-34),(-9,-44),(-14,-50),(-8,-60)],spline([(-8,-60),(-5,-88),(6,-112)]),spline([(6,-112),(10,-80),(9,-40),(9,-4)])),C,4); k(P_([(-3,-4),(-3,-62)],spline([(-3,-62),(0,-86),(5,-103)]),spline([(5,-103),(8,-76),(8,-4)])),SV,8)
            k(P_(spline([(-20,-10),(0,-6),(20,-10)]),spline([(20,-10),(13,5),(0,2),(-13,5),(-20,-10)])),SV,4); grip_(k.to(T(0,2)),22,9,K2,C,SV)
        q(poly((0,-34),(21,-4),(0,28),(-21,-4)),SV,6); q(poly((0,-24),(14,-3),(0,18),(-14,-3)),R,8)
        z=c.to(T(0,112)); both(z,lambda k:k(P_(spline([(0,-9),(22,-10),(42,-22)]),spline([(42,-22),(28,6),(0,12)])),SV,6)); z(poly((-7,4),(7,4),(5,36),(0,60),(-5,36)),C,5); z(poly((0,-15),(11,0),(0,15),(-11,0)),R,6)
    drift('ROGUE_SUBTLETY',lambda p:p(taper([(-24,8),(-12,-3),(2,-4),(14,4),(25,-5)],[2,10,15,10,2]),S_('#08070c #16131d #2c2638 #4c4460','smooth',.1,.2),7),[(x,y,dx,dy,s*.3,t+1,d) for x,y,dx,dy,s,t,d in RISE[:5]])
    return back,ring,front

# ------------------------------------------------------------------ Priest
@F('PRIEST_DISCIPLINE',"Light and shadow in balance: a silver halo, half sun and half violet moon, and Light's Wrath")
def _():
    SV=S_('#343040 #9490a8 #e8e4f4 #ffffff'); WH=S_('#6c6480 #c0b8d0 #fbf8ff #ffffff','smooth',.1,.7); V=S_('#1c0c3c #5434a0 #9c78e4 #f0e4ff'); A=cry_('#2c1460 #7c50d8 #ccb0ff #ffffff')
    def back(c):
        c(band(140,150,-196,60),SV,5); c(band(128,133,-190,54),V,2.6)
        for i,a in enumerate(range(-180,61,20)):
            line(c,[polar(a,114),polar(a,142)],5,SV)
            q=c.to(T(*polar(a,146),a)); (q(poly((0,-26),(9,0),(0,13),(-9,0)),WH if i%2 else V,4) if not i%3==1 else orb(q,11,SV,A))
    def ring(c): ringed(c,SV,V,8,WH,0,5); [c.to(T(*polar(a,103),a))(poly((0,-11),(6,0),(0,11),(-6,0)),A,3.4) for a in range(0,360,45)]
    def front(c):
        q=c.to(T(0,-118)); 
        for s,m in ((-1,WH),(1,V)): t=np.linspace(-90,90,40); q(P_([(s*34*math.cos(math.radians(a)),34*math.sin(math.radians(a))) for a in t],[(s*14*math.cos(math.radians(a)),6+(26)*math.sin(math.radians(a))*.98-3) for a in t[::-1]]),m,7)
        q(poly((0,-50),(8,-8),(0,40),(-8,-8)),SV,5); orb(q,13,SV,A)
        z=c.to(T(0,114)); z(P_([(-24,-14),(24,-14)],spline([(24,-14),(22,12),(0,34)]),spline([(0,34),(-22,12),(-24,-14)])),SV,6); z(P_([(-16,-8),(0,-8),(0,24)],spline([(0,24),(-15,8),(-16,-8)])),WH,5); z(P_([(16,-8),(0,-8),(0,24)],spline([(0,24),(15,8),(16,-8)])),V,5)
    PARTS['PRIEST_DISCIPLINE']=(lambda p:(hang(p.to(T(-20,122,8)),58,17,WH),hang(p.to(T(20,122,-8)),58,17,V)),(0,114),4,6)
    drift('PRIEST_DISCIPLINE',lambda p:p(poly((0,-9),(5,0),(0,9),(-5,0)),A,3),RISE)
    return back,ring,front
@F('PRIEST_HOLY',"T'uure, Beacon of the Naaru: shards of living Light that float around you without touching")
def _():
    N=S_('#7c4c10 #e0a030 #fff0a8 #ffffff'); W=S_('#6c6454 #d4ccb8 #fffcf0 #ffffff','smooth',.1,.9); L=cry_('#b07018 #ffd050 #fffbd0 #ffffff')
    def sh(p,l,w): p(poly((0,-l*.5),(w*.5,-l*.08),(0,l*.5),(-w*.5,-l*.08)),N,3.4); p(poly((0,-l*.4),(w*.36,-l*.07),(0,l*.36)),W,4); p(poly((0,-l*.4),(-w*.36,-l*.07),(0,l*.36)),L,4)
    def back(c):
        for a,r,l,w in ((-150,148,58,24),(-127,154,44,19),(-106,160,72,28),(-82,162,50,21),(-60,164,82,31),(-37,158,54,22),(38,154,54,22),(58,142,38,17),(158,144,42,18)): sh(c.to(T(*polar(a,r),a+180 if a<-140 or a>150 else a)),l,w)
        c(band(122,127,-168,-22),PALE,2.6); c(band(122,127,20,62),PALE,2.6)
        for i,a in enumerate(range(-172,-10,11)): quill_(c.to(T(*polar(a,104),a+16)),34+14*math.sin((a+172)/162*np.pi),17,PALE if i%2 else W)
        for i,a in enumerate((26,38,50,62)): quill_(c.to(T(*polar(a,104),a-14)),36,17,PALE if i%2 else W)
    def ring(c): ringed(c,GOLD,W,6,PALE,0,8); [sh(c.to(T(*polar(a,103),a+90)),27,12) for a in range(0,360,60)]
    def front(c):
        q=c.to(T(0,-126)); [quill_(q.to(T(s*10,16,s*a)),l,17,W if a%2 else GOLD) for s in (-1,1) for a,l in ((85,50),(68,56),(51,54))]; both(q,lambda k:(k(P_(spline([(-4,18),(-28,6),(-40,-18),(-34,-50)]),spline([(-34,-50),(-24,-20),(-4,0)])),N,6),k(P_(spline([(-8,12),(-26,2),(-36,-18),(-34,-38)]),spline([(-34,-38),(-26,-18),(-8,4)])),W,4,raise_=.3))); sh(q.to(T(0,-14)),78,30); orb(q.to(T(0,14)),11,GOLD,L)
        z=c.to(T(0,114)); sh(z.to(T(0,20,180)),66,26); [sh(z.to(T(s*24,8,180-s*14)),40,17) for s in (-1,1)]
    drift('PRIEST_HOLY',lambda p:sh(p,25,11),[(x,y,dx*.6,dy*.7,0,t+1.5,d) for x,y,dx,dy,s,t,d in RISE])
    return back,ring,front
@F('PRIEST_SHADOW',"The Void around Xal'atath, blade of the Black Empire: slow whirls of shadow and dark crystal")
def _():
    V=S_('#0a0418 #2c1258 #6430b4 #d0a4ff','smooth',.2,.9); V2=S_('#06020e #180a34 #3c1c74 #9468d8','smooth',.2,.7); C=cry_('#3c0858 #a828e0 #f090ff #ffffff'); K=S_('#040208 #0f0a1a #2a2040 #7c68a8')
    pr=((0,.15,.45,.8,1),(.5,.9,1,.6,.1))
    def back(c):
        for a0,a1,r1,w in ((36,-64,154,40),(-40,-140,160,44),(-110,-210,150,38)): swoop(c,a0,a1,104,r1,w,V2,p=1.5,prof=pr)
        for a,r,R,w,s in ((-62,146,30,17,1),(-104,150,34,18,1),(-146,144,28,16,1),(-24,136,22,13,1),(50,134,24,14,-1)): x,y=polar(a,r); curl(c,x,y,R,w,V,s,1.3,math.radians(a+90))
    def ring(c): 
        ringed(c,V,K,3,V2,0,4)
        for a in range(0,360,40): c(taper([polar(a-14,110),polar(a,97),polar(a+16,109)],[2,7,2]),V,3)
        for a in range(20,360,40): gem(c.to(T(*polar(a,105),a)),11,18,K,C)
    def front(c):
        q=c.to(T(0,-114)); [shard(q.to(T(x,8,a)),l,w,m) for x,a,l,w,m in ((-22,-40,50,20,V2),(22,40,50,20,V2),(-12,-18,66,22,V),(12,18,66,22,V))]; q(circle(0,-4,22),V,6); q(circle(0,-4,16),S_('#000000 #030106 #0a0614 #4c3478'),6); t=np.linspace(0,1,30); q(taper([(13.5*math.cos(1+4*x)*(1-.5*x),-4+13.5*math.sin(1+4*x)*(1-.5*x)) for x in t],list(5*(1-t)+1)),C,2,lift=.2)
        z=c.to(T(0,112)); z(P_(spline([(-12,4),(-14,30),(-4,54),(12,76)]),spline([(12,76),(10,48),(12,28),(12,4)])),C,5); z(P_(spline([(-30,-12),(0,-6),(30,-12)]),spline([(30,-12),(20,12),(0,14),(-20,12),(-30,-12)])),V,6); z(circle(0,2,8),C,5)
    drift('PRIEST_SHADOW',lambda p:curl(p,0,0,15,8,V,1,1.3),[(x,y,dx,dy*.8,-150,t+1.5,d) for x,y,dx,dy,s,t,d in RISE[:5]])
    return back,ring,front

# ------------------------------------------------------------------ Shaman
@F('SHAMAN_ELEMENTAL',"The Fist of Ra-den, storm keeper of the titans: floating stone, held together by lightning")
def _():
    ST=S_('#0c1220 #34445c #74889c #d8e8f4','hammer',.5,.4); Z=S_('#0c58b8 #38b4ff #c0f0ff #ffffff'); B=S_('#2c1808 #8c5c1c #e0a848 #fff4c4')
    def rock(p,w,h,i): p(poly(*[(-x*w if i%2 else x*w,y*h) for x,y in ((-.52,.16),(-.42,-.22),(-.1,-.56),(.26,-.4),(.54,-.02),(.3,.44),(-.18,.5))]),ST,8)
    def bolt(p,pts,w): p(poly(*[(x,y) for x,y in pts]),Z,w)
    def zig(c,a0,a1,r,w=8,n=7,amp=9): q=[polar(a0+(a1-a0)*i/n,r+(amp if i%2 else -amp)*(0 if i in(0,n) else 1)) for i in range(n+1)]; c(taper([tuple(v) for v in q],[2]+[w]*(n-1)+[1.5],n=1) ,Z,2.6)
    def back(c):
        zig(c,-168,-96,138); zig(c,-96,-22,142); zig(c,20,62,130,7,4)
        for i,(a,r,w,h) in enumerate(((-156,144,42,36),(-126,154,50,44),(-94,152,38,34),(-64,160,56,48),(-34,150,40,36),(34,142,44,36),(58,136,28,24),(158,140,32,26))): rock(c.to(T(*polar(a,r),a+20*(i%3))),w,h,i)
    def ring(c):
        c(band(88,117),S_('#081428 #18345c #30609c #90c8f8'),8); 
        for a in range(0,360,45): c(band(91,118,a+4,a+41),ST,7); 
        for a in range(0,360,45): c(taper([polar(a-1,94),polar(a+3,101),polar(a-3,107),polar(a+1,117)],[3,5,5,3],n=1),Z,2)
        c(band(88,93.6),B,3)
    def front(c):
        q=c.to(T(0,-114)); [q.to(T(x,10,a))(poly((-12,8),(-13,-l*.7),(0,-l),(13,-l*.7),(12,8)),B,6) for x,a,l in ((-26,-30,38),(26,30,38),(0,0,50))]; q(P_([(-30,-12),(30,-12),(36,6),(22,22),(-22,22),(-36,6)]),B,7); q(poly((7,-20),(-9,4),(-1,4),(-7,24),(11,-2),(2,-2)),Z,2.6)
        z=c.to(T(0,112)); z(poly((-22,-12),(22,-12),(16,14),(0,26),(-16,14)),B,7); gem(z.to(T(0,2)),18,24,ST,Z)
    drift('SHAMAN_ELEMENTAL',lambda p:p(poly((6,-20),(-8,2),(-1,2),(-6,20),(9,-4),(1,-4)),Z,2.6),[(-150,-46,-3,12,0,1.8,0),(-134,60,-3,10,0,2,1.6),(-90,-124,-2,9,0,1.8,2.9),(74,-128,3,9,0,2,.8),(-92,118,-2,10,0,1.8,3.8)])
    return back,ring,front
@F('SHAMAN_ENHANCEMENT',"The Doomhammer of Orgrim and Thrall, with Frostwolf blue and the wind that drives it")
def _():
    BS=S_('#06070a #1c2028 #484e5c #b0b8c8','hammer',.3,.9); W=S_('#0c3450 #2c88b0 #84dcf4 #ffffff','smooth',.1,.6); FB=S_('#081838 #1c4488 #3c80d0 #b4dcff','smooth',.2,.5); M=S_('#8c2c04 #f07c14 #ffd060 #ffffff')
    def back(c):
        s=c.to(T(0,0,-44)); line(s,[(0,176),(0,-120)],15,WOOD); [line(s,[(-8.5,y+4),(8.5,y-4)],6,LEATH) for y in range(122,172,9)]; s.to(T(0,178))(circle(0,0,12),BRONZE,6)
        for a0,a1,r1,w in ((-88,-150,160,17),(-108,-186,148,15),(-70,-116,166,13)): swoop(c,a0,a1,112,r1,w,W,p=1.2)
        for a in (28,46,64): plate_(c.to(T(*polar(a,102),a)),34,30,BRONZE,foot=.8)
    def ring(c):
        ringed(c,BRONZE,LEATH,8,FB,22.5,7)
        for a in np.arange(22.5,360,45): c(band(92,114,a-5,a+5),BS,5); c.to(T(*polar(a,103),a))(poly((0,-6),(4.5,0),(0,6),(-4.5,0)),M,2.4)
    def front(c):
        chain(c,-172,-66,127,IRON,1.0); q=c.to(T(0,-112)); [acan(q.to(T(s*8,10,s*30)),46,28,BRONZE,s) for s in (-1,1)]; orb(q,20,BRONZE,cry_('#0c2c5c #2c88e0 #8cdcff #ffffff')); s=c.to(T(*polar(-44,148),-44,1.08)); s(P_([(-56,-26),(-46,-34),(46,-34),(56,-26),(56,26),(46,34),(-46,34),(-56,26)]),BS,13); [s(poly((x-7,-37),(x+7,-37),(x+7,37),(x-7,37)),BRONZE,4) for x in (-32,32)]; s(poly((0,-17),(14,0),(0,17),(-14,0)),BRONZE,4); s(poly((0,-11),(9,0),(0,11),(-9,0)),M,4)
        [s(poly((x*48-4,-18),(x*48+4,-10),(x*48-3,2),(x*48+4,18),(x*48-1,2),(x*48+1,-9)),M,1.6) for x in (-1,1)]
        orb(c.to(T(0,110)),17,BRONZE,M)
    PARTS['SHAMAN_ENHANCEMENT']=(lambda p:[(line(p,[(x*.5,112),(x,134)],4,LEATH),p.to(T(x,133))(circle(0,0,5),BRONZE,3),quill_(p.to(T(x,138,180-x*.5)),46,16,m)) for x,m in ((-22,FB),(22,FB),(0,BONE))],(0,110),7,4.2)
    drift('SHAMAN_ENHANCEMENT',lambda p:p(taper([(-24,7),(-10,2),(4,-5),(16,-4),(20,3),(14,6)],[1,4,6,5,4,1]),W,2.6),[(-104,-4+y,-40,-26,0,3.6,d) for y,d in ((0,0),(56,1.4),(-20,2.6))]+[(-60,112,-34,40,0,4,2)])
    return back,ring,front
@F('SHAMAN_RESTORATION',"Sharas'dal, the Scepter of Tides: a breaking wave, coral and pearls")
def _():
    A=S_('#02303c #0c7c90 #3cd0dc #e0ffff'); A2=S_('#021c30 #084c74 #1c8cb8 #90e4ff'); FO=S_('#4c98a8 #b4e8ec #ffffff #ffffff','smooth',.1,.6); CO=S_('#5c1408 #d04c2c #ff9870 #ffece0','smooth',.2,.6); PE=S_('#6c7488 #c8d0e4 #ffffff #ffffff')
    pr=((0,.2,.5,.8,1),(.3,.8,1,.7,.3))
    def back(c):
        for a0,a1,r1,w,m in ((-184,-52,160,56,A2),(-204,-96,150,46,A),(-150,-20,146,44,A),(74,20,140,34,A2)): swoop(c,a0,a1,102,r1,w,m,p=1.3,prof=pr)
        for a,r,R,w,s in ((-44,158,31,17,1),(-90,152,27,15,1),(-14,146,21,12,1),(17,138,19,11,-1)): x,y=polar(a,r); curl(c,x,y,R,w,A,s,1.2,math.radians(a+(180 if s>0 else 0))); curl(c,x,y,R+3,6,FO,s,.62,math.radians(a+(180 if s>0 else 0)))
        for a0,a1,r in ((-170,-62,143),(-140,-34,127)): c(taper(arc(a0,a1,r),[1]+[4]*38+[1]),FO,1.8,lift=.3)
    def ring(c):
        c(band(88,117),A2,9); c(band(88,94),PALE,3.3); 
        for ph,m in ((0,A),(180,FO)): c(taper([polar(t,104+5*math.sin(math.radians(t*8+ph))) for t in np.linspace(0,360,181)],[7 if ph==0 else 4]*181,n=2),m,3)
        for a in range(0,360,45): c.to(T(*polar(a,104)))(circle(0,0,6.5),PE,5)
    def front(c):
        q=c.to(T(0,-112)); 
        for s in (-1,1): [line(q,pts,w,CO) for pts,w in (([(s*4,8),(s*22,-14),(s*30,-44)],9),([(s*20,-12),(s*40,-22),(s*46,-36)],7),([(s*12,-2),(s*12,-34),(s*17,-54)],7))]; [q.to(T(*v))(circle(0,0,4.6),CO,4) for v in ((s*30,-46),(s*46,-38),(s*17,-56))]
        orb(q.to(T(0,-4)),23,PALE,PE)
        z=c.to(T(0,112)); [z.to(T(0,0,180+a))(P_(spline([(-5,0),(-13,-l*.7),(0,-l)]),spline([(0,-l),(13,-l*.7),(5,0)])),PALE if a%2 else FO,6) for a,l in ((-61,36),(61,36),(-32,44),(32,44),(0,48))]; z(circle(0,0,11),PE,8)
    drift('SHAMAN_RESTORATION',lambda p:(p(circle(0,0,9),S_('#0c5c74 #2ca8c0 #84e4f0 #e8ffff','smooth',.1,.5),4),p(circle(-3,-3,2.8),FO,2)),RISE)
    return back,ring,front

# ------------------------------------------------------------------ Mage
@F('MAGE_ARCANE',"Dalaran and the Kirin Tor: floating violet spires and turning rings of runes around Aluneth's crystal")
def _():
    V=S_('#180838 #4c24a0 #9464ec #f0dcff'); V2=S_('#0c0424 #281058 #5830a8 #b890f8'); SV=S_('#3c3854 #9c98bc #ecebff #ffffff'); A=cry_('#5c1490 #c050f8 #f8b8ff #ffffff')
    def spire(p,l,w):
        p(poly((-w*.36,6),(-w*.3,-l*.52),(w*.3,-l*.52),(w*.36,6)),SV,5); p(poly((-w*.52,-l*.46),(0,-l),(w*.52,-l*.46),(0,-l*.38)),V,w*.24); p(poly((-w*.46,4),(w*.46,4),(w*.2,16),(0,26),(-w*.2,16)),V2,5); p(circle(0,-l*.24,w*.13),A,3); 
    def back(c):
        for el,rot,m in ((.42,-38,V),(.42,38,GOLD)):
            t=np.linspace(0,1,70); R=math.radians(rot); L=(-262,-28) if rot<0 else (-332,-82) 
            q=[polar(v,138+22*math.cos(math.radians(2*(v-rot-(-90 if rot<0 else 90))))) for v in L[0]+(L[1]-L[0])*t] if 0 else [polar(v,(150 if m is V else 132)) for v in ((-188+236*t) if m is V else (-176+226*t))]
            line(c,q,6,m); [orb(c.to(T(*v)),9,m,A) for v in (q[0],q[-1])]
        for a,r,l,w in ((-116,140,60,25),(-86,142,84,33),(-56,144,98,38),(-30,136,72,30),(36,134,70,30),(-142,138,46,22)): x,y=polar(a,r); spire(c.to(T(x,y+l*.35,0)),l,w)
    def ring(c):
        ringed(c,GOLD,V2,12,V,0,3)
        for i,a in enumerate(range(15,360,30)): q=c.to(T(*polar(a,103),a)); [line(q,s,2.6,S_('#c070ff #e8b0ff #ffffff #ffffff'),1) for s in (([(-4,-6),(4,0),(-4,6)],),([(0,-7),(0,7)],[(-4,-3),(4,3)]),([(-4,6),(0,-7),(4,6)],),([(-4,-6),(-4,6)],[(-4,0),(4,-6)]))[i%4]]
    def front(c):
        q=c.to(T(0,-116)); q(P_(spline([(-46,0),(-22,-24),(0,-30)]),spline([(0,-30),(22,-24),(46,0)]),spline([(46,0),(22,20),(0,26)]),spline([(0,26),(-22,20),(-46,0)])),GOLD,6); q(P_(spline([(-34,0),(-16,-16),(0,-21)]),spline([(0,-21),(16,-16),(34,0)]),spline([(34,0),(16,14),(0,18)]),spline([(0,18),(-16,14),(-34,0)])),SV,5); q(circle(0,-2,14),V2,4); q(poly((0,-17),(8,-2),(0,13),(-8,-2)),A,5)
        [q(poly((x-5,-24+abs(x)*.3),(x*1.35,-48+abs(x)*.5),(x+5,-24+abs(x)*.3)),GOLD,4) for x in (-22,0,22)]
        z=c.to(T(0,112)); z(poly((0,-20),(17,2),(0,58),(-17,2)),GOLD,5); z(poly((0,-12),(11,3),(0,46),(-11,3)),A,7)
    drift('MAGE_ARCANE',lambda p:(p(poly((0,-14),(7,-3),(0,14),(-7,-3)),A,4)),[(x,y,dx,dy*.8,60,t+1,d) for x,y,dx,dy,s,t,d in RISE])
    return back,ring,front
@F('MAGE_FIRE',"Felo'melorn, Flamestrike of the Sunstriders: phoenix plumes that burn from gold to crimson")
def _():
    Y=S_('#b04c04 #ffa818 #fff080 #ffffff'); O=S_('#7c1804 #f05c0c #ffb83c #fff4c0','smooth',.1,.7); R=S_('#3c0406 #a81810 #ec4820 #ffb880','smooth',.1,.7)
    def fl(p,l,w,m,s=1): p(P_(spline([(-w*.36*s,8),(-w*.66*s,-l*.3),(-w*.3*s,-l*.64),(w*.5*s,-l)]),spline([(w*.5*s,-l),(w*.22*s,-l*.62),(w*.6*s,-l*.26),(w*.36*s,8)])),m,w*.36)
    def back(c):
        A=np.arange(-176,-14,18)
        for i,a in enumerate(A): fl(c.to(T(*polar(a,100),a+10)),66+30*math.sin((i+1)/10*np.pi),40,R)
        for i,a in enumerate(A+9): fl(c.to(T(*polar(a,100),a+12)),48+24*math.sin((i+1)/10*np.pi),33,O)
        for i,a in enumerate(A+3): fl(c.to(T(*polar(a,100),a+14)),32+14*math.sin((i+1)/10*np.pi),25,Y)
        for a,l,w,m in ((62,44,32,R),(42,62,36,R),(24,56,32,R),(52,40,27,O),(33,44,28,O),(43,28,20,Y)): fl(c.to(T(*polar(a,100),a-10)),l,w,m,-1)
        for a,l,w,m in ((160,40,30,R),(142,34,26,R),(151,28,22,O)): fl(c.to(T(*polar(a,100),a)),l,w,m,-1)
    def ring(c): ringed(c,GOLD,RED,6,S_('#24020a #78101a #c02c2c #ff9c80'),30,8); [c.to(T(*polar(a+s*8,103),a+s*90))(leaf(30,13,0),GOLD,4) for a in range(30,360,60) for s in (-1,1)]; [orb(c.to(T(*polar(a,103))),8,GOLD,Y) for a in range(30,360,60)]
    def front(c):
        q=c.to(T(0,-112)); [fl(q.to(T(s*x,6,s*a)),l,w,m,s) for x,a,l,w,m in ((14,46,50,22,GOLD),(8,22,64,22,GOLD)) for s in (-1,1)]; q(poly((0,-76),(12,-24),(0,24),(-12,-24)),GOLD,6); [quill_(q.to(T(s*12,6,s*a)),l,17,GOLD if a%2 else R) for s in (-1,1) for a,l in ((97,46),(80,54),(63,56))]; orb(q.to(T(0,-4)),21,GOLD,cry_('#7c1404 #f04c10 #ffc050 #ffffff'))
        z=c.to(T(0,110)); [fl(z.to(T(s*8,0,180-s*24)),44,18,GOLD,-s) for s in (-1,1)]; z(poly((0,-14),(12,4),(0,58),(-12,4)),GOLD,6); z(poly((0,-7),(7,4),(0,40),(-7,4)),cry_('#7c1404 #f04c10 #ffc050 #ffffff'),4)
    drift('MAGE_FIRE',lambda p:fl(p.to(T(0,10)),24,12,O),RISE)
    return back,ring,front
b1,r1,f1=KEEP['MAGE_FROST']
@F('MAGE_FROST',"Ebonchill, the staff of Alodi: a crown of ice that grew around you")
def _():
    I=S_('#3c98d0 #a8e4ff #ffffff #ffffff')
    def fl(p): [(line(p,[(0,0),tuple(12*np.array(polar(a,1)))],2.8,I,1.2),[line(p,[tuple(7*np.array(polar(a,1))),tuple(7*np.array(polar(a,1))+4.5*np.array(polar(a+s*50,1)))],2.2,I,1) for s in (-1,1)]) for a in range(0,360,60)]
    drift('MAGE_FROST',fl,FALL)
    return b1,r1,f1

# ------------------------------------------------------------------ Warlock
@F('WARLOCK_AFFLICTION',"Ulthalesh, the Deadwind Harvester: the scythe of Deadwind Pass and the souls it has taken")
def _():
    K=S_('#07040c #1f132c #46305c #a888cc','smooth',.2,.9); V=S_('#160426 #481078 #8430c4 #e4b0ff'); SO=S_('#1c5c50 #54c8a4 #c0ffe4 #ffffff','smooth',.1,.6); BL=S_('#100a1c #443458 #9880b8 #fbf0ff'); GN=S_('#241408 #5c3c24 #94703c #e0c08c','grain',.4,.5)
    def back(c):
        q=spline([(-128,166),(-150,96),(-142,20),(-158,-60),(-128,-128)],n=16); c(taper([tuple(v) for v in q],[12]*len(q)),GN,5)
        [line(c,[(x-8,y+3),(x+8,y-3)],6,V) for x,y in ((-151,82),(-150,70),(-147,58))]
        t=np.linspace(0,1,60); o=[polar(-52+108*x,176+14*math.sin(x*np.pi)-14*x) for x in t]; i=[polar(-46+102*x,(136+18*math.sin(x*np.pi))*(1-x)+162*x) for x in t]
        c(P_(o,i[::-1]),V,6); i2=[polar(-48+98*x,(152+16*math.sin(x*np.pi))*(1-x)+168*x) for x in t]; o2=[polar(-50+100*x,171+13*math.sin(x*np.pi)-9*x) for x in t]; c(P_(o2,i2[::-1]),BL,6)
        for a,l in ((-150,40),(-168,46),(172,40),(154,34)): c.to(T(*polar(a,100),a-10))(leaf(l+14,26,6),K,9)
        for a,l in ((-118,34),(-98,38)): c.to(T(*polar(a,100),a-16))(leaf(l,22,6),K,8)
    def ring(c): ringed(c,V,K,5,S_('#0c0614 #2a1240 #54247c #b878e8'),36,6); [c(taper([polar(a-24,106),polar(a-10,99),polar(a+6,107),polar(a+24,100)],[1,5,5,1]),K,2.6,lift=.4) for a in range(0,360,72)]; [gem(c.to(T(*polar(a,103),a)),13,22,K,SO) for a in range(36,360,72)]
    def front(c):
        chain(c,-176,-96,125,BL,1); q=c.to(T(-128,-128)); orb(q,19,BL,SO)
        q=c.to(T(0,-110)); both(q,lambda k:k(P_(spline([(0,16),(-26,12),(-38,-4),(-34,-26)]),spline([(-34,-26),(-22,-10),(0,-8)])),K,7)); gem(q.to(T(0,0)),30,40,V,SO)
        orb(c.to(T(0,110)),15,V,SO)
    PARTS['WARLOCK_AFFLICTION']=(lambda p:([p.to(T(0,124+i*9))(circle(0,0,3.4),BL,2.4) for i in range(3)],p(poly((-13,150),(0,140),(13,150)),V,4),p(poly((-11,151),(11,151),(13,178),(-13,178)),K,3),p(poly((-7,154),(7,154),(8,175),(-8,175)),SO,5),line(p,[(0,152),(0,177)],3,K),p(poly((-15,177),(15,177),(0,192)),V,4)),(0,110),7,4.8)
    drift('WARLOCK_AFFLICTION',lambda p:(p(P_(spline([(0,14),(-9,4),(-8,-7),(0,-12)]),spline([(0,-12),(8,-7),(7,3),(2,8),(8,18)]),[(0,14)]),SO,6)),[(x,y,dx,dy,s*.4,t+1,d) for x,y,dx,dy,s,t,d in RISE[:5]])
    return back,ring,front
b2,r2,f2=KEEP['WARLOCK_DEMONOLOGY']
@F('WARLOCK_DEMONOLOGY',"Fel iron of the Burning Legion and the bindings Thal'kiel used on demons")
def _():
    def back(c):
        lame(c,-172,-24,110,140,S_('#050706 #18201c #46544c #b0c4b8'),S_('#0c4c04 #38c010 #a4ff3c #fbffdc','smooth',.1,.6),5); b2(c); chain(c,20,66,130,S_('#050706 #18201c #46544c #b0c4b8'),1.1)
    F_=S_('#0c5c04 #38c010 #a4ff3c #fbffdc','smooth',.1,.5)
    drift('WARLOCK_DEMONOLOGY',lambda p:p(P_(spline([(-5,12),(-9,0),(-1,-9),(3,-19)]),spline([(3,-19),(5,-7),(9,1),(5,12)])),F_,5),RISE)
    return back,r2,f2
@F('WARLOCK_DESTRUCTION',"The Scepter of Sargeras, whose eye tore Draenor apart: broken burning ground around it")
def _():
    RK=S_('#0c0605 #30201a #68483a #c89c84','hammer',.5,.4); L=S_('#8c1802 #ff6410 #ffcc48 #ffffff','smooth',.1,.4); DM=S_('#1c0404 #5c1010 #a42c20 #f49070')
    def slab(p,w,h,k):
        q=[(-w*.5,h*.3),(-w*.44,-h*.3),(-w*.1,-h*.52),(w*.3,-h*.42),(w*.5,0),(w*.34,h*.46),(-w*.16,h*.5)]; q=[(x*(1 if k%2 else -1),y) for x,y in q]
        p(poly(*[(x*1.14,y*1.14) for x,y in q]),L,3); p(poly(*q),RK,8); p(taper([(-w*.3,h*.06),(-w*.06,-h*.12),(w*.08,h*.1),(w*.3,-h*.06)],[1,4,4,1],n=1),L,1.6)
    def back(c):
        for k,(a,r,w,h) in enumerate(((-170,128,54,44),(-142,134,62,50),(-114,138,60,54),(-86,140,64,54),(-58,142,60,56),(-30,136,54,46),(28,132,50,42),(52,130,46,40),(168,124,44,34))): slab(c.to(T(*polar(a,r),a)),w,h,k)
        for k,(a,r,w) in enumerate(((-128,172,20),(-100,180,24),(-72,184,22),(-44,180,18),(40,164,18))): slab(c.to(T(*polar(a,r),a+30*k)),w,w*.9,k)
    def ring(c): ringed(c,GOLD,DM,8,RK,0,4); [c(taper([polar(a-1.6,95),polar(a+2,103),polar(a-2,111)],[3,5,3],n=1),L,2) for a in range(0,360,45)]
    def front(c):
        q=c.to(T(0,-116)); both(q,lambda k:k(P_(spline([(2,24),(-26,18),(-42,-6),(-28,-44)]),spline([(-28,-44),(-27,-12),(2,8)])),GOLD,7)); q(circle(0,-6,25),GOLD,6); q(circle(0,-6,18.5),L,12); q(P_(spline([(0,-21),(-5,-6),(0,9)]),spline([(0,9),(5,-6),(0,-21)])),S_('#080101 #1c0202 #3c0604 #7c1808'),2,lift=.3)
        z=c.to(T(0,110)); z(poly((-16,-12),(16,-12),(10,30),(0,62),(-10,30)),GOLD,7); gem(z.to(T(0,8)),17,34,DM,L)
    drift('WARLOCK_DESTRUCTION',lambda p:(p(taper([(12,-22),(5,-9),(-1,4)],[1,6,11]),L,4),p(circle(-2,6,6.5),RK,4)),[(-112,-168,-52,86,0,3.4,0),(-150,-70,-30,78,0,3.6,1.5),(-146,30,-20,72,0,3.6,2.8),(74,-184,-30,58,0,3.2,2.1),(-60,112,-26,60,0,3.4,.8)])
    return back,ring,front

# ------------------------------------------------------------------ Druid
@F('DRUID_BALANCE',"The Mother Moon Elune: the White Lady holds you, her Blue Child beside her, stars around both")
def _():
    M=S_('#3c4874 #98a8d4 #f0f4ff #ffffff','smooth',.2,.7); N=S_('#080c28 #1c2860 #3c54a8 #b0c4ff'); B=S_('#0c3464 #2c80c8 #88d0ff #ffffff'); SV=S_('#242c4c #7884b0 #dce4ff #ffffff')
    def star(p,r,m): p(poly(*[tuple(np.array(polar(i*45,r if i%2==0 else r*.3))) for i in range(8)]),m,r*.24)
    def back(c):
        t=np.linspace(0,1,80); o=[polar(-206+212*x,122+54*math.sin(x*np.pi)**.8) for x in t]; i=[polar(-206+212*x,112) for x in t]; c(P_(o,i[::-1]),SV,7)
        o=[polar(-198+196*x,116+51*math.sin(x*np.pi)**.8) for x in t]; c(P_(o,[polar(-198+196*x,108) for x in t][::-1]),M,15)
        for a,r,k in ((-112,140,8),(-84,151,10),(-62,138,6),(-134,136,6),(-96,130,5)): c.to(T(*polar(a,r)))(circle(0,0,k),S_('#5c6890 #a0b0d8 #d4dcf4 #ffffff'),3,raise_=-.6)
        q=c.to(T(*polar(43,143))); q(circle(0,0,24),SV,4); q(circle(0,0,20),B,17); [q.to(T(*v))(circle(0,0,k),S_('#144878 #3c90cc #90d4fc #ffffff'),2,raise_=-.5) for v,k in (((-6,-4),4),((7,5),5),((4,-10),3))]
    def ring(c):
        ringed(c,SV,N,8,S_('#060820 #141c4c #2c3c88 #90a8f0'),22.5,6)
        for i,a in enumerate(range(0,360,45)):
            q=c.to(T(*polar(a,103),a)); f=(1,.55,.1,-.4,1,-.4,.1,.55)[i]; q(circle(0,0,8),N,3); u=np.linspace(-90,90,24); q(P_([(8*math.cos(math.radians(v)),8*math.sin(math.radians(v))) for v in u],[(-8*f*math.cos(math.radians(v)),8*math.sin(math.radians(v))) for v in u[::-1]]),M,3)
        for a in np.arange(22.5,360,45): star(c.to(T(*polar(a,103))),7,SV)
    def front(c):
        q=c.to(T(0,-114)); [quill_(q.to(T(s*10,4,s*a)),l,17,M if a%2 else SV) for s in (-1,1) for a,l in ((83,52),(66,58),(49,56))]; star(q,54,SV); star(q.to(T(0,0,45)),32,B); orb(q,17,SV,M)
        z=c.to(T(0,112)); star(z,30,SV); orb(z,11,SV,B)
    PARTS['DRUID_BALANCE']=(lambda p:[(line(p,[(x,114),(x,l)],2.6,SV),star(p.to(T(x,l+8)),12,B if x else SV)) for x,l in ((-22,142),(0,162),(22,142))],(0,112),5,5.4)
    drift('DRUID_BALANCE',lambda p:star(p,15,S_('#7ca0f0 #c8dcff #ffffff #ffffff')),[(-176,-70,0,-4,30,2.8,0),(-150,-132,0,-4,-30,3,1.3),(-182,28,0,-4,30,2.8,2.4),(-96,-168,0,-4,30,3,3.3),(66,-162,0,-4,-30,2.8,.7),(-120,136,0,-4,30,3,2)])
    return back,ring,front
b3,r3,f3=KEEP['DRUID_FERAL']
@F('DRUID_FERAL',"The claws of Ashamane, the panther Wild God, gripping a ring of striped hide, with her fangs on a hunter's cord")
def _():
    AM=S_('#8c3c04 #ff9c18 #ffe078 #ffffff','smooth',.1,.5); HD=S_('#2c1004 #a04c10 #ec9434 #ffe0a4','smooth',.3,.5); ST=S_('#070403 #1c100a #40281a #8c6448','smooth',.2,.5); CL=S_('#24160a #a07c48 #f0dcae #ffffff','smooth',.15,.9); PAD=S_('#0a0605 #2c1c14 #5c4030 #a88468','smooth',.3,.5); LF=S_('#0c1c06 #35601c #7cac3c #e8ffb4','smooth',.2,.6); G=cry_('#7c2c02 #f08c10 #ffd458 #ffffff')
    def claw(p,l,w,k=1):
        """A thick hooked claw that grows out of a cuff of hide and bends to one side."""
        o=spline([(-w*.50*k,10),(-w*.62*k,-l*.32),(-w*.30*k,-l*.72),(w*.62*k,-l)],n=16); i=spline([(w*.62*k,-l),(w*.20*k,-l*.62),(w*.34*k,-l*.28),(w*.50*k,10)],n=16)
        p(P_(o,i),CL,w*.46,eng=[[tuple(v) for v in (o[6:40]*.62+i[::-1][6:40]*.38)]],ewidth=2)
        p(P_(spline([(-w*.66*k,12),(-w*.72*k,-l*.14),(-w*.36*k,-l*.27),(0,-l*.20),(w*.34*k,-l*.25),(w*.66*k,-l*.12),(w*.62*k,12)])),ST,7); line(p,[(-w*.62*k,-l*.06),(0,-l*.10),(w*.60*k,-l*.05)],4,BRONZE,2)
    def back(c):
        for aa,l in ((-160,42),(-139,50),(-115,54),(-91,56),(-67,56),(-43,54),(-22,44),(24,46),(48,46),(64,38),(158,40)): c.to(T(*polar(aa,106),aa+(16 if aa<0 else -16)))(leaf(l,25,6),LF,8,eng=[[(0,0),(3,-l*.8)]],ewidth=2)
        for aa,l,w in ((-151,58,25),(-127,70,29),(-103,79,32),(-79,84,34),(-55,80,32),(-32,66,28)): claw(c.to(T(*polar(aa,113),aa-6)),l,w)
        for aa,l,w in ((36,58,26),(57,46,22)): claw(c.to(T(*polar(aa,113),aa+4)),l,w,-1)
    def ring(c):
        c(band(86,120),HD,13)
        for i,aa in enumerate(np.arange(0,360,18)): o=1 if i%2 else -1; c(taper([polar(aa-3,119 if o>0 else 89),polar(aa+1.5,108 if o>0 else 98),polar(aa-1.5,96 if o>0 else 110)],[11,7,1.2]),ST,2.4,raise_=.5,lift=.3)
        c(band(86.5,92),BRONZE,2.6); c(band(117.5,121.5),BRONZE,2.2)
    def front(c):
        q=c.to(T(0,-112)); [q.to(T(s_*20,8,s_*66))(leaf(38,19,s_*4),LF,7,eng=[[(0,0),(s_*2,-30)]],ewidth=2) for s_ in (-1,1)]
        fg=lambda k,l: (k(P_(spline([(-9,6),(-12,-l*.3),(-6,-l*.7),(9,-l)]),spline([(9,-l),(9,-l*.6),(10,-l*.25),(9,6)])),CL,10,eng=[[(0,2),(-1,-l*.45),(5,-l*.85)]],ewidth=1.8),k(P_(spline([(-11,10),(-13,-3),(0,-8),(12,-3),(11,10)])),LEATH,6),line(k,[(-11,1),(0,-4),(11,1)],3.6,BRONZE,2))
        for s_ in (-1,1): fg(q.to(T(-s_*30,22,s_*45)),104)
        q(poly((0,-23),(17,-9),(17,11),(0,25),(-17,11),(-17,-9)),BRONZE,5); q(poly((0,-16),(11.5,-6),(11.5,8),(0,17),(-11.5,8),(-11.5,-6)),G,8)
        z=c.to(T(0,112)); orb(z,17,BRONZE,G)
    PARTS['DRUID_FERAL']=(lambda p:[(line(p,[(x*.5,112),(x,136)],3.6,LEATH),p.to(T(x,136))(circle(0,0,5.5),AM,4),p.to(T(x,140,180-x*.4))(P_(spline([(-8,2),(-10,-16),(4,-l)]),spline([(4,-l),(9,-16),(8,2)])),BONE,6)) for x,l in ((-26,40),(26,40),(0,50))],(0,110),7,4.4)
    drift('DRUID_FERAL',lambda p:p.to(T(0,11))(leaf(22,11,3),LF,4,eng=[[(0,0),(1,-17)]],ewidth=1.6),FALL)
    return back,ring,front
b4,r4,f4=KEEP['DRUID_RESTORATION']
@F('DRUID_RESTORATION',"G'Hanir, the Mother Tree, in bloom in the Emerald Dream")
def _():
    PK=S_('#7c3c88 #d088d8 #fcd4f8 #ffffff','smooth',.1,.6)
    drift('DRUID_RESTORATION',lambda p:p.to(T(0,10))(P_(spline([(0,2),(-9,-8),(-6,-20),(0,-17)]),spline([(0,-17),(7,-20),(9,-8),(0,2)])),PK,5),FALL)
    return b4,r4,f4
