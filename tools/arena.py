"""The arena tables: Neonbyen, Skoven, Maskinen and Blockforge. Layout, meshes and artwork in one place.
Each table has its own outline and its own elements; only flippers, launcher and drain are shared."""
import json, os, sys, io, random, cairosvg
from meshlib import *
from shapely.ops import unary_union
from shapely.affinity import translate, rotate as srot, scale as sscale
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw
TID=os.environ['TABLE']; NEON=TID=='neon'; FOR=TID=='forest'; MAC=TID=='machine'; BLK=TID=='blockforge'
CX=-0.44; W=4.75; ONE=np.ones(3)
def mir(pts): return [(2*CX-x,y) for x,y in pts]
def line(pts,t): return LineString(pts).buffer(t/2,quad_segs=10)
def rnd(p,r): return p.buffer(-r,quad_segs=8).buffer(r,quad_segs=8)
def circ(x,y,r): return Point(x,y).buffer(r,quad_segs=14)
def spline(pts,n=14):
    P=np.array([2*np.array(pts[0])-np.array(pts[1]),*pts,2*np.array(pts[-1])-np.array(pts[-2])],float); o=[]
    for i in range(1,len(P)-2):
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*((2*P[i])+(P[i+1]-P[i-1])*t+(2*P[i-1]-5*P[i]+4*P[i+1]-P[i+2])*t*t+(3*P[i]-P[i-1]-3*P[i+1]+P[i+2])*t**3))
    return [tuple(q) for q in o]+[tuple(P[-2])]
# ---------------------------------------------------------------- outline
if NEON:
    outer=[(W,3.2),(2.45,.55),(-2.45,.55),(-W,3.2)]; YS=17.6; XB=(-1.35,.47); gate=[(3.95,2.42),(3.95,4.3)]
if MAC:
    outer=[(W,2.3),(3.25,.45),(-3.95,.45),(-W,1.3)]; YS=18.7; XB=(-1.75,.87); gate=[(3.95,1.42),(3.95,4.3)]
if FOR:
    outer=spline([(W,4.0),(4.5,2.2),(3.4,.85),(1.6,.3),(-.4,.6),(-2.0,.25),(-3.7,.95),(-4.62,2.6),(-4.4,4.5),(-4.72,6.6),(-4.72,8.6),(-4.42,10.0),(-W,12.0)]); YS=18.7; XB=(-1.75,.87); gate=spline([(3.52,1.02),(3.78,2.0),(3.92,3.1),(3.95,4.3)],5)
if BLK:
    q_=np.linspace(0,math.pi/2,16); outer=[(2.2+2.55*math.cos(t),3.2-2.7*math.sin(t)) for t in q_]+[(-2.4-2.35*math.sin(t),3.1-2.6*math.cos(t)) for t in q_]; YS=18.7; XB=(-1.75,.87); gate=spline([(3.3,.765),(3.72,1.7),(3.92,3.0),(3.95,4.3)],5)
def slopex(y): return 3.87-(3.87-XB[1])*(y-YS)/(20.5-YS)
field=Polygon([*outer,(-W,YS),(XB[0],20.5),(XB[0],24),(XB[1],24),(XB[1],20.5),(3.87,YS),(3.87,12),(W,12)])
cut=Polygon([(3.8,12),(4.1,12),(4.1,YS+.35),(slopex(YS+.35),YS+.35),(3.8,YS)])
opening=unary_union([field,box(4.03,outer[0][1],W,19.7),cut]).difference(box(4.03,19.7,9,24)).buffer(.07,quad_segs=8).buffer(-.14,quad_segs=8).buffer(.07,quad_segs=8)
frame=box(-9,-7,9,23.5).difference(opening); frame=frame if frame.geom_type=='Polygon' else max(frame.geoms,key=lambda g:g.area)
wedge=unary_union([line([(3.95,4.38),(3.95,YS+.5)],.16),Polygon([(3.95,YS-.08),(3.95,YS+.5),(slopex(YS+.5),YS+.5)]).buffer(.08)])
PIV=(-2.5,18.0); REST=28; UP=-29; FL={'neon':1.57,'forest':1.755,'machine':1.745,'blockforge':1.775}[TID]      # sets the drain gap, tuned with tests/balance.gd
d=(math.cos(math.radians(REST)),math.sin(math.radians(REST))); n=(d[1],-d[0])
g1=(PIV[0]-d[0]*.16+n[0]*.13,PIV[1]-d[1]*.16+n[1]*.13)
if NEON: guideL=[(-3.86,14.1),(-3.86,14.6),(-3.86,15.8),g1]                 # long straight feeds, no slingshots
elif FOR: guideL=spline([(-4.05,13.8),(-3.9,15.0),(-3.85,16.2),(-3.45,17.25),g1],8)
else: guideL=[(-4.05,13.75),(-3.95,14.3),(-3.95,16.9),(-3.8,17.15),g1]
guides=[line(guideL,.16),line(mir(guideL),.16)]
posts=[(guideL[0][0],guideL[0][1]),(2*CX-guideL[0][0],guideL[0][1])]
segs=[]; solids=[]; el=0
def add(poly,kind,face=None):
    for r in(poly.exterior,*poly.interiors):
        c=list(r.simplify(.002).coords); ccw=r.is_ccw
        for a,b in zip(c,c[1:]):
            if max(a[1],b[1])<-1 or min(a[1],b[1])>22 or min(abs(a[0]),abs(b[0]))>6: continue
            q=math.dist(a,b)
            if q<1e-5: continue
            k=kind
            if face is not None:
                nx,ny=(b[1]-a[1])/q,-(b[0]-a[0])/q
                if not ccw: nx,ny=-nx,-ny
                k=kind if nx*face[0]+ny*face[1]>.9 else 0
            segs.append([round(a[0],4),round(a[1],4),round(b[0],4),round(b[1],4),k])
def solid(p,kind=0,face=None): add(p,kind,face); solids.append(p); return p
solid(frame); solid(wedge); [solid(g) for g in guides]
I=[]
def L(i,s,x,y,r,z,c): I.append(dict(id=i,shape=s,x=round(x,3),y=round(y,3),rot=r,size=z,col=c))
sensors=[['outL',-4.4,15.4,.33],['outR',2*CX+4.4,15.4,.33]]; bumpers=[]; X={}
OUTC='ff8a3c' if BLK else 'ff5b7a' if NEON else ('ff8a5c' if FOR else 'ff5a3c')
L('outL','tri',-4.4,15.4,180,.19,OUTC); L('outR','tri',2*CX+4.4,15.4,180,.19,OUTC)
L('save','pill',CX,19.5,0,.34,{'neon':'5cf2ff','forest':'fff3c4','machine':'ffc23d','blockforge':'fff3c4'}[TID])
def slab(c,nn,hl,th): 
    nn=np.array(nn,float)/np.hypot(*nn); t=np.array([-nn[1],nn[0]]); c=np.array(c)
    return Polygon([c+t*hl-nn*th,c+t*hl,c-t*hl,c-t*hl-nn*th])
