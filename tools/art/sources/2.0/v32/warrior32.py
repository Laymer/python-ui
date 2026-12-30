"""The three Warrior weapons at the detail of the other classes: layered scenes, contrasting trims, small lights in the right places.
Arms = Strom'kar in the skull of Zakajz, broken blades of the old tribes around it, a king's gold, the dusk of the tomb.
Fury = Gorehowl over a torn Warsong banner, chains, tusks and teeth, red light where the axe howls.
Protection = the Scale of the Earth-Warder: scales over embers, riveted plates like those that held Neltharion together."""
from warrior31 import *
E_.clear()
GLK=Mat('#1c0f04 #6a4716 #b88c3e #fbe6aa','hammer',.5,.9); BN=Mat('#1a120c #75644a #c6b490 #fdf4dc','stone',.22,.35); BND=Mat('#120d0a #51452f #9a8a68 #dccfae','stone',.25,.25)
TND=Mat('#05040e #181334 #3b3272 #8a80d0',amt=.4,spec=.7); VLT=emit('#3c2c98','#8a7cf0','#ece8ff'); STE=Mat('#242c34 #7c8894 #c4ced8 #ffffff','brushed',.25,.9); STM=Mat('#0e1318 #34404c #66737f #aebac4','brushed',.5,.6)
IR2=Mat('#060607 #1e1e22 #45464e #a0a2ac','hammer',.9,.8); PN2=Mat('#120202 #38100c #5c1d16 #8c4236','cloth',.8,.1); RAG=emit('#7c0c08','#e02c18','#ffb088'); PNT=Mat('#200302 #7c100c #b82a1c #e87058','cloth',.8,.1); BAN2=Mat('#0c0202 #3e0c0a #7a1c16 #bc5444','cloth',.9,.15); HAIR=Mat('#040303 #15100e #342823 #6c5448','fur',1.2,.3)
SCL=Mat('#0a0a0f #282a33 #565a69 #b8bed0','stone',.3,.8); SCK=Mat('#040406 #111218 #282a34 #646878','stone',.35,.6); HOT=emit('#8c2204','#f06414','#ffdc90'); WNG=Mat('#060304 #1c0d0b #42190f #9a4a22','cloth',.7,.15); PLT=Mat('#08090b #2a2c32 #5c6068 #b4bac4','hammer',.7,.8)
lin=lambda p,q,w,m,b=1,**k:p(taper(q,w if isinstance(w,list) else [w,w],smooth=False),m,b,**{**dict(shadow=0,outline=.35),**k})
RN=([[(0,8),(0,-8)],[(0,-8),(6,-3)],[(0,-2),(6,3)]],[[(-4,8),(-4,-8)],[(-4,-8),(4,0)],[(4,8),(4,-8)]],[[(0,8),(0,-8)],[(-5,-3),(0,-8)],[(5,-3),(0,-8)]],[[(-4,8),(4,0)],[(4,0),(-4,-8)]],[[(-4,8),(4,-8)],[(4,8),(-4,-8)]],[[(-4,-8),(-4,8)],[(-4,-8),(4,-4)],[(4,-4),(-4,1)],[(-4,1),(5,8)]])
def rn(p,k,m,w=1.9): [lin(p,q,w,m,.9,outline=.25) for q in RN[k%6]]
def rivet(p,x,y,r,m): p(circle(x,y,r),m,r*.6,shadow=.5)
# ================= Arms
def shard(p,l,w,m,k=0):
    """A broken blade of one of the old tribes, its end snapped off or its tip whole."""
    e=((-w*.5,-l*.86),(-w*.16,-l),(w*.1,-l*.88),(w*.5,-l*.96)) if k%2 else ((-w*.46,-l*.7),(0,-l),(w*.46,-l*.7)); p(poly((-w*.5,6),*e,(w*.5,6)),m,w*.24); lin(p,[(0,2),(0,-l*.68)],[w*.2,w*.08],STM,1.2)
    if k%3==1: lin(p,[(-w*.4,-l*.3),(w*.4,-l*.3-5)],2.6,GLK,1.2)
