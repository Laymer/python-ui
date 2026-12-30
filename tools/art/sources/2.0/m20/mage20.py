"""Concept recipes for the three Mage specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project."""
from druid20 import *
from themes.mage import LBLUE
STYLES['MAGE_ARCANE'].update(kind='mist',sigils=False,add=False); STYLES['MAGE_FROST'].update(kind='mist',sigils=False,add=False)
# Arcane: violet enamel, old gold, the towers of Dalaran
ENV=Mat('#07030f #200e42 #4e2a92 #b08cf0','brushed',.5,.8); ENVD=Mat('#040209 #130826 #2e1858 #7c5cbc','brushed',.5,.7); AGOLD=Mat('#1c1003 #6c4a14 #c0923c #fff0b4','hammer',.6,.9)
ROOF=Mat('#080318 #281260 #5a34ac #c4a4ff','leather',.7,.6); WALL=Mat('#141024 #443e66 #8a84ac #e4defa','stone',.7,.3); CRYS=Mat('#140632 #4c1ea0 #a066f4 #f6e4ff','crystal',.8,1); CRYD=Mat('#0a0320 #2c1268 #6638b8 #d0acff','crystal',.8,1)
ARCL=emit('#7a28d0','#e298ff','#ffffff'); WHITEOF=Mat('#2c2450 #8880b8 #dcd6f6 #ffffff','cloth',.2,.7); IRISD=Mat('#1c0440 #5414a4 #a83cf0 #f0b4ff','grain',.4,.6)
# Fire: feathers that burn, blood-red enamel and the gold of the Sunstriders
PHX=Mat('#2a0402 #90200a #e8560e #ffc654','cloth',.8,.35); PHD=Mat('#160203 #540a0a #a42412 #f4823c','cloth',.8,.3); PHG=Mat('#5a2004 #c4660c #ffb434 #fff4b8','cloth',.6,.4); REDE=Mat('#120203 #4c080c #861619 #b8443a','brushed',.6,.45)
SUNG=Mat('#241002 #7c4c0c #d49a30 #fff2b0','hammer',.6,1); EMB=emit('#f05a08','#ffc040','#fff8d8')
# Frost: glacier ice, ebony steel and silver
ICEA=Mat('#08203c #2a68a4 #80c6f0 #ffffff','crystal',.8,1); ICED=Mat('#030c1e #113058 #2c6aa4 #a4dcfc','crystal',.8,1); ICEW=Mat('#3a6c94 #98ccea #e2f6ff #ffffff','crystal',.5,1); EBON=Mat('#04070d #121c2e #2e405c #90acd0','brushed',.6,.8); FSIL=Mat('#141c2a #566a86 #a4b8d0 #f8fcff','brushed',.5,1); FRL=emit('#2c8cec','#a8ecff','#ffffff')
def almond(w,h,k=.55): return blob((-w,0),(-w*k,-h*.86),(0,-h),(w*k,-h*.86),(w,0),(w*k,h*.86),(0,h),(-w*k,h*.86))
def kteye(p,s=1,rays=True):
    """The Eye of the Kirin Tor: gold lids, violet iris, a crown of rays. Centre at the origin, 150 px wide."""
    p=p.to(T(s=s))
    if rays:
        for a in (-78,78,-52,52,-26,26,0): l=62-abs(a)*.2; q=p.to(T(a*.42,-22+abs(a)*.16,a)); q(taper([(0,0),(0,-l*.5),(0,-l)],[11,7.5,1],smooth=False),AGOLD,4,eng=[[(0,-6),(0,-l*.8)]],ewidth=1.1)
        for a in (-65,65,-39,39,-13,13): q=p.to(T(a*.42,-24+abs(a)*.16,a)); q(crystal(40,11,.05),CRYS,4,eng=[[(0,0),(0,-38)]],ewidth=1)
        for a in (150,180,210): q=p.to(T(-(a-180)*.6,24,a)); q(taper([(0,0),(0,-30 if a==180 else -20)],[9,1],smooth=False),AGOLD,3.5)
    p(almond(75,40),AGOLD,8,eng=[almond(68,34).polys[0]],ewidth=1.4); p(almond(60,28),DARK,3,shadow=0); p(almond(58,26.5),WHITEOF,14,shadow=0)
    for x in (-1,1):   # fine veins of arcane light towards the corners
        for y0,y1 in ((-5,-9),(2,1),(8,11)): p(taper([(x*52,y0*.3),(x*40,y0),(x*28,y1)],[.5,1.6,.6]),ARCL,.8,shadow=0,outline=0)
    p(circle(0,0,25.5),DARK,3,shadow=.4); p(circle(0,0,24),IRISD,9,shadow=0,eng=[[polar(a,10),polar(a+5,22)] for a in range(0,360,15)],ewidth=1.1); p(band(9,13),ARCL,2,shadow=0,outline=0); p.glow(band(8,16),'#d070ff',6,.6,False)
    p(blob((0,-20),(-6,0),(0,20),(6,0)),DARK,2,shadow=0); p(circle(-8,-9,4.2),Mat('#ffffff #ffffff #ffffff #ffffff'),1,shadow=0,outline=0); p(circle(8,9,2),Mat('#e8c8ff #e8c8ff #e8c8ff #ffffff'),1,shadow=0,outline=0)
    p(taper([(-70,2),(-40,-26),(0,-36),(40,-26),(70,2)],[3,12,15,12,3]),ENV,5,eng=[spline([(-58,-9),(-30,-28),(0,-35),(30,-28),(58,-9)])],ewidth=1.1); p(taper([(-64,4),(-34,26),(0,33),(34,26),(64,4)],[2,7,9,7,2]),ENV,4)
    for x,y in ((-74,0),(74,0)): p(circle(x,y,7),AGOLD,4)(circle(x,y,3.8),ARCL,2.5,shadow=0)
    p(gem(15,21).tf(T(0,-39)),AGOLD,4)(gem(9,13).tf(T(0,-39)),ARCL,3,shadow=0)