# ---------------------------------------------------------------- elements
if NEON:
    COLS,ROWS=7,4; bricks=[]
    for r in range(ROWS):
        for c in range(COLS):
            x,y=CX+(c-3)*.93,3.75+r*.62; bricks.append((x,y)); add(box(x-.4,y-.2,x+.4,y+.2).buffer(-.06).buffer(.06,quad_segs=3),100+el); el+=1
    IL=[(-2.72,9.75),(-2.42,10.62)]; isl=[line(IL,.2),line(mir(IL),.2)]; [solid(p) for p in isl]
    # tube entrances on both sides; low walls keep the ball in the mouth
    TL=[(-4.33,9.3),(-4.33,3.6),(-4.2,2.95),(-3.7,2.4),(-3.1,2.1),(-2.7,2.05)]; TR=[(3.42,9.3),(3.42,3.6),(3.3,2.95),(2.85,2.4),(2.3,2.1),(1.9,2.05)]
    mouth=[line([(-3.86,9.5),(-3.86,7.75),(-4.7,6.95)],.12),line([(2.95,9.5),(2.95,7.75),(3.87,6.95)],.12)]; [solid(p) for p in mouth]
    def tb(P):
        Q=spline(P,10); s=np.r_[0,np.cumsum(np.hypot(*np.diff(np.array(Q),axis=0).T))]
        return Q,[float(min(.95,q*.55)) if q<s[-1]-1.2 else float(.95*max(0,(s[-1]-q)/1.2)) for q in s]
    X['tubes']=[dict(pts=tb(TL)[0],h=tb(TL)[1],speed=15,exit=[8,-1]),dict(pts=tb(TR)[0],h=tb(TR)[1],speed=15,exit=[-8,-1])]
    X['flips']=[[-2.32,10.85,1,1.22,24,-32],[2*CX+2.32,10.85,-1,1.22,24,-32]]
    X['disc']=[CX,13.55,1.2,8.5]; X['bricks']=bricks
    LET=[(-3.45,12.4),(-1.62,8.3),(.74,8.3),(2.57,12.4)]; X['letters']=LET
    for k,(x,y) in enumerate(LET): sensors.append([f'let{k}',x,y,.36])
    for k in range(3): L(f'tl{k}','arrow',-4.3+.1*k,9.95+.5*k,-4,.23,'ff4fd8'); L(f'tr{k}','arrow',3.38-.1*k,9.95+.5*k,4,.23,'ff4fd8')
    for k in range(5): L(f'pw{k}','disc',CX+(k-2)*.62,16.1+abs(k-2)*-.12,0,.15,'ffe14d')
    launch,auto=[21.8,27.0],[24.5,26.5]
if FOR:
    river=spline([(-2.35,.6),(-1.7,1.9),(-.2,3.3),(.75,4.6),(.55,6.0),(-.5,7.3),(-1.7,8.6),(-2.5,10.0)],10); POND=(-2.75,11.05,1.12)
    X['flow']=dict(pts=river,r=.72,k=2.6,pond=POND)
    bumpers=[[-3.35,3.5,.5,13.5],[1.05,2.1,.42,12.5],[2.45,3.35,.55,14],[-1.75,5.6,.48,13],[1.95,7.4,.42,12.5],[-2.62,15.3,.36,9.5],[2*CX+2.62,15.3,.36,9.5]]
    LOG=[(3.36,9.75),(3.36,8.4),(3.36,6.6),(3.3,4.75)]; logp=Polygon([(2.93,5.35),(3.9,4.95),(3.9,9.35),(2.93,9.35)]).buffer(-.08).buffer(.08); solid(logp); X['trap']=[3.05,5.5,.7,3.6]
    X['tubes']=[dict(pts=LOG,h=[0,0,0,0],speed=11,exit=[-2.5,-15])]; X['log']=LOG
    hed=line([(3.9,11.45),(3.45,12.33)],.16); solid(hed)
    X['flips']=[[3.32,12.48,-1,1.25,26,-32]]
    ANI=[('fox',-4.22,6.1,.36),('hare',1.45,9.75,.34),('hedgehog',-.75,12.6,.34),('squirrel',1.3,13.7,.33)]; X['animals']=ANI
    for a,x,y,r in ANI: add(circ(x,y,r),100+el); el+=1
    ITEMS=[(-2.75,7.3),(.35,7.75),(-.25,10.35),(2.55,10.6),(-2.55,13.6),(.3,15.2)]; X['items']=ITEMS
    for k,(x,y) in enumerate(ITEMS): sensors.append([f'item{k}',x,y,.32])
    X['pits']=[dict(x=POND[0],y=POND[1],r=.34,vmax=11,time=1.05,exit=[7.4,-17.5],jit=1.6,rest=16,hide=True)]
    for k in range(3): L(f'log{k}','arrow',3.3-.12*k,10.25+.45*k,8,.22,'ffd36b')
    for k in range(4): L(f'sea{k}','disc',CX+(k-1.5)*.72,17.0-.1*(1.5-abs(k-1.5)),0,.2,('ff9ecb','ffe14d','ff8a3c','a8e4ff')[k])
    launch,auto=[21.8,27.0],[24.0,26.4]
if MAC:
    BX=CX; head=rnd(Polygon([(BX,1.2),(BX+1.85,1.55),(BX+1.85,3.35),(BX+1.3,4.3),(BX-1.3,4.3),(BX-1.85,3.35),(BX-1.85,1.55)]),.08); add(head,100+el,(0,1)); solids.append(head); el+=1
    PL=[(BX-.87,4.52),(BX,4.52),(BX+.87,4.52)]; X['plates']=PL
    for x,y in PL: add(box(x-.41,y-.1,x+.41,y+.14).buffer(-.03).buffer(.03),100+el); el+=1
    X['head']=[BX,2.75]
    LAS=[((-3.78,8.9),(-2.05,8.9)),((1.17,8.9),(2.9,8.9))]; X['lasers']=LAS
    for a,b in LAS:
        add(line([a,b],.08),100+el); el+=1
        for q in(a,b): solid(circ(*q,.15))
    GEN=[((-4.52,13.0),(1,-.05)),((3.64,13.0),(-1,-.05))]; X['gens']=[[*c,*nn] for c,nn in GEN]
    for c,nn in GEN: add(slab(c,nn,.42,.3).buffer(.04),100+el); el+=1
    X['movers']=[dict(r=.44,a=[-3.55,6.35],b=[-1.55,6.35],w=1.5,ph=0),dict(r=.44,a=[2.67,6.35],b=[.67,6.35],w=1.5,ph=math.pi)]
    X['belts']=[[-4.75,5.4,.92,6.6],[2.95,5.4,.92,6.6]]
    rails=[line([(-3.78,10.2),(-3.78,11.6)],.12),line([(2.9,10.2),(2.9,11.6)],.12)]; [solid(p) for p in rails]
    X['pits']=[dict(x=BX,y=10.9,r=.36,vmax=26,time=1.0,exit=[0,-27],jit=1.2,rest=9,hide=False)]
    kb=rnd(Polygon([(-3.08,14.35),(-2.72,14.05),(-2.42,14.4),(-2.42,16.15),(-1.98,16.9),(-2.12,17.05),(-3.08,16.4)]).buffer(.04),.03); kbr=Polygon(mir(list(kb.exterior.coords)))
    solid(kb,1,(1,0)); solid(kbr,2,(-1,0)); X['kick']=1
    for k in range(10): L(f'hp{k}','disc',BX+(k-4.5)*.42,13.75,0,.15,'ff4a35' if k<3 else ('ffb02e' if k<6 else '6fe08a'))
    L('mag','disc',BX,10.9,0,.42,'5cc8ff')
    for k in range(2): L(f'gen{k}','disc',(-3.75,2.87)[k],13.0,0,.17,'5cc8ff')
    for k in range(3): L(f'aim{k}','arrow',BX,6.0+k*.6+1.5,0,.27,'ff4a35')
    launch,auto=[21.2,27.0],[24.0,26.8]
