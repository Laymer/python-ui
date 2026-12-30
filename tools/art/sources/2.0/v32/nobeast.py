# ---- second version: no animals and no fur. Beast Mastery = Rexxar's axes and a clawed hide shield; Survival = the Eagle Spear, steel traps, rope, venom
OLV=Mat('#080a04 #28301a #525c34 #a0a870','leather',.9,.35); OLL=Mat('#12160a #3c4626 #707c48 #c0c88c','leather',.8,.4); HIL=Mat('#140a04 #54341a #946438 #dca870','leather',.9,.4); ROP=Mat('#1c1206 #6a4c22 #b08c50 #ecd8a0','cloth',.8,.25)
def slash(p,l=60,n=3,gap=13,w=7,b=6):
    """Claw marks: long curved cuts, thick in the middle, burning amber."""
    A=np.linspace(-1,1,13)
    for i in range(n):
        x=(i-(n-1)/2)*gap; k=1-.14*abs(i-(n-1)/2); L=[(x-b*t+b*.9*(1-t*t),l*.5*k*t) for t in A]; W=lambda m:[max(m*(1-abs(t)**1.7)*(1-.25*t),.4) for t in A]
        p.glow(taper(L,W(w*1.2),smooth=False),'#ff9410',8,.6,False); p(taper(L,W(w*1.5),smooth=False),DARK,1.5,shadow=0,outline=.8); p(taper(L,W(w*.85),smooth=False),AMB,1.4,shadow=0,outline=0)
def flap(p,l,w,m,b=0):
    """A stitched leather plate, tip up."""
    p(blob((-w*.5,5),(-w*.5+b*.4,-l*.5),(b-w*.16,-l*.93),(b+w*.16,-l*.93),(w*.5+b*.4,-l*.5),(w*.5,5)),m,5,eng=[spline([(-w*.32,0),(-w*.3+b*.4,-l*.48),(b,-l*.8),(w*.3+b*.4,-l*.48),(w*.32,0)])],ewidth=1.2)
def hshield(p,s=1):
    """Round hide shield, bronze rim, burning claw marks."""
    p=p.to(T(s=s)); p.glow(circle(0,0,46),'#ff9c18',14,.45); p(circle(0,0,46),HID,9,eng=[[polar(a,16),polar(a+5,36)] for a in range(20,380,45)],ewidth=1.4); p(band(37,49),BRZ,6)
    for a in range(0,360,45): p(circle(*polar(a,43),3.6),AXE,2)
    slash(p.to(T(0,0,14)),58,3,17,8.5,7)
