"""Concept recipes for the three Priest specs, 2.0 look. Drawn with the addon's own tools, nothing is written into the project."""
from druid20 import *
for k in ('DISCIPLINE','HOLY'): STYLES['PRIEST_'+k].update(kind='mist',sigils=False,add=False)
IVW=Mat('#38332a #9a917c #e6decb #ffffff','cloth',.45,.4); IVD=Mat('#221d15 #6c6250 #b4a88e #f4ecd8','cloth',.5,.3); IVG=Mat('#3a2408 #9a6c20 #e0b450 #fff4c4','cloth',.6,.5)
HGOLD=Mat('#1c1003 #744e14 #c8963a #fff2b8','hammer',.6,1); LGT=emit('#d89428','#ffe08a','#ffffff'); MARB=Mat('#1c1a24 #625e70 #aca6b6 #f8f4fa','stone',.6,.45); MARD=Mat('#0a0a10 #2c2a38 #5c586c #b4aec4','stone',.7,.4); ROBE=Mat('#342e24 #948a76 #ddd4c0 #ffffff','cloth',.6,.3); INH=Mat('#0c0804 #30200c #6c4c1c #c89c4c','cloth',.8,.2)
SHF=Mat('#05020e #1c0a38 #442074 #9a66d8','cloth',.8,.35); SHD=Mat('#030108 #10061f #2a1248 #6a40a0','cloth',.8,.3); SHS=Mat('#0a0a14 #34344e #74749a #dcdcf8','brushed',.5,1); SHL=emit('#7416b0','#dc6cff','#fff0ff')
FLS=Mat('#05010a #220a34 #542270 #b878d0','leather',.9,.7); FLD=Mat('#020105 #12061e #301244 #743c90','leather',.9,.6); BONE=Mat('#2c2418 #8c7c5c #d4c6a0 #fffaea','grain',.5,.4); VGL=emit('#8c0c9c','#ff4cd4','#ffe4ff'); GUM=Mat('#160210 #4c0a34 #94245c #ec78a8','leather',.7,.8); BLK=Mat('#030207 #161026 #3a2c5a #a090d4','brushed',.6,1)
def fth(p,l,w,m,b=0):
    """A long, slim quill: narrow root, swept tip, pale shaft, a split in the vane."""
    w=min(w,l*.34); p(Shape([np.vstack([spline([(0,3),(-w*.2,-l*.08),(-w*.5+b*.2,-l*.3),(-w*.5+b*.55,-l*.68),(-w*.28+b*.9,-l*.9),(b*1.25,-l)]),spline([(b*1.25,-l),(w*.3+b*.95,-l*.84),(w*.42+b*.5,-l*.55),(w*.34,-l*.22),(0,3)])])]),m,4,eng=[[(0,-2),(b*.3,-l*.45),(b*1.05,-l*.92)]]+([[(b*.5-w*.5,-l*.66),(b*.4-w*.12,-l*.56)]] if l>46 else []),ewidth=.9,shadow=.7)
def pl(mats,l,w): return lambda p,g:fth(p,l*g.uniform(.74,1.12),w,mats[int(g.integers(len(mats)))],g.uniform(-5,5))
def aile(p,mats,l=120,a0=-10,a1=100,w=24,n=10,trim=None,sx=1):
    """A raised wing opening to +x: an arm with three rows of quills that sweep outward. Root at the origin."""
    k=l/120; arm=spline([(0,6),(6*sx,-26),(20*sx,-60),(42*sx,-86),(60*sx,-92)],n=12); arm=arm*k; N=len(arm); p=p.to(T(0,0,0))
    for row,(q,m,c,j0) in enumerate(((1,mats[0],n,.1),(.68,mats[1],n+1,.06),(.4,mats[2],n+2,.04))):
        for i in range(c):
            f=i/(c-1); o=arm[int((j0+(1-j0)*f)*(N-1))]; a=132-96*f**1.15; L=l*q*(.52+.34*math.sin(math.pi*min(1,.12+f*.62)))*(1.06 if row else 1)
            pp=p.to(T(o[0],o[1],0,1,sx=.5+.5*sx)).to(T(0,0,a)); fth(pp,L,(w-row*3)*(.8 if row==2 else .9),m,-7*(1-row*.3))
    p(taper([tuple(v) for v in arm[::4]],[15*k,17*k,14*k,10*k,5*k]),mats[1],5,eng=[[tuple(v) for v in arm[3:-4]]],ewidth=1); trim and p(taper([tuple(v) for v in arm[2:-2:4]],[3,4.2,2]),trim,2)
