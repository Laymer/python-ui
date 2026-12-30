"""Restoration, second version: the Emerald Dream. Night-dark bark with emerald light in its veins, crystal, spirit stag, dream mist."""
L1=Mat('#02120a #084026 #128048 #74f0a8','grain',.5,.5); L2=Mat('#04190e #0e5c32 #26a65c #b0ffc8','grain',.5,.5); L3=Mat('#0c3a20 #24a05c #6cf09c #f0fff0','grain',.3,.5)
TRUNK=Mat('#030607 #0e1c1c #23403a #6a9a88','grain',1.3,.2); STAG=Mat('#0e4e36 #3cac78 #acf4c8 #ffffff','fur',.45,.4); HORN=Mat('#1e604a #6ccc98 #d4ffe0 #ffffff','grain',.4,.6)
PETAL=Mat('#3c3a78 #8c8ad8 #d0d4ff #ffffff',amt=.3,spec=.4); LIFE=emit('#0a8048','#54f898','#f0fff0'); MGOLD=Mat('#1c1204 #6e5414 #bc9c3c #fff0b4','hammer',.6,.9); EMER=Mat('#032c18 #0c8048 #38dc84 #ecfff0','crystal',.8,1); GLINT='#3ce088'
def vein(p,pts,w=3): p(taper(pts,[w*.3,w,w*.3]),LIFE,1.2,shadow=0,outline=.4); p.glow(taper(pts,[w,w*1.6,w]),GLINT,6,.45,False)
def curl(p,s=1,m=None,tip=True):
    """A tendril that rolls up, with a drop of light in its middle."""
    p=p.to(T(s=s)); a=np.linspace(0,1,15); q=[(0,4),(2,-12)]+[(13-(15*(1-t)+3)*math.cos(t*8.2),-24-(15*(1-t)+3)*math.sin(t*8.2)) for t in a]; p(taper(q,[7,5.5,4,3,1.6]),m or TRUNK,3)
    if tip: p.glow(circle(13,-24,4),GLINT,7,.7); p(circle(13,-24,3.4),LIFE,2,shadow=0)
def shards(p,l=44,n=3,w=15):
    for i in sorted(range(n),key=lambda i:-abs(i-(n-1)/2)):
        a=(i-(n-1)/2)*30; k=l*(1-.28*abs(i-(n-1)/2)); p.to(T((i-(n-1)/2)*7,4,a))(crystal(k,w,.1),EMER,5,eng=[[(0,0),(1,-k*.95)],[(-w*.4,-k*.6),(1,-k*.72),(w*.4,-k*.55)]],ewidth=1.1)
def portal(p,r=60,arms=5):
    """The way into the Dream: a turning disc of light in a thin ring."""
    p.glow(circle(0,0,r*.7),GLINT,r*.3,.5); p(circle(0,0,r),Mat('#02140c #06382a #0c6446 #1c9c68','cloth',.5,.1),r*.6,shadow=.3)
    for i in range(arms):
        b=i*360/arms; q=[polar(b+t*150,r*(.94-.82*t)) for t in np.linspace(0,1,9)]; p(taper(q,[1,r*.13,r*.09,2]),Mat('#06483a #18a07c #6cf0c4 #f0fff8','cloth',.4,.3,alpha=.95),4,shadow=.4,outline=.6)
    p(circle(0,0,r*.13),LIFE,5,shadow=0,outline=0); p.glow(circle(0,0,r*.2),'#90ffd8',r*.2,.6,False); p(band(r-2.5,r+2.5),MGOLD,2.4,eng=[[polar(a,r-2),polar(a+4,r+2)] for a in range(0,360,9)],ewidth=1)