def spire(p,h=90,w=22,s=1):
    """A tower of Dalaran with lit windows, violet roof and a floating crystal. Base at the origin."""
    p=p.to(T(s=s)); b=h*.52
    p(poly((-w*.5,4),(-w*.36,-b),(w*.36,-b),(w*.5,4)),WALL,6,eng=[[(-w*.4,-b*k),(w*.4,-b*k)] for k in (.18,.36,.54,.72)],ewidth=1)
    for y in (.3,.66): p(blob((-2.6,-b*y+5),(-2.6,-b*y-3),(0,-b*y-7),(2.6,-b*y-3),(2.6,-b*y+5)),ARCL,1.5,shadow=.2); p.glow(circle(0,-b*y,3),'#d070ff',5,.5,False)
    p(poly((-w*.56,-b+3),(-w*.62,-b-4),(w*.62,-b-4),(w*.56,-b+3)),AGOLD,2.6)
    p(blob((-w*.62,-b-3),(-w*.3,-b-h*.16),(-w*.09,-h*.86),(0,-h),(w*.09,-h*.86),(w*.3,-b-h*.16),(w*.62,-b-3)),ROOF,6,eng=[spline([(d*w*.3,-b-5),(d*w*.14,-b-h*.2),(0,-h*.93)]) for d in (-1,0,1)],ewidth=1)
    p(taper([(0,-h*.88),(0,-h-9)],[4.6,1],smooth=False),AGOLD,2)