def rays(p,r,l,n,m,a0=0,a1=360,w=8):
    for i in range(n): a=a0+(i+.5)*(a1-a0)/n; p.to(T(*polar(a,r),a))(taper([(0,3),(0,-l*(1 if i%2 else .62))],[w,.8],smooth=False),m,3,eng=[[(0,0),(0,-l*.5)]],ewidth=1)
SLV=Mat('#12121c #565870 #a6a8c4 #ffffff','brushed',.45,1); MOON=emit('#a8a4e0','#ebe6ff','#ffffff'); SFW=Mat('#2c2c3c #8a8ca6 #d6d8ea #ffffff','cloth',.45,.45); SFD=Mat('#1a1a28 #5c5e78 #a4a6c0 #eceefa','cloth',.5,.4); SMAR=Mat('#161622 #565870 #a2a4bc #f6f6ff','stone',.5,.5)
# ---- Discipline
def eclipse(p,s=1,rim=True):
    """Light and shadow turning around each other, held by gold and silver."""
    p=p.to(T(s=s)); p.glow(circle(-14,0,26),'#d8d4ff',14,.4); p.glow(circle(14,0,26),'#a040e8',14,.45)
    if rim: rays(p,33,26,9,SLV,190,350,9); rays(p,33,26,9,SHS,10,170,9)
    p(band(28,38,180,360),SLV,4)(band(28,38,0,180),SHS,4)(circle(0,0,28),DARK,3,shadow=0)(circle(0,0,26),MOON,12,shadow=0)
    p(crescent(26,24,16,270),SHF,7,shadow=.8,eng=[spline([polar(a,24-9*math.sin(math.radians(a))) for a in range(28,153,12)]),spline([polar(a,25-4*math.sin(math.radians(a))) for a in range(40,141,12)])],ewidth=1)
    for a in (52,90,128): p(taper([polar(a,25),polar(a-7,15),polar(a-20,5+abs(a-90)*.08)],[6,3.4,.6]),SHF,2,shadow=.5)
    p(gem(17,27),DARK,2,shadow=.5)(poly((0,-12),(-7,0),(0,12)),SLV,3,shadow=0)(poly((0,-12),(7,0),(0,12)),SHL,3,shadow=0,outline=.4); p.glow(gem(9,16).tf(T(3,0)),'#d060ff',5,.4,False)
    for y,m in ((-38,SLV),(38,SHS)): p(gem(11,15).tf(T(0,y)),m,3)
def scales(p,s=1,w=50,d=30):
    """The balance: beam, chains and two pans, one with light and one with shadow. Origin at the pivot."""
    p=p.to(T(s=s)); p(taper([(-w,2),(-w*.5,-5),(0,2),(w*.5,-5),(w,2)],[4,7,10,7,4]),SLV,3,eng=[spline([(-w,1),(-w*.5,-5),(0,2),(w*.5,-5),(w,1)])],ewidth=1)
    for x,m,k in ((-w,MOON,SLV),(w,SHL,SHS)):
        for dx in (-15,0,15): p(taper([(x,2),(x+dx,d)],[1.7,1.7],smooth=False),k,1,shadow=.4)
        p.glow(circle(x,d-6,8),'#d8d4ff' if m is MOON else '#c050ff',9,.6,False); p(flame(24,15,2).tf(T(x,d+2)),m,4,shadow=0,outline=.5); p(Shape([np.array(spline([(x-19,d-1),(x-13,d+10),(x,d+14),(x+13,d+10),(x+19,d-1)]))]),k,4)(taper([(x-20,d-1),(x+20,d-1)],[4,4],smooth=False),k,2)(circle(x,2,3.6),k,2)
    p(circle(0,2,8),SLV,4)(circle(0,2,4.4),SHL,2.4,shadow=0)
