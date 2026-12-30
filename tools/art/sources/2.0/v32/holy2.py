"""Holy, second version. Lore: the Lightwell (white and gold, overflowing with healing light), T'uure, Beacon of the Naaru (the crystal), Holy Nova (the sunburst)."""
WMAR=Mat('#6a604c #cabf9e #fbf6e6 #ffffff','smooth',.2,.6); GLD=Mat('#4a2a06 #b47c1c #f0c24e #fff6cc','smooth',.25,1); GLDD=Mat('#341c04 #84560f #c8922c #ffe49a','smooth',.25,.9)
LIT=emit('#e8a42c','#ffe28a','#fffdf0'); LITW=emit('#f0c050','#fff0b8','#ffffff'); NAA=Mat('#c07c18 #ffd468 #fff6cc #ffffff','crystal',.35,1)
def ray(p,l,w,m,y0=4):
    """One beam of the sunburst: full at the root, drawn out softly to a fine tip."""
    p(Shape([np.vstack([spline([(-w*.34,y0),(-w*.5,-l*.2),(-w*.3,-l*.55),(0,-l)]),spline([(0,-l),(w*.3,-l*.55),(w*.5,-l*.2),(w*.34,y0)])])]),m,5,shadow=.5)
def nova(p,r=30,l=66,a0=-180,a1=180,n=24,w=17):
    """Holy Nova: gold beams, white beams between them, short sparks in front."""
    st=(a1-a0)/n
    for k in range(n):
        a=a0+(k+.5)*st
        if k%2: ray(p.to(T(*polar(a,r),a)),l*.74,w,WMAR)
    for k in range(n):
        a=a0+(k+.5)*st
        if not k%2: ray(p.to(T(*polar(a,r),a)),l*(1.08 if k%4==0 else .9),w,GLD)
def naaru(p,s=1,halo=True):
    """The crystal of T'uure before a bright sun; two small shards float on each side."""
    p=p.to(T(s=s)); p.glow(circle(0,0,34),'#ffd870',20,.6)
    if halo: p(circle(0,0,36),GLD,5)(circle(0,0,31),LITW,9,shadow=.1,outline=.4); p.glow(circle(0,0,20),'#fffdf0',14,.95,False)
    for x,y,k in ((-19,-3,1),(19,-3,1),(-13,17,.7),(13,17,.7)): p.to(T(x,y,0,k))(poly((0,-13),(-4.6,-2),(0,11),(4.6,-2)),NAA,2.6,shadow=.35,outline=.7)
    C=Mat('#d89a34 #ffe9a4 #fffbe8 #ffffff','smooth',.15,1); p(poly((0,-50),(-12.5,-7),(0,38),(12.5,-7)),GLDD,3,shadow=.6)(poly((0,-45),(-10,-7),(0,33)),C,3,shadow=0,outline=.4)(poly((0,-45),(10,-7),(0,33)),NAA,3,shadow=0,outline=.4); p.glow(poly((0,-28),(-5,-6),(0,20),(5,-6)),'#ffffff',8,.65,False)
def well(p,s=1):
    """The Lightwell. Rim at the origin, foot at +62."""
    p=p.to(T(s=s)); p.glow(blob((-44,-4),(0,-16),(44,-4),(0,14)),'#ffd468',18,.55)
    p(blob((-27,64),(-21,54),(21,54),(27,64),(20,69),(-20,69)),GLD,5); p(Shape([np.vstack([spline([(-9,28),(-7,40),(-17,58)]),spline([(17,58),(7,40),(9,28)])])]),WMAR,7,eng=[spline([(-3,32),(-2,42),(-6,55)]),spline([(3,32),(2,42),(6,55)])],ewidth=1); p(blob((-10,38),(0,34.5),(10,38),(0,42)),GLD,3)
    p(Shape([np.vstack([spline([(-49,-2),(-44,14),(-26,28),(0,33)]),spline([(0,33),(26,28),(44,14),(49,-2)])])]),WMAR,13,eng=[spline([(x,6),(x*.86,17),(x*.45,28)]) for x in (-34,-17,17,34)],ewidth=1.2)
    p(blob((-51,-1),(-30,-9.5),(0,-12),(30,-9.5),(51,-1),(30,7.5),(0,10),(-30,7.5)),GLD,5)(blob((-43,-1.4),(-26,-7),(0,-9),(26,-7),(43,-1.4),(26,4.4),(0,6.2),(-26,4.4)),LITW,4,shadow=0,outline=.6)
    q=p.to(T(0,14)); q(gem(17,20),GLD,3)(gem(10,12.5),LITW,2.4,shadow=0); both(p,lambda z:(z(taper([(10,14),(20,19),(30,12),(37,3)],[1.6,3,2.6,1]),GLD,1.6,shadow=.3),z(taper([(20,18),(25,22),(29,19)],[2,2.4,.8]),GLD,1.4,shadow=.3)))
