"""Second concepts for the three Warrior specs, 2.0 look: three famous weapons, three weapon types, three materials.
Lore: Arms = Strom'kar, the Warbreaker, driven by King Thoradin into the skull of Zakajz, forged from the weapons of several tribes;
Fury = Gorehowl, the notched axe of Grom Hellscream that howls when it swings; Protection = the Scale of the Earth-Warder,
made from a scale of Neltharion. The shapes are my own. Calm: worn material, hardly any light."""
from warrior30 import *
import warrior30 as W0
E_.clear()
STYLES['WARRIOR_ARMS'].update(smoke=.3); STYLES['WARRIOR_FURY'].update(smoke=.34,kind='mist',speed=.35,sway=.4); STYLES['WARRIOR_PROTECTION'].update(smoke=.26)
# ---- materials: Arms pale steel + grey bone + violet dusk; Fury black iron + dark red hide + ivory; Protection charcoal scale + ember
STA=Mat('#1a2026 #626c76 #a4aeb8 #f0f4f8','brushed',.3,.6); STB=Mat('#141a20 #4a5560 #84909c #d4dce4','brushed',.4,.5); STC=Mat('#1e2226 #727a80 #b8bec2 #f6f8f8','hammer',.5,.5)
DST=Mat('#08090d #1e222b #3e4553 #868fa0','hammer',.8,.5); SKB=Mat('#1c1a1c #69645f #aba59a #e6e1d4','stone',.4,.3); SKD=Mat('#0a0810 #1c1826 #38324a #6a6284',amt=.4,spec=.2); VIO=Mat('#0c0618 #2c1c48 #56408a #9c88cc',amt=.3,spec=.8)
BKI=Mat('#050506 #17171a #35353a #85858c','hammer',1.1,.6); EDG=Mat('#141517 #4e5256 #8d9296 #dfe2e4','brushed',.5,.7); HID=Mat('#0a0303 #2e0e0c #581e19 #8e5044','leather',.42,.12); HIE=Mat('#070202 #1e0909 #3a1411 #683830','cloth',.8,.12)
TUS=Mat('#22180c #7c6444 #c0a67c #efe2c2','grain',.5,.4); CRD=Mat('#0a0705 #2b2019 #57453a #937c6a','cloth',.8,.2); HFT=Mat('#080504 #241712 #47302a #80604e','grain',.9,.25)
SCA=Mat('#050507 #17181d #34363f #868a98','stone',.35,.6); SC2=Mat('#040405 #101116 #262830 #686c7a','stone',.4,.55); BAS=Mat('#060606 #1b1a1c #3d3a3c #868082','stone',.9,.4); EMD=Mat('#1c0500 #561804 #8c3610 #c47438',amt=.3,spec=.2)
ln=lambda *q:[tuple(v) for v in q]
# ---- Arms: the Warbreaker in the skull
def warb(p,l=180,w=36,g=46,cutat=0):
    """Strom'kar, tip up, guard at the origin: broad king's blade, forged from several pieces that still show their seams."""
    H=[(-.40,2),(-.44,-.07*l),(-.62,-.13*l),(-.50,-.18*l),(-.49,-.5*l),(-.53,-.83*l)]; S=poly(*[(x*w,y) for x,y in H],(0,-l),*[(-x*w,y) for x,y in H[::-1]])
    if cutat: K=[(x*w,y) for x,y in H if y>-cutat]; S=poly(*K,(-w*.5,-cutat+3),(-w*.24,-cutat-3),(-w*.04,-cutat+2),(w*.2,-cutat-4),(w*.5,-cutat),*[(-x,y) for x,y in K[::-1]])
    p(S,STA,7); 
    for a,b,m in ((.3,.47,STB),(.63,.76,STC)): (not cutat or b*l+8<cutat) and p(poly((-w*.47,-l*a),(w*.47,-l*a-8),(w*.48,-l*b-8),(-w*.48,-l*b)),m,3,shadow=.12,outline=.5)
    p(taper([(0,-4),(0,-(cutat-4 if cutat else l*.84))],[w*.26,w*(.2 if cutat else .08)],smooth=False),DST,2.4,shadow=.15,outline=.5)
    for x,f in ((-1,.40),(1,.58),(-1,.71)): (not cutat or f*l+6<cutat) and p(poly((x*w*.56,-l*f-3),(x*w*.4,-l*f),(x*w*.56,-l*f+3)),DST,1,shadow=0,outline=.2)
    p(poly((-w*.17,4),(-w*.19,g-4),(w*.19,g-4),(w*.17,4)),SKD,4,eng=[[(-w*.24,y),(w*.24,y+5)] for y in np.arange(8,g-6,6)],ewidth=1.4)
    both(p,lambda q:q(poly((0,-9),(w*.6,-6),(w*1.12,-13),(w*1.42,-4),(w*1.3,7),(w*.7,6),(0,11)),DST,5.5,eng=[ln((8,0),(w*.7,0),(w*1.2,-4))],ewidth=1.4)); p(poly((-12,-13),(12,-13),(15,0),(0,16),(-15,0)),STB,5); p(gem(12,15),VIO,4,shadow=.3)
    p(poly((-9,g-5),(9,g-5),(13,g+4),(6,g+14),(-6,g+14),(-13,g+4)),DST,5)
