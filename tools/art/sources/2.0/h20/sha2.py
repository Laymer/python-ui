# Second round for the three Shaman specs. Runs inside shaman20.py.
# ---- Elemental: the Windlord rising out of a thunderhead
EYE=emit('#1478f0','#48b8ff','#c0ecff'); ZW=emit('#70c0ff','#b8e4ff','#eaf8ff'); MOU=Mat('#10203c #44709c #8cb8e0 #ecf8ff','brushed',.5,.35); CLN=Mat('#03060e #101c34 #2a446c #7ca4d4','stone',.3,.25); CLT=Mat('#1c3050 #5480b0 #a4ccf0 #ffffff','stone',.25,.3)
def cloud(p,w,h,seed,m=None,flat=True):
    """A heaped thundercloud: many round heads on top, flat below, lit from above."""
    g=np.random.default_rng(seed); n=max(int(w/13),4); L=[]
    for i in range(n): t=(i+.5)/n*2-1; r=h*(.30+.26*(1-t*t))*g.uniform(.82,1.15); L.append((t*w*.5*(1-.12),-h*.34*(1-t*t)*g.uniform(.6,1.3),r))
    if flat: L+=[(x*w*.34,h*.12,h*.26) for x in (-1,-.4,.3,1)]
    p(Shape(sum([circle(*v).polys for v in L],[])),m or CLD,h*.24,shadow=.8,outline=1)
    for x,y,r in L[:n]: p(taper([polar(a,r*.66) for a in (-62,-25,12,48)],[.8,r*.2,r*.2,.8]).tf(T(x,y)),CLT if m is not CLN else CLL,1.6,shadow=0,outline=0)
def wlord(p,s=1,horns=True,bl=1):
    """The Windlord: broad brow, great horns, eyes of pure lightning, moustache and beard blown to the sides like a gale."""
    p=p.to(T(s=s)); p.glow(blob((0,-60),(-46,-10),(0,50),(46,-10)),'#3c90ff',24,.55)
    if horns: both(p,lambda q:horn2(q,[(26,-34),(60,-38),(88,-62),(92,-98),(78,-128)],32,WHN))
    for i,(x,b,l) in enumerate(((-32,-34,50),(32,34,50),(-24,-26,72),(24,26,72),(-14,-13,88),(14,13,88),(0,9,98))):
        l*=bl; p(taper([(x*.7,14),(x*1.05,22+l*.3),(x*1.0+b*.25,20+l*.62),(x*.8+b*.7,12+l*.86),(x*.7+b*1.05,16+l*.8)],[20,21,14,7,1]),(SKD_,SKD_,SKY_,SKY_,MOU,MOU,SKY_)[i],6,eng=[spline([(x*.7-3,20),(x*1.04-3,24+l*.3),(x+b*.25-1,20+l*.58)]),spline([(x*.7+4,20),(x*1.04+4,24+l*.28),(x+b*.25+3,20+l*.52)])],ewidth=1,shadow=.7)
    p(poly((0,-58),(-26,-54),(-41,-34),(-44,-10),(-37,8),(-33,20),(-18,30),(0,33),(18,30),(33,20),(37,8),(44,-10),(41,-34),(26,-54)),SKY_,16,eng=[spline([(-37,4),(-29,10),(-25,20)]),spline([(37,4),(29,10),(25,20)]),spline([(-12,-30),(0,-26),(12,-30)])],ewidth=1.5)
    both(p,lambda q:(q(blob((5,-2),(14,-13),(32,-19),(38,-8),(29,5),(13,6)),DARK,3,shadow=0,outline=.9),q.glow(blob((8,-3),(20,-11),(32,-12),(24,1)),'#48a8ff',15,1,False),q(blob((8,-2),(19,-10),(32,-14),(27,1),(15,3)),EYE,1.4,shadow=0,outline=0),q.glow(circle(21,-6,5),'#d8f4ff',5,.6,False),zap(q,[(28,-8),(46,-16),(66,-34)],8,9,1),q(taper([(1,-6),(15,-17),(33,-26),(48,-25)],[13,16,13,2]),SKD_,7,eng=[spline([(8,-12),(18,-19),(34,-26)])],ewidth=1,shadow=.9)))
    p(poly((0,-14),(-6,2),(-10,11),(0,15),(10,11),(6,2)),SKY_,6,shadow=.5,outline=.7)
    both(p,lambda q:[q(taper(L,W_),m,4.5,shadow=.7,outline=.9) for L,W_,m in (([(1,17),(14,18),(27,27),(36,27+20*min(bl,1)),(42,27+38*min(bl,1))],[7,12,11,7,1],MOU),)])
    p(taper([(-43,-33),(-24,-43),(0,-47),(24,-43),(43,-33)],[12,14,16,14,12]),WGD,5,eng=[spline([(-38,-36),(-22,-44),(0,-48),(22,-44),(38,-36)])],ewidth=1.2); p(poly((-13,-39),(-10,-59),(0,-84),(10,-59),(13,-39),(0,-29)),WGD,6); q=p.to(T(0,-49)); q(gem(13,22),ZM,4,shadow=0); q.glow(gem(8,14),'#80d0ff',11,.85,False)