def ysera(p,s=1):
    """Ysera's closed eye: she dreams."""
    p=p.to(T(s=s)); p(blob((-33,0),(-15,-17),(15,-17),(33,0),(15,17),(-15,17)),MGOLD,5); p(blob((-27,0),(-12,-12),(12,-12),(27,0),(12,12),(-12,12)),Mat('#02180e #08402a #167a4c #7ce8ac','leather',.7,.6),8,eng=[spline([(-21,-3),(0,-8),(21,-3)])],ewidth=1.4)
    k=spline([(-25,0),(-10,6),(10,6),(25,0)]); p(taper([(-25,0),(-10,6),(10,6),(25,0)],[1.4,4.6,4.6,1.4]),LIFE,1.6,shadow=.5); p.glow(taper([(-25,0),(-10,6),(10,6),(25,0)],[2,5,5,2]),GLINT,6,.6,False)
    for x,l in ((-14,7),(-5,9),(5,9),(14,7)): p(taper([(x,6),(x*1.15,6+l)],[2.8,1],smooth=False),LIFE,.8,shadow=0)
_stag=stag
def stag(p,s=1):
    p.glow(blob((-50*s,-150*s),(50*s,-150*s),(24*s,-40*s),(0,0),(-24*s,-40*s)),GLINT,20*s+4,.4); _stag(p,s); q=p.to(T(s=s))
    for x in (-1,1):   # runes of light on brow and neck
        vein(q,[(x*8,-70),(x*17,-58),(x*12,-34)],2.6)
def worldtree(p,s=1,seed=3):
    """Nordrassil as it stands in the Dream: before the way in, light running through trunk and roots."""
    p=p.to(T(s=s)); portal(p.to(T(0,-74)),64)
    for x,b in ((-60,16),(-34,27),(34,27),(60,16)): p(taper([(x*.12,-14),(x*.4,4),(x*.75,4+b*.35),(x,b)],[16,12,8,1]),TRUNK,5); vein(p,[(x*.2,-4),(x*.5,5),(x*.8,4+b*.45)],2)
    p(taper([(0,14),(5,-18),(-4,-46),(2,-82)],[36,24,20,26]),TRUNK,10,eng=[spline([(-9,10),(-3,-20),(-9,-46),(-6,-74)]),spline([(8,10),(10,-20),(3,-46),(9,-74)])])
    for x,y in ((-50,-98),(48,-100),(-24,-122),(26,-124)): p(taper([(0,-62),(x*.5,-78),(x,y)],[14,10,2]),TRUNK,5); vein(p,[(x*.12,-66),(x*.5,-80),(x*.86,y+8)],1.8)
    vein(p,[(1,10),(5,-16),(-3,-44),(1,-70)],4.4)
    for sx in (1,-1): crownleaf(p.to(T(sx*36,-88,sx*26)),30,28,15,seed+sx,25,15)
    crownleaf(p.to(T(0,-104)),44,36,22,seed+4,25,15); g=np.random.default_rng(seed)
    for i in range(20): x=g.uniform(-1,1); leaves([L3],14,8,2)(p.to(T(x*50,-104-g.uniform(.1,1)*34*math.sqrt(1-x*x),x*60)),g)
    for x,y in ((-46,-98),(-14,-126),(24,-118),(48,-96)): flower(p.to(T(x,y,x)),PETAL,MGOLD,7.5)
    for x,y,l in ((-52,-76,20),(-36,-70,12),(38,-70,14),(54,-76,22)): p(taper([(x,y),(x+1,y+l)],[1.4,1]),L2,.7,shadow=.3); p.glow(circle(x,y+l+3,4),GLINT,7,.7); p(gem(5.5,9).tf(T(x+1,y+l+4)),LIFE,2,shadow=0)
