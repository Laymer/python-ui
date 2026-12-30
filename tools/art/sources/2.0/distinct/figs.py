"""What each specialization wears away from its action bar. The large figure of the bar (mask, skull, owl ...) stays on the bar alone.
SPEC: (portrait, minimap top, side piece, window badge), figures of the bar that these places no longer show."""
from kit import *
F={}
def spec(id,*hide):
    def d(f): F[id]=(f(),hide); return f
    return d
# ================= Rogue
@spec('ROGUE_SUBTLETY','shade','dfang')
def _():
    S=Mat('#020203 #100e14 #2c2632 #7c6c80','cloth',.6,.3); G=Mat('#08090c #2c303a #646c7c #dce4f4','hammer',.5,1); B=emit('#6c0408','#e8201c','#ffb8a0'); R=Mat('#120204 #480c14 #94202a #e87068','leather',.6,.4); O=Mat('#030304 #14131a #302c3a #847c94','cloth',.9,.3)
    BM=Mat('#1c0304 #64100f #b4302a #f0a08c','cloth',.35,.5); SM=Mat('#08080c #22202a #4a4656 #a49cb4','cloth',.8,.4); L=Mat('#0a0a10 #34313f #6c667e #d4cce4','cloth',.5,.6); RT=Mat('#30040a #7c1018 #c42c28 #f08c78','smooth',.2,.5)
    ND=Mat('#030305 #0e0d13 #211e29 #4c4658','cloth',.35,.35); MR=Mat('#30040a #96161c #e04038 #ffb4a0','smooth',.2,.7)
    def P(p): # a thin blood moon around the dark of its eclipse, on two folds of smoke
        both(p,lambda q:cv(q,[(4,46),(28,46),(50,34),(66,40)],[14,17,11,1],SM,6)); p(circle(0,0,47),G,5); p(circle(0,0,43),ND,9,shadow=.3)
        p.to(T(rot=-38))(hole(circle(0,0,43),circle(0,-12,37)),MR,6,shadow=.2,outline=.8); both(p,lambda q:cv(q,[(0,50),(18,42),(34,48),(46,60)],[15,12,8,1],O,5))
    def star4(p,r):
        for i in range(4): q=p.to(T(rot=i*90)); q(poly((-r*.1,-r*.12),(-r*.3,-r*.42),(-r*.02,-r),(r*.13,-r*.5),(r*.17,-r*.1)),G,5,eng=[[(0,-r*.2),(-r*.03,-r*.84)]],ewidth=1.5); ln(q,[(-r*.3,-r*.42),(-r*.02,-r)],[1,1.8],B,.8,shadow=0)
        p(hole(circle(0,0,r*.27),circle(0,0,r*.12)),G,4); p(band(r*.12,r*.16),B,1.4,shadow=0)
    def M(p): # raven wings, lighter, with blood on their tips, so that they stand out from the dark ring, a red stone between them
        def w(q):
            for a,l in ((102,64),(88,78),(74,86),(60,84),(46,72),(31,54)):
                z=q.to(T(8,10,a)); z.glow(feather(l,18,-5),'#c01414',7,.4); z(feather(l,21,-5),L,6,shadow=.7,outline=.6,eng=[[(0,-4),(-2,-l*.85)]]+[[(-1,-l*f),(s*6,-l*f-7)] for f in (.4,.6) for s in (-1,1)],ewidth=1.3); z(taper([(-3,-l*.62),(-5,-l*.82),(-5,-l+3)],[1,5,1]),RT,2,shadow=0,outline=0)
            cv(q,[(4,14),(26,-4),(50,-14)],[18,13,3],SM,6)
        both(p,w); p(poly((-17,-8),(0,-32),(17,-8),(11,22),(0,38),(-11,22)),G,6); jew(p,0,0,20,32,R,B,'#ff2020')
    CH=Mat('#101218 #4a5262 #98a2b8 #f4f8ff','smooth',.3,1)
    def Fk(p): # a hooked blade on its chain
        [p.to(T(x,y))(hole(circle(0,0,8,11),circle(0,0,3.6,6.4)),CH,3,shadow=.6) for x,y in ((5,27),(5,57))]; [p.to(T(x,y))(pil(7,22),CH,3,shadow=.6) for x,y in ((5,42),(5,71))]; jew(p,5,88,22,28,CH,B,'#ff2020'); p.to(T(2,2)).glow(taper([(0,0),(24,-50),(-20,-84)],[10,18,4]),'#c01818',12,.4)
        p(poly(*[tuple(v) for v in spline([(-6,10),(18,-22),(20,-58),(-34,-88)],n=10)],*[tuple(v) for v in spline([(-34,-88),(44,-84),(50,-34),(12,16)],n=10)]),G,9,eng=[spline([(8,2),(33,-34),(20,-74)])],ewidth=2); ln(p,[tuple(v) for v in spline([(-4,8),(18,-22),(20,-58),(-30,-87)],n=6)],[1]+[3]*17+[1],B,1,shadow=0)
        p(pil(30,14,3,12,4),R,4); p(circle(3,12,6),G,3); drp(p,20,-40+14,.5,B,'#e02020')
    return P,M,Fk,lambda p:star4(p.to(T(rot=18)),52)