def king(p,l=200,w=44,g=46,cutat=0):
    """Strom'kar: bright ground edges, a darker heart with a lit row of runes, the gold guard of a king. Tip up."""
    H=[(-.36,2),(-.42,-.05*l),(-.66,-.10*l),(-.60,-.15*l),(-.48,-.19*l),(-.48,-.5*l),(-.53,-.83*l)]; out=[(x*w,y) for x,y in H]
    def B(k,tip):
        q=[(x*k,y) for x,y in out if not cutat or y>-cutat+4]; e=[(0,-l+tip)] if not cutat else [(-w*.5*k,-cutat+3),(-w*.22*k,-cutat-3),(0,-cutat+3),(w*.24*k,-cutat-4),(w*.5*k,-cutat+1)]; return poly(*q,*e,*[(-x,y) for x,y in q[::-1]])
    p(B(1,0),STE,8); p(B(.64,w*.42),STM,3,shadow=.2,outline=.7); e=cutat-6 if cutat else l*.8; lin(p,[(0,-6),(0,-e)],[w*.3,w*(.3 if cutat else .12)],DST,2,shadow=.2)
    for i,y in enumerate(np.arange(20,e-6,19)): rn(p.to(T(0,-y,0,w/62)),i,VLT,2.2)
    for x,f in ((-1,.42),(1,.56),(-1,.74)): (not cutat or f*l+8<cutat) and p(poly((x*w*.56,-l*f-4),(x*w*.38,-l*f),(x*w*.56,-l*f+3)),STM,1,shadow=0,outline=.2)
    p(poly((-w*.17,2),(-w*.2,g*.5),(-w*.16,g),(w*.16,g),(w*.2,g*.5),(w*.17,2)),SKD,4.4); [lin(p,[(-w*.2,y),(w*.2,y+5)],2.2,GLK,1.1,shadow=.3) for y in np.arange(10,g-5,8)]
    def gd(q): q(blob((0,-10),(w*.5,-9),(w*.95,-20),(w*1.3,-22),(w*1.36,-10),(w*1.02,-1),(w*.55,8),(0,12)),GLK,6,eng=[spline([(w*.24,0),(w*.62,-2),(w*1.12,-13)])],ewidth=1.6); q(circle(w*1.31,-16,5.4),STM,3,shadow=.4)
    both(p,gd); p(poly((0,-24),(-w*.36,-12),(-w*.4,4),(0,20),(w*.4,4),(w*.36,-12)),GLK,6); p(poly((0,-17),(-w*.25,-8),(-w*.27,2),(0,13),(w*.27,2),(w*.25,-8)),DST,3,shadow=.3); p(gem(w*.28,w*.4).tf(T(0,-2)),VLT,4,shadow=.2)
    p(poly((-8,g-4),(8,g-4),(14,g+5),(8,g+16),(0,g+20),(-8,g+16),(-14,g+5)),GLK,6); p(circle(0,g+7,5),VLT,3,shadow=.2)
def zak(p,s=1,jaw=1):
    """The skull of Zakajz: round cranium, deep eye holes, cheekbones, fangs and a lower jaw. Two more pairs of eyes in the brow,
    as on the servants of the old gods. About 120 wide; top at y=-64, chin at 94."""
    p=p.to(T(s=s)); IN=Mat('#020106 #080512 #151026 #2e2648',amt=.2,spec=.1)
    p(blob((-36,16),(36,16),(34,56),(20,80),(-20,80),(-34,56)),IN,8,shadow=.3)
    if jaw:
        p(Shape([np.vstack([spline([(-50,18),(-49,44),(-39,72),(-20,90),(0,94)]),spline([(0,94),(20,90),(39,72),(49,44),(50,18)]),spline([(39,20),(36,46),(25,64),(0,70)]),spline([(0,70),(-25,64),(-36,46),(-39,20)])])]),BND,7,eng=[spline([(-43,40),(-34,66),(-16,82)]),spline([(43,40),(34,66),(16,82)])],ewidth=1.6)
        for x,y,l,w in ((-24,68,19,8),(24,68,19,8),(-14.5,73,13,7),(14.5,73,13,7),(-5,75,12,7),(5,75,12,7)): p.to(T(x,y,x*.5))(lens(l,w),BN,2.6,shadow=.5)
    p(blob((0,-66),(-30,-62),(-52,-42),(-60,-14),(-55,4),(-51,18),(-42,28),(-31,30),(-28,44),(-17,50),(0,51),(17,50),(28,44),(31,30),(42,28),(51,18),(55,4),(60,-14),(52,-42),(30,-62)),BN,19,eng=[spline([(-22,27),(-19,36),(-20,44)]),spline([(22,27),(19,36),(20,44)]),spline([(-52,-22),(-46,-34),(-40,-38)]),spline([(52,-22),(46,-34),(40,-38)])],ewidth=1.6)
    for x,l,w in ((-20,26,10),(20,26,10),(-11.5,16,8),(11.5,16,8),(-4,14,7.4),(4,14,7.4)): p.to(T(x,43-abs(x)*.05,180-x*.3))(lens(l,w),BN,3,shadow=.7)
    def side(q):
        q(blob((8,6),(10,-8),(24,-17),(41,-13),(45,1),(36,13),(20,16)),IN,6,shadow=0,outline=.6)
        e=blob((17,3),(26,-4),(37,-6),(34,3),(25,7)); q.glow(e,'#6c5ce8',9,.75,False); q(e,VLT,3,shadow=0,outline=.6)
        for x,y,rx,ry,a in ((43,-33,6.4,4.6,-38),(24,-40,6,4.2,-18)): z=q.to(T(x,y,a)); z(circle(0,0,rx,ry),IN,3,shadow=0,outline=.6); z(circle(0,0,rx*.42,ry*.42),VLT,1.4,shadow=0,outline=.3)
        q(taper([(3,-4),(16,-20),(34,-25),(51,-15)],[8,12,12,5]),BN,5,shadow=.8); q(taper([(55,2),(46,18),(31,22),(19,20)],[8,11,9,3]),BN,4.6,shadow=.7)
        q(blob((1.6,12),(9,22),(8,31),(2.4,28)),IN,3,shadow=0,outline=.5)
    both(p,side)