if BLK:
    # islands: a hill on the left, a mountain with a mine shaft in the middle and right
    HILL=Polygon([(-3.72,10.35),(-2.72,7.8),(-2.72,6.6),(-3.72,5.0)]).buffer(-.05).buffer(.05,quad_segs=4)
    MOUNT=Polygon([(-1.4,7.8),(.95,7.8),(.95,6.35),(2.05,6.35),(2.05,9.35),(2.9,9.35),(2.9,6.05),(.75,5.2),(-1.4,6.7)]).buffer(-.06,join_style=2).buffer(.06,quad_segs=4)
    solid(HILL); solid(MOUNT)
    bumpers=[[-1.78,4.0,.52,16],[-.42,2.75,.52,16],[.94,4.0,.52,16]]
    a_,b_=np.array((-3.72,10.35)),np.array((-2.72,7.8)); t_=(b_-a_)/np.hypot(*(b_-a_)); nn=(-t_[1],t_[0]); ORE=[(*(a_+t_*(.52+.86*k)+np.array(nn)*.1),*nn) for k in range(3)]
    FORGE=[(-1.03+.81*k,7.94,0,1) for k in range(3)]; LAN=[(-4.6,12.35,1,0),(3.72,12.35,-1,0),(2.475,9.5,0,1)]
    for q in ORE+FORGE+LAN: add(slab(q[:2],q[2:],.35,.28).buffer(.03,quad_segs=3),100+el); el+=1
    X['ores']=[list(map(float,q)) for q in ORE]; X['forge']=FORGE; X['lanterns']=LAN
    RAIL=[(1.5,7.45,0),(1.5,6.6,.12),(1.5,5.6,.75),(1.35,4.4,1.05),(.75,2.75,1.12),(-.7,1.55,1.15),(-2.4,1.6,1.15),(-3.75,3.0,1.12),(-4.2,5.2,1.05),(-4.25,8.0,.9),(-4.2,10.4,.7),(-3.95,12.0,.5),(-3.55,13.35,.3)]
    ra=np.array([spline([(x,z) for x,y,z in RAIL],9),spline([(y,z) for x,y,z in RAIL],9)]); RP=[(float(ra[0][i][0]),float(ra[1][i][0]),max(0.,float(ra[0][i][1]))) for i in range(len(ra[0]))]
    X['tubes']=[dict(pts=[q[:2] for q in RP],h=[q[2] for q in RP],speed=9.5,exit=[.3,6])]
    CORE=(CX,12.1); X['kick_to']=[8,-8]; X['core']=CORE; X['movers']=[dict(r=.52,a=CORE,b=CORE,w=0,ph=0)]
    for k,(x,y) in(('wayL',(-4.25,5.6)),('wayR',(3.42,5.6)),('orbL',(-4.25,7.4)),('orbR',(3.42,7.4))): sensors.append([k,x,y,.42])
    kb=rnd(Polygon([(-3.08,14.35),(-2.72,14.05),(-2.42,14.4),(-2.42,16.15),(-1.98,16.9),(-2.12,17.05),(-3.08,16.4)]).buffer(.04),.03); kbr=Polygon(mir(list(kb.exterior.coords)))
    solid(kb,1,(1,0)); solid(kbr,2,(-1,0)); X['kick']=1
    RC=('e0a05a','c9d3df','63e6ff')
    for i,q in enumerate(ORE):
        for j in range(3): L(f'r{i}{j}','sq',q[0]+q[2]*(.42+.3*j),q[1]+q[3]*(.42+.3*j),-25,.11,RC[i])
    for k in range(3):
        L(f'f{k}','arrow',FORGE[k][0],8.62,0,.2,'ff8a2c'); L(f'wL{k}','arrow',-2.75-.3*k,13.1-.62*k,-26,.22,'7dff8a'); L(f'wR{k}','arrow',3.4,10.9-.55*k,0,.22,'7dff8a'); L(f'wM{k}','arrow',1.5,9.75-.55*k,0,.22,'ffb52e')
    for k,q in enumerate(LAN): L(f'l{k}','sq',q[0]+q[2]*.55,q[1]+q[3]*.55,0,.15,'ffd76a')
    for k in range(6): t=math.radians(-150+60*k); L(f'm{k}','sq',CORE[0]+1.02*math.cos(t),CORE[1]+1.02*math.sin(t),0,.17,('7dff8a','63e6ff','ff8a2c','ffe14d','9aa8ff','ff6be0')[k])
    launch,auto=[21.8,27.0],[24.0,26.6]
out=dict(cx=CX,segs=segs,gate=[[*a,*b,3] for a,b in zip(gate,gate[1:])],rsegs=[],path=[[99,-99],[99,-98]],s=[0,1],h=[0,0],bumpers=bumpers,piv=PIV,rest=REST,up=UP,flen=FL,lights=I,targets=[],sensors=sensors,
 holes=[],spinners=[],cpost=[99,99,.1],toy={},grav=1.0,sfull=9.0,eject=[],elements=el,launch=launch,auto=auto,**X)
json.dump(out,open(A+'layout.json','w')); print(TID,len(segs),'segs',el,'elements')
if len(sys.argv)>1 and sys.argv[1]=='layout': sys.exit()
# ================================================================ meshes
PAL={'neon':dict(top='15122e',side='241c4d',trim='2a2160',flip='ff4fd8',fin='fff',dark='0b0920'),
 'forest':dict(top='2f5d3a',side='6b4a2f',trim='c9995a',flip='e8742f',fin='fff1d6',dark='1d3323'),
 'blockforge':dict(top='5fae4a',side='8a5f3e',trim='b98250',flip='d9793a',fin='c3ccd8',dark='1a2430'),
 'machine':dict(top='2c3038',side='565d6b',trim='e8932a',flip='e8932a',fin='e9edf4',dark='15171c')}[TID]
P={k:C(v if len(v)==6 else 'ffffff') for k,v in PAL.items()}
m=M()
if BLK: exec(open('blockforge.py').read())
else: m.extrude(frame,prof(.62,.07,P['side'],P['trim'],.07,topc=P['top']),P['top'])
walls=[wedge,*guides]+(isl if NEON else [])+([hed] if FOR else [])+(rails if MAC else [])
for w in walls: m.extrude(w,prof(.52,.05,P['side'],P['trim']),P['trim'])
for x,y in posts:
    m.lathe([(.15,0,P['trim']*.5),(.15,.42,P['trim']),(.1,.52,P['fin']),(0,.56,P['fin'])],x,y,0,24)
if MAC:
    for p in(kb,kbr): m.extrude(p,prof(.5,.05,P['side'],P['trim'],.06,topc=P['side']),P['side']*.8)
    for a,b in LAS:
        for q in(a,b): m.lathe([(.17,0,P['side']*.6),(.17,.3,P['side']),(.13,.36,C('ff5a3c')),(.13,.5,C('ff8a6a')),(0,.52,C('ff8a6a'))],*q,0,20)
    for sx,sy in((-4.35,.75),(3.75,.75),(-3.9,20.3),(-3.3,20.8),(2.4,20.7),(3.0,20.3)): screw(m,sx if abs(sx)>4 else sx,sy if sy>2 else -.0,.6,.11) if sy>2 else None
if NEON:
    for p in mouth: m.extrude(p,prof(.45,.04,P['side'],P['trim']),P['trim'])
m.save('table')
m=M(); m.tube([(x,.45,y) for x,y in gate],.035,SILV); m.tube([(x,.22,y) for x,y in gate],.03,SILV)
for x,y in(gate[0],gate[-1]): m.lathe([(.05,0,SILV*.6),(.05,.5,SILV),(0,.52,SILV)],x,y,0,12)
m.save('gate')
def taper(r0,r1,q):
    t0=math.pi/2-math.asin((r0-r1)/q)
    return Polygon([(r0*math.cos(t),r0*math.sin(t)) for t in np.linspace(t0,2*math.pi-t0,40)]+[(q+r1*math.cos(t),r1*math.sin(t)) for t in np.linspace(-t0,t0,24)])
m=M(); m.extrude(taper(.235,.145,FL),prof(.36,.05,P['flip'],P['flip']),P['flip']*.9); m.extrude(taper(.17,.085,FL),prof(.12,.045,P['fin'],P['fin']),P['fin'],.33)
m.lathe([(.1,.44,SILV*.8),(.1,.49,SILV),(0,.52,SILV)],n=24); m.save('flipper')
def zaxis(pr):
    t=M(); t.lathe(pr,n=28); g=M(); g.put(t,rot('x',90)); return g