def p_el(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,134),'#3c8cff',34,.55)
    for sx in (1,-1):
        for a,b,l,w,sd in ((56,10,72,17,1),(84,6,92,23,2),(112,-4,86,21,3),(138,-10,70,16,4)): zap(c,[polar(sx*a,R+24),polar(sx*(a+b*.4),R+24+l*.45),polar(sx*(a+b),R+24+l)],w,sd+(9 if sx<0 else 0),2)
    for i,a in enumerate(range(44,317,17)): cloud(c.to(T(*polar(a,R+40),a)),62,34,i+1,CLN,False)
    for i,a in enumerate(range(36,325,24)): cloud(c.to(T(*polar(a,R+25),a)),60,32,i+31,CLD)
    for a,b,sd in ((48,70,21),(96,122,22),(140,162,25)):
        for sx in (1,-1): zap(c,[polar(sx*a,R+31),polar(sx*(a+b)/2,R+25),polar(sx*b,R+33)],9,sd+(sx<0)*7,1)
    c(band(R,R+11),WSL,5)(band(R+9,R+13),WGD,2.4,shadow=.4)
    for a in range(45,316,30): q=c.to(T(*polar(a,R+6),a)); q(gem(9,11),ZM,3,shadow=.2,outline=.7); q.glow(gem(6,8),'#80ccff',7,.6,False)
    q=c.to(T(0,R+30)); zap(q,[(-3,14),(6,42),(0,74)],19,6,2); cloud(q.to(T(0,2)),84,40,8,CLL); q=q.to(T(0,-2)); q(gem(25,31),WGD,5)(gem(16,21),ZM,5,shadow=.2); q.glow(gem(11,15),'#90d8ff',12,.8,False)
    wlord(c.to(T(0,-133)),.84,True,.3)
def c_el(p): both(p,lambda q:[cloud(q.to(T(x,y,r)),w,26,sd,m) for x,y,r,w,sd,m in ((62,16,20,56,4,CLN),(36,8,8,56,3,CLD))]); zap(p,[(44,10),(74,20),(98,12)],11,3,1); zap(p,[(-44,10),(-74,20),(-98,12)],11,4,1); wlord(p.to(T(0,-8)),.6,True,.34)
def cap_el(p,side):
    q=p.to(T(-61,10,0,.94)); q.glow(blob((-62,0),(0,-60),(62,0),(50,110),(-50,110)),'#3c8cff',26,.5)
    for x,y,w,h,sd,m in ((-34,26,84,52,1,CLN),(34,26,84,52,2,CLN),(-32,58,92,50,3,CLN),(32,58,92,50,4,CLN)): cloud(q.to(T(x,y)),w,h,sd,m)
    zap(q,[(-44,40),(-58,84),(-46,132)],21,8,3); zap(q,[(44,40),(58,84),(46,132)],21,3,3); both(q,lambda z:z.glow(circle(48,66,20),'#58b0ff',20,.6,False))
    for x,y,w,h,sd,m in ((-42,16,62,42,5,CLD),(42,16,62,42,6,CLD)): cloud(q.to(T(x,y)),w,h,sd,m)
    wlord(q.to(T(0,-22)),1.03,True,1.12)
    for x,y,w,h,sd,m in ((-40,108,74,36,7,CLD),(40,108,74,36,9,CLD),(0,114,86,38,11,CLL)): cloud(q.to(T(x,y)),w,h,sd,m)