def p_di(cv):
    c=Pen(cv,T()); cv.glow(circle(-40,0,110),'#9a94c8',30,.3); cv.glow(circle(40,0,110),'#6820b0',30,.4)
    for s,m in ((-1,(SFW,SFD,SFW)),(1,(SHF,SHD,SHF))):
        q=c.to(T(sx=s))
        for r,l,w,j,st in ((R+6,80,25,0,11),(R+8,58,22,1,11),(R+9,38,19,2,12)):
            for a in reversed(range(38,140,st)): fth(q.to(T(*polar(a,r),a-16)),l*(1.1-.004*abs(a-68)),w,m[j],-5)
    c(band(R,R+27,180,360),SMAR,11)(band(R,R+27,0,180),SHD,11)(band(R,R+7,180,360),SLV,3.4,shadow=.6)(band(R,R+7,0,180),SHS,3.4,shadow=.6)
    for ph,a,b in ((0,MOON,SHL),(180,SHL,MOON)):
        for x,m in ((range(180,361,3),a),(range(0,181,3),b)): c(taper([polar(t,R+16.5+4.6*math.sin(math.radians(t*8+ph))) for t in x],[3,3],smooth=False),m,1.4,shadow=.35,outline=.5)
    for a in (45,90,135): c.to(T(*polar(a,R+17)))(gem(13,18),SHS,3)(gem(7,11),SHL,2,shadow=0); c.to(T(*polar(-a,R+17)))(gem(13,18),SLV,3)(gem(7,11),MOON,2,shadow=0)
    scales(c.to(T(0,108)),.98,56,32); eclipse(c.to(T(0,-118)),1.12)
def c_di(p):
    aile(p.to(T(22,18,18)),(SHF,SHD,SHF),66,-14,80,17,8,SHS); aile(p.to(T(-22,18,-18,sx=-1)),(SFW,SFD,SFW),66,-14,80,17,8,SLV); eclipse(p.to(T(0,-4)),.86)
def cap_di(p,side):
    q=p.to(T(-64,14,0,.8)); aile(q.to(T(14,22,-4)),(SHF,SHD,SHF),112,0,0,22,8,SHS,.55); aile(q.to(T(-14,22,4,sx=-1)),(SFW,SFD,SFW),112,0,0,22,8,SLV,.62)
    q(taper([(0,20),(0,84)],[8,5],smooth=False),SLV,3); q(gem(13,22).tf(T(0,90)),SLV,4); scales(q.to(T(0,42)),.86,56,30); eclipse(q.to(T(0,2)),.92)