def tend(p,pts,w):
    """Dusk that crawls out of the skull: a matte tendril."""
    p(taper(pts,[w,w*.86,w*.6,w*.34,1]),TND,w*.4,shadow=.4)
def slain2_(p,l,s,w=44,g=44,out=10,bite=22,sh=1):
    p=p.to(T(s=s)); top=96+out-l; sw=p.to(T(0,top,180)); king(sw,l,w,g); zak(p); y=-64+bite
    p(poly((-w*.62,y-8),(-w*.32,y-2),(0,y+7),(w*.34,y-1),(w*.68,y-9),(w*.56,-67),(-w*.56,-67)),DARK,2,shadow=0,outline=.3)
    for q in ([(-w*.42,y-5),(-w*.62,y+5),(-w*.5,y+11),(-w*.92,y+20)],[(w*.42,y-4),(w*.6,y+6),(w*.98,y+10)]): lin(p,q,[4,2.8,.8],DARK,1); 
    king(sw,l,w,g,y-top)
def cap_ar(p,side):
    q=p.to(T(-54,0,0,.94)); q.glow(circle(0,44,70),'#1c1440',26,.8)
    for i,(x,y,a,l,w) in enumerate(((-22,60,-58,88,19),(24,60,56,66,17),(-26,72,-84,82,18),(-14,48,-34,92,17),(22,48,33,72,16),(26,74,80,58,17),(-18,84,-112,66,17),(20,84,112,52,16))): shard(q.to(T(x,y,a)),l,w,(STA,STM,STC,STB)[i%4],i)
    for t,w in (([(-30,40),(-66,34),(-88,8),(-76,-18),(-62,-10)],13),([(-26,70),(-62,86),(-94,74),(-98,50),(-86,48)],12),([(26,66),(50,88),(66,82),(66,66),(58,64)],10)): tend(q,t,w)
    slain2_(q.to(T(0,34)),222,.86,46,40,12)
def p_ar(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,126),'#1c1440',22,.7)
    [shard(c.to(T(*polar(sd*a,R+4),sd*(a+t))),l*(1 if sd<0 else .5),w,m,k) for sd in (-1,1) for a,t,l,w,m,k in ((118,14,58,19,STM,1),(62,-14,58,19,STB,0),(104,8,76,21,STA,2),(76,-8,76,21,STC,3),(90,0,88,24,STA,4))]
    both(c,lambda q:(tend(q,[polar(150,R+8),polar(140,R+36),polar(126,R+50),polar(118,R+34),polar(123,R+28)],13),tend(q,[polar(28,R+10),polar(36,R+38),polar(50,R+48),polar(56,R+32),polar(50,R+28)],12)))
    c(band(R,R+29),STE,8); c(band(R+7,R+24),STM,4,shadow=.2); c(band(R,R+6.4),GLK,3.4,shadow=.5); c(band(R+24.5,R+29.5),GLK,2.6,shadow=.4)
    for i in range(20):
        a=i*18+9
        if 25<a<335 and abs(a-180)>14: rn(c.to(T(*polar(a,R+15.5),a,.86)),i,VLT,2)
    for a in (45,90,135,225,270,315): q=c.to(T(*polar(a,R+15),a)); q(pill(13,33,0,0,3),GLK,4,eng=[[(0,-13),(0,13)]],ewidth=1.4)
    slain2_(c.to(T(0,-128)),168,.62,44,36,-20)
    q=c.to(T(0,R+20)); q(poly((-34,-12),(-20,-20),(20,-20),(34,-12),(22,10),(0,30),(-22,10)),GLK,7); q(poly((-22,-9),(22,-9),(14,8),(0,20),(-14,8)),DST,3,shadow=.3); q(gem(19,24).tf(T(0,2)),VLT,5,shadow=.2)
def c_ar(p):
    both(p,lambda q:[shard(q.to(T(16,10,a)),l,13,m,k) for a,l,m,k in ((62,66,STB,1),(112,50,STM,0))]); king(p.to(T(-72,0,90)),158,30,30); zak(p.to(T(6,-4)),.62)
def em_ar(p): slain2_(p.to(T(0,-32)),180,.42,46,36,4)
def cr_ar(p): p(poly((-20,6),(-23,-8),(-10,-24),(10,-24),(23,-8),(20,6)),GLK,5.5); p(poly((-14,3),(-15,-7),(-6,-17),(6,-17),(15,-7),(14,3)),STM,3.4,shadow=.3); p(gem(11,13).tf(T(0,-6)),VLT,3,shadow=.3)
CRN=lambda s,fn,k=1.35,o=3:isinstance(s.HW,(int,float)) and s.kind=='bar' and [fn(Pen(s.front,T(x*(s.HW+o),y*(s.HH+o),r,k))) for x,y,r in ((1,-1,45),(1,1,135),(-1,1,225),(-1,-1,315))]
def mid(p,s,G,z,x=43):
    """Half way to the next piece, also around a ring."""
    if s.bar: return p.to(T(x*z,0,0,z))
    return p.to(T(0,190)).to(T(rot=180/max(1,round(6.2832*190/G)))).to(T(0,-190,0,z))