def w_el(s):
    s.halo('#3c8cff',30,.45); s.fog('#04070e #14223c #35547e #a8ccf4',reach=36,dens=.66,turb=1.5,cell=54,alpha=.8)
    s.grow(lambda p,g:zap(p.to(T(0,-4,g.uniform(-24,24))),[(0,4),(g.uniform(-7,7),-g.uniform(16,22)),(g.uniform(-7,7),-g.uniform(40,54))],12,int(g.integers(999)),1),57.3,seed=3,n=6,spin=0,jitter=.3,bottom=.7)
    s.rail(SKD_,-6,12,0,6,bevel=8); s.grow(lambda p,g:cloud(p.to(T(0,1)),g.uniform(44,54),g.uniform(25,33),int(g.integers(99)),(CLD,CLN,CLD)[int(g.integers(3))]),34.5,seed=5,n=8,spin=4,jitter=.12,bottom=.85)
    s.rail(WSL,-7.6,-1.6,0,4,layer='front',bevel=3.4); s.strand(ZD,3.6,3,-3,7,vary=.3,outline=.5,shadow=.3); s.strand(ZW,1.5,3,-3,7,vary=.3,outline=0,shadow=0)
    s.grow(lambda p,g:p.to(T(0,-4))(gem(12,14),WGD,3)(gem(7,8.6),ZM,2,shadow=0),86,layer='front',seed=9,n=5,spin=0,jitter=0,size=(1,1)); s.fog('#1c3c68 #4c8cd8 #dcf0ff',reach=36,dens=.45,turb=1.6,cell=56,layer='mist',alpha=.3)
def cr_el(p): zap(p,[(-2,-6),(4,-20),(-1,-38)],9,3,0); cloud(p.to(T(0,-1)),42,25,3); p.to(T(0,-2))(gem(13,16),WGD,3)(gem(8,10),ZM,2.4,shadow=0)
def em_el(p): wlord(p.to(T(0,-22)),.46,True,.6)
# ---- Enhancement: a grey Frostwolf in spirit fire, carved bolts on the hammer
SPD=Mat('#050c16 #1a3044 #48687e #b4dcf0','fur',1.2,.25); SPM=Mat('#0e1c2a #3c5c74 #84a8bc #eafaff','fur',1.1,.25); SPL=Mat('#34485a #90acbc #dcecf2 #ffffff','fur',.8,.2); SPI=(SPD,SPM,SPL)
SF_=(emit('#0a4668','#1890c4','#4cd4f4'),emit('#30b0dc','#8ceeff','#dcffff'),emit('#a8f4ff','#ecffff','#ffffff'))
def lock(p,l,w,b,m):
    """A lock of fur that bends and ends in two or three points."""
    p(Shape([np.vstack([spline([(-w*.5,4),(-w*.52+b*.2,-l*.45),(b*.7-w*.16,-l*.86)]),[(b*.7-w*.02,-l*.74),(b*1.1,-l),(b*.8+w*.18,-l*.72)],spline([(b*.8+w*.24,-l*.8),(w*.46+b*.25,-l*.4),(w*.5,4)])])]),m,5,eng=[spline([(-w*.1,0),(-w*.1+b*.2,-l*.36),(b*.62,-l*.66)])],ewidth=1,shadow=.6,outline=.8)