def orbit(p,r,ry,ang,m=AGOLD,w=3.4): p(Shape(circle(0,0,r,ry).polys,circle(0,0,r-w,ry-w*.8).polys).tf(T(0,0,ang)),m,2)
def floater(p,l=30,w=13): p(poly((0,l*.42),(-w*.5,-l*.1),(0,-l*.58),(w*.5,-l*.1)),CRYS,5,eng=[[(0,l*.4),(0,-l*.55)],[(-w*.5,-l*.1),(0,-l*.02),(w*.5,-l*.1)]],ewidth=1)
def runes(p,g): p.glow(circle(0,0,6),'#c060ff',6,.35); rune(ARCL,None,11)(p.to(T(0,6)),g)
def ff(p,l,w,m,b=0,eye=False):
    """A burning feather: flame-shaped vane, bright shaft."""
    p(Shape([np.vstack([spline([(0,0),(-w*.4,-l*.28),(-w*.52+b*.4,-l*.6),(-w*.2+b*.85,-l*.87),(b,-l)]),spline([(b,-l),(w*.3+b*.85,-l*.84),(w*.52+b*.4,-l*.56),(w*.38,-l*.24),(0,0)])])]),m,5,eng=[[(-w*.3,-l*(k-.1)),(b*k,-l*(k+.1))] for k in ()],ewidth=1.1,shadow=.6); p(taper([(0,-2),(b*.35,-l*.5),(b*.8,-l*.88)],[w*.13,w*.1,.6]),PHG if m is not PHG else EMB,1.2,shadow=0,outline=.4)
    if eye: q=p.to(T(b*.55,-l*.66)); q(circle(0,0,w*.27),SUNG,3)(circle(0,0,w*.17),EMB,2,shadow=0)
def burn(mats,l,w): return lambda p,g:ff(p,l*g.uniform(.72,1.12),w,mats[int(g.integers(len(mats)))],g.uniform(-9,9))
def tongue(p,l,w,m,b,core=PHG):
    """A lick of flame: leans, narrows, curls at the tip, hot inside."""
    def sh(l,w,b): return taper([(0,5),(-b*.45,-l*.24),(b*.1,-l*.52),(b*1.05,-l*.78),(b*.7,-l)],[w*.8,w,w*.66,w*.3,.6])
    p(sh(l,w,b),m,6,eng=[spline([(-w*.2,0),(-b*.5-w*.18,-l*.26),(b*.05-w*.1,-l*.5),(b*.95,-l*.76)])],ewidth=1.1,shadow=.6); p(sh(l*.62,w*.46,b*.62),core,3,shadow=0,outline=.4)
def blaze(mats,l,w,core=PHG): return lambda p,g:tongue(p,l*g.uniform(.66,1.18),w*g.uniform(.85,1.1),mats[int(g.integers(len(mats)))],g.choice([-1,1])*g.uniform(5,11),core)
def pxfront(p,s=1):
    """Phoenix head from the front: crest of fire, sharp golden brows, long hooked beak. Base at the throat, 170 px tall."""
    p=p.to(T(s=s)); p.glow(circle(0,-84,46),'#ff6a10',22,.4)
    for a,l,m in ((-58,52,PHD),(58,52,PHD),(-42,68,PHX),(42,68,PHX),(-26,84,PHD),(26,84,PHD),(-13,98,PHX),(13,98,PHX),(0,112,PHG)): ff(p.to(T(a*.42,-62,a)),l,20,m,-a*.18,abs(a)<20)
    for a,l in ((-140,44),(140,44),(-160,52),(160,52),(-118,38),(118,38)): ff(p.to(T((1 if a>0 else -1)*20,-22,a)),l,19,PHD if abs(a)!=140 else PHX,0)
    p(blob((0,14),(-20,2),(-31,-24),(-35,-50),(-24,-74),(0,-82),(24,-74),(35,-50),(31,-24),(20,2)),PHX,14)
    for y,n,l in ((-4,4,24),(4,3,22),(12,2,20)):
        for i in range(n): x=(i-(n-1)/2)*15; p.to(T(x,y-8,180-x*.8))(leaf(l,15),PHG if (i+n)%2 else PHX,3,eng=[[(0,-3),(0,-l*.8)]],ewidth=1,shadow=.6)
    for x,y,a,l in ((-13,-70,-14,22),(13,-70,14,22),(0,-72,0,26)): p.to(T(x,y+8,a))(leaf(l,14),PHG,3,shadow=.5,eng=[[(0,-3),(0,-l*.8)]],ewidth=1)
    def side(q):
        q(blob((8,-42),(17,-52),(31,-55),(28,-43),(17,-37)),DARK,3,shadow=0); e=blob((11,-43),(18,-50),(28,-52),(24,-43),(17,-40)); q(e,EMB,3,shadow=0,outline=.6); q.glow(e,'#ffb030',9,.7,False); q(blob((18,-50),(15.6,-45),(18,-40.6),(20.4,-46)),DARK,1,shadow=0)
        q(taper([(4,-46),(17,-58),(34,-66),(52,-80)],[9,11,8,1]),SUNG,4,eng=[spline([(8,-50),(20,-60),(42,-72)])],ewidth=1.1)
        for i in range(3): q.to(T(30-i*2,-34+i*11,112+i*14))(leaf(24,11),(PHG,PHX,PHD)[i],3,shadow=.5)
    both(p,side)
    p(blob((0,-52),(-13,-43),(-13,-28),(-7,-12),(-1,8),(3,8),(8,-12),(13,-28),(13,-43)),SUNG,8,eng=[spline([(-12,-27),(-5,-22),(0,-24),(5,-22),(12,-27)]),spline([(-4,-46),(-2,-26),(0,0)])],ewidth=1.4)
    for x in (-1,1): p(taper([(x*6,-38),(x*4,-33)],[2.6,1.2],smooth=False),DARK,1,shadow=0)
