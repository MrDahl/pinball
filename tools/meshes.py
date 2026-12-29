import math, numpy as np, mapbox_earcut as ec
from shapely.geometry import Polygon, Point, LineString, box
import layout as Y
A=f'../game/assets/{Y.TID}/'; COMMON='../game/assets/common/'
def C(h): return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])
NAVY,BURG,CORAL,CREAM,TURQ,YEL,VIO,SILV,DARK=map(C,('1c2a5e','7a2740','ef5a55','f6e3c5','35c9bd','ffc23d','8464c8','c9d2e0','20183a'))
if Y.MOON: BURG,CORAL,TURQ,YEL,VIO,NAVY,DARK=map(C,('2a2e42','f2b347','5fa8e8','ff8a3c','b4bac8','3c4054','12162a'))
if Y.MARS: BURG,CORAL,TURQ,YEL,VIO,NAVY,DARK=map(C,('43224f','a6dc3f','e8643c','ffc23d','3fa679','5a2333','1c1024'))
GREEN,GOLD,RED,WHITE,BLACK=map(C,('6fd447','eeb13a','e03a3e','f4f6fb','1a1626'))
def rot(ax,deg):
    c,s_=math.cos(math.radians(deg)),math.sin(math.radians(deg))
    return np.array([[1,0,0],[0,c,-s_],[0,s_,c]]) if ax=='x' else (np.array([[c,0,s_],[0,1,0],[-s_,0,c]]) if ax=='y' else np.array([[c,-s_,0],[s_,c,0],[0,0,1]]))