def swolf(p,s=1,M=None,eye=None,fire=True,mk=1):
    """A Frostwolf spirit from the front: grey winter coat, pale muzzle, bared teeth, eyes of spirit fire. The mane falls down."""
    p=p.to(T(s=s)); D,Mi,L=M or SPI; e=eye or SPE; p.glow(blob((0,-60),(-50,0),(0,70),(50,0)),'#30c8f0',22,.65)
    both(p,lambda q:[lock(q.to(T(x,y,a)),l*(mk if y>10 else 1),w,b*mk,m) for x,y,a,l,w,b,m in ((8,40,176,58,28,3,D),(24,32,160,60,28,6,D),(36,16,146,60,28,8,D),(38,-4,132,50,26,8,D),(36,-20,112,36,22,6,D),(12,34,170,42,24,3,Mi),(26,22,150,44,24,6,Mi),(33,4,134,38,22,6,Mi),(33,-12,116,28,18,5,Mi))])
    both(p,lambda q:(q(poly((7,-38),(13,-60),(31,-83),(41,-60),(41,-26)),D,9),q(poly((17,-42),(22,-58),(31,-71),(35,-54),(33,-34)),DARK,3,shadow=0,outline=.6),[lock(q.to(T(x,y,a)),l,8,1,L) for x,y,a,l in ((20,-37,4,20),(27,-35,10,22))]))
    p(blob((0,-48),(-26,-44),(-42,-18),(-38,8),(-22,24),(0,28),(22,24),(38,8),(42,-18),(26,-44)),Mi,15)
    p(poly((0,-49),(-22,-44),(-36,-24),(-20,-24),(-9,-12),(-6,4),(0,8),(6,4),(9,-12),(20,-24),(36,-24),(22,-44)),D,7,shadow=.15,outline=0,eng=[spline([(-3,-44),(-5,-28),(-2,-12)]),spline([(3,-44),(5,-28),(2,-12)])],ewidth=1)
    both(p,lambda q:(q(poly((10,9),(24,2),(40,2),(34,17),(18,27)),L,5,shadow=.15,outline=.3),lock(q.to(T(33,10,128)),20,14,3,L),q(poly((7,-3),(17,-14),(34,-19),(28,-3),(15,1)),DARK,3,shadow=0,outline=.7),q.glow(circle(21,-8,7),'#40e0ff',14,1,False),q(poly((10,-4),(19,-12),(31,-16),(25,-4),(16,-1)),EYE,1.4,shadow=0,outline=0),q(taper([(3,-7),(16,-18),(33,-25),(41,-22)],[9,11,8,1]),D,5,shadow=.8)))
    if fire: both(p,lambda q:flm(q.to(T(27,-10,46)),36,12,7,SF_))
    p(poly((0,24),(-16,26),(-28,40),(-22,48),(-14,57),(0,59),(14,57),(22,48),(28,40),(16,26)),DARK,4,shadow=.3); p.glow(blob((-14,36),(14,36),(0,50)),'#28b8e8',8,.6,False)
    p(poly((-21,47),(-12,53),(0,54),(12,53),(21,47),(14,63),(0,68),(-14,63)),L,5)
    for x,h in ((-16,18),(-9.5,8),(-3.4,6),(3.4,6),(9.5,8),(16,18)): p(poly((x-3.2,55-abs(x)*.28),(x+3.2,55-abs(x)*.28),(x*.94,55-abs(x)*.28-h)),IVO,1.6,shadow=.2,outline=.6)
    for x,h in ((-21,9),(-14,22),(-7.6,9),(-2.6,7),(2.6,7),(7.6,9),(14,22),(21,9)): p(poly((x-3.3,28+abs(x)*.28),(x+3.3,28+abs(x)*.28),(x*.97,28+abs(x)*.28+h)),IVO,2,shadow=.3,outline=.7)
    p(blob((-10,-2),(10,-2),(17,10),(27,28),(29,40),(17,34),(0,27),(-17,34),(-29,40),(-27,28),(-17,10)),L,10,eng=[spline([(-19,14),(-13,6),(-9,2)]),spline([(19,14),(13,6),(9,2)]),spline([(-14,8),(-8,13)]),spline([(14,8),(8,13)]),[(0,21),(0,30)],spline([(-23,22),(-15,17),(-10,8)]),spline([(23,22),(15,17),(10,8)])],ewidth=1.2); p(blob((-11,9),(0,5),(11,9),(5,19),(0,22),(-5,19)),DARK,5,shadow=.3,outline=.6); p(taper([(-5,10),(0,8.6),(4,10)],[.6,2.4,.6]),SPL,1,shadow=0,outline=0)
def brune(p,s=1):
    """A carved bolt of the storm, glowing hot."""
    p=p.to(T(s=s)); S=poly((5,-27),(-13,3),(-2,3),(-7,27),(13,-6),(2,-6)); p.glow(S,'#ff7010',11,.9,False); p(S,EMB,2.4,shadow=0,outline=.8)
