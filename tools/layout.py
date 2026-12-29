"""Single source of truth: shapes -> physics segments + meshes."""
import json, math, os, numpy as np
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
TID=os.environ.get('TABLE','space')      # space | moon | mars
MOON=TID=='moon'; MARS=TID=='mars'
CX=-0.44; W=4.75; TOPC=4.75
def arc(cx,cy,r,a0,a1,n=60):
    return [(cx+r*math.cos(math.radians(a)),cy-r*math.sin(math.radians(a))) for a in np.linspace(a0,a1,n)]
def mir(pts): return [(2*CX-x,y) for x,y in pts]
def mx(x): return round(2*CX-x,4) if MOON else x      # the Moon table is built the other way round
def line(pts,t): return LineString(pts).buffer(t/2,quad_segs=10)
def rnd(p,r): return p.buffer(-r,quad_segs=10).buffer(r,quad_segs=10)
# playfield opening
field=Polygon(arc(0,TOPC,W,0,180,100)+[(-W,18.7),(-1.75,20.5),(-1.75,24),(.87,24),(.87,20.5),(3.87,18.7),(3.87,12),(W,12)])
lane=box(4.03,TOPC,W,19.7)
opening=unary_union([field,lane,box(3.0,12,4.1,19.05).difference(Polygon([(2.9,12),(3.86,12),(3.86,18.7),(2.9,19.3)]))])
opening=opening.difference(box(3.87,18.6,4.03,24)) if False else opening
opening=opening.difference(box(4.03,19.7,9,24))
opening=opening.buffer(.07,quad_segs=8).buffer(-.14,quad_segs=8).buffer(.07,quad_segs=8)
frame=box(-9,-7,9,23.5).difference(opening)
if frame.geom_type!='Polygon': frame=max(frame.geoms,key=lambda g:g.area)
# flippers
PIV=(-2.5,18.0); REST=28; UP=-29; FL={'moon':1.76,'mars':1.77}.get(TID,1.79)     # flipper length sets the size of the gap, tuned with tests/balance.gd
d=(math.cos(math.radians(REST)),math.sin(math.radians(REST))); n=(d[1],-d[0])
g1=(PIV[0]-d[0]*.16+n[0]*.13, PIV[1]-d[1]*.16+n[1]*.13)
g0=(-3.92,g1[1]-(g1[0]+3.92)*math.tan(math.radians(32)))
guideL=[(-4.05,13.75),(-3.93,14.35),(-3.92,g0[1]-.25),(-3.8,g0[1]+.06),g1]
slingL=[(-2.98,14.55),(-2.98,16.35),(-1.98,16.98)]
sl=Polygon(slingL).buffer(.17,quad_segs=10); sr=Polygon(mir(slingL)).buffer(.17,quad_segs=10)
wallsL=[line(guideL,.16),line(mir(guideL),.16)]
gl=line([(-3.95,8.2)]+arc(0,TOPC,3.95,180,142,30),.16)
rc=[(3.02,8.0),(3.02,5.2)]+[(3.02*math.cos(t)**1*1+0, 5.2-2.7*math.sin(t)) for t in np.linspace(.05,.72,20)]
gr=line(rc,.16)
divs=[line([(x,1.85),(x,2.6)],.2) for x in(-1.5,-.5,.5,1.5)]
# ramp centre line
UPX=mx(-1.98); DNX=mx(-3.48); YT=5.0
if MARS: UPX=-.2; YT=5.3
rr=abs(UPX-DNX)/2; L1=8.95-YT
path=[(UPX,y) for y in np.linspace(8.95,YT,40)]+arc((UPX+DNX)/2,YT,rr,*((0,180) if DNX<UPX else (180,0)),32 if not MARS else 56)[1:]+[(DNX,y) for y in np.linspace(YT,14.45,70)][1:]
P=np.array(path); S=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]
sU=L1+math.pi*rr; Hm=1.25
def hgt(s):
    if s<L1: t=s/L1; return Hm*(.55*t*t*(3-2*t)+.45*t)
    if s<sU: return Hm
    return Hm-(Hm-.72)*min(1,(s-sU)/(S[-1]-sU))
def half(s): return .62 if s<L1 else (.62-(.62-.34)*min(1,(s-L1)/(sU-L1)))
H=np.array([hgt(s) for s in S]); HW=np.array([half(s) for s in S])
T=np.gradient(P,axis=0); T/=np.hypot(T[:,0],T[:,1])[:,None]; N=np.c_[-T[:,1],T[:,0]]
Lw=P+N*HW[:,None]; Rw=P-N*HW[:,None]
ylow=min(y for (x,y),h in zip(path[:40],H[:40]) if h<.62)
rampwalls=[line([(UPX-.67,8.95),(UPX-.67,ylow+.35),(UPX,ylow-.1),(UPX+.67,ylow+.35),(UPX+.67,8.95)],.1)]
IX=1.73 if MARS else mx(.7); IW=.42 if MARS else .52
island=rnd(Polygon([(IX,7.2),(IX+IW+.08,7.55),(IX+IW,8.05),(IX-IW,8.05),(IX-IW-.08,7.55)]).buffer(.06),.05)
# standing targets : centre, facing normal, half-length
def tgt(c,nn,hl,th=.16):
    nn=np.array(nn)/np.hypot(*nn); t=np.array([-nn[1],nn[0]]); c=np.array(c)
    return Polygon([c+t*hl-nn*th,c+t*hl,c-t*hl,c-t*hl-nn*th]).buffer(.03,quad_segs=3)