@spec('ROGUE_ASSASSINATION','king','kdag','slain2')
def _():
    G=Mat('#160b02 #60400f #b88a34 #ffe8a0','hammer',.6,1); N=Mat('#030404 #101a17 #263a32 #6c9080','leather',.6,.5); GL=Mat('#04140c #14482c #3c9464 #c4ffdc','smooth',.2,1); V=emit('#2c7c08','#90ec20','#f0ffb0'); PT=Mat('#08020c #26103a #56307c #b48ce0','cloth',.5,.4); L1=Mat('#020a04 #0e3416 #2c7034 #a0e08c','grain',.4,.4); TH=Mat('#060804 #242c14 #525c30 #a8b478','grain',.8,.3)
    def P(p): # a black lotus
        p.glow(circle(0,4,36),'#68c818',14,.5)
        for a,l in ((-78,50),(78,50),(-52,56),(52,56),(-26,60),(26,60)): p.to(T(0,26,a))(lens(l,24),PT,6,eng=[[(0,-4),(0,-l*.86)]],ewidth=1.5)
        for a,l in ((-38,38),(38,38),(-14,46),(14,46)): p.to(T(0,28,a))(lens(l,20),N,5,eng=[[(0,-4),(0,-l*.8)]],ewidth=1.2)
        both(p,lambda q:q.to(T(6,30,106))(leaf(46,19),L1,4,eng=[[(0,0),(0,-38)]])); p(circle(0,20,10),G,4); p(circle(0,20,6),V,3,shadow=.2)
    def M(p): # thorned vine with deadly berries
        def w(q):
            cv(q,[(0,18),(30,4),(58,16),(80,-4),(70,-24),(58,-12)],[10,10,8,6,4,1],TH,4); [q.to(T(x,y,a))(poly((-5,3),(0,-15),(5,3)),TH,3) for x,y,a in ((18,6,-10),(44,7,20),(66,12,60),(79,-10,70))]
            [q.to(T(x,y,a))(leaf(l,17),L1,4,eng=[[(0,0),(0,-l*.8)]]) for x,y,a,l in ((28,6,-30,30),(52,14,150,28),(40,8,140,26))]; [orb(q,x,y,7,GL,V,'#80e020') for x,y in ((60,-28),(34,26),(74,18))]
        both(p,w); p(circle(0,8,22),G,6); p(circle(0,8,16),DK,3); skullv(p.to(T(0,8,0,.5)))
    def skullv(p): cv(p,[(-12,20),(14,8),(-10,-6),(8,-20),(-2,-28)],[2,10,10,9,5],GL,4); p(blob((-8,-26),(0,-36),(10,-28),(6,-18),(-4,-18)),GL,4); p(circle(3,-27,2),V,1,shadow=0)
    def Fk(p): # a flask of venom, corked, on a strap
        p(pil(26,56,0,-66,6),N,5,eng=[[(-9,-88),(-9,-46)],[(9,-88),(9,-46)]]); p(hole(pil(34,22,0,-70,4),pil(20,10,0,-70,2)),G,4); p.glow(circle(0,30,38),'#70d818',18,.6)
        p(Shape([np.vstack([[(-11,-46),(-11,-12)],spline([(-11,-12),(-36,8),(-46,38),(-32,68),(0,78)]),spline([(0,78),(32,68),(46,38),(36,8),(11,-12)]),[(11,-12),(11,-46)]])]),GL,10); p(Shape([np.vstack([[(-39,28),(-20,22),(0,29),(20,22),(39,28)],spline([(39,28),(39,48),(26,64),(0,71)]),spline([(0,71),(-26,64),(-39,48),(-39,28)])])]),V,8,shadow=.1); [p(circle(x,y,r),WH,1.4,shadow=0,outline=.4) for x,y,r in ((-12,44,3.4),(10,36,2.4),(4,54,4),(-20,34,2))]
        cv(p,[(-28,6),(-35,24),(-33,44)],[1,4,1],WH,1,shadow=0,outline=0); p(pil(30,9,0,-14,3),G,3); p(pil(20,20,0,-48,4),TH,4)
    def W(p): cv(p,[(-46,-30),(-16,-46),(0,-20)],[1,8,8],TH,3); drp(p,-4,12,2.0,V,'#80e020'); drp(p,32,-14,.8,V,'#80e020')
    return P,M,Fk,W