def doomh(p,s=1,l=150,rune=True):
    """The Doomhammer upright: one huge block of black metal with stepped faces, iron wolf-tooth edges and a carved bolt. 128 wide."""
    p=p.to(T(s=s)); p(taper([(0,0),(0,l)],[16,14],smooth=False),LTH,5,eng=[[(-8,y),(8,y+7)] for y in range(48,int(l)-6,9)],ewidth=1.4)
    if l>60: p(poly((-12,l-8),(12,l-8),(10,l+8),(0,l+20),(-10,l+8)),BLK,5); p(taper([(-11,l-8),(11,l-8)],[6,6],smooth=False),BRZ,2.4)
    p(poly((-15,34),(15,34),(11,52),(-11,52)),BLE,5)
    both(p,lambda q:(q(poly((18,-31),(42,-36),(42,36),(18,31)),BLK,8),q(poly((38,-44),(52,-48),(66,-36),(66,36),(52,48),(38,44)),BLK,11,eng=[[(53,-38),(53,38)]],ewidth=1.8),q(poly((37,-45),(43,-47),(43,47),(37,45)),BRZ,3,shadow=.6),[q(poly((65,y-8),(65,y+8),(74,y)),BLE,3.4,shadow=.5) for y in (-22,0,22)]))
    p(poly((-24,-38),(-15,-47),(15,-47),(24,-38),(24,38),(15,47),(-15,47),(-24,38)),BLK,11); p(poly((-10,-45),(-5,-56),(0,-70),(5,-56),(10,-45)),BLE,5); p(poly((-17,-31),(17,-31),(17,31),(-17,31)),DARK,3,shadow=0,outline=.8)
    both(p,lambda q:[q(circle(20,y,2.6),BRZ,1.6) for y in (-36,36)]+[q(circle(59,y,3),BRZ,1.8) for y in (-28,28)])
    if rune: brune(p,.98)
def p_en(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#28b8e8',30,.5)
    for i,a in enumerate((52,68,84,100,116,132,148)):
        for sx in (1,-1): flm(c.to(T(*polar(sx*a,R+24),sx*(a*.62))),(58,74,62,78,58,64,46)[i],30,sx*(8,-7)[i%2],SF_)
    for i,a in enumerate(range(40,321,10)): lock(c.to(T(*polar(a,R+20),a+(5,-6,2)[i%3])),(34,29,37)[i%3],22,(4,-3)[i%2],(FRO,FRL,FRO)[i%3])
    c(band(R,R+27),BLK,11)(band(R,R+6),BRZ,3.2,shadow=.5)(band(R+24,R+28),BLE,2.4,shadow=.4)
    for i,a in enumerate(range(48,313,24)):
        q=c.to(T(*polar(a,R+15.5),a))
        if i%2: brune(q,.36)
        else: q(poly((-9,-13),(9,-13),(8,11),(-8,11)),LTH,4,eng=[[(-8,-6),(8,-2)],[(-8,3),(8,7)]],ewidth=1.4)
    both(c,lambda q:fang(q.to(T(*polar(154,R+22),158)),38,15,-6)); q=c.to(T(0,R+26)); q(poly((-20,-14),(20,-14),(24,3),(0,30),(-24,3)),BLK,7); brune(q.to(T(0,3)),.56)
    h=c.to(T(0,-170)); zap(h,[(52,-8),(84,-26),(110,-12)],14,4,2,'#30c8f0',SF_); zap(h,[(-52,-8),(-84,-26),(-110,-12)],14,7,2,'#30c8f0',SF_); doomh(h,.72,24,False); brune(h.to(T(0,-8)),.5); swolf(c.to(T(0,-126)),.62,mk=.34)
def doomhead(p,s=1): doomh(p.to(T(s=s)),1,24)
def c_en(p): zap(p,[(44,-22),(70,-10),(94,-16)],12,4,1,'#30c8f0',SF_); zap(p,[(-44,-22),(-70,-10),(-94,-16)],12,5,1,'#30c8f0',SF_); doomh(p.to(T(0,-26)),.66,20); swolf(p.to(T(0,10)),.46,mk=.6)
def cap_en(p,side):
    q=p.to(T(-61,0,0,.94)); q.glow(blob((-60,-80),(0,-110),(60,-80),(50,110),(-50,110)),'#28b8e8',26,.5)
    for x,y,a,l,w,b in ((-54,46,-16,92,30,6),(54,46,16,92,30,-6),(-58,84,-22,74,30,6),(58,84,22,74,30,-6),(-36,110,-14,70,30,5),(36,110,14,70,30,-5),(-14,120,-4,50,28,3),(14,120,4,50,28,-3)): flm(q.to(T(x,y,a)),l,w,b,SF_)
    zap(q,[(26,-96),(46,-124),(38,-152)],15,2,2,'#30c8f0',SF_); zap(q,[(-26,-96),(-46,-122),(-52,-148)],15,6,2,'#30c8f0',SF_); doomh(q.to(T(0,-74)),1.0,190); swolf(q.to(T(0,42)),1.04)
    for x,y,a,l,w,b in ((-60,126,-14,62,26,8),(60,126,14,62,26,-8),(-40,136,-6,34,20,-5),(40,136,6,34,20,5)): flm(q.to(T(x,y,a)),l,w,b,SF_)
    zap(q,[(-62,-44),(-72,-12),(-58,20)],11,5,1,'#30c8f0',SF_); zap(q,[(62,-44),(72,-12),(58,20)],11,9,1,'#30c8f0',SF_)
def w_en(s):
    s.halo('#28b8e8',28,.42); s.fog('#02121c #0a4060 #2090c0 #b0f4ff',reach=36,dens=.6,turb=1.5,cell=52,alpha=.7); s.grow(lambda p,g:flm(p,g.uniform(30,62),g.uniform(17,27),g.uniform(-9,9),SF_),28.7,seed=14,n=6,spin=12,bottom=.5)
    s.grow(lambda p,g:lock(p.to(T(0,0,g.uniform(-10,10))),g.uniform(20,29),19,g.uniform(-5,5),(FRO,FRL)[int(g.integers(2))]),14.3,seed=4,n=6,spin=6,bottom=.95); s.grow(lambda p,g:fang(p,g.uniform(30,36),13,g.uniform(4,7)),129,seed=6,n=4,spin=0,jitter=0,bottom=.9)
    s.rail(BLK,-8,15,0,8,bevel=10); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6); k=[0]
    def st(p,g):
        k[0]+=1
        if k[0]%3: p(poly((-11,-12),(11,-12),(10,9),(-10,9)),LTH,4,eng=[[(-10,-6),(10,-2)],[(-10,2),(10,6)]],ewidth=1.3,shadow=.7)
        else: brune(p.to(T(0,-1)),.42)
    s.grow(st,28.7,layer='front',seed=5,n=9,spin=0,jitter=0,size=(1,1)); s.fog('#0c3c58 #289cc8 #c4f6ff',reach=36,dens=.42,turb=1.6,cell=56,layer='mist',alpha=.28)
