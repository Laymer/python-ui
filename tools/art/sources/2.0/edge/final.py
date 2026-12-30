"""Last pass over all specs: Affliction in dark purple, Druid and Mage closer to their lore, no motif used twice. Runs after edges.py and ports.py."""
import re as _r,colorsys as _cs,dataclasses
def setart(id,**k):
    t,w,p,q=TH[id]
    for a in ('corner','emblem'):
        if a in k: setattr(t,a,k[a])
    for a in ('wrap','cap'):
        if a in k: object.__setattr__(w,[f.name for f in dataclasses.fields(w)][dict(wrap=0,cap=1)[a]],k[a])
    TH[id]=(t,w,k.get('portrait',p),k.get('crest',q))
if CLS=='w20':
    # ---- Affliction: the same art in its own dark palette, kept apart from the other two Warlocks
    def _dk(m):
        r,g,b=[int(m.group(1)[i:i+2],16)/255 for i in (0,2,4)]; h,s,v=_cs.rgb_to_hsv(r,g,b)
        if s<.06 or not .6<h<.92: return m.group(0)
        s,v=(min(1,s*1.18+.1),v*.56) if s>.3 else (min(1,s*1.7+.12),v*.82)
        return '#%02x%02x%02x'%tuple(int(c*255+.5) for c in _cs.hsv_to_rgb(.752,s,v))
    dk=lambda t:_r.sub(r'#([0-9a-fA-F]{6})',_dk,t); AF=dict(globals())
    _s=open('warlock20.py',encoding='utf-8').read(); _a=_s[_s.index('def dteeth('):_s.index('# ---- Demonology')] if '# ---- Demonology' in _s else _s[_s.index('def dteeth('):_s.index('def horn2(')]
    exec(dk(_a),AF)
    AF.update(WOD=Mat('#030206 #150d1e #302042 #6a5490','grain',1.2,.2),TAT=Mat('#030108 #140822 #2e164c #60388c','cloth',.9,.3),SOW=Mat('#1c0840 #4a1f8a #7c46c4 #ccaaf4','cloth',.35,.5),SOD=Mat('#0e0320 #2c1058 #542a8c #9c7ccc','cloth',.35,.5),
        BNE=Mat('#0c0716 #40325a #7c6a98 #cabadf','grain',.55,.4),BND=Mat('#07040e #221a34 #4a3c62 #8c7ca8','grain',.7,.35),BLD_=Mat('#07050c #242036 #585074 #b6a8d6','brushed',.5,1),PIR=Mat('#040308 #15101e #2e2444 #705e92','hammer',.7,.9),
        EDGE=emit('#3a0a80','#7c2ad0','#d2aaf8'),VIO=emit('#4a0ca4','#9a3cf4','#ecccff'))
    _e=open(H+'/edges.py',encoding='utf-8').read(); _i=_e.index("    @edge('WARLOCK_AFFLICTION',cr)"); _j=_e.index('    def cr(p)',_i); _b='if 1:\n'+_e[_e.rindex('    def cr(p)',0,_i):_i]+_e[_i:_j].split('\n',1)[1]
    exec(dk(_b),AF)
    _p=AF['p_af']; exec(dk(_a).replace('if a not in (180,):','if False:'),dict(AF)) if 0 else None
    _q=dk(_a); _k=_q.index('def p_af('); _m=_q.index('def c_af('); exec(_q[_k:_m].replace('if a not in (180,):','if False:'),AF)
    _t=TH['WARLOCK_AFFLICTION'][0]; TH['WARLOCK_AFFLICTION']=(Theme('WARLOCK','AFFLICTION','Affliction',C('#48208a','#5c4c78','#a868f0','#efe4fc'),AF['WOD'],AF['WOD'],AF['PIR'],AF['VIO'],'#6a24c0',_t.edge,AF['cr'],AF['em_af'],_t.cut),Wrap(AF['f'],AF['cap_af'],lambda s:None,AF['WOD']),AF['p_af'],AF['c_af'])