def pxside(p,s=1):
    """Rising phoenix from the side, looking to -x: wing up, tail curling below. About 190 px tall."""
    p=p.to(T(s=s)); p.glow(blob((-50,-60),(60,-80),(70,40),(0,80)),'#f05008',26,.32)
    for pts,m,w in (((( 26,46),(46,76),(26,100),(-10,96),(-30,82)),PHD,15),(((22,46),(28,80),(0,92),(-34,72),(-52,60)),PHX,14),(((14,44),(10,70),(-20,74),(-44,50),(-52,34)),PHG,11)):
        p(taper(pts,[w,w,w*.8,w*.9,1]),m,5,eng=[spline(pts)],ewidth=1.1); q=p.to(T(*pts[3])); q(circle(0,0,w*.42),SUNG,3)(circle(0,0,w*.25),EMB,2,shadow=0)
    root=p.to(T(26,22))
    for row,(k,m) in enumerate(((1,PHD),(.8,PHX),(.58,PHG),(.36,PHX))):
        for i in range(9-row): a=-34+i*(84/(8-row)); l=128*k*(.62+.38*math.sin(math.pi*(.12+.62*(1-i/(8-row))))); ff(root.to(T(0,0,a)),l,24-row*3,m,6-i,False)
    root(taper([(2,8),(8,-20),(20,-48),(34,-72)],[18,20,14,2]),PHX,7,eng=[spline([(4,4),(8,-20),(22,-48)])])
    p(taper([(22,64),(26,34),(8,8),(-8,-18),(-12,-44)],[6,50,40,27,25]),PHX,14); g=np.random.default_rng(5)
    for t in np.linspace(0,1,8):
        for d in (-1,0,1):
            x=26*(1-t)-10*t+d*(17-9*t)-6*math.sin(t*3); y=50-88*t+abs(d)*4; p.to(T(x,y-8,178+d*-16-12*t))(leaf(25-7*t,16-5*t),(PHX,PHG,PHD)[int(g.integers(3))],3,shadow=.6,eng=[[(0,-3),(0,-18+5*t)]],ewidth=1)
    h=p.to(T(-14,-52))
    for a,l,m in ((104,54,PHD),(84,66,PHX),(64,70,PHD),(44,64,PHX),(24,50,PHG)): ff(h.to(T(8,-6,a)),l,15,m,-9,a in(84,44))
    h(blob((14,10),(-6,14),(-20,6),(-22,-8),(-8,-21),(10,-18),(19,-4)),PHX,10); h.to(T(6,8,150))(leaf(24,13),PHG,3); h.to(T(12,2,125))(leaf(24,12),PHX,3)
    h(blob((-14,-11),(-30,-12),(-46,-2),(-50,16),(-41,8),(-28,7),(-15,8)),SUNG,6,eng=[spline([(-16,1),(-30,0),(-42,4)])],ewidth=1.3); h(circle(-26,-5,1.6),DARK,1,shadow=0)
    h(blob((-15,-7),(-6,-11),(4,-6),(-5,-1)),DARK,2,shadow=0)(circle(-6,-6,3.6),EMB,2,shadow=0); h.glow(circle(-6,-6,5),'#ffc040',7,.8,False); h(taper([(-19,-10),(-6,-15),(12,-20),(24,-31)],[3,6,5,1]),SUNG,3)
    q=p.to(T(-2,22,12)); q(taper([(-20,-6),(0,6),(24,2)],[7,10,7]),SUNG,4); q(gem(17,22).tf(T(0,6)),SUNG,4)(gem(10,14).tf(T(0,6)),RUBY_,3,shadow=0)