def w_di(s):
    s.halo('#8850d0',26,.28); s.fog('#04030a #120c24 #2c1c50 #6c50a4',reach=36,dens=.8,turb=1.1,cell=62)
    s.grow(pl((SHF,SHD),48,15),21,seed=4,n=3,spin=8,bottom=.75); s.grow(pl((SFW,SFD),40,13),28.7,seed=7,n=5,spin=9,bottom=.75)
    s.rail(MARD,-6,16,1.4,7,bevel=9); s.rail(SLV,-6,-1.5,0,3,layer='front',bevel=2)
    for m,h,ph in ((SLV,MOON,0),(SHF,SHL,math.pi)): s.strand(m,6,6,4.6,5,phase=ph,vary=.15); s.strand(h,1.9,6,4.6,5,phase=ph,shadow=0,outline=.3,vary=.2)
    i=[0]
    def gm(p,g): i[0]+=1; a=(SLV,MOON) if i[0]%2 else (SHS,SHL); p(gem(14,20),a[0],3)(gem(7.6,12),a[1],2,shadow=0)
    s.grow(gm,86,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#3c2468 #9068c8 #e4dcff',reach=34,dens=.42,turb=1.3,cell=68,layer='mist',alpha=.3)
def cr_di(p):
    fth(p.to(T(-2,3,-44)),30,11,SFW); fth(p.to(T(2,3,44)),30,11,SHF); p(gem(16,25).tf(T(0,-9)),SLV,4); p(poly((0,-17),(-5,-9),(0,-1)),MOON,2,shadow=0)(poly((0,-17),(5,-9),(0,-1)),SHL,2,shadow=0)
# ---- Holy
def sunc(p,r=10): rays(p,r*.7,r*1.1,8,HGOLD,-22.5,337.5,r*.5); p(circle(0,0,r),HGOLD,4)(circle(0,0,r*.6),LGT,4,shadow=.2)
def spirit(p,s=1,wings=True):
    """Spirit of Redemption: hooded angel in prayer. Hem at the origin, head at -104, halo to -150."""
    p=p.to(T(s=s)); p.glow(blob((0,-150),(-44,-100),(-30,-10),(30,-10),(44,-100)),'#ffc860',24,.36)
    if wings: both(p,lambda q:aile(q.to(T(17,-40,-4)),(IVW,IVD,IVW),116,0,0,22,8,HGOLD,.55))
    rays(p.to(T(0,-104)),33,17,20,HGOLD,-120,120,5.5); p(band(28,34).tf(T(0,-104)),HGOLD,3,eng=[[(math.sin(a)*29.4,-104-math.cos(a)*29.4),(math.sin(a+.12)*32.6,-104-math.cos(a+.12)*32.6)] for a in np.linspace(-2.2,2.2,26)],ewidth=1)
    p(blob((-14,-78),(-30,-66),(-27,-42),(-30,-18),(-47,16),(-34,24),(-24,17),(-12,26),(0,19),(12,26),(24,17),(34,24),(47,16),(30,-18),(27,-42),(30,-66),(14,-78)),ROBE,13,eng=[spline(q) for x in (-1,1) for q in ([(x*15,-30),(x*20,-6),(x*32,18)],[(x*11,-26),(x*13,-2),(x*18,19)],[(x*20,-34),(x*27,-10),(x*42,15)])],ewidth=1.1)
    p(taper([(0,-36),(0,-8),(0,20)],[10,10,15]),IVG,4,eng=[[(0,-30),(0,10)]]); q=p.to(T(0,8)); q(gem(8,13),LGT,2,shadow=.3)
    p(blob((0,-140),(-16,-131),(-25,-110),(-24,-88),(-16,-73),(0,-68),(16,-73),(24,-88),(25,-110),(16,-131)),ROBE,12,eng=[spline([(-4,-136),(-18,-116),(-19,-88)]),spline([(4,-136),(18,-116),(19,-88)])],ewidth=1.5)
    f=blob((0,-125),(-13,-114),(-15,-96),(-8,-79),(0,-74),(8,-79),(15,-96),(13,-114)); p(f,INH,5,shadow=0); p.glow(blob((0,-116),(-8,-100),(0,-82),(8,-100)),'#ffd878',7,.75,False)
    p(blob((-9.4,-101),(-6,-104),(-2.6,-100),(-6,-98.4)).sym(),LGT,1.2,shadow=0,outline=0); p(taper([(-15,-117),(0,-129),(15,-117)],[2.4,4.4,2.4]),HGOLD,2)
    both(p,lambda q:q(taper([(28,-60),(31,-38),(14,-37),(5,-54)],[17,18,14,8]),ROBE,7,eng=[spline([(25,-56),(26,-40),(13,-39)])],ewidth=1.3)(taper([(13,-37),(8,-46)],[11,10],smooth=False),HGOLD,3))
    p(blob((0,-75),(-5.4,-64),(-6,-50),(0,-45),(6,-50),(5.4,-64)),Mat('#4a3418 #b08c5c #ecd0a0 #fff8e0'),4,eng=[[(0,-73),(0,-47)]],ewidth=1.2); p.glow(circle(0,-76,6),'#ffe090',8,.7,False)
def p_ho(cv):
    c=Pen(cv,T()); cv.glow(circle(0,-10,124),'#d89830',34,.36)
    for r,l,w,m,st in ((R+4,92,27,IVW,10),(R+6,70,24,IVD,10),(R+8,48,21,IVW,11),(R+9,30,17,IVG,11)): both(c,lambda q:[fth(q.to(T(*polar(a,r),a-18+a*.03)),l*(1.12-.0042*abs(a-66)),w,m,-6) for a in reversed(range(34,146,st))])
    for a,l,m in ((214,44,IVD),(146,44,IVD),(202,54,IVW),(158,54,IVW)): fth(c.to(T(*polar(a,R+14),a)),l,20,m)
    base(cv,MARB,HGOLD,27); around(c,lambda p,g:p(taper([(-7,2),(0,-4),(7,2)],[1,3,1]),HGOLD,1.6,shadow=.5),range(0,360,15),R+17); around(c,lambda p,g:sunc(p,6),(52,90,128,232,270,308),R+17)
    q=c.to(T(0,116)); rays(q,16,20,14,HGOLD,60,300,7); q(gem(34,46),HGOLD,6)(gem(23,33),LGT,8); q.glow(gem(23,33),'#ffd878',9,.45,False); spirit(c.to(T(0,-105)),.66,False)
def c_ho(p): both(p,lambda q:aile(q.to(T(18,20,12)),(IVW,IVD,IVW),78,-14,84,18,9,HGOLD)); spirit(p.to(T(0,42)),.68,False)
def cap_ho(p,side):
    q=p.to(T(-64,58,0,.84)); both(q,lambda z:[fth(z.to(T(14,2,a)),l,17,m) for a,l,m in ((158,42,IVD),(134,48,IVW))]); spirit(q,1.0)
def w_ho(s):
    s.halo('#c88c28',26,.3); s.fog('#0a0704 #241a0c #5c4420 #b8924c',reach=34,dens=.62,turb=1.1,cell=62,alpha=.8)
    s.grow(pl((IVW,IVD),54,16),17,seed=3,n=3,spin=9,bottom=.75); s.grow(pl((IVG,IVW),30,11),28.7,seed=6,n=5,spin=10,bottom=.8)
    s.rail(MARD,-6,16,1.4,7,bevel=9); s.rail(HGOLD,-6,-1.5,0,3,layer='front',bevel=2); s.strand(HGOLD,5.6,6,4.6,6,vary=.15); s.strand(HGOLD,5.6,6,4.6,6,phase=math.pi,vary=.15); s.strand(LGT,1.6,6,4.6,6,shadow=0,outline=.3,vary=.3)
    s.grow(lambda p,g:sunc(p,8),86,layer='front',seed=9,n=6,spin=0,jitter=0,size=(1,1)); s.fog('#5c3c10 #d09c40 #fff4d0',reach=34,dens=.42,turb=1.3,cell=68,layer='mist',alpha=.3)
def cr_ho(p):
    for a,m in ((-52,IVD),(52,IVD),(-24,IVW),(24,IVW)): fth(p.to(T(0,4,a)),30,11,m)
    sunc(p.to(T(0,-2)),7.5)
# ---- Shadow
def peep(p,r=7):
    """One of the many small eyes."""
    p(circle(0,0,r),FLS,r*.6)(circle(0,0,r*.66),BONE,r*.4,shadow=0)(circle(0,0,r*.46),VGL,r*.3,shadow=0,outline=.4)(blob((0,-r*.42),(-r*.13,0),(0,r*.42),(r*.13,0)),DARK,.8,shadow=0)
def tent(p,pts,w=20,m=FLS,suck=True,side=1):
    """A tentacle: thick root, curling tip, pale suckers on the inside."""
    c=spline(pts,n=16); n=len(c); W=lambda t:w*(1-t)**.75+1.4; p(taper(c,[W(t) for t in np.linspace(0,1,14)],smooth=False),m,w*.42,eng=[[tuple(c[i]+np.array([-side*W(i/n)*.5,0])),tuple(c[i]+np.array([side*W(i/n)*.1,-W(i/n)*.12]))] for i in range(4,int(n*.8),4)],ewidth=1)
    if suck:
        for i in range(5,int(n*.84),5):
            v=c[min(i+1,n-1)]-c[i-1]; v=v/max(np.hypot(*v),1e-6); k=W(i/n); o=c[i]+np.array([-v[1],v[0]])*k*.26*side; p(circle(*o,k*.15),GUM,1.6,shadow=.3)(circle(*o,k*.07),VGL,.8,shadow=0,outline=0)
def writhe(l=60,w=17):
    def f(p,g):
        b=int(g.choice([-1,1])); k=l*g.uniform(.75,1.15); tent(p,[(0,9),(b*9,-k*.26),(-b*3,-k*.56),(b*11,-k*.86),(b*25,-k*.84),(b*24,-k*.66)],w,FLS if g.random()<.6 else FLD,True,b)
    return f
def maw(p,s=1):
    """The mouth of an old god: rings of teeth around a glowing throat, eyes scattered in the flesh. About 120 px wide."""
    p=p.to(T(s=s)); g=np.random.default_rng(6); p.glow(circle(0,0,50),'#a01cb8',20,.4)
    p(blob(*[polar(a,(56 if i%2 else 50)+g.uniform(-3,3)) for i,a in enumerate(range(0,360,24))]),FLS,18,eng=[spline([polar(a,37),polar(a+5,46),polar(a+2,54)]) for a in range(0,360,12)],ewidth=1.5)
    al=lambda w,h:blob((-w,-4),(-w*.6,-h*.72),(0,-h),(w*.6,-h*.72),(w,-4),(w*.6,h*.8),(0,h*1.06),(-w*.6,h*.8))
    p(al(47,33),GUM,7,eng=[al(43,29).polys[0]],ewidth=1.2)(al(40,26),Mat('#020004 #0c0412 #2a0c30 #5c2460','leather',.8,.3),14,shadow=.6); p.glow(blob((-22,0),(0,-9),(22,0),(0,10)),'#d830c8',12,.85,False); p(blob((-13,1),(0,-4),(13,1),(0,6)),VGL,4,shadow=0,outline=0)
    for up in (1,-1):   # two jaws of uneven fangs that close into each other
        for i in range(9):
            x=-34+i*8.5+(0 if up>0 else 3.4); e=1-(x/43)**2; y=-up*(5+24*max(e,0)**.62)+(0 if up>0 else 1); k=(9+15*max(e,0)**.5)*(1.18 if i%3==1 else .8)*g.uniform(.92,1.08)
            p.to(T(x,y,(180 if up>0 else 0)+x*-.35*up))(taper([(0,3),(g.uniform(-1.5,1.5),-k*.5),(0,-k)],[7.6,5.2,.7]),BONE,3,shadow=.8,eng=[[(-.8,1),(-.4,-k*.6)]],ewidth=.8)
    for a,r,k in ((-62,49,8),(-38,50,5.5),(58,49,8.5),(33,51,5),(94,48,5.5),(-98,49,6.5),(140,48,7),(-146,49,5.5),(172,50,5)): peep(p.to(T(*polar(a,r))),k)
def xal(p,s=1):
    """Xal'atath, Blade of the Black Empire. Pommel below, guard at the origin, point 128 px up."""
    p=p.to(T(s=s)); p.glow(taper([(0,0),(0,-118)],[20,5]),'#b430d8',14,.5)
    p(taper([(0,4),(1,40)],[10,8],smooth=False),FLD,4,eng=[[(-5,8+i*6),(5,11+i*6)] for i in range(5)],ewidth=1.2); p(circle(1,44,7),BLK,4)(circle(1,44,3.6),VGL,2.4,shadow=0)
    L=[(-9,0),(-15,-18),(-8,-34),(-16,-54),(-8,-74),(-12,-92),(0,-130)]; Rr=[(0,-130),(9,-96),(13,-80),(7,-62),(15,-40),(9,-22),(10,0)]
    p(Shape([np.vstack([spline(L),spline(Rr)])]),BLK,8,eng=[spline([(0,-4),(-3,-30),(1,-60),(-1,-92),(0,-120)])],ewidth=1.6); p(taper([(0,-10),(-3,-32),(1,-60),(-1,-88),(0,-112)],[1,4,3,3,.6]),VGL,1.6,shadow=0,outline=.4); p.glow(taper([(0,-10),(-3,-32),(1,-60),(0,-108)],[4,6,5,1]),'#ff50e0',6,.6,False)
    for y,d in ((-24,1),(-47,-1),(-68,1)): p(taper([(d*2,y),(d*8,y-7)],[2,.8],smooth=False),VGL,.9,shadow=0,outline=.3)
    both(p,lambda q:(q(taper([(4,2),(20,2),(34,-10),(36,-28),(26,-36)],[13,12,9,6,1]),BLK,5,eng=[spline([(6,1),(20,1),(33,-12)])],ewidth=1.1),q(taper([(16,5),(28,12),(36,10)],[7,5,1]),BLK,3))); peep(p.to(T(0,1)),9.5)
def p_sh(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,122),'#7c1c98',34,.4)
    for a,l,b in ((30,84,1),(54,96,-1),(80,102,1),(106,96,1),(130,90,-1),(154,74,1)): both(c,lambda q:tent(q.to(T(*polar(a,R+15),a)),[(0,8),(b*12,-l*.25),(-b*4,-l*.52),(b*12,-l*.8),(b*29,-l*.82),(b*29,-l*.6),(b*19,-l*.62)],27,FLS,True,b))
    for a,l,b in ((42,46,-1),(67,54,1),(93,56,-1),(118,50,1)): both(c,lambda q:tent(q.to(T(*polar(a,R+14),a)),[(0,8),(b*8,-l*.3),(-b*3,-l*.62),(b*9,-l)],17,FLD,False,b))
    base(cv,FLS,BLK,29); around(c,lambda p,g:p(taper([(-5,-9),(3,0),(-4,9)],[1,3.4,1]),FLD,1.6,shadow=.5),range(5,360,10),R+18)
    for a,k in ((36,6),(52,8.5),(78,6.5),(100,9),(124,6.5),(144,8)): both(c,lambda q:peep(q.to(T(*polar(a,R+18))),k))
    maw(c.to(T(0,112)),.58); xal(c.to(T(0,-122)),.66); both(c,lambda q:tent(q.to(T(30,-92,-20)),[(0,10),(-4,-12),(-19,-22),(-28,-12),(-22,-5)],13,FLS,True,-1))