TG=[]
bankA=np.array([mx(3.30),9.75]);bankB=np.array([mx(3.62),12.15])
bd=(bankB-bankA)/np.hypot(*(bankB-bankA)); bn=np.array([-bd[1],bd[0]])
if (bn[0]>0)!=MOON: bn=-bn
for t in(.16,.5,.84): TG.append((bankA+(bankB-bankA)*t,bn,.33))
TG.append((np.array([IX,8.27]),np.array([0,1.]),.36 if not MARS else .3))
MY=-.95 if MARS else 0
mA=np.array([mx(-4.4),11.5+MY]);mB=np.array([mx(-4.6),12.35+MY]); md=(mB-mA)/np.hypot(*(mB-mA)); mn=np.array([md[1],-md[0]])
if (mn[0]<0)!=MOON: mn=-mn
TG.append(((mA+mB)/2,mn,.34))
targets=[tgt(*t) for t in TG]
missback=rnd(Polygon([(mx(-4.85),10.6+MY),tuple(mA-mn*.2-md*.12),tuple(mB-mn*.2+md*.1),(mx(-4.85),12.9+MY*1.1)]).buffer(.07),.03)
bankback=rnd(Polygon([(mx(3.95),9.0),tuple(bankA-bn*.2+bd*-.12),tuple(bankB-bn*.2+bd*.12),(mx(3.95),12.75)]).buffer(.07),.03)
# drop targets on the inner right guide
if MARS: DG=[(np.array([x,6.79]),np.array([0.,1.]),.27) for x in(-2.86,-2.2,-1.54)]
elif MOON: DG=[(np.array([-3.76,y]),np.array([1.,0.]),.27) for y in(5.8,6.5,7.2)]
else: DG=[(np.array([2.83,y]),np.array([-1.,0.]),.27) for y in(5.8,6.5,7.2)]
drops=[tgt(*t,th=.1) for t in DG]
holes=[(-1.9,4.75),(-4.2,12.75)] if MARS else [(mx(-3.28),7.25),(mx(2.1),8.8)]
eject=[[.3,-12.5],[6.,-9.]] if MARS else ([[-.3,-18.5],[5.2,7.]] if MOON else [[.3,-18.5],[-5.2,7.]])
nest=rnd(Polygon([(-3.05,6.55),(-2.2,5.8),(-1.35,6.55)]).buffer(.08),.04)      # Mars only: what the aliens hide behind
spinners=[(-4.35,6.3),(3.45,6.2)]
stars=[(-3.1,9.75),(-.75,10.05),(1.75,10.35),(1.75,14.35),(-.44,15.5)]
if MOON: stars=[(2.3,10.0),(-2.6,10.75),(-2.55,14.35),(1.75,14.3),(-.44,15.5)]
if MARS: stars=[(-1.65,9.3),(1.0,9.55),(-2.9,11.6),(1.75,14.3),(-.44,15.5)]
cpost=(CX,19.05,.13)
posts=[Point(-4.05,13.75),Point(2*CX+4.05,13.75)]
divider=line([(3.95,4.38),(3.95,19.2)],.16)
divider=unary_union([divider,Polygon([(3.95,18.62),(3.95,19.2),(2.9,19.27)]).buffer(.08)])
walls=[*([nest] if MARS else []),divider,*wallsL,gl,gr,*divs]
gate=[(3.36,1.39),(3.62,1.85),(3.8,2.4),(3.9,3.1),(3.95,4.3)]
bumpers=[(-.2,4.45,.55),(1.6,4.45,.55),(.7,6.0,.55),(-2.4,2.75,.34),(2.42,2.36,.34)]
if MOON: bumpers=[(-.72,4.3,.55),(-2.52,4.65,.55),(-1.5,6.15,.55),(-2.4,2.65,.34),(2.42,2.36,.34)]
if MARS: bumpers=[(.82,4.1,.5),(2.1,4.5,.5),(1.4,5.95,.5),(-2.3,1.95,.34),(2.42,2.36,.34)]
toy={}
if MOON: toy=dict(kind='lander',r=.44,pts=[[CX,9.2],[CX,9.95],[CX,10.7],[CX,11.4],[CX,12.1],[CX,12.75]])
if MARS: toy=dict(kind='ufo',r=.56,pts=[[-2.3,10.45],[1.45,10.45]])
segs=[]
def add(poly,kind,face=None):
    rings=[poly.exterior,*poly.interiors]
    for r in rings:
        c=list(r.simplify(.002).coords)
        ccw=r.is_ccw
        for a,b in zip(c,c[1:]):
            if max(a[1],b[1])<-1 or min(a[1],b[1])>22 or min(abs(a[0]),abs(b[0]))>6: continue
            L=math.dist(a,b)
            if L<1e-5: continue
            k=kind
            if face is not None:
                nx,ny=(b[1]-a[1])/L,-(b[0]-a[0])/L
                if not ccw: nx,ny=-nx,-ny
                k=kind if nx*face[0]+ny*face[1]>.97 and L>.3 else 0
            segs.append([round(a[0],4),round(a[1],4),round(b[0],4),round(b[1],4),k])
