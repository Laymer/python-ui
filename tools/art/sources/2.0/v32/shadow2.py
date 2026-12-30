"""Shadow, second version. Lore: C'Thun (one great eye, eye stalks, claw tentacles), Yogg-Saron (teeth in the flesh), Xal'atath, Blade of the Black Empire."""
OGF=Mat('#05010a #1c0d2c #442660 #a07cc8','leather',.75,.6); OGD=Mat('#020105 #0f0719 #281640 #6a4a90','leather',.8,.45); BEL=Mat('#1c0a1e #58305a #9c6c98 #e0bcdc','smooth',.4,.5)
SCL=Mat('#5a3a62 #b898b4 #ece0e4 #ffffff','smooth',.25,1); IRI=Mat('#2c0440 #8a1ca8 #e050e0 #ffd0ff','smooth',.2,.8); FNG=Mat('#2a2018 #86785e #cfc4a4 #fffbec','smooth',.35,.5)
def curve(l,sway,curl,n=34):
    """The middle line of a tentacle: sways one way, then the other, and curls at the tip."""
    t=np.linspace(0,1,n); h=np.radians(sway*np.sin(t*math.pi*1.35)+curl*t**3.2); d=l/(n-1); return np.c_[np.cumsum(np.sin(h)*d)-math.sin(h[0])*d,-np.cumsum(np.cos(h)*d)+d*math.cos(h[0])]
def tnt(p,l=80,w=20,sway=28,curl=210,m=None,suck=True,eye=False):
    c=curve(l,sway,curl if not eye else sway*-.6); n=len(c); W=lambda t:w*(1-t)**.85+(1.3 if not eye else w*.3); s=1 if curl>0 else -1
    N=np.gradient(c,axis=0); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]
    p(taper([(c[0][0],9)]+[tuple(v) for v in c],[w*1.12]+[W(t) for t in np.linspace(0,1,n)],smooth=False),m or OGF,w*.42,eng=[[tuple(c[i]-N[i]*W(i/n)*.5*s),tuple(c[i]-N[i]*W(i/n)*.08*s+(c[min(i+1,n-1)]-c[i])*.5)] for i in range(3,int(n*.7),3)],ewidth=.9,shadow=.75)
    if suck:   # pale belly on the inner side, with a few suckers near the root
        k=int(n*.88); p(taper([tuple(c[i]+N[i]*W(i/n)*.29*s) for i in range(1,k)],[max(W(i/n)*.3,.7) for i in range(1,k)],smooth=False),BEL,1.6,shadow=.2,outline=.35)
        for i in range(3,int(n*.62),3): p(circle(*(c[i]+N[i]*W(i/n)*.29*s),max(W(i/n)*.125,.9)),OGD,1,shadow=0,outline=.3)
    if eye: e=c[-1]; a=math.degrees(math.atan2(*(c[-1]-c[-3])*np.array([1,-1]))); orb2(p.to(T(e[0],e[1],a*.35,w/26)))
def slit(p,r,h): p(blob((0,-h),(-r,0),(0,h),(r,0)),DARK,1,shadow=0,outline=.3)
def orb2(p):
    """A small eye with a heavy upper lid."""
    p(circle(0,0,15),OGF,7)(circle(0,1,10.5),SCL,7,shadow=.2)(circle(0,2,6.6),IRI,3.6,shadow=0,outline=.4); slit(p.to(T(0,2)),1.7,5.8); p.glow(circle(0,2,6),'#e850e8',5,.35,False); p(blob((-13,0),(-9,-10),(0,-14),(9,-10),(13,0),(6,-4),(-6,-4)),OGF,4,shadow=.5); p(circle(-3,-1,1.3),WHITE if 'WHITE' in globals() else SCL,.6,shadow=0,outline=0)
def cthun(p,s=1,teeth=True):
    """The great eye, sunk in a ring of teeth and folded flesh. About 120 px wide."""
    p=p.to(T(s=s)); g=np.random.default_rng(11); p.glow(circle(0,0,54),'#8a20b0',20,.4)
    ring=lambda r,j,n=22:blob(*[polar(a,r+g.uniform(-j,j)) for a in np.linspace(0,360,n,endpoint=False)])
    p(ring(59,4),OGD,14,eng=[spline([polar(a,45),polar(a+7,52),polar(a+3,59)]) for a in range(0,360,18)],ewidth=1.4)(ring(49,2),OGF,11,eng=[spline([polar(a,40),polar(a-5,45),polar(a-2,49)]) for a in range(9,360,18)],ewidth=1.1)(circle(0,0,39.5),DARK,5,shadow=0)
    p(circle(0,0,33.5),SCL,24,shadow=.4)
    for a in (-102,-78,-60,60,82,104,128,-126,150,-152,172):   # veins from the rim
        q=p.to(T(0,0,a)); b=g.uniform(-4,4); q(taper([(0,-33),(b,-28),(-b*.6,-23.5)],[1.7,1.1,.4]),IRI,.6,shadow=0,outline=0)
    p(circle(0,1,20.5),Mat('#14021e #4a0c66 #8c2ab0 #e080f0','smooth',.2,.6),5,shadow=.3,eng=[[polar(a,9),polar(a+2,18.5)] for a in range(0,360,15)],ewidth=1)(circle(0,1,12.5),IRI,6,shadow=0,outline=.3,eng=[[polar(a,5),polar(a,11)] for a in range(7,360,30)],ewidth=.8); p.glow(circle(0,1,13),'#ff60f0',9,.45,False); slit(p.to(T(0,1)),4.4,17.5)
    p(blob((-11,-11),(-14,-8),(-11,-5),(-8,-8)),Mat('#fff #fff #fff #fff'.replace('#fff','#ffffff'),'smooth',0,0),1,shadow=0,outline=0)
    if teeth:
        for i,a in enumerate(range(0,360,20)):
            if 285<=a or a<=75: continue
            l=(17,12.5,15)[i%3]*g.uniform(.92,1.08); b=g.uniform(-2.5,2.5); p.to(T(*polar(a,44),a+180+g.uniform(-7,7)))(taper([(0,4),(b*.5,-l*.45),(b,-l)],[8.4,6,.7]),FNG,3.4,shadow=.8,eng=[[(-1,1),(-.6+b*.4,-l*.5)]],ewidth=.7)
    lid=lambda y,k:Shape([np.vstack([spline([(-43,-1),(-34,-25),(0,-44),(34,-25),(43,-1)]),spline([(43,-1),(23,y),(0,y+k),(-23,y),(-43,-1)])])])
    p(lid(-16,3),OGF,7,shadow=.9,eng=[spline([(-37,-12),(-19,-25),(0,-26),(19,-25),(37,-12)]),spline([(-31,-22),(-15,-33),(0,-35),(15,-33),(31,-22)])],ewidth=1.2)
