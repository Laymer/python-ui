# Second round: no hands, no stiff blades. Light, wings, stained glass and carved metal. Runs inside paladin20.py.
AUR=Mat('#8a4a0c #dc9420 #ffcc58 #fff2c0','smooth',.25,.7); AUL=Mat('#c07a1c #f6c448 #ffe898 #ffffff','smooth',.2,.7); AUW=Mat('#d8a040 #ffe49c #fff8dc #ffffff','smooth',.15,.6)
GP=emit('#5c0828','#c42c5c','#ff9cb8'); GA=emit('#8c3c04','#e08c1c','#ffe08c'); GB=emit('#0c1c5c','#2c5cc0','#a0ccff'); GV=emit('#2c0c54','#7038b0','#d0a4f8'); SUN=emit('#f0a028','#ffe48c','#ffffff'); AZ=emit('#2468d0','#8cd0ff','#ffffff')
G1=Mat('#5c0a2a #b83460 #ec7c9c #ffe0e8','crystal',.5,.8); G2=Mat('#8a4a0c #dc962c #ffd470 #fff8d8','crystal',.5,.8); G3=Mat('#142a70 #3c6cc8 #88b4f4 #e8f4ff','crystal',.5,.8)
LEAD=Mat('#241404 #6c4814 #b48634 #ffe8a8','hammer',.4,1)
def lens(l,w,y=0): return Shape([np.vstack([spline([(0,y),(-w*.5,y-l*.55),(-w*.34,y-l*.88),(0,y-l)]),spline([(0,y-l),(w*.34,y-l*.88),(w*.5,y-l*.55),(0,y)])])])
def beam(p,l,w,m=None): p(Shape([np.array([(-w*.5,6),(-w*.34,-l*.4),(0,-l),(w*.34,-l*.4),(w*.5,6)])]),m or GLD,5,shadow=.5)
def burst(p,r,l,n=24,w=11,m=(None,None),a0=0):
    for i in range(n): a=a0+i*360/n; beam(p.to(T(*polar(a,r),a)),l*(1 if i%2==0 else .62),w*(1 if i%2==0 else .8),m[i%2])
def sun(p,r,g=None,col='#ffd060',n=16):
    """A golden sun with a glowing heart."""
    burst(p,r*.62,r*.62,n,r*.3,(GLD,AUL)); p(circle(0,0,r*.7),GLD,r*.14)(circle(0,0,r*.52),LEAD,r*.08,shadow=.3)(circle(0,0,r*.45),g or SUN,r*.3,shadow=.1,outline=.6); p.glow(circle(0,0,r*.34),col,r*.4,.6,False)
def rwin(p,r,n=12,glow=True):
    """The rose window of a cathedral: glass petals in golden tracery."""
    glow and p.glow(circle(0,0,r),'#ff9ab4',20,.5); p(circle(0,0,r),GLD,8)(circle(0,0,r-6),LEAD,4,shadow=.4)
    for i in range(n):
        a=i*360/n; q=p.to(T(*polar(a,r*.3),a)); q(lens(r*.62,r*.34),GLD,2.4,shadow=.4)(lens(r*.53,r*.27,-r*.04),(G1,G2)[i%2],2,shadow=.1,outline=1)
        z=p.to(T(*polar(a+180/n,r*.8))); z(circle(0,0,r*.105),GLD,1.6,shadow=.3)(circle(0,0,r*.07),G3,1.6,shadow=.1,outline=.8)
    p(band(r*.27,r*.35),GLD,3); p(circle(0,0,r*.27),SUN,6,shadow=.2)
def scroll(p,s=1,m=None):
    p=p.to(T(s=s)); p(taper([(0,0),(16,-4),(30,-16),(30,-32),(18,-38),(10,-30),(15,-23)],[8,8.4,7.4,6,4.6,3.2,2]),m or GLD,4); p(taper([(14,-4),(28,0),(40,-6)],[6,4.6,1]),m or GLD,3)