@spec('ROGUE_COMBAT','admiral','dread')
def _():
    G=Mat('#1a0e02 #74500f #cc9c38 #fff0b0','hammer',.5,1); W_=Mat('#0a0401 #3c1e0c #784824 #c89458','grain',1.1,.3); C=Mat('#160204 #6c1016 #b42c2c #f89478','cloth',.8,.25); I=Mat('#06080c #28303c #5c6878 #c4d0e0','hammer',.7,.9); RP=Mat('#1c1206 #6a4c22 #b08c50 #ecd8a0','cloth',.8,.25); E_=emit('#a01008','#ff5c20','#ffe0a0'); SE=Mat('#04101c #103c54 #2c7c94 #a4e4ec','smooth',.3,.7)
    def P(p): # a ship's compass
        p(circle(0,0,47),G,9); p(circle(0,0,37),DK,4); p(circle(0,0,35),RP,3,shadow=0); [ln(p,[polar(a,28),polar(a,34)],2.4,W_,1) for a in range(0,360,30)]
        for i in range(4): q=p.to(T(rot=i*90)); q(poly((-7,-6),(0,-33),(0,0)),W_,2); q(poly((7,-6),(0,-33),(0,0)),G,2)
        q=p.to(T(rot=38)); q(poly((-6,0),(0,-31),(6,0)),C,3); q(poly((-6,0),(0,31),(6,0)),I,3); p(circle(0,0,6),G,3); p(pil(16,13,0,-51,5),G,4)
    def M(p): # a galleon under red sails
        p(blob((-84,20),(-44,27),(0,29),(44,27),(84,20),(58,44),(-58,44)),SE,6); p(Shape([np.vstack([spline([(-64,4),(-36,14),(20,14),(66,-4)]),spline([(66,-4),(56,20),(38,36),(-36,36),(-56,22),(-64,4)])])]),W_,8,eng=[spline([(-56,14),(-20,22),(56,12)]),spline([(-50,24),(-10,30),(48,22)])],ewidth=1.6); ln(p,[(62,-2),(88,-18)],[5,2],W_,2)
        for x,h,w in ((-34,42,30),(4,54,38),(38,40,28)): ln(p,[(x,12),(x,-h)],4,W_,2); p(blob((x-w*.44,-h+5),(x+w*.4,-h+5),(x+w*.62,-h*.35),(x+w*.44,6),(x-w*.44,6),(x-w*.2,-h*.35)),C,6,eng=[spline([(x-w*.3,-h*.3),(x+w*.55,-h*.3)])],ewidth=1.4)
        [p(circle(x,24,3.6),G,2) for x in (-30,-10,10,30)]; cv(p,[(-88,38),(-62,30),(-34,40),(-4,32),(28,40),(58,31),(88,38)],[2,7,5,7,5,7,2],SE,2.6)
    def Fk(p): # an anchor wound with rope
        p(hole(circle(0,-76,15),circle(0,-76,8)),I,5); ln(p,[(0,-62),(0,66)],[13,17],I,6); p(pil(66,12,0,-44,5),W_,5); both(p,lambda q:(q(circle(33,-44,8),G,4),cv(q,[(0,74),(30,66),(48,40),(50,18)],[18,16,12,8],I,6),q(poly((36,26),(52,-6),(64,32)),I,5)))
        p(poly((-12,64),(0,90),(12,64)),I,5); cv(p,[(-10,-62),(30,-26),(-24,6),(26,34),(-22,60),(-40,84)],[7]*6,RP,3,eng=[]); p(circle(0,-44,8),G,4); p(circle(0,-44,4),E_,2,shadow=0)
    def W(p): # a gold coin
        p(circle(0,0,46),G,9); p(band(33,37),W_,2,shadow=.2); [p(circle(*polar(a,41.5),2.4),G,1.4) for a in range(0,360,24)]; both(p,lambda q:q.to(T(0,2,45))(poly((-4,24),(-4,-16),(0,-27),(4,-16),(4,24)),G,3)); p(circle(0,2,8),C,3)
    return P,M,Fk,W
# ================= Druid
@spec('DRUID_BALANCE','moonkin')
def _():
    S=Mat('#10141f #485470 #8e9cba #eef4ff','brushed',.5,1); N=Mat('#02030a #0e1630 #223262 #6078bc','cloth',.6,.4); L=emit('#4460c0','#c4d6ff','#ffffff'); St=Mat('#2a3350 #7280a8 #b8c6e4 #f6faff','stone',.45,.6)
    def ray(p,n,r,k,m): p(star(n,r,r*k),m,r*.16)
    def P(p): # the star of Elune
        p.glow(circle(0,0,34),'#90b0ff',18,.7); ray(p.to(T(rot=22.5)),8,40,.4,N); q=p; [q.to(T(rot=a))(lens(52 if a%90==0 else 36,15),S,5,eng=[[(0,-6),(0,-44 if a%90==0 else -28)]],ewidth=1.4) for a in (45,135,225,315,0,90,180,270)]; orb(p,0,0,13,S,L,'#a8c0ff')
    def M(p): # waxing, full and waning moon
        cv(p,[(-90,30),(-46,14),(0,8),(46,14),(90,30)],[1,5,6,5,1],S,2.4); both(p,lambda q:(q.glow(circle(48,-4,22),'#7c9cf0',10,.5),q(circle(48,-4,23),N,6),q(crescent(23,20,10,90),St,5,shadow=.2).to(T(0,0)) if 0 else q.to(T(48,-4))(crescent(23,20,9,-60),St,5,shadow=.2),q(circle(80,10,8),N,3),q.to(T(80,10))(crescent(8,7,3,-60),L,2,shadow=0)))
        p.glow(circle(0,-8,34),'#a8c0ff',16,.7); p(circle(0,-8,35),S,6); p(circle(0,-8,30),St,14,shadow=.1); [p(circle(x,y,r),S,1.6,shadow=0,outline=.3) for x,y,r in ((-10,-16,6),(9,-4,7.5),(-6,8,4),(12,-22,3.4))]
    def Fk(p): # the scythe of Elune
        cv(p,[(2,92),(-6,40),(4,-10),(-2,-66)],[8,10,10,9],St,4); p.glow(taper([(0,-60),(40,-78),(52,-20)],[10,16,3]),'#90b0ff',12,.5); p(Shape([np.vstack([spline([(-14,-74),(20,-92),(50,-66),(54,-12)]),spline([(54,-12),(38,-46),(16,-58),(-8,-52)])])]),S,8,eng=[spline([(0,-70),(26,-76),(46,-46)])],ewidth=1.8)
        cv(p,[(-10,-62),(-30,-70),(-40,-54)],[12,8,1],S,4); orb(p,-2,-62,13,S,L,'#a8c0ff'); [fea(p.to(T(-4,34+i*3,150+i*30)),40-i*3,14,(N,S,N)[i]) for i in range(3)]; p(pil(15,10,-4,32,4),S,3)
    def W(p): # a falling star
        for a,l,w in ((-62,88,24),(-48,80,16),(-76,78,14)): p.to(T(18,16,a-(-62)-62+0))(taper([(0,0),(0,-l*.5),(0,-l)],[w,w*.5,1]),(N,S,S)[int(w<20)],4)
        p.to(T(18,16)).glow(circle(0,0,20),'#b8d0ff',14,.7); p.to(T(18,16,12))(star(5,32,14),L,8)
    return P,M,Fk,W