def hang(p,s=1): xal(p.to(T(0,0,180,s)),1)
def p_sh(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,118),'#6c1c90',32,.36)
    for a,l,w,sw,cu,m in ((30,60,18,-14,-120,OGD),(58,66,19,16,130,OGD),(86,66,19,-16,-130,OGD),(114,64,18,16,120,OGD),(142,54,17,-14,-120,OGD),(42,78,24,20,165,OGF),(71,84,25,-20,-170,OGF),(100,82,25,20,170,OGF),(128,70,22,-18,-160,OGF),(155,54,19,16,150,OGF)): both(c,lambda q:tnt(q.to(T(*polar(a,R+18),a)),l,w,sw,cu,m))
    base(cv,OGF,OGD,29); around(c,lambda p,g:p(taper([(-5,-10),(4,-2),(-3,10)],[1,3.6,1]),OGD,1.8,shadow=.5),range(4,360,9),R+18)
    for a,k in ((46,.62),(74,.5),(104,.66),(133,.52)): both(c,lambda q:orb2(q.to(T(*polar(a,R+17),0,k))))
    hang(c.to(T(0,112)),.52); q=c.to(T(0,109)); orb2(q.to(T(0,0,0,1.05))); cthun(c.to(T(0,-141)),.8)
def c_sh(p):
    both(p,lambda q:[tnt(q.to(T(16+i*8,8+i*9,24+i*27)),l,17,b*18,b*160,m) for i,(l,b,m) in enumerate(((82,1,OGF),(84,-1,OGD),(78,1,OGF)))]); hang(p.to(T(0,30)),.36); cthun(p.to(T(0,6)),.6)
def cap_sh(p,side):
    q=p.to(T(-62,-6,0,.86))
    for x,y,a,l,w,sw,cu,m in ((-20,-24,-34,122,22,-18,-150,OGD),(24,-24,30,118,22,20,150,OGD),(-34,14,-104,104,21,18,-160,OGD),(34,16,106,96,20,-18,160,OGD),(-32,-8,-70,122,27,22,-180,OGF),(32,-8,68,112,26,-22,180,OGF),(-6,-38,-6,122,25,-22,-180,OGF),(-28,30,-138,112,25,-20,-170,OGF),(28,30,136,108,25,20,170,OGF)): tnt(q.to(T(x,y,a)),l,w,sw,cu,m)
    tnt(q.to(T(22,-36,26)),92,16,-20,1,OGF,False,True); tnt(q.to(T(-34,-34,-50)),88,15,18,1,OGF,False,True)
    hang(q.to(T(0,56)),.62); cthun(q,1.0)
def writhe2(p,g):
    b=int(g.choice([-1,1])); tnt(p.to(T(0,2,g.uniform(-16,16))),g.uniform(50,78),g.uniform(13,18),b*g.uniform(14,28),b*g.uniform(120,200),OGF if g.random()<.62 else OGD)
def w_sh(s):
    s.halo('#5c1880',26,.3); s.fog('#020103 #08040f #1a0c2c #40245e',reach=40,dens=.95,turb=1.2,cell=58)
    s.grow(writhe2,34.5,seed=14,n=4,spin=10,bottom=.8); s.rail(OGF,-6,16,3.4,9,bevel=10); s.strand(OGD,8,7,5,5,vary=.35); s.strand(OGF,5,5,5,6,phase=2,vary=.35); s.rail(OGD,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(lambda p,g:orb2(p.to(T(0,0,0,g.uniform(.52,.8)))),103.4,layer='front',seed=9,n=5,spin=0,jitter=.3,size=(1,1)); s.fog('#1c0630 #6c2890 #d088e8',reach=36,dens=.42,turb=1.4,cell=60,layer='mist',alpha=.28)
def cr_sh(p):
    for b in (-1,1): tnt(p.to(T(0,5,b*46)),32,11,b*22,b*200,OGF,False)
    tnt(p.to(T(0,3,0)),34,11,-20,-200,OGD,False); orb2(p.to(T(0,-1,0,.68)))
def em_sh(p): q=p.to(T(0,-26,0,.4)); hang(q.to(T(0,52)),.4); cthun(q,1)
TH['PRIEST_SHADOW']=(Theme('PRIEST','SHADOW','Shadow',C('#5a2a7c','#443460','#e884f0','#fceeff'),OGF,OGF,OGD,Y,'#9c38c4',lambda t:4.6+1.2*math.sin(t*math.pi/13),cr_sh,em_sh,46),Wrap(w_sh,cap_sh,lambda s:None,OGF),p_sh,c_sh)