def skip(s): return 'crown' in s.name.lower() if hasattr(s,'name') else 'crown' in s.kind.lower()
@edge('WARRIOR_ARMS',cr_ar)
def f(s):
    """One long blade around everything: bright ground edge, dark heart with runes, gold collars where the old pieces were joined."""
    if skip(s): return
    ring=s.kind not in ('bar','window'); z=(1.08 if s.kind=='medal' else 1.5) if ring else 1
    s.fog('#06050e #15112a #2e2850',reach=30,dens=.55,turb=1.2,cell=64,alpha=.55); s.fog('#0a0814 #221d3c #4c4674',reach=26,dens=.34,turb=1.2,cell=64,layer='mist',alpha=.2)
    run(s,lambda p,g,i:p.to(T(s=z))(poly((-40,2),(-36,-20-3*(i%2)),(-6,-25-2*(i%2)),(30,-22),(41,2)),STE,7),86*(z if ring else 1),'back',corner=0)
    s.rail(STE,-8,19*z,0,8,bevel=7*z); s.rail(STM,2*z,14*z,0,8,layer='back',bevel=3,shadow=.2)
    lay='back'
    run(s,lambda p,g,i:[rn(p.to(T(x*z,-8*z,0,.6*z)),i*2+j,VLT,2.4) for j,x in enumerate((-14,14))],86*(z if ring else 1),lay,corner=0)
    def col(p,g,i): p=mid(p,s,86*z,z); p(poly((-8,5),(-9,-22),(-5,-28),(5,-28),(9,-22),(8,5)),GLK,4.4); p(pill(7,17,0,-12,2.4),STM,2,shadow=.2)
    run(s,col,86*(z if ring else 1),lay,corner=0); s.rail(GLK,-7.8,-3.6 if not ring else -1.4,0,3,layer='front',bevel=2.6); CRN(s,cr_ar)
# ================= Fury
def chain(p,pts,w=8):
    """Iron links along a curve, seen flat and on edge in turn."""
    q=spline(pts,n=16); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; n=int(d[-1]/(w*.82))
    for o in (0,1):
        for i in range(o,n+1,2):
            t=min(i*w*.82,d[-1]-.1); k=min(int(np.searchsorted(d,t)),len(q)-1); j=max(k-1,0); v=q[k]-q[j] if k!=j else q[1]-q[0]; z=p.to(T(q[k][0],q[k][1],math.degrees(math.atan2(v[0],-v[1]))))
            z(oval(w*.44,w*.78,w*.26),IR2,1.6,shadow=.6) if not o else z(pill(w*.32,w*1.5,0,0,w*.16),IR2,1.4,shadow=.6)
def fang(p,x,y,a,l=15,w=6.4): z=p.to(T(x,y,a+180)); z(poly(*[tuple(v) for v in spline([(-w*.5,0),(-w*.42,-l*.5),(w*.1,-l*1.25)])],*[tuple(v) for v in spline([(w*.1,-l*1.25),(w*.5,-l*.5),(w*.5,0)])]),TUS,2.6,shadow=.6); z(pill(w*.8,5,0,-1,2),BKI,1.8,shadow=.4)
def necklace(p,pts,n=5,l=15):
    q=spline(pts,n=16); p(taper(q,[2.6,2.6],smooth=False),CRD,1.2,shadow=.5)
    for i in range(n): k=int((i+.5)/n*(len(q)-1)); fang(p,q[k][0],q[k][1]+1,(i-(n-1)/2)*-6,l*(1-.09*abs(i-(n-1)/2)))
def tassel(p,x,y,l=44,n=6,seed=3):
    g=np.random.default_rng(seed); z=p.to(T(x,y))
    for i in range(n): b=(i-(n-1)/2)*2.6; z(taper([(b*.4,0),(b*1.3+g.uniform(-2,2),l*.5),(b*2+g.uniform(-3,3),l*g.uniform(.82,1.05))],[5,5.4,.8]),HAIR,2,shadow=.35)
    z(pill(12,11,0,0,3),BKI,3.4); z(pill(8,3,0,0,1),EDG,1,shadow=0)
def warflag(p,s=1):
    """A torn Warsong banner: stripes of paint, a patched hem."""
    p=p.to(T(s=s)); S=blob((-46,-74),(0,-78),(46,-74),(45,-30),(51,4),(43,34),(48,62),(33,54),(24,84),(10,66),(-4,96),(-16,64),(-30,80),(-36,54),(-50,62),(-45,30),(-52,2),(-44,-32))
    p(S,BAN2,8,eng=[spline([(-25,-66),(-29,-14),(-20,56)]),spline([(2,-66),(-2,0),(2,60)]),spline([(27,-66),(31,-10),(26,46)])],ewidth=2)
    for y in (-2,16): p(taper([(-46,y),(-22,y+5),(0,y),(24,y+5),(45,y)],[5,7,5,7,5]),HIE,1.4,shadow=0,outline=.5)
    p(taper([(-49,36),(-24,42),(0,37),(24,42),(45,36)],[3,4,3,4,3]),TUS,1.2,shadow=0,outline=.5)
    [lin(p,[(x-4,28*z+24),(x+4,28*z+30)],2.4,CRD,1) for x in (-34,-26,-18) for z in (0,)]