k=P['flip']; m=M(); m.put(zaxis([(0,0,k),(.2,0,k),(.25,.04,k),(.25,.16,k),(.2,.2,k*.8),(.09,.2,SILV),(.09,2.6,SILV)])); m.save('plunger')
m=M(); m.tube([(.17*math.cos(t),.17*math.sin(t),t/(2*math.pi*8)) for t in np.linspace(0,2*math.pi*8,200)],.03,SILV,8); m.save('spring')
pr=M()                                            # static decoration
if BLK: blk_props()
random.seed(4)
if NEON:
    CY,MA=C('38e8ff'),C('ff3fc8')
    def strip(polys,name):
        g=M()
        for q in polys:
            for r in(q.exterior,*q.interiors):
                b=LineString([c for c in r.coords]).buffer(.035).intersection(box(-4.99,-.3,4.99,21.2))
                for z in(b.geoms if hasattr(b,'geoms') else [b]):
                    if z.area>.01: g.extrude(z,[(0,0,ONE),(.01,.03,ONE)],ONE,.62 if q is frame else .52)
        g.save(name)
    strip([frame],'glowA'); strip([wedge,*guides,*isl,*mouth],'glowB')
    g=M(); b=box(-.4,-.2,.4,.2).buffer(-.05).buffer(.05); g.extrude(b,[(0,0,ONE*.35),(0,.3,ONE*.8),(.05,.36,ONE)],ONE*.82); g.save('brick')
    g=M(); g.extrude(box(-.3,-.1,.3,.1).buffer(-.04).buffer(.04),[(0,0,ONE),(.02,.015,ONE)],ONE,.36); g.save('brick_core')
    for i,(TT) in enumerate((TL,TR)):
        Q,h=tb(TT); g=M(); pts=[(x,.3+z,y) for (x,y),z in zip(Q,h)]; g.tube(pts,.36,ONE,20); g.save(f'tube{i}')
        g=M()
        for f in(0,.2,.4,.6,.8,.99):
            j=min(int(f*(len(pts)-1)),len(pts)-2); a,b_=np.array(pts[j]),np.array(pts[j+1]); t=(b_-a)/np.linalg.norm(b_-a); u=np.cross(t,[0,1,0]); u/=np.linalg.norm(u); w_=np.cross(u,t)
            g.tube([a+.38*(math.cos(q)*u+math.sin(q)*w_) for q in np.linspace(0,2*math.pi,26)],.03,ONE,8)
        g.save(f'tube{i}_rings')
    g=M(); g.lathe([(1.2,.0,C('2a2160')),(1.17,.03,C('4a3aa8')),(1.0,.032,C('191338')),(.3,.034,C('191338')),(.28,.05,C('4a3aa8')),(0,.055,C('4a3aa8'))],n=64); g.save('disc')
    g=M()
    for a in range(3):
        arc_=[(math.cos(t)*.72,.05,math.sin(t)*.72) for t in np.linspace(a*2.094,a*2.094+1.45,18)]; g.tube(arc_,.035,ONE,8); e=np.array(arc_[-1]); t=a*2.094+1.45
        for sg in(-1,1): g.tube([e,e+np.array([math.cos(t)*sg*.16+math.sin(t)*.2,0,math.sin(t)*sg*.16-math.cos(t)*.2])],.035,ONE,8)
    g.save('disc_glow')
    GL={'n':[[(-.6,.9),(-.6,-.9),(.6,.9),(.6,-.9)]],'e':[[(.55,-.9),(-.55,-.9),(-.55,.9),(.55,.9)],[(-.55,0),(.35,0)]],'o':[[(.62*math.cos(t),.92*math.sin(t)) for t in np.linspace(0,2*math.pi,30)]]}
    for k_,ps in GL.items():
        g=M()
        for q in ps:
            q=np.array(q)*.34; g.tube([(a,.05,b) for a,b in LineString(q).segmentize(.04).coords],.04,ONE,8)
        g.save('let_'+k_)
    # skyline on the plateau
    def tower(x,z,w,h,c,win):
        t=M(); t.boxy((0,h/2,0),(w,h,w*.8),c,.03)
        for a in np.arange(-w/2+.09,w/2-.03,.13):
            for y in np.arange(.12,h-.08,.15):
                if random.random()<.6: t.boxy((a,y,w*.4),(.06,.07,.02),win,.004)
        pr.put(t,rot('x',-48),(x,.6,z),1)
    for x,z,w,h,c,wn in((-4.55,1.75,.42,1.05,'3a2f7a','5cf2ff'),(-4.05,1.35,.4,.9,'4b2a78','ff7ae0'),(-3.55,.82,.42,.65,'2f3a80','ffe14d'),(-3.05,.42,.36,.42,'4b2a78','5cf2ff'),(4.6,1.8,.4,1.1,'4b2a78','ff7ae0'),(4.12,1.3,.42,.85,'2f3a80','ffe14d'),(3.6,.8,.4,.7,'3a2f7a','5cf2ff'),(3.1,.42,.36,.42,'4b2a78','ff7ae0')): tower(x,z,w,h,C(c),C(wn))
    pr.save('props')