def maul2(p,s=1,sh=150):
    """The Silver Hand, richer: flared silver heads, a golden sun in the middle, light in the engraving."""
    p=p.to(T(s=s))
    if sh:
        p(taper([(0,20),(0,sh)],[13,11],smooth=False),RSM,5,eng=[[(-6,y),(6,y+7)] for y in range(48,sh-12,10)],ewidth=1.4)
        for y in (42,sh*.6,sh-6): p(blob((-10,y-5),(10,y-5),(10,y+5),(-10,y+5)),GLD,4)
        p(lens(34,22,sh+30),GLD,4)(circle(0,sh+8,5),GP,3,shadow=0)
    f=poly((8,-24),(34,-25),(42,-34),(68,-36),(74,-30),(76,0),(74,30),(68,36),(42,34),(34,25),(8,24))
    def side(q):
        q(f,SLR,12,eng=[[(27,-15),(36,-16)],[(27,15),(36,16)],[(66,-28),(66,28)]],ewidth=1.6); q(poly((40,-37),(49,-39),(50,0),(49,39),(40,37),(38,0)),GLD,5)(poly((60,-38),(65,-38),(66,0),(65,38),(60,38),(61,0)),GLD,3,shadow=.4)
        q(gem(12,24).tf(T(55.5,0)),GP,3,shadow=.3); q(circle(31,0,3.4),GLD,2,shadow=.3); scroll(q.to(T(8,-27,-12)),.62)
    both(p,side); p(blob((-22,-31),(0,-42),(22,-31),(25,0),(22,31),(0,42),(-22,31),(-25,0)),GLD,8); p(lens(38,17,-34),GLD,4)(lens(22,8,-40),GP,2,shadow=0); sun(p,29,None,'#ffd060',16)
def obook(p,s=1):
    """The Libram of Ancient Kings, open, with light rising from the pages."""
    p=p.to(T(s=s)); p.glow(blob((-24,-10),(0,-34),(24,-10)),'#ffe090',16,.6)
    for a,l in ((-34,40),(-17,52),(0,60),(17,52),(34,40)): p.to(T(0,-2,a))(beam_(l,8),SUN,2,shadow=0,outline=0,fade=None) if False else p.to(T(0,-4,a)).glow(taper([(0,0),(0,-l)],[8,1],smooth=False),'#ffe8a0',4,.5)
    both(p,lambda q:(q(Shape([np.vstack([spline([(0,20),(20,14),(48,18)]),spline([(48,18),(50,-16),(47,-20)]),spline([(47,-20),(20,-24),(0,-14)])])]),RSM,5),q(Shape([np.vstack([spline([(0,14),(20,7),(44,12)]),spline([(44,12),(43,-19)]),spline([(43,-19),(20,-25),(0,-15)])])]),PAGE,5,eng=[spline([(6,y+1),(20,y-4),(38,y)]) for y in (-12,-6,0,6)],ewidth=1.1,shadow=.3),q(poly((38,18),(50,20),(51,8)),GLD,2.4),q(poly((37,-21),(49,-22),(50,-10)),GLD,2.4)))
    p(taper([(0,-18),(0,20)],[4,5],smooth=False),GLD,2.4); p(gem(13,18).tf(T(0,22)),GLD,3)(gem(7,11).tf(T(0,22)),GP,2,shadow=0)
