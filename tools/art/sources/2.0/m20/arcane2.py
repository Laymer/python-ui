"""Arcane, second version: the city of Dalaran afloat on raw arcane energy. No eye. PULSE (0..1) sets how bright the energy is."""
PU=float(os.environ.get('PULSE','1')); _mix=lambda a,b:'#'+''.join('%02x'%round(int(a[i:i+2],16)*(1-PU)+int(b[i:i+2],16)*PU) for i in (1,3,5))
ARCL=emit(_mix('#3c1078','#8a30e8'),_mix('#8c48c8','#ec9cff'),_mix('#c8a0ec','#ffffff')); ARCO=emit(_mix('#200850','#4a14b0'),_mix('#54209c','#a448ff'),_mix('#8450c8','#e0a8ff')); GL=_mix('#6020a8','#c058ff'); gk=.3+.7*PU
STONE=Mat('#120e20 #40385e #8078a4 #dcd4f2','stone',.8,.35); STONED=Mat('#07050f #1e1834 #443a68 #9486c4','stone',.9,.35); ROCK=Mat('#08060e #221c34 #4c4268 #8c80ac','stone',1.2,.2)
def arc(p,pts,w=6,glow=8):
    """A stream of arcane energy: violet mantle, white-hot core."""
    p.glow(taper(pts,[1,w,w,1]),GL,glow,.6*gk,False); p(taper(pts,[.6,w*.8,w,w*.7,.6]),ARCO,2.4,shadow=.25,outline=.5); p(taper(pts,[.3,w*.3,w*.42,w*.3,.3]),ARCL,1.4,shadow=0,outline=0)
def vortex(p,r=70,arms=6,turn=165,seed=1):
    """Energy turning around a centre; the arms trail off beyond the edge."""
    g=np.random.default_rng(seed); p.glow(circle(0,0,r*.8),GL,r*.3,.5*gk); p(circle(0,0,r*.84),Mat('#05020e #180838 #3c1688 #6c34c8','cloth',.6,.1),r*.6,shadow=.3)
    for i in range(arms):
        b=i*360/arms+g.uniform(-8,8); L=g.uniform(1.02,1.2); q=[polar(b+t*turn,r*(L-(L-.12)*t**.85)) for t in np.linspace(0,1,10)]
        p(taper(q,[.6,r*.12,r*.15,r*.1,2]),ARCO,3,shadow=.35,outline=.5); p(taper(q,[.3,r*.03,r*.06,r*.045,1]),ARCL,1.5,shadow=0,outline=0)
    p(circle(0,0,r*.16),ARCL,6,shadow=0,outline=0); p.glow(circle(0,0,r*.24),GL,r*.2,.7*gk,False)
def lit(p,l=40,w=17,core=True):
    """Crystal with the energy beating inside."""
    p(crystal(l,w,.04),CRYS,5,eng=[[(-w*.06,0),(0,-l*.52),(w*.04,-l*.97)],[(-w*.48,-l*.62),(0,-l*.52),(w*.48,-l*.55)]],ewidth=1.1)
    if core: k=taper([(0,-l*.1),(0,-l*.45),(w*.03,-l*.84)],[1,w*.26,.6],smooth=False); p(k,ARCL,1.6,shadow=0,outline=0); p.glow(k,GL,5,.6*gk,False)
def lits(p,l=40,n=3,w=14):
    for i in sorted(range(n),key=lambda i:-abs(i-(n-1)/2)): o=i-(n-1)/2; lit(p.to(T(o*w*.6,4,o*22)),l*(1-.24*abs(o)),w,o==0)