@spec('DRUID_FERAL','panther','fangblade','paw2')
def _():
    K=Mat('#020203 #100e12 #2a262c #6c6470','fur',1,.25); I=Mat('#2c2214 #a08a5c #e8d8b0 #ffffff','grain',.3,.6); O=Mat('#120903 #4c2e12 #92622a #e8b86c','hammer',.6,.9); A=emit('#7a2402','#ff8a20','#ffe0a0'); H=Mat('#0a0402 #3c1e0c #74441e #c89058','leather',.8,.3)
    def claw(p,l,w,b): p(poly(*[tuple(v) for v in spline([(-w*.5,0),(-w*.4+b*.3,-l*.5),(b,-l)])],*[tuple(v) for v in spline([(b,-l),(w*.5+b*.5,-l*.45),(w*.5,0)])]),I,w*.34,eng=[spline([(0,-4),(b*.4+w*.1,-l*.5),(b*.95,-l*.86)])],ewidth=1.3)
    def P(p): # a necklace of claws around amber
        [claw(p.to(T(x,12-abs(x)*.12,x*.95)),l,17,x*.12) for x,l in ((-36,44),(36,44),(-19,52),(19,52),(0,58))]; cv(p,[(-48,2),(-24,16),(0,20),(24,16),(48,2)],[9,12,14,12,9],H,4,eng=[]); [p(circle(x,y,6),O,3) for x,y in ((-34,11),(34,11))]; orb(p,0,20,16,O,A,'#ff9020')
    def M(p): # a cat's eye between claw marks: tall slit, fibres in the iris, a dark rim that runs down at the corners
        both(p,lambda q:[cv(q,L_,[1,8,1],A,2) for L_ in ([(56,26),(71,0),(93,-24)],[(68,32),(82,10),(98,-6)])])
        E1,E2,E3,E4,RM=Mat('#3c1804 #8c4a0c #c87c1c #f0b858','smooth',0,.3),Mat('#a85c10 #d89428 #f0c04c #ffe898','smooth',0,.3),Mat('#5c5c10 #98a020 #c8cc48 #f0f0a0','smooth',0,.3),emit('#fff4d8','#ffffff','#ffffff'),Mat('#010102 #08070a #17151a #4c4650','smooth',0,.5)
        lid=lambda k,l=1:[(-46*k*l,9*k),(-34*k,-13*k),(-17*k,-28*k),(2*k,-32*k),(21*k,-27*k),(36*k,-12*k),(46*k*l,9*k),(32*k,22*k),(15*k,30*k),(-2*k,32*k),(-19*k,29*k),(-34*k,21*k)]
        p(blob(*[(x*1.2,y*1.22) for x,y in lid(1)]),K,8); p(blob(*lid(1,1.08)),RM,4,shadow=.4)
        p(blob(*lid(.84)),E1,5,shadow=.2)
        R=lambda a,k:(math.sin(a)*32*k,-math.cos(a)*25*k)
        for i in range(56):
            a=i*math.tau/56; k=(1,.86,.95,.8)[i%4]; p(taper([R(a,.3),R(a,k)],[2.6,.8],smooth=False),(E2,E1)[i%2],.6,shadow=0,outline=0)
        p(blob(*[R(a*math.tau/16,.52) for a in range(16)]),E3,3,shadow=0,outline=0)
        for i in range(28): a=(i+.5)*math.tau/28; p(taper([R(a,.3),R(a,.62)],[2,.6],smooth=False),E2,.5,shadow=0,outline=0)
        p(blob((0,-26),(-5,-12),(-7,1),(-5,14),(0,26),(5,14),(7,1),(5,-12)),DK,1.5,shadow=0,outline=.2)
        p(taper(spline([(-37,3),(-20,-19),(1,-25),(22,-19),(37,3)]),[1,4,6,4,1]),RM,1,shadow=.5,outline=0) # shade of the upper lid
        p(circle(-12,-11,4.4,3.4),E4,1,shadow=0,outline=0); p(circle(12,12,2),E4,.6,shadow=0,outline=0)
    def Fk(p): # totem staff with paw and feathers
        ln(p,[(0,92),(0,-30)],[9,11],H,4,eng=[[(-6,y),(6,y+5)] for y in range(-10,80,10)]); [fea(p.to(T(s*7,2,180-s*a)),l,16,(K,H)[i%2]) for s in (-1,1) for i,(a,l) in enumerate(((36,54),(16,64)))]; p(circle(0,-46,43),O,8); p(circle(0,-46,34),K,5)
        q=p.to(T(0,-38)); q.glow(circle(0,0,18),'#ff8018',12,.4,False); q(blob((0,-6),(-13,4),(-15,15),(0,13),(15,15),(13,4)),A,5); [q.to(T(x,y,a))(circle(0,0,5.4,8),A,4) for x,y,a in ((-20,-5,-26),(-8,-17,-8),(8,-17,8),(20,-5,26))]
        p(pil(22,12,0,2,4),O,4)
    def W(p): # three slashes
        for x in (-24,0,24): L_=[(x+17,-44),(x+3,-6),(x-15,44)]; p.glow(taper(L_,[4,13,4]),'#ff8018',8,.6); cv(p,L_,[1,14,1],O,3); cv(p,L_,[1,8,1],A,2,shadow=0)
    return P,M,Fk,W
