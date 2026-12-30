"""Concept recipes for the three Rogue specs, 2.0 look, second round with the detail of the later classes.
Lore: Assassination = Anguish and Sorrow, the Kingslayers of Garona, and the crown of King Llane; Combat = Fate and Fortune, the cursed
Dreadblades, and an undead pirate admiral; Subtlety = the Fangs of the Devourer and an assassin made of smoke. The shapes are my own."""
from hunter20 import *
for k in ('ASSASSINATION','COMBAT','SUBTLETY'): STYLES['ROGUE_'+k].update(sigils=False,add=False)
# ---- Assassination
BKS=Mat('#040606 #161c1c #38423f #90a49c','hammer',.6,.9); BLE_=Mat('#0a1a14 #3c6c58 #8cc4a8 #f0fff4','brushed',.6,1); BLL=Mat('#030404 #131816 #2c3631 #708078','leather',.9,.4); OLG=Mat('#160b02 #60400f #b88a34 #ffe8a0','hammer',.7,1); VLV=Mat('#0c0214 #2c0c40 #5c2478 #b078d0','cloth',.8,.2); SAP=emit('#0c3c9c','#3c8cff','#d8f0ff')
TOX=emit('#2c7c08','#90ec20','#f0ffb0'); TOD=emit('#0c3404','#348010','#90d838'); TX_=(TOD,emit('#2c7c08','#6cc818','#c8f880'),TOX)
def kdag(p,l=150,w=30,g=1):
    """A Kingslayer: barbed dark blade with a bright edge, venom in the fuller, winged golden guard. Tip up, guard at the origin, grip 62 down."""
    H=[(-.36,2),(-.5,-.12*l),(-1.02,-.2*l),(-.6,-.27*l),(-.46,-.38*l),(-.78,-.5*l),(-.5,-.56*l),(-.52,-.74*l)]; S=lambda k,i:poly(*[(x*w*k,y+i) for x,y in H],(0,-l+i*1.6),*[(-x*w*k,y+i) for x,y in H[::-1]])
    p.glow(taper([(0,0),(0,-l)],[w,w*.5]),'#78e018',11,.4); p(S(1,0),BLE_,6); p(poly((-w*.27,2),(-w*.34,-l*.3),(-w*.3,-l*.6),(0,-l*.9),(w*.3,-l*.6),(w*.34,-l*.3),(w*.27,2)),BKS,3.4,shadow=.2,outline=.7)
    p(taper([(0,-6),(0,-l*.4),(0,-l*.8)],[w*.2,w*.16,.6],smooth=False),TOX,1.6,shadow=0,outline=.6)
    for f in (.16,.3,.44,.58): p(taper([(-w*.2,-l*f+4),(0,-l*f-3),(w*.2,-l*f+4)],[.6,2.6,.6],smooth=False),TOX,1,shadow=0,outline=.3)
    p=p.to(T(s=g)); p(poly((-6,4),(-7,48),(7,48),(6,4)),LTH,4.4,eng=[[(-8,y),(8,y+6)] for y in range(8,46,7)],ewidth=1.4)
    both(p,lambda q:(q(taper([(0,-1),(18,1),(34,-8),(42,-24),(36,-34)],[15,12,9,6,1]),OLG,5,eng=[spline([(8,0),(22,-1),(35,-13)])],ewidth=1.2),q(taper([(8,4),(20,11),(27,20)],[8,6,1]),OLG,3.4)))
    p(circle(0,0,10.5),OLG,5)(circle(0,0,6.2),TOX,4,shadow=.2); both(p,lambda q:q(taper([(4,46),(12,54),(7,66)],[7,6,1]),OLG,3)); p(circle(0,54,7),TOX,4,shadow=.4)