def howl(p,h0=-108,h1=112,rags=1):
    """Gorehowl. Blade to -x. Red light sits in the holes that make it howl, war paint on the iron."""
    p(taper([(0,h0),(0,h1)],[13,13],smooth=False),HFT,6)
    for a,b in ((8,44),(60,h1-8)):
        p(poly((-8,a),(8,a),(8,b),(-8,b)),HID,5); n=int((b-a)/8); [lin(p,[(-8,a+4+i*8),(8,a+(9 if 1 else 0)+i*8)],2.4,CRD if i%2 else HIE,1.2,shadow=.4,outline=.5) for i in range(n)]
    for y in (4,52): p(pill(20,8,0,y,3),IR2,3.4); p(pill(12,2.4,0,y,1),EDG,1,shadow=0)
    p(poly((4,-70),(24,-80),(46,-62),(62,-66),(40,-46),(58,-30),(30,-32),(20,-24),(4,-26)),IR2,7,eng=[ln((8,-50),(34,-58)),ln((10,-42),(36,-40))],ewidth=1.6)
    o=spline([(-64,-118),(-90,-84),(-98,-46),(-90,-6),(-62,32)],n=12); hole=lambda x,y,a,k=1:lens(30*k,12*k,0).tf(T(x,y,a)); HS=[hole(-44,-62,-64),hole(-46,-45,-90),hole(-43,-28,-114)]
    B=np.vstack([spline([(-2,-82),(-26,-76),(-46,-92),(-64,-118)]),o,spline([(-62,32),(-48,4),(-26,-14),(-2,-14)])])
    for h in HS: p.glow(h,'#c01808',7,.8)
    p(Shape([B],[h.polys[0] for h in HS]),BKI,9)
    IN=Shape([np.vstack([spline([(-14,-74),(-30,-70),(-47,-82),(-60,-98)]),spline([(-60,-98),(-76,-70),(-80,-46),(-74,-14),(-60,14)]),spline([(-60,14),(-48,-8),(-30,-22),(-14,-22)])])],[hole(-41,-61,-64,1.22).polys[0],hole(-43,-45,-90,1.22).polys[0],hole(-40,-29,-114,1.22).polys[0]]); p(IN,IR2,4,shadow=.25,outline=.7)
    for x,y,a,l in ((-50,-76,24,17),(-42,-73,24,14),(-35,-70,24,10),(-50,-4,-24,17),(-42,-9,-24,14),(-35,-13,-24,10)): z=p.to(T(x,y,a)); z(taper([(0,-l*.5),(.6,0),(0,l*.5)],[1.4,4.6,1.4]),PNT,1.4,shadow=.1,outline=.6)
    for h in HS: p(Shape([h.polys[0]],[ (h.polys[0]-h.polys[0].mean(0))*.74+h.polys[0].mean(0)]),EDG,1.4,shadow=.3)
    i=spline([(-64,-118),(-79,-82),(-84,-46),(-78,-8),(-62,32)],n=12); e=o.copy()
    for k,d in ((8,6),(11,11),(12,5),(20,13),(21,6),(29,10),(30,4),(37,14),(38,6)): e[k,0]+=d; 
    p(Shape([np.vstack([e,i[::-1]])]),STE,4.4,shadow=.4)
    for k in (15,25,33,42): x,y=e[k]; lin(p,[(x+2,y),(x+9,y+3)],[1.8,.6],STM,.8)
    p(pill(28,72,0,-48,6),IR2,7); p(pill(18,60,0,-48,4),BKI,3,shadow=.3); [rivet(p,0,y,5,EDG) for y in (-70,-48,-26)]
    p(poly((-11,h0+12),(11,h0+12),(8,h0-2),(0,h0-20),(-8,h0-2)),IR2,6); p(pill(24,8,0,h0+13,3),BKI,3.4); p(blob((-13,h1-4),(13,h1-4),(12,h1+10),(0,h1+16),(-12,h1+10)),IR2,6)
def cap_fu(p,side):
    q=p.to(T(-54,-2,0,.94)); q.glow(circle(0,10,70),'#200604',24,.8); p2=q.to(T(6,10,-2))
    warflag(p2,1.02); q(taper([(-52,-64),(64,-68)],[9,9],smooth=False),HFT,4.4); [q(circle(x,y,7),IR2,4) for x,y in ((-54,-64),(66,-68))]
    chain(q,[(-46,-58),(-24,-8),(24,4),(58,-60)],10); both(q.to(T(4,86)),lambda z:tusk(z,[(4,16),(38,20),(68,0),(76,-40)],20)); howl(q.to(T(22,2)),-100,96)
    necklace(q,[(-34,50),(-12,68),(14,70),(38,54)],5,18); tassel(q,37,34,46); q(pill(30,26,4,100,7),IR2,6); q(circle(4,100,7),PNT,3,shadow=.3)