def c_sh(p):
    both(p,lambda q:[tent(q.to(T(16+i*13,26,16+i*24)),[(0,8),(b*8,-l*.3),(-b*3,-l*.58),(b*10,-l*.9),(b*22,-l*.84),(b*20,-l*.66)],17,FLS,True,b) for i,(l,b) in enumerate(((66,1),(58,-1),(48,1)))]); xal(p.to(T(0,14)),.62); maw(p.to(T(0,30)),.5)
def cap_sh(p,side):
    q=p.to(T(-60,34,0,.86))
    for x,a,l,b in ((-34,-46,104,-1),(34,46,104,1),(-20,-22,112,1),(20,22,112,-1),(-44,-84,66,1),(44,84,66,-1),(-34,-128,52,-1),(34,128,52,1),(-12,-164,50,1),(14,166,54,-1)): tent(q.to(T(x*.7,-4 if abs(a)<100 else 14,a)),[(0,10),(b*11,-l*.25),(-b*5,-l*.52),(b*11,-l*.82),(b*27,-l*.84),(b*27,-l*.63),(b*17,-l*.65)],23,FLS if abs(x)!=34 else FLD,True,b)
    xal(q.to(T(0,-38)),.86); maw(q,.92)
def w_sh(s):
    s.halo('#7c1898',26,.32); s.fog('#020103 #0a0414 #1e0a32 #4c2470',reach=40,dens=.95,turb=1.2,cell=58)
    s.grow(writhe(52,16),43,seed=4,n=4,spin=12,bottom=.7); s.grow(lambda p,g:p(taper([(0,6),(3,-9),(0,-23)],[10,7,.8]),BONE,3,eng=[[(0,2),(1,-14)]],ewidth=1),43,seed=8,n=6,spin=14,bottom=.8)
    s.rail(FLS,-6,16,3,9,bevel=10); s.strand(FLD,8,6,5,5,vary=.3); s.strand(VGL,1.8,6,5,5,shadow=0,outline=.4,vary=.5); s.rail(BLK,-6,-1.5,0,3,layer='front',bevel=2)
    s.grow(lambda p,g:peep(p,g.uniform(6,9)),57.3,layer='front',seed=9,n=6,spin=0,jitter=.3,size=(1,1)); s.fog('#2c0440 #a024b0 #ff9cec',reach=36,dens=.45,turb=1.4,cell=60,layer='mist',alpha=.32)