if FOR:
    def ped(g,x,z,s=1): pass
    def mush(r,h,cap,spot,stem):
        b=M(); b.lathe([(r*.62,0,stem*.5),(r*.55,h*.3,stem),(r*.5,h*.62,stem)],n=36)
        c=M(); c.lathe([(r*.5,-.04,stem*.8),(r*.98,.02,cap*.7),(r*1.05,.09,cap*.9),(r*1.0,.2,cap),(r*.8,.36,cap),(r*.48,.47,cap*1.06),(0,.52,cap*1.08)],n=48)
        rr=random.Random(3)
        for a,q,s in((.4,.0,.2),(.9,.62,.15),(2.2,.6,.17),(3.5,.66,.13),(4.6,.58,.18),(5.6,.68,.12)):
            y=.52-.42*(q**2.2); c.blob((math.cos(a)*q*r,y,math.sin(a)*q*r),(s*r,.035,s*r),spot,n=14)
        return b,c
    for nm,r,col in(('mushA',.5,'e2483d'),('mushB',.42,'e08a2e'),('stump',.36,None)):
        if col: b,c=mush(r,.8,C(col),C('fff4dc'),C('f3e3c0')); b.save(nm+'_base'); c.save(nm+'_cap')
        else:
            b=M(); b.lathe([(r*1.12,0,C('4a3020')),(r,.12,C('7a5234')),(r*.97,.4,C('8a5d3a'))],n=30); b.save(nm+'_base')
            c=M(); c.lathe([(r*.97,0,C('8a5d3a')),(r*.93,.05,C('d8ae74')),(r*.62,.052,C('d8ae74')),(r*.6,.053,C('b98a52')),(r*.52,.054,C('b98a52')),(r*.5,.055,C('d8ae74')),(r*.3,.056,C('d8ae74')),(r*.28,.057,C('b98a52')),(r*.2,.058,C('b98a52')),(r*.18,.059,C('d8ae74')),(0,.06,C('d8ae74'))],n=36); c.save(nm+'_cap')
    # hollow log : bark tube with open ends and two knot holes
    g=M(); bark,inn=C('7a5032'),C('d8ae74')
    a=np.linspace(-.12*math.pi,1.12*math.pi,30); ys=np.linspace(9.35,5.05,40)
    f=lambda t,y:.43+.018*math.sin(t*11)+.012*math.sin(y*7+t*3)
    g.quadgrid([[(3.36+math.cos(t)*f(t,y),.12+math.sin(t)*f(t,y)*1.3,y) for t in a] for y in ys],[[(math.cos(t),math.sin(t),0) for t in a] for y in ys],[[bark*(.8+.25*(math.sin(t*11)>0)+.08*math.sin(y*9)) for t in a] for y in ys])
    for y,sg in((9.35,1),(5.05,-1)):
        g.quadgrid([[(3.36+math.cos(t)*r,.12+math.sin(t)*r*1.3,y) for t in a] for r in(.34,.44)],np.tile((0,0,sg),(2,30,1)),np.tile(inn,(2,30,1)))
    for x,y,q in((3.05,8.6,.12),(3.6,6.0,.14)): g.lathe([(q,.0,bark*.8),(q*.9,.16,bark),(q*.6,.17,inn),(0,.17,inn*.8)],x,y,.55,14)
    for x,y in((3.2,7.3),(3.45,7.9),(3.25,5.7)): g.blob((x,.68,y),(.17,.05,.22),C('5fa04a'))
    g.save('log')
    def eye(g,x,y,z,s=.035): g.blob((x,y,z),s,BLACK,n=10); g.blob((x-.01,y+.015,z+s*.7),s*.35,WHITE,n=8)
    def animal(k):
        g=M()
        if k=='fox':
            o,w=C('e8742f'),C('fff1de'); g.blob((0,.3,0),(.24,.3,.2),o); g.blob((0,.24,.13),(.13,.2,.1),w); g.blob((0,.72,.02),(.27,.23,.22),o); g.blob((0,.65,.2),(.13,.1,.13),w); g.blob((0,.68,.33),.04,BLACK,n=10)
            for s in(-1,1):
                e=M(); e.lathe([(.1,0,o),(.0,.2,BLACK)],n=10); g.put(e,rot('z',-14*s),(s*.17,.86,0)); eye(g,s*.11,.77,.2)
            g.tube([(.12,.15,-.1),(.38,.2,-.1),(.45,.45,-.06)],.09,o,10); g.blob((.46,.52,-.05),(.1,.13,.1),w)
        if k=='hare':
            o,w=C('b99a78'),C('f6e8d4'); g.blob((0,.3,0),(.23,.3,.2),o); g.blob((0,.26,.12),(.13,.2,.1),w); g.blob((0,.7,.03),(.22,.21,.2),o); g.blob((0,.64,.18),(.1,.08,.08),w); g.blob((0,.68,.26),.03,C('e07a8a'),n=8)
            for s in(-1,1): g.blob((s*.1,1.05,-.02),(.065,.27,.045),o,rot('z',-9*s)); g.blob((s*.1,1.05,.02),(.035,.2,.03),C('f0b8b0'),rot('z',-9*s)); eye(g,s*.1,.75,.18)
        if k=='hedgehog':
            o,w=C('6b4c35'),C('ecd3ab'); g.blob((0,.3,-.02),(.33,.31,.28),o); g.blob((0,.3,.2),(.19,.17,.18),w); g.blob((0,.31,.39),.04,BLACK,n=10)
            for i in range(46):
                t,q=i*2.4,.25+.72*((i%23)/23); d_=np.array([math.cos(t)*math.sin(q*1.7),math.cos(q*1.7)*1.0,math.sin(t)*math.sin(q*1.7)])
                if d_[2]>.55: continue
                c0=np.array([0,.3,-.02])+d_*np.array([.3,.28,.26]); g.tube([c0,c0+d_*.12],.018,C('c9a57c'),5)
            for s in(-1,1): eye(g,s*.09,.38,.33)
        if k=='squirrel':
            o,w=C('b8542c'),C('fbe3c8'); g.blob((0,.28,0),(.19,.27,.17),o); g.blob((0,.25,.1),(.11,.18,.09),w); g.blob((0,.64,.03),(.19,.18,.18),o); g.blob((0,.59,.17),(.09,.07,.07),w); g.blob((0,.62,.24),.028,BLACK,n=8)
            for s in(-1,1):
                e=M(); e.lathe([(.06,0,o),(0,.17,o*.6)],n=8); g.put(e,rot('z',-10*s),(s*.12,.76,0)); eye(g,s*.09,.69,.17)
            g.tube([(0,.1,-.16),(.16,.3,-.26),(.2,.62,-.24),(.06,.86,-.2)],.13,o*1.1,12); g.blob((0,.33,.2),.06,C('8a5a2c'),n=10)
        return g
    for a,x,y,r in ANI:
        g=M(); g.lathe([(r*1.02,0,C('4a3020')),(r,.1,C('7a5234')),(r*.8,.13,C('5c3b24')),(0,.13,C('5c3b24'))],n=30); g.save(a+'_hole'); g=M(); g.put(animal(a),rot('x',-38),(0,.08,.04),.92); g.save(a)
    # frog on a lily pad
    g=M(); gr=C('7cc93f'); g.blob((0,.14,0),(.27,.15,.25),gr); g.blob((0,.12,.14),(.23,.1,.16),C('dff0a0'))
    for s in(-1,1): g.blob((s*.14,.29,.1),.085,gr); eye(g,s*.14,.32,.17,.045); g.blob((s*.27,.07,-.08),(.12,.08,.17),gr*.9)
    g.save('frog')
    g=M(); pad=Polygon([(0,0)]+[(.42*math.cos(t),.42*math.sin(t)) for t in np.linspace(.3,2*math.pi-.1,30)]); g.extrude(pad,[(0,0,C('3f8a3a')),(.02,.03,C('57a84a'))],C('57a84a')); g.save('pad')
    for nm,fn in(('it0','fl'),('it1','be'),('it2','nu'),('it3','sn')):
        g=M()
        if fn=='fl':
            for i in range(6): t=i*math.pi/3; g.blob((.14*math.cos(t),.05,.14*math.sin(t)),(.1,.035,.1),C('ff9ecb'),n=12)
            g.blob((0,.08,0),.075,C('ffe14d'),n=12)
        if fn=='be':
            for x,z in((-.09,.05),(.09,.05),(0,-.09)): g.blob((x,.09,z),.1,C('e0344a'),n=14)
            g.blob((0,.15,-.02),(.12,.02,.06),C('5fa04a'),n=10)
        if fn=='nu': g.blob((0,.09,.03),(.12,.1,.15),C('c98a44')); g.blob((0,.11,-.07),(.14,.09,.09),C('7a4a26')); g.tube([(0,.13,-.14),(0,.17,-.21)],.02,C('5c3b24'),6)
        if fn=='sn':
            for i in range(3): t=i*math.pi/3; g.tube([(-.2*math.cos(t),.06,-.2*math.sin(t)),(.2*math.cos(t),.06,.2*math.sin(t))],.025,C('eaf8ff'),6)
            for i in range(6): t=i*math.pi/3; g.blob((.2*math.cos(t),.06,.2*math.sin(t)),.04,WHITE,n=8)
        g.save(nm)
    # trees : trunks are props, crowns are tinted by season
    crowns=M(); fir=M(); snow=M()
    def tree(x,z,s):
        t=M(); t.tube([(0,0,0),(0,.55,0)],.09,C('6b4a2f'),10); pr.put(t,rot('x',-45),(x,.58,z),s)
        c=M()
        for a,b,e,r in((0,.85,0,.36),(-.25,.7,.05,.26),(.26,.72,.04,.27),(.02,1.12,0,.26),(-.1,.72,.18,.22)): c.blob((a,b,e),r,ONE*(.86+.14*random.random()),n=18)
        crowns.put(c,rot('x',-45),(x,.58,z),s)
        q=M(); q.blob((0,1.27,.02),(.24,.12,.22),WHITE); q.blob((-.27,.9,.05),(.2,.08,.18),WHITE); q.blob((.28,.92,.04),(.2,.08,.18),WHITE); snow.put(q,rot('x',-45),(x,.58,z),s)
    def firt(x,z,s):
        t=M(); t.tube([(0,0,0),(0,.3,0)],.08,C('5c3b24'),8)
        for i,(r,y) in enumerate(((.38,.22),(.31,.5),(.23,.77))): t.lathe([(r,y,C('2f6b3f')),(r*.9,y+.05,C('3a8049')),(0,y+.42,C('4a9458'))],n=14)
        pr.put(t,rot('x',-45),(x,.58,z),s)
        q=M()
        for r,y in((.3,.38),(.23,.66),(.15,.95)): q.lathe([(r*.8,y,WHITE),(0,y+.27,WHITE)],n=14)
        snow.put(q,rot('x',-45),(x,.6,z+.02),s)
    for x,z,s in((-4.6,1.75,.72),(4.62,1.8,.7),(-4.3,20.55,.95),(3.35,20.75,.9)): tree(x,z,s)
    for x,z,s in((-4.2,.95,.5),(4.15,1.0,.5),(-3.75,.62,.4),(-3.45,20.95,.75),(2.45,20.9,.7),(-4.75,20.0,.6),(4.85,1.0,.42)): firt(x,z,s)
    for i in range(26):
        x,z=random.uniform(-4.9,4.9),random.choice((random.uniform(.2,1.4),random.uniform(19.6,21.2)))
        if frame.buffer(-.2).contains(Point(x,z)): pr.blob((x,.62,z),(.12*random.uniform(.7,1.4),.05,.1),C(random.choice(('4b8a4a','3f7a43','8b949c'))),n=10)
    pr.save('props'); crowns.save('crowns')
    ground=frame.buffer(-.17).intersection(box(-5.4,-5,5.4,22)); bl=unary_union([sscale(circ(random.uniform(-5,5),random.uniform(.6,2.2) if i%2 else random.uniform(18.8,21.4),random.uniform(.25,.55)),1.3,.8) for i in range(46)]).intersection(ground)
    for q in(bl.geoms if hasattr(bl,'geoms') else [bl]):
        if q.geom_type=='Polygon' and q.area>.05: snow.extrude(q.simplify(.01),[(0,0,WHITE*.9),(.04,.035,WHITE)],WHITE,.59)
    snow.save('snow')