RUBY_=Mat('#300208 #90081c #f03040 #ffd0c8','crystal',.6,1)
def sunm(p,r=11):
    for i in range(12): p.to(T(0,0,i*30))(taper([(0,-r*.7),(0,-r*(1.75 if i%2 else 1.4))],[r*.42,.8],smooth=False),SUNG,2)
    p(circle(0,0,r),SUNG,4)(circle(0,0,r*.62),EMB,4,shadow=.2)
def snow(p,r=30,m=ICEW,core=True):
    for i in range(6):
        q=p.to(T(0,0,i*60)); q(taper([(0,0),(0,-r*.7),(0,-r)],[r*.13,r*.13,.8],smooth=False),m,2.2)
        for k,l in ((.42,.3),(.66,.22)):
            for d in (-1,1): q(taper([(0,-r*k),(d*r*l,-r*(k+l*.62))],[r*.1,.8],smooth=False),m,1.8,shadow=.4)
        core and q(gem(r*.15,r*.24).tf(T(0,-r*.95)),m,1.6)
    if core: p(star(6,r*.13,r*.25),FSIL,2.5)(circle(0,0,r*.1),FRL,2,shadow=0)
def ice(p,l,w,m=ICEA,k=.06): p(crystal(l,w,k),m,5,eng=[[(-w*.06,0),(w*.02,-l*.52),(w*k,-l*.97)],[(-w*.48,-l*.62),(w*.02,-l*.52),(w*.48,-l*.55)]],ewidth=1.1)
def cluster(p,l=46,n=3,w=15,mats=(ICED,ICEA,ICEW)):
    for i in sorted(range(n),key=lambda i:-abs(i-(n-1)/2)): o=i-(n-1)/2; ice(p.to(T(o*w*.55,4,o*24)),l*(1-.24*abs(o)),w,mats[(i+n)%len(mats)],.08*o)
def icicle(p,l=34,w=11,m=ICEA): p(poly((-w*.5,-3),(-w*.28,l*.45),(0,l),(w*.24,l*.5),(w*.5,-3)),m,4,eng=[[(-w*.1,0),(0,l*.9)]],ewidth=1)
def ebonchill(p,s=1):
    """Head of Alodi's staff: a great shard held by ebony claws. Base of the collar at the origin, 180 px tall."""
    p=p.to(T(s=s)); p.glow(blob((0,-160),(-34,-90),(0,-20),(34,-90)),'#50b0ff',24,.42)
    def claw(q):
        q(taper([(10,-8),(42,-26),(58,-66),(50,-112),(28,-140)],[17,19,15,10,1]),EBON,7,eng=[spline([(16,-14),(44,-34),(56,-68),(47,-112)])],ewidth=1.4)
        for a,b,c_ in (((46,-32),(66,-36),(82,-54)),((57,-64),(74,-74),(82,-94)),((53,-98),(64,-112),(66,-130))): q(taper([a,b,c_],[11,8,1]),FSIL,4,eng=[spline([a,b])],ewidth=1)
        q(taper([(38,-22),(54,-50),(56,-74)],[2,3.4,1]),FRL,1.4,shadow=0,outline=.4); q(taper([(49,-58),(63,-61)],[7,7],smooth=False),FSIL,3)
    both(p,claw)
    for x,a,l,m in ((-15,-16,82,ICED),(15,16,82,ICED),(-8,-7,104,ICEA),(8,7,104,ICEA)): ice(p.to(T(x,-14,a)),l,22,m,0)
    l=150; p.to(T(0,-12))(poly((-15,0),(-23,-l*.6),(-9,-l*.86),(1,-l),(10,-l*.84),(23,-l*.56),(15,0)),ICEW,10,eng=[[(-4,0),(-3,-l*.52),(1,-l*.97)],[(-22,-l*.6),(-3,-l*.52),(22,-l*.56)],[(-22,-l*.6),(1,-l*.76),(22,-l*.56)]],ewidth=1.3)
    k=blob((-1,-104),(-6,-74),(-1,-44),(5,-74)); p(k,FRL,4,shadow=0,outline=0); p.glow(k,'#90e0ff',10,.75,False)
    p(poly((-27,8),(-34,-10),(-20,-22),(0,-15),(20,-22),(34,-10),(27,8)),EBON,6,eng=[spline([(-26,2),(0,-6),(26,2)])]); p(taper([(-29,8),(0,13),(29,8)],[6,7,6]),FSIL,3); q=p.to(T(0,-5)); q(circle(0,0,13),FSIL,4)(circle(0,0,9.6),ICED,3,shadow=0); snow(q,9,ICEW,False)