def cr_sh(p):
    for b in (-1,1): tent(p.to(T(0,5,b*34)),[(0,4),(b*5,-10),(b*2,-20),(b*11,-28),(b*17,-22)],11,FLS,False,b)
    p(taper([(0,4),(1,-12),(0,-29)],[9,7,.8]),BONE,3); peep(p.to(T(0,-1)),7.5)
def em_di(p): eclipse(p.to(T(0,-25,0,.54)))
def em_ho(p): spirit(p.to(T(0,0,0,.36)))
def em_sh(p): xal(p.to(T(0,-18,0,.3))); maw(p.to(T(0,-16,0,.34)))
TH={
 'PRIEST_DISCIPLINE':(Theme('PRIEST','DISCIPLINE','Discipline',C('#6c50a8','#8c8eaa','#ecd8ff','#fbf8ff'),MARD,MARD,SLV,Y,'#b48cf0',lambda t:4.2,cr_di,em_di,46),Wrap(w_di,cap_di,lambda s:None,MARD),p_di,c_di),
 'PRIEST_HOLY':(Theme('PRIEST','HOLY','Holy',C('#b08838','#8c7c5c','#ffdc8c','#fffaec'),MARD,MARD,HGOLD,Y,'#e8bc5c',lambda t:4.2,cr_ho,em_ho,47),Wrap(w_ho,cap_ho,lambda s:None,MARD),p_ho,c_ho),
 'PRIEST_SHADOW':(Theme('PRIEST','SHADOW','Shadow',C('#542270','#443460','#f070e0','#fceeff'),FLS,FLS,BLK,Y,'#c840d0',lambda t:4.6+1.2*math.sin(t*math.pi/13),cr_sh,em_sh,46),Wrap(w_sh,cap_sh,lambda s:None,FLS),p_sh,c_sh)}
exec(open(__file__.replace('priest20.py','disc2.py'),encoding='utf-8').read())
exec(open(__file__.replace('priest20.py','holy2.py'),encoding='utf-8').read())
exec(open(__file__.replace('priest20.py','shadow2.py'),encoding='utf-8').read())