def zskull(p,s=1):
    """The skull of Zakajz: a long, narrow monster's skull with a plated brow, three pairs of slanted eye holes and a closed beak of a jaw.
    About 118 wide, 150 high; the brow ends at y=-56, the jaw at y=92."""
    p=p.to(T(s=s))
    both(p,lambda q:(q(blob((22,-34),(44,-52),(60,-46),(63,-24),(56,2),(46,22),(36,30),(30,8)),SKB,9,eng=[spline([(54,-38),(54,-16),(43,14)])],ewidth=1.6),
        q(blob((24,16),(40,18),(38,40),(27,62),(15,76),(12,50)),SKB,7,eng=[spline([(33,24),(31,42),(21,64)])],ewidth=1.4)))
    p(blob((-12,40),(12,40),(9,84),(0,94),(-9,84)),SKD,6)
    p(blob((0,-58),(-22,-56),(-40,-42),(-46,-18),(-38,4),(-27,20),(-20,44),(-15,68),(-7,86),(0,90),(7,86),(15,68),(20,44),(27,20),(38,4),(46,-18),(40,-42),(22,-56)),SKB,15,eng=[spline([(-12,14),(-10,40),(-6,70)]),spline([(12,14),(10,40),(6,70)])],ewidth=1.8)
    both(p,lambda q:q(blob((3,-14),(16,-24),(38,-34),(47,-28),(38,-20),(20,-8),(8,-2)),SKB,5,shadow=.5))
    def eyes(q):
        q(blob((8,2),(20,-8),(36,-17),(34,-4),(22,8),(12,10)),DARK,3,shadow=0,outline=.5); q(blob((26,-31),(36,-41),(41,-36),(33,-29)),DARK,2,shadow=0,outline=.4); q(blob((21,17),(28,9),(30,15),(23,25)),DARK,2,shadow=0,outline=.4)
        q(blob((2,38),(6,46),(6,58),(2,54)),DARK,2,shadow=0,outline=.3); q(taper([(12,58),(12,70),(7,82)],[6,5,1]),SKB,2.4,shadow=.5)
    both(p,eyes)
def slain(p,l,s,w=36,g=46,out=0,bite=20):
    """Sword from above through the skull. Origin at the middle of the skull; out = how far the tip shows below."""
    p=p.to(T(s=s)); top=92+out-l; sw=p.to(T(0,top,180)); warb(sw,l,w,g); zskull(p); y=-58+bite
    p(poly((-w*.62,y-9),(-w*.3,y-4),(0,y+6),(w*.34,y-2),(w*.7,y-10),(w*.58,-60),(-w*.56,-60)),DARK,2,shadow=0,outline=.3)
    for q in ([(-w*.4,y-6),(-w*.62,y+4),(-w*.5,y+10),(-w*.9,y+20)],[(w*.42,y-4),(w*.6,y+6),(w*.98,y+11)],[(0,y+2),(-2,y+10),(3,y+17)]): p(taper(q,[4,2.8,.7],smooth=False),DARK,1,shadow=0,outline=0)
    warb(sw,l,w,g,y-top)