def p_fu(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,124),'#200604',22,.7); both(c,lambda q:tusk(q,[polar(164,R+18),polar(132,R+46),polar(102,R+56),polar(76,R+40)],24)) if 0 else None
    [tassel(c,x,y,l,7,s) for x,y,l,s in ((-52,R+2,46,1),(54,R+2,44,2),(-78,R-24,40,4))]; howl(c.to(T(-42,-42,-44,1.22)),-128,196)
    c(band(R,lambda a:R+30+3*math.sin(math.radians(a*5))+2*math.sin(math.radians(a*8+40))),HID,9); c(band(R+20,R+23.5),PN2,1.4,shadow=0,outline=.5)
    for i in range(24):
        a=i*15+7.5; q=c.to(T(*polar(a,R+14),a)); 
        if i%4==1: q(pill(16,34,0,-1,4),IR2,5); [rivet(q,0,y,3,EDG) for y in (-10,8)]
        else: [lin(q,[(-6,8*z),(6,-8*z)],3,CRD,1.5,shadow=.5,outline=.6) for z in (1,-1)]
    c(band(R,R+7),IR2,3.6,shadow=.5); q=c.to(T(0,R+18)); both(q,lambda z:tusk(z,[(6,8),(44,6),(84,-20),(104,-62)],23)); necklace(q,[(-46,10),(-20,24),(20,24),(46,10)],6,20); q(pill(42,34,0,-2,8),IR2,7); q(poly((0,-14),(-12,-2),(0,11),(12,-2)),PNT,4,shadow=.3); [rivet(q,x,y,2.8,EDG) for x in (-15,15) for y in (-12,8)]
def c_fu(p):
    both(p,lambda q:tusk(q,[(8,16),(42,20),(72,4),(86,-26)],17)); howl(p.to(T(-34,12,90,.68)),-96,84); necklace(p,[(-40,22),(-14,34),(14,34),(40,22)],5,14); p(pill(28,26,0,13,6),IR2,6); p(gem(13,15).tf(T(0,13)),PNT,3,shadow=.3)
def em_fu(p): howl(p.to(T(14,-28,0,.4)),-88,84)
def cr_fu(p): p(blob((-23,6),(-24,-10),(-10,-24),(10,-24),(24,-10),(23,6),(0,9)),IR2,7); p(gem(17,18).tf(T(0,-7)),PNT,4,shadow=.4); [rivet(p,x,y,2.6,EDG) for x,y in ((-15,0),(15,0),(0,-19))]
@edge('WARRIOR_FURY',cr_fu)
def f(s):
    """Red hide over black iron: a painted stripe, crossed cord, riveted iron clamps."""
    if skip(s): return
    ring=s.kind not in ('bar','window'); z=(1.08 if s.kind=='medal' else 1.45) if ring else 1; G=86*(z if ring else 1)
    s.fog('#060101 #1e0705 #42140e',reach=32,dens=.6,turb=1.2,cell=58,alpha=.55); s.fog('#0e0605 #34140f #6a2c20',reach=26,dens=.32,turb=1.2,cell=64,layer='mist',alpha=.18)
    s.rail(HIE,-8,24*z,2.6,6,seed=2,bevel=7*z); s.rail(HID,-8,19.5*z,2.4,7,bevel=9*z); s.rail(PN2,12*z,14.4*z,.8,5,bevel=1.4,shadow=0,outline=.5)
    def lac(p,g,i):
        for x in (-26,0,26): q=p.to(T(x*z,-6*z,0,z)); [lin(q,[(-5,6.6*k),(5,-6.6*k)],2.8,CRD,1.4,shadow=.6,outline=.6) for k in (1,-1)]
    run(s,lac,G,'back',corner=0)
    def cl(p,g,i): p=mid(p,s,G,z); p(blob((-10,6),(-11,-18),(-6,-27),(6,-27),(11,-18),(10,6)),IR2,5.4); rivet(p,0,-19,3.4,EDG); rivet(p,0,-4,3.4,EDG)
    run(s,cl,G,'back',corner=0); s.rail(IR2,-7.8,-3 if not ring else -1,0,3,layer='front',bevel=2.8); CRN(s,cr_fu)
# ================= Protection
def sc3(p,w,h,l=1,hot=0):
    """A scale in two layers: dark skin, a lighter worn face, a keel. Tip down."""
    S=lambda k,y=0:blob((-w*.44*k,-4+y),(-w*.52*k,h*.34*k+y),(-w*.34*k,h*.7*k+y),(0,h*k+y),(w*.34*k,h*.7*k+y),(w*.52*k,h*.34*k+y),(w*.44*k,-4+y),(0,-9+y))
    p(S(1),SCK,w*.18,shadow=.7); p(S(.76,h*.05),SCL if l else SCA,w*.2,shadow=.15,outline=.5); lin(p,[(0,h*.02),(0,h*.45),(0,h*.78)],[w*.05,w*.14,w*.03],SCL,w*.06,outline=.2)
    if hot: [lin(p,q,[2.6,2,.6],HOT,1,outline=.5) for q in ([(-w*.3,h*.1),(-w*.1,h*.26),(-w*.18,h*.44),(0,h*.66)],[(w*.28,h*.06),(w*.14,h*.24),(w*.2,h*.4)],[(-w*.1,h*.26),(w*.06,h*.2)])]