def cr_en(p): both(p,lambda q:fang(q.to(T(8,-3,34)),25,10,5)); p(poly((-13,-14),(13,-14),(15,2),(0,15),(-15,2)),BLK,5); brune(p.to(T(0,-2)),.44)
def em_en(p): swolf(p.to(T(0,-22)),.48,None,None,False)
# ---- Restoration: calm deep water, one great wave a side, the scepter above
def bwave(p,s=1,n=1):
    """A great wave: narrow foot, deep hollow, a thick lip of foam rolling over towards +x. About 110 high."""
    p=p.to(T(s=s)); p.glow(blob((-20,0),(-10,-70),(40,-100),(60,-50),(20,0)),'#20c8c8',18,.4)
    o=spline([(-14,20),(-30,-12),(-24,-52),(2,-86),(40,-98),(70,-84),(80,-54)],n=14); i=spline([(80,-54),(66,-62),(46,-58),(30,-40),(24,-16),(28,6),(18,20)],n=14); p(Shape([np.vstack([o,i])]),SEA,15,shadow=.8)
    for a,m,w in (([(-6,18),(-20,-12),(-15,-48),(7,-77),(40,-88),(66,-76)],SEL,12),([(2,18),(-8,-12),(-3,-44),(16,-68),(42,-77),(64,-68)],SEP,5),([(9,18),(3,-12),(9,-40),(26,-60),(46,-68)],SEL,9),([(15,16),(13,-10),(18,-34),(32,-52)],SEP,3.6)): p(taper(a,[w*.4]+[w]*(len(a)-2)+[1]),m,3,shadow=0,outline=0)
    L=[]; g=np.random.default_rng(3)
    for t in np.linspace(.6,1,9): k=o[int(t*(len(o)-1))]; L+=circle(k[0]+g.uniform(-1.5,1.5),k[1]+g.uniform(-1.5,3),5+13*(t-.6)/.4*g.uniform(.85,1.1)).polys
    for x,y,r in ((88,-40,10),(74,-42,9),(94,-56,7.5),(64,-52,7),(84,-28,6)): L+=circle(x,y,r).polys
    p(taper([tuple(v) for v in o[int(.28*len(o)):int(.68*len(o)):3]],[1.4,3.4,5,6.4,7]),FOM,2.4,shadow=.3,outline=.5); p(Shape(L),FOM,7,shadow=.5,outline=.9)
    for x,y,r in ((62,-88,6),(76,-72,7),(84,-52,6)): p(taper([polar(a,r) for a in (110,160,210,250)],[.8,2.6,2.6,.8]).tf(T(x,y)),SEP,1.2,shadow=0,outline=0)
    for x,y,s_,a in ((100,-34,.3,160),(80,-14,.34,170),(104,-74,.24,120)): drop(p.to(T(x,y,a)),s_,SEP)