def p_re(cv):
    c=Pen(cv,T()); cv.glow(circle(0,-10,128),'#1c9e60',34,.35)
    around(c,lambda p,g:shards(p,60,3,17),(74,98,-74,-98),R+20)
    def side(q):
        q(taper([(0,-118),(66,-102),(110,-42),(108,36),(66,100),(22,140)],[30,34,30,28,24,4]),TRUNK,12,eng=[spline([(20,-112),(92,-52),(100,30),(58,98)]),spline([(34,-116),(108,-50),(114,26),(76,96)])],ewidth=2.4)
        for r in (((92,66),(124,96),(158,98)),((78,86),(102,124),(134,138)),((54,104),(66,140),(92,164)),((26,124),(24,156),(44,182))): q(taper(r,[20,13,2]),TRUNK,6); vein(q,[r[0],((r[0][0]+r[1][0])/2+2,(r[0][1]+r[1][1])/2+2),((r[1][0]+r[2][0])/2,(r[1][1]+r[2][1])/2)],2.6)
        vein(q,[(104,-38),(116,0),(106,42)],3.4); vein(q,[(98,40),(80,78),(56,106)],3)
    both(c,side); c(band(R,R+17),TRUNK,8)(band(R,R+7),MGOLD,3.4,shadow=.6,eng=[[polar(a,R+1.5),polar(a+2.4,R+5.6)] for a in range(0,360,5)],ewidth=1.1)
    for s in (1,-1): curl(c.to(T(s*112,64,s*104)).to(T(sx=s)),1.05); curl(c.to(T(s*118,8,s*78)).to(T(sx=-s)),.9); crownleaf(c.to(T(s*88,-68,s*52)),42,26,15,5+s,30,18)
    crownleaf(c.to(T(0,-98)),70,34,24,9,30,18); g=np.random.default_rng(6)
    for i in range(22): x=g.uniform(-1,1); leaves([L3],15,9,2)(c.to(T(x*108,-124+44*x*x-g.uniform(-14,10),x*62)),g)
    for x,y,k in ((-112,-58,12),(-72,-114,13),(70,-118,13),(110,-66,12)): flower(c.to(T(x,y,x)),PETAL,MGOLD,k)
    ysera(c.to(T(0,108)),1.0); stag(c.to(T(0,-88)),.86)
def c_re(p):
    both(p,lambda q:shards(q,54,3,15),70,2,44); both(p,lambda q:crownleaf(q,34,24,15,4,24,15),36,12); stag(p.to(T(0,24)),.56)
    for x in (-50,50): flower(p.to(T(x,-6)),PETAL,MGOLD,10)
def cap_re(p,side): worldtree(p.to(T(-78,60)),.98,7)
def w_re(s):
    s.halo('#128a50',26,.32); s.fog('#01080a #032216 #084c30 #2ca468',reach=40,dens=.85,turb=1.0,cell=66)
    s.grow(leaves([L1,L2],38,20,3),43,seed=2,n=6,bottom=.45,ring=lambda a:1.15-abs(a)/330); s.grow(lambda p,g:shards(p.to(T(0,-6)),44,3,14),172,seed=6,n=5,spin=5,jitter=0,size=(1,1)); s.grow(lambda p,g:curl(p.to(T(sx=g.choice([-1,1]))),.82),86,seed=8,n=7,top=.5,side=.8,spin=16,jitter=.2)
    s.rail(TRUNK,-6,16,3,7,bevel=10); s.strand(TRUNK,7,6,4.5,6); s.strand(LIFE,2,6,4.5,6,phase=math.pi,shadow=.3,outline=.5,vary=.5); s.rail(MGOLD,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(leaves([L3,L2],17,10,2),64.5,layer='front',seed=5,n=8,spin=50,side=.8); s.grow(lambda p,g:flower(p,PETAL,MGOLD,8.5),172,layer='front',seed=9,n=9,jitter=.2,size=(.9,1.1)); s.fog('#043c24 #1c9a58 #a8ffc8',reach=42,dens=.5,turb=1.2,cell=72,layer='mist',alpha=.36)
def cr_re(p):
    for a in (-42,42): p.to(T(0,4,a))(leaf(24,13),L2,3,eng=[[(0,-3),(0,-18)]])
    p.to(T(0,5))(crystal(31,13,.1),EMER,4,eng=[[(0,0),(1,-29)]])(poly((-9,3),(-6,-5),(6,-5),(9,3)),MGOLD,2.4)
TH['DRUID_RESTORATION']=(Theme('DRUID','RESTORATION','Restoration',C('#26a65c','#2a4c3c','#7cf4ac','#effff4'),TRUNK,TRUNK,MGOLD,Y,'#40d084',lambda t:4.8+1.4*math.sin(t*math.pi/11),cr_re,em_re,47),Wrap(w_re,cap_re,lambda s:None,TRUNK),p_re,c_re)