def horn(p,pts,w,m=None): p(taper(pts,[w,w*.86,w*.56,1.2]),m or PLT,w*.4,eng=[[(spline(pts)[k][0]-w*.4,spline(pts)[k][1]),(spline(pts)[k][0]+w*.4,spline(pts)[k][1]+2)] for k in (6,11,16,21)],ewidth=1.3)
def wingb(p,s=1):
    """One black wing, half open, to the left of the origin. Embers shine through the skin."""
    p=p.to(T(s=s)); W0=(-30,-70); tips=[(-64,-116),(-104,-84),(-116,-34),(-104,18),(-74,62)]; mem=[(4,-40),W0]
    q=[(6,-30),W0]
    for a,b in zip(tips[1:],tips[2:]): q+=[a,((a[0]+b[0])*.5*.86,(a[1]+b[1])*.5+2)]
    q+=[tips[-1],(-34,66),(4,58)]; p(poly(*[tuple(v) for v in np.vstack([q[:2]]+[spline(q[2:],n=5)])]),WNG,8,eng=[spline([W0,((a[0]+W0[0])*.5-6,(a[1]+W0[1])*.5-3),((a[0]+b[0])*.5*.88,(a[1]+b[1])*.5)]) for a,b in zip(tips[1:],tips[2:])],ewidth=1.6)
    for t in tips[1:]: m=((t[0]+W0[0])*.5-8,(t[1]+W0[1])*.5-6); p(taper([W0,m,t],[9,7,2.4]),SCA,3.4)
    p(taper([(6,-14),(-10,-48),W0],[15,14,12]),SCA,6); horn(p,[W0,(-40,-92),(-46,-104),(-44,-122)],13,PLT); p(circle(*W0,8),PLT,4)
def seg(p,a,b,w=12):
    """One riveted plate of the rim between two points."""
    a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.hypot(*d); z=p.to(T(*((a+b)/2),math.degrees(math.atan2(d[1],d[0])))); z(poly((-L/2+1.4,-w*.5),(L/2-1.4,-w*.5),(L/2-1.4,w*.5),(-L/2+1.4,w*.5)),PLT,3.6,shadow=.5); [rivet(z,x,0,2.3,SCL) for x in (-L/2+6,L/2-6)]
def ward(p,heart=1):
    """The Scale of the Earth-Warder. 140 wide, 206 high."""
    p.glow(Shape([shl()]),'#c04808',9,.45); p(Shape([shl(1.02)]),SCK,7); p(Shape([shl(.93)]),HOT,3,shadow=.3)
    p(poly((-62,-54),(-60,-97),(-30,-85),(0,-75),(30,-85),(60,-97),(62,-54)),SCK,5,shadow=.2)
    for j,y in enumerate(np.linspace(58,-64,6)):
        half=np.interp(y+18,[-90,-40,4,46,78,98],[58,59,55,41,21,4]); n=(1,2,3,4,3,4)[j]; w=2*half/n
        for x in sorted([(i-(n-1)/2)*w for i in range(n)],key=lambda v:-abs(v)): sc3(p.to(T(x,y,-x*.16)),w*.89,34.5,(j+int(abs(x)>20))%2)
    both(p,lambda q:sc3(q.to(T(49,-86,-4)),25,34,1))
    O=shl(.95); K=[0,14,27,34,41,48,55]; 
    P_=[(0,-78),(30,-87),(58,-99),(64,-66),(64,-28),(56,14),(39,54),(0,95)]
    both(p,lambda q:[seg(q,P_[i],P_[i+1]) for i in range(7)]); 
    both(p,lambda q:[ (q(circle(x,y,6),PLT,3.6),q(circle(x,y,2.6),SCL,1.6,shadow=.2)) for x,y in (P_[1],P_[3],P_[4],P_[5],P_[6])])
    both(p,lambda q:horn(q,[(56,-92),(66,-108),(80,-116),(88,-132)],17)); p(poly((0,112),(-15,88),(-11,74),(0,82),(11,74),(15,88)),PLT,5)
    if heart: p.glow(circle(0,-28,26),'#e05c10',12,.35,False); sc3(p.to(T(0,-60)),46,72,1,1); p(blob((0,-90),(-20,-80),(-22,-62),(0,-50),(22,-62),(20,-80)),PLT,6); p(gem(19,22).tf(T(0,-70)),HOT,5,shadow=.3); p.glow(gem(12,14).tf(T(0,-70)),'#ff8020',7,.5,False)
def cap_pt(p,side):
    q=p.to(T(-54,2,0,.94)); q.glow(circle(0,0,74),'#1c0a04',24,.8); ward(q.to(T(2,8)))
