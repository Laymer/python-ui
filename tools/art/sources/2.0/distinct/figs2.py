from figs import *
# ================= Paladin
@spec('PALADIN_HOLY','maul3','halo2','obook')
def _():
    G=Mat('#3a2006 #986416 #dca83e #fff0be','hammer',.4,1); I=Mat('#463a30 #ac9a82 #ece0ca #ffffff','smooth',.2,.7); R=Mat('#30081a #90304c #e080a0 #ffe4ec','cloth',.35,.4); S=Mat('#1a1c24 #6c7488 #bcc6d6 #ffffff','brushed',.4,1); L=emit('#e09828','#ffe490','#ffffff'); V=Mat('#0a1408 #2c4c20 #64904c #c8eca8','grain',.4,.3)
    def rose(p,r):
        for k,n,m in ((1,7,R),(.74,6,R),(.48,5,R)): [p.to(T(rot=i*360/n+k*50))(blob((-r*k*.42,-r*k*.35),(-r*k*.4,-r*k*.9),(0,-r*k*1.05),(r*k*.4,-r*k*.9),(r*k*.42,-r*k*.35)),m,r*.15,shadow=.7) for i in range(n)]
        spiral(p,r*.3,1.2,r*.12,R,0,2)
    def P(p): both(p,lambda q:[q.to(T(16,10+i*8,64+i*26))(leaf(38,19),V,4,eng=[[(0,0),(0,-30)]]) for i in range(3)]); p.glow(circle(0,0,34),'#ffa8c0',12,.5); rose(p,40)
    def M(p): # two doves' wings and a sun
        both(p,lambda q:[fea(q.to(T(12,14-i*2,104-i*15)),74-abs(i-2)*7,17,I if i%2==0 else G) for i in range(5)]); [ln(p,[(polar(a,24)[0],4+polar(a,24)[1]),(polar(a,38)[0],4+polar(a,38)[1])],[6,1],G,2) for a in range(-60,61,20)]; orb(p,0,6,23,G,L,'#ffe080')
    def Fk(p): # a censer that swings on golden chains
        p(hole(circle(0,-82,11),circle(0,-82,6)),G,3); [links(p,[(x*.1,-72),(x,-20)],8,G) for x in (-30,30,0)]; p.glow(circle(0,18,34),'#ffd870',18,.6); p(poly((-34,-8),(-20,-30),(0,-42),(20,-30),(34,-8)),G,8,eng=[[(-14,-28),(-20,-10)],[(14,-28),(20,-10)],[(0,-36),(0,-10)]],ewidth=2.6); p(pil(80,12,0,-4,5),I,5); p(Shape([np.vstack([[(-37,2)],spline([(-37,2),(-32,36),(0,54)]),spline([(0,54),(32,36),(37,2)])])]),G,10)
        [p.to(T(x,20))(gem(12,20),L,3) for x in (-20,0,20)]; p(poly((-10,50),(10,50),(5,64),(0,82),(-5,64)),G,5); both(p,lambda q:ribb(q.to(T(30,20,-10)),50,12,4,R))
    def W(p): # the open hand of silver
        p.glow(circle(0,0,36),'#ffe490',12,.5); [ (ln(p,[(x*.7,6),(x,y)],[12,9],S,4,shadow=.6)) for x,y in ((-17,-32),(-6,-44),(6,-43),(17,-31))]; ln(p,[(14,18),(34,-4)],[12,9],S,4,shadow=.6); p(blob((-18,-2),(18,-4),(20,20),(11,34),(-11,34),(-19,18)),S,8); p(pil(34,12,0,38,4),G,4); jew(p,0,13,13,17,G,L,'#ffe080')
    return P,M,Fk,W
@spec('PALADIN_PROTECTION','tg2','lheart','oath')
def _():
    G=Mat('#3a2006 #986416 #dca83e #fff0be','hammer',.4,1); B=Mat('#030818 #0e2c74 #2c60c0 #a8d0ff','hammer',.4,.8); S=Mat('#1a1c24 #6c7488 #bcc6d6 #ffffff','brushed',.4,1); L=emit('#2c74d0','#a4dcff','#ffffff'); K=Mat('#10182c #3c4c74 #7c90bc #e0ecff','stone',.5,.4); C=Mat('#040a20 #102c70 #2c58b0 #90b8f8','cloth',.6,.3)
    def P(p): # a winged great helm
        both(p,lambda q:[fea(q.to(T(22,4-i*7,72-i*18)),44-i*4,15,(S,B,S)[i]) for i in range(3)]); p(Shape([np.vstack([[(-27,34)],spline([(-27,34),(-29,-6),(-18,-36),(0,-44)]),spline([(0,-44),(18,-36),(29,-6),(27,34)]),[(9,46),(-9,46)]])]),S,12); p(poly((-22,-6),(-4,-2),(-4,6),(-22,3)),DK,2,shadow=0); p(poly((22,-6),(4,-2),(4,6),(22,3)),DK,2,shadow=0); ln(p,[(0,-44),(0,44)],7,G,3); cv(p,[(-28,-12),(0,-8),(28,-12)],[5,7,5],G,2.6); [ln(p,[(s*x,18),(s*x,30)],2.8,DK,1,shadow=0) for x in (9,15,21) for s in (-1,1)]; jew(p,0,-16,12,15,G,L,'#80c8ff')
    def M(p): # the walls of a keep
        both(p,lambda q:(q(poly((26,40),(26,-4),(78,-4),(78,40)),K,6,eng=[[(26,12),(78,12)],[(26,26),(78,26)],[(44,-2),(44,12)],[(62,12),(62,26)],[(42,26),(42,40)]],ewidth=1.6),[q(pil(12,14,x,-9,2),K,4) for x in (36,54,72)],q(poly((68,42),(68,-20),(90,-20),(90,42)),K,6,eng=[[(68,0),(90,0)],[(68,20),(90,20)]]),q(poly((64,-20),(79,-44),(94,-20)),B,5)))
        p(poly((-28,44),(-28,-26),(28,-26),(28,44)),K,8,eng=[[(-28,-8),(28,-8)]]); [p(pil(13,15,x,-32,2),K,4) for x in (-21,0,21)]; p(Shape([np.vstack([[(-15,44)],spline([(-15,44),(-15,16),(0,2)]),spline([(0,2),(15,16),(15,44)])])]),L,5,shadow=.2); [ln(p,[(x,8),(x,44)],3,G,1.4) for x in (-7,0,7)]; ln(p,[(-15,24),(15,24)],3,G,1.4)
    def Fk(p): # a banner of the order
        ln(p,[(-40,-78),(40,-78)],8,G,3); both(p,lambda q:q(circle(42,-78,8),G,4)); p(poly((-32,-74),(32,-74),(32,46),(18,62),(0,88),(-18,62),(-32,46)),C,8,eng=[spline([(-16,-66),(-19,0),(-12,56)]),spline([(15,-66),(18,0),(12,56)])],ewidth=1.8); ln(p,[(-32,-70),(-32,46),(-18,62),(0,88),(18,62),(32,46),(32,-70)],[5]*7,G,2)
        q=p.to(T(0,-10)); q.glow(circle(0,0,18),'#80c8ff',12,.5,False); [q.to(T(rot=a))(lens(36 if a%180==0 else 26,14),S,4,eng=[[(0,-4),(0,-20)]]) for a in (90,270,0,180)]; orb(q,0,0,10,G,L,'#80c8ff')
    def W(p): # the eye of Tyr
        p.glow(circle(0,0,34),'#80c8ff',12,.5); p(hole(circle(0,0,46),circle(0,0,36)),G,6); [p(circle(*polar(a,41),2.8),L,1.4,shadow=0) for a in range(0,360,45)]; p(blob((-34,0),(-14,-16),(14,-16),(34,0),(14,16),(-14,16)),S,6); p(circle(0,0,13),B,4); p(circle(0,0,7),L,3,shadow=0)
    return P,M,Fk,W