@spec('DRUID_RESTORATION','worldtree')
def _():
    T1=Mat('#04100c #124034 #2c8068 #a4f0cc','grain',.5,.5); T2=Mat('#020a08 #0a2c24 #1c5c48 #6cc09c','grain',.7,.3); Pk=Mat('#2c1844 #8064b8 #ccb4f0 #ffffff','smooth',.2,.7); G=Mat('#1a0d02 #66460f #b48a30 #ffe8a0','hammer',.6,.9); L=emit('#189860','#80ffc0','#f0fff4')
    def M(p): # a dream lotus on its leaves
        both(p,lambda q:[q.to(T(16+i*8,22-i*3,102-i*14))(leaf(72-i*13,27),(T1,T2,T1)[i],5,eng=[[(0,-2),(0,-(60-i*13))]],ewidth=1.5) for i in range(3)]); p.glow(circle(0,0,36),'#60ffb0',16,.55)
        for a,l in ((-72,44),(72,44),(-48,52),(48,52),(-24,58),(24,58),(0,60)): p.to(T(0,28,a))(lens(l,23),Pk,6,eng=[[(0,-6),(0,-l*.8)]],ewidth=1.1)
        for a in (-32,32,0): p.to(T(0,32,a))(lens(36,18),T1,5)
        orb(p,0,18,9,G,L,'#80ffc0')
    def Fk(p): # a glowing seed that hangs from a vine
        ivy(p,[(-34,-90),(-4,-72),(18,-44),(0,-20)],8,T2,(T1,T2),28,6,3); p.glow(circle(0,30,36),'#50f0a0',20,.7); p(lens(108,62).tf(T(0,86)),L,16); both(p,lambda q:(q(Shape([np.vstack([spline([(0,-24),(30,6),(36,42),(0,88)]),spline([(0,88),(16,46),(14,10),(0,-24)])])]),T1,7,eng=[spline([(6,-10),(25,20),(24,48)])],ewidth=1.5)))
        [p.to(T(0,-18,a))(leaf(l,22),T2,4,eng=[[(0,0),(0,-l*.8)]]) for a,l in ((-118,42),(118,42),(-70,34),(70,34))]; p(circle(0,-18,9),G,4)
    def W(p): # one leaf with light in its veins
        p.to(T(-24,40,30))(leaf(100,58),T1,9); q=p.to(T(-24,40,30)); q.glow(taper([(0,0),(0,-84)],[4,2]),'#80ffc0',6,.7,False); ln(q,[(0,14),(0,-86)],[6,1.4],L,1.4,shadow=0); [ln(q,[(0,-y),(s*17,-y-15)],[3,.8],L,1,shadow=0) for y in (18,36,54) for s in (-1,1)]
    return None,M,Fk,W
# ================= Hunter
@spec('HUNTER_BEASTMASTERY','hshield','axe3')
def _():
    H=Mat('#0a0502 #3a2210 #74502c #cc9c68','leather',.8,.35); I=Mat('#2c2214 #a08a5c #e8d8b0 #ffffff','grain',.35,.6); Z=Mat('#1c0e02 #6c4410 #b8842c #ffe09c','hammer',.6,1); A=emit('#c05c08','#ffa828','#fff0b0'); R=Mat('#200604 #6c1c12 #ac402c #f09478','cloth',.8,.25); W_=Mat('#0c0502 #402410 #7c5028 #c89460','grain',1,.3)
    def tusk(p,q,w): cv(p,q,[w,w*.92,w*.62,1.4],I,w*.4,eng=[]); c=spline(q); [p(circle(*c[k],w*f),Z,3) for k,f in ((2,.6),(11,.56))]
    def P(p): both(p,lambda q:tusk(q,[(8,26),(42,20),(54,-14),(36,-48)],21)); p(circle(0,20,22),Z,7); orb(p,0,20,15,H,A,'#ffa020'); [p.to(T(x,-6,x*.6))(poly((-5,4),(0,-26),(5,4)),I,3) for x in (-14,0,14)]
    def M(p): # a great war horn
        p(Shape([np.vstack([spline([(-86,-30),(-50,14),(10,30),(62,6),(80,-34)]),spline([(80,-34),(46,-26),(34,-14),(0,-2),(-42,-8),(-78,-36)])])]),I,13,eng=[spline([(-66,-14),(-20,16),(40,4)])],ewidth=1.8); p.to(T(63,-30,-14))(circle(0,0,21,9),Z,5)(circle(0,0,15,5),DK,2)
        for x,y,a,h in ((-46,2,-38,26),(-8,13,-8,34),(28,5,24,38)): p.to(T(x,y,a))(pil(12,h,0,0,3),Z,4)
        cord(p,[(-46,14),(-20,38),(10,40),(28,24)],5,H); [fea(p.to(T(x,y,180+a)),30,13,(R,I,R)[i]) for i,(x,y,a) in enumerate(((-22,34,14),(-6,38,0),(10,36,-14)))]
    def Fk(p): # two hunting spears tied through a hide drum
        both(p,lambda q:(ln(q,[(-24,92),(26,-52)],8,W_,3),q.to(T(26,-52,19))(poly((-9,6),(-14,-14),(0,-44),(14,-14),(9,6)),Z,6,eng=[[(0,0),(0,-34)]]),q(circle(23,-44,7),R,3))); p(circle(0,20,36),W_,8); p(circle(0,20,29),I,5,shadow=.2); [ln(p,[(polar(a,26)[0],20+polar(a,26)[1]),(polar(a,36)[0],20+polar(a,36)[1])],3,H,1.4) for a in range(0,360,36)]
        p.to(T(0,20))(hole(circle(0,0,17),circle(0,0,12)),R,1.4,shadow=0); p(circle(0,20,5),R,1.4,shadow=0); [fea(p.to(T(x,54,180-x*.7)),36,14,(R,H,R)[i]) for i,x in enumerate((-16,0,16))]
    def W(p): # an arrowhead of knapped stone in amber light
        p.glow(circle(0,0,30),'#ffa020',14,.5); p(blob((0,-50),(-15,-18),(-30,14),(-12,12),(-9,34),(0,30),(9,34),(12,12),(30,14),(15,-18)),A,9,eng=[[(0,-44),(-4,0),(0,26)],[(-4,-10),(-20,8)],[(-2,-16),(14,-2)],[(-3,4),(12,8)]],ewidth=2); p(pil(24,9,0,18,3),H,3); p(pil(24,5,0,26,2),H,2)
    return P,M,Fk,W
