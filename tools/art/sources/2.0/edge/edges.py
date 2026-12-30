"""2.0 frame edges: every spec has its own outline and material; no rows of points. Run inside the class module's namespace."""
from pyart.wrap import Surface as _S
def run(s,fn,gap,layer='back',n=0,top=1,bottom=1,side=1,corner=1,seed=5,k=1):
    """Like grow, but even, never mirrored, and closed on windows too."""
    z=.8 if s.kind=='window' else 1; gap=s.P/z/(2*round(s.P/gap/z/2)) if z<1 and gap==43 else gap; j=-1; c=lambda P:max(1,round(P/(gap*z)))
    for m,g,q in s.spots(gap*z,seed=seed,jitter=0,n=n*z,top=top,bottom=bottom,side=side,corner=corner): 
        j+=1; i=j
        if s.bar:
            x,y=float(m[0][2]),float(m[1][2]); hor=abs(m[0][1])<.01; P,v=(s.P,x) if hor else (s.Q,y); i=int(round((v/P+.5)*c(P)-.5))%c(P)
        fn(Pen(getattr(s,layer),m).to(T(s=z*k*(q if q<1 else 1))),g,i)
def pill(w,h,x=0,y=0,r=None):
    r=min(w,h)/2 if r is None else r; q=[]
    for sx,sy,a in ((1,-1,0),(1,1,90),(-1,1,180),(-1,-1,270)): q+=[(x+sx*(w/2-r)+math.sin(math.radians(a+t))*r,y+sy*(h/2-r)-math.cos(math.radians(a+t))*r) for t in range(0,91,15)]
    return Shape([np.array(q)])
def oval(rx,ry,t,x=0,y=0):
    f=lambda a,b:np.array([(x+math.sin(math.radians(v))*a,y-math.cos(math.radians(v))*b) for v in range(0,360,8)]); return Shape([f(rx,ry)],[f(rx-t,ry-t)])
def stud(p,r,m,c=None,y=0):
    p(circle(0,y,r),m,r*.45)
    if c: p(circle(0,y,r*.58),c,r*.35,shadow=.15)
def scroll(p,m,l=34,r=11,w=8,b=3,turn=1.25):
    """Runs along the edge to +x, lifts and rolls into a round end."""
    a=np.linspace(0,1,16); q=[(-l,3),(-l*.4,-3)]+[(math.sin(t*turn*6.28)*r*(1-.62*t),-r-4+math.cos(t*turn*6.28)*r*(1-.62*t)) for t in a]; p(taper(q,[w*.7,w,w*.95,w*.8,w*.62,w*.5]),m,b)
E_={}
def edge(id,cr):
    def d(f): E_[id]=(f,cr); return f
    return d