def king(p,s=1,back=False,seed=0):
    """The crown of King Llane: five lilies, sapphires, velvet inside, split where the blades went in. 130 wide, band at the origin."""
    p=p.to(T(s=s))
    if back:
        p(blob((-60,-4),(-56,-20),(0,-31),(56,-20),(60,-4),(0,4)),VLV,8); [p.to(T(x,-22-(1-abs(x)/44)*6,x*.3))(poly((-8,6),(-5,-12),(0,-26),(5,-12),(8,6)),BRZ,4,shadow=.3) for x in (-38,-13,13,38)]; return
    for x,h,a in ((-55,44,-13),(-29,54,-6),(0,64,0),(29,54,6),(55,44,13)):
        q=p.to(T(x,-6+abs(x)*-.04,a)); q(poly((-13,8),(-7,-h*.4),(7,-h*.4),(13,8)),OLG,5); both(q,lambda z:z(taper([(2,-h*.42),(11,-h*.5),(15,-h*.68),(8,-h*.74)],[7,7,5,1]),OLG,3.4)); q(lens(h*.6,15,-h*.4),OLG,5,eng=[[(0,-h*.48),(0,-h*.86)]],ewidth=1.1); q(circle(0,-h*.42,4.4),SAP,2.6,shadow=.3); q(circle(0,-h-3,4),OLG,3)
    A=np.linspace(-1,1,13); B=lambda o:[(62*t,o+9*(1-t*t)) for t in A]; p(taper(B(-2),[24]*13),OLG,6); p(taper(B(-12),[6]*13),OLG,2.6,shadow=.5); p(taper(B(9),[7]*13),OLG,2.8,shadow=.5)
    for x in (-46,-24,24,46): y=-2+9*(1-(x/62)**2); p(gem(15,17).tf(T(x,y)),OLG,3)(gem(10,12).tf(T(x,y)),SAP,3,shadow=.2)
    for x in (-35,-12,12,35): p(circle(x,-1+9*(1-(x/62)**2),2.6),PRL,1.6,shadow=.3)
    p(taper([(-3,-22),(4,-10),(-4,0),(5,9),(-1,20)],[7,5,6,4,2],smooth=False),DARK,1,shadow=0,outline=.3); p(taper([(-4,0),(-13,5),(-16,12)],[3,2,.6],smooth=False),DARK,1,shadow=0,outline=0); p(taper([(4,-10),(13,-7)],[2.6,.6],smooth=False),DARK,1,shadow=0,outline=0)
def ooze(p,x,y,l,w=8):
    """Thick venom running down."""
    p.glow(taper([(x,y),(x,y+l)],[w,w],smooth=False),'#80e018',9,.45); p(taper([(x,y-4),(x+.6,y+l*.3),(x,y+l*.7),(x,y+l)],[w*1.5,w*.6,w*.5,w*1.15]),TOX,3,outline=.7); p(circle(x,y+l,w*.62),TOX,3,shadow=0,outline=0)
def slain2(p,l=170,s=1,up=1):
    """Both daggers driven through the crown."""
    p=p.to(T(s=s)); king(p.to(T(0,16)),1,True); both(p,lambda q:kdag(q.to(T(43,-74*up,204)),l,21,.74)); king(p.to(T(0,16)),1); [ooze(p,x,y,h,7.5) for x,y,h in ((-36,32,26),(-9,36,40),(27,34,20))]
def p_as(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#58b818',30,.34); both(c,lambda q:kdag(q.to(T(119,34,9)),160,29,.92))
    for i,a in enumerate(range(36,325,16)): c.to(T(*polar(a,R+20),a+(5,-5)[i%2]))(poly((-9,6),(-8,-12),(0,-(32,24)[i%2]),(8,-12),(9,6)),(BLE_,BKS)[i%2],4,eng=[[(0,0),(0,-18)]],ewidth=1.2)
    c(band(R,R+27),BLL,11)(band(R,R+6),OLG,3.2,shadow=.5)(band(R+22,R+27),OLG,2.6,shadow=.4)
    for a in range(20,341,11): q=c.to(T(*polar(a,R+14),a)); [q(taper([(-5*z,-6),(5*z,6)],[2.8,2.8],smooth=False),BLE_,1.3,shadow=.5,outline=.6) for z in (1,-1)]
    flow(c,[polar(a,R+26+8*math.sin(a*.09)) for a in range(118,243,12)],17,TX_,'#78e018'); [ooze(c,x,y,h,8) for x,y,h in ((-44,112,24),(-19,122,40),(24,120,26),(50,108,34))]
    q=c.to(T(0,R+24)); q(gem(34,42),OLG,6)(gem(22,29),TOX,6,shadow=.2); q.glow(gem(14,20),'#90f020',11,.6,False)
    king(c.to(T(0,-104)),.86,True); kdag(c.to(T(0,-172,180)),66,24,.62); king(c.to(T(0,-104)),.86)
def c_as(p): both(p,lambda q:kdag(q.to(T(34,16,48)),84,20,.6)); king(p.to(T(0,12)),.74,True); king(p.to(T(0,12)),.74)
def cap_as(p,side):
    q=p.to(T(-60,6,0,.94)); q.glow(circle(0,0,70),'#70d018',26,.28); slain2(q.to(T(0,-4)),196,1.04)
def w_as(s):
    s.halo('#4c9c14',24,.3); s.fog('#0c2806 #2f6c10 #86c840',reach=34,dens=.4,turb=1.4,cell=62,layer='mist',alpha=.26); s.fog('#010201 #0a1408 #1c3414 #4c7c30',reach=32,dens=.7,turb=1.2,cell=54,alpha=.6); k=[0]
    def bl(p,g): k[0]+=1; b=k[0]%2; p(poly((-9,6),(-10,-10),(-15,-15),(-7,-20),(0,-(38,28)[b]),(7,-20),(15,-15),(10,-10),(9,6)),(BLE_,BKS)[b],4,eng=[[(0,2),(0,-24)]],ewidth=1.2)
    s.grow(bl,34.5,seed=3,n=8,spin=0,jitter=0,size=(1,1),bottom=.85); s.rail(BLL,-8,16,0,8,bevel=9); s.rail(OLG,-7.8,-3.8,0,3,layer='front',bevel=2.6)
    s.grow(lambda p,g:[p(taper([(-6*z,-4),(6*z,11)],[3,3],smooth=False),BLE_,1.4,shadow=.5,outline=.6) for z in (1,-1)],21.5,layer='front',seed=9,n=4,spin=0,jitter=0,size=(1,1))
    s.drips(TOX,86,(12,32),7,top=False); s.grow(lambda p,g:(p.to(T(0,3))(gem(19,22),OLG,4)(gem(11,14),TOX,3,shadow=.2),p.glow(gem(8,10).tf(T(0,3)),'#90f020',9,.5,False)),172,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1))