# ---- portraits
def p_ar(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,118),'#6a28c0',34,.36); orbit(c,152,140,-14,AGOLD,4.4); orbit(c,150,132,22,ENV,5)
    for s in (1,-1):
        q=c.to(T(sx=s))
        for a,h,w in ((118,66,20),(98,84,23),(56,70,21),(77,104,27)): spire(q.to(T(*polar(a,R+13),a*.72+6)),h,w)
        for a,l in ((134,34),(150,28),(165,24)): q.to(T(*polar(a,R+44),a-180))(circle(0,0,.1),CRYS); floater(q.to(T(*polar(a,R+44),(a-180)*.6)),l,14)
    base(cv,ENVD,AGOLD,29); around(c,runes,range(18,360,24),R+17); both(c,lambda q:cluster(q.to(T(*polar(143,R+20),143)),30,3,12,(CRYD,CRYS,CRYD)))
    c(gem(36,44).tf(T(0,110)),AGOLD,6)(gem(24,31).tf(T(0,110)),ARCL,8); cv.glow(gem(24,31).tf(T(0,110)),'#d070ff',9,.45,False); kteye(c.to(T(0,-116)),.98)
def p_fi(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,118),'#c83c06',34,.38)
    for r,l,w,m,angs in ((R+4,86,27,PHD,range(34,150,11)),(R+6,64,24,PHX,range(30,154,11)),(R+8,42,20,PHG,range(36,152,10))):
        both(c,lambda q:[ff(q.to(T(*polar(a,r),a-14+a*.02)),l*(1.12-.0035*abs(a-72)),w,m,-9) for a in reversed(angs)])
    for x,a,l,m in ((-26,196,74,PHD),(26,164,74,PHD),(-13,188,90,PHX),(13,172,90,PHX),(0,180,104,PHG)): ff(c.to(T(x,86,a)),l,24,m,0,True)
    base(cv,REDE,SUNG,27); around(c,lambda p,g:p(taper([(0,5),(0,-6)],[5,.8],smooth=False),SUNG,2,shadow=.5),range(6,360,12),R+16); around(c,lambda p,g:sunm(p,7.5),(48,84,120,240,276,312),R+17); sunm(c.to(T(0,104)),17); pxfront(c.to(T(0,-74)),.92)
def p_fr(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,118),'#2c78c8',34,.38); 
    g=np.random.default_rng(4)
    for r,l,w,m,st in ((R+8,70,21,ICED,11),(R+8,52,18,ICEA,13),(R+10,32,14,ICEW,12)): both(c,lambda q:[ice(q.to(T(*polar(a,r),a+(a-90)*-.12)),l*g.uniform(.7,1.15),w,m,g.uniform(-.1,.1)) for a in range(38,140,st)])
    for x,l in ((-58,40),(-43,56),(-28,44),(-14,66),(14,66),(28,44),(43,56),(58,40),(0,50)): icicle(c.to(T(x,math.sqrt(max(0,(R+18)**2-x*x)))),l,15,ICEA if int(abs(x))%2 else ICED)
    base(cv,EBON,FSIL,27); around(c,lambda p,g:p(taper([(-5,3),(0,-4),(5,3)],[1,2.4,1],smooth=False),FRL,1.2,shadow=0,outline=.4),range(15,360,30),R+17); around(c,lambda p,g:snow(p,9,ICEW,False),range(30,360,30),R+17)
    c(circle(0,108,20),FSIL,6)(circle(0,108,14),ICED,6,shadow=0); snow(c.to(T(0,108)),13,ICEW); ebonchill(c.to(T(0,-84)),.86)