if CLS=='h20':
    # ---- Beast Mastery: claw marks belong to the Feral Druid. A studded hide shield with a bronze boss, bone toggles on the frame
    def hshield(p,s=1):
        """Round hide shield of a Mok'Nathal hunter: laced hide, bronze straps, a boss with an amber heart."""
        p=p.to(T(s=s)); p.glow(circle(0,0,46),'#ff9c18',14,.4); p(circle(0,0,46),HID,9)
        for a in range(0,360,45): z=p.to(T(rot=a)); z(taper([(0,-12),(0,-38)],[9,13],smooth=False),HIL,4,shadow=.6,eng=[[(-2.6,-15),(-3.8,-35)],[(2.6,-15),(3.8,-35)]],ewidth=1); z(circle(0,-30,2.8),BRZ,1.8,shadow=.5)
        p(band(37,49),BRZ,6)
        for a in range(0,360,45): p(circle(*polar(a+22.5,43),3.6),AXE,2)
        p(circle(0,0,19),BRZ,8,shadow=.9)(band(11,14),AXE,2,shadow=.4)(circle(0,0,9.5),AMB,6,shadow=.3)
    def toggle(p):
        [p(taper([(x,8),(x,-13)],[4,4],smooth=False),HID,2,shadow=.5) for x in (-5,5)]; p(blob((-15,-4),(-13,2),(0,1),(13,2),(15,-4),(13,-9),(0,-7.6),(-13,-9)),IVO,4,eng=[[(-9,-6),(-9,0)],[(9,-6),(9,0)]],ewidth=1.1)
    slash=lambda p,*a:toggle(p.to(T(0,0,-8)))
    setart('HUNTER_BEASTMASTERY',corner=lambda p:(p(poly((-16,6),(-19,-7),(-9,-19),(9,-19),(19,-7),(16,6)),HIL,5),p(poly((-9,1),(-10.5,-6),(-5,-12.6),(5,-12.6),(10.5,-6),(9,1)),BRZ,3.4,shadow=.6),p(gem(8,10).tf(T(0,-5.4)),AMB,2.6,shadow=.2)))
    setart('HUNTER_MARKSMANSHIP',corner=lambda p:(p(poly((-15,5),(-9,-4),(9,-4),(15,5)),LWD,4),p(poly((0,-23),(-12,-3),(-4,-5),(0,1),(4,-5),(12,-3)),SLV,4,eng=[[(0,-21),(0,-2)]],ewidth=1.1),p(circle(0,0,3.6),MOO,2,shadow=.2)))
if CLS=='l20':
    # ---- Holy: the open book is the Priest's. A Paladin carries a closed libram, chained and sealed
    def obook(p,s=1):
        """A libram of the Silver Hand: closed, rose leather, gold corners, a seal of light."""
        p=p.to(T(s=s)); p.glow(circle(0,-3,34),'#ffe090',14,.5); B=lambda w,h,x=0,y=0,r=4:pill(w,h,x,y-3,r)
        p(B(66,58,3,3,5),RSM,4); p(B(60,52,4,1.6,3),PAGE,3,shadow=.3,eng=[[(-24,y),(34,y)] for y in (20.4,22.6)],ewidth=.9); p(B(64,54,0,-2.6,5),RSM,6,shadow=.5); p(taper([(-23,-31),(-23,20)],[3,3],smooth=False),GLD,1.8,shadow=.4)
        for x,y,a in ((-31,-31.6,0),(31,-31.6,90),(31,20.4,180),(-31,20.4,270)): p.to(T(x,y,a))(poly((-1.6,-1.6),(15,-1.6),(-1.6,15)),GLD,3)
        p(circle(3,-5.6,15),GLD,4,shadow=.6)(circle(3,-5.6,10.6),IVP,3,shadow=.3); p(gem(6,17).tf(T(3,-5.6)),GLD,2,shadow=.3); p(gem(17,6).tf(T(3,-5.6)),GLD,2,shadow=.2); p(circle(3,-5.6,2.8),PRL,1.6,shadow=0)
        p(pill(13,9,31,-5.6,2),GLD,3); p(circle(31,-5.6,2.2),RSK,1.2,shadow=0)
    setart('PALADIN_HOLY',corner=lambda p:([p(circle(*polar(a,8.6,)[:1],polar(a,8.6)[1]-5,6.6),IVP,3.6,shadow=.5) for a in (45,135,225,315)],p(gem(9,27).tf(T(0,-5)),GLD,3,shadow=.5),p(gem(27,9).tf(T(0,-5)),GLD,3,shadow=.3),p(circle(0,-5,4.4),RSK,2.4,shadow=.2)))
    setart('PALADIN_PROTECTION',corner=lambda p:(p(blob((-14,-17),(0,-20),(14,-17),(14,-4),(0,9),(-14,-4)),SLR,5),p(blob((-9,-12.6),(0,-14.6),(9,-12.6),(9,-4),(0,4),(-9,-4)),BLD,3,shadow=.3),p(circle(0,-6.4,4.2),GLD,2.2),p(circle(0,-6.4,2.2),AZ,1.2,shadow=0)))
if CLS=='p20':
    setart('PRIEST_DISCIPLINE',corner=lambda p:([p(blob((0,2),(-6,-7),(0,-18),(6,-7)).tf(T(0,-3,a)).tf(T()),SIL if a%90 else PORC,3,shadow=.5) for a in (45,-45,135,-135,0,90,-90)],p(circle(0,-3,6.4),SIL,3),p(circle(0,-3,4.2),AME,2.4,shadow=.2)))