def cr_as(p): both(p,lambda q:q.to(T(6,0,42))(poly((-6,4),(-5,-12),(0,-29),(5,-12),(6,4)),BLE_,3.4,eng=[[(0,0),(0,-20)]])); p(poly((-8,4),(-7,-14),(0,-38),(7,-14),(8,4)),BLE_,4,eng=[[(0,0),(0,-28)]]); p(circle(0,0,10),OLG,4)(circle(0,0,5.6),TOX,3,shadow=.2)
def em_as(p): q=p.to(T(0,-14,0,.46)); slain2(q,120,1,.9)
# ---- Combat
OAK=Mat('#0a0401 #361b0a #6c4020 #b88450','grain',1.2,.3); GDB=Mat('#1a0e02 #74500f #cc9c38 #fff0b0','hammer',.5,1); CRM=Mat('#160204 #5c0c12 #a82428 #f08874','cloth',1,.25); HAT=Mat('#05060a #181c28 #363e54 #7c8cac','leather',.8,.35); ROP2=Mat('#1c1206 #6a4c22 #b08c50 #ecd8a0','cloth',.8,.25); CUT=Mat('#10141a #5c6874 #b4c0cc #ffffff','brushed',.6,1); CUD=Mat('#080a0e #2a3038 #5c6670 #c0ccd8','hammer',.6,.9)
CUR=emit('#a01008','#ff4c20','#ffe0a0'); PBN=Mat('#241808 #8c7448 #d4bc88 #fff8e0','stone',.6,.35); PBD=Mat('#180e04 #6c5530 #b09460 #ecd8a8','stone',.6,.3)
def dread(p,l=170,s=1):
    """One of the Dreadblades: a broad cursed cutlass, burning runes, golden basket. Tip up, guard at the origin, curves to +x."""
    p=p.to(T(s=s)); b=spline([(-11,2),(-17,-l*.36),(-7,-l*.74),(30,-l)],n=16); e=spline([(30,-l),(31,-l*.76),(20,-l*.42),(12,2)],n=16); p.glow(taper([(0,0),(2,-l*.6),(24,-l)],[16,18,4]),'#ff5018',12,.35)
    p(Shape([np.vstack([b,e])]),CUD,8); p(Shape([np.vstack([spline([(30,-l),(31,-l*.76),(20,-l*.42),(12,2)],n=16),spline([(4,2),(8,-l*.42),(17,-l*.76),(30,-l)],n=16)])]),CUT,4,shadow=.2,outline=.6)
    for f in (.36,.6,.78): i=int(f*(len(b)-1)); p(poly((b[i][0]-1,b[i][1]+6),(b[i][0]-8,b[i][1]-3),(b[i][0]+4,b[i][1]-7)),CUD,2.6,shadow=.4)
    for f,a in ((.14,2),(.27,2),(.4,5),(.53,9),(.66,14)): q=p.to(T(-5+26*max(f-.3,0)**1.6,-l*f,a)); q(taper([(-4,6),(3,0),(-3,-6)],[1,2.8,1],smooth=False),CUR,1,shadow=0,outline=.4); q.glow(circle(0,0,3),'#ff6020',6,.5,False)
    p(poly((-6,2),(-7,46),(7,46),(6,2)),CRM,4,eng=[[(-7,y),(7,y+6)] for y in range(6,44,7)],ewidth=1.3)
    p(taper([(-14,-2),(-30,10),(-32,30),(-20,46),(-2,50)],[14,13,12,10,7]),GDB,5,eng=[spline([(-18,2),(-29,14),(-27,34),(-14,46)])],ewidth=1.4); p(taper([(-7,4),(-19,16),(-19,30),(-8,44)],[6,6,6,4]),GDB,3); p(taper([(-26,-3),(0,2),(20,0),(32,-9)],[9,13,9,3]),GDB,5); p(circle(0,0,6),CUR,3,shadow=.3); p(circle(0,53,9),GDB,6)(circle(0,53,4),CUR,2,shadow=0)