@spec('PALADIN_RETRIBUTION','ash2')
def _():
    G=Mat('#3a2006 #986416 #e0a838 #fff0be','hammer',.4,1); R=Mat('#1a0206 #6a0c18 #b4262e #ff9c88','cloth',.55,.35); S=Mat('#34343e #9a9eac #e8ebf2 #ffffff','brushed',.3,1); L=emit('#dc6410','#ffbc3c','#fff6cc'); F_=(emit('#a83404','#f07818','#ffc040'),emit('#f09020','#ffd050','#fff0a0'),emit('#ffe490','#fff8d0','#ffffff')); I=Mat('#4c3c28 #bca47c #f0e4c4 #ffffff','cloth',.4,.3)
    def P(p): # the sun of judgment
        for i in range(16): p.to(T(rot=i*22.5))(poly((-7,-20),(0,-(52,38)[i%2]),(7,-20)),(G,L)[i%2],4)
        p(circle(0,0,25),G,7); p(circle(0,0,17),R,4,shadow=.2); [p.to(T(rot=a))(poly((-3,0),(-6,-15),(6,-15),(3,0)),G,2) for a in (0,90,180,270)]; p(circle(0,0,5),L,3)
    def M(p): # the scales of justice
        p.glow(circle(0,-14,18),'#ffb030',14,.5); ln(p,[(0,-34),(0,38)],[7,10],G,4); p(poly((-22,44),(-12,34),(12,34),(22,44)),G,5); cv(p,[(-68,-14),(-34,-26),(0,-22),(34,-26),(68,-14)],[4,8,10,8,4],G,4)
        both(p,lambda q:(q(circle(68,-14,5),G,3),[ln(q,[(68,-12),(68+x,18)],2.6,S,1) for x in (-20,20,0)],q(Shape([np.vstack([[(44,17),(92,17)],spline([(92,17),(84,34),(68,38)]),spline([(68,38),(52,34),(44,17)])])]),G,6),q(pil(52,6,68,17,3),S,2.4))); [flm(p.to(T(68*s,15,0)),26,15,0,F_) for s in (-1,1)]; orb(p,0,-34,11,G,L,'#ffc040')
    def Fk(p): # the hammer of wrath
        [flm(p.to(T(x,-60,a)),44,22,b,F_) for x,a,b in ((-26,-20,-5),(26,20,5),(0,0,3))]; ln(p,[(0,-30),(0,86)],[11,10],R,4,eng=[[(-7,y),(7,y+5)] for y in range(8,80,9)]); p(poly((-7,84),(7,84),(0,98)),G,4); p(poly((-46,-68),(-38,-74),(38,-74),(46,-68),(46,-26),(38,-20),(-38,-20),(-46,-26)),G,11,eng=[[(-30,-72),(-30,-22)],[(30,-72),(30,-22)]],ewidth=2.4); p(poly((-22,-66),(22,-66),(22,-28),(-22,-28)),S,5); q=p.to(T(0,-47)); [q.to(T(rot=a))(lens(17,8),L,2,shadow=.1) for a in (0,90,180,270)]; p(pil(24,12,0,-14,4),G,4); both(p,lambda q:ribb(q.to(T(7,-6,-16)),52,14,5,R))
    def W(p): # a sealed writ
        p.to(T(rot=-8))(poly((-26,-38),(26,-38),(26,30),(-26,30)),I,5,eng=[[(-18,y),(18,y)] for y in (-22,-12,-2,8)],ewidth=1.8); q=p.to(T(rot=-8)); q(pil(64,12,0,-40,5),I,5); q(pil(64,12,0,32,5),I,5); both(q,lambda z:(z(circle(32,-40,7),G,3),z(circle(32,32,7),G,3))); ribb(q.to(T(7,16,-12)),32,11,3,R); q(circle(4,14,13),R,5); q(star(4,9,3).tf(T(4,14)),G,2)
    return P,M,Fk,W
# ================= Priest
@spec('PRIEST_DISCIPLINE','lorb','eyeshadow','tome')
def _():
    S=Mat('#12121c #565870 #a6a8c4 #ffffff','brushed',.4,1); Wt=Mat('#3c3c54 #a4a4c4 #eceefa #ffffff','smooth',.2,.7); V=Mat('#100828 #3c2878 #7c60c4 #dcccff','cloth',.4,.5); L=emit('#a090f0','#e8e0ff','#ffffff'); A=emit('#6c3cc8','#b490ff','#f4ecff')
    def lily(p,k=1):
        for a,l in ((-70,42),(70,42),(-38,52),(38,52),(0,58)): p.to(T(0,24*k,a,k))(lens(l,22),Wt,6,eng=[[(0,-4),(0,-l*.82)]],ewidth=1.4)
        [cv(p,[(0,18*k),(x*.5*k,-4*k),(x*k,-20*k)],[2.4,2,1.4],A,1,shadow=.2) for x in (-15,-5,5,15)]; [p(circle(x*k,-21*k,3*k),A,1.6,shadow=.2) for x in (-15,-5,5,15)]
    def P(p): both(p,lambda q:q.to(T(4,28,104))(leaf(44,18),V,4,eng=[[(0,0),(0,-36)]])); p.glow(circle(0,0,34),'#b8a8ff',12,.5); lily(p); p(circle(0,28,9),S,4)
    def M(p): # a halo carried by silver boughs
        both(p,lambda q:ivy(q,[(4,36),(40,34),(70,14),(84,-20)],6,S,(Wt,V),25,9,2)); p.glow(circle(0,-4,30),'#c8b8ff',16,.7); p(hole(circle(0,-4,34),circle(0,-4,26)),S,5); [p(circle(polar(a,30)[0],-4+polar(a,30)[1],3.4),A,1.6,shadow=.2) for a in range(0,360,45)]; [p.to(T(0,-4,a))(lens(23 if a!=180 else 30,12),Wt,4) for a in (90,270,0,180)]; p(circle(0,-4,6),L,3)
    def Fk(p): # quill over a scroll
        p(poly((-34,-8),(34,-8),(34,64),(-34,64)),Wt,6,eng=[[(-24,y),(24-(y%3)*6,y)] for y in range(8,58,9)],ewidth=1.9); [ (p(pil(84,16,0,y,7),Wt,6),both(p,lambda q:q(pil(9,20,42,y,3),S,4))) for y in (-10,66)]; q=p.to(T(-12,54,26)); q.glow(feather(140,34),'#a890ff',10,.35); q(feather(140,36,-6),V,7,eng=[[(0,0),(-2,-128)]]+[[(0,-y),(s*13,-y-16)] for y in range(30,120,15) for s in (-1,1)],ewidth=1.3); ln(q,[(0,16),(-1,-120)],[4,1.4],S,1.6); jew(p,0,80,15,19,S,A,'#b090ff')
    def W(p): # interlaced knot
        p.glow(circle(0,0,36),'#b8a8ff',12,.5); [p.to(T(*polar(a,17),a))(hole(circle(0,0,17,26),circle(0,0,9.6,18)),(S,Wt)[i%2],5,shadow=.8) for i,a in enumerate((0,90,180,270))]; p.to(T(rot=45))(pil(20,20,0,0,3),V,4); p(circle(0,0,6),L,3)
    return P,M,Fk,W