def p_ph(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#ff9c9c',30,.42); burst(c,R+30,34,36,13,(GLD,IVP),5)
    c(band(R,R+38),GLD,10)(band(R+5,R+33),LEAD,3,shadow=.4)(band(R,R+5),GLD,2.6,shadow=.4); n=20
    for i in range(n):
        a=(i+.5)*360/n; w=lambda r:math.radians(360/n*.5)*r-2.2; z=c.to(T(*polar(a,R+18.5),a)); z(Shape([np.vstack([[(-w(R+8),11)],spline([(-w(R+20),0),(-w(R+24)*.72,-7),(0,-14)]),spline([(0,-14),(w(R+24)*.72,-7),(w(R+20),0)]),[(w(R+8),11)]])]),(G1,G2)[i%2],2.4,shadow=.2,outline=1); c.to(T(*polar(a+180/n,R+31.5)))(circle(0,0,3),G3,1.4,shadow=.2,outline=.8)
    obook(c.to(T(0,137)),.98); maul2(c.to(T(0,-137)),.86,0)
def c_ph(p): burst(p.to(T(0,14)),30,19,20,9,(GLD,IVP)); rwin(p.to(T(0,14)),35); maul2(p.to(T(0,-30)),.62,0)
def cap_ph(p,side):
    q=p.to(T(-62,0,0,.96)); burst(q.to(T(0,14)),54,30,28,12,(GLD,IVP)); maul2(q.to(T(0,-78)),.98,0); q(taper([(0,-34),(0,142)],[12,10],smooth=False),RSM,5); rwin(q.to(T(0,14)),62); obook(q.to(T(0,96)),.86); q(lens(30,20,152),GLD,4)(circle(0,134,4.6),GP,3,shadow=0)
def ros2(p,g):
    for a in (-60,60,-32,32,0): lleaf(p.to(T(0,3,a)),{0:38,32:31,60:27}[abs(a)],13,GLD if a in (0,60,-60) else IVP)
    p(circle(0,1,10.5),GLD,4)(circle(0,1,7),GP,4,shadow=0); p.glow(circle(0,1,4),'#ff90b0',6,.4,False)
def w_ph(s):
    s.halo('#ff9c9c',26,.34); i=[0]
    s.grow(lambda p,g:beam(p.to(T(0,8)),27,11,IVP),17.2,seed=3,n=4,spin=0,jitter=0,size=(1,1),bottom=.9); s.grow(ros2,86,seed=5,n=5,spin=0,jitter=0,size=(1,1),bottom=.95)
    s.rail(GLD,-7,16,0,8,bevel=9); s.rail(LEAD,-4.4,9.4,0,6,bevel=2.4)
    def pane(p,g): i[0]+=1; p(blob((-8.6,-3.4),(8.6,-3.4),(8.6,3.4),(-8.6,3.4)),(G1,G2)[i[0]%2],1.8,shadow=.2,outline=.9)
    s.grow(pane,21.5,layer='front',seed=9,n=8,spin=0,jitter=0,size=(1,1)); s.fog('#b06070 #ffb8b0 #fff4ea',reach=28,dens=.3,turb=1.2,cell=70,layer='mist',alpha=.2)
def cr_ph(p): ros2(p.to(T(0,2,0,.95)),None)
def em_ph(p): rwin(p.to(T(0,-14)),20,8,False); maul2(p.to(T(0,-42)),.4,0)
# ---- Protection
RUN=([[(-3,6),(-3,-6),(4,-1)],[(-3,1),(4,6)]],[[(-4,6),(0,-6),(4,6)],[(-2,2),(2,2)]],[[(0,6),(0,-6)],[(-4,-3),(0,0),(4,-3)]],[[(-4,-6),(4,-1),(-4,4)],[(4,-1),(4,6)]])
def rn(p,i,s=1,w=2):
    p=p.to(T(s=s))
    for L in RUN[i%4]: p(taper(L,[w,w],smooth=False),AZ,1,shadow=0,outline=.4)
    p.glow(circle(0,0,5),'#6cc0ff',6,.4,False)
def sh2(w,h,k=1):
    """A great shield with two raised horns and a long point."""
    return Shape([np.vstack([spline([(0,-h*.4*k),(-w*.16*k,-h*.43*k),(-w*.34*k,-h*.4*k),(-w*.5*k,-h*.54*k)]),spline([(-w*.5*k,-h*.54*k),(-w*.53*k,-h*.26*k),(-w*.44*k,h*.04*k),(-w*.27*k,h*.3*k),(0,h*.54*k)]),spline([(0,h*.54*k),(w*.27*k,h*.3*k),(w*.44*k,h*.04*k),(w*.53*k,-h*.26*k),(w*.5*k,-h*.54*k)]),spline([(w*.5*k,-h*.54*k),(w*.34*k,-h*.4*k),(w*.16*k,-h*.43*k),(0,-h*.4*k)])])])
def fin(p,l,w,m,t=None):
    """A sweeping plate of armour, edged with gold."""
    S=lambda k:Shape([np.vstack([spline([(-w*.4*k,4),(-w*.56*k,-l*.4*k),(-w*.2*k,-l*.8*k),(w*.3*k,-l*k)]),spline([(w*.3*k,-l*k),(w*.42*k,-l*.6*k),(w*.5*k,-l*.26*k),(w*.4*k,4)])])]); p(S(1),t or GLD,4.6,shadow=.7)(S(.84),m,8,shadow=.3)
def lheart(p,r):
    p(circle(0,0,r*.92),AZ,r*.5,shadow=.2); p.glow(circle(0,0,r*.5),'#a8dcff',r*.5,.6,False)
    for a in range(0,360,45): p.to(T(0,0,a))(lens(r*(.86 if a%90==0 else .56),r*.26,r*.05),WHT_,2,shadow=0,outline=0)
WHT_=emit('#9cd4ff','#e8f6ff','#ffffff')
def mwing(p,l,n=5,a0=100,a1=18,w=.25):
    '''A wing of armour: long overlapping plates that sweep up and out. Opens to +x.'''
    for i in range(n):
        f=i/(n-1); L=l*(.58+.42*math.sin(math.pi*(.1+.62*f))); fin(p.to(T(3+9*f,16-24*f,a0-(a0-a1)*f)),L,l*w,(SLR,BLU)[i%2])
def tg2(p,s=1,core=True):
    p=p.to(T(s=s)); w,h=138,176; p.glow(sh2(w,h),'#4c9cff',18,.35); p(sh2(w,h),GLD,8)(sh2(w,h,.93),SLR,8,shadow=.5)(sh2(w,h,.82),GLD,3.4,shadow=.5)(sh2(w,h,.775),BLU,14,shadow=.6)
    q=p.to(T(0,-14))
    for i in range(12): a=i*30; l=(50,34)[i%2]*(1.36 if i==6 else 1); beam(q.to(T(*polar(a,24),a)),l*.72,15 if i%2==0 else 10,GLD if i%2==0 else SLR)
    if core:
        for i,(x,y) in enumerate(((-43,-46),(43,-46),(-36,24),(36,24))): rn(p.to(T(x,y)),i,1.25,2.6)
    q(band(26,35),SLR,5)(band(24,28),GLD,2.4,shadow=.3)(circle(0,0,24),BLD,6,shadow=.4)
    lheart(q,21)
    both(p,lambda z:z(circle(56,-74,5.4),GLD,3)); p(gem(18,26).tf(T(0,64)),GLD,4)(gem(10,16).tf(T(0,64)),AZ,3,shadow=0)
def p_pr(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#3c84f0',30,.42)
    both(c,lambda q:mwing(q.to(T(R*1.1,R*.3,4)),112,6,106,14,.24))
    lw=c.to(T(0,112)); H=lambda k:Shape(sh2(112,136,k).polys,circle(0,-112,R+4).polys); lw(H(1),GLD,7)(H(.92),SLR,7,shadow=.4)(H(.8),BLU,10,shadow=.5); lw(gem(26,40).tf(T(0,34)),GLD,4)(gem(16,28).tf(T(0,34)),AZ,5,shadow=.2); lw.glow(gem(10,18).tf(T(0,34)),'#8cd0ff',10,.5,False)
    c(band(R,R+32),SLR,12)(band(R,R+6),GLD,3.4,shadow=.5)(band(R+26,R+33),GLD,3.6,shadow=.4)(band(R+8,R+24),BLD,4,shadow=.4)
    for i in range(16):
        if i not in (0,8): a=i*22.5; rn(c.to(T(*polar(a,R+16),a)),i,.95,2.2)
    q=c.to(T(0,-133)); burst(q,24,30,16,15,(GLD,SLR)); q(circle(0,0,34),GLD,8)(circle(0,0,27),BLD,5,shadow=.4)
    lheart(q,25)
def c_pr(p): both(p,lambda q:mwing(q.to(T(22,10)),62,4,96,34,.3)); tg2(p.to(T(0,-4)),.62)
def cap_pr(p,side): q=p.to(T(-62,4,0,.95)); oath(q.to(T(0,-82)),206,84); both(q,lambda z:mwing(z.to(T(26,22)),90,6,104,16,.25)); tg2(q,1.0)
def w_pr(s):
    s.halo('#3c84f0',26,.34); i=[0]; k=[0]
    def f(p,g):
        i[0]+=1
        both(p,lambda q:fin(q.to(T(7,6,42)),30,17,BLU)); fin(p.to(T(-3,6)),37,19,SLR); p(circle(0,0,8),GLD,3.4)(circle(0,0,5),AZ,3,shadow=0)
    s.grow(f,86,seed=5,n=5,spin=0,jitter=0,size=(1,1),bottom=.9); s.rail(SLR,-8,18,0,8,bevel=8); s.rail(GLD,-7.4,-3.6,0,3,layer='front',bevel=2.4); s.rail(GLD,8,11.4,0,3,layer='front',bevel=2.4); s.rail(BLD,-3,7.6,0,6,layer='front',bevel=3)
    def ru(p,g): k[0]+=1; rn(p.to(T(0,-1)),k[0],.72,2.4)
    s.grow(ru,28.7,layer='front',seed=9,n=8,spin=0,jitter=0,size=(1,1)); s.fog('#1c4490 #6cacf4 #e4f4ff',reach=28,dens=.32,turb=1.2,cell=70,layer='mist',alpha=.2)
def cr_pr(p): both(p,lambda q:fin(q.to(T(4,5,50)),30,16,BLU)); fin(p.to(T(-2,5)),36,18,SLR); p(circle(0,0,8),GLD,3.4)(circle(0,0,5),AZ,3,shadow=0)
def em_pr(p): tg2(p.to(T(0,-28)),.36,False)
# ---- Retribution
def lwing(p,l=120,up=0):
    """Avenging Wrath: a wing of golden light in three rows. Opens to +x, root at the origin."""
    arm=spline([(0,14),(6,-10),(18,-34),(36,-52),(54,-58)],n=12)*(l/110); N=len(arm)
    p.glow(blob(*[tuple(v) for v in (np.array([(0,10),(16,-60),(60,-100),(96,-70),(84,-10),(40,26)])*l/110)]),'#ffa828',22,.55)
    for n,k,m,w,j0 in ((9,1.12,AUR,.19,.04),(8,.76,AUL,.17,.04),(7,.46,AUW,.15,.02)):
        for i in range(n):
            f=i/(n-1); o=arm[int((j0+(1-j0)*f)*(N-1))]; quill(p.to(T(o[0],o[1],128-108*f**1.05+up)),l*k*(.56+.34*math.sin(math.pi*(.08+.66*f))),l*w,m,-l*.09*k)
    p(taper([tuple(v) for v in arm[::4]],[l*.13,l*.15,l*.13,l*.09,l*.04]),AUW,5)
def fir(p,l,w,b=0):
    """A lick of holy fire: deep orange outside, white hot inside."""
    p(flame(l,w,b),FLO,4,shadow=.3,outline=.7); p.to(T(0,1))(flame(l*.76,w*.68,b*.7),FIR,3,shadow=0,outline=0); p.to(T(0,1))(flame(l*.48,w*.4,b*.4),FIW,2,shadow=0,outline=0)
FLO=emit('#8c1c04','#ec5c10','#ffa030')
def ash2(p,up=160,down=74,w=40,fire=True):
    """The Ashbringer: a broad leaf of steel, burning, over a golden winged guard with a sun."""
    if fire:
        p.glow(poly((-w*.7,0),(0,-up*1.04),(w*.7,0)),'#ff9020',22,.6)
        for i,f in enumerate(np.linspace(.12,.86,6)): both(p,lambda q:fir(q.to(T(w*(.42-.16*f),-up*f+16,(34,28,31,22,24,12)[i])),(60,54,62,50,48,38)[i],27,-6))
    S=lambda k,t:Shape([np.array([(-w*.34*k,2),(-w*.36*k,-up*.1),(-w*.54*k,-up*.17),(-w*.43*k,-up*.27),(-w*.43*k,-up*.76),(0,-up*t),(w*.43*k,-up*.76),(w*.43*k,-up*.27),(w*.54*k,-up*.17),(w*.36*k,-up*.1),(w*.34*k,2)])])
    p(S(1,1),GLD,5)(S(.8,.95),BLA,11,shadow=.3); p(taper([(0,-16),(0,-up*.34),(0,-up*.86)],[6,8,1.2],smooth=False),FIR,2.4,shadow=0,outline=.8); p.glow(taper([(0,-16),(0,-up*.8)],[5,1],smooth=False),'#ffc040',7,.6,False)
    p(poly((-7,8),(-5.6,down-6),(5.6,down-6),(7,8)),CRI,4.5,eng=[[(-7,y),(7,y+6)] for y in range(24,int(down)-8,8)],ewidth=1.5); p(circle(0,down,10.5),GLD,5)(circle(0,down,6),FIR,3,shadow=0)
    both(p,lambda q:(q(Shape([np.vstack([spline([(6,-10),(26,-10),(46,-24),(58,-52)]),spline([(58,-52),(66,-28),(56,-6),(34,8),(6,13)])])]),GLD,7,eng=[spline([(16,2),(38,-4),(55,-26)])],ewidth=1.4),q(taper([(18,9),(34,14),(46,8),(48,-1)],[8,6,4,1]),GLD,3)))
    sun(p,30,FIR,'#ffb030',16)
def ban2(p,l=70,w=28,b=0):
    p(Shape([np.vstack([spline([(-w*.5,0),(-w*.42,l*.35),(-w*.62+b,l*.66),(-w*.5+b,l)]),[(-w*.2+b,l*.8),(b,l*1.06),(w*.2+b,l*.78),(w*.42+b,l*.92)],spline([(w*.42+b,l*.92),(w*.56+b*.6,l*.6),(w*.44,l*.3),(w*.5,0)])])]),CRI,6,eng=[spline([(-w*.2,4),(-w*.14,l*.36),(-w*.26+b,l*.74)]),spline([(w*.18,4),(w*.24,l*.36),(w*.14+b,l*.7)])],ewidth=1.4,shadow=.7)
def p_re(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,132),'#ff9420',32,.5); both(c,lambda q:ban2(q.to(T(34,98,-16)),66,32,5)); both(c,lambda q:[fir(q.to(T(*polar(a,R+12),a*.6)),l,26,-4) for a,l in ((158,44),(142,58),(126,52))])
    both(c,lambda q:lwing(q.to(T(R*1.12,R*.2,6)),106)); q=c.to(T(0,-128,180)); q(poly((-15,-226),(-20,-248),(0,-326),(20,-248),(15,-226)),GLD,5)(poly((-10,-226),(-14.5,-248),(0,-314),(14.5,-248),(10,-226)),BLA,8,shadow=.3); q(taper([(0,-228),(0,-296)],[6,1.2],smooth=False),FIR,2,shadow=0)
    c(band(R,R+30),CRE,12)(band(R,R+7),GLD,3.6,shadow=.5)(band(R+24,R+31),GLD,3.6,shadow=.4)
    for i in range(16):
        a=i*22.5
        if i not in (0,8): c.to(T(*polar(a,R+15.5),a))(lens(17,10,8),GLD,2.4,shadow=.4)(lens(11,5,5),FIR,2,shadow=0)
    ash2(q,30,58,30,False)
def c_re(p): both(p,lambda q:lwing(q.to(T(8,16)),62)); ash2(p.to(T(0,10)),66,28,26)
def cap_re(p,side): q=p.to(T(-62,30,0,.94)); both(q,lambda z:lwing(z.to(T(8,14)),92)); both(q,lambda z:ban2(z.to(T(24,12,-8)),74,30,4)); ash2(q,160,82,44)
def w_re(s):
    s.halo('#ff8c20',28,.38); s.fog('#160402 #581406 #c0440c #ffb040',reach=32,dens=.6,turb=1.3,cell=52,alpha=.7)
    s.grow(lambda p,g:fir(p,g.uniform(34,58),g.uniform(20,27),g.uniform(-9,9)),24.6,seed=4,n=4,spin=10,bottom=.75)
    def fe(p,g):
        both(p,lambda q:[quill(q.to(T(4,5,a)),l,12,m,-3) for a,l,m in ((74,34,AUR),(50,36,AUL),(26,36,AUR))]); quill(p.to(T(0,5)),38,12,AUW); p(circle(0,0,9),GLD,4)(circle(0,0,5.6),FIR,3,shadow=0)
    s.grow(fe,129,seed=6,n=5,spin=0,jitter=0,size=(1,1),bottom=.9); s.rail(CRE,-7,16,0,8,bevel=10); s.rail(GLD,-6.6,-2,0,3,layer='front',bevel=2.6); s.strand(GLD,5.4,5.5,2.6,6,vary=.08,outline=.6,shadow=.4)
    s.grow(lambda p,g:p.to(T(0,0,90))(lens(18,9,9),GLD,2.4,shadow=.4)(lens(12,4.8,6),FIR,2,shadow=0),43,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#a83008 #ff9c30 #fff0b0',reach=34,dens=.42,turb=1.4,cell=58,layer='mist',alpha=.26)
def cr_re(p): both(p,lambda q:[quill(q.to(T(2,4,a)),l,11,m,-3) for a,l,m in ((66,30,AUR),(36,33,AUL))]); quill(p.to(T(0,4)),36,11,AUW); p(circle(0,0,8.6),GLD,3.4)(circle(0,0,5.2),FIR,3,shadow=0)
def em_re(p): both(p,lambda q:lwing(q.to(T(3,-14)),36)); ash2(p.to(T(0,-20,0,.42)),84,40,34,False)