def wheel(p,r,ln=34,n=10,skip=()):
    for i in range(n):
        a=i*360/n
        if i in skip: continue
        p.to(T(*polar(a,r),a))(taper([(0,4),(0,-ln*.3),(0,-ln*.62),(0,-ln*.86),(0,-ln)],[9,7,14,9,5]),OAK,5,eng=[[(-6,-ln*.24),(6,-ln*.24)],[(-5,-ln*.8),(5,-ln*.8)]],ewidth=1.4)(circle(0,-ln*.1,6),GDB,3)
    p(band(r-13,r+7),OAK,8,eng=[[polar(a,r-12),polar(a,r+6)] for a in range(18,360,36)],ewidth=1.8)(band(r+3,r+7),GDB,2.6)(band(r-13,r-9),GDB,2.6)
def money(p,x,y,r=12,a=0):
    q=p.to(T(x,y,a,1,sy=.94)); q(circle(0,0,r),GDB,4)(band(r*.68,r*.8),GDB,1.4,shadow=.3,outline=.4); q(blob((0,-r*.45),(-r*.35,-r*.1),(-r*.18,r*.3),(r*.18,r*.3),(r*.35,-r*.1)),GDB,2,shadow=.3,outline=.5)
def admiral(p,s=1,plm=True,hair=True):
    """The dread admiral: a weathered skull, burning eyes, red bandana with knotted tails, great hat with gold braid and plume."""
    p=p.to(T(s=s)); 
    if hair: both(p,lambda q:[q.to(T(x,y,a))(taper([(0,-6),(b,l*.5),(b*.3,l)],[13,10,1]),CRM,4,eng=[spline([(0,0),(b*.8,l*.5),(b*.3,l*.86)])],ewidth=1.2) for x,y,a,l,b in ((44,-18,-24,60,8),(38,-12,-10,66,-6))])
    if plm: q=p.to(T(38,-58,46)); [q.to(T(0,i*2,a))(feather(l,18),CRM,4,eng=[[(0,-3),(0,-l*.85)]],ewidth=1.1) for i,(a,l) in enumerate(((26,62),(10,74),(-8,70)))]
    bigskull(p.to(T(0,6)),1,PBN,PBD,CUR,'#ff4010',True,6); both(p,lambda q:q(taper([(26,-34+6),(14,-26+6)],[1,1]),DARK,1,shadow=0,outline=0))
    p(poly((8,43),(12,43),(12.4,52),(7.8,52)),GDB,1.6,shadow=.3,outline=.5); p(taper([(-39,22),(-46,30),(-40,39),(-33,31),(-39,22)],[3.6]*5),GDB,1.8)
    A=np.linspace(-1,1,13); p(taper([(46*t,-22-10*(1-t*t)) for t in A],[17]*13),CRM,5,eng=[[(46*t,-25-10*(1-t*t)) for t in A],[(46*t,-18-10*(1-t*t)) for t in A]],ewidth=1.2)
    p(blob((-34,-40),(-30,-78),(0,-90),(30,-78),(34,-40)),HAT,10)
    top=spline([(92,-52),(66,-60),(46,-74),(22,-66),(0,-56),(-22,-66),(-46,-74),(-66,-60),(-92,-52)],n=8); p(Shape([np.vstack([spline([(-92,-52),(-62,-34),(-30,-31),(0,-38),(30,-31),(62,-34),(92,-52)],n=8),top])]),HAT,9,shadow=.8,eng=[spline([(-74,-48),(-40,-42),(0,-46),(40,-42),(74,-48)])],ewidth=1.5)
    p(taper([tuple(v) for v in top[::3]],[4.6]*len(top[::3])),GDB,2.4,shadow=.4); p.to(T(0,-50))(circle(0,0,11),GDB,4)(circle(0,0,6),CUR,3,shadow=.2)