@spec('PRIEST_HOLY','naaru','nova','well','rise')
def _():
    G=Mat('#3a2408 #9a6c20 #e0b450 #fff4c4','hammer',.4,1); I=Mat('#4c4430 #b8ac8c #f4ecd8 #ffffff','smooth',.2,.7); L=emit('#d89428','#ffe08a','#ffffff'); F_=(emit('#e08818','#ffc048','#ffe490'),emit('#ffd060','#fff0a0','#ffffff'),emit('#fff8d8','#ffffff','#ffffff')); R=Mat('#3c3420 #9c8c64 #e4d8b0 #ffffff','cloth',.4,.3)
    def P(p): # three candles
        for x,h in ((-25,26),(25,26),(0,40)): p.glow(circle(x,20-h-14,12),'#ffd060',14,.6); p(pil(17,h,x,28-h*.5,4),I,5,eng=[[(x-4,30-h),(x-4,40-h)],[(x+3,30-h),(x+3,36-h)]]); flm(p.to(T(x,29-h)),30,15,0,F_)
        cv(p,[(-42,26),(-20,38),(0,40),(20,38),(42,26)],[9,13,15,13,9],G,5); p(poly((-9,42),(9,42),(4,54),(-4,54)),G,4)
    def M(p): # a dove of light, wings spread
        def w(q):
            for i,(a,l) in enumerate(((104,58),(92,74),(80,84),(68,82),(55,70))): fea(q.to(T(10,6,a)),l,17,(I,R)[i%2])
            cv(q,[(4,8),(26,-8),(54,-22)],[17,14,4],I,6)
        p.glow(circle(0,-10,38),'#ffe080',22,.6); both(p,w); [fea(p.to(T(0,20,180+a)),34,15,(R,I,R)[i]) for i,a in enumerate((-22,0,22))]; p(blob((0,-30),(-11,-22),(-14,4),(-8,26),(0,32),(8,26),(14,4),(11,-22)),I,9); p(circle(0,-28,10),I,6); p(poly((-4,-24),(0,-14),(4,-24)),G,2); [p(circle(s*4.4,-30,1.6),G,1,shadow=0) for s in (-1,1)]
    def Fk(p): # a bell of prayer
        p(hole(circle(0,-78,13),circle(0,-78,7)),G,4); p(pil(20,14,0,-62,5),G,4); p.glow(circle(0,10,40),'#ffd870',16,.45); p(circle(0,56,13),G,7); p(Shape([np.vstack([[(-12,-56)],spline([(-12,-56),(-30,-36),(-32,10),(-46,44)]),[(46,44)],spline([(46,44),(32,10),(30,-36),(12,-56)])])]),G,14,eng=[spline([(-31,4),(0,10),(31,4)]),spline([(-31,-22),(0,-17),(31,-22)])],ewidth=2.2); p(pil(100,13,0,44,6),I,5); [p.to(T(0,-6,a))(lens(20,9),L,2.4,shadow=.2) for a in (0,90,180,270)]; both(p,lambda q:ribb(q.to(T(9,-58,-30)),50,12,5,R))
    def W(p): # ankh of life
        p.glow(circle(0,0,34),'#ffe080',14,.6); p(hole(blob((0,-48),(-20,-38),(-17,-16),(0,0),(17,-16),(20,-38)),blob((0,-37),(-9,-31),(-8,-18),(0,-9),(8,-18),(9,-31))),G,6); p(poly((-5,-2),(5,-2),(9,46),(-9,46)),G,5); both(p,lambda q:q(poly((3,-6),(34,-10),(34,12),(3,6)),G,5)); p(circle(0,1,7),L,3)
    return P,M,Fk,W
@spec('PRIEST_SHADOW','cthun','hang')
def _():
    K=Mat('#030207 #161026 #3a2c5a #a090d4','stone',.5,.6); V=Mat('#05020e #240c48 #54288c #b480f0','cloth',.4,.5); C=Mat('#10042c #3c1478 #8040d0 #ecc8ff','crystal',.4,1); L=emit('#7416b0','#dc6cff','#fff0ff'); S=Mat('#0a0a14 #34344e #74749a #dcdcf8','hammer',.5,1)
    def P(p): # shards of the void around nothing
        p.glow(circle(0,0,36),'#a030e0',16,.7); [p.to(T(*polar(a,15),a))(crystal(l,16,.08),(C,V)[i%2],5,eng=[[(0,-2),(1,-l*.9)]],ewidth=1.3) for i,(a,l) in enumerate(((0,42),(51,30),(103,36),(154,28),(206,32),(257,36),(309,30)))]; p(circle(0,0,18),L,4); p(circle(1,1,14),DK,4,shadow=0)
    def M(p): # an eclipse with a torn corona
        for i,a in enumerate(range(-105,106,14)): l=(38,56,30,64,42)[i%5]*(1 if abs(a)>40 else .55); p.to(T(0,2,a))(taper([(0,-24),(5*(-1)**i,-24-l*.5),(-3*(-1)**i,-24-l)],[13,8,1]),(V,C)[i%2],4)
        p.glow(circle(0,2,32),'#b040f0',18,.8); p(circle(0,2,33),L,6); p(circle(0,4,29),DK,8,shadow=0); cv(p,[(-90,24),(-46,38),(0,42),(46,38),(90,24)],[1,7,9,7,1],S,3); jew(p,0,40,15,19,S,L,'#d060ff')
    def Fk(p): # a dagger that whispers
        p.glow(taper([(0,-80),(0,40)],[10,26]),'#9030d8',16,.6); p(Shape([np.vstack([spline([(-9,20),(-24,-6),(-9,-34),(-17,-58),(4,-94)]),spline([(4,-94),(12,-60),(20,-40),(11,-10),(12,20)])])]),K,8,eng=[spline([(0,14),(-6,-20),(2,-50),(2,-78)])],ewidth=2.2); cv(p,[(1,14),(-7,-14),(2,-44),(3,-76)],[5,6,5,1],L,1.4,shadow=0); both(p,lambda q:(cv(q,[(0,24),(22,24),(38,10),(34,-8)],[15,12,8,1],S,5),cv(q,[(8,30),(24,38),(30,54)],[8,6,1],V,3))); ln(p,[(0,26),(0,74)],[10,8],V,4,eng=[[(-6,y),(6,y+5)] for y in range(36,72,8)]); jew(p,0,24,17,20,S,L,'#d060ff'); p(gem(15,22).tf(T(0,82)),C,5)
    def W(p): p.glow(circle(0,0,36),'#a030e0',14,.7); spiral(p,48,2.1,14,V,30,5); spiral(p,46,2.05,4,L,30,1.4,shadow=0,outline=0); p(circle(0,0,7),L,3)
    return P,M,Fk,W