@spec('HUNTER_MARKSMANSHIP','garrow','grip','strg')
def _():
    S=Mat('#182028 #7c8c98 #ccd8e0 #ffffff','brushed',.4,1); W_=Mat('#0c0704 #3c2817 #7a5a38 #d4b488','grain',.9,.35); G1=Mat('#04140a #14502a #3c9048 #b4e8a0','grain',.4,.4); L=emit('#2c90b8','#90e4f8','#f0ffff'); Fw=Mat('#4c5058 #b4bcc4 #f0f4f8 #ffffff','cloth',.3,.4); Fb=Mat('#101c24 #345060 #6c94a4 #d4f0f8','cloth',.4,.4); H=Mat('#0a0503 #3c2212 #744a2a #c89868','leather',.7,.35)
    def P(p): # owl feathers fanned behind a moonstone
        for a,l in ((-66,44),(66,44),(-44,52),(44,52),(-22,58),(22,58),(0,62)): fea(p.to(T(0,24,a)),l,19,Fw if abs(a)%44==0 else Fb)
        both(p,lambda q:q.to(T(4,28,98))(leaf(40,17),G1,4,eng=[[(0,0),(0,-32)]])); orb(p,0,24,16,S,L,'#70d8ff')
    def arr(p,l,m=None): ln(p,[(0,l*.5),(0,-l*.5)],5,W_,2.4); p.to(T(0,-l*.5+4))(poly((-10,4),(0,-26),(10,4),(0,-1)),S,4); [p.to(T(0,l*.5-6-i*8))(poly((0,0),(s*12,8),(s*12,16),(0,9)),Fw if i%2 else Fb,2) for i in range(3) for s in (-1,1)]
    def M(p): # two arrows crossed over a wreath
        both(p,lambda q:ivy(q,[(4,38),(44,30),(72,2),(74,-28)],6,W_,(G1,),24,8,4)); both(p,lambda q:arr(q.to(T(0,2,66)),142)); p(hole(circle(0,2,17),circle(0,2,8)),S,5); p.glow(circle(0,2,7),'#70d8ff',8,.6,False); p(circle(0,2,8),L,3,shadow=.1)
    def Fk(p): # a full quiver
        for x,a in ((-15,-9),(15,9),(0,0)): q=p.to(T(x,-46,a)); ln(q,[(0,20),(0,-44)],4.6,W_,2); [q.to(T(0,-14-i*9))(poly((0,0),(s*12,-9),(s*12,-19),(0,-10)),(Fb,Fw)[(i+(x==0))%2],2.4) for i in range(3) for s in (-1,1)]
        p(poly((-27,-38),(27,-38),(20,76),(12,90),(-12,90),(-20,76)),H,11,eng=[[(-19,-20),(-13,72)],[(19,-20),(13,72)]],ewidth=1.8); p(pil(62,16,0,-36,6),S,5); p(pil(46,11,0,50,4),S,4); q=p.to(T(0,8)); q(gem(26,44),S,4); q(gem(16,30),L,5,shadow=.2); q.glow(gem(10,18),'#70d8ff',9,.6,False); cv(p,[(24,-30),(46,0),(42,40),(19,56)],[7,7,7,7],H,3)
    def W(p): # a hawk's eye sight
        p.glow(circle(0,0,34),'#60ccf0',12,.5); p(hole(circle(0,0,40),circle(0,0,31)),S,5); [p.to(T(rot=a))(poly((-5,-50),(5,-50),(0,-17)),S,3) for a in (0,90,180,270)]; [ln(p,[polar(a,24),polar(a,31)],3,Fb,1.4) for a in range(15,360,30)]; p(circle(0,0,11),L,5)
    return P,M,Fk,W
@spec('HUNTER_SURVIVAL','spear','trap2')
def _():
    I=Mat('#0a0a0b #34383c #74797e #e8ecf0','hammer',.7,.9); RU=Mat('#120804 #48260f #84502a #d89c68','hammer',.8,.6); O=Mat('#080a02 #2c3410 #5c6828 #b8c870','leather',.7,.35); RP=Mat('#1c1408 #6a5428 #ac9054 #ecdca8','cloth',.8,.25); V=emit('#4c9c08','#b0f020','#f8ffb0'); W_=Mat('#0c0703 #3c2812 #74542c #c89c64','grain',1,.3)
    def P(p): # a hunter's lantern
        p(hole(circle(0,-42,12),circle(0,-42,7)),I,3); p(poly((-22,-22),(-10,-36),(10,-36),(22,-22)),RU,5); p.glow(circle(0,4,24),'#b0f020',18,.8); p(pil(34,46,0,2,6),V,9,shadow=.1); [ln(p,[(x,-20),(x*1.15,26)],5,I,2.4) for x in (-19,0,19)]; p(pil(52,9,0,-20,3),I,3); p(pil(56,14,0,30,4),RU,5); [p(circle(x,30,2.6),I,1.4) for x in (-20,0,20)]
    def M(p): # the open jaws of a trap
        both(p,lambda q:(cv(q,[(0,34),(46,32),(82,8),(88,-22)],[12,13,12,9],I,5),[q.to(T(x,y,a))(poly((-9,4),(0,-29),(9,4)),I,4,eng=[[(0,0),(0,-22)]]) for x,y,a in ((14,30,-4),(36,28,-10),(58,20,-24),(76,4,-42))])); p(circle(0,30,17),RU,6); p(circle(0,30,9),V,4,shadow=.2); both(p,lambda q:links(q,[(16,40),(36,46),(56,42)],8,RU))
    def Fk(p): # bola: three stones on ropes
        cord(p,[(0,-44),(-26,-8),(-30,28)],6,RP); cord(p,[(0,-44),(24,-14),(30,14)],6,RP); cord(p,[(0,-44),(4,12),(0,52)],6,RP); p(hole(circle(0,-66,24),circle(0,-66,15)),RP,5,eng=[[polar(a,16),polar(a,23)] and [(polar(a,16)[0],-66+polar(a,16)[1]),(polar(a+12,23)[0],-66+polar(a+12,23)[1])] for a in range(0,360,24)],ewidth=1.4); p(pil(20,14,0,-42,4),O,4)
        for x,y,r in ((-32,44,21),(32,28,19),(0,70,22)): p(circle(x,y,r),I,10); ln(p,[(x-r+1,y),(x+r-1,y)],5,O,2); ln(p,[(x,y-r+1),(x,y+r-1)],5,O,2); p(circle(x,y,5),V,2.6,shadow=.2)
    def W(p): # a bush knife and a coil of rope
        p(hole(circle(-2,8,36),circle(-2,8,24)),RP,6); p(band(28,30).tf(T(-2,8)),O,1,shadow=0); p.to(T(-24,34,45))(Shape([np.vstack([[(-8,-14)],spline([(-8,-14),(-9,-60),(4,-94)]),spline([(4,-94),(14,-64),(8,-14)])])]),I,6,eng=[[(2,-20),(4,-78)]]).to(T(0,0))(pil(15,30,0,2,5),W_,4)(pil(26,7,0,-14,3),RU,3)
    return P,M,Fk,W