def dusk(p,pts,w): p(taper(pts,w),Mat('#08060e #17121f #2b2338 #4a4060','smoke',.7,0,alpha=.6),w[1]*.5,shadow=0,outline=0)
def cap_ar(p,side):
    q=p.to(T(-56,0,0,.94)); q.glow(circle(0,54,58),'#1c142e',26,.8); slain(q.to(T(0,32)),216,.88,34,42,14)
def p_ar(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,124),'#1a1428',20,.5)
    n=12; hs=(27,22,30,24,28,21)
    for i in range(n):
        a=i*30+15; h=hs[i%6]; k=5*(-1)**i; c(Shape([np.array([polar(a-15+k*.5*(t),R+3+(h-3)*t) for t in (0,1)]+[polar(a+z,R+h-4+4*math.cos(math.radians(z*6))) for z in np.linspace(-15+k*.5+3,15-k*.5-3,7)]+[polar(a+15-k*.5*t,R+3+(h-3)*t) for t in (1,0)]+[polar(a+z,R+3) for z in np.linspace(15,-15,7)])]),(STA,STB,STC)[i%3],5.5); c(taper([polar(a-9,R+14),polar(a,R+16),polar(a+10,R+13)],[1.2,5,1]),DST,1.6,shadow=0,outline=.4)
    c(band(R,R+6),DST,3,shadow=.5); slain(c.to(T(0,-138)),150,.6,36,34,-26)
    q=c.to(T(0,R+17)); q(poly((-24,-13),(24,-13),(18,8),(0,20),(-18,8)),DST,6); q(gem(16,18),VIO,4,shadow=.3)
def c_ar(p): warb(p.to(T(-62,2,90)),142,27,34); zskull(p.to(T(6,-2)),.56)
def em_ar(p): slain(p.to(T(0,-30)),170,.36,40,40,0)
def cr_ar(p): p(poly((-17,5),(-20,-8),(-9,-20),(9,-20),(20,-8),(17,5)),STB,5.5,eng=[ln((0,-18),(0,-6))],ewidth=1.5); p(gem(11,12).tf(T(0,-5)),VIO,3,shadow=.3)
@edge('WARRIOR_ARMS',cr_ar)
def f(s):
    """Pieces of old blades, forged end to end into one."""
    ring=s.kind not in ('bar','window')
    if ring and ('crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo')): return
    s.fog('#07060b #16121e #2e283c',reach=28,dens=.5,turb=1.2,cell=64,alpha=.5); s.fog('#0c0a10 #28242f #565060',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.16)
    z=1.55 if ring else 1; s.rail(DST,-8,(20 if ring else 12),0,8,bevel=8)
    def pc(p,g,i):
        p=p.to(T(s=z,sx=.67) if ring else T()); h,m=((21,STA),(24,STB),(20,STC),(23,STA))[i%4]; w=43.4; d=9
        B=lambda k,o=0:poly((-w+o,5),*[(-w+d*(1-t)*.2+t*(2*w)+(1 if t>.5 else 1)*(-d*.5+d*t) if 0 else -w+t*2*w+(t<.02)*d*.9-(t>.98)*0, -(h*k)*(.72+.28*math.sin(math.pi*min(1,.12+t*.88)))) for t in np.linspace(0,1,15)],(w+d*.6-o,5))
        p(B(1),m,6.5); p(taper([(-w+15,-h*.4),(-4,-h*.47),(w-9,-h*.38)],[1.2,3.4,1]),DST,1.6,shadow=0,outline=.4)
    run(s,pc,119.38*.72 if ring else 86,'front' if not ring else 'back',corner=0)
    s.rail(DST,-7.8,-3.6 if not ring else -1,0,3,layer='front',bevel=2.4); isinstance(s.HW,(int,float)) and s.kind=='bar' and [cr_ar(Pen(s.front,T(x*(s.HW+3),y*(s.HH+3),r,1.35))) for x,y,r in ((1,-1,45),(1,1,135),(-1,1,225),(-1,-1,315))]