if CLS=='r27':
    def _buckle(p): p(pill(18,30,0,-3,4),BLL,4); p(Shape([pill(27,23,0,-3,5).polys[0]],[pill(16,12,0,-3,3).polys[0]]),OLG,3.6,shadow=.7); p(taper([(-9,-3),(12,-3)],[4,3],smooth=False),OLG,2,shadow=.7); p(circle(-10.6,-3,3.2),TOX,1.8,shadow=.2)
    setart('ROGUE_ASSASSINATION',corner=_buckle)
    setart('ROGUE_COMBAT',corner=lambda p:(p(pill(31,17,0,-1,8),CRM,5),money(p,-7,-3,8.4,20),money(p,7.4,-2,8,-30),money(p,0,-10,8.8,5)))
if CLS=='m20':
    setart('MAGE_ARCANE',corner=lambda p:(p(poly((0,-21),(-17,-4),(0,13),(17,-4)),ENVD,5),p(Shape([np.array([(0,-16),(-12,-4),(0,8),(12,-4)],float)],[np.array([(0,-11.6),(-7.6,-4),(0,3.6),(7.6,-4)],float)]),AGOLD,2,shadow=.4),p(poly((0,-9.4),(-5.4,-4),(0,1.4),(5.4,-4)),ARCL,2.2,shadow=.2)))
    # ---- Frost: Ebonchill, the greatstaff of Alodi, with its black haft instead of a loose crystal
    def cap_fr(p,side):
        q=p.to(T(-64,30)); snow(q.to(T(0,-60)),78,Mat('#0c2c50 #2c6090 #6cacd4 #d8f4ff','crystal',.4,.8,alpha=.8),False)
        for a,l,m in ((-84,56,ICED),(84,56,ICED),(-62,60,ICEA),(62,60,ICEA)): ice(q.to(T(a*.2,0,a)),l,18,m)
        for x,l in ((-25,30),(-15,40),(15,42),(25,28)): icicle(q.to(T(x,6)),l,11,ICEA)
        q(taper([(0,0),(0,84)],[17,14],smooth=False),EBON,6,eng=[[(-3,8),(-2.4,80)]],ewidth=1.2)
        for y in (24,52): q(pill(23,8,0,y,3),FSIL,3.4); 
        for y in (33,38,43): q(taper([(-7.4,y-3),(7.4,y+3)],[3,3],smooth=False),FSIL,1.4,shadow=.4,outline=.5)
        q(poly((-9,80),(9,80),(6,94),(0,108),(-6,94)),ICEW,5,eng=[[(0,82),(0,104)]]); q(pill(24,9,0,80,3),FSIL,3.6); ebonchill(q,.86)
    setart('MAGE_FROST',cap=cap_fr)
if CLS=='s20': setart('SHAMAN_ENHANCEMENT',corner=lambda p:(p(poly((-17,-9),(-12,-19),(12,-19),(17,-9),(12,8),(-12,8)),BLK,5.4),p(poly((-12,-9),(12,-9),(12,-3.4),(-12,-3.4)),BRZ,2) if 0 else None,brune(p.to(T(0,-5)),.52)))
if CLS=='d20':
    # ---- Feral: the Fangs of Ashamane under the panther, no loose paw
    def fangblade(p,s=1):
        """One Fang of Ashamane: a long curved tooth in a bronze and black grip, point down."""
        p=p.to(T(s=s)); L=[(0,0),(9,26),(7,56),(-8,84)]; p.glow(taper(L,[22,20,13,2]),'#ff8a18',7,.25); p(taper(L,[23,21,14,.8]),IVORY,8,eng=[spline([(4,6),(12,30),(8,58)])],ewidth=1.4); p(taper([(-7,8),(0,28),(-1,52),(-9,74)],[1,3.4,2.6,.6]),CLAWG,1.4,shadow=0,outline=.4)
        p(taper([(0,-4),(-2,-26)],[13,11],smooth=False),PANTHER,5,eng=[[(-6,-10),(5,-13)],[(-7,-17),(4,-20)]],ewidth=1.2); p(taper([(-19,3),(-9,-3),(0,-1),(9,-3),(19,3)],[3,9,10,9,3]),OLDB,4,shadow=.8); p(circle(0,-1,4),AMBER,2.4,shadow=.2)
    def cap_fe(p,side):
        q=p.to(T(-60,-14)); slashes(p.to(T(-34,-78,40)),CLAWG,56,14,8,3,DARK); both(q,lambda z:fangblade(z.to(T(31,46,10)),.92)); panther(q.to(T(0,0)),.9)
    setart('DRUID_FERAL',cap=cap_fe)
# ---- End figures that ran out of their picture: see fit.py
exec(compile(open(H+'/fit.py',encoding='utf-8').read(),'fit.py','exec'),globals())
def _fit(id,k):
    t,w,p,q=TH[id]; f=getattr(w,[f.name for f in dataclasses.fields(w)][1]); setart(id,cap=lambda p,side:f(p.to(T(0,0,0,k)),side))
for _k,_v in FIT.items():
    if _k in TH: _fit(_k,_v)