def sail(p,l,w,m=None):
    """A torn strip of red sail, hanging tip up from the rail."""
    p(poly((-w*.5,4),(-w*.46,-l*.6),(-w*.3,-l),(-w*.16,-l*.62),(w*.02,-l*.86),(w*.18,-l*.5),(w*.36,-l*.74),(w*.5,4)),m or CRM,4,eng=[[(-w*.26,0),(-w*.3,-l*.7)],[(w*.12,0),(w*.06,-l*.6)]],ewidth=1.3)
def p_co(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,130),'#e08020',28,.32); wheel(c,R+26,40,14,(0,1,13,6,7,8)); both(c,lambda q:dread(q.to(T(118,44,2)),166,.98))
    c(band(R,R+30),OAK,11,eng=[[polar(a,R+7),polar(a,R+29)] for a in range(12,360,24)],ewidth=1.8)(band(R,R+6),GDB,3.2,shadow=.5)
    for a in range(0,360,8): c(taper([polar(a,R+13),polar(a+7,R+23)],[8.4,8.4],smooth=False),ROP2,2.6,shadow=.5,outline=.7)
    for a in range(24,337,24): c(circle(*polar(a,R+18),5),GDB,3)
    for i,(x,y) in enumerate(((-54,104),(54,104),(-36,116),(36,116),(-18,112),(18,112),(0,110),(-46,122),(46,122),(-27,130),(27,130),(-9,128),(10,129),(-18,142),(18,142),(0,143))): money(c,x,y,12.5,i*37)
    q=c.to(T(0,120)); q(gem(22,27),GDB,5)(gem(14,18),CUR,4,shadow=.2); admiral(c.to(T(0,-128)),.7,True,False)
def c_co(p): both(p,lambda q:dread(q.to(T(24,28,58)),104,.8)); admiral(p.to(T(0,-4)),.6,False,False)
def cap_co(p,side):
    q=p.to(T(-52,4,0,.86)); q.glow(circle(0,0,70),'#e07818',26,.24); wheel(q.to(T(0,14)),56,28,12); dread(q.to(T(-54,86,31)),214,1); dread(q.to(T(54,86,-31,1,sx=-1)),214,1); admiral(q.to(T(0,8)),.98,False)
    for i,(x,y) in enumerate(((-24,82),(24,82),(0,78),(-12,92),(13,93),(0,104))): money(q,x,y,12.5,i*50)
def w_co(s):
    s.halo('#c86c14',24,.24); s.fog('#2c1c0c #70502c #d8b880',reach=34,dens=.36,turb=1.5,cell=58,layer='mist',alpha=.2); s.fog('#080402 #241408 #5c3818 #b88448',reach=30,dens=.5,turb=1.4,cell=54,alpha=.45)
    s.grow(lambda p,g:sail(p,g.uniform(26,36),40),43,seed=6,n=6,spin=3,jitter=.1,top=.8,bottom=1.1)
    def pin(p,g): p(taper([(0,4),(0,-12),(0,-24),(0,-33),(0,-39)],[10,8,15,10,5]),OAK,5,eng=[[(-6,-9),(6,-9)],[(-5,-31),(5,-31)]],ewidth=1.4)(circle(0,-2,7),GDB,3)
    s.grow(pin,172,seed=2,n=5,spin=0,jitter=0,size=(1,1),bottom=.8); s.rail(OAK,-8,17,0,8,bevel=9); s.rail(GDB,-7.8,-3.8,0,3,layer='front',bevel=2.6)
    s.grow(lambda p,g:p(taper([(-5,0),(4,11)],[8.4,8.4],smooth=False),ROP2,2.6,shadow=.5,outline=.7),8.6,layer='front',seed=3,n=4,spin=0,jitter=0,size=(1,1)); s.grow(lambda p,g:money(p,0,5,9.5,g.uniform(-30,30)),86,layer='front',seed=5,n=6,spin=0,jitter=0,size=(1,1))