# ================= Mage
@spec('MAGE_ARCANE','city')
def _():
    V=Mat('#07030f #2a1258 #5e34ac #c4a0ff','cloth',.5,.4); G=Mat('#1c1003 #6c4a14 #c0923c #fff0b4','hammer',.5,1); C=Mat('#140632 #4c1ea0 #a066f4 #f6e4ff','crystal',.4,1); L=emit('#7a28d0','#e298ff','#ffffff'); PG=Mat('#3c2c5c #a490cc #e8dcff #ffffff','cloth',.3,.3)
    def P(p): # the eye of the Kirin Tor, rays above it
        [p.to(T(0,6,a))(poly((-5,-22),(0,-l),(5,-22)),(G,C)[i%2],4) for i,(a,l) in enumerate(((-64,46),(-43,50),(-21,54),(0,60),(21,54),(43,50),(64,46)))]; p.glow(circle(0,8,26),'#c060ff',14,.7); p(blob((-50,10),(-24,-13),(0,-20),(24,-13),(50,10),(24,30),(0,36),(-24,30)),G,8); p(blob((-37,10),(-17,-6),(0,-10),(17,-6),(37,10),(17,22),(0,27),(-17,22)),PG,5,shadow=.2); p(circle(0,8,16),C,5); p(circle(0,8,8),L,3,shadow=.1)
    def M(p): # an open book of spells, runes rising
        both(p,lambda q:(q(Shape([np.vstack([spline([(0,8),(24,-6),(56,-6),(84,4)]),[(84,38)],spline([(84,38),(54,28),(24,30),(0,44)])])]),V,6),q(Shape([np.vstack([spline([(1,6),(24,-10),(52,-11),(77,-2)]),[(77,30)],spline([(77,30),(52,20),(24,22),(1,37)])])]),PG,6,eng=[spline([(9,y+8),(28,y),(50,y-1),(69,y+6)]) for y in (0,8,16)],ewidth=1.5),q(poly((70,28),(84,24),(84,40),(70,37)),G,3)))
        ln(p,[(0,4),(0,44)],7,G,3); p.glow(circle(0,-22,20),'#d070ff',16,.7); [ (p.to(T(x,y,a)))(hole(gem(17,21),gem(9,12)),L,2,shadow=.1) for x,y,a in ((0,-26,0),(-32,-26,-14),(32,-26,14))]; ln(p,[(0,-13),(0,-39)],3,L,1,shadow=0)
    def Fk(p): # a crystal staff
        ln(p,[(0,94),(0,-10)],[8,10],V,4); [p(pil(17,8,0,y,3),G,3) for y in (6,40,74)]; p.glow(lens(80,40).tf(T(0,-14)),'#c060ff',18,.7); p.to(T(0,-12))(crystal(78,34,.05),C,9,eng=[[(-3,0),(2,-40),(1,-74)],[(-16,-46),(2,-40),(16,-50)]],ewidth=1.8); both(p,lambda q:(cv(q,[(4,2),(30,-8),(40,-36),(26,-62)],[13,11,8,1],G,5),q.to(T(44,-70,14))(crystal(24,10,.05),C,4),q.to(T(-38,20,-10))(crystal(20,9,.05),C,4)))
        p(circle(0,2,11),G,5); p(circle(0,2,6),L,3,shadow=.2)
    def W(p): p.glow(circle(0,0,36),'#c060ff',14,.6); [spiral(p,47,.95,13,(C,V,C)[i],i*120,4) for i in range(3)]; p(circle(0,0,9),L,4)
    return P,M,Fk,W