def rise(p,s=1):
    """Healing light rising out of the well: two ribbons that open like a lily, and a few motes."""
    p=p.to(T(s=s)); p.glow(blob((-22,0),(-30,-34),(0,-50),(30,-34),(22,0),(0,5)),'#ffdf88',17,.6)
    both(p,lambda q:(q(taper([(8,2),(27,-11),(38,-29),(39,-46),(30,-54),(24,-47)],[7,8,6.4,4.4,2.6,.8]),LIT,3.4,shadow=.25,outline=.55),q(taper([(24,1),(41,-6),(53,-19),(54,-31),(47,-34)],[5,5.4,4,2.4,.7]),LITW,2.6,shadow=.25,outline=.55)))
    for x,y,k in ((-60,-40,2.6),(60,-40,2.6),(-47,-60,2),(47,-60,2)): p(circle(x,y,k),LITW,1.6,shadow=.15,outline=.4)
def p_ho(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,120),'#e0a030',30,.35); nova(c,R+12,56,n=36,w=19)
    c(band(R,R+27),WMAR,12)(band(R,R+6.5),GLD,3.4,shadow=.5)(band(R+23,R+28),GLD,3,shadow=.4)
    c(taper([polar(t,R+15+3.4*math.sin(math.radians(t*8))) for t in range(0,361,3)],[4.2,4.2],smooth=False),LIT,1.8,shadow=.3,outline=.5)
    for a in (50,90,130,230,270,310): q=c.to(T(*polar(a,R+16),a)); q(gem(14,19),GLD,3)(gem(7.6,11),LITW,2,shadow=0)
    well(c.to(T(0,121)),.8); nova(c.to(T(0,-134)),30,40,-100,100,14,15); naaru(c.to(T(0,-134)),1.0)
def c_ho(p): q=p.to(T(0,-2)); nova(q,28,48,-112,112,18,14); rise(p.to(T(0,42)),.66); well(p.to(T(0,42)),.6); naaru(q,.84)
def cap_ho(p,side):
    q=p.to(T(-62,-6,0,.94)); nova(q.to(T(0,-14)),31,72,-122,122,22,18); rise(q.to(T(0,60)),1.05); well(q.to(T(0,60)),.98); naaru(q.to(T(0,-16)),1.0)
def dawn(p,g):
    """A small rising sun on the rail."""
    for a,l,m in ((-66,20,WMAR),(66,20,WMAR),(-44,26,GLD),(44,26,GLD),(-22,29,WMAR),(22,29,WMAR),(0,37,GLD)): ray(p.to(T(0,2,a)),l,9.5,m)
    p(circle(0,0,8.5),GLD,3.4)(circle(0,0,5.4),LITW,3,shadow=0)
def ripple(p,g): p(blob((-15,5),(-13,-6),(-6,-14),(0,-16),(6,-14),(13,-6),(15,5),(0,8)),GLD,5,shadow=.45)(blob((-9.4,4),(-8,-4),(0,-10),(8,-4),(9.4,4),(0,6)),LIT,3,shadow=0,outline=.5)
def w_ho(s):
    s.halo('#e0a838',26,.3); s.grow(ripple,21.5,seed=4,n=4,spin=0,jitter=0,size=(1,1),bottom=1); s.grow(dawn,86,seed=5,n=5,spin=0,jitter=0,size=(1,1),bottom=.9)
    s.rail(WMAR,-6,14,0,8,bevel=10); s.rail(GLD,-6,-1.6,0,3,layer='front',bevel=2.4); s.strand(LIT,3.4,5.5,3,6,vary=.05,outline=.6,shadow=.3)
    s.grow(lambda p,g:p(gem(11,14),GLD,3)(gem(6,8),LITW,2,shadow=0),43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#b88a34 #f4d488 #fffbe8',reach=30,dens=.32,turb=1.2,cell=70,layer='mist',alpha=.2)
def cr_ho(p):
    for a,l,m in ((-60,22,WMAR),(60,22,WMAR),(-30,27,GLD),(30,27,GLD),(0,32,WMAR)): ray(p.to(T(0,2,a)),l,10,m)
    p(circle(0,0,8),GLD,3.2)(circle(0,0,5),LITW,3,shadow=0)
def em_ho(p): q=p.to(T(0,-30,0,.36)); nova(q,28,34,-120,120,14,17); well(p.to(T(0,-13)),.3); naaru(q)
TH['PRIEST_HOLY']=(Theme('PRIEST','HOLY','Holy',C('#c08c2c','#b4a47c','#ffe08c','#fffdf2'),WMAR,WMAR,GLD,Y,'#e8b040',lambda t:4.2,cr_ho,em_ho,47),Wrap(w_ho,cap_ho,lambda s:None,WMAR),p_ho,c_ho)
