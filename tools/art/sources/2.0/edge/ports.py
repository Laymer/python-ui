"""Portrait rings without the spikes: same centre pieces, the row of points swapped for each spec's own edge."""
import re as _re
def arr(c,angs,r,fn):
    for i,a in enumerate(angs): fn(c.to(T(*polar(a,r),a)),i)
def patch(file,name,*reps):
    s=open(file,encoding='utf-8').read(); m=_re.search(r'^def '+name+r'\(.*?(?=^\S|\Z)',s,_re.M|_re.S); t=m.group(0)
    for a,b in reps: assert t.count(a)==1,(name,t.count(a),a[:60]); t=t.replace(a,b)
    exec(t,globals()); return globals()[name]
def cut(file,name,start,end,new):
    s=open(file,encoding='utf-8').read(); m=_re.search(r'^def '+name+r'\(.*?(?=^\S|\Z)',s,_re.M|_re.S); t=m.group(0); i=t.index(start); j=t.index(end,i); return patch(file,name,(t[i:j],new))
P_={}
if CLS=='r27':
    def vials(c):
        def v(p,i):
            if i%2: p(pill(15,36,0,-2,5),BKS,4); p(pill(19,12,0,-7,3),OLG,2.6)
            else: p(pill(40,17,0,-5),BLE_,5); p(pill(24,10.4,-5,-5),TX_[1],4,shadow=0,outline=.5); p(pill(8,12,22,-5,2.5),LTH,3)
        arr(c,range(36,325,18),R+27,v)
    P_['ROGUE_ASSASSINATION']=patch('rogue27.py','p_as',("    c(band(R,R+27),BLL","    vials(c); c(band(R,R+27),BLL"),("for i,a in enumerate(range(36,325,16)):","for i,a in ():"))
if CLS=='h20':
    def chainring(c):
        A=np.arange(8,353,15); A=[a for a in A if not (300<a<330 or 131<a<149)]
        arr(c,A,R+33,lambda p,i:p(oval(15,10.5,5.2),(TRP,TRP,RUS)[i%3],3,shadow=.7)); arr(c,[a+7.5 for a in A if not (290<a<300 or 120<a<131)],R+33,lambda p,i:p(pill(17,7.6),TRP,3.2,shadow=.7))
    P_['HUNTER_SURVIVAL']=patch('nobeast.py','p_sv',("for i,a in enumerate(range(8,353,15)):","for i,a in ():"),("    for a in (90,270)","    chainring(c)\n    for a in (90,270)"))
    P_['HUNTER_MARKSMANSHIP']=patch('hunter20.py','p_mm',("for i,a in enumerate(range(28,333,16)):","for i,a in ():"))
if CLS=='s20':
    def totems(c):
        def b(p,i):
            h=(33,30)[i%2]; p(pill((37,37)[i%2],h,0,-h*.5+15,5),(BLK,LTH)[i%2],6,shadow=.7)
            if i%2: p(pill(37,5,0,-8,2),BRZ,2.4)
            else: p.glow(circle(0,-8,9),'#40d8ff',9,.5,False); brune(p.to(T(0,-8)),.5)
        arr(c,range(36,325,18),R+24,b)
    P_['SHAMAN_ENHANCEMENT']=patch('sha2.py','p_en',("for i,a in enumerate((52,68,84,100,116,132,148)):","for i,a in ():"),("for i,a in enumerate(range(40,321,10)):","for i,a in ():"),("    c(band(R,R+27),BLK","    totems(c); c(band(R,R+27),BLK"),("both(c,lambda q:fang(q.to(T(*polar(154,R+22),158)),38,15,-6)); ",""))
if CLS=='w20':
    P_['WARLOCK_AFFLICTION']=patch('warlock20.py','p_af',("if a not in (180,):","if False:"))
    P_['WARLOCK_DESTRUCTION']=patch('dem2.py','p_ds',("for i,a in enumerate((66,84,104,122,238,256,276,294)):","for i,a in ():"),("    c(band(R,R+24),LAV,6)","    arr(c,[a for a in range(74,300,12) if not 164<a<196],R+34,lambda p,i:boulder(p.to(T(0,0,i*50)),(17,13,19,14)[i%4],i+2))\n    c(band(R,R+24),LAV,6)"))