def shell_(p,s=1,m=None):
    """A scallop: one fan with a wavy rim, ribs running to the hinge. Opens upwards."""
    p=p.to(T(s=s)); n=7; P=[(-11,18)]
    for i in range(n):
        a0=-66+i*132/n; a1=a0+132/n
        for t in np.linspace(.08,.92,6): a=a0+(a1-a0)*t; r=48+5.5*math.sin(math.pi*t)-abs((a0+a1)/2)*.07; x,y=polar(a,r); P.append((x,y+20))
    P.append((11,18)); p(Shape([np.array(P)]),m or PRL,9,eng=[[(math.sin(math.radians(a))*10,16-math.cos(math.radians(a))*10+4),(math.sin(math.radians(a))*43,20-math.cos(math.radians(a))*43)] for a in [-66+i*132/n for i in range(1,n)]],ewidth=1.8); p(blob((-20,14),(0,10),(20,14),(13,27),(0,30),(-13,27)),GLT,5)
def tdrop(p,s=1):
    p=p.to(T(s=s)); p.glow(circle(0,4,10),'#60fff0',9,.6); drop(p,1); 
def sharas(p,s=1,l=150):
    """Sharas'dal: a broad golden trident whose arms cradle a living drop of the sea. Orb at the origin."""
    p=p.to(T(s=s)); p.glow(circle(0,0,40),'#40f0e8',28,.8); p(taper([(0,20),(0,l)],[13,10],smooth=False),GLT,5)
    if l>100:
        for y in range(52,int(l)-10,20): p(blob((-9,y-4),(9,y-4),(9,y+4),(-9,y+4)),GLT,3)
        p(poly((-8,l-4),(8,l-4),(0,l+22)),GLT,4)
    p(poly((0,-112),(-9,-88),(-16,-70),(-8,-60),(-6,-22),(6,-22),(8,-60),(16,-70),(9,-88)),GLT,7,eng=[[(0,-100),(0,-34)]],ewidth=1.4)
    both(p,lambda q:(q(taper([(0,33),(28,30),(44,6),(43,-24),(33,-50),(37,-80)],[19,20,18,15,12,3]),GLT,8,eng=[spline([(10,32),(31,24),(41,2),(38,-28)])],ewidth=1.6),q(poly((37,-100),(27,-78),(30,-66),(40,-62),(47,-74)),GLT,5),q(taper([(43,2),(58,-8),(63,-28)],[13,9,1]),GLT,5),q(taper([(24,31),(44,38),(54,54)],[12,8,1]),GLT,5),q(circle(41,8,5.6),PRL,3.4)))
    p(circle(0,0,28),GLT,6)(circle(0,0,23),TID,14,shadow=.2); p.glow(circle(0,0,15),'#90fff4',18,.6,False)
    for a,b,r in ((205,330,15),(25,150,15)): p(taper([polar(a+(b-a)*t,r*(1-.55*t)) for t in np.linspace(0,1,7)],[1,4,5.4,5,3.6,2.4,.8]),SEP,1.6,shadow=0,outline=0)
    p(blob((-14,-8),(-7,-16),(3,-17),(-4,-10)),FOM,2,shadow=0,outline=0); p(poly((-14,25),(14,25),(9,42),(-9,42)),GLT,5)(circle(0,33,5),PRL,3)