def p_pt(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#1c0a04',22,.7); q=c.to(T(0,10,0,1.72,sy=.93)); ward(q,0)
    c(band(R,R+25),PLT,8); c(band(R+6,R+20),SCK,4,shadow=.3)
    for i in range(16): z=c.to(T(*polar(i*22.5,R+18),i*22.5+180)); sc3(z,30,20,i%2) if 0 else None
    for i in range(24): a=i*15+7.5; rivet(c.to(T(*polar(a,R+13),a)),0,0,3,SCL) if i%3!=1 else (c(band(R+5,R+22,a-4.4,a+4.4,12),PLT,3.4,shadow=.5),c(band(R+11.4,R+15,a-2.6,a+2.6,8),HOT,1.4,shadow=0,outline=.6))
    c(band(R,R+5.4),PLT,3,shadow=.4); q=c.to(T(0,-R-22)); both(q,lambda z:[sc3(z.to(T(x,y,a)),30,h,1) for x,y,a,h in ((44,8,-28,40),(24,0,-14,46))]); sc3(q.to(T(0,-8)),40,58,1,1); p2=q.to(T(0,-14)); p2(blob((0,-18),(-19,-8),(-18,6),(0,15),(18,6),(19,-8)),PLT,6); p2(gem(17,20).tf(T(0,-1)),HOT,5,shadow=.3)
def c_pt(p):
    both(p,lambda q:[sc3(q.to(T(x,y,a)),w,h,1) for x,y,a,w,h in ((78,-8,-76,24,32),(60,-10,-60,28,38),(40,-10,-42,32,44),(20,-10,-20,34,50))]); both(p,lambda q:horn(q,[(14,-22),(30,-34),(44,-38),(56,-52)],13)); sc3(p.to(T(0,-16)),44,64,1,1); p(blob((0,-34),(-20,-24),(-19,-8),(0,2),(19,-8),(20,-24)),PLT,6); p(gem(17,20).tf(T(0,-16)),HOT,5,shadow=.3)
def em_pt(p): ward(p.to(T(0,-29,0,.36)))
def cr_pt(p): p(blob((-23,7),(-22,-10),(0,-29),(22,-10),(23,7),(0,10)),PLT,6); p.to(T(0,-20))(blob((-13,0),(-14,12),(0,25),(14,12),(13,0),(0,-3)),SCK,5,shadow=.4); p(gem(10,13).tf(T(0,-9)),HOT,3,shadow=.3)
@edge('WARRIOR_PROTECTION',cr_pt)
def f(s):
    """Two-toned scales over embers, held by a riveted iron strip."""
    if skip(s): return
    ring=s.kind not in ('bar','window'); z=1.5 if ring else 1; G=43*(z if ring else 1)
    s.fog('#080302 #1c0f0b #3a2118',reach=28,dens=.5,turb=1.2,cell=64,alpha=.5); s.fog('#0c0807 #2e211b #5e463a',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.16)
    s.rail(SCK,-8,11*z,0,8,bevel=8); s.rail(HOT,1,14*z,0,8,bevel=3,shadow=.2)
    def sc(p,g,i):
        p=p.to(T(s=z)); p(blob((-26,5),(-26,-13),(-8,-25),(14,-24),(31,-14),(39,1),(28,7),(0,7)),SCK,6,shadow=.7); p(blob((-20,3),(-19,-11),(-6,-20),(12,-19),(25,-11),(31,0),(22,4),(0,4)),SCL if i%2 else SCA,6,shadow=.15,outline=.5); lin(p,[(-10,-9),(10,-11),(28,-3)],[1.6,4,1],SCL,1.8,outline=.2); i%2 and p(taper([(-19,-19),(-26,-12),(-28,0)],[1,4.4,3]),HOT,1.4,shadow=0,outline=.5)
    run(s,sc,G,'back',corner=0); s.rail(PLT,-8,(1 if not ring else 5),0,8,bevel=4)
    run(s,lambda p,g,i:rivet(p.to(T(0,-1)) if ring else p.to(T(21.5,3)),0,0,3*z if ring else 2.2,SCL),G,'back' if ring else 'front',corner=0); s.rail(SCK,-7.8,-4.4,0,3,layer='front',bevel=2.2); CRN(s,cr_pt)
def _mk(k,th,cap,por,cre): t=Theme(*th); return (t,Wrap(N,cap,N,th[4]),por,cre)
TH={
 'WARRIOR_ARMS':_mk(0,('WARRIOR','ARMS','Arms',C('#5c5c8c','#3c4048','#d8c48c','#f6f4fa'),DST,DST,GLK,VLT,'#8c84d0',lambda t:4.2,cr_ar,em_ar,47),cap_ar,p_ar,c_ar),
 'WARRIOR_FURY':_mk(0,('WARRIOR','FURY','Fury',C('#8c1c14','#2a2426','#f0806a','#faece8'),HIE,HIE,IR2,HID,'#b02c1c',lambda t:4.2,cr_fu,em_fu,47),cap_fu,p_fu,c_fu),
 'WARRIOR_PROTECTION':_mk(0,('WARRIOR','PROTECTION','Protection',C('#8c3c18','#2c2a2c','#f0a060','#f8f0ea'),SCK,SCK,PLT,HOT,'#c86024',lambda t:4.2,cr_pt,em_pt,47),cap_pt,p_pt,c_pt)}
for _k,(_f,_c) in E_.items():
    _t,_w,_p,_q=TH[_k]; _w.wrap=_f; _t.corner=_c
