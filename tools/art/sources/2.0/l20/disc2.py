"""Discipline, third version. Lore: Benediction, the healing form of the priest's staff, made from the Eye of Divinity and the Eye of Shadow;
Power Word: Shield (the ward shields of the frame) and the book of Power Words. Silver and white, purple only where the Eye of Shadow is."""
VIO=Mat('#1c0f3c #4c2f8c #8a68cc #e2d2ff','smooth',.2,.8); VIF=Mat('#24164a #5a3e9a #9a7cd4 #ece0ff','smooth',.25,.45)
PORC=Mat('#5a5a72 #bcbdd2 #f2f2fa #ffffff','smooth',.15,.6); SILK=Mat('#585872 #c2c2d8 #f6f6fc #ffffff','smooth',.2,.35); SILKB=Mat('#444460 #9c9cb8 #d6d6e8 #ffffff','smooth',.2,.3)
SIL=Mat('#1c1c2a #6c6f88 #bcbfd6 #ffffff','smooth',.3,1); PAGE=Mat('#6a6880 #cfcfe0 #fafaff #ffffff','smooth',.1,.2); AME=emit('#5a2ab0','#a468f0','#f0e0ff'); PRL=emit('#b9b4e2','#f3f0ff','#ffffff'); STI=Mat('#4a3a78 #8a72c0 #b8a4e4 #efe6ff','smooth',.2,.3)
def quill(p,l,w,m=None,b=0):
    """A smooth, slender feather that narrows to a soft point."""
    p(Shape([np.vstack([spline([(0,3),(-w*.3,-l*.16),(-w*.5+b*.35,-l*.45),(-w*.42+b*.75,-l*.75),(b*1.15,-l)]),spline([(b*1.15,-l),(w*.36+b*.8,-l*.78),(w*.48+b*.4,-l*.48),(w*.3,-l*.16),(0,3)])])]),m or SILK,4.5,eng=[spline([(0,-l*.12),(b*.4,-l*.5),(b*.95,-l*.86)])],ewidth=.9,shadow=.5)
def cwing(p,l=100,trim=True):
    """A calm raised wing in three clean rows along a curved arm. Opens to +x, root at the origin."""
    arm=spline([(0,10),(5,-12),(17,-34),(33,-50),(46,-55)],n=12)*(l/100); N=len(arm)
    for n,k,m,w,j0 in ((8,1,SILKB,.17,.05),(8,.7,VIF,.155,.04),(7,.42,SILK,.14,.02)):
        for i in range(n):
            f=i/(n-1); o=arm[int((j0+(1-j0)*f)*(N-1))]; quill(p.to(T(o[0],o[1],126-104*f**1.1)),l*k*(.56+.3*math.sin(math.pi*(.1+.62*f))),l*w,m,-l*.05*k)
    p(taper([tuple(v) for v in arm[::4]],[l*.12,l*.14,l*.12,l*.08,l*.04]),SILK,5); trim and p(taper([tuple(v) for v in arm[3:-3:4]],[1.6,3,1.6]),SIL,1.6,shadow=.4)
def star(p,r,m=None): p(Shape([[polar(a,r if i%2==0 else r*.24) for i,a in enumerate(range(0,360,45))]]) if False else Shape([[polar(a*45,(r,r*.2)[a%2]) for a in range(8)]]),m or SIL,2.4,shadow=.4)
def lorb(p,s=1,rays_=True):
    """The Eye of Divinity in the silver head of Benediction."""
    p=p.to(T(s=s)); p.glow(circle(0,0,24),'#d9ccff',16,.4)
    if rays_:
        for a,l in ((0,24),(90,13),(270,13),(-30,10),(30,10)): p.to(T(*polar(a,34),a))(taper([(0,3),(0,-l*.45),(0,-l)],[7,5.5,1]),SIL,2.6,shadow=.5)
    p(band(27,36),SIL,5); p(band(29.4,33.6),VIO,1.8,shadow=0,outline=.4); p(circle(0,0,22),Mat('#8078b0 #cdc6ea #f8f5ff #ffffff','smooth',.1,.9),19,shadow=.45,outline=.7); p.glow(circle(0,0,9),'#ffffff',11,.8,False); p(Shape([[polar(a*45,(15,3.4)[a%2]) for a in range(8)]]),Mat('#e8e2ff #ffffff #ffffff #ffffff','smooth',0,0),1,shadow=0,outline=.25)