# ---- Fury: Gorehowl
def gore(p,h0=-104,h1=112,s=1,rags=1):
    """Gorehowl, standing. Blade to the left (-x), haft on the y axis, head around y=-46."""
    p=p.to(T(s=s))
    p(taper([(0,h0),(0,h1)],[12,12],smooth=False),HFT,5.5)
    for a,b in ((6,40),(62,h1-8)): p(poly((-7.4,a),(7.4,a),(7.4,b),(-7.4,b)),HID,4.6,eng=[[(-8,y),(8,y+6)] for y in np.arange(a+3,b-4,7)],ewidth=1.5)
    if rags:
        for q,w in (([(5,2),(20,16),(17,42),(26,64)],[8,13,11,3]),([(4,4),(9,24),(5,50),(11,78)],[7,11,9,2.5])): p(taper(q,w),HIE,3.4)
    # blade: thick black iron, a long worn edge with the notches that make it sing
    B=np.vstack([spline([(-4,-78),(-26,-73),(-46,-88),(-61,-108)]),spline([(-61,-108),(-82,-78),(-88,-44),(-81,-8),(-58,24)]),spline([(-58,24),(-46,0),(-26,-14),(-4,-16)])])
    hole=lambda x,y,a:lens(27,10,0).tf(T(x,y,a)).polys[0]
    p(Shape([B],[hole(-44,-56,-72),hole(-46,-40,-94),hole(-41,-26,-112)]),BKI,8,eng=[spline([(-14,-68),(-36,-71),(-52,-88)]),spline([(-14,-26),(-34,-18),(-50,2)])],ewidth=2)
    o=spline([(-61,-108),(-82,-78),(-88,-44),(-81,-8),(-58,24)],n=10); i=spline([(-61,-108),(-72,-76),(-75,-44),(-70,-12),(-58,24)],n=10); o=o.copy()
    for k,d in ((9,8),(10,4),(17,10),(18,5),(24,7),(31,11),(32,5)): o[k,0]+=d
    p(Shape([np.vstack([o,i[::-1]])]),EDG,3.6,shadow=.25)
    for k,d in ((9,8),(17,10),(24,7),(31,11)): x,y=o[k]; p(poly((x-d-5,y-5),(x,y),(x-d-5,y+5)),Mat('#000000 #000000 #000000 #000000',alpha=1),1,shadow=0,outline=0) if 0 else None
    p(poly((4,-66),(20,-72),(36,-56),(24,-44),(20,-30),(4,-28)),BKI,6,eng=[ln((8,-48),(26,-55))],ewidth=1.6)
    p(pill(24,64,0,-47,6),BKI,6); [p(circle(0,y,4.6),EDG,2.6,shadow=.4) for y in (-68,-47,-26)]; p(poly((-9,h0+8),(9,h0+8),(7,h0-6),(0,h0-14),(-7,h0-6)),BKI,5); p(pill(20,17,0,h1,6),BKI,5)
def tusk(p,pts,w,m=None):
    """A heavy tusk with an iron cap at its root."""
    q=spline(pts); p(taper(pts,[w,w*.92,w*.66,w*.16]),TUS,w*.42); d=q[3]-q[0]; a=math.degrees(math.atan2(d[0],-d[1])); p.to(T(q[1][0],q[1][1],a))(pill(w*1.36,w*.9,0,0,3),BKI,3.6)