# ================= Shaman
@spec('SHAMAN_ELEMENTAL','wlord')
def _():
    D=Mat('#060a14 #22344e #54709a #c4dcf8','smooth',.3,.5); Lc=Mat('#101a2c #44648a #8cacd0 #f0faff','smooth',.3,.5); Z=(emit('#123c8c','#3c94f4','#a0dcff'),emit('#c8f0ff','#ffffff','#ffffff')); G=Mat('#1c1204 #6a4a18 #b48a3c #ffeab0','hammer',.6,1); B=Mat('#0a1830 #2c5490 #64a0e0 #ecf8ff','crystal',.4,1); Rf=Mat('#200602 #8c2c0c #f07c24 #ffe8a0','crystal',.4,1); Ge=Mat('#0c0a04 #4c3c1c #94784c #ecd8a4','stone',.7,.5); Ga=Mat('#0c1c20 #44807c #a0dcd0 #ffffff','crystal',.3,1)
    def P(p): # a thundercloud and its bolt
        bolt_(p,[(4,-2),(-12,20),(6,22),(-10,54)],13,Z,'#50a8ff'); bolt_(p,[(28,2),(20,20),(30,22),(22,42)],8,Z,'#50a8ff'); bolt_(p,[(-26,2),(-34,18),(-24,20),(-32,38)],8,Z,'#50a8ff'); cloudy(p,[(-32,-6,17),(-14,-20,22),(12,-24,24),(34,-8,18),(0,-4,20)],D,12); cloudy(p,[(-20,2,13),(4,4,15),(26,2,12)],Lc,8)
    def M(p): # the four elements in a band of gold
        cv(p,[(-88,20),(-46,28),(0,30),(46,28),(88,20)],[7,14,17,14,7],G,6); both(p,lambda q:cv(q,[(84,20),(94,4),(84,-10),(76,0)],[8,7,5,1],G,3))
        for x,y,m,c,k in ((-57,6,Rf,'#ff8020',.84),(-20,-6,B,'#50a8ff',1.1),(20,-6,Ga,'#90f0e0',1.1),(57,6,Ge,'#c0a060',.84)): q=p.to(T(x,y,x*.22,k)); q.glow(gem(26,44),c,10,.5); q(gem(34,54),G,5); q(gem(25,42),m,8,eng=[[(-12,0),(0,-5),(12,0)],[(0,-20),(0,-5)],[(0,-5),(0,20)]],ewidth=1.4,shadow=.3)
    def Fk(p): # a whirlwind
        p.glow(taper([(0,-50),(0,84)],[60,6]),'#4090ff',12,.35)
        p(poly((-52,-70),(52,-70),(34,-20),(14,34),(0,90),(-14,34),(-32,-20)),D,12,shadow=.5)
        for i in range(11): t=i/10; r=50*(1-t)**.8+6; y=-74+t*156; x=6*math.sin(i*1.7); p.to(T(x,y,(-1)**i*6))(taper([(-r,-6),(-r*.5,5),(r*.4,6),(r,-7)],[4,19-t*9,20-t*9,3]),(D,Lc)[i%2],6,eng=[spline([(-r*.8,-3),(0,4),(r*.8,-4)])],ewidth=1.4,shadow=.6)
        bolt_(p,[(-30,-52),(8,-34),(-8,-26),(18,2),(2,8),(8,40)],10,Z,'#60b0ff')
    def W(p): p.glow(circle(0,0,34),'#50a8ff',12,.5); p(hole(circle(0,0,47),circle(0,0,38)),G,6); bolt_(p,[(14,-46),(-15,4),(9,-1),(-12,47)],19,Z,'#50a8ff')
    return P,M,Fk,W
@spec('SHAMAN_ENHANCEMENT','doomh','swolf')
def _():
    K=Mat('#020203 #18161e #3c3a48 #a8a8bc','stone',.7,.6); Z=Mat('#140a02 #5a3a14 #a4742c #ffdc94','hammer',.6,1); H=Mat('#0a0503 #3a2214 #70482c #c09468','leather',.9,.3); W_=Mat('#0c0502 #4a2812 #8c5830 #dca878','grain',.9,.35); L=emit('#0c80a8','#60e8ff','#ffffff'); I=Mat('#2c2418 #a08c68 #e4d6b4 #ffffff','grain',.3,.6); R=Mat('#1c0402 #742012 #c05030 #ffa880','cloth',.7,.25); F_=(emit('#0c5c98','#28b0e8','#90e8ff'),emit('#40c8f0','#b0f4ff','#ffffff'),WH)
    def P(p): # a carved totem mask
        both(p,lambda q:[fea(q.to(T(18-i*4,-22,58-i*22)),36+i*4,14,(R,I,H)[i]) for i in range(3)]); p(blob((-30,-30),(30,-30),(33,4),(20,36),(0,48),(-20,36),(-33,4)),W_,10); both(p,lambda q:(q(poly((5,-6),(26,-15),(25,2),(9,5)),DK,3,shadow=0),q.glow(circle(17,-4,5),'#40d8ff',8,.8,False),q(circle(17,-4,4.6),L,2,shadow=0),ln(q,[(12,12),(28,8)],5,R,1.4,shadow=.1),ln(q,[(11,20),(24,17)],4,I,1.2,shadow=.1))); p(poly((-6,-8),(6,-8),(8,14),(-8,14)),Z,4); p(pil(32,13,0,28,4),DK,3,shadow=0); [p(poly((x-4,22),(x+4,22),(x,33)),I,2) for x in (-10,0,10)]; p(pil(66,11,0,-28,4),Z,4)
    def M(p): # a pair of axes crossed on a drum
        def ax(q): ln(q,[(0,58),(0,-58)],7,W_,3); q(Shape([np.vstack([spline([(3,-54),(20,-60),(38,-66)]),spline([(38,-66),(46,-40),(36,-14)]),spline([(36,-14),(20,-26),(3,-28)])])]),K,7,eng=[spline([(32,-56),(37,-40),(31,-24)])],ewidth=2); q(pil(15,30,0,-41,4),Z,4); ln(q,[(0,-32),(0,-50)],3,L,1,shadow=0)
        p.to(T(0,8,0)); both(p,lambda q:ax(q.to(T(0,14,62)))); p(circle(0,10,27),W_,7); p(circle(0,10,21),I,4,shadow=.2); p.to(T(0,10))(star(8,15,8),R,1.6,shadow=0); p(circle(0,10,5),L,2,shadow=.1)
    def Fk(p): # a standing stone with a burning rune
        [flm(p.to(T(x,-60,x*.5)),l,21,x*.1,F_) for x,l in ((-22,34),(22,34),(0,44))]; p(poly((-30,84),(-36,10),(-28,-54),(-6,-72),(20,-66),(34,-34),(36,30),(28,84)),K,13,eng=[[(-30,-10),(-14,-22)],[(30,44),(16,56),(20,70)],[(-26,60),(-12,52)]],ewidth=1.8); L_=[[(0,-46),(0,50)],[(-17,-20),(0,-46),(17,-20)],[(-17,14),(0,-10),(17,14)]]; [p.glow(taper(q,[6]*len(q),smooth=False),'#40d8ff',10,.7,False) for q in L_]; [ln(p,q,[5.4]*len(q),L,1.6,shadow=0) for q in L_]
        cord(p,[(-37,28),(0,38),(38,26)],7,H); [fea(p.to(T(x,36,180-x*.5)),34,13,(R,I,R)[i]) for i,x in enumerate((-24,-10,20))]; p(poly((-42,92),(-34,78),(34,78),(42,92)),K,6)
    def W(p): # windfury
        p.glow(circle(0,0,32),'#40d8ff',12,.5); [cv(p.to(T(rot=a)),[(0,-4),(26,-10),(34,-32),(14,-42),(6,-28),(16,-22)],[7,11,10,8,6,2],(L,Z,L)[i],3) for i,a in enumerate((0,120,240))]; p(circle(0,0,9),Z,4)
    return P,M,Fk,W