def eyeshadow(p,s=1):
    """The Eye of Shadow, small and bound in silver."""
    p=p.to(T(s=s)); p(gem(26,34),SIL,5)(gem(15,21),AME,5,shadow=.3)
def shaft(p,y0,y1):
    """The white and silver shaft of Benediction with its lower point."""
    p(taper([(0,y0),(0,y1)],[8.5,7],smooth=False),PORC,4)
    for y in np.arange(y0+10,y1-4,17): p(blob((-6.4,y-2.6),(6.4,y-2.6),(6.4,y+2.6),(-6.4,y+2.6)),SIL,2,shadow=.4)
    p(taper([(0,y1-3),(0,y1+8),(0,y1+24)],[8,10,1]),SIL,4)
def tome(p,s=1):
    """The open prayer book, silver bound, with a purple ribbon."""
    p=p.to(T(s=s)); p(blob((0,13),(-34,7),(-61,9),(-62,-30),(-34,-35),(0,-25)).sym(),SIL,5)
    both(p,lambda q:q(Shape([np.vstack([spline([(0,7),(28,-1),(57,3)]),spline([(57,-34),(28,-40),(0,-28)])])]),PAGE,7,eng=[spline([(9,y+3),(28,y-3),(49,y)]) for y in (-24,-16,-8)],ewidth=1.3))
    p(taper([(0,-27),(0,6),(1,17),(0,23)],[4,5,6,6]),STI,2,shadow=.5)
def tail(p,l=60,w=26,lean=0):
    """One end of the priest's stole: white silk with a fold, a purple band and a silver hem."""
    X=lambda t,k:k*w*(.36+.2*t)+lean*t*t+1.6*math.sin(t*5)
    side=lambda k:[(X(t,k),t*l) for t in np.linspace(0,1,12)]
    p(Shape([np.array(side(-1)+[(X(1,0),l+5)]+side(1)[::-1])]),SILK,6,eng=[[(X(t,-.34),t*l) for t in np.linspace(.05,.7,9)],[(X(t,.3),t*l) for t in np.linspace(.05,.7,9)]],ewidth=.9)
    r=lambda t,h,m,b:p(Shape([np.array([(X(t,-1.02),t*l),(X(t,0),t*l+5*t),(X(t,1.02),t*l),(X(t,1.02),t*l+h),(X(t,0),t*l+h+5*t),(X(t,-1.02),t*l+h)])]),m,b,shadow=.3)
    r(.78,3.4,STI,1.2); r(.93,5,SIL,2)
def p_di(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,112),'#b8aee0',30,.32)
    both(c,lambda q:[quill(q.to(T(*polar(a,R+12),a-15)),l,23,m,-6) for a,l,m in ((138,44,SILKB),(125,53,SILK),(112,61,SILKB),(99,68,SILK),(86,74,SILKB),(73,78,SILK),(60,80,SILKB),(47,79,SILK),(34,74,SILKB))])
    both(c,lambda q:[quill(q.to(T(*polar(a,R+14),a-13)),l,20,VIF,-4) for a,l in ((131,28),(117,32),(103,36),(89,39),(75,41),(61,42),(47,41))])
    c(band(R,R+26),PORC,12)(band(R,R+5.5),SIL,3,shadow=.5)
    c(taper([polar(t,R+16+3.6*math.sin(math.radians(t*6))) for t in range(0,361,3)],[4.4,4.4],smooth=False),VIF,1.8,shadow=.35,outline=.5)
    for a in (45,90,135,225,270,315): c.to(T(*polar(a,R+16),a))(circle(0,0,7.5),SIL,3)(circle(0,0,4.8),AME,3,shadow=0)
    both(c,lambda q:[quill(q.to(T(8,112,a)),l,15,m) for a,l,m in ((128,44,VIF),(154,40,SILK))]); eyeshadow(c.to(T(0,112)),1.1); lorb(c.to(T(0,-127)),1.05)