def hide(p,s=1,m=None):
    """A torn hide, hanging."""
    p=p.to(T(s=s)); p(blob((-44,-70),(-16,-76),(18,-74),(46,-68),(44,-30),(52,6),(40,34),(44,62),(26,56),(16,82),(2,66),(-14,88),(-22,60),(-40,66),(-38,30),(-50,2),(-42,-34)),m or HIE,8,eng=[spline([(-22,-60),(-26,-10),(-16,54)]),spline([(4,-62),(2,0),(8,52)]),spline([(28,-60),(30,-8),(26,42)])],ewidth=2)
def cap_fu(p,side):
    q=p.to(T(-56,0,0,.94)); q.glow(circle(0,10,66),'#100404',24,.7); hide(q.to(T(4,20,-3)),1.04); tusk(q,[(16,92),(-22,112),(-58,92),(-70,56)],17); gore(q.to(T(24,2)),-106,104,1.0)
def p_fu(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,124),'#0c0303',22,.6); gore(c.to(T(-38,-38,-44)),-128,196,1.32,0)
    c(band(R,lambda a:R+27+3.4*math.sin(math.radians(a*5))+2.4*math.sin(math.radians(a*8+40))),HID,9)
    for i in range(20):
        a=i*18+9; q=c.to(T(*polar(a,R+15),a)); [q(taper([(-7,8*z),(7,-8*z)],[3.4,3.4],smooth=False),CRD,1.6,shadow=.5) for z in (1,-1)]
    c(band(R,R+7),BKI,3.4,shadow=.5); q=c.to(T(0,R+16)); both(q,lambda z:tusk(z,[(6,2),(34,0),(62,-14),(80,-40)],17)); q(pill(36,28,0,0,8),BKI,6); q(circle(0,0,7),EDG,4,shadow=.3)
