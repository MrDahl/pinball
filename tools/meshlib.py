"""Mesh toolkit shared by all tables."""
import math, os, numpy as np, mapbox_earcut as ec
from shapely.geometry import Polygon, Point, LineString, box
A=f"../game/assets/{os.environ.get('TABLE','space')}/"; COMMON='../game/assets/common/'
def C(h): return np.array([int(h[i:i+2],16)/255 for i in(0,2,4)])
SILV=C('c9d2e0')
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
        # sharp corners can fold the inset outline; then let shapely compute a clean one
        q=Polygon(tops[0],tops[1:])
        if not q.is_valid:
            q=poly.buffer(-prof[-1][0],join_style=2); q=max(q.geoms,key=lambda g:g.area) if hasattr(q,'geoms') else q
            tops=[np.array(r.coords)[:-1] for r in(q.exterior,*q.interiors)] if not q.is_empty else tops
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