def city(p,s=1,crys=True):
    """Dalaran afloat: the Violet Citadel, its lesser towers, the rock beneath and the crystal that carries it."""
    p=p.to(T(s=s))
    if crys:
        for x,l,w in ((-34,34,14),(34,34,14),(-18,50,17),(18,50,17),(0,70,22)): lit(p.to(T(x,18,180-x*.25)),l,w)
    p(poly((-66,2),(-60,14),(-46,18),(-38,28),(-20,30),(-8,38),(8,36),(22,29),(38,27),(48,17),(60,13),(66,2)),ROCK,9)
    for x,y in ((-30,20),(6,26),(34,18)): arc(p,[(x-12,y-8),(x-3,y-3),(x+2,y+3),(x+10,y+5)],3,4)
    for x,y,h,w in ((-20,-14,96,17),(20,-14,96,17),(-37,-2,84,22),(37,-2,84,22),(-55,2,58,17),(55,2,58,17)): spire(p.to(T(x,y)),h,w)
    p(poly((-64,6),(-64,-12),(-58,-12),(-58,-7),(-51,-7),(-51,-12),(-44,-12),(-44,-6),(-30,-6),(-30,-13),(-22,-13),(-22,-8),(22,-8),(22,-13),(30,-13),(30,-6),(44,-6),(44,-12),(51,-12),(51,-7),(58,-7),(58,-12),(64,-12),(64,6)),STONE,4)
    h=150; p(poly((-20,6),(-15,-34),(-17,-38),(-12,-74),(12,-74),(17,-38),(15,-34),(20,6)),STONE,7,eng=[[(-17,-20),(17,-20)],[(-14,-52),(14,-52)],[(-6,6),(-5,-70)],[(6,6),(5,-70)]],ewidth=1)
    for x in (-1,1): p(poly((x*15,-34),(x*24,-40),(x*21,-52),(x*22,-66),(x*17,-54),(x*13,-50)),ROOF,3.5); p(taper([(x*18,-36),(x*13,-34)],[4,4],smooth=False),AGOLD,2)
    p(poly((-18,-36),(-18,-41),(18,-41),(18,-36)),AGOLD,2.4)(poly((-15,-72),(-17,-79),(17,-79),(15,-72)),AGOLD,2.6); p(blob((-17,-78),(-9,-96),(-3,-124),(0,-h),(3,-124),(9,-96),(17,-78)),ROOF,7,eng=[spline([(d*9,-80),(d*4,-102),(0,-142)]) for d in (-1,0,1)],ewidth=1); p(taper([(0,-138),(0,-164)],[4.6,1],smooth=False),AGOLD,2)
    k=blob((-5,-28),(-5,-10),(-7,5),(7,5),(5,-10),(5,-28),(0,-34)); p(k,ARCL,3,shadow=.4); p.glow(k,GL,8,.7*gk,False)
    q=p.to(T(0,-57)); q(circle(0,0,8.6),AGOLD,3)(circle(0,0,5.8),ARCL,3,shadow=0); q.glow(circle(0,0,7),GL,7,.7*gk,False)
def runes(p,g): p.glow(circle(0,0,7),GL,6,.5*gk); rune(ARCL,None,12)(p.to(T(0,6.5)),g)
def bead(p,g): p.glow(circle(0,0,5),GL,9,.55*gk,False)
def p_ar(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,122),GL,34,.36*gk); g=np.random.default_rng(3)
    for i in range(9):   # energy torn loose from the ring
        b=22+i*40; q=[polar(b+t*62,R+20+34*math.sin(math.pi*min(1,t*1.15))*(.75+.5*(i%3)/2)) for t in np.linspace(0,1,8)]; arc(c,q,9 if i%2 else 7)
    for a,l in ((58,44),(74,58),(90,68),(106,58),(122,44)): both(c,lambda q:lit(q.to(T(*polar(a,R+12),a)),l,19))
    base(cv,STONED,AGOLD,30); L=lambda ph,k:[polar(a,R+18.5+k*math.sin(math.radians(a*9+ph))) for a in range(0,361,3)]
    c.glow(band(R+15,R+22),GL,5,.4*gk,False)
    for ph in (0,180): c(taper(L(ph,4),[3.4,3.4],smooth=False),ARCO,1.6,shadow=.3,outline=.5); c(taper(L(ph,4),[1.3,1.3],smooth=False),ARCL,.8,shadow=0,outline=0)
    around(c,lambda p,g:p(gem(13,19),AGOLD,3)(gem(7.5,12),ARCL,2,shadow=0),range(30,360,60),R+18)
    q=c.to(T(0,112)); vortex(q,27,5,150,2); q(band(25,29),AGOLD,2.6); city(c.to(T(0,-94)),.8,False); arc(c,[(-74,-70),(-40,-86),(0,-84),(42,-90),(78,-66)],7)