class M:
    def __init__(s): s.v=[];s.n=[];s.c=[];s.f=[]
    def quadgrid(s,V,Nn,Cc,closed=False):
        """V[i][j] rows"""
        V=np.asarray(V,float);Nn=np.asarray(Nn,float);Cc=np.asarray(Cc,float)
        a,b=V.shape[:2]; o=len(s.v)
        for i in range(a):
            for j in range(b): s.v.append(V[i,j]);s.n.append(Nn[i,j]);s.c.append(Cc[i,j])
        for i in range(a-1):
            for j in range(b if closed else b-1):
                k=(j+1)%b
                s.tri(o+i*b+j,o+i*b+k,o+(i+1)*b+k); s.tri(o+i*b+j,o+(i+1)*b+k,o+(i+1)*b+j)
    def tri(s,a,b,c):
        g=np.cross(s.v[b]-s.v[a],s.v[c]-s.v[a])
        if np.dot(g,g)<1e-14: return
        if np.dot(g,s.n[a]+s.n[b]+s.n[c])<0: b,c=c,b
        s.f.append((a,b,c))
    def flat(s,rings,h,col,up=1):
        pts=np.vstack(rings); ends=np.cumsum([len(r) for r in rings]).astype(np.uint32)
        t=ec.triangulate_float64(pts.astype(np.float64),ends).reshape(-1,3); o=len(s.v)
        for p in pts: s.v.append(np.array([p[0],h,p[1]]));s.n.append(np.array([0,up,0.]));s.c.append(col)
        for q in t: s.tri(*(o+q))
    def extrude(s,poly,prof,top,h0=0):
        """prof: list of (inset,height,color)"""
        rr=[poly.exterior,*poly.interiors]; tops=[]
        for r in rr:
            r=r.simplify(.0015); p=np.array(r.coords)[:-1]
            if not r.is_ccw: p=p[::-1]
            outw=1 if r.is_ccw else 1
            e=np.roll(p,-1,0)-p; L=np.hypot(e[:,0],e[:,1]); en=np.c_[e[:,1],-e[:,0]]/L[:,None]
            sg=1 if (r is not None and Polygon(p).exterior is not None) else 1
            en=en if len(tops)==0 else -en   # exterior outward / hole inward
            vn=en+np.roll(en,1,0); vn/=np.maximum(np.hypot(vn[:,0],vn[:,1]),.2)[:,None]
            cs=np.clip((vn*en).sum(1),.5,1); off=vn/cs[:,None]
            rows=[p-off*i for i,_,_ in prof]
            for k in range(len(prof)-1):
                (i0,h0_,c0),(i1,h1_,c1)=prof[k],prof[k+1]
                dh,di=h1_-h0_,i1-i0; q=math.hypot(dh,di)
                if q<1e-6: continue
                nr=np.c_[vn[:,0]*dh/q,np.full(len(p),di/q),vn[:,1]*dh/q]
                V=[np.c_[rows[k][:,0],np.full(len(p),h0_+h0),rows[k][:,1]],np.c_[rows[k+1][:,0],np.full(len(p),h1_+h0),rows[k+1][:,1]]]
                s.quadgrid(V,[nr,nr],[np.tile(c0,(len(p),1)),np.tile(c1,(len(p),1))],True)
            tops.append(rows[-1])
        s.flat(tops,prof[-1][1]+h0,top)
    def lathe(s,prof,cx=0,cz=0,h0=0,n=48,colfn=None):
        """prof (r,h,color)"""
        a=np.linspace(0,2*math.pi,n,endpoint=False)
        for (r0,y0,c0),(r1,y1,c1) in zip(prof,prof[1:]):
            q=math.hypot(r1-r0,y1-y0)
            if q<1e-6: continue
            nr=np.c_[np.cos(a)*(y1-y0)/q,np.full(n,(r0-r1)/q),np.sin(a)*(y1-y0)/q]
            V=[np.c_[cx+np.cos(a)*r,np.full(n,y+h0),cz+np.sin(a)*r] for r,y in((r0,y0),(r1,y1))]
            cc=[np.array([colfn(t,r,y,c) if colfn else c for t in a]) for r,y,c in((r0,y0,c0),(r1,y1,c1))]
            s.quadgrid(V,[nr,nr],cc,True)
    def tube(s,P,r,col,n=10):
        P=np.asarray(P,float);T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1)[:,None]
        up=np.array([0,1.,0]); X=np.cross(T,up); bad=np.linalg.norm(X,axis=1)<.1; X[bad]=[1,0,0]; X/=np.linalg.norm(X,axis=1)[:,None]; U=np.cross(X,T)
        a=np.linspace(0,2*math.pi,n,endpoint=False)
        nr=X[:,None,:]*np.cos(a)[None,:,None]+U[:,None,:]*np.sin(a)[None,:,None]
        s.quadgrid(P[:,None,:]+nr*r,nr,np.tile(col,(len(P),n,1)),True)
    def blob(s,c,rad,col,R=None,n=20):
        """ellipsoid"""
        rad=np.array(rad if np.ndim(rad) else (rad,)*3,float); a=np.linspace(0,2*math.pi,n,endpoint=False); e=np.linspace(-math.pi/2,math.pi/2,n//2+1)
        U=np.stack([np.cos(e)[:,None]*np.cos(a),np.repeat(np.sin(e)[:,None],n,1),np.cos(e)[:,None]*np.sin(a)],-1)
        V=U*rad; Nn=U/rad; Nn/=np.linalg.norm(Nn,axis=2)[...,None]
        if R is not None: V=V@R.T; Nn=Nn@R.T
        s.quadgrid(V+np.array(c,float),Nn,np.tile(col,(len(e),n,1)),True)
    def boxy(s,c,sz,col,b=.03):
        w,h,d=sz; b=min(b,.3*min(sz)); s.extrude(box(-w/2+c[0],-d/2+c[2],w/2+c[0],d/2+c[2]).buffer(-b).buffer(b),[(0,0,col*.7),(0,h-b,col),(b,h,col)],col,c[1]-h/2)
    def put(s,o,R=None,t=(0,0,0),k=1.0):
        """add another mesh, rotated, scaled and moved"""
        R=np.eye(3) if R is None else R; q=len(s.v)
        s.v+=[R@v*k+np.array(t,float) for v in o.v]; s.n+=[R@n for n in o.n]; s.c+=list(o.c); s.f+=[tuple(i+q for i in f) for f in o.f]
    def save(s,name):
        with open((COMMON if name.startswith('i_') else A)+name+'.obj','w') as f:
            for v,c in zip(s.v,s.c): f.write('v %.4f %.4f %.4f %.3f %.3f %.3f\n'%(*v,*np.clip(c,0,1)))
            for n in s.n: n=n/max(np.linalg.norm(n),1e-9); f.write('vn %.3f %.3f %.3f\n'%tuple(n))
            for t in s.f: f.write('f '+' '.join(f'{i+1}//{i+1}' for i in t)+'\n')
        print(name,len(s.f))
def prof(H,b,side,trim,ins=0,ao=.45,topc=None):
    p=[(0,0,side*ao),(0,H*.35,side*.85),(0,H-b,side),(b*.3,H-b*.3,trim),(b,H,trim)]
    if ins: p+=[(b+ins,H,trim),(b+ins+.015,H-.03,topc if topc is not None else trim)]
    return p
def screw(m,x,z,h,r=.09):
    m.lathe([(r,0,SILV*.6),(r,.03,SILV),(r*.7,.05,SILV),(0,.05,SILV*.8)],x,z,h,16)
# --- static table
m=M()
m.extrude(Y.frame,prof(.62,.07,CREAM*.93,CORAL,.07,topc=BURG),BURG)
# raised panels in the upper corners
fi=Y.frame.buffer(-.22)
for sgn in((-1,1) if Y.TID=='space' else ()):
    tri=Polygon([(sgn*4.95,-.12),(sgn*4.95,1.9),(sgn*2.75,-.12)]).intersection(fi).buffer(-.06).buffer(.05)
    if not tri.is_empty: m.extrude(tri,prof(.1,.04,VIO*.5,VIO*.85,0),VIO*.66,.58)
for sgn,ex in(((-1,-3.6),(1,2.72)) if Y.TID=='space' else ()):
    t=Polygon([(ex-.95,20.0),(ex-.95,21.3),(ex+1.0,21.3)] if sgn<0 else [(ex+.95,20.0),(ex+.95,21.3),(ex-1.0,21.3)]).buffer(.1)
    m.extrude(t,prof(.1,.04,VIO*.5,VIO*.85,0),VIO*.66,.58); screw(m,ex+sgn*.62,20.95,.68)
for w in Y.wallsL+[Y.gl,Y.gr,Y.divider]: m.extrude(w,prof(.52,.05,CREAM*.9,CORAL),CORAL)
for w in Y.divs: m.extrude(w,prof(.42,.06,TURQ*.75,TURQ*1.1),CREAM)
m.extrude(Y.island,prof(.5,.06,CREAM*.9,CORAL,.05,topc=BURG),BURG); screw(m,Y.IX,7.62,.47)
m.extrude(Y.bankback,prof(.6,.06,CREAM*.9,CORAL,.06,topc=BURG),BURG)

if Y.MARS: m.extrude(Y.nest,prof(.5,.06,CREAM*.9,CORAL,.05,topc=BURG),BURG)
m.extrude(Y.missback,prof(.6,.06,CREAM*.9,CORAL,.06,topc=BURG),BURG)
for p in Y.posts: m.lathe([(.15,0,CORAL*.5),(.15,.42,CORAL),(.11,.5,CREAM),(.11,.6,CREAM),(.06,.64,CREAM),(0,.64,CREAM)],p.x,p.y,0,24)
m.save('table')
# --- slings (with separate glowing core)
for nme,sg in(('slingL',Y.sl),('slingR',Y.sr)):
    m=M(); m.extrude(sg,prof(.44,.05,CORAL,CORAL*1.05,.07,topc=NAVY),NAVY)
    pts=Y.slingL if nme=='slingL' else Y.mir(Y.slingL)
    for x,z in pts: m.lathe([(.12,.42,CREAM),(.12,.55,CREAM),(.08,.6,CREAM),(0,.6,CREAM)],x,z,0,20)
    m.save(nme)
    m=M(); c=sg.buffer(-.2); m.extrude(c,[(0,0,np.ones(3)),(.03,.03,np.ones(3))],np.ones(3),.42); m.save(nme+'_glow')
# --- targets
for i,t in enumerate(Y.targets):
    c,n,h=Y.TG[i]; m=M()
    m.extrude(t,prof(.62,.04,CREAM if i<3 else CREAM,CREAM),CREAM); m.save(f'target{i}')
    m=M(); ctr=c+n*.045; tt=np.array([-n[1],n[0]])
    # emblem plate on the face + top strip
    st=Polygon([c+tt*h*.75-n*.1,c+tt*h*.75-n*.0,c-tt*h*.75-n*.0,c-tt*h*.75-n*.1]).buffer(.02)
    m.extrude(st,[(0,0,np.ones(3)),(.01,.02,np.ones(3))],np.ones(3),.62); m.save(f'target{i}_glow')
for i,t in enumerate(Y.drops):
    m=M(); m.extrude(t,prof(.56,.03,CORAL,CREAM),CREAM)
    if Y.MOON:                                                  # little dish antennas
        c=Y.DG[i][0]; m.tube([(c[0]-.02,.5,c[1]),(c[0]+.0,.74,c[1])],.03,SILV,8); q=M(); q.lathe([(.03,0,SILV),(.16,.04,WHITE*.96),(.25,.12,WHITE*.96),(.24,.13,CORAL),(.13,.06,WHITE*.8),(0,.03,WHITE*.7)],n=24); q.tube([(0,.03,0),(0,.2,0)],.018,CORAL,6); m.put(q,rot('z',-28)@rot('x',20),(c[0],.72,c[1]))
    m.save(f'drop{i}')
m=M(); m.lathe([(.44,0,VIO*.6),(.43,.05,VIO*1.3),(.36,.06,VIO*1.3),(.33,.012,DARK)],n=48); m.save('hole')
m=M(); m.lathe([(.13,-.6,CREAM*.7),(.13,.38,CREAM),(.15,.38,CORAL),(.15,.5,CORAL),(.1,.56,CREAM),(0,.56,CREAM)],n=28); m.save('cpost')
m=M(); m.lathe([(.24,.004,CREAM),(.235,.02,CREAM),(.17,.022,CREAM),(.15,.006,DARK),(0,.006,DARK)],n=32); m.save('cpost_rim')
# spinner plate, hinged on its upper edge line (rotates about x)
m=M(); pl=box(-.31,-.03,.31,.03).buffer(.012); m.extrude(pl,[(0,-.22,YEL),(0,.0,YEL),(0,.001,CORAL),(0,.22,CORAL)],CORAL); m.flat([np.array(pl.exterior.coords)[:-1]],-.22,YEL,-1)
m.tube([(-.36,0,0),(.36,0,0)],.03,SILV); m.save('spinner')
# --- bumpers : base, cap(moves), ring glow
for nm,r,hh in(('bump',Y.bumpers[0][2],.95),('mini',.34,.7)):
    k=r/.55; m=M()
    m.lathe([(r*1.0,0,CREAM*.45),(r*1.0,.1,CREAM*.9),(r*.93,.16,CREAM),(r*.78,.2,CREAM*.8),(r*.78,hh*.55,CREAM*.95)],n=56); m.save(nm+'_base')
    m=M(); m.lathe([(r*.8,0,np.ones(3)),(r*.86,.03,np.ones(3)),(r*.86,.13*k,np.ones(3)),(r*.8,.16*k,np.ones(3))],n=56); m.save(nm+'_ring')
    main,alt=(TURQ,CREAM) if nm=='bump' else (VIO,CREAM)
    pet=8 if nm=='bump' else 6
    def cf(t,R,y,c,pet=pet,main=main,r=r):
        u=(t*pet/(2*math.pi))%1
        return main if abs(u-.5)<.27 and R>r*.42 else c
    m=M(); q=[(r*.9,0,CREAM*.7),(r*1.02,.06,CREAM),(r*1.04,.13,CREAM),(r*.98,.2,CREAM),(r*.84,.265,CREAM),(r*.64,.31,CREAM),(r*.43,.335,CREAM),(r*.42,.335,CORAL),(r*.36,.35,CORAL)]
    m.lathe([(a,b*k,c) for a,b,c in q],n=96,colfn=cf); m.save(nm+'_cap')
    m=M(); m.lathe([(r*.35,.33*k,np.ones(3)),(r*.3,.4*k,np.ones(3)),(r*.18,.44*k,np.ones(3)),(0,.455*k,np.ones(3))],n=40); m.save(nm+'_lens')
# --- flipper (points along +x)
def taper(r0,r1,L):
    a=math.asin((r0-r1)/L); t0=math.pi/2-a
    p=[(r0*math.cos(t),r0*math.sin(t)) for t in np.linspace(t0,2*math.pi-t0,40)]+[(L+r1*math.cos(t),r1*math.sin(t)) for t in np.linspace(-t0,t0,24)]
    return Polygon(p)
m=M(); m.extrude(taper(.235,.145,Y.FL),prof(.36,.05,CORAL,CORAL*.95),CORAL*.9)
m.extrude(taper(.17,.085,Y.FL),prof(.12,.045,CREAM,CREAM*1.02),CREAM,.33)
m.lathe([(.1,.44,SILV*.8),(.1,.49,SILV),(.06,.52,SILV),(0,.52,SILV)],n=24)
m.save('flipper')
# --- ramp
P,S,H,HW,N=Y.P,Y.S,Y.H,Y.HW,Y.N
k=S<=Y.sU+.35; idx=np.where(k)[0]; m=M(); wt=.07
def sweep(lat,ver,col,nrm):
    V=[];Nn=[];Cc=[]
    for i in idx:
        a=[];b=[];c=[]
        for l,v,cc in zip(lat,ver,col):
            w=HW[i]*np.sign(l)+ (wt if abs(l)>1 else 0)*np.sign(l)
            hh=H[i]+v if v>-9 else (0 if H[i]<.75 else H[i]-.1)
            q=P[i]-N[i]*(-w); a.append((q[0],hh,q[1])); b.append(N[i][0]*nrm[0]*1.0*(1 if True else 0) if False else 0)
            c.append(cc*(1 if (int(S[i]/.42)%2 or abs(l)>=1 and v>0) else 1))
        V.append(a);Cc.append(c)
        n3=np.array([N[i][0]*nrm[0],nrm[1],N[i][1]*nrm[0]]); Nn.append([n3]*len(a))
    m.quadgrid(V,Nn,Cc)
LV=VIO*1.25
V=[];Nn=[];Cc=[]
for i in idx:
    V.append([(P[i][0]+N[i][0]*HW[i]*u,H[i]+.012,P[i][1]+N[i][1]*HW[i]*u) for u in np.linspace(-1,1,5)]);Cc.append([VIO*.88]*5);Nn.append([(0,1,0)]*5)
m.quadgrid(V,Nn,Cc)
LL=VIO*.45+np.array([.52,.5,.55])
def at(s,u):
    x=np.interp(s,S,P[:,0])+np.interp(s,S,N[:,0])*u; z=np.interp(s,S,P[:,1])+np.interp(s,S,N[:,1])*u; return (x,np.interp(s,S,H)+.03,z)
for s0 in np.arange(.35,Y.sU-.1,.56):
    if 3.9<s0<4.5 and False: continue
    k=1-.0*s0
    for sg in(1,-1):
        us=np.linspace(0,.36,5)*sg
        m.quadgrid([[at(s0+.24-abs(u)*.62,u) for u in us],[at(s0+.38-abs(u)*.62,u) for u in us]],np.tile((0,1.,0),(2,5,1)),np.tile(LL,(2,5,1)))
for sg in(1,-1):
    wh=.34
    def wall(l0,v0,c0,l1,v1,c1,nl,nv):
        V=[];Nn=[];Cc=[]
        for i in idx:
            r=[]
            for l,v in((l0,v0),(l1,v1)):
                q=P[i]+N[i]*sg*(HW[i]+l); y=H[i]+v if v is not None else (0 if H[i]<.8 else H[i]-.09)
                r.append((q[0],y,q[1]))
            V.append(r);Cc.append((c0,c1));n=np.array((N[i][0]*sg*nl,nv,N[i][1]*sg*nl));Nn.append((n,n))
        m.quadgrid(V,Nn,Cc)
    wall(0,0,VIO*.6,0,wh,VIO*1.1,-1,0); wall(0,wh,LV,wt,wh,LV,0,1); wall(wt,wh,VIO*1.05,wt,None,VIO*.6,1,0)
# rails
j=np.where(S>=Y.sU+.05)[0]
for sg in(1,-1):
    for off,dy,r in((.17,-.03,.038),(HW[-1]+.03,.27,.038)):
        m.tube([(P[i][0]+N[i][0]*sg*off,H[i]+dy,P[i][1]+N[i][1]*sg*off) for i in j],r,SILV)
for s in np.arange(Y.sU+.9,S[-1],1.35):
    i=int(np.argmin(abs(S-s))); a=np.linspace(-math.pi*.92+math.pi/2-math.pi/2,-math.pi*.08,12)
    o=HW[-1]+.05
    m.tube([(P[i][0]+math.cos(t)*o,H[i]+.27+.34*math.sin(t),P[i][1]+.0001*q) for q,t in enumerate(a)],.03,SILV*.9,8)
for s in(Y.sU+2.3,Y.sU+6.4):
    i=int(np.argmin(abs(S-s))); x=P[i][0]+(-.42 if Y.DNX<Y.UPX else .42); m.lathe([(.06,0,SILV*.5),(.06,H[i]+.25,SILV),(0,H[i]+.27,SILV)],x,P[i][1],0,12)
m.save('ramp')
# --- one way gate wire
m=M(); g=Y.gate; m.tube([(x,.45,y) for x,y in g],.035,SILV); m.tube([(x,.22,y) for x,y in g],.03,SILV)
for x,y in g[::2]: m.lathe([(.05,0,SILV*.6),(.05,.5,SILV),(0,.52,SILV)],x,y,0,12)
m.save('gate')
# --- plunger along +z from origin (head at 0)
m=M()
def lz(pr):
    t=M(); t.lathe(pr,n=28)
    o=len(m.v)
    for v,n,c in zip(t.v,t.n,t.c): m.v.append(np.array([v[0],-v[2],v[1]]));m.n.append(np.array([n[0],-n[2],n[1]]));m.c.append(c)
    m.f+= [tuple(q+o for q in f) for f in t.f]
lz([(0,0,CORAL),(.2,0,CORAL),(.25,.04,CORAL),(.25,.16,CORAL),(.2,.2,CORAL*.8),(.09,.2,SILV),(.09,2.6,SILV)])
m.save('plunger')
m=M(); m.tube([(.17*math.cos(t),.17*math.sin(t),t/(2*math.pi*8)) for t in np.linspace(0,2*math.pi*8,200)],.03,SILV,8); m.save('spring')
# --- lamps
m=M(); m.lathe([(.9,.012,np.ones(3)),(.82,.03,np.ones(3)),(0,.034,np.ones(3))],n=40); m.save('i_disc')
m=M(); m.lathe([(1.12,0,CREAM),(1.08,.02,CREAM),(.92,.022,CREAM),(.9,.005,CREAM)],n=40); m.save('i_disc_rim')
def ins(n,poly):
    W1=np.ones(3); m=M(); m.extrude(poly.buffer(-.1),[(0,.0,W1),(0,.012,W1),(.05,.03,W1)],W1); m.save('i_'+n)
    m=M(); m.extrude(poly.buffer(.1).difference(poly.buffer(-.08)),[(0,0,CREAM),(0,.012,CREAM),(.02,.02,CREAM)],CREAM); m.save('i_'+n+'_rim')
ins('arrow',Polygon([(0,-1),(.85,.55),(0,.15),(-.85,.55)]).buffer(.12))
ins('tri',Polygon([(0,-.9),(.8,.6),(-.8,.6)]).buffer(.12))
ins('gem',Polygon([(0,-1.1),(.75,-.35),(.75,.35),(0,1.1),(-.75,.35),(-.75,-.35)]).buffer(.06))
ins('star',Polygon([((1.25 if k%2==0 else .56)*math.sin(k*math.pi/5),-(1.25 if k%2==0 else .56)*math.cos(k*math.pi/5)) for k in range(10)]).buffer(.05))
ins('pill',LineString([(-.8,0),(.8,0)]).buffer(.5))

# ---------------------------------------------------------------- themed figures
def alien(arms=True):
    g=M(); k=GREEN
    g.blob((0,.30,0),(.17,.24,.14),k*.85); g.blob((0,.78,0),(.36,.30,.29),k); g.blob((0,.58,.03),(.2,.17,.18),k)
    for sg in(-1,1):
        g.blob((sg*.155,.76,.225),(.105,.15,.07),BLACK,rot('z',sg*-24)); g.blob((sg*.125,.83,.292),.028,WHITE,n=10)
        g.tube([(sg*.12,1.02,0),(sg*.2,1.17,0),(sg*.24,1.26,0)],.022,k*.9,8); g.blob((sg*.25,1.29,0),.06,C('ffd84d'),n=12)
        g.blob((sg*.1,.06,.03),(.08,.07,.12),k*.75)
        if arms: g.tube([(sg*.13,.42,.03),(sg*.29,.5,.08),(sg*.36,.68,.1)],.04,k*.9,8); g.blob((sg*.37,.71,.1),.06,k,n=12)
    g.tube([(-.07,.585,.2),(0,.56,.215),(.07,.585,.2)],.014,BLACK,6)
    return g
def astronaut():
    g=M(); w=WHITE*.96
    g.blob((0,.44,0),(.22,.27,.17),w); g.boxy((0,.5,-.2),(.34,.42,.2),C('b9c2d4')); g.blob((0,.86,0),(.235,.225,.225),w)
    g.blob((0,.86,.085),(.18,.155,.165),GOLD); g.blob((-.06,.93,.225),(.05,.025,.02),WHITE,n=10); g.boxy((0,.47,.17),(.16,.1,.05),RED)
    for sg in(-1,1):
        g.tube([(sg*.18,.58,0),(sg*.32,.5,.06),(sg*.38,.66 if sg>0 else .36,.12)],.075,w,10); g.blob((sg*.385,.7 if sg>0 else .32,.13),.085,C('8b95ad'),n=12)
        g.tube([(sg*.1,.26,0),(sg*.12,.08,.02)],.09,w,10); g.blob((sg*.12,.03,.05),(.1,.06,.14),C('8b95ad'),n=12)
    return g
def flag():
    g=M(); g.tube([(0,0,0),(0,1.25,0)],.025,SILV,8); W=.78; H0=.52
    def cloth(x0,x1,y0,y1,col,z):
        xs=np.linspace(x0,x1,12); f=lambda x:.045*math.sin(x*8)
        for sd in(1,-1): g.quadgrid([[(x+.02,1.22-y,f(x)+z*sd) for x in xs] for y in(y0,y1)],np.tile((0,0,sd*1.),(2,12,1)),np.tile(col,(2,12,1)))
    cloth(0,W,0,H0,RED,.004); cloth(.22,.31,0,H0,WHITE,.012); cloth(0,W,H0/2-.045,H0/2+.045,WHITE,.012)
    return g
def rover():
    g=M(); g.boxy((0,.2,0),(.5,.1,.8),C('c9d2e0')); g.boxy((0,.3,.05),(.36,.12,.2),C('f2b347')); g.boxy((0,.3,-.25),(.3,.16,.18),C('8b95ad'))
    for a in(-1,1):
        for b in(-.3,.3): g.blob((a*.32,.13,b),(.07,.14,.14),C('3a4157'),n=16)
    g.tube([(0,.3,-.3),(0,.62,-.34)],.02,SILV,8); g.blob((0,.66,-.36),(.16,.05,.16),WHITE,rot('x',35)); return g
def crystal(col):
    g=M()
    for x,z,h,a,b in((0,0,.8,4,0),(.22,.08,.5,-24,10),(-.2,.05,.58,20,-8),(.05,.2,.36,-6,-30)):
        q=M(); q.lathe([(.13,0,col*.6),(.15,h*.6,col),(0,h,col*1.35)],n=6); g.put(q,rot('z',a)@rot('x',b),(x,0,z))
    return g
def rocket():
    g=M(); g.lathe([(.16,0,C('8b95ad')),(.2,.1,WHITE),(.21,.75,WHITE),(.21,.76,RED),(.2,.9,RED),(.12,1.12,RED),(.03,1.27,RED),(0,1.28,RED)],n=28)
    g.blob((0,.66,.19),(.075,.075,.04),C('5fa8e8'),n=14)
    for a in(0,120,240):
        q=M(); q.extrude(Polygon([(.17,-.02),(.42,-.02),(.42,.02),(.17,.02)]),[(0,0,RED*.8),(0,.3,RED)],RED,-.08); g.put(q,rot('y',a+90))
    return g
FACE=rot('x',-48)                 # lean figures back so they look up at the player
if Y.MOON:
    m=M(); H=.6
    m.put(flag(),FACE,(-4.62,H,1.75),.9); m.put(astronaut(),FACE,(-4.05,H,.88),.8)
    m.put(rocket(),FACE@rot('z',-14),(4.12,H,1.2),.92); m.put(astronaut(),FACE@rot('y',-15),(-3.45,H,20.75),.8); m.put(rover(),rot('y',35),(2.35,H,20.45),1.0)
    m.save('props')
    g=M()                                                       # the lander
    oct_=Polygon([(.36*math.cos(math.radians(22.5+45*k)),.36*math.sin(math.radians(22.5+45*k))) for k in range(8)])
    g.extrude(oct_,[(.05,.2,GOLD*.5),(0,.26,GOLD*.85),(0,.46,GOLD),(.03,.5,GOLD*1.1)],GOLD*1.05)
    for a in range(45,360,90):
        c,s_=math.cos(math.radians(a)),math.sin(math.radians(a)); g.tube([(.3*c,.42,.3*s_),(.56*c,.05,.56*s_)],.03,GOLD*.9,8); g.tube([(.3*c,.24,.3*s_),(.5*c,.12,.5*s_)],.02,GOLD*.7,8); g.blob((.58*c,.04,.58*s_),(.1,.035,.1),SILV,n=14)
    g.extrude(Polygon([(-.2,-.2),(.2,-.2),(.27,0),(.2,.2),(-.2,.2),(-.27,0)]).buffer(.03),[(0,.5,C('8b95ad')),(0,.72,C('dfe5f0')),(.06,.82,WHITE)],C('dfe5f0'))
    for sg in(-1,1): g.blob((sg*.1,.77,.17),(.06,.05,.05),BLACK,n=12)
    g.lathe([(.09,.8,C('8b95ad')),(.09,.88,WHITE),(0,.88,C('39415f'))],0,-.03,0,18); g.tube([(.2,.75,-.12),(.27,1.0,-.16)],.014,SILV,6); g.blob((.28,1.03,-.16),(.08,.03,.08),WHITE,rot('x',30),14)
    g.save('toy'); m=M(); m.lathe([(.16,.1,np.ones(3)),(.3,.03,np.ones(3)),(0,.03,np.ones(3))],n=24); m.save('toy_glow')
    m=M(); m.put(flag(),rot('x',-30),(0,0,0),1.0); m.save('flag')
if Y.MARS:
    m=M(); H=.6
    m.put(alien(),FACE@rot('y',14),(-4.15,H,1.22),.95); m.put(alien(),FACE@rot('y',-16),(4.15,H,1.22),.95)
    m.put(crystal(C('b45cff')),rot('x',-25),(-3.35,H,.36),.6); m.put(crystal(C('ff7a4a')),rot('x',-25),(3.4,H,.4),.6)
    m.put(crystal(C('b45cff')),rot('x',-25),(-3.95,H,20.55),1.0); m.put(alien(),FACE,(-2.75,H,21.0),.85); m.put(rover(),rot('y',-35),(2.4,H,20.45),1.0)
    m.save('props')
    g=M()                                                       # flying saucer with its pilot
    g.lathe([(.12,.2,DARK),(.34,.2,C('6b7390')),(.62,.36,C('aeb8d0')),(.64,.41,WHITE),(.6,.45,C('cfd6e6')),(.36,.56,C('b45cff')),(.33,.6,C('d9a6ff')),(.27,.6,DARK),(0,.52,DARK)],n=48)
    al=alien(False); g.put(al,rot('x',-34),(0,.12,.07),.72); g.save('toy')
    m=M()
    for k in range(10): a=k*math.pi/5; m.blob((.49*math.cos(a),.505,.49*math.sin(a)),(.055,.035,.055),np.ones(3),n=12)
    m.save('toy_glow')
    for i,(c,n_,h) in enumerate(Y.DG):                          # the drop targets are aliens peeking out of their nest
        m=M(); m.extrude(Y.drops[i],prof(.3,.03,CORAL,CREAM),CREAM); m.put(alien(False),rot('x',-36),(c[0],.1,c[1]-.05),.84); m.save(f'drop{i}')