if MAC:
    ST,DK,OR,YE,RE=C('8b93a3'),C('3a404c'),C('e8932a'),C('ffc23d'),C('ff4a35')
    # the Guardian: seen from above it faces the player
    g=M(); g.extrude(head,[(0,0,DK*.6),(0,.4,DK),(.0,.75,ST*.8),(.1,.9,ST),(.22,.92,ST*.9)],ST*.78)
    face=rnd(Polygon([(BX-1.0,1.95),(BX+1.0,1.95),(BX+1.2,2.75),(BX+.85,3.65),(BX-.85,3.65),(BX-1.2,2.75)]),.1); g.extrude(face,[(0,0,DK),(.0,.1,DK*1.2),(.05,.14,DK*1.3)],DK*1.15,.9)
    for sx in(-1,1):
        g.lathe([(.3,.0,DK),(.3,.7,ST*.7),(.24,.84,OR),(.14,.86,OR),(.12,.8,DK),(0,.8,DK)],BX+sx*2.02,2.45,0,26); g.tube([(BX+sx*2.02,.8,2.45),(BX+sx*2.2,1.35,2.2)],.03,ST,8); g.blob((BX+sx*2.2,1.38,2.19),.07,RE,n=12)
        for y in(1.8,3.2): screw(g,BX+sx*1.55,y,.9,.1)
    for i in range(7): g.boxy((BX+(i-3)*.27,.62,4.27),(.13,.36,.12),DK*.7 if i%2 else ST*1.15,.02)
    for i in range(5): g.extrude(Polygon([(BX-.95+i*.4,1.62),(BX-.75+i*.4,1.62),(BX-.65+i*.4,1.82),(BX-.85+i*.4,1.82)]),[(0,0,YE),(.01,.02,YE)],YE,.91)
    g.save('boss')
    g=M(); g.lathe([(.66,0,DK*.6),(.66,.1,ST),(.56,.16,ST*1.1),(.52,.08,DK*.5)],n=48); g.save('boss_rim'); g=M(); g.lathe([(.53,.06,ONE),(.4,.17,ONE),(.2,.23,ONE),(0,.24,ONE)],n=40); g.save('boss_eye'); g=M(); g.lathe([(.2,.0,BLACK),(.17,.05,BLACK),(.05,.07,BLACK),(0,.07,BLACK)],n=28); g.blob((-.06,.07,-.06),(.05,.02,.05),WHITE,n=10); g.save('boss_pupil')
    g=M(); b=box(-.41,-.1,.41,.14).buffer(-.03).buffer(.03); g.extrude(b,[(0,.05,ST*.5),(0,.6,ST),(.03,.66,ST*1.15)],ST*1.05)
    for i in range(4): g.extrude(Polygon([(-.34+i*.19,-.05),(-.25+i*.19,-.05),(-.19+i*.19,.09),(-.28+i*.19,.09)]),[(0,0,YE),(.005,.015,YE)],YE,.66)
    g.save('plate')
    g=M(); g.lathe([(.4,.08,DK*.7),(.44,.16,ST*.8),(.44,.46,ST),(.36,.56,ST*1.1),(.3,.57,OR),(.2,.58,OR),(.18,.54,DK),(0,.54,DK)],n=36)
    for i in range(6): t=i*math.pi/3; g.blob((.4*math.cos(t),.32,.4*math.sin(t)),(.1,.1,.1),ST*1.1,n=10)
    g.save('fist')
    g=M(); g.boxy((0,.2,0),(1,.16,.18),ST*.9,.02); g.save('arm')
    for nm,sx in(('gen0',1),('gen1',-1)):
        c,nn=GEN[0 if sx>0 else 1]; g=M(); g.extrude(slab(c,nn,.42,.3).buffer(.04),prof(.6,.05,DK,ST),ST*.85)
        for i in range(4): g.tube([(c[0]-nn[0]*.2,.62,c[1]-.3+i*.2),(c[0]-nn[0]*.02,.62,c[1]-.3+i*.2)],.05,C('d98a4a'),8)
        g.save(nm)
    g=M(); g.lathe([(.62,0,DK),(.6,.05,ST),(.5,.055,OR),(.46,.03,DK)],n=48); g.save('mag_rim')
    def gear(r,k_,h,c):
        t=M(); pts=[]
        for i in range(k_*4): a=i*2*math.pi/(k_*4); rr=r if i%4<2 else r*.82; pts.append((rr*math.cos(a),rr*math.sin(a)))
        t.extrude(Polygon(pts).buffer(-.015).buffer(.015),[(0,0,c*.5),(0,h-.03,c),(.03,h,c*1.1)],c); t.lathe([(r*.35,h,DK),(r*.3,h+.08,ST),(0,h+.08,ST)],n=18); return t
    for nm,r,k_ in(('gearA',.62,12),('gearB',.42,9)): gear(r,k_,.16,ST if nm=='gearA' else OR).save(nm)
    # pipes and vents on the plateau
    for z in(20.55,20.8,21.05): pr.tube([(-4.9,.7,z-.35),(-3.7,.7,z-.35),(-3.2,.7,z),(-2.0,.7,z)],.07,(OR,ST,DK*1.6)[int((z-20.5)*4)%3],10)
    for i in range(6): pr.boxy((2.0+i*.26,.66,20.75),(.13,.12,.6),DK*1.3 if i%2 else ST*.8,.02)
    for x in np.arange(-4.6,4.7,.46):
        q=Polygon([(x,.12),(x+.22,.12),(x+.1,.27),(x-.12,.27)]); 
        pr.extrude(q,[(0,0,YE),(.01,.015,YE)],YE*.95,.6)
    pr.save('props')