def c_di(p): both(p,lambda q:cwing(q.to(T(24,22,16)),70)); tome(p.to(T(0,38)),.62); lorb(p.to(T(0,-4)),.9)
def cap_di(p,side):
    q=p.to(T(-62,0,0,.9)); both(q,lambda z:cwing(z.to(T(17,26,-15)),104)); shaft(q,30,122); both(q,lambda z:[quill(z.to(T(7,106,a)),l,13,m) for a,l,m in ((104,38,VIF),(134,40,SILK))]); q.glow(taper([(0,46),(0,0)],[60,24]),'#e6dcff',12,.4); tome(q.to(T(0,62)),.92); eyeshadow(q.to(T(0,106)),1.15); q.glow(gem(15,21).tf(T(0,106)),'#a050ff',9,.45,False); lorb(q.to(T(0,-4)),1.06)
def pleat(p,g):
    """One bubble of Power Word: Shield: a smooth white dome with violet glass inside."""
    p(blob((-13,4),(-12.5,-10),(-7.5,-20),(0,-23.5),(7.5,-20),(12.5,-10),(13,4),(0,7)),SILK,6,shadow=.45)(blob((-7.4,3),(-7,-9),(0,-16.5),(7,-9),(7.4,3),(0,5)),VIO,4,shadow=.2,outline=.6)
def trefoil(p,g):
    for a,l in ((-50,27),(50,27),(-25,34),(25,34),(0,40)): quill(p.to(T(0,2,a)),l,12,SILK if a in (0,50,-50) else VIF,0)
    p(circle(0,-1,7.5),SIL,3)(circle(0,-1,4.6),AME,2.6,shadow=0)
def w_di(s):
    s.halo('#d4ccf0',22,.2); s.grow(pleat,21.5,seed=4,n=4,spin=0,jitter=0,size=(1,1),bottom=1); s.grow(trefoil,129,seed=5,n=4,spin=0,jitter=0,size=(1,1),bottom=.85)
    s.rail(PORC,-6,13,0,8,bevel=9); s.rail(SIL,-6,-2.4,0,3,layer='front',bevel=2); s.strand(VIF,4,5,2.6,6,vary=.05,outline=.5,shadow=.3)
    s.grow(lambda p,g:p(circle(0,0,5.4),SIL,3)(circle(0,0,3.6),PRL,2.4,shadow=0),64.5,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#6c50a4 #b49ce0 #f4ecff',reach=30,dens=.38,turb=1.2,cell=70,layer='mist',alpha=.16)
def cr_di(p):
    for a in (-48,48): quill(p.to(T(0,3,a)),27,13,VIF,0)
    quill(p.to(T(0,3)),31,14,SILK,0); p(circle(0,0,7.5),SIL,3)(circle(0,0,4.6),AME,3,shadow=0)
def em_di(p): tome(p.to(T(0,-9)),.42); lorb(p.to(T(0,-34)),.42)
TH['PRIEST_DISCIPLINE']=(Theme('PRIEST','DISCIPLINE','Discipline',C('#7458b4','#9c9eb8','#d8c4fc','#fdfcff'),PORC,PORC,SIL,Y,'#9470d8',lambda t:4.2,cr_di,em_di,46),Wrap(w_di,cap_di,lambda s:None,PORC),p_di,c_di)