# ---- top of the minimap
def c_ar(p): both(p,lambda q:(spire(q.to(T(56,30,24)),62,18),spire(q.to(T(34,16,12)),78,21))); kteye(p.to(T(0,8)),.74)
def c_fi(p): both(p,lambda q:[ff(q.to(T(16+i*7,22,48+i*13)),70-i*7,20,(PHD,PHX,PHG)[i%3],-6) for i in range(4)]); pxfront(p.to(T(0,34)),.66)
def c_fr(p): both(p,lambda q:[ice(q.to(T(18+i*13,30,24+i*13)),56-i*9,15,(ICED,ICEA,ICEW)[i%3]) for i in range(4)]); ebonchill(p.to(T(0,36)),.62)
# ---- ends of the bar
def cap_ar(p,side):
    q=p.to(T(-66,14)); q.glow(circle(0,-10,56),'#6a28c0',22,.36); orbit(q.to(T(0,-14)),78,70,-18,AGOLD,3.6)
    for x,y,h,w in ((-19,-40,86,17),(19,-40,86,17),(0,-6,142,34),(-36,-4,92,24),(36,-4,92,24),(-57,2,62,19),(57,2,62,19)): spire(q.to(T(x,y)),h,w)
    q(poly((-64,14),(-64,-22),(-56,-22),(-56,-16),(-48,-16),(-48,-22),(-40,-22),(-40,-16),(-32,-16),(-32,-24),(-24,-24),(-24,-18),(-14,-18),(-14,-26),(14,-26),(14,-18),(24,-18),(24,-24),(32,-24),(32,-16),(40,-16),(40,-22),(48,-22),(48,-16),(56,-16),(56,-22),(64,-22),(64,14)),WALL,5)
    for x,y,l in ((-46,54,28),(-24,66,34),(0,72,42),(24,66,34),(46,54,28)): floater(q.to(T(x,y,x*-.4)),l,15)
    kteye(q.to(T(0,24)),.84,False)
def cap_fi(p,side): pxside(p.to(T(-84,6)),.86)
def cap_fr(p,side):
    q=p.to(T(-64,56)); snow(q.to(T(0,-66)),82,Mat('#0c2c50 #2c6090 #6cacd4 #d8f4ff','crystal',.4,.8,alpha=.8),False)
    for a,l,m in ((-84,58,ICED),(84,58,ICED),(-62,64,ICEA),(62,64,ICEA),(-42,56,ICED),(42,56,ICED)): ice(q.to(T(a*.2,-2,a)),l,19,m)
    for x,l in ((-22,30),(-9,42),(6,36),(20,26)): icicle(q.to(T(x,6)),l,12,ICEA)
    ebonchill(q,.86)
