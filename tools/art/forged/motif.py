"""motif(kind,u,v): height 0..1 of a carved frieze. u counts cells, v runs from -1 (top) to 1."""
import numpy as np
A=1.62
def motif(kind,u,v):
    i=np.floor(u+.5); X=(u-i)*2*A; H=np.hypot; ab=np.abs; r=H(X,v); th=np.arctan2(v,X); even=(i%2==0)
    dome=lambda d,w_:np.sqrt(np.clip(1-(d/np.maximum(w_,1e-3))**2,0,1)); mx=lambda *a:np.maximum.reduce(a)
    def seg(a,b,c,d,w_,x=X,y=v): L=(c-a)**2+(d-b)**2; k=np.clip(((x-a)*(c-a)+(y-b)*(d-b))/L,0,1); return dome(H(x-a-k*(c-a),y-b-k*(d-b)),w_)
    ell=lambda cx,cy,a,b,an=0.,x=X,y=v:(lambda p,q:np.sqrt(np.clip(1-(p/a)**2-(q/b)**2,0,1)))((x-cx)*np.cos(an)+(y-cy)*np.sin(an),-(x-cx)*np.sin(an)+(y-cy)*np.cos(an))
    if kind=='knot':
        o=np.zeros_like(X)
        for s in (-1,1): c=np.cos(np.pi*u*1.0); o=np.maximum(o,dome(ab(v-s*.52*np.sin(np.pi*u))/np.sqrt(1+(.5*c)**2),.27)*(.78+.22*s*np.cos(np.pi*u)))
        return mx(o,.6*ell(0,.86,.16,.13),.6*ell(0,-.86,.16,.13)) 
    if kind=='axe': bl=lambda s:np.where((X*s>.08)&(X*s<.98)&(ab(v+.22)<.16+.58*np.clip(X*s,0,1)**1.7),.62+.4*(1-np.clip(X*s,0,1)),0)*(H(X*s-1.25,v+.22)>.42); return mx(seg(-.30,-.95,-.30,.95,.13),np.roll(bl(1),0)*1.0*(X>-.2),seg(-.62,-.22,.2,-.22,.17),.5*ell(A,0,.15,.15))
    if kind=='tusk':
        o=.55*dome(ab(v-.93),.13)+.55*dome(ab(v+.93),.13)
        for cx,sg in ((-.81,1),(.81,-1),(2.43,1),(-2.43,-1)):
            y=v*sg; t=np.clip((y+.80)/1.55,0,1); w_=.42*t**.62; x=X-cx-.42*(1-t)**1.6*sg; o=np.maximum(o,dome(x,w_)*(y>-.80)*(y<.75)*(w_>.02)*(.92-.25*(ab(y-.60)<.07)))
        return o
    if kind=='shield': w_=np.where(v<0,.72,.72*np.sqrt(np.clip(1-(v/.98)**2,0,1))); on=(ab(X)<w_)&(v>-.88); e=np.clip((w_-ab(X))/.16,0,1); return np.where(on,.45+.45*e*(ab(X)>.09)+.55*(ab(X)<=.09)+.25*(ab(v+.2)<.08),0)*np.clip((v+.88)/.1,0,1)
    if kind=='ray': q=H(X,v-1.0); t=np.arctan2(X,1.0-v); rib=ab(np.sin(t*5.5+np.pi/2)); return np.where(q<1.55,np.where(q<.42,dome(q,.42),np.clip((1.55-q)/.12,0,1)*(.35+.6*rib**.7)),0)
    if kind=='key': 
        x=(X+A)/(2*A)*8; y=(v+1)*2.5; g=np.zeros_like(X); 
        for a,b,c,d in ((0,4.2,8,4.2),(1,4.2,1,.8),(1,.8,6,.8),(6,.8,6,3),(6,3,3.4,3),(3.4,3,3.4,2)): L=(c-a)**2+(d-b)**2; k=np.clip(((x-a)*(c-a)+(y-b)*(d-b))/L,0,1); g=np.maximum(g,np.clip((.44-np.maximum(ab(x-a-k*(c-a)),ab(y-b-k*(d-b))))*5,0,1))
        return g*.85
    if kind=='sword': s=-1; y=v*s; bl=np.where((y>-.95)&(y<.38),np.clip(1-ab(X)/np.maximum(.20*np.clip((y+.95)/.3,0,1),.01),0,1),0); return mx(bl*.9+.1*(bl>0),seg(-.52,.42,.52,.42,.11,X,y),seg(0,.45,0,.8,.09,X,y),ell(0,.86,.14,.12,0,X,y),.45*ell(A,0,.2,.2))
    if kind=='stitch': return mx(seg(-.95,-.62,.95,.62,.17),.8*seg(-.95,.62,.95,-.62,.17)*(ab(X)>.2),*[ell(s*1.1,t*.68,.2,.2) for s in (-1,1) for t in (-1,1)])
    if kind=='arrow': hd=np.where((X>.55)&(X<1.35)&(ab(v)<(1.35-X)*.72),1-ab(v)*.8,0); fl=np.where((X<-.62)&(X>-1.42)&(ab(v)<.62)&(ab(v)>.06),.45+.4*ab(np.sin((X-ab(v)*.9)*9)),0)*(ab(X+1.02-ab(v)*.4)<.42); return mx(seg(-1.4,0,.7,0,.10),hd,fl)
    if kind=='leaf': y=v-.20*np.sin(np.pi*u); s=np.where(even,1,-1); y2=y*s; L=ell(.12,-.46,.78,.32,-.55,X,y2); rib=ab((X-.12)*.522+(y2+.46)*.853-0)<.05; return mx(dome(ab(y),.12),L*(1-.35*rib),.6*ell(-1.0,.42,.3,.2,.5,X,y2))
    if kind=='thorn':
        o=np.zeros_like(X)
        for s in (-1,1): o=np.maximum(o,dome(ab(v-s*.32*np.sin(np.pi*u)),.17)*(.8+.2*s*np.cos(np.pi*u)))
        t=lambda cx,s:np.where((v*s>.2)&(v*s<.95)&(ab(X-cx-(v*s-.2)*.35)<(.95-v*s)*.24),.85,0); return mx(o,t(-.2,1),t(.6,-1),t(-1.1,-1))
    if kind=='wave': k=r/.92*1.35-th/6.2832; d=ab(k-np.round(k))*.92/1.35; return mx(np.where(r<.90,dome(d,.20),0),dome(ab(v-.86),.12),np.where((X>.5)&(v>0),dome(ab(H(X-A,v-.0)-.85),.14),0))
    if kind=='feather': f=(u*2.2-.62*ab(v)); f=f-np.floor(f); return np.where(ab(v)<.94,(.28+.62*f)*(1-.25*(ab(np.sin(ab(v)*26+f*3))>.93)),0)*np.clip((.94-ab(v))*9,0,1)+.35*dome(ab(v),.10)
    if kind=='cross': return mx(*[dome(H(X-a,v-b),.44)*.85 for a,b in ((.46,0),(-.46,0),(0,.46),(0,-.46))],ell(0,0,.26,.26)*1.0+.15*(r<.2),.55*ell(A,0,.18,.5))
    if kind=='sun': t=ab(((th/(np.pi/4)+.5)%1)-.5)*2; ln=.95-.0*t; return mx(dome(r,.40),np.where((r>.46)&(r<1.0),np.clip((1-t*(1.6+1.5*r))*1.3,0,1)*.9,0),.5*ell(A,0,.15,.15))
    if kind=='eye': h_=.66*np.clip(1-(X/1.35)**2,0,1); lid=np.where(ab(X)<1.35,dome(ab(ab(v)-h_),.15),0); return mx(lid,dome(H(X,v),.40)*(1-.75*(ab(X)<.08)),.5*ell(A,0,.12,.4))
    if kind=='bolt': y=ab(((u*1.0)%1)-.5)*4-1; return mx(dome(ab(v-y*.62)*.72,.20),.55*ell(0,-.74,.2,.2),.55*ell(A,.74,.2,.2),.55*ell(-A,.74,.2,.2))
    if kind=='whirl': t=(th/6.2832*3-r*.85); d=ab(t-np.round(t))*r*2.1; return mx(np.where(r<.95,dome(d,.30)*np.clip((.95-r)*6,0,1),0),ell(0,0,.2,.2),.5*ell(A,0,.15,.15))
    if kind=='drop': y=v+.12; w_=np.where(y<.2,.62*np.clip((y+.95)/1.15,0,1)**1.5,.62*np.sqrt(np.clip(1-((y-.2)/.62)**2,0,1))); return mx(dome(X,w_)*(w_>.02),.7*dome(ab(H(X,v-.2)-1.02),.10)*(v>.2),.5*ell(A,-.35,.15,.24))
    if kind=='star': q=ab(X)**.62+ab(v)**.62; return mx(np.clip((1-q)*2.2,0,1)*.95+.0,.75*dome(ab(r-.60),.075),.8*np.clip(1-(ab(ab(X)-A)/.22+ab(v)/.34),0,1))
    if kind=='flame': 
        o=0
        for cx,sc,k in ((0,1.,1.),(-.86,.66,.75),(.86,.66,.75)): t=np.clip((v-(1-1.9*sc))/(1.9*sc),0,1); w_=.46*sc**.6*np.sin(np.pi*np.clip(t,0,1)**1.7*.99)**.85*(t<1); o=np.maximum(o,dome(X-cx-.34*sc*np.sin((1-t)*5.2)*(1-t*.5),np.maximum(w_,.085*(t>.02)*(t<.9)))*k*(t>.02)*(t<.999))
        return o
    if kind=='flake': 
        f=(th+np.pi/6)%(np.pi/3)-np.pi/6; x,y=r*np.cos(f),ab(r*np.sin(f)); L=np.where(x<.95,dome(y,.09),0); b=lambda c:np.where((x-y*.58>c-.09)&(x-y*.58<c+.09)&(y<.30*(1.15-c)*1.4),.8,0); return mx(L,b(.35),b(.62),ell(0,0,.18,.18),.6*np.clip(1-(ab(ab(X)-A)/.24+ab(v)/.5),0,1))
    if kind=='skull': hd=ell(0,-.2,.68,.62); jaw=np.where((ab(X)<.36)&(v>.2)&(v<.82),.62-.35*(ab(np.sin(X*13))<.28),0); ey=(H((ab(X)-.27)/1.,v+.12)<.18)|((ab(X)<.07)&(ab(v-.17)<.10)); return np.where(ey,0,mx(hd**.7,jaw))+0*X+.5*ell(A,0,.13,.36)
    if kind=='chain': return np.where(ab(X)<1.05,dome(ab(H(X/1.5,v/.95)-.55),.17)*.9,0)+np.where(ab(X)>=.78,dome(v,.16)*(.95),0)*(dome(ab(H(X/1.5,v/.95)-.55),.17)==0)
    if kind=='horn': f=lambda s:np.where((H(X-s*.12,v+.55)>.62)&(H(X-s*.0,v+.12)<.86)&(X*s>.02),dome(ab(H(X,v+.34)-.76),.3),0); return mx(f(1),f(-1),np.clip(1-(ab(X)/.2+ab(v-.60)/.36),0,1),.5*ell(A,0,.14,.14))
    if kind=='moon': p=(i%4).astype(int); sh=np.choose(p,(9.,.55,1.2,.55)); s=np.choose(p,(1,1,1,-1)); full=dome(r,.80)**.8; cut=H(X-sh*s*.75,v)<.74; crater=.25*(H(X+.2,v-.2)<.18)+.2*(H(X-.25,v+.28)<.13); return np.where(cut,.0,np.maximum(full-crater*(p==0),0))+.6*np.clip(1-(ab(ab(X)-A)/.2+ab(v)/.3),0,1)
    if kind=='claw': o=0
    if kind=='claw':
        for k in (-.62,0,.62): x=X-k+.42*v+.12*v*v; w_=.20*np.sqrt(np.clip(1-(v/.93)**2,0,1))*(1-.25*v); o=np.maximum(o,dome(x,w_)*(w_>.01))
        return o
    if kind=='bloom': t=ab(np.sin(th*3)); pet=np.where(r<.40+.5*t,dome(r-.45,.62)*(.45+.55*t),0); return mx(pet,ell(0,0,.24,.24),.8*ell(1.25,-.38,.5,.2,.6),.8*ell(-1.25,.38,.5,.2,.6))
    raise KeyError(kind)