def swirlring(c,r0,n=9):
    """Smooth water flowing round: broad ribbons, no tangle."""
    for j,(m,w,r,am,ph) in enumerate(((SEL,15,8,3.4,0),(SEP,6,5,3.4,.5),(SEL,11,21,3.0,2.2),(FOM,2.6,14,3.4,1.1),(SEP,4.4,24,3.0,2.7))): c(taper([polar(a,r0+r+am*math.sin(math.radians(a*n)+ph)) for a in range(4,361,5)],[w*.6]+[w]*70+[w*.6]),m,3,shadow=.3,outline=.4 if j in (0,2) else 0)
def p_rs(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,134),'#20c4c4',34,.55)
    both(c,lambda q:(bwave(q.to(T(R+16,38,16)),.84),bwave(q.to(T(74,92,34)),.74)))
    both(c,lambda q:[tdrop(q.to(T(x,y,a)),s_) for x,y,a,s_ in ((R+44,-68,14,.62),(R+18,-94,8,.5),(R+70,-88,10,.42))])
    c(band(R,R+29),SEA,12); swirlring(c,R)
    c(band(R,R+6.5),GLT,3.4,shadow=.6)
    for a in range(30,331,30): c(circle(*polar(a,R+4),4.6),PRL,3,shadow=.6)
    shell_(c.to(T(0,R+20,180)),1.02); c(circle(0,R+24,11),PRL,9,shadow=.8); c.glow(circle(-2,R+23,6),'#d0fffa',10,.6,False); sharas(c.to(T(0,-126)),.78,30)
def c_rs(p): both(p,lambda q:bwave(q.to(T(38,24,6)),.56)); sharas(p.to(T(0,2)),.54,30)
def cap_rs(p,side):
    q=p.to(T(-62,0,0,.92)); sharas(q.to(T(0,-46)),1.0,176); both(q,lambda z:bwave(z.to(T(17,112,-3)),.8)); both(q,lambda z:tdrop(z.to(T(58,-14 ,8)),.5))
    for j,(y,m,w) in enumerate(((112,SEA,26),(118,SEL,15),(124,SEP,6))): q(taper([(x,y+4*math.sin(x*.09+j)) for x in range(-66,67,11)],[1]+[w]*11+[1]),m,6 if j<2 else 2,shadow=.5 if j<2 else 0,outline=.9 if j<2 else 0)
    g=np.random.default_rng(6); q(Shape(sum([circle(x+g.uniform(-3,3),134-abs(x)*.1+g.uniform(-2,2),g.uniform(6,10)).polys for x in range(-54,55,9)],[])),FOM,6,shadow=.5,outline=.8)
def w_rs(s):
    s.halo('#20c4c4',28,.42); s.fog('#02141c #06404c #148894 #a8fff4',reach=32,dens=.5,turb=1.5,cell=54,alpha=.55)
    s.grow(lambda p,g:bwave(p.to(T(-12,6,g.uniform(-4,4))),g.uniform(.4,.5)),64.5,seed=4,n=5,spin=0,jitter=.06,bottom=.7)
    s.grow(lambda p,g:tdrop(p.to(T(26,-26-g.uniform(0,10))),g.uniform(.32,.44)),129,seed=12,n=5,spin=0,jitter=.1,bottom=.8)
    s.rail(SEA,-7,16,0,8,bevel=9); s.strand(SEL,8,3.2,4.6,5,vary=.2,outline=.4,shadow=.4); s.strand(SEP,3,3.2,3,5,vary=.2,outline=0,shadow=0); s.strand(FOM,1.6,2.6,9,5,vary=.3,outline=0,shadow=.2)
    s.rail(GLT,-7.8,-3.4,0,3,layer='front',bevel=2.8); s.grow(lambda p,g:p(circle(0,1,6.4),GLT,3)(circle(0,1,4.8),PRL,3.4,shadow=0),86,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#0c5460 #38c8c8 #e4ffff',reach=36,dens=.4,turb=1.5,cell=58,layer='mist',alpha=.26)
def cr_rs(p): shell_(p.to(T(0,-5)),.56); p(circle(0,5,6),PRL,4)
def em_rs(p): sharas(p.to(T(0,-14)),.42,60)