@spec('SHAMAN_RESTORATION','sharas')
def _():
    S=Mat('#021420 #06546c #14a0a8 #90f8ec','smooth',.3,.9); Pr=Mat('#4c5870 #b4c0d4 #eef4fc #ffffff','smooth',.1,1); G=Mat('#1c1204 #7c5818 #cc9c3c #fff0b8','hammer',.5,1); C=Mat('#3c0c14 #b04048 #f48c80 #ffe4d8','stone',.35,.5); L=emit('#0c98a0','#50f0e4','#f0ffff'); Ke=Mat('#04140c #125038 #2c8c64 #a0ecc4','leather',.4,.5)
    def P(p): # a shell and its pearl
        for i in (-3,3,-2,2,-1,1,0): p.to(T(0,30,i*23))(lens(72-abs(i)*5,26),(Pr,C)[abs(i)%2],7,eng=[[(0,-14),(0,-(62-abs(i)*5))]],ewidth=1.5,shadow=.7)
        p(blob((-20,24),(20,24),(14,42),(-14,42)),G,5); orb(p,0,16,12,Pr,Pr,'#c0fff8')
    def M(p): # a branch of coral with pearls
        def br(q):
            cv(q,[(0,34),(28,26),(58,24),(88,2)],[13,11,8,4],C,5); [(cv(q,L_,w,C,4),q(circle(*L_[-1],w[-1]*.9),C,2)) for L_,w in (([(22,27),(26,6),(16,-14)],[9,7,5]),([(26,8),(36,-6),(36,-20)],[6,5,4]),([(48,25),(56,4),(50,-14)],[8,6,4]),([(54,8),(68,-4),(70,-18)],[6,5,4]),([(68,20),(80,20),(92,24)],[5,4,3]))]; [q(circle(x,y,r),Pr,r*.6) for x,y,r in ((34,34,6),(64,31,5),(12,8,5),(44,8,4.4))]
        both(p,br); p.glow(circle(0,18,20),'#40f0e8',14,.6); orb(p,0,18,20,G,L,'#80fff0'); cv(p,[(0,-2),(-8,-20),(4,-34)],[8,6,3],C,3)
    def Fk(p): # healing water poured from a jar
        cv(p,[(-30,-34),(-44,0),(-34,40),(-44,86)],[10,15,13,3],L,4); cv(p,[(-26,-30),(-34,8),(-24,46),(-30,78)],[6,8,7,1],S,3); q=p.to(T(6,-34,-38)); q.glow(circle(0,0,34),'#40e8e0',12,.35); q(Shape([np.vstack([[(-13,-42)],spline([(-13,-42),(-12,-26),(-36,-4),(-26,34),(0,42)]),spline([(0,42),(26,34),(36,-4),(12,-26),(13,-42)])])]),S,13); q(pil(38,10,0,-42,4),G,4); cv(q,[(-32,2),(0,12),(32,2)],[7,9,7],G,3); [q(circle(x,10-abs(x)*.25,3.6),Pr,2) for x in (-18,0,18)]; cv(q,[(14,-34),(40,-32),(40,-2),(30,10)],[6,7,7,4],G,3)
        [drp(p,x,y,s,L,'#40f0e8') for x,y,s in ((-8,40,.7),(10,62,.9),(-12,80,.55))]; both(p.to(T(0,86)),lambda z:z(taper([(0,4),(20,0),(38,4)],[8,7,1]),S,3))
    def W(p): # a nautilus
        p(circle(0,0,3),G,1); p.glow(circle(0,0,34),'#40e8e0',10,.4); spiral(p,48,2.0,36,Pr,70,10); spiral(p,46,2.0,5,C,70,1.6,shadow=0,outline=.3); [ln(p,[polar(70+t,48-t*.058-13),polar(70+t+9,48-t*.058)],1.8,S,1,shadow=0) for t in range(12,330,28)]
    return P,M,Fk,W
# ================= Warlock
@spec('WARLOCK_AFFLICTION','hood2','sblade','wraith','harvester','bigskull')
def _():
    V=Mat('#0c0420 #30145c #6838a8 #c49cf8','cloth',.4,.5); K=Mat('#040308 #181222 #38284c #8870ac','hammer',.6,.9); W_=Mat('#030206 #181020 #382848 #785c94','grain',1,.25); L=emit('#4a0ca4','#a848f8','#f0d4ff'); C=Mat('#10042c #3c1478 #7838c8 #e4c0ff','crystal',.4,1)
    def P(p): # a claw that holds a soul stone
        p.glow(circle(0,-6,28),'#9030f0',18,.8); p(crystal(64,38,.05).tf(T(0,24)),C,10,eng=[[(-2,22),(3,-10),(2,-36)],[(-18,-14),(3,-10),(18,-18)]],ewidth=1.8); [cv(p,q,[15,13,9,1],K,5) for q in ([(-14,44),(-42,26),(-42,-10),(-20,-26)],[(14,44),(42,26),(42,-10),(20,-26)],[(0,48),(-14,34),(-12,14),(-2,2)])]; p(blob((-20,36),(20,36),(14,54),(-14,54)),K,6)
    def M(p): # bat wings around a cursed eye
        both(p,lambda q:(q(poly((8,20),(20,-14),(44,-38),(62,-26),(92,-22),(78,4),(80,26),(58,16),(46,34),(30,20)),V,7),[ln(q,[(40,-32),e],[6,2],K,2.4) for e in ((92,-22),(80,26),(46,34))],cv(q,[(8,16),(20,-14),(42,-36),(46,-46)],[12,10,8,1],K,4)))
        p(blob((-30,6),(0,-18),(30,6),(0,28)),K,7); p.glow(circle(0,5,12),'#b050ff',12,.8,False); p(blob((-21,6),(0,-10),(21,6),(0,20)),L,5,shadow=.1); p(blob((0,-9),(-4,5),(0,19),(4,5)),DK,2,shadow=0)
    def Fk(p): # a lantern with a captive light
        p(hole(circle(0,-82,11),circle(0,-82,6)),K,3); p(poly((-36,-38),(-12,-68),(12,-68),(36,-38)),K,8,eng=[[(-6,-64),(-16,-42)],[(6,-64),(16,-42)]],ewidth=1.8); p.glow(circle(0,6,34),'#9838f8',22,.9); p(blob((-28,-34),(28,-34),(30,38),(-30,38)),V,8,shadow=.1); p(taper([(0,32),(-12,10),(10,-8),(-4,-28)],[24,20,11,1]),L,8,shadow=0,outline=0); p.glow(circle(-2,12,10),'#e8c0ff',12,.8,False)
        for x in (-32,-11,11,32): cv(p,[(x*.9,-38),(x*1.18,0),(x*.95,42)],[6,7,6],K,3)
        p(pil(82,12,0,-36,4),K,4); p(pil(82,14,0,44,4),K,5); p(poly((-22,50),(22,50),(8,68),(0,90),(-8,68)),K,6); [links(p,[(s*38,48),(s*40,82)],8,W_) for s in (-1,1)]
    def W(p): # a hex
        p.glow(circle(0,0,34),'#9030f0',12,.6); p(hole(circle(0,0,47),circle(0,0,40)),K,4); S=[polar(i*3*360/7,37) for i in range(8)]; ln(p,S,[6]*8,V,2.4); ln(p,S,[2.6]*8,L,1,shadow=0,outline=0); p(blob((-15,0),(0,-10),(15,0),(0,10)),K,4); p(circle(0,0,6),L,3)
    return P,M,Fk,W