# ================================================================ artwork
def svg_open(w=2048): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-5 0 10 21" width="{w}" height="{int(w*2.1)}">'
def bake(svg,name,w=2048,ao_k=.85,glow=None):
    im=Image.open(io.BytesIO(cairosvg.svg2png(svg.encode()))).convert('RGB'); q=51.2; H=int(21*q); mk=Image.new('L',(512,H),0); dr=ImageDraw.Draw(mk)
    for g in solids:
        dr.polygon([((x+5)*q,y*q) for x,y in g.exterior.coords],fill=255)
        for r in g.interiors: dr.polygon([((x+5)*q,y*q) for x,y in r.coords],fill=0)
    for x,y,r,*_ in bumpers: dr.ellipse([(x+5-r)*q,(y-r)*q,(x+5+r)*q,(y+r)*q],fill=255)
    m_=np.asarray(mk)/255.; ao=.55*gaussian_filter(m_,5)+.5*gaussian_filter(m_,15)+.35*gaussian_filter(m_,38); mul=np.clip(1.06-ao*ao_k,.22,1)
    mul=np.asarray(Image.fromarray((mul*255).astype('uint8')).resize(im.size,Image.BICUBIC))/255.; arr=np.asarray(im)/255.; arr=arr*mul[...,None]
    if glow is not None:                          # light spilling from the neon tubes onto the floor
        for polys,col in glow:
            k2=Image.new('L',(512,H),0); d2=ImageDraw.Draw(k2)
            for g in polys:
                for r in(g.exterior,*g.interiors): d2.line([((x+5)*q,y*q) for x,y in r.coords],fill=255,width=4)
            s_=np.asarray(k2)/255.; s_=2.2*gaussian_filter(s_,9)+1.6*gaussian_filter(s_,26); s_=np.asarray(Image.fromarray((np.clip(s_,0,1)*255).astype('uint8')).resize(im.size,Image.BICUBIC))/255.
            arr=arr+s_[...,None]*col*.42*(1-np.clip(1-mul[...,None],0,1)*.3)
    Image.fromarray((np.clip(arr,0,1)*255).astype('uint8')).save(A+name)
def poly(p): return 'M'+' L'.join(f'{x:.3f} {y:.3f}' for x,y in p)
random.seed(9)
if BLK: blk_art()
if NEON:
    o=[svg_open()]; a=o.append
    a('<defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#120c30"/><stop offset=".55" stop-color="#1b1145"/><stop offset="1" stop-color="#3a1458"/></linearGradient><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd24d"/><stop offset=".55" stop-color="#ff6a7a"/><stop offset="1" stop-color="#ff2fb0"/></linearGradient></defs><rect x="-5" width="10" height="21" fill="url(#b)"/>')
    # perspective grid running up the table
    for k in range(-14,15): a(f'<line x1="{CX+k*.42}" y1="7.3" x2="{CX+k*1.15}" y2="21" stroke="#7a3cff" stroke-width=".03" opacity=".55"/>')
    y=7.3; st=.28
    while y<21: a(f'<line x1="-5" y1="{y:.3f}" x2="5" y2="{y:.3f}" stroke="#7a3cff" stroke-width=".03" opacity=".5"/>'); y+=st; st*=1.16
    a(f'<clipPath id="c"><rect x="-5" y="13" width="10" height="7.1"/></clipPath><g clip-path="url(#c)"><circle cx="{CX}" cy="19.6" r="2.35" fill="url(#s)"/>')
    for i,h in enumerate((.07,.1,.13,.17,.21,.25)): a(f'<rect x="-4" y="{17.75+i*.42}" width="7" height="{h}" fill="#33124f"/>')
    a('</g>')
    a(f'<rect x="{CX-3.35}" y="3.35" width="6.7" height="2.65" rx=".18" fill="#0d0826" stroke="#38e8ff" stroke-width=".035" opacity=".9"/>')
    for (x,y) in bricks: a(f'<rect x="{x-.4:.3f}" y="{y-.2:.3f}" width=".8" height=".4" rx=".07" fill="none" stroke="#5a48b8" stroke-width=".025"/>')
    a(f'<circle cx="{CX}" cy="13.55" r="1.38" fill="#0d0826" stroke="#ff3fc8" stroke-width=".05"/>')
    for x,y in LET: a(f'<rect x="{x-.44}" y="{y-.5}" width=".88" height="1.0" rx=".16" fill="#0d0826" stroke="#8a5cff" stroke-width=".035"/>')
    for x in(-4.35,3.47): a(f'<rect x="{x-.33}" y="14.6" width=".66" height="2.3" rx=".18" fill="#5a1040" opacity=".8"/>')
    for x,y,r in((-3.0,1.35,.12),(2.0,1.2,.1),(-1.1,1.0,.07),(.9,1.45,.06),(-1.9,2.5,.06),(1.5,2.6,.08)): a(f'<path d="M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r}Z" fill="#fff"/>')
    a('<rect x="4.03" y="3" width=".8" height="17" fill="#0d0826"/>')
    for i in range(11): y=16.6-i*1.05; a(f'<path d="M4.17 {y} L4.39 {y-.24} L4.61 {y}" fill="none" stroke="#38e8ff" stroke-width=".07" stroke-linecap="round" stroke-linejoin="round" opacity="{.95-i*.07}"/>')
    a('</svg>'); bake(''.join(o),'playfield.png',glow=[([frame],C('ff3fc8')),([wedge,*guides,*isl,*mouth],C('38e8ff'))])