def cr_co(p): p.to(T(0,-3))(taper([(0,4),(0,-12),(0,-24),(0,-34)],[9,7,14,5]),OAK,5); both(p,lambda q:q.to(T(3,-2,60))(taper([(0,4),(0,-10),(0,-20),(0,-29)],[8,6,12,5]),OAK,4)); money(p,0,0,13)
def em_co(p): admiral(p.to(T(0,-18)),.44,False,False)
# ---- Subtlety
CLK=Mat('#010102 #0c0a0e #241e26 #6c5c70','cloth',1.1,.3); CLR=Mat('#080103 #300810 #6c141e #c84c50','cloth',.9,.3); GUN=Mat('#08090c #282c36 #5c6474 #d0d8e8','hammer',.6,1); FNG_=Mat('#180a08 #56382e #a88270 #fae4d0','stone',.6,.7); BLS=emit('#7c0408','#f02820','#ffc0a8'); BLT=emit('#580206','#c81018','#ff8070')
SM_=(Mat('#010102 #08070a #18141a #443a48','cloth',.5,.2),Mat('#020203 #100d12 #2a232c #64566a','cloth',.5,.25),Mat('#040305 #1c1620 #3e3442 #887890','cloth',.5,.3))
def smoke(p,pts,w,seed=1,side=1):
    """Black smoke: soft body, a few curling ribbons."""
    p.glow(taper(pts,[w*.6,w*1.3,w*1.2,w*.4][:len(pts)] if len(pts)<=4 else [w]*len(pts)),'#040206',w*.9,.9); c=spline(pts,n=14); n=len(c); g=np.random.default_rng(seed); N=np.gradient(c,axis=0); N=np.c_[-N[:,1],N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]*side
    for h in range(4):
        i0=int(n*g.uniform(0,.3)); i1=int(n*g.uniform(.7,1)); ph=g.uniform(0,6); L=[tuple(c[i]+N[i]*w*.5*math.sin(ph+(i-i0)*.16)*(.5+.5*i/n)) for i in range(i0,i1,3)]; m=len(L); p(taper(L,[max(w*.42*math.sin(math.pi*(j+.4)/m)**.8,.5) for j in range(m)]),SM_[h%3],3,shadow=.2,outline=.35)
def dfang(p,l=150,s=1,grip=True):
    """A Fang of the Devourer: a demon hound's tooth set in steel, its inner edge bleeding. Tip up, guard at the origin, hooks to -x."""
    p=p.to(T(s=s)); C_=spline([(1,-6),(14,-l*.3),(10,-l*.66),(-26,-l)],n=18); n=len(C_); t=np.linspace(0,1,n); W=lambda k:32*k*(1-t**1.5)*np.minimum(.68+t*1.6,1)+1; p.glow(taper([tuple(v) for v in C_[::6]],[14]*len(C_[::6])),'#d01818',12,.4)
    p(taper([tuple(v) for v in C_],W(1),smooth=False),FNG_,9,eng=[C_[4:-12]+[4,0],C_[8:-16]+[9,0]],ewidth=1.4); N=np.gradient(C_,axis=0); N=np.c_[N[:,1],-N[:,0]]/np.maximum(np.hypot(*N.T),1e-6)[:,None]; E=C_+N*(W(1)*.36)[:,None]; p(taper([tuple(v) for v in E],7*(1-t**2)+.6,smooth=False),BLS,2,shadow=0,outline=.7)
    p(poly((-13,-10),(17,-14),(15,8),(-10,8)),GUN,5,eng=[[(-10,-2),(15,-4)]],ewidth=1.3); both(p,lambda q:q(taper([(6,2),(22,0),(33,-12)],[11,8,1]),GUN,4)); p(circle(1,-1,5.6),BLS,3,shadow=.3)
    if grip: p(poly((-6,6),(-6,46),(6,46),(6,6)),CLR,4,eng=[[(-7,y),(7,y+6)] for y in range(9,44,7)],ewidth=1.4); p(poly((-8,44),(8,44),(6,56),(0,64),(-6,56)),GUN,4)
