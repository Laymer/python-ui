# Holy, third round: the great silver hammer in a halo of dawn light, rose silk around the shaft, the open libram beneath.
SVH=Mat('#23262f #7d879b #d2dae6 #ffffff','brushed',.35,1); SVD=Mat('#14161e #4c5468 #98a2b8 #f0f4ff','brushed',.4,1); RSK=Mat('#3c0a1c #8c2c4a #cc6c84 #ffd4dc','cloth',.4,.5); DAWN=emit('#e89058','#ffd8a0','#fffaf0')
def halo2(p,r,a0=-180,a1=180,n=36,L=(44,18,28,18)):
    """A thin golden halo; fine rays of light around it, long and short in turn."""
    p.glow(circle(0,0,r),'#ffd890',26,.55)
    for i in range(n+1):
        a=a0+(a1-a0)*i/n
        if i==n and a1-a0==360: break
        l=L[i%4]; ray(p.to(T(*polar(a,r+3),a)),l,(9,5,7,5)[i%4],(GLD,AUW,IVP,AUW)[i%4])
    if a1-a0==360: p(band(r-6,r+4),GLD,4)
def maul3(p,s=1,sh=170):
    """The Silver Hand: massive tapered silver head, narrow gold collar, one gem of dawn light."""
    p=p.to(T(s=s))
    if sh:
        p(taper([(0,24),(0,sh)],[13,11],smooth=False),IVP,6)
        for i in range(int((sh-60)//21)):
            y=50+i*21; p(poly((-8,y+11),(-7.4,y+2),(8,y-9),(7.4,y)),RSK,3.4,shadow=.5)
        for y in (38,sh-4): p(blob((-10,y-5),(10,y-5),(11,y+4),(-11,y+4)),GLD,4)
        p(lens(36,20,sh+34),GLD,5)(lens(20,8,sh+27),RSK,2.4,shadow=.2)
    def side(q):
        q(poly((10,-27),(38,-33),(66,-43),(74,-37),(77,0),(74,37),(66,43),(38,33),(10,27)),SVH,13,eng=[spline([(24,-19),(42,-22),(60,-30)]),spline([(24,19),(42,22),(60,30)])],ewidth=1.5)
        q(poly((66,-43),(72,-46),(82,-36),(85,0),(82,36),(72,46),(66,43),(69,0)),SVD,7,shadow=.4)
        q(taper([(20,10),(34,12),(48,4),(46,-9),(34,-10),(33,-1),(39,0)],[2,3.6,4,3.4,2.8,2.2,1.4]),GLD,2.4,shadow=.4)
        q(taper([(33,-10),(44,-16),(58,-17)],[3,2.6,1]),GLD,2,shadow=.3); q(taper([(44,9),(52,15),(62,15)],[3,2.6,1]),GLD,2,shadow=.3)
    both(p,side); p(poly((-13,-34),(0,-41),(13,-34),(16,0),(13,34),(0,41),(-13,34),(-16,0)),GLD,8)
    both(p,lambda q:q(taper([(4,-36),(15,-44),(20,-56),(13,-63)],[7,6,4,1]),GLD,3)); p(lens(38,14,-34),GLD,4)
    p(gem(23,36),GLDD,3,shadow=.4)(gem(17,28),DAWN,6,shadow=.1); p.glow(gem(12,20),'#fff0c8',9,.7,False)
def ribbon(p,l=70,w=20,b=10):
    """A long silk ribbon with a swallow tail."""
    p(Shape([np.vstack([spline([(-w*.4,0),(-w*.5+b*.6,l*.35),(-w*.5-b*.2,l*.7),(-w*.55+b*.5,l)]),[(b*.5,l*.86),(w*.5+b*.5,l*1.0)],spline([(w*.5+b*.5,l*1.0),(w*.5-b*.2,l*.68),(w*.45+b*.6,l*.33),(w*.4,0)])])]),RSK,5,eng=[spline([(0,4),(b*.6,l*.35),(-b*.2,l*.68)])],ewidth=1.2,shadow=.6)
def vine(p,s=1,m=None):
    """Gold filigree: a double curl with leaves."""
    p=p.to(T(s=s))
    both(p,lambda q:(q(taper([(0,0),(12,-9),(25,-8),(29,2),(21,8),(16,2)],[4.4,4,3.6,3,2.4,1.4]),m or GLD,2.6,shadow=.5),lleaf(q.to(T(13,-8,38)),17,9,m or GLD)))
def p_ph(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#ffcc88',30,.5); halo2(c,R+28,-140,140,40,(50,20,32,20)); both(c,lambda q:ribbon(q.to(T(40,104,-26)),62,22,9))
    c(band(R,R+32),IVP,13)(band(R,R+6),GLD,3.4,shadow=.5)(band(R+27,R+33),GLD,3.6,shadow=.4)
    for i in range(10): a=36*i+18; vine(c.to(T(*polar(a,R+18),a)),.62)
    for i in range(10):
        a=36*i
        if i not in (0,5): q=c.to(T(*polar(a,R+16.5),a)); q(circle(0,0,7),GLD,3)(circle(0,0,4.4),RSK,2.6,shadow=0)
    obook(c.to(T(0,136)),1.02); maul3(c.to(T(0,-136)),.84,0)
def c_ph(p): halo2(p.to(T(0,-8)),42,-180,180,28,(22,10,15,10)); maul3(p.to(T(0,-10)),.62,62)
def cap_ph(p,side):
    q=p.to(T(-62,10,0,.91)); halo2(q.to(T(0,-58)),64,-180,180,36,(34,14,24,14)); both(q,lambda z:ribbon(z.to(T(30,82,-15)),66,23,10)); maul3(q.to(T(0,-58)),.98,158); obook(q.to(T(0,70)),.9)
def ros3(p,g):
    for a in (-62,62,-32,32,0): lleaf(p.to(T(0,3,a)),{0:36,32:31,62:28}[abs(a)],13,GLD if a in (0,62,-62) else IVP)
    p(circle(0,1,9),GLD,4)(circle(0,1,5.6),RSK,3,shadow=0)
def w_ph(s):
    s.halo('#ffcc88',26,.36); s.grow(lambda p,g:vine(p.to(T(0,-1)),.82),43,seed=3,n=4,spin=0,jitter=0,size=(1,1),bottom=.9); s.grow(ros3,129,seed=5,n=5,spin=0,jitter=0,size=(1,1),bottom=.95)
    s.rail(IVP,-7,16,0,8,bevel=10); s.rail(GLD,-7,-3,0,3,layer='front',bevel=2.4); s.strand(GLD,4.6,5,2.8,6,vary=.05,outline=.6,shadow=.4); s.strand(RSK,4.6,5,2.4,6,vary=.05,outline=.6,shadow=.4)
    s.grow(lambda p,g:p(circle(0,0,5.4),GLD,3)(circle(0,0,3.4),PRL,2,shadow=0),43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#a87850 #ffd8a8 #fffaf0',reach=28,dens=.3,turb=1.2,cell=70,layer='mist',alpha=.2)
def cr_ph(p): ros3(p.to(T(0,2,0,.95)),None)
def em_ph(p): halo2(p.to(T(0,-30)),27,-180,180,24,(13,7,10,7)); maul3(p.to(T(0,-30)),.38,54)