def p_bm(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#ff9c18',30,.4); both(c,lambda q:axe3(q.to(T(108,-92,3)),196,1.04))
    for i,a in enumerate(range(36,325,12)): flap(c.to(T(*polar(a,R+19),a)),(26,21)[i%2],27,(HIL,HID)[i%2])
    c(band(R,R+25),HID,11)(band(R,R+6),BRZ,3.2,shadow=.5)(band(R+20,R+25),BRZ,2.6,shadow=.4)
    for a in range(45,316,30): c(circle(*polar(a,R+13),4.2),AXE,2.4)
    both(c,lambda q:(fang(q.to(T(*polar(160,R+22),166)),40,17,-5),fang(q.to(T(*polar(141,R+22),148)),34,15,-6))); q=c.to(T(0,R+26)); q(circle(0,0,19),BRZ,6)(circle(0,0,14),AMB,8,shadow=.2); q.glow(circle(0,0,9),'#ffb030',12,.7,False); hshield(c.to(T(0,-128)),.76)
def c_bm(p): both(p,lambda q:axe3(q.to(T(30,-26,34)),84,.66)); hshield(p.to(T(0,2)),.62)
def cap_bm(p,side):
    q=p.to(T(-60,2,0,.94)); both(q,lambda z:(fang(z.to(T(30,66,152)),46,18,-6),axe3(z.to(T(22,-94,13)),224,1.04))); fang(q.to(T(0,74,180)),46,18,0); hshield(q.to(T(0,24)),1.32)
def w_bm(s):
    s.halo('#ff9c18',26,.3); s.fog('#4c2c0c #a86820 #ffe0a0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#120802 #3c2008 #885014 #ffc868',reach=30,dens=.5,turb=1.4,cell=54,alpha=.45); k=[0]
    def pl(p,g): k[0]+=1; flap(p,g.uniform(21,26),27,(HIL,HID)[k[0]%2])
    s.grow(pl,24.6,seed=4,n=6,spin=0,jitter=0,bottom=.9); s.grow(lambda p,g:(fang(p.to(T(-10,0,-12)),32,13,-4),fang(p.to(T(10,0,12)),32,13,4),fang(p,42,15,0)),172,seed=6,n=3,spin=0,jitter=0,bottom=.85)
    s.rail(HID,-8,15,0,8,bevel=9); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.grow(lambda p,g:p(taper([(-4,9),(4,14)],[2.6,2.6],smooth=False),IVO,1.4,shadow=.4,outline=.6),14.3,layer='front',seed=3,n=4,spin=0,jitter=0,size=(1,1)); j=[0]
    def st(p,g):
        j[0]+=1
        if j[0]%2: slash(p.to(T(0,2,8)),17,3,7.4,3.8,2)
        else: p(circle(0,2,5.6),BRZ,3)(circle(0,2,2.6),AMB,1.4,shadow=0)
    s.grow(st,57.3,layer='front',seed=5,n=8,spin=0,jitter=0,size=(1,1))
def em_bm(p): both(p,lambda q:axe3(q.to(T(17,-36,16)),64,.5)); hshield(p.to(T(0,-14)),.5)
def spear(p,l=150,s=1,drip=True):
    """The Eagle Spear: a blade hooked like a beak at the origin and up, haft down, rope bindings, venom on the edge."""
    p=p.to(T(s=s)); p(taper([(0,-6),(1,l*.5),(0,l)],[11,12,10]),LWD,4.6); l>60 and p(poly((-7,l-4),(7,l-4),(0,l+24)),TRP,4)
    for y in (20,30,l*.62,l*.62+10): p(taper([(-7,y-2),(7,y+3)],[8,8],smooth=False),ROP,2.6,shadow=.4,outline=.7)
    p.glow(taper([(-14,-20),(-10,-80),(24,-122)],[14,18,6]),'#a0f020',12,.4)
    O=spline([(-13,-2),(-25,-34),(-19,-78),(6,-112),(44,-116)],n=14); I=spline([(44,-116),(24,-98),(13,-72),(15,-40),(12,-2)],n=14); p(Shape([np.vstack([O,I])]),AXD,9)
    p(Shape([np.vstack([O,spline([(44,-116),(8,-100),(-9,-72),(-14,-34),(-13,-2)],n=14)])]),AXE,4,shadow=.2,outline=.6); p(taper([(2,-14),(1,-50),(8,-80),(20,-100)],[2,6,5,1]),VEN,1.6,shadow=0,outline=.7)
    p(taper([(10,-14),(25,-24),(30,-42)],[13,9,1]),AXD,4); p(poly((-14,-8),(14,-8),(11,14),(-11,14)),RUS,5); p(gem(10,13).tf(T(0,3)),VEN,2,shadow=.2)
    if drip: vdrop(p.to(T(41,-92)),.62)
def trap2(p,s=1):
    """An open steel trap seen from above: two jaws, teeth inwards, hinge bolts, venom on the plate."""
    p=p.to(T(s=s)); p(circle(0,0,50),DARK,3,shadow=.5); p(circle(0,0,44),OLV,4,shadow=0,outline=0)
    p(taper([(-46,0),(46,0)],[10,10],smooth=False),RUS,3)
    for a in (28,56,84,96+28,152,180+28,236,264,304,332,0,180): p.to(T(*polar(a,45),a+180))(poly((-7.5,4),(-4,-10),(0,-24),(4,-10),(7.5,4)),TRP,4,shadow=.6)
    p(band(43,56),TRP,7)(band(48,51),RUS,1.6,shadow=0,outline=.5)
    for x in (-52,52): p(circle(x,0,12),TRP,5)(circle(x,0,5.4),RUS,3,shadow=.2)
    p(circle(0,0,16),RUS,5)(circle(0,0,10.5),VEN,5,shadow=.2); p.glow(circle(0,0,8),'#a0f020',10,.6,False)
def p_sv(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#98c828',28,.32); spear(c.to(T(*polar(-41,R+40),-41)),34,1.06,False); q=c.to(T(*polar(139,R+8),139)); q(taper([(0,-6),(0,-34)],[11,10],smooth=False),LWD,4.6); q(poly((-8,-32),(8,-32),(0,-64)),TRP,5)
    for i,a in enumerate(range(8,353,15)):
        if not (300<a<336 or 128<a<152): tooth(c.to(T(*polar(a,R+22),a)),None,(38,28)[i%2])
    c(band(R,R+25),TRP,11)(band(R,R+6),RUS,3.2,shadow=.5)
    for a in range(0,360,9): c(taper([polar(a,R+10),polar(a+7,R+20)],[8,8],smooth=False),ROP,2.4,shadow=.4,outline=.7)
    for a in (90,270): q=c.to(T(*polar(a,R+15),a)); q(circle(0,0,15),TRP,6)(circle(0,0,7),RUS,3,shadow=.2)
    q=c.to(T(0,R+26)); q(gem(36,44),RUS,6)(gem(23,30),VEN,6,shadow=.2); q.glow(gem(14,20),'#a0f020',11,.7,False)
def c_sv(p): both(p,lambda q:spear(q.to(T(24,8,52)),30,.54,False)); trap2(p.to(T(0,4)),.62)
def cap_sv(p,side):
    q=p.to(T(-60,4,0,.94)); q.glow(circle(0,30,60),'#a0d828',22,.2); trap2(q.to(T(0,34)),1.22); spear(q.to(T(-3,8,-3)),110,1.2)
def w_sv(s):
    s.halo('#90d020',22,.24); s.fog('#34400c #88a030 #f0ffb0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#0c0a02 #2c2c08 #64781c #d8f060',reach=30,dens=.45,turb=1.4,cell=54,alpha=.45); k=[0]
    def pl(p,g): k[0]+=1; flap(p,g.uniform(18,23),30,(OLV,OLL)[k[0]%2])
    s.grow(pl,28.7,seed=4,n=6,spin=0,jitter=0,bottom=.9); s.grow(lambda p,g:tooth(p.to(T(0,-1)),g,g.uniform(33,38)),57.3,seed=6,n=4,spin=0,jitter=0,bottom=.9)
    s.rail(TRP,-8,15,0,8,bevel=9); s.rail(RUS,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.grow(lambda p,g:p(taper([(-5,1),(4,10)],[7.6,7.6],smooth=False),ROP,2.2,shadow=.4,outline=.7),8.6,layer='front',seed=3,n=4,spin=0,jitter=0,size=(1,1))
    s.grow(lambda p,g:p(circle(0,4,7),TRP,4)(circle(0,4,3),RUS,1.6,shadow=0),86,layer='front',seed=9,n=5,spin=0,jitter=0,size=(1,1))
    s.grow(lambda p,g:(p.to(T(0,3))(gem(17,20),RUS,4)(gem(10,13),VEN,3,shadow=.2),p.glow(gem(8,10).tf(T(0,3)),'#a0f020',9,.6,False)),172,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1))
def em_sv(p): spear(p.to(T(-2,-24,-5)),52,.42,False); trap2(p.to(T(0,0)),.42)