if CLS=='d20': P_['DRUID_RESTORATION']=patch('dream.py','p_re',("around(c,lambda p,g:shards(p,60,3,17),(74,98,-74,-98),R+20)","pass"))
if CLS=='m20':
    def wards(c,rr=30):
        def w(p,i): p.glow(band(rr-3,rr+1),'#b060ff',7,.6); p(band(rr-5,rr+3),ENVD,3); p(band(rr-2.6,rr+.6),ARCL,1.4,shadow=0,outline=.4)
        arr(c,range(30,331,20),R+20,w)
    P_['MAGE_ARCANE']=patch('arcane2.py','p_ar',("for a,l in ((58,44),(74,58),(90,68),(106,58),(122,44)):","wards(c)\n    for a,l in ():"),("for i in range(9):","for i in ():"))
    P_['MAGE_FIRE']=patch('mage20.py','p_fi',("a-14+a*.02","a+44"))
    def snowring(c):
        for sx in (1,-1):
            for i,a in enumerate((112,98,84,70,56,42)): h=(20,25,29,31,28,24)[i]; c.to(T(*polar(sx*a,R+20),sx*a))(blob((-25,2),(-20,-h*.7),(-5,-h),(9,-h*.95),(21,-h*.62),(25,2),(0,8)),ICEW,9,shadow=.5)
    P_['MAGE_FROST']=patch('mage20.py','p_fr',("for r,l,w,m,st in ((R+8,70,21,ICED,11),(R+8,52,18,ICEA,13),(R+10,32,14,ICEW,12)):","snowring(c)\n    for r,l,w,m,st in ():"))
if CLS=='l20':
    def halo2(p,r,a0=-180,a1=180,n=36,L=None):
        """A broad golden halo with pearls; no rays."""
        p.glow(circle(0,0,r),'#ffd890',26,.6)
        if a1-a0<360: r=max(r,R+32); return
        p(band(r-6,r+7),GLD,5); p(band(r-2.4,r+3),IVP,2,shadow=.2,outline=.5)
        for a in range(0,360,30): p(circle(*polar(a,r+.6),r*.075+2),GLD,2.4)(circle(*polar(a,r+.6),r*.045+1.2),PRL,1.6,shadow=0)
    def lace(c):
        def sc(p,i): both(p,lambda q:q(taper([(1,2),(8,-13),(20,-19),(30,-12),(27,-3),(19,-6),(21,-11)],[7,7,6,5.4,4.4,3.4,2.4]),GLD,3)); p(circle(0,-9,5.6),GLD,3)(circle(0,-9,3.6),PRL,2,shadow=0)
        arr(c,[a for a in range(36,325,24) if a!=180],R+32,sc)
    P_['PALADIN_HOLY']=patch('hol3.py','p_ph',("    c(band(R,R+32),IVP","    lace(c); c(band(R,R+32),IVP"))
    def bowed(c):
        def pl(p,i): p(blob((-35,10),(-34,-10),(-18,-19),(0,-21),(18,-19),(34,-10),(35,10)),SLR,6,shadow=.6); p(blob((-27,6),(-26,-6),(-14,-13),(0,-15),(14,-13),(26,-6),(27,6)),BLU,3.4,shadow=.3)
        A=(46,79,112,248,281,314); arr(c,A,R+34,pl); arr(c,(62.5,95.5,264.5,297.5),R+36,lambda p,i:p(circle(0,0,14),SLR,5)(band(9.6,13),GLD,1.8)(circle(0,0,7),AZ,4,shadow=.2))
    P_['PALADIN_PROTECTION']=patch('pal2.py','p_pr',("both(c,lambda q:mwing(q.to(T(R*1.1,R*.3,4)),112,6,106,14,.24))","bowed(c)"),("burst(q,24,30,16,15,(GLD,SLR));","")) 
if CLS=='p20':
    P_['PRIEST_DISCIPLINE']=patch('disc2.py','p_di',("a-15)","a+46)"),("a-13)","a+44)"))
    def beads(c):
        c.glow(circle(0,0,R+44),'#ffe090',18,.5); c(band(R+20,R+45),LIT,5,shadow=.2); c(band(R+40,R+47),GLD,3)
        arr(c,[a*9 for a in range(4,37) if a!=20],R+35,lambda p,i:p(circle(0,0,5+3.4*(.5+.5*math.cos(i*math.pi/3))),(LITW,GLD)[i%3==1],4,shadow=.5))
    P_['PRIEST_HOLY']=patch('holy2.py','p_ho',("nova(c,R+12,56,n=36,w=19)","beads(c)"),("nova(c.to(T(0,-134)),30,40,-100,100,14,15)","c.to(T(0,-134))(band(30,42),WMAR,5)(band(38,44),GLD,3)(circle(0,0,32),LIT,8,shadow=.2)"))
for _k,_p in P_.items(): _t,_w,_o,_q=TH[_k]; TH[_k]=(_t,_w,_p,_q)