# ---- frames along bars, minimap, windows
def w_ar(s):
    s.halo('#7030d0',26,.3); s.fog('#04020a #120826 #2a1454 #6a40b0',reach=38,dens=.88,turb=1.1,cell=62)
    s.grow(shard((CRYD,CRYS),36,15,3),29,seed=4,n=4,spin=10,bottom=.75); s.grow(lambda p,g:spire(p,48,17),172,seed=6,n=5,top=1,bottom=0,side=0,corner=0,spin=0,jitter=0,size=(1,1)); s.grow(lambda p,g:floater(p.to(T(0,-20)),24,11),172,seed=8,n=7,top=0,bottom=1,side=1,spin=0,jitter=0,size=(1,1))
    s.rail(ENVD,-6,17,1,6,bevel=8); s.rail(AGOLD,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(runes,57.3,layer='front',seed=9,n=6,spin=0,jitter=0,size=(.95,.95)); s.fog('#280c60 #7c40d0 #e8c0ff',reach=36,dens=.45,turb=1.3,cell=68,layer='mist',alpha=.32)
def w_fi(s):
    s.halo('#c03806',26,.34); s.fog('#080202 #1c0604 #400e06 #8c300e',reach=38,dens=.88,turb=1.2,cell=56)
    s.grow(blaze((PHD,PHX,PHX),58,20,PHG),17,seed=3,n=3,spin=10,bottom=.6); s.grow(blaze((PHX,PHG),36,15,EMB),29,seed=7,n=4,spin=12,bottom=.6)
    s.rail(REDE,-6,16,1,6,bevel=9); s.rail(SUNG,-6,-1.5,0,3,layer='front',bevel=2); s.strand(EMB,2.4,5,4,7,vary=.6,shadow=.3,outline=.4)
    s.grow(lambda p,g:sunm(p,8),172,layer='front',seed=8,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#500c04 #d04c0c #ffd070',reach=36,dens=.45,turb=1.4,cell=60,layer='mist',alpha=.32)
def w_fr(s):
    s.halo('#3084d8',26,.3); s.fog('#050c18 #12283e #2c5878 #84b8d8',reach=36,dens=.8,turb=1.1,cell=62)
    s.grow(lambda p,g:cluster(p,40*g.uniform(.8,1.1),3,13),43,seed=4,n=4,spin=8,bottom=0,side=.85); s.drips(ICED,24,(22,50),13,9,seed=6,layer='back',point=True,top=False)
    s.rail(EBON,-6,16,2,7,bevel=9); s.rail(ICEW,12,18,3.4,11,bevel=3); s.rail(FSIL,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(lambda p,g:snow(p,10,ICEW,True),86,layer='front',seed=9,n=7,spin=0,jitter=0,size=(1,1)); s.drips(ICEA,57,(12,26),9,8,seed=8,point=True,top=False); s.fog('#103c68 #4c9cd8 #e4f8ff',reach=36,dens=.45,turb=1.2,cell=68,layer='mist',alpha=.34)
def cr_ar(p):
    for a in (-52,52): p.to(T(0,2,a))(taper([(0,0),(0,-22)],[7,.8],smooth=False),AGOLD,2.6)
    p(gem(19,29).tf(T(0,-9)),AGOLD,4)(gem(11,18).tf(T(0,-9)),ARCL,3,shadow=0)
def cr_fi(p):
    for a,m in ((-48,PHX),(48,PHX),(0,PHG)): tongue(p.to(T(0,2,a)),34 if a==0 else 27,13,m,a*.1 or 4,EMB if a==0 else PHG)
    p(circle(0,-2,6.5),SUNG,3)(circle(0,-2,3.6),EMB,2,shadow=0)
def cr_fr(p):
    for a,l in ((-46,23),(46,23),(0,31)): ice(p.to(T(0,4,a)),l,12,ICEA if a else ICEW)
    p(poly((-9,4),(-7,-4),(7,-4),(9,4)),FSIL,2.4)
def em_ar(p): kteye(p.to(T(0,-22,0,.42)))
def em_fi(p): pxfront(p.to(T(0,-2,0,.36)))
def em_fr(p): ebonchill(p.to(T(0,0,0,.37)))
TH={
 'MAGE_ARCANE':(Theme('MAGE','ARCANE','Arcane',C('#5c34ac','#b08a40','#d890ff','#f6eeff'),ENVD,ENVD,AGOLD,LBLUE,'#b060f4',lambda t:4.2,cr_ar,em_ar,45),Wrap(w_ar,cap_ar,lambda s:None,ENVD),p_ar,c_ar),
 'MAGE_FIRE':(Theme('MAGE','FIRE','Fire',C('#b83210','#b88428','#ff9a2c','#fff2de'),REDE,REDE,SUNG,LBLUE,'#f07018',lambda t:4.4,cr_fi,em_fi,47),Wrap(w_fi,cap_fi,lambda s:None,REDE),p_fi,c_fi),
 'MAGE_FROST':(Theme('MAGE','FROST','Frost',C('#3a78b0','#7088a8','#9ce0ff','#f0faff'),EBON,EBON,FSIL,LBLUE,'#64b8f0',lambda t:4.4+1.6*abs(((t+200)/19)%2-1),cr_fr,em_fr,46),Wrap(w_fr,cap_fr,lambda s:None,EBON),p_fr,c_fr)}
exec(compile(open(os.path.join(HERE,'arcane2.py'),encoding='utf-8').read(),'arcane2.py','exec'))