KIND=dict(WARRIOR_ARMS='knot',WARRIOR_FURY='tusk',WARRIOR_PROTECTION='shield',PALADIN_HOLY='ray',PALADIN_PROTECTION='key',PALADIN_RETRIBUTION='sword',HUNTER_BEASTMASTERY='stitch',HUNTER_MARKSMANSHIP='arrow',HUNTER_SURVIVAL='leaf',ROGUE_ASSASSINATION='thorn',ROGUE_COMBAT='wave',ROGUE_SUBTLETY='feather',PRIEST_DISCIPLINE='cross',PRIEST_HOLY='sun',PRIEST_SHADOW='eye',SHAMAN_ELEMENTAL='bolt',SHAMAN_ENHANCEMENT='whirl',SHAMAN_RESTORATION='drop',MAGE_ARCANE='star',MAGE_FIRE='flame',MAGE_FROST='flake',WARLOCK_AFFLICTION='skull',WARLOCK_DEMONOLOGY='chain',WARLOCK_DESTRUCTION='horn',DRUID_BALANCE='moon',DRUID_FERAL='claw',DRUID_RESTORATION='bloom')
if __name__=='__main__':
    from PIL import Image,ImageDraw
    n=60; o=Image.new('RGB',(1480,9*150),(20,20,22)); d=ImageDraw.Draw(o)
    for q,(t,k) in enumerate(KIND.items()):
        v,u=np.mgrid[-1.05:1.05:2.1/110,-.5:3.5:4/480]; h=motif(k,u,v).astype(float); gy,gx=np.gradient(h*22); l=np.clip((.62+.5*(-gx*.5-gy*.7))/np.sqrt(1+gx*gx+gy*gy)*(.45+.6*h),0,1); o.paste(Image.fromarray((np.dstack([l*.95,l*.86,l*.7])*255).astype(np.uint8)),(q%3*493,q//3*150+18)); d.text((q%3*493+4,q//3*150+3),t+' '+k,fill='white')
    o.save('a.png')