@spec('WARLOCK_DEMONOLOGY','dlord')
def _():
    K=Mat('#030404 #141a16 #344038 #8ca898','stone',.6,.7); I=Mat('#060a06 #243026 #54685a #b8d4bc','hammer',.7,.9); F_=(emit('#0c5410','#38b818','#90f850'),emit('#38a010','#8cf83c','#e4ffa8'),emit('#a0f850','#e8ffb0','#ffffff')); R=Mat('#1c0304 #6c1414 #b03428 #ff9478','stone',.5,.5); Pu=Mat('#0c0420 #30145c #6838a8 #c49cf8','cloth',.4,.5); L=F_[1]
    def P(p): # a brazier of fel fire
        [flm(p.to(T(x,2,x*.7)),l,w,x*.1,F_) for x,l,w in ((-24,38,22),(24,38,22),(-11,50,26),(12,48,26),(0,58,28))]; p.glow(circle(0,0,24),'#60f020',14,.5,False); p(Shape([np.vstack([[(-40,0),(40,0)],spline([(40,0),(30,24),(0,30)]),spline([(0,30),(-30,24),(-40,0)])])]),I,9); p(pil(90,10,0,0,4),I,4); p(poly((-8,28),(8,28),(5,40),(18,50),(-18,50),(-5,40)),I,5); [frune(p.to(T(x,14,0,.6)),i) for i,x in enumerate((-18,0,18))]
    def frune(p,i): [ln(p,q,3.6,L,1,shadow=0) for q in ([[(0,-9),(0,9)],[(-7,-3),(7,3)]],[[(-6,9),(0,-9),(6,9)][:2],[(0,-9),(6,9)],[(-4,3),(4,3)]],[[(-6,-8),(6,8)],[(6,-8),(-6,8)]])[i%3]]
    def M(p): # a summoning gate
        p.glow(circle(0,6,34),'#60f020',22,.7); p(circle(0,8,32),F_[0],6); [spiral(p.to(T(0,8)),31,.9,9,(F_[1],F_[2],F_[1])[i],i*120,2,shadow=0,outline=0) for i in range(3)]; both(p,lambda q:(cv(q,[(34,44),(46,12),(36,-20),(6,-38)],[17,16,14,11],K,7),q(poly((26,46),(32,32),(56,32),(62,46)),K,5),cv(q,[(45,4),(66,-4),(84,-22),(80,-42)],[13,12,8,1],I,5),cv(q,[(47,22),(66,24),(84,14)],[10,8,1],I,4),[frune(q.to(T(x,y,a,.62)),i) for i,(x,y,a) in enumerate(((43,24,8),(43,-2,-10),(28,-24,-44)))])); p(poly((-13,-28),(0,-50),(13,-28),(0,-18)),I,5); p(gem(11,16).tf(T(0,-32)),L,3)
    def Fk(p): # a demon's claw with an orb of fel
        p.glow(circle(0,-34,34),'#58f018',22,.8); orb(p,0,-34,29,F_[0],F_[1],'#90ff40',.8); p(blob((-22,30),(-28,6),(0,-4),(28,6),(22,30),(14,92),(-14,92)),R,12,eng=[spline([(-10,34),(-8,60),(-6,84)]),spline([(12,34),(9,60),(6,84)])],ewidth=1.8)
        for q in ([(-20,8),(-50,-16),(-48,-52),(-22,-74)],[(20,8),(50,-16),(48,-52),(22,-74)],[(0,6),(4,-8),(0,-22),(-2,-34)]): cv(p,q,[20,17,12,4],R,7); c=spline(q); k=len(c)*3//4; cv(p,[tuple(c[k]),tuple((c[k]+c[-1])/2),tuple(c[-1])],[11,8,1],K,3)
        [ (p(pil(46-i*4,11,0,46+i*22,4),I,4),both(p,lambda q:q(poly((20-i*2,42+i*22),(34-i*2,38+i*22),(22-i*2,52+i*22)),I,3))) for i in range(2)]
    def W(p): # a summoning circle
        p.glow(circle(0,0,36),'#58f018',14,.7); p(hole(circle(0,0,47),circle(0,0,41)),I,3); S=[polar(i*144,38) for i in range(6)]; ln(p,S,[5]*6,F_[0],1.6); ln(p,S,[2.4]*6,F_[2],1,shadow=0,outline=0); [p(circle(*polar(a,44),4),L,2) for a in range(0,360,72)]
    return P,M,Fk,W
@spec('WARLOCK_DESTRUCTION','ihead','crouch','fistr','arr')
def _():
    K=Mat('#050303 #201612 #4a362c #a88068','stone',1.1,.4); L=emit('#a81c04','#ff6a10','#ffe070'); F_=(emit('#74100a','#e0400c','#ff8820'),emit('#e05c0c','#ffa428','#ffe070'),emit('#ffc850','#fff0a0','#ffffff')); G=Mat('#1c0e02 #70440c #c08428 #ffe29c','hammer',.6,1); J=emit('#6c0420','#f0244c','#ffc0c8'); H=Mat('#0a0403 #34140e #6c3022 #c8785c','leather',.8,.4)
    def P(p): # a volcano
        [flm(p.to(T(x,-14,x*1.5)),l,w,x*.1,F_) for x,l,w in ((-11,34,18),(11,34,18),(0,44,22))]; [p(circle(x,y,r),L,r*.5) for x,y,r in ((-27,-36,4),(26,-40,3.4),(33,-22,4.4),(-34,-18,3))]; p(poly((-50,42),(-32,14),(-22,-4),(-14,-16),(14,-16),(22,-4),(34,16),(50,42),(24,48),(-24,48)),K,12,eng=[[(-26,10),(-32,36)],[(26,12),(34,34)]],ewidth=1.8); p.glow(taper([(0,-14),(0,40)],[10,14]),'#ff7010',10,.6,False); cv(p,[(0,-16),(-5,4),(6,20),(-4,46)],[13,8,11,16],L,3,shadow=.1); cv(p,[(4,14),(18,26),(20,46)],[6,7,8],L,2,shadow=.1); cv(p,[(-4,10),(-18,26),(-22,46)],[4,6,7],L,2,shadow=.1)
    def M(p): # chaos: two comets that meet
        both(p,lambda q:[flm(q.to(T(26,6+i*5,a)),l,w,b,F_) for i,(a,l,w,b) in enumerate(((58,74,26,-7),(96,58,22,7),(76,82,30,0)))]); p.glow(circle(0,6,30),'#ff6010',18,.7); p(circle(0,6,31),L,8); g=np.random.default_rng(3)
        for i in range(7): a=i*51.4; q=p.to(T(polar(a,18)[0],6+polar(a,18)[1],a)); q(poly((-11,9),(-12,-4),(-3,-11),(9,-8),(12,5),(2,12)),K,5,shadow=.5)
        p(circle(0,6,9),F_[2],4,shadow=.1); p.glow(circle(0,6,9),'#ffc040',10,.7,False)
    def Fk(p): # the jeweled scepter
        ln(p,[(0,94),(0,-20)],[9,12],H,4,eng=[[(-7,y),(7,y+6)] for y in range(24,88,10)]); [p(pil(20,9,0,y,3),G,4) for y in (14,60,90)]; [flm(p.to(T(x,-58,x*.6)),l,19,x*.1,F_) for x,l in ((-17,36),(17,36),(0,40))]; both(p,lambda q:(cv(q,[(4,4),(38,-6),(52,-42),(32,-80)],[15,14,11,1],G,6),cv(q,[(10,8),(30,16),(38,32)],[10,8,1],G,4))); p.glow(circle(0,-32,26),'#ff3050',18,.7); p(circle(0,-32,28),G,7); p(circle(0,-32,21),J,11,shadow=.2); p(poly((0,-49),(-5,-32),(0,-15),(5,-32)),DK,2,shadow=0); p.glow(circle(0,-32,9),'#ff6080',10,.5,False)
    def W(p): # an ember rune in cracked rock
        p(poly((-40,-24),(-18,-44),(16,-46),(42,-22),(46,14),(22,42),(-18,44),(-44,18)),K,11); L_=[[(0,-32),(0,32)],[(-24,-14),(0,8),(24,-14)],[(-20,20),(0,32),(20,20)]]; [p.glow(taper(q,[6]*len(q),smooth=False),'#ff7010',10,.7,False) for q in L_]; [ln(p,q,[8]*len(q),L,2,shadow=0) for q in L_]
    return P,M,Fk,W