def c_fu(p): both(p,lambda q:tusk(q,[(8,12),(36,16),(62,4),(76,-20)],13)); gore(p.to(T(-22,8,90)),-70,60,.62,0); p(pill(26,24,0,10,7),BKI,5)
def em_fu(p): gore(p.to(T(8,-28)),-74,62,.42,0)
def cr_fu(p): p(blob((-19,4),(-20,-9),(-8,-19),(8,-19),(20,-9),(19,4),(0,7)),BKI,6); p(circle(0,-6,5),EDG,3,shadow=.3)
@edge('WARRIOR_FURY',cr_fu)
def f(s):
    """Dark red hide, stretched over black iron and laced with cord. The hem is torn, not cut."""
    ring=s.kind not in ('bar','window')
    if ring and ('crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo')): return
    s.fog('#040101 #140605 #2c100c',reach=32,dens=.6,turb=1.2,cell=58,alpha=.55); s.fog('#0c0808 #2a1c1a #54423e',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
    z=1.5 if ring else 1; s.rail(HIE,-8,14*z,2.4,7,bevel=8)
    def fl(p,g,i):
        p=p.to(T(s=z)); e=(((-41,-15),(-26,-22),(-6,-20),(14,-25),(38,-17)),((-41,-17),(-20,-25),(4,-21),(24,-22),(40,-14)),((-40,-14),(-22,-20),(2,-25),(22,-20),(39,-18)))[i%3]
        p(blob((-42,4),*e,(43,4),(20,5),(-20,5)),HID,7)
    if ring: s.rail(HIE,-8,32,4,4,seed=2,bevel=8); s.rail(HID,-8,25,4.5,5,bevel=11)
    else: run(s,fl,86,'back',corner=0)
    def lace(p,g,i): p=p.to(T(43*z,0,0,z)); [p(taper([(-5.5,q*8-7),(5.5,-q*8-7)],[3.2,3.2],smooth=False),CRD,1.6,shadow=.6) for q in (1,-1)]
    run(s,(lambda p,g,i:lace(p.to(T(-43*z,-3)),g,i)) if ring else lace,59.7 if ring else 86,'front',corner=0); s.rail(BKI,-7.8,-2.6,0,3,layer='front',bevel=2.8); isinstance(s.HW,(int,float)) and s.kind=='bar' and [cr_fu(Pen(s.front,T(x*(s.HW+3),y*(s.HH+3),r,1.35))) for x,y,r in ((1,-1,45),(1,1,135),(-1,1,225),(-1,-1,315))]
# ---- Protection: the Scale of the Earth-Warder
def scale(p,w,h,m=None):
    """One dragon scale, tip down, root at the origin."""
    p(blob((-w*.44,-4),(-w*.52,h*.34),(-w*.34,h*.7),(0,h),(w*.34,h*.7),(w*.52,h*.34),(w*.44,-4),(0,-9)),m or SCA,w*.26); p(taper([(0,h*.02),(0,h*.45),(0,h*.84)],[w*.1,w*.17,w*.05],smooth=False),m or SCA,w*.09,shadow=.1,outline=.25)
OUT_=[(0,-80),(24,-85),(44,-98),(61,-104),(65,-80),(67,-40),(62,4),(47,46),(24,78),(0,98)]
def shl(k=1,d=0):
    h=np.vstack([spline(OUT_[:4]),spline(OUT_[3:])]); q=np.vstack([h,h[::-1]*[-1,1]]); return q*k+[0,d]
def bulwark(p,rows=6,hole=None):
    """The shield: rows of black scales, embers deep between them, a rim of basalt with raised shoulders. 134 wide, 202 high."""
    p(Shape([shl()]),BAS,8); p(Shape([shl(.9,-1)]),EMD,4,shadow=.3)
    p(poly((-62,-50),(-60,-96),(-30,-84),(0,-74),(30,-84),(60,-96),(62,-50)),SC2,5,shadow=.2); ys=np.linspace(56,-62,rows); [scale(p.to(T(z*x,y,-z*a)),w,34,m) for x,y,w,a,m in ((51,-86,24,6,SC2),) for z in (-1,1)] if 0 else None
    for j,y in enumerate(ys):
        half=np.interp(y+18,[-90,-40,4,46,78,98],[59,60,56,42,22,4]); n=(1,2,3,4,3,4,3,4)[j] if rows==6 else j%2+3; w=2*half/n; xs=[(i-(n-1)/2)*w for i in range(n)]
        for x in sorted(xs,key=lambda v:-abs(v)): scale(p.to(T(x,y,-x*.16)),w*.93,36,SC2 if (j+int(abs(x)>20))%2 else SCA)
    both(p,lambda q:scale(q.to(T(50,-84,-4)),24,34,SCA)); p(Shape([shl()],[shl(.88,-1)]),BAS,6,shadow=.5)
    p(blob((0,-88),(-15,-80),(-12,-52),(0,-36),(12,-52),(15,-80)),SCA,7,shadow=.6); p(taper([(0,-80),(0,-62),(0,-44)],[2,5,1.5]),SCA,2.4,shadow=.1,outline=.25)
def cap_pt(p,side): q=p.to(T(-56,0,0,.94)); q.glow(circle(0,0,70),'#0a0606',24,.6); bulwark(q.to(T(0,4,0,1.1)))
def p_pt(cv):
    c=Pen(cv,T()); q=c.to(T(0,8,0,2.02,sy=.86)); cv.glow(circle(0,0,130),'#0a0606',22,.6)
    q(Shape([shl()]),BAS,6); q(Shape([shl(.91,-1)]),EMD,3,shadow=.3); q(poly((-62,-46),(-60,-96),(-30,-84),(0,-74),(30,-84),(60,-96),(62,-46)),SC2,5,shadow=.2)
    for j,y in enumerate((116,82,44,4,-36,-74,-106)):
        half=np.interp(y+26,[-150,-60,20,80,140,170],[112,118,110,82,38,8]); n=(1,4,5,6,6,6,6)[j]; w=2*half/n
        for x in sorted([(i-(n-1)/2)*w for i in range(n)],key=lambda v:-abs(v)): scale(c.to(T(x,y,-x*.1)),w*.95,54,(SC2,SCA)[(j+int(abs(x)//w))%2])
    both(c,lambda z:scale(z.to(T(100,-142,-6)),42,56,SCA)); q(Shape([shl()],[shl(.9,-1)]),BAS,5,shadow=.5); c(band(R,R+13),BAS,6)
def c_pt(p):
    both(p,lambda q:[scale(q.to(T(x,y,a)),w,h,m) for x,y,a,w,h,m in ((58,-4,-66,26,30,SC2),(38,-6,-46,30,36,SCA),(18,-6,-22,32,40,SC2))]); scale(p.to(T(0,-14)),40,56)
def em_pt(p): bulwark(p.to(T(0,-28,0,.38)),4)
def cr_pt(p): p(blob((-20,5),(-19,-10),(0,-24),(19,-10),(20,5),(0,8)),SCA,6.5,shadow=.5); p(taper([(0,3),(0,-6),(0,-17)],[3,5,1.4]),SCA,2,shadow=.1,outline=.25)
@edge('WARRIOR_PROTECTION',cr_pt)
def f(s):
    """Broad dragon scales that lie over one another like roof tiles, all pointing the same way."""
    ring=s.kind not in ('bar','window')
    if ring and ('crown' in s.kind.lower() or 'medal' in s.kind.lower() or type(s).__name__ in ('Crown','Halo')): return
    s.fog('#050404 #131112 #2c2829',reach=26,dens=.42,turb=1.2,cell=64,alpha=.45); s.fog('#0c0a0a #2c2826 #5c5450',reach=26,dens=.3,turb=1.2,cell=64,layer='mist',alpha=.14)
    z=1.5 if ring else 1; s.rail(BAS,-8,10*z,0,8,bevel=8); s.rail(EMD,1,6*z,0,8,bevel=2,shadow=.2)
    def sc(m):
        def g_(p,g,i): p=p.to(T(s=z)); p(blob((-30,5),(-27,-13),(-8,-23),(16,-22),(33,-13),(42,1),(30,6),(0,6)),m,7); p(taper([(-12,-10),(10,-12),(34,-3)],[3,5.4,1.4]),m,2,shadow=.1,outline=.25); p(taper([(-27,-11),(-31,-4),(-31,3)],[1,3.6,2.4]),EMD,1.2,shadow=0,outline=.3)
        return g_
    run(s,sc(SCA),43*z if ring else 43,'back',corner=0); s.rail(BAS,-7.8,-3,0,3,layer='front',bevel=2.6); isinstance(s.HW,(int,float)) and s.kind=='bar' and [cr_pt(Pen(s.front,T(x*(s.HW+3),y*(s.HH+3),r,1.35))) for x,y,r in ((1,-1,45),(1,1,135),(-1,1,225),(-1,-1,315))]
TH={
 'WARRIOR_ARMS':(Theme('WARRIOR','ARMS','Arms',C('#5c6474','#3c4048','#c8d0dc','#f4f6fa'),DST,DST,STB,VIO,'#8c98b0',lambda t:4.2,cr_ar,em_ar,47),Wrap(N,cap_ar,N,DST),p_ar,c_ar),
 'WARRIOR_FURY':(Theme('WARRIOR','FURY','Fury',C('#7c1c16','#2a2426','#e07c68','#faece8'),HIE,HIE,BKI,HID,'#a02c20',lambda t:4.2,cr_fu,em_fu,47),Wrap(N,cap_fu,N,HIE),p_fu,c_fu),
 'WARRIOR_PROTECTION':(Theme('WARRIOR','PROTECTION','Protection',C('#6c3820','#2c2a2c','#e09c6c','#f8f0ea'),BAS,BAS,SCA,EMD,'#b45c2c',lambda t:4.2,cr_pt,em_pt,47),Wrap(N,cap_pt,N,BAS),p_pt,c_pt)}
for _k,(_f,_c) in E_.items():
    _t,_w,_p,_q=TH[_k]; _w.wrap=_f; _t.corner=_c