C_=C if False else None
if CLS=='r27':
    def cr(p): p(pill(30,26,0,-2,8),BLL,5); stud(p,8.6,OLG,TOX,-2)
    @edge('ROGUE_ASSASSINATION',cr)
    def f(s):
        """A poisoner's belt: smooth leather, buckled straps, vials of venom."""
        s.halo('#4c9c14',24,.3); s.fog('#0c2806 #2f6c10 #86c840',reach=34,dens=.4,turb=1.4,cell=62,layer='mist',alpha=.26); s.fog('#010201 #0a1408 #1c3414 #4c7c30',reach=32,dens=.7,turb=1.2,cell=54,alpha=.6)
        s.rail(BLL,-8,19,0,8,bevel=10); s.rail(OLG,-7.8,-3.8,0,3,layer='front',bevel=2.6)
        def vial(p,g,i):
            if i%2: p(pill(24,38,0,-6,7),BKS,5); p(Shape([pill(20,17,0,-9,4).outer[0]] if hasattr(Shape,'outer') else [np.array([(-10,-18),(10,-18),(10,-1),(-10,-1)])],[np.array([(-5.4,-13.4),(5.4,-13.4),(5.4,-5.6),(-5.4,-5.6)])]),OLG,2.6)
            else: p.glow(pill(34,10,-1,-15),'#78d818',6,.3); p(pill(46,17,-1,-15),BLE_,5); p(pill(26,10.4,-8,-15),TX_[1],4,shadow=0,outline=.5); p(pill(9,12,25,-15,2.5),LTH,3); [p(taper([(x,-25),(x,-5)],[4.4,4.4],smooth=False),BKS,1.8,shadow=.5) for x in (-13,11)]
        run(s,vial,43,'front',corner=0); s.grow(lambda p,g:p(taper([(-4,9),(4,9)],[2.6,2.6],smooth=False),OLG,1.2,shadow=.4,outline=.6),14.3,layer='front',seed=9,n=0,spin=0,jitter=0,size=(1,1)); s.drips(TOX,86,(12,30),7,top=False)
    def cr(p): p(pill(28,28,0,-2,13),CLR if False else CRM,6); p(oval(12,12,4.4,0,-2),ROP2,2.2); money(p,0,-2,7.4)
    @edge('ROGUE_COMBAT',cr)
    def f(s):
        """A red sail furled on the yard, tied with rope."""
        s.halo('#c86c14',24,.24); s.fog('#2c1c0c #70502c #d8b880',reach=34,dens=.36,turb=1.5,cell=58,layer='mist',alpha=.2); s.fog('#080402 #241408 #5c3818 #b88448',reach=30,dens=.5,turb=1.4,cell=54,alpha=.45)
        def roll(p,g,i): h=(27,31,25)[i%3]; p(blob((-29,4),(-26,-h*.62),(-12,-h),(12,-h),(26,-h*.62),(29,4)),CRM,9,eng=[spline([(-24,-h*.35),(-6,-h*.78),(20,-h*.6)]),spline([(-20,-h*.08),(4,-h*.45),(25,-h*.25)]),spline([(-6,-h*.98),(8,-h*.84),(18,-h*.86)])],ewidth=1.5)
        run(s,roll,43,n=2); s.rail(OAK,-8,12,0,8,bevel=9); s.rail(GDB,-7.8,-3.8,0,3,layer='front',bevel=2.6)
        def tie(p,g,i): [p(taper([(x-2,7),(x,-14),(x+2,-27)],[5.4,5.4,5],smooth=False),ROP2,2.4,shadow=.5) for x in (-23.5,-18)]
        run(s,tie,43,'front',n=2,corner=0); run(s,lambda p,g,i:money(p,3,2,8.6,i*37),86,'front',corner=0)
    def cr(p): scroll(p.to(T(-1,4)),CLK,12,10,10,4,.95); stud(p,7,GUN,DRY,0)
    @edge('ROGUE_SUBTLETY',cr)
    def f(s):
        """Black silk and smoke that streams along the bar."""
        s.halo('#3a0206',26,.34); s.fog('#010102 #08070a #1b171d #3d343c',reach=50,dens=1.2,turb=1.1,cell=58)
        def st(p,g,i):
            h=(26,34,22,30)[i%4]; m=(SM_[1],CLK,SM_[0],CLR)[i%4]; p.glow(taper([(-40,0),(0,-h*.8),(40,-h*.7)],[10,24,8]),'#040206',14,.8)
            p(taper([(-52,5),(-26,-h*.35),(4,-h*.86),(30,-h),(46,-h*.72),(44,-h*.42),(34,-h*.5)],[10,17,18,13,8,5,3]),m,6,eng=[spline([(-40,1),(-14,-h*.5),(14,-h*.86),(34,-h*.9)]),spline([(-26,-1),(0,-h*.5),(24,-h*.72)])],ewidth=1.3)
        run(s,st,43,n=1,corner=0); s.rail(CLK,-8,14,2,5,bevel=9); s.rail(GUN,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.strand(CLR,6.4,2.6,4.4,4,vary=.3,outline=.7,shadow=.6); s.strand(DRY,2.4,3.4,4.4,5,vary=.3,outline=.5,shadow=.4)
        s.drips(BLT,129,(12,30),6.4,top=False); s.fog('#020203 #0c080b #2c0a0e',reach=46,dens=.95,turb=1.5,cell=60,layer='mist',alpha=.75)
if CLS=='h20':
    def cr(p): p(pill(31,28,0,-2,10),HIL,5); stud(p,9,BRZ,AMB,-2)
    @edge('HUNTER_BEASTMASTERY',cr)
    def f(s):
        """Overlapping hide shingles, bronze bosses, claw marks cut into the leather."""
        s.halo('#ff9c18',26,.3); s.fog('#4c2c0c #a86820 #ffe0a0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#120802 #3c2008 #885014 #ffc868',reach=30,dens=.5,turb=1.4,cell=54,alpha=.45)
        def sh(p,g,i): p(blob((-24,6),(-25,-12),(-15,-25),(0,-29),(15,-25),(25,-12),(24,6)),(HIL,HID)[i%2],8,eng=[spline([(-18,2),(-18,-11),(-9,-20),(0,-22.5),(9,-20),(18,-11),(18,2)])],ewidth=1.6)
        run(s,lambda p,g,i:sh(p,g,1),43,n=1,corner=0); run(s,lambda p,g,i:sh(p.to(T(21.5,4)),g,0),43,n=1,corner=0); s.rail(HID,-8,14,0,8,bevel=9); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6)
        run(s,lambda p,g,i:stud(p,11.5,BRZ,AMB,-6),86,'front',corner=0)
    def cr(p): p(pill(30,17,0,-3,8),LWD,5); [p(taper([(x,-12),(x,6)],[3.6,3.6],smooth=False),SLV,1.6,shadow=.4) for x in (-9,9)]; p(circle(0,-3,5.4),MOO,3,shadow=.3)
    @edge('HUNTER_MARKSMANSHIP',cr)
    def f(s):
        """Bow limbs end to end: long arches of wood, silver grips, a moonlit string."""
        s.halo('#40b8e0',24,.3); s.fog('#184c5c #58a8c0 #e4fcff',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#041016 #103848 #3888a4 #c8f8ff',reach=30,dens=.45,turb=1.5,cell=56,alpha=.45)
        s.rail(LWD,-7,8,0,8,bevel=7)
        def limb_(p,g,i): p(taper([(-44,-5),(-26,-20),(0,-27),(26,-20),(44,-5)],[8,12,15,12,8]),LWD,6,eng=[spline([(-34,-13),(-14,-24),(12,-25)]),spline([(-10,-29),(10,-28),(30,-17)])],ewidth=1.2); p(taper([(-42,-7),(42,-7)],[2.4,2.4],smooth=False),MOO,1,shadow=.3,outline=.4); p.glow(taper([(-40,-7),(40,-7)],[2,2],smooth=False),'#60ccf0',5,.4,False)
        run(s,limb_,86,'back',n=0,corner=0)
        def grip_(p,g,i):
            if i%2: [p(taper([(x-1.6,-33),(x+1.6,-17)],[4,4],smooth=False),LWL,2,shadow=.4) for x in (-7,-2.4,2.4,7)]
            else: p(pill(17,27,0,-6,6),SLV,5); p(circle(0,-7,5),MOO,3,shadow=.3)
        # grips lie on the joints, wraps on the arches
        run(s,lambda p,g,i:grip_(p.to(T(43,0)),g,0),86,'front',corner=0); run(s,lambda p,g,i:grip_(p,g,1),86,'front',corner=0)
        s.rail(SLV,-7.8,-4,0,3,layer='front',bevel=2.6)
    def cr(p): p(oval(15,11,5,-6,-2),TRP,2.6); p(oval(15,11,5,6,-2),TRP,2.6); p(circle(0,-2,5),RUS,3)
    @edge('HUNTER_SURVIVAL',cr)
    def f(s):
        """The chain of a steel trap."""
        s.halo('#90d020',22,.24); s.fog('#34400c #88a030 #f0ffb0',reach=34,dens=.38,turb=1.5,cell=58,layer='mist',alpha=.22); s.fog('#0c0a02 #2c2c08 #64781c #d8f060',reach=30,dens=.45,turb=1.4,cell=54,alpha=.45)
        s.rail(OLV,-8,12,0,8,bevel=8); run(s,lambda p,g,i:p(oval(20,12.4,6.4,0,-14),(TRP,TRP,RUS)[i%3],3.2,shadow=.7),43,'front',corner=1); run(s,lambda p,g,i:p(pill(24,8.6,21.5,-14,4.3),TRP,3.4,shadow=.7),43,'front',corner=0)
        s.rail(RUS,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.grow(lambda p,g:p(taper([(-4,1),(3,8)],[6,6],smooth=False),ROP,2,shadow=.4,outline=.7),8.6,layer='front',seed=3,n=1,spin=0,jitter=0,size=(1,1)); s.drips(VEN,172,(10,22),6,top=False)
if CLS=='s20':
    @edge('SHAMAN_ELEMENTAL',None)
    def f(s):
        """Storm clouds; the lightning runs inside them."""
        s.halo('#3c8cff',30,.45); s.fog('#04070e #14223c #35547e #a8ccf4',reach=36,dens=.66,turb=1.5,cell=54,alpha=.8)
        s.rail(SKD_,-6,12,0,6,bevel=8); s.grow(lambda p,g:cloud(p.to(T(0,1)),g.uniform(46,60),g.uniform(27,38),int(g.integers(99)),(CLD,CLN,CLD)[int(g.integers(3))]),34.5,seed=5,n=8,spin=4,jitter=.12,bottom=.85)
        run(s,lambda p,g,i:zap(p.to(T(-24,-9,78)),[(0,0),(6,-18),(-5,-32),(3,-50)],8,i+3,1),86,'front',corner=0)
        s.rail(WSL,-7.6,-1.6,0,4,layer='front',bevel=3.4); s.strand(ZD,3.6,3,-3,7,vary=.3,outline=.5,shadow=.3); s.strand(ZW,1.5,3,-3,7,vary=.3,outline=0,shadow=0); s.fog('#1c3c68 #4c8cd8 #dcf0ff',reach=36,dens=.45,turb=1.6,cell=56,layer='mist',alpha=.3)
    def cr(p): p(poly((-15,-15),(15,-15),(15,11),(-15,11)),BLK,5); brune(p.to(T(0,-2)),.46)
    @edge('SHAMAN_ENHANCEMENT',cr)
    def f(s):
        """Carved totem blocks of stone and bronze, stacked like a wall."""
        s.halo('#28b8e8',28,.42); s.fog('#02121c #0a4060 #2090c0 #b0f4ff',reach=36,dens=.6,turb=1.5,cell=52,alpha=.7)
        def bk(p,g,i):
            h=(34,24)[i%2]; w=(38,46)[i%2]; p(pill(w,h+8,0,-h/2+4,4),(BLK,LTH)[i%2],6,shadow=.7)
            if i%2: p(pill(w+2,6,0,-h+6,2),BRZ,2.4); p(pill(w+2,6,0,-6,2),BRZ,2.4)
            else: p.glow(circle(0,-19,10),'#40d8ff',9,.5,False); brune(p.to(T(0,-18)),.6)
        run(s,bk,43,'front',corner=0); s.rail(BLK,-8,8,0,8,bevel=8); s.rail(BRZ,-7.8,-3.8,0,3,layer='front',bevel=2.6); run(s,lambda p,g,i:0,43); s.fog('#0c3c58 #289cc8 #c4f6ff',reach=36,dens=.45,turb=1.6,cell=56,layer='mist',alpha=.3)
if CLS=='w20':
    def cr(p): p(blob((-13,-6),(-9,-17),(9,-17),(13,-6),(7,5),(-7,5)),PIR,5); [p(circle(x,-7,3.6),VIO,1.6,shadow=0) for x in (-5.4,5.4)]
    @edge('WARLOCK_AFFLICTION',cr)
    def f(s):
        """Lost souls that drift along the frame."""
        s.halo('#8038cc',28,.4); s.fog('#06030c #1c0c30 #4c2680 #b880f8',reach=36,dens=.7,turb=1.4,cell=54,alpha=.8); s.rail(WOD,-7,14,2,6,bevel=10)
        G1=Mat('#2a1048 #6c38b0 #b080f0 #f4e4ff','cloth',.4,.5)
        def soul(p,g,i):
            h=(20,28)[i%2]; p.glow(taper([(-40,-6),(0,-h*.8),(20,-h)],[8,18,22]),'#9c50f0',12,.55); p(taper([(-54,-2),(-34,-h*.9),(-12,-h*.45),(8,-h*.8),(22,-h)],[1.5,7,11,16,21]),G1,6,eng=[spline([(-40,-h*.6),(-16,-h*.5),(6,-h*.75)])],ewidth=1.2)
            q=p.to(T(24,-h,8)); q(circle(0,0,11.5),G1,6,shadow=0,outline=.3); [q(circle(x,-1.6,2.7,3.6),DARK,.8,shadow=0,outline=.4) for x in (-1,6)]; q(circle(3,5.8,2.2,3.2),DARK,.8,shadow=0,outline=.4)
        run(s,soul,86,'front',corner=0); s.strand(WOD,4.4,8,3.4,5,vary=.2,outline=.8,shadow=.6); s.strand(PIR,5,3.6,2.4,7,vary=.1,outline=.6,shadow=.4)
        s.fog('#441a78 #9c50e8 #ecd4ff',reach=36,dens=.5,turb=1.5,cell=58,layer='mist',alpha=.32)
    def cr(p): [p(circle(0,y,r),OBS,4,shadow=.6) for y,r in ((3,12),(-7,10),(-15,7.4))]; p(gem(9,12).tf(T(0,2)),FCR,2.4,shadow=.2)
    @edge('WARLOCK_DEMONOLOGY',cr)
    def f(s):
        """A demon's ribbed horn wound round the bar, fel light between the ridges."""
        s.halo('#48d814',34,.6); s.fog('#041404 #0c4c0c #38b818 #b8ff70',reach=42,dens=.75,turb=1.5,cell=50,alpha=.8); s.rail(FEI,-7,17,0,6,bevel=5)
        s.strand(FL1,7,20,9,6,layer='back',vary=.5,outline=.6,shadow=.3); s.strand(FL2,2.6,20,9,6,layer='back',vary=.5,outline=0,shadow=0)
        def rib(p,g,i): h=27+5*math.cos(i*math.pi/3); p(blob((-15,5),(-17,-h*.5),(-11,-h*.95),(1,-h),(11,-h*.8),(13,-h*.4),(12,5)),OBS,8,shadow=.9,eng=[spline([(-9,2),(-11,-h*.5),(-6,-h*.86)]),spline([(-2,2),(-4,-h*.5),(1,-h*.88)])],ewidth=1.2); p(taper([(-15,3),(-16.4,-h*.5),(-11,-h*.88)],[1.4,2.4,1]),FL1,.8,shadow=0,outline=.3)
        run(s,rib,28.7,'front',corner=1); s.rail(SKD,-7.8,-3.4,0,4,layer='front',bevel=2.6); s.rail(DARK,-2.6,7.4,0,4,layer='front',bevel=1.5); k=[0]
        def ru(p,g): k[0]+=1; frn(p.to(T(0,-1)),k[0],.8,2.9)
        s.fog('#0c4408 #48c818 #d8ff90',reach=42,dens=.65,turb=1.7,cell=50,layer='mist',alpha=.45)
    def cr(p): boulder(p.to(T(-7,2)),10,4); boulder(p.to(T(8,1)),11,7); boulder(p.to(T(0,-6)),12,9)
    @edge('WARLOCK_DESTRUCTION',cr)
    def f(s):
        """Broken rock with lava in the cracks and running down."""
        s.halo('#ff5010',34,.5); s.fog('#140302 #54100a #b8300c #ff9430',reach=42,dens=.75,turb=1.4,cell=52,alpha=.8); s.rail(LAV,-7,17,2,6,bevel=6)
        def st(p,g,i): r=(17,12,20,14,16,11)[i%6]; boulder(p.to(T(0,-r*.55,i*47)),r,i%31+1)
        run(s,st,24.6,'front',n=6,corner=1); s.rail(ROK,-7.6,1,1,9,layer='front',bevel=5); s.drips(LAV,43,(12,34),9,top=False,layer='back',n=16)
        s.fog('#a42408 #ff7c20 #ffe0a0',reach=40,dens=.5,turb=1.5,cell=58,layer='mist',alpha=.32)
if CLS=='d20':
    def cr(p): p(circle(0,-3,13),NIGHTD,5); p(crescent(9.6,8,4,0).tf(T(0,-3)),LUNE,2.4,shadow=0)
    @edge('DRUID_BALANCE',cr)
    def f(s):
        """Moons on their orbit: a silver path that weaves past full and waning moons."""
        s.halo('#3c58b0',30,.4); s.fog('#02030c #080e24 #16224c #40569a',reach=42,dens=1.0,turb=1.1,cell=58); s.rail(NIGHTD,-6,15,0,6,bevel=9); s.rail(SILV,-6,-1,0,3,layer='front',bevel=2)
        s.strand(SILV,3,17,8,8,phase=0,vary=.05,outline=.7,shadow=.5); s.strand(PALEF,2,17,8,8,phase=math.pi,vary=.05,outline=.7,shadow=.5)
        def mn(p,g,i):
            r=(14,7,10.5,7)[i%4]; p.glow(circle(0,-16,r),'#a8c0ff',9,.5); p(circle(0,-16,r),(LUNE,SILV)[i%2],r*.6)
            if i%4==2: p(circle(4.6,-17.4,r*.86),NIGHTD,3,shadow=0,outline=.2)
            if i%4==0: p(crescent(r-.6,r*.98,4.6,200).tf(T(0,-16)),SILV,1.4,shadow=0,outline=0); p(circle(-3.6,-19.6,2.5),SILV,.6,shadow=0,outline=.12)
        run(s,mn,43,'front',corner=1); s.fog('#101c50 #4460b0 #c8d8ff',reach=38,dens=.5,turb=1.4,cell=64,layer='mist',alpha=.34)
    def cr(p): p(pill(29,27,0,-2,11),PANTHER,6); slashes(p.to(T(0,-2,70)),CLAWG,22,7,4.6,3,DARK)
    @edge('DRUID_FERAL',cr)
    def f(s):
        """Sleek fur combed along the frame, torn open by three claws."""
        s.halo('#5a1c04',24,.35); s.fog('#020101 #0c0604 #22100a #4c2614',reach=36,dens=.85,turb=1.2,cell=54)
        for l,y,o in ((56,-15,0),(50,-7,8)): run(s,lambda p,g,i:p.to(T(o,y,0))(taper([(-l*.5,8),(-l*.1,-6),(l*.3,-6),(l*.62,2)],[12,19,14,2.4]),PANTHER,7,eng=[spline([(-l*.3,2),(0,-9),(l*.35,-7)]),spline([(-l*.2,6),(l*.1,-1),(l*.45,-1)])],ewidth=1.3),21.5,n=0,corner=0,seed=3)
        s.rail(PANTHER,-6,13,1,11,bevel=10); s.rail(OLDB,-6,-1,0,3,layer='front',bevel=2)
        GASH=Mat('#8c2800 #e85c08 #ff8a1c #ffa838','grain',0,.1)
        def rake(p,g,i):
            # Four claws tore through the fur: thin and long, embers deep inside.
            z=(1,.8,.92)[i%3]
            for j,(x,k) in enumerate(((-21*z,.72),(-7*z,1),(7*z,.96),(21*z,.7))):
                A=np.linspace(-1,1,21); q=[(x-15*t*k*z+2.5*(1-t*t),-10.5+15.5*t*k) for t in A]; W=lambda m:[max(m*(1-abs(t)**2.6)*(1-.35*t),.3) for t in A]
                p.glow(taper(q,W(5),smooth=False),'#ff6a08',9,.6,False); p(taper(q,W(6.6),smooth=False),DARK,1,shadow=0,outline=.6); p(taper(q,W(3),smooth=False),GASH,.4,shadow=0,outline=0)
        run(s,rake,172,'front',corner=0); s.fog('#200804 #5c240c #c06828',reach=30,dens=.4,turb=1.5,cell=60,layer='mist',alpha=.25)
    def cr(p): p(blob((-14,2),(-15,-10),(-5,-17),(0,-13),(5,-17),(15,-10),(14,2),(0,7)),L2,5); flower(p.to(T(0,-4)),PETAL,MGOLD,8)
    @edge('DRUID_RESTORATION',cr)
    def f(s):
        """Fern scrolls of the Emerald Dream with lights in them, round leaves and flowers."""
        s.halo('#128a50',28,.36); s.fog('#01080a #032216 #084c30 #2ca468',reach=42,dens=.9,turb=1.0,cell=66)
        RL=lambda q,l,m:q(blob((0,3),(-l*.42,-l*.3),(-l*.4,-l*.78),(0,-l),(l*.4,-l*.78),(l*.42,-l*.3)),m,4,eng=[[(0,0),(0,-l*.8)],spline([(0,-l*.3),(-l*.25,-l*.55)]),spline([(0,-l*.3),(l*.25,-l*.55)])],ewidth=1.1)
        def fn(p,g,i): f_=1 if i%2 else -1; q=p.to(T(sx=f_)); [RL(q.to(T(x,0,a)),l,m) for x,a,l,m in ((-20,-52,25,L1),(-9,-20,22,L2))]; curl(q,(1.02,.8)[i%2])
        run(s,fn,57.3,n=5,corner=1); s.rail(TRUNK,-6,16,3,7,bevel=10); s.strand(TRUNK,7,6,4.5,6); s.strand(LIFE,2,6,4.5,6,phase=math.pi,shadow=.3,outline=.5,vary=.5); s.rail(MGOLD,-6,-1.5,0,3,layer='front',bevel=2)
        s.grow(lambda p,g:flower(p,PETAL,MGOLD,9),86,layer='front',seed=9,n=9,jitter=.2,size=(.9,1.1)); s.fog('#043c24 #1c9a58 #a8ffc8',reach=42,dens=.5,turb=1.2,cell=72,layer='mist',alpha=.36)
if CLS=='m20':
    def cr(p): p(circle(0,-3,14),ENVD,5); p(band(8.4,11.6).tf(T(0,-3)),AGOLD,1.8); p(circle(0,-3,5.6),ARCL,3,shadow=.2)
    @edge('MAGE_ARCANE',cr)
    def f(s):
        """Dalaran's wards: circles of arcane light, linked into each other."""
        s.halo('#7030d0',30,.42); s.fog('#04020a #120826 #2a1454 #6a40b0',reach=42,dens=.95,turb=1.1,cell=62)
        def wd(p,g,i): p.glow(band(23,27).tf(T(0,-3)),'#b060ff',7,.6); p(band(22,29).tf(T(0,-3)),ENVD,3); p(band(24,26.8).tf(T(0,-3)),ARCL,1.4,shadow=0,outline=.4)
        run(s,wd,28.7,'back',corner=1); s.rail(ENVD,-6,15,0,6,bevel=8); s.rail(AGOLD,-6,-1.5,0,3,layer='front',bevel=2); s.rail(AGOLD,12.4,15,0,3,layer='front',bevel=1.6)
        s.grow(runes,57.3,layer='front',seed=9,n=5,spin=0,jitter=0,size=(.95,.95)); s.fog('#280c60 #7c40d0 #e8c0ff',reach=38,dens=.5,turb=1.3,cell=68,layer='mist',alpha=.36)
    def cr(p):
        for a,m in ((-34,PHX),(34,PHG)): p.to(T(0,3,0,1,sx=1 if a>0 else -1))(taper([(1,3),(12,-6),(13,-17),(5,-23),(0,-18)],[13,12,9,5,2]),m,4)
        stud(p,7,SUNG,EMB,-2)
    @edge('MAGE_FIRE',cr)
    def f(s):
        """The only frame of living flame: big licks that curl over like a phoenix tail."""
        s.halo('#d84408',30,.45); s.fog('#080202 #1c0604 #400e06 #8c300e',reach=42,dens=.95,turb=1.2,cell=56)
        def lk(p,g,i):
            k=(1.15,.72,.95,.62)[i%4]
            for z,m,e in ((1,PHD,0),(.76,PHX,0),(.46,EMB,.4)): p.to(T((1-z)*4,(1-z)*4,0,k*z))(taper([(-12,8),(2,-14),(9,-34),(0,-50),(-13,-49),(-15,-39)],[26,25,18,11,6,2]),m,5,shadow=.5 if z==1 else 0,outline=.8 if z==1 else .3)
        run(s,lk,28.7,n=3,bottom=.6,side=.8,corner=0); s.rail(REDE,-6,16,1,6,bevel=9); s.rail(SUNG,-6,-1.5,0,3,layer='front',bevel=2); s.strand(EMB,2.4,5,4,7,vary=.6,shadow=.3,outline=.4)
        s.fog('#500c04 #d04c0c #ffd070',reach=38,dens=.5,turb=1.4,cell=60,layer='mist',alpha=.36)
    def cr(p): p(blob((-16,5),(-17,-7),(-7,-16),(7,-16),(17,-7),(16,5),(0,8)),ICEW,6); snow(p.to(T(0,-4)),9,ICED,True)
    @edge('MAGE_FROST',cr)
    def f(s):
        """Snow lies thick on top, icicles hang only below."""
        s.halo('#3084d8',26,.34); s.fog('#050c18 #12283e #2c5878 #84b8d8',reach=36,dens=.8,turb=1.1,cell=62); s.drips(ICED,21.5,(18,54),14,9,seed=6,layer='back',point=True,top=False)
        s.rail(EBON,-6,15,0,7,bevel=9); s.rail(FSIL,-6,-1.5,0,3,layer='front',bevel=2)
        def sn(p,g,i): h=(27,20,32,23)[i%4]; p(blob((-33,-4),(-26,-h*.7),(-8,-h),(10,-h*.96),(27,-h*.66),(33,-4),(20,-1),(12,(2,6,1)[i%3]),(3,-2),(-9,(5,1,7)[i%3]),(-20,-2)),ICEW,9,shadow=.5)
        run(s,sn,43,'front',n=4,bottom=0,side=.62,corner=0); run(s,sn,86,'front',n=4,bottom=0,top=0,side=0,corner=.7)
        s.drips(ICEA,43,(12,28),9,8,seed=8,point=True,top=False); s.grow(lambda p,g:snow(p,9,ICEW,True),86,layer='front',seed=9,n=3,spin=0,jitter=0,size=(1,1)); s.fog('#103c68 #4c9cd8 #e4f8ff',reach=36,dens=.45,turb=1.2,cell=68,layer='mist',alpha=.34)
if CLS=='l20':
    def cr(p): p(circle(0,-3,14),IVP,5); p(band(9,12.6).tf(T(0,-3)),GLD,2); p(circle(0,-3,6),RSK,3,shadow=.2)
    @edge('PALADIN_HOLY',cr)
    def f(s):
        """Gold scrollwork of the cathedral with rose windows."""
        s.halo('#ffcc88',26,.36); s.rail(IVP,-7,14,0,8,bevel=10)
        def sc(p,g,i): both(p,lambda q:(q(taper([(1,-2),(10,-15),(24,-21),(35,-14),(32,-4),(23,-6),(25,-12)],[7,7,6.4,5.6,4.6,3.6,2.6]),GLD,3),q(circle(8,-9,4),PRL,2.4)))
        run(s,sc,86,'front',n=6,corner=0)
        def ro(p,g,i): p=p.to(T(43,-9)); p(circle(0,0,16),GLD,5); [p(circle(*polar(a,9.4),4.3),(RSK,IVP)[k%2],2,shadow=.1,outline=.5) for k,a in enumerate(range(0,360,45))]; p(circle(0,0,5),PRL,3,shadow=.2)
        run(s,ro,86,'front',n=0,corner=0); s.rail(GLD,-7,-3,0,3,layer='front',bevel=2.4); s.strand(RSK,4.6,3,2.4,6,vary=.05,outline=.6,shadow=.4)
        s.fog('#a87850 #ffd8a8 #fffaf0',reach=28,dens=.3,turb=1.2,cell=70,layer='mist',alpha=.2)
    def cr(p): p(pill(30,27,0,-2,6),SLR,5); p(pill(20,17,0,-2,4),BLD,3,shadow=.3); stud(p,6,GLD,AZ,-2)
    @edge('PALADIN_PROTECTION',cr)
    def f(s):
        """Bowed armour plates, riveted, with round shields over the joints."""
        s.halo('#3c84f0',26,.34); k=[0]; s.rail(SLR,-8,12,0,8,bevel=8)
        def pl(p,g,i): p(blob((-45,6),(-44,-13),(-24,-21),(0,-24),(24,-21),(44,-13),(45,6)),SLR,6,shadow=.6); p(blob((-38,2),(-37,-9),(-20,-15.6),(0,-18),(20,-15.6),(37,-9),(38,2)),BLD,3,shadow=.3); [p(circle(x,-5,2.6),GLD,1.4) for x in (-31,31)]
        run(s,pl,86,n=1,corner=0); run(s,lambda p,g,i:(p.to(T(43,-6))(circle(0,0,18),SLR,6)(band(12.6,16.4),GLD,2)(circle(0,0,11),BLU,4,shadow=.3)(circle(0,0,5),AZ,3,shadow=.2)),86,'front',corner=0)
        s.rail(GLD,-7.4,-3.6,0,3,layer='front',bevel=2.4)
        def ru(p,g,i): rn(p.to(T(0,-7)),i,.95,2.6)
        run(s,ru,86,'front',corner=0); s.fog('#1c4490 #6cacf4 #e4f4ff',reach=28,dens=.32,turb=1.2,cell=70,layer='mist',alpha=.2)
    def cr(p): both(p,lambda q:[quill(q.to(T(2,1,a)),l,11,m,-2) for a,l,m in ((88,24,AUR),(58,24,AUL))]); stud(p,10,GLD,FIR,-3)
    @edge('PALADIN_RETRIBUTION',cr)
    def f(s):
        """Avenging Wrath: long golden wings folded along the frame from a burning seal."""
        s.halo('#ff8c20',30,.42); s.fog('#160402 #581406 #c0440c #ffb040',reach=36,dens=.7,turb=1.3,cell=52,alpha=.75); s.rail(CRE,-7,14,0,8,bevel=10)
        def wg(p,g,i): both(p,lambda q:[quill(q.to(T(x,y,a)),l,15,m,-3) for x,y,a,l,m in ((6,-2,64,34,AUR),(20,-6,72,36,AUR),(11,-1,76,43,AUL),(26,-1,80,41,AUL),(15,4,84,49,AUW))])
        run(s,wg,172,n=4,corner=0); run(s,wg,172,n=4,corner=0,seed=5) if False else None
        run(s,lambda p,g,i:(p.glow(circle(0,-8,15),'#ff9428',12,.6),stud(p,17,GLD,FIR,-8)),172,'front',corner=0)
        s.rail(GLD,-6.6,-2,0,3,layer='front',bevel=2.6); s.strand(RED_ if 'RED_' in globals() else GLD,5.4,3.5,2.6,6,vary=.08,outline=.6,shadow=.4); s.fog('#a83008 #ff9c30 #fff0b0',reach=36,dens=.48,turb=1.4,cell=58,layer='mist',alpha=.3)
if CLS=='p20':
    def cr(p): p(circle(0,-3,14),PORC,5); p(band(9,12).tf(T(0,-3)),SIL,1.8); p(circle(0,-3,6.4),AME,3,shadow=.2)
    @edge('PRIEST_DISCIPLINE',cr)
    def f(s):
        """Pleated white silk, silver piping, a thin violet cord."""
        s.halo('#d4ccf0',22,.24); run(s,pleat if False else (lambda p,g,i:pleat(p,g)),21.5,n=4); s.rail(PORC,-6,13,0,8,bevel=9); s.rail(SIL,-6,-2.4,0,3,layer='front',bevel=2); s.strand(VIF,4,5,2.6,6,vary=.05,outline=.5,shadow=.3)
        run(s,lambda p,g,i:p(circle(0,-6,10.5),SIL,4)(circle(0,-6,7),PRL,4,shadow=.2),86,'front',corner=0); s.fog('#6c50a4 #b49ce0 #f4ecff',reach=30,dens=.38,turb=1.2,cell=70,layer='mist',alpha=.16)
    def cr(p): [p(circle(x,y,r),(LITW,GLD)[r<6],r*.6) for x,y,r in ((-11,1,5.4),(11,1,5.4),(0,-5,9))]
    @edge('PRIEST_HOLY',cr)
    def f(s):
        """Prayer beads: pearls that swell and fade, a soft round halo at each middle."""
        s.halo('#e0a838',30,.42); s.rail(WMAR,-6,12,0,8,bevel=9)
        def nb(p,g,i): p.glow(circle(0,-8,26),'#ffe090',10,.5); [p(band(a,b).tf(T(0,-6)),m,2) for a,b,m in ((25,30,GLD),(18,25,WMAR))]; p(circle(0,-6,18),LIT,6,shadow=.2); p(circle(0,-6,10),LITW,6,shadow=0,outline=.4)
        run(s,nb,172,'back',corner=0)
        def bd(p,g,i): r=5.2+3.6*(.5+.5*math.cos(i*math.pi/3)); p(circle(0,-14,r),(LITW,GLD)[i%3==1],r*.6,shadow=.5)
        run(s,bd,14.3,'front',corner=1); s.rail(GLD,-6,-1.6,0,3,layer='front',bevel=2.4); s.strand(LIT,3.4,3,2.4,6,vary=.05,outline=.6,shadow=.3); s.fog('#b88a34 #f4d488 #fffbe8',reach=32,dens=.36,turb=1.2,cell=70,layer='mist',alpha=.24)
    def cr(p): p(circle(0,-3,13),OGF,5); orb2(p.to(T(0,-3,0,.8)))
    @edge('PRIEST_SHADOW',cr)
    def f(s):
        """Heavy tentacles that coil round the frame, suckers out, eyes between the coils."""
        s.halo('#5c1880',28,.36); s.fog('#020103 #08040f #1a0c2c #40245e',reach=42,dens=1.0,turb=1.2,cell=58); s.rail(OGF,-6,14,2,9,bevel=10)
        def tc(p,g,i):
            q=[(-46,6),(-30,-16),(-8,-26),(14,-22),(26,-8),(14,2)]; p(taper(q,[13,19,20,17,12,7]),(OGF,OGD)[i%2],7)
            [p(circle(x,y,r),OGD if i%2==0 else OGF,1.4,shadow=.2,outline=.5) for x,y,r in ((-29,-12,3.6),(-17,-19,3.6),(-4,-21,3.4),(9,-18,3)) ]
        run(s,tc,57.3,n=3,corner=0); s.strand(OGD,7,6,4,5,vary=.35); s.rail(OGD,-6,-1.5,0,3,layer='front',bevel=2); run(s,lambda p,g,i:orb2(p.to(T(26,-12,0,.95))),114.6,'front',corner=0); run(s,lambda p,g,i:orb2(p.to(T(0,-4,0,.9))),172,'front',top=0,bottom=0,side=0)
        s.fog('#1c0630 #6c2890 #d088e8',reach=38,dens=.46,turb=1.4,cell=60,layer='mist',alpha=.32)
for _k,(_f,_c) in E_.items():
    _t,_w,_p,_q=TH[_k]; _w.wrap=_f
    if _c: _t.corner=_c