# ================= Warrior
@spec('WARRIOR_ARMS','slain2_','zak')
def _():
    S=Mat('#242c34 #7c8894 #c4ced8 #ffffff','brushed',.25,.9); G=Mat('#1c0f04 #6a4716 #b88c3e #fbe6aa','hammer',.5,.9); N=Mat('#0e1318 #34404c #66737f #c8d4de','brushed',.5,.7); V=Mat('#080616 #221d4c #4c4494 #a8a0f0','cloth',.6,.35); L=emit('#3c2c98','#8a7cf0','#ece8ff'); H=Mat('#0a0503 #38221a #6c4836 #bc9078','leather',.8,.35)
    def P(p): # a crested war helm
        p(Shape([np.vstack([spline([(-10,-22),(-22,-50),(8,-58),(44,-40),(50,6)]),spline([(50,6),(34,-14),(20,-20)])])]),V,7,eng=[spline([(-4,-34),(16,-44),(36,-22)]),spline([(0,-26),(16,-32),(30,-18)])],ewidth=1.6); p(Shape([np.vstack([spline([(-30,22),(-34,-8),(-18,-32),(4,-36)]),spline([(4,-36),(28,-28),(35,0),(30,40)]),[(8,46),(12,8),(-6,8),(-12,20)]])]),S,12); p(poly((-34,-2),(4,-6),(12,4),(-6,8),(-32,8)),DK,3,shadow=0); cv(p,[(-37,-8),(0,-12),(36,-6)],[6,8,6],G,3); cv(p,[(-4,-10),(-2,-26),(8,-37)],[5,5,4],G,2.4); p(circle(20,2,6),G,3); p(circle(20,2,3),L,1.4,shadow=0); p(poly((-16,18),(-32,20),(-24,40),(-4,44),(-2,14)),N,5,eng=[[(-24,26),(-10,28)],[(-21,34),(-8,35)]])
    def M(p): # two greatswords crossed
        both(p,lambda q:swd(q.to(T(-52,30,62)),112,17,S,G,H,L,'#8070f0',1.7,4)); p(poly((-20,-12),(0,-26),(20,-12),(16,16),(0,32),(-16,16)),G,7); p(poly((-13,-8),(0,-17),(13,-8),(10,11),(0,22),(-10,11)),V,4,shadow=.2); p(gem(11,17).tf(T(0,2)),L,3)
    def Fk(p): # a war banner on its pike
        ln(p,[(-22,94),(-22,-66)],7,H,3); p.to(T(-22,-64))(poly((-8,6),(-11,-8),(0,-32),(11,-8),(8,6)),S,5,eng=[[(0,0),(0,-24)]]); p(Shape([np.vstack([spline([(-20,-54),(8,-60),(30,-50),(52,-58)]),[(46,-22),(54,2),(40,14),(48,40),(26,34),(20,58),(2,40),(-8,54),(-20,36)]])]),V,8,eng=[spline([(-2,-52),(2,-10),(-2,36)]),spline([(24,-48),(28,-8),(22,34)])],ewidth=1.8); ln(p,[(-24,-54),(-16,-56)],14,G,3); q=p.to(T(16,-10,4)); q(star(8,21,9),G,4); q(circle(0,0,7),G,3); q(circle(0,0,3.6),L,2,shadow=0); p(pil(13,9,-22,44,3),G,3)
    def W(p): # shield boss with laurels
        both(p,lambda q:[q.to(T(*polar(a,34),a-34))(leaf(26,13),G,4,eng=[[(0,0),(0,-20)]]) for a in (170,142,114,86,58)]); p(circle(0,-2,27),S,8); p(circle(0,-2,18),N,4,shadow=.2); swd(p.to(T(0,12)),34,8,S,G,H,None,'',1.5)
    return P,M,Fk,W