def bdrop(p,s=1): p=p.to(T(s=s)); drop(p,1,BLT)
def bleed_(p,x,y,l,w=7): p(taper([(x,y-4),(x+.5,y+l*.3),(x,y+l*.7),(x,y+l)],[w*1.4,w*.55,w*.5,w*1.1]),BLT,2.6,outline=.6)
def shade(p,s=1,sh=True):
    """The assassin: deep pointed hood, mask of red cloth, only the eyes burn. About 130 wide."""
    p=p.to(T(s=s))
    if sh: both(p,lambda q:[q.to(T(x,y,a))(poly((-19,14),(-22,-12),(-4,-(46,38,30)[i]),(17,-14),(20,14)),GUN if i%2 else BKS,6,eng=[spline([(-14,8),(-14,-10),(-3,-32)])],ewidth=1.4) for i,(x,y,a) in enumerate(((58,46,62),(50,34,44),(40,24,26)))])
    both(p,lambda q:[rag(q.to(T(x,40,a)),l,28,b,CLK) for x,a,l,b in ((50,-14,48,5),(30,-6,58,-4),(10,2,52,3))])
    p(blob((0,52),(-52,50),(-66,14),(-56,-34),(-32,-74),(3,-112),(32,-74),(56,-34),(66,14),(52,50)),CLK,20,eng=[spline([(-54,40),(-52,-14),(-20,-76)]),spline([(54,40),(50,-14),(24,-76)]),spline([(-62,20),(-58,-18),(-38,-56)]),spline([(62,20),(58,-18),(40,-54)]),spline([(-4,-70),(0,-88),(3,-104)])],ewidth=2.2)
    p(blob((0,46),(-40,34),(-46,-6),(-28,-46),(0,-72),(28,-46),(46,-6),(40,34)),CLR,7,shadow=.5); p(taper([(-40,34),(-45,-6),(-27,-45),(0,-70),(27,-45),(45,-6),(40,34)],[2.6,3.6,3.6,4.6,3.6,3.6,2.6]),GUN,2); p(blob((0,44),(-34,32),(-38,-6),(-22,-40),(0,-59),(22,-40),(38,-6),(34,32)),DARK,9,shadow=0)
    p(poly((-31,-2),(0,9),(31,-2),(33,28),(17,48),(0,56),(-17,48),(-33,28)),CLR,7,shadow=.4,eng=[spline([(-29,8),(0,20),(29,8)]),spline([(-30,20),(0,32),(28,18)]),spline([(-22,34),(0,43),(20,33)]),[(0,11),(1,22)]],ewidth=1.5)
    both(p,lambda q:(q.glow(circle(17,-14,8),'#ff2020',14,1,False),q(poly((5,-7),(13,-17),(30,-24),(27,-12),(16,-6)),BLS,2.4,shadow=0,outline=.4)))
    q=p.to(T(0,58)); q(gem(24,26),GUN,5)(gem(15,17),BLS,4,shadow=.2)
def p_su(cv):
    c=Pen(cv,T()); cv.glow(circle(0,0,126),'#050207',34,.9); both(c,lambda q:(smoke(q,[polar(60,R+18),polar(92,R+36),polar(122,R+34),polar(142,R+58)],20,3,1),smoke(q,[polar(100,R+14),polar(132,R+30),polar(158,R+30),polar(166,R+62)],18,7,-1)))
    both(c,lambda q:[rag(q.to(T(*polar(a,R+14),180+a+w_)),l,31,b,(CLK,CLR)[i%3==1]) for i,(a,w_,l,b) in enumerate(((66,34,44,4),(84,32,50,-4),(102,30,48,4),(120,24,54,-4),(138,18,50,4),(156,10,46,-3),(172,3,40,2)))])
    both(c,lambda q:q(taper([polar(a,R+22+6*math.sin((a-14)*.02)) for a in (12,34,58,82,104)],[40,44,38,27,4]),CLK,13,eng=[spline([polar(a,R+30) for a in (22,44,66,88)]),spline([polar(a,R+14) for a in (18,40,62,84)])],ewidth=2))
    c(band(R,R+22),CLK,10)(band(R,R+6),GUN,3.2,shadow=.5)(taper([polar(a,R+13+2*math.sin(a*.2)) for a in range(20,341,5)],[4]*65),BLT,1.8,shadow=.4)
    both(c,lambda q:(q(taper([polar(a,R+30+(a-112)*.05) for a in range(112,167,6)],[24,25,24,22,19,16,12,8,4,1][:10]),FNG_,8,eng=[[polar(a,R+34) for a in range(116,154,6)]],ewidth=1.4),q(taper([polar(a,R+22+(a-112)*.11) for a in range(114,167,6)],[5,6,6,5.6,5,4,3,2,1]),BLS,2,shadow=0,outline=.6),q.to(T(*polar(108,R+30),108))(poly((-9,-17),(9,-17),(9,17),(-9,17)),GUN,5)(circle(0,0,5),BLS,3,shadow=.2)))
    [bleed_(c,x,y,h) for x,y,h in ((-30,122,30),(27,124,22))]; q=c.to(T(0,R+26)); q(gem(34,42),GUN,6)(gem(22,29),BLS,6,shadow=.2); q.glow(gem(14,20),'#ff2020',11,.6,False); shade(c.to(T(0,-130)),.68,False)