add(frame,0)
for w in walls+rampwalls+[island,bankback,missback]: add(w,0)
fa=np.array(slingL[0]);fc=np.array(slingL[2]);fd=(fc-fa)/np.hypot(*(fc-fa)); fn=(fd[1],-fd[0])
add(sl,1,fn); add(sr,2,(-fn[0],fn[1]))
for i,t in enumerate(targets): add(t,10+i,tuple(TG[i][1]))
for i,t in enumerate(drops): add(t,20+i,tuple(DG[i][1]))
gs=[[*a,*b,3] for a,b in zip(gate,gate[1:])]
rs=[[*map(float,a),*map(float,b),0] for w in(Lw,Rw) for a,b in zip(w,w[1:])]
# lights: id,shape,x,y,rot(deg, 0=up),size,color
I=[]
def L(i,s,x,y,r,z,c): I.append(dict(id=i,shape=s,x=round(x,3),y=round(y,3),rot=r,size=z,col=c))
for k,x in enumerate((-1,0,1)): L(f'lane{k}','disc',x,2.25,0,.23,'ffd166')
YL,TU,CO,VI,CR='ffc94d','3fe0d0','ff6b5e','b48cff','fff1d6'
VT=VI                                     # the mission target is violet everywhere
if MOON: TU,VI,CR='7fd0ff','ffa94d','e8f0ff'
if MARS: TU,VI,CR='c4f04a','4fe3a0','7dffb0'
for k in range(3):
    a=(-4.33+.05*k,8.75+k*.55-(.35 if MARS else 0),-4*k,.27 if not MARS else .24); b=(3.45-.17*k,8.5+.5*k,19,.25)
    if MOON: a,b=(mx(b[0]),b[1],-b[2],b[3]),(mx(a[0]),a[1],-a[2],a[3])
    L(f'orbL{k}','arrow',*a,TU); L(f'orbR{k}','arrow',*b,TU)
for k in range(3): L(f'ramp{k}','arrow',UPX+(0 if MARS else (-.06 if MOON else .06))*k,9.5+k*.58 if not MARS else 9.42+k*.5,0 if MARS else (6 if MOON else -6),.3 if not MARS else .25,VI)
for k in range(2): L(f'jack{k}','arrow',(IX-.14*k if MARS else mx(.66-.04*k)),8.95+k*.55,14 if MARS else (-4 if MOON else 4),.27,CO)
for k in range(3):
    c=TG[k][0]+TG[k][1]*.62; L(f'tgt{k}','disc',c[0],c[1],0,.2,YL)
for k in range(9):
    a=math.radians(-160+40*k); L(f'mult{k}','disc',CX+math.sin(a)*1.62,12.75-math.cos(a)*1.62,0,.2,YL)
for k,(x,y) in enumerate(stars): L(f'star{k}','star' if TID=='space' else 'gem',x,y,0,.2 if TID=='space' else .24,CR)
for k in range(3): c=DG[k][0]+DG[k][1]*.41; L(f'drop{k}','disc',c[0],c[1],0,.1,CO)
L('miss','disc',mx(-3.86),12.05+MY,0,.2,VT)
L('core','disc',CX,12.75,0,.55,TU)
L('save','pill',CX,19.5,0,.34,CR)
L('inL','disc',-3.48,15.4,0,.17,VI);L('inR','disc',2*CX+3.48,15.4,0,.17,VI)
L('outL','tri',-4.33,15.4,180,.2,CO);L('outR','tri',2*CX+4.33,15.4,180,.2,CO)
out=dict(cx=CX,segs=segs,gate=gs,rsegs=rs,path=[[*map(float,p)] for p in P],s=[*map(float,S)],h=[*map(float,H)],
 bumpers=bumpers,piv=PIV,rest=REST,up=UP,flen=FL,lights=I,
 targets=[[float(t[0][0]),float(t[0][1]),float(t[1][0]),float(t[1][1])] for t in TG],
 holes=holes,eject=eject,toy=toy,sfull=float(sU+.3),grav=.8 if MOON else 1.0,spinners=spinners,cpost=cpost,sensors=[['lane0',-1,2.25,.3],['lane1',0,2.25,.3],['lane2',1,2.25,.3],['orbL',-4.35,7.3,.42],['orbR',3.45,7.1,.42],['inL',-3.48,15.4,.33],['inR',2*CX+3.48,15.4,.33],*[[f'star{k}',x,y,.3] for k,(x,y) in enumerate(stars)],['outL',-4.33,15.4,.33],['outR',2*CX+4.33,15.4,.33]])
if __name__=='__main__':
    json.dump(out,open(f'../game/assets/{TID}/layout.json','w'))
    print(len(segs),'segs',len(rs),'ramp', 'ylow',ylow,'S',S[-1])