@spec('WARRIOR_FURY','howl')
def _():
    K=Mat('#060607 #232227 #504e58 #b0b0bc','hammer',.8,.9); R=Mat('#180302 #6c120c #b02c1c #f08068','cloth',.8,.2); I=Mat('#2c2214 #a08a5c #e8d8b0 #ffffff','grain',.35,.6); H=Mat('#0a0403 #3a1c10 #744028 #c88c64','leather',.8,.3); L=emit('#7c0c08','#e83018','#ffb088'); W_=Mat('#0c0402 #3c1c0c #743c20 #c08058','grain',1,.3)
    def P(p): # a horned iron helm
        both(p,lambda q:cv(q,[(20,-8),(46,-10),(56,-32),(44,-54)],[19,17,11,1],I,7)); p(Shape([np.vstack([spline([(-30,10),(-30,-24),(0,-42)]),spline([(0,-42),(30,-24),(30,10)]),[(28,36),(12,46),(10,14),(-10,14),(-12,46),(-28,36)]])]),K,12); both(p,lambda q:(q(poly((5,0),(25,-8),(23,6),(8,9)),DK,2,shadow=0),q.glow(circle(15,2,4),'#ff3010',8,.8,False),q(poly((9,3),(21,-2),(19,4),(11,6)),L,1.4,shadow=0))); p(poly((-6,-42),(6,-42),(6,2),(0,24),(-6,2)),K,5); cv(p,[(-31,-10),(0,-15),(31,-10)],[6,8,6],R,2.6); [p(circle(x,-12-(x==0)*2,2.6),I,1.4) for x in (-22,0,22)]
    def M(p): # spiked maces crossed with a chain
        def mc(q): ln(q,[(0,56),(0,-40)],8,W_,3); [q.to(T(0,-48,a))(poly((-6,-14),(0,-32),(6,-14)),I,3) for a in range(-150,180,45)]; q(circle(0,-48,18),K,9); q(pil(14,10,0,-26,3),R,3); ln(q,[(0,34),(0,54)],11,H,3)
        links(p,[(-80,-4),(-44,32),(0,42),(44,32),(80,-4)],10,K); both(p,lambda q:mc(q.to(T(0,8,60)))); p(circle(0,8,15),K,6); p(circle(0,8,8),L,3)
    def Fk(p): # a war drum with tusks
        both(p,lambda q:cv(q,[(34,-24),(58,-32),(58,-64),(40,-86)],[17,15,10,1],I,6)); p(Shape([np.vstack([[(-40,-34)],spline([(-40,-34),(-48,6),(-36,46)]),[(36,46)],spline([(36,46),(48,6),(40,-34)])])]),W_,14,eng=[[(-20,-20),(-23,40)],[(0,-18),(0,44)],[(20,-20),(23,40)]],ewidth=1.8); [ln(p,[(-42+i*14,-24),(-35+i*14,40)],3,I,1.4) for i in range(6)]; [ln(p,[(-28+i*14,-24),(-35+i*14,40)],3,I,1.4) for i in range(6)]; p(circle(0,-34,42,13),K,5); p(circle(0,-35,35,9),I,3,shadow=.2); p(circle(0,-35,13,4),R,1.4,shadow=0); p(pil(84,11,0,46,4),K,4); [p(circle(x,46,3),I,1.4) for x in (-32,-11,11,32)]
        [p.to(T(x,52,-x*.2))(taper([(0,0),(3,20),(-2,l)],[11,9,1]),(R,H,R)[i],4) for i,(x,l) in enumerate(((-24,36),(0,42),(24,36)))]
    def W(p): # a hand print in blood
        p.glow(circle(0,0,30),'#c01808',12,.4); [ (p(taper([(x*.62,4),(x,y)],[12,11],smooth=False),L,3,shadow=.2),p(circle(x,y,6.4),L,3,shadow=.1)) for x,y in ((-24,-24),(-9,-38),(8,-38),(22,-26))]; p(taper([(14,22),(38,2)],[13,10],smooth=False),L,3,shadow=.2); p(blob((-22,0),(18,-2),(21,20),(10,38),(-10,38),(-22,20)),L,6,shadow=.2); [ln(p,[(x,34),(x+1,34+l)],[5,2],L,1.4,shadow=.1) for x,l in ((-8,16),(6,12))]
    return P,M,Fk,W
@spec('WARRIOR_PROTECTION','ward')
def _():
    K=Mat('#08090b #2a2c32 #5c6068 #c0c4cc','hammer',.7,.8); D=Mat('#040406 #15161c #343640 #787c8c','stone',.5,.6); L=emit('#8c2204','#f06414','#ffdc90'); St=Mat('#0c0a0a #34302e #6c6460 #c4b8b0','stone',.9,.35); H=Mat('#0a0403 #34180e #6c3c24 #c08c64','leather',.8,.3); F_=(emit('#74200a','#e0500c','#ff9828'),emit('#e06c0c','#ffac30','#ffe480'),emit('#ffc850','#fff0a0','#ffffff'))
    def P(p): # anvil and hammer
        p.glow(circle(0,8,26),'#e05c10',14,.5); q=p.to(T(6,-6,-42)); ln(q,[(0,6),(0,-52)],7,H,3); q(pil(38,21,0,-50,4),K,6); p(Shape([np.vstack([[(-50,0)],spline([(-50,0),(-34,12),(-18,16)]),[(-14,28),(-26,44),(26,44),(14,28),(18,14),(38,14),(38,-4),(-28,-4)]])]),K,9,eng=[[(-28,2),(36,2)]],ewidth=1.8); ln(p,[(-22,-4),(32,-4)],4,L,1.4,shadow=0); [ln(p,[(8,-8),e],[3,.8],L,1,shadow=0) for e in ((24,-26),(34,-18),(18,-34),(2,-26))]
    def M(p): # an iron gate over embers
        p.glow(circle(0,18,30),'#e05c10',20,.6); both(p,lambda q:(q(poly((50,44),(50,-26),(78,-26),(78,44)),St,8,eng=[[(50,-6),(78,-6)],[(50,16),(78,16)],[(64,-26),(64,-6)],[(60,16),(60,44)]],ewidth=1.8),[q(pil(9,13,x,-31,1.5),St,3) for x in (54,64.5,75)],cv(q,[(78,36),(92,26),(94,8)],[9,7,1],K,4))); p(Shape([np.vstack([[(-50,42)],spline([(-50,42),(-50,0),(-30,-26),(0,-36)]),spline([(0,-36),(30,-26),(50,0),(50,42)])])]),F_[0],6,shadow=.1); [ln(p,[(x,-34+abs(x)*.34),(x,44)],7,K,3) for x in (-36,-18,0,18,36)]; [ln(p,[(-48,y),(48,y)],6,K,3) for y in (2,24)]; [p(circle(x,y,3.4),K,2) for x in (-36,-18,0,18,36) for y in (2,24)]; cv(p,[(-52,38),(-52,-2),(-31,-30),(0,-40),(31,-30),(52,-2),(52,38)],[8,9,9,10,9,9,8],D,4)
    def Fk(p): # a tower of black stone
        p(poly((-34,88),(-28,-34),(28,-34),(34,88)),D,12,eng=[[(-29,-6),(29,-6)],[(-31,24),(31,24)],[(-32,54),(32,54)],[(-8,-34),(-8,-6)],[(12,-6),(12,24)],[(-12,24),(-12,54)],[(10,54),(10,88)]],ewidth=1.8); p(poly((-40,-30),(-36,-54),(36,-54),(40,-30)),St,7); [p(pil(15,22,x,-64,2),St,5) for x in (-29,0,29)]; [flm(p.to(T(x,-54)),24,12,0,F_) for x in (-14.5,14.5)]
        for x,y in ((-13,12),(14,40)): p.glow(pil(9,22,x,y,4),'#ff7010',9,.7,False); p(pil(9,22,x,y,4.5),L,3,shadow=0)
        p.glow(circle(0,74,12),'#ff7010',10,.4,False); p(Shape([np.vstack([[(-11,88)],spline([(-11,88),(-11,72),(0,62)]),spline([(0,62),(11,72),(11,88)])])]),L,3,shadow=0); p(poly((-44,94),(-36,82),(36,82),(44,94)),St,5)
    def W(p): # an iron fist
        p(poly((-22,48),(-19,16),(19,16),(22,48)),K,7,eng=[[(-20,28),(20,28)],[(-21,38),(21,38)]],ewidth=2); p(blob((-28,-8),(-24,18),(0,24),(24,18),(28,-8)),K,9); [p(pil(14,28,x,-20+abs(x)*.12,6),K,5,eng=[[(x-6,-14),(x+6,-14)]]) for x in (-21,-7,7,21)]; p(taper([(27,14),(14,4),(-12,3)],[15,14,11]),K,6); [p(circle(x,-29+abs(x)*.12,3),L,1.6,shadow=0) for x in (-21,-7,7,21)]
    return P,M,Fk,W