@spec('MAGE_FIRE','pxfront','pxside')
def _():
    G=Mat('#241002 #7c4c0c #d49a30 #fff2b0','hammer',.5,1); R=Mat('#120203 #54100c #98201a #f0604c','hammer',.5,.7); M_=(emit('#8c1404','#e0400c','#ff8c20'),emit('#e05c0c','#ffa428','#ffe070'),emit('#ffd060','#fff4b0','#ffffff')); K=Mat('#080303 #2c1410 #5c3024 #b87c5c','grain',.8,.4); ST=Mat('#1c0c06 #7c3c1c #dc8c4c #fff0d0','brushed',.4,1)
    def P(p): # a sun with a burning rim
        [flm(p.to(T(*polar(a,24),a)),34 if i%2 else 26,17,4,M_) for i,a in enumerate(range(0,360,30))]; p(circle(0,0,29),G,7); p(circle(0,0,21),M_[1],10,shadow=.2); p.glow(circle(0,0,12),'#fff0a0',12,.7,False)
    def M(p): # a crown of flames
        for x,l,w in ((-66,42,24),(66,42,24),(-44,54,28),(44,54,28),(-22,62,30),(22,62,30),(0,72,34)): p.glow(circle(x,0,8),'#ff7010',12,.3); flm(p.to(T(x,18+abs(x)*-.06,x*.34)),l,w,x*.08,M_)
        cv(p,[(-84,8),(-44,24),(0,29),(44,24),(84,8)],[11,20,24,20,11],G,7); cv(p,[(-80,10),(-44,24),(0,29),(44,24),(80,10)],[2,4,5,4,2],R,1.4,shadow=.2); jew(p,0,28,20,26,G,M_[1],'#ffa030'); both(p,lambda q:jew(q,42,24,13,16,G,M_[1],'#ffa030'))
    def Fk(p): # a flaming sword
        [flm(p.to(T(x,y,a)),l,20,b,M_) for x,y,a,l,b in ((-9,24,-34,54,-6),(9,24,34,54,6),(-10,-6,-26,54,-6),(10,-6,26,54,6),(-7,-34,-15,52,-4),(7,-34,15,52,4))]; q=p.to(T(0,40)); q(Shape([np.vstack([[(-9,0)],spline([(-9,0),(-14,-40),(-9,-80),(0,-130)]),spline([(0,-130),(12,-84),(9,-44),(9,0)])])]),ST,6,eng=[[(0,-6),(-2,-60),(0,-112)]],ewidth=2.2)
        ln(q,[(0,0),(0,42)],10,R,3,eng=[[(-6,y),(6,y+4)] for y in (12,20,28,36)]); cv(q,[(-40,-16),(-20,2),(0,4),(20,2),(40,-16)],[2,13,16,13,2],G,5); q(circle(0,48,8),G,4); jew(q,0,3,13,17,G,M_[1],'#ffa030')
    def W(p): p.glow(circle(0,8,30),'#ff7010',14,.7); flm(p.to(T(-16,40,-16)),62,34,-9,M_); flm(p.to(T(18,40,16)),58,32,9,M_); flm(p.to(T(0,44)),94,50,8,M_)
    return P,M,Fk,W
@spec('MAGE_FROST','ebonchill')
def _():
    A=Mat('#08203c #2a68a4 #80c6f0 #ffffff','crystal',.4,1); D=Mat('#030c1e #113058 #2c6aa4 #a4dcfc','crystal',.4,.9); Wt=Mat('#3a6c94 #98ccea #e2f6ff #ffffff','smooth',.2,.8); S=Mat('#141c2a #566a86 #a4b8d0 #f8fcff','hammer',.5,1); L=emit('#2c8cec','#a8ecff','#ffffff')
    cr=lambda p,l,w,m:p(crystal(l,w,.05),m,5,eng=[[(-w*.06,0),(w*.05,-l*.52),(w*.05,-l*.95)],[(-w*.48,-l*.62),(w*.05,-l*.52),(w*.48,-l*.66)]],ewidth=1.3)
    def P(p): p.glow(circle(0,0,36),'#80d0ff',14,.6); p(circle(0,0,35),D,6); p(circle(0,0,28),DK,3,shadow=.2); flake(p,49,Wt,L)
    def M(p): # the frozen crown
        for x,l,w,m in ((-70,36,16,D),(70,36,16,D),(-50,48,18,A),(50,48,18,A),(-27,54,19,D),(27,54,19,D),(0,68,24,Wt)): cr(p.to(T(x,16+abs(x)*-.08,x*.34)),l,w,m)
        cv(p,[(-86,6),(-44,22),(0,27),(44,22),(86,6)],[9,17,21,17,9],S,6); [p.to(T(x,30-abs(x)*.12))(poly((-6,0),(0,l),(6,0)),A,3) for x,l in ((-60,14),(60,14),(-34,20),(34,20),(-14,14),(14,14))]; jew(p,0,26,20,26,S,L,'#80d8ff'); both(p,lambda q:jew(q,42,21,12,15,S,L,'#80d8ff'))
    def Fk(p): # a frozen orb over hanging ice
        for x,l in ((0,66),(-17,48),(17,52),(-32,30),(32,32)): p.to(T(x,20+abs(x)*-.3))(poly((-10,-4),(-6,l*.5),(0,l),(6,l*.5),(10,-4)),(A,D)[abs(x)==17],5,eng=[[(-1,0),(0,l*.85)]],ewidth=1.4)
        p.glow(circle(0,-24,38),'#70c8ff',20,.7); p(circle(0,-24,41),D,13); p(circle(0,-24,31),A,14,shadow=.1); p.glow(circle(0,-24,16),'#d0f4ff',16,.8,False); q=p.to(T(0,-24,20)); [ln(q,[(0,0),polar(a,27)],[4,1],L,1.2,shadow=0) for a in range(0,360,60)]; both(p,lambda q:cv(q,[(8,18),(38,8),(50,-22),(38,-54)],[14,11,8,1],S,5)); p(poly((-14,14),(0,30),(14,14),(0,6)),S,5); cr(p.to(T(0,-60)),34,15,Wt)
    def W(p): [cr(p.to(T(x,38,a)),l,w,m) for x,a,l,w,m in ((-14,-44,54,17,D),(14,44,54,17,D),(-10,-20,74,21,A),(11,22,70,21,A),(0,0,92,26,Wt))]; cloudy(p,[(-26,38,11),(-8,42,14),(12,41,13),(28,38,10)],Wt,6)
    return P,M,Fk,W