if FOR:
    SEA=[dict(g=('6fb253','5fa24b','4a8a45'),pa='7cc05c',path='d9b98a',riv='4aa8dc',riv2='8fd6f2',bank='c9ab78',dots=('ff9ecb','fff3a0','ffffff'),n=170),
         dict(g=('93b84a','7fa840','5f8f3a'),pa='a6c654',path='e6c98c',riv='3f9cd2',riv2='84cdec',bank='d8bd84',dots=('ffe14d','e0344a','fff3a0'),n=120),
         dict(g=('c98f45','b87838','96592f'),pa='d8a052',path='c9a070',riv='4a8fae',riv2='86bcd0',bank='a87f55',dots=('e0532e','ffb02e','8a3c22'),n=260),
         dict(g=('a9bfd2','9ab2c8','7f9ab4'),pa='c4d5e3',path='8ba4bb',riv='6fb4d6',riv2='b8e2f2',bank='d9e6ef',dots=('ffffff','ffffff','b8d4e4'),n=200)]
    for si,S_ in enumerate(SEA):
        random.seed(21); o=[svg_open(1400)]; a=o.append
        a(f'<defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#{S_["g"][0]}"/><stop offset=".55" stop-color="#{S_["g"][1]}"/><stop offset="1" stop-color="#{S_["g"][2]}"/></linearGradient></defs><rect x="-5" width="10" height="21" fill="url(#b)"/>')
        for i in range(26):
            x,y,r=random.uniform(-5,4),random.uniform(0,20),random.uniform(.5,1.3); a(f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{r:.2f}" ry="{r*.6:.2f}" fill="#{S_["pa"]}" opacity=".35"/>')
        # trails that show the shots
        for pth in('M.1 17.4 C.4 14 2.6 12.6 3.3 9.8','M-.9 17.3 C-1.6 15 -3.6 14 -4.2 9 S-4.0 7.0 -4.0 6.6','M-.44 17.2 C-.3 14 1.2 12.3 .7 9 S1.3 6.8 1.7 5.6'): a(f'<path d="{pth}" fill="none" stroke="#{S_["path"]}" stroke-width=".62" stroke-linecap="round" opacity=".55"/><path d="{pth}" fill="none" stroke="#{S_["path"]}" stroke-width=".4" stroke-linecap="round" opacity=".6"/>')
        a(f'<path d="{poly(river)}" fill="none" stroke="#{S_["bank"]}" stroke-width="1.62" stroke-linecap="round"/><circle cx="{POND[0]}" cy="{POND[1]}" r="1.3" fill="#{S_["bank"]}"/>')
        a(f'<path d="{poly(river)}" fill="none" stroke="#{S_["riv"]}" stroke-width="1.32" stroke-linecap="round"/><circle cx="{POND[0]}" cy="{POND[1]}" r="1.14" fill="#{S_["riv"]}"/><path d="{poly(river)}" fill="none" stroke="#{S_["riv2"]}" stroke-width=".75" stroke-linecap="round" opacity=".35"/>')
        for r in(.95,.7,.45): a(f'<circle cx="{POND[0]}" cy="{POND[1]}" r="{r}" fill="none" stroke="#{S_["riv2"]}" stroke-width=".05" stroke-dasharray="{r*1.6:.2f} {r*.5:.2f}" opacity=".8"/>')
        if si==3:
            for q in((-1.4,2.2,.5),(.4,4.2,.6),(0,6.7,.5),(-2.2,9.2,.4),(-3.1,11.3,.6)): a(f'<path d="M{q[0]-q[2]} {q[1]} l{q[2]*.7} {q[2]*.25} l{q[2]*.3} {-q[2]*.5} m{-q[2]*.3} {q[2]*.5} l{q[2]*.8} {q[2]*.45}" fill="none" stroke="#7fb8d4" stroke-width=".035"/>')
        rv=unary_union([LineString(river).buffer(.85),circ(*POND[:2],1.35)])
        for i in range(S_['n']):
            x,y=random.uniform(-4.7,3.85),random.uniform(.4,20)
            if rv.contains(Point(x,y)) and si!=2: continue
            c=random.choice(S_['dots']); r=random.uniform(.035,.075)
            if si==2: a(f'<path d="M{x:.2f} {y:.2f} q{r*1.4:.3f} {-r*1.6:.3f} {r*2.8:.3f} 0 q{-r*1.4:.3f} {r*1.6:.3f} {-r*2.8:.3f} 0Z" fill="#{c}" transform="rotate({random.randint(0,180)} {x:.2f} {y:.2f})"/>')
            else: a(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.3f}" fill="#{c}" opacity=".85"/>')
        for i in range(90):
            x,y=random.uniform(-4.7,3.8),random.uniform(.5,20)
            if not rv.contains(Point(x,y)): a(f'<path d="M{x:.2f} {y:.2f} l-.07 -.16 M{x:.2f} {y:.2f} l0 -.2 M{x:.2f} {y:.2f} l.08 -.15" stroke="#{S_["g"][2]}" stroke-width=".03" stroke-linecap="round" opacity=".7"/>')
        for x,y in ITEMS: a(f'<circle cx="{x}" cy="{y}" r=".34" fill="#{S_["g"][2]}" opacity=".55"/><circle cx="{x}" cy="{y}" r=".34" fill="none" stroke="#fff" stroke-width=".03" stroke-dasharray=".1 .08" opacity=".7"/>')
        for x in(-4.33,3.45): a(f'<rect x="{x-.33}" y="14.5" width=".66" height="2.6" rx=".25" fill="#7a3a22" opacity=".5"/>')
        for i,r in enumerate((3.0,2.3)): a(f'<circle cx="{CX}" cy="21.0" r="{r}" fill="#{S_["g"][2]}" opacity=".6"/>')
        a(f'<rect x="4.03" y="4" width=".8" height="16" fill="#5c3b24"/>')
        for i in range(24): y=4.3+i*.65; a(f'<rect x="4.05" y="{y}" width=".7" height=".55" rx=".06" fill="#{"8a5d3a" if i%2 else "7a5032"}"/>')
        for i in range(8): y=16.4-i*1.3; a(f'<path d="M4.2 {y} L4.39 {y-.22} L4.58 {y}" fill="none" stroke="#ffe9b8" stroke-width=".07" stroke-linecap="round" stroke-linejoin="round" opacity="{.95-i*.09}"/>')
        a('</svg>'); bake(''.join(o),f'playfield{si}.png' if si else 'playfield.png',1400,.7)
if MAC:
    o=[svg_open()]; a=o.append
    a('<defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4a5160"/><stop offset=".5" stop-color="#59616f"/><stop offset="1" stop-color="#3c424e"/></linearGradient><radialGradient id="r" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#ff4a35" stop-opacity=".55"/><stop offset="1" stop-color="#ff4a35" stop-opacity="0"/></radialGradient><pattern id="h" width=".5" height=".5" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width=".5" height=".5" fill="#1f2229"/><rect width=".25" height=".5" fill="#ffb52e"/></pattern></defs><rect x="-5" width="10" height="21" fill="url(#b)"/>')
    for x in range(-5,5,2):
        for y in range(0,21,2):
            c=random.choice(('525a68','4b5261','5f6776','565e6c')); a(f'<rect x="{x+.03}" y="{y+.03}" width="1.94" height="1.94" rx=".08" fill="#{c}"/>')
            for dx,dy in((.16,.16),(1.84,.16),(.16,1.84),(1.84,1.84)): a(f'<circle cx="{x+dx}" cy="{y+dy}" r=".045" fill="#2f343e"/><circle cx="{x+dx-.012}" cy="{y+dy-.015}" r=".022" fill="#9aa3b3"/>')
    a(f'<circle cx="{BX}" cy="3.4" r="4.2" fill="url(#r)"/>')
    a(f'<rect x="{BX-2.2}" y="4.95" width="4.4" height=".22" fill="url(#h)"/>')
    for bx in(-4.75,2.95):
        a(f'<rect x="{bx-.06}" y="5.3" width="1.04" height="6.8" fill="#1f2229"/><rect x="{bx}" y="5.4" width=".92" height="6.6" fill="#2b2f38"/>')
        for i in range(17): a(f'<rect x="{bx}" y="{5.45+i*.39}" width=".92" height=".05" fill="#3d434f"/>')
    a(f'<path d="M-3.6 6.35 H-1.5 M.62 6.35 H2.7" stroke="#22262e" stroke-width=".34" stroke-linecap="round"/><path d="M-3.6 6.35 H-1.5 M.62 6.35 H2.7" stroke="#ffb52e" stroke-width=".04" stroke-dasharray=".18 .14"/>')
    for p in('M-1.06 10.9 H-2.6 V12.4 H-3.6','M.18 10.9 H1.7 V12.4 H2.7',f'M{BX} 11.5 V13.4',f'M{BX} 10.3 V7.6'): a(f'<path d="{p}" fill="none" stroke="#23272f" stroke-width=".2" stroke-linejoin="round" stroke-linecap="round"/><path d="{p}" fill="none" stroke="#5cc8ff" stroke-width=".06" stroke-linejoin="round" stroke-linecap="round"/>')
    a(f'<rect x="{BX-2.3}" y="13.42" width="4.6" height=".66" rx=".14" fill="#1b1e24" stroke="#ffb52e" stroke-width=".04"/>')
    a(f'<circle cx="{BX}" cy="10.9" r=".95" fill="#23272f" stroke="#5cc8ff" stroke-width=".05" stroke-dasharray=".3 .14"/>')
    for i in range(5): a(f'<path d="M{CX-1.7+i*.08} {17.3+i*.62} L{CX} {16.7+i*.62} L{CX+1.7-i*.08} {17.3+i*.62}" fill="none" stroke="#ffb52e" stroke-width=".12" opacity="{.5-i*.08}"/>')
    for x in(-4.35,3.47): a(f'<rect x="{x-.33}" y="14.5" width=".66" height="2.6" fill="url(#h)" opacity=".55"/>')
    for i in range(20):
        x,y=random.uniform(-3.4,2.6),random.uniform(6,19); t=random.randint(0,180); a(f'<path d="M{x:.2f} {y:.2f} l{random.uniform(.2,.6):.2f} 0" stroke="#a8b0bf" stroke-width=".018" opacity=".5" transform="rotate({t} {x:.2f} {y:.2f})"/>')
    a('<rect x="4.03" y="2" width=".8" height="18" fill="#23272f"/>')
    for i in range(12): y=16.6-i*1.05; a(f'<path d="M4.17 {y} L4.39 {y-.24} L4.61 {y}" fill="none" stroke="#ffb52e" stroke-width=".07" stroke-linecap="round" stroke-linejoin="round" opacity="{.95-i*.065}"/>')
    a('</svg>'); bake(''.join(o),'playfield.png')