def c_su(p): both(p,lambda q:dfang(q.to(T(20,20,56,1,sx=-1)),88,.8,False)); shade(p.to(T(0,-4)),.52,False)
def cap_su(p,side):
    q=p.to(T(-54,4,0,.9)); q.glow(circle(0,10,70),'#040206',34,.8); both(q,lambda z:z.glow(taper([(20,110),(56,60),(56,-40)],[40,50,20]),'#040206',22,.6))
    shade(q.to(T(0,-14)),.98,False); both(q,lambda z:dfang(z.to(T(34,80,11)),172,.98)); [bleed_(q,x,122-24,h) for x,h in ()]
DRY=Mat('#0a0002 #2c0508 #581016 #94383a','leather',.5,.5)
def w_su(s):
    s.halo('#3a0206',26,.34); s.fog('#010102 #08070a #1b171d #3d343c',reach=50,dens=1.15,turb=1.1,cell=58); k=[0]
    def rg(p,g): k[0]+=1; rag(p.to(T(0,-2,180+g.uniform(-14,14))),g.uniform(28,42),27,g.uniform(-6,6),(CLK,CLK,CLR)[k[0]%3]) if k[0]%4 else p(taper([(-3,4),(5,-16),(-6,-42)],[19,13,.8]),FNG_,5,eng=[spline([(-1,0),(4,-14),(-2,-30)])],ewidth=1.2)
    s.grow(rg,24.6,seed=4,n=8,spin=0,jitter=.15,bottom=.9); s.rail(CLK,-8,15,0,8,bevel=9); s.rail(GUN,-7.8,-3.8,0,3,layer='front',bevel=2.6); s.strand(CLR,6.4,2.6,4.4,4,vary=.3,outline=.7,shadow=.6); s.strand(DRY,2.4,3.4,4.4,5,vary=.3,outline=.5,shadow=.4)
    s.drips(BLT,86,(12,32),6.6,top=False); s.grow(lambda p,g:p.to(T(0,3))(gem(18,20),GUN,4)(gem(10,13),BLS,3,shadow=.2),172,layer='front',seed=11,n=5,spin=0,jitter=0,size=(1,1)); s.fog('#020203 #0c080b #2c0a0e',reach=46,dens=.9,turb=1.5,cell=60,layer='mist',alpha=.7)
def cr_su(p): both(p,lambda q:q(taper([(3,2),(16,-6),(22,-20),(14,-34)],[13,11,8,.8]),GUN,4.4)); p(taper([(0,4),(0,-14),(0,-32)],[13,10,.8]),BKS,4); p(circle(0,0,10),GUN,4)(circle(0,0,5),DRY,3,shadow=.2)
def em_su(p): shade(p.to(T(0,-14)),.44,False)
Y_=THIR if 'THIR' in globals() else TOX
TH={
 'ROGUE_ASSASSINATION':(Theme('ROGUE','ASSASSINATION','Assassination',C('#3f8d6c','#7c6428','#a0f030','#eefbe2'),BLL,BLL,OLG,TOX,'#88e020',lambda t:4.2,cr_as,em_as,47),Wrap(w_as,cap_as,lambda s:None,BLL),p_as,c_as),
 'ROGUE_COMBAT':(Theme('ROGUE','COMBAT','Combat',C('#a86c28','#8c1c20','#ffc848','#fbf2dc'),OAK,OAK,GDB,CUR,'#ffb040',lambda t:4.2,cr_co,em_co,47),Wrap(w_co,cap_co,lambda s:None,OAK),p_co,c_co),
 'ROGUE_SUBTLETY':(Theme('ROGUE','SUBTLETY','Subtlety',C('#7a1018','#2a262c','#ff3a32','#fbecea'),CLK,CLK,GUN,BLS,'#e01c20',lambda t:4.2,cr_su,em_su,47),Wrap(w_su,cap_su,lambda s:None,CLK),p_su,c_su)}