def c_ar(p):
    vortex(p.to(T(0,-10)),58,6,150); both(p,lambda q:[lit(q.to(T(24+i*13,24,30+i*14)),50-i*9,15) for i in range(3)]); city(p.to(T(0,22)),.62,False); arc(p,[(-62,24),(-30,36),(0,31),(32,37),(64,22)],7)
def cap_ar(p,side):
    q=p.to(T(-68,18)); vortex(q.to(T(0,-26)),76,7,150,4); arc(q,[(-74,-40),(-56,-84),(-10,-104),(44,-92),(72,-50)],6,9); city(q.to(T(0,20)),.92)
    arc(q,[(-78,-8),(-52,24),(-8,30),(34,16),(66,-22)],8,10);
    for x,y,l in ((-70,40,22),(66,34,24),(-62,-92,18),(60,-102,16)): lit(q.to(T(x,y+l*.4,x*.12)),l,10)
def w_ar(s):
    s.halo(GL,28,.34*gk); s.fog('#05020c #160832 #381670 #8048d0',reach=40,dens=.9,turb=1.2,cell=60)
    s.grow(lambda p,g:lits(p,38*g.uniform(.75,1.15),3,13),43,seed=4,n=4,spin=10,bottom=.8); s.grow(lambda p,g:spire(p,54,19),172,seed=6,n=5,top=1,bottom=0,side=0,corner=0,spin=0,jitter=0,size=(1,1))
    s.grow(lambda p,g:arc(p,[(-26,4),(-16,-13),(0,-19),(15,-13),(20,-3),(11,1)],6,7),86,seed=11,n=6,spin=8,jitter=.3,size=(.8,1.1))
    s.rail(STONED,-6,17,1.5,7,bevel=8); s.rail(AGOLD,-6,-1.5,0,3,layer='front',bevel=2); s.grow(bead,21.5,layer='front',seed=3,n=5,spin=0,jitter=0,size=(1,1))
    s.strand(ARCO,4.4,6,4.6,5,shadow=.35,outline=.5,vary=.25); s.strand(ARCO,4.4,6,4.6,5,phase=math.pi,shadow=.35,outline=.5,vary=.25); s.strand(ARCL,1.8,6,4.6,5,shadow=0,outline=0,vary=.3); s.strand(ARCL,1.8,6,4.6,5,phase=math.pi,shadow=0,outline=0,vary=.3)
    s.grow(lambda p,g:p(gem(12,17),AGOLD,2.6)(gem(6.6,10.4),ARCL,2,shadow=0),86,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#2c0c70 #8c40e8 #f0c8ff',reach=40,dens=.55,turb=1.4,cell=64,layer='mist',alpha=.4)
def cr_ar(p):
    for a in (-50,50): lit(p.to(T(0,4,a)),24,10,False)
    lit(p.to(T(0,4)),35,15); p(poly((-9,5),(-7,-3),(7,-3),(9,5)),AGOLD,2.4)
def em_ar(p): city(p.to(T(0,-4,0,.36)),1,False)
TH['MAGE_ARCANE']=(Theme('MAGE','ARCANE','Arcane',C('#5a2cb4','#8c80b0','#dc8cff','#f8f0ff'),STONED,STONED,AGOLD,LBLUE,'#b858ff',lambda t:4.2,cr_ar,em_ar,45),Wrap(w_ar,cap_ar,lambda s:None,STONED),p_ar,c_ar)
