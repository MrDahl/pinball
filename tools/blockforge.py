"""Meshes and artwork for Blockforge: a landscape of bevelled blocks. Run by arena.py, in its namespace."""
G1,G2,G3=C('5c9c4c'),C('4f8c46'),C('74ab56'); SOIL,SOIL2=C('8a5f3e'),C('a5764d'); RK,RK2,RK3=C('7f8894'),C('6b7480'),C('98a2ae'); DARK=C('3a4350'); COP,COP2=C('d9793a'),C('f0a05c'); STE=C('b9c4d0')
WD,WD2,LEAF,LEAF2=C('9a6a3e'),C('c08a52'),C('3f8f48'),C('57ad55'); SND=C('e2c88e'); BRK,BRK2=C('5b4a50'),C('74595c'); FIRE=C('ff9a3c')
rb=random.Random(12)
def q4(g,a,b,c,d,n,c0,c1):
    o=len(g.v)
    for p,k in((a,c0),(b,c0),(c,c1),(d,c1)): g.v.append(np.array(p,float)); g.n.append(np.array(n,float)); g.c.append(k)
    g.tri(o,o+1,o+2); g.tri(o,o+2,o+3)
def cube(g,p,h0,h1,top,side,b=.035,hide=None):
    """One flat-shaded block with a bright bevel. hide(mid) gives the height that a neighbour covers on that side."""
    if p.geom_type!='Polygon' or p.area<.002: return
    p=p.simplify(.004); c=np.array(p.exterior.coords)[:-1]
    if not p.exterior.is_ccw: c=c[::-1]
    e=np.roll(c,-1,0)-c; l=np.hypot(e[:,0],e[:,1]); en=np.c_[e[:,1],-e[:,0]]/l[:,None]; b=min(b,.25*math.sqrt(p.area),(h1-h0)*.4)
    pn=np.roll(en,1,0); vn=en+pn; vn/=np.maximum((vn*en).sum(1),.35)[:,None]; q=c-vn*b
    if not Polygon(q).is_valid or Polygon(q).area<=0: q=c; b=0
    for i in range(len(c)):
        j=(i+1)%len(c); n=(en[i][0],0,en[i][1]); lo=h0 if hide is None else max(h0,hide((c[i]+c[j])/2+en[i]*.05))
        if lo<h1-b-1e-3: q4(g,(c[i][0],lo,c[i][1]),(c[j][0],lo,c[j][1]),(c[j][0],h1-b,c[j][1]),(c[i][0],h1-b,c[i][1]),n,side*(.62+.3*min(1,lo)),side)
        if b>0: q4(g,(c[i][0],h1-b,c[i][1]),(c[j][0],h1-b,c[j][1]),(q[j][0],h1,q[j][1]),(q[i][0],h1,q[i][1]),(n[0]*.7,.7,n[2]*.7),top*1.05,top*1.12)
    g.flat([q],h1,top)
def bx(g,x,y,w,d,h0,h1,top,side=None,b=.03): cube(g,box(x-w/2,y-d/2,x+w/2,y+d/2),h0,h1,top,top*.82 if side is None else side,b)
def jit(c,k=.07): return c*(1+rb.uniform(-k,k))
S=.46
def terrain(g,poly,height,look,region=None):
    x0,y0,x1,y1=(region or box(*poly.bounds)).bounds; H={}
    cells=[(i,j) for i in range(math.floor((x0-CX)/S),math.ceil((x1-CX)/S)) for j in range(math.floor(y0/S),math.ceil(y1/S))]
    for i,j in cells: H[i,j]=height(CX+(i+.5)*S,(j+.5)*S)
    for i,j in cells:
        sq=box(CX+i*S,j*S,CX+(i+1)*S,(j+1)*S); p=sq.intersection(poly)
        if p.is_empty: continue
        x,y=CX+(i+.5)*S,(j+.5)*S; top,side=look(x,y,H[i,j]); top,side=jit(top),jit(side); full=p.area>S*S*.999
        nb=lambda m_: H.get((math.floor((m_[0]-CX)/S),math.floor(m_[1]/S)),0) if poly.contains(Point(*m_)) else 0
        for q in(p.geoms if hasattr(p,'geoms') else [p]): cube(g,q,0,H[i,j],top,side,hide=nb)
def fr_h(x,y):
    d=field.distance(Point(x,y)); r=rb.random()
    if y>19: return round((.55+.16*int(min(3,d*1.3))+(.16 if r>.7 else 0)),2)
    return round(.55+.17*int(min(4,d*1.7))+(.17 if r>.72 else 0),2)
def fr_l(x,y,h):
    if y<5.2: return (G1 if rb.random()<.6 else G2,SOIL) if h<.95 else ((RK,RK2) if h<1.2 else (RK2,DARK))
    if y>19: return (DARK*1.5,DARK) if rb.random()<.5 else (RK2,DARK)
    return (G1 if rb.random()<.55 else (G2 if rb.random()<.8 else G3),SOIL)
terrain(m,frame,fr_h,fr_l,box(-5.75,-1.4,5.75,22.6))
def hill_h(x,y): return .52+(.18 if x<-3.1 else 0)+(.17 if 5.4<y<8.2 and x<-3.1 else 0)
terrain(m,HILL,hill_h,lambda x,y,h:(G1 if rb.random()<.6 else G3,SOIL))
def mo_h(x,y): return .52 if x>2.1 and y>8.2 else (.62 if y>7.3 else .72+.2*(rb.random()>.5)+(.2 if -.6<x<.9 and y<6.9 else 0))
def mo_l(x,y,h): return (BRK,BRK2) if x<.9 and y>6.7 else ((G2,RK2) if x>2.1 and y>7.3 else (rb.choice((RK,RK2,RK3)),RK2))
# the shaft has a roof, so the hill continues over the closed end of the mine lane
terrain(m,MOUNT,mo_h,mo_l)
for p_ in(kb,kbr):
    m.extrude(p_,prof(.5,.05,RK2,COP),RK2); q_=p_.buffer(-.13); m.extrude(max(q_.geoms,key=lambda g:g.area) if hasattr(q_,'geoms') else q_,[(0,0,COP),(0,.05,COP),(.03,.08,COP2)],COP2,.47)
    sx=1 if p_ is kb else -1; x0=p_.centroid.x-sx*.08
    for z in(14.75,15.35,15.95): bx(m,x0,z,.4,.3,.5,.66,STE,DARK*1.6); bx(m,x0+sx*.02,z,.16,.12,.66,.72,COP2,COP)
def blk_props():
    g=pr
    # smeltery: chimney, hopper and copper pipes behind the three hatches
    bx(g,-.95,7.1,.62,.55,.6,1.5,BRK2,BRK); bx(g,-.95,7.1,.4,.34,1.5,1.62,DARK,DARK); bx(g,-.1,7.05,.75,.5,.6,1.1,COP,COP*.75); bx(g,-.1,7.05,.5,.3,1.1,1.17,COP2,COP)
    bx(g,.62,7.1,.36,.5,.6,1.25,STE,STE*.7); g.tube([(-.6,1.3,7.1),(-.35,1.3,7.05),(-.3,1.05,7.05)],.07,COP2,10)
    for k,q in enumerate(FORGE): bx(g,q[0],7.62,.7,.22,.55,.9,BRK2,BRK)
    # timber frame around the shaft
    for x in(.98,2.02): bx(g,x,6.6,.16,.2,.4,1.05,WD2,WD); bx(g,x,7.9,.16,.2,.4,.85,WD2,WD)
    bx(g,1.5,6.5,1.25,.18,.95,1.12,WD2,WD)
    def tree(x,z,h0,s=1.):
        bx(g,x,z,.16*s,.16*s,h0,h0+.55*s,WD2,WD)
        for dx,dz,w,a,b_ in((0,0,.62,.42,.72),(.06,-.05,.44,.72,.98),(-.02,.02,.24,.98,1.14)): bx(g,x+dx*s,z+dz*s,w*s,w*s,h0+a*s,h0+b_*s,jit(LEAF2 if a>.6 else LEAF),LEAF*.8)
    def fir(x,z,h0,s=1.):
        bx(g,x,z,.12*s,.12*s,h0,h0+.3*s,WD2,WD)
        for w,a in((.56,.25),(.42,.5),(.28,.75),(.13,1.0)): bx(g,x,z,w*s,w*s,h0+a*s,h0+(a+.25)*s,jit(C('3c8a6a')),C('2b6a52'))
    for q in((-3.42,6.1,.7,.62),(-2.86,7.2,.55,.5),(-4.55,.75,1.0,.95),(-3.85,.32,1.0,.8),(4.62,.8,1.0,.95),(4.05,.3,1.0,.8)): tree(*q)
    for q in((-3.35,7.55,.8,.7),(-3.45,8.7,.68,.55),(-4.85,1.6,.8,.7),(4.9,1.7,.8,.7),(2.48,7.3,.7,.62),(2.6,8.2,.5,.5),(2.35,6.6,.8,.5),(-4.6,20.4,.8,.8),(3.2,20.75,.8,.75)): fir(*q)
    # gear and bolts beside the drain, a cabin at the top
    bx(g,-3.4,20.75,.9,.6,.7,1.1,COP,COP*.7); bx(g,-3.4,20.75,.5,.3,1.1,1.25,STE,STE*.7); bx(g,2.35,20.8,.7,.5,.7,1.05,COP,COP*.7)
    for x,z,h in((-3.05,5.9,.72),(.3,5.95,.9),(-.9,6.75,.9)): bx(g,x,z,.2,.2,h,h+.16,RK3,RK2); 
    # trestles under the elevated mine track, only where solid ground is below
    for x,y,h in RP[::7]:
        if h>.6 and (HILL.buffer(-.1).contains(Point(x,y)) or MOUNT.buffer(-.1).contains(Point(x,y)) or frame.buffer(-.05).contains(Point(x,y))): bx(g,x,y,.13,.13,.4,h+.0,WD2,WD)
    pr.save('props')
    # track: sleepers, two copper rails
    g=M(); P3=np.array(RP); T_=np.gradient(P3[:,:2],axis=0); T_/=np.hypot(T_[:,0],T_[:,1])[:,None]; N_=np.c_[-T_[:,1],T_[:,0]]
    for sg in(-1,1): g.tube([(x+n_[0]*sg*.25,h+.03,y+n_[1]*sg*.25) for (x,y,h),n_ in zip(RP,N_)],.035,COP2,8)
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(P3[:,:2],axis=0).T))]
    for d_ in np.arange(.15,s[-1],.33):
        i=int(np.searchsorted(s,d_))-1; u=(d_-s[i])/(s[i+1]-s[i]); p=P3[i]*(1-u)+P3[i+1]*u
        cube(g,Polygon([tuple(p[:2]+N_[i]*a+T_[i]*b_) for a,b_ in((-.36,-.06),(.36,-.06),(.36,.06),(-.36,.06))]),p[2]-.06,p[2]-.005,WD2,WD,.012)
    g.save('rail')
    # mine cart: an open box on wheels, seen from above with the ball inside
    g=M()
    for x,z,w,d_ in((-.33,0,.08,.86),(.33,0,.08,.86),(0,-.4,.6,.08),(0,.4,.6,.08)): bx(g,x,z,w,d_,.1,.42,STE,DARK*1.6,.02)
    bx(g,0,0,.62,.78,.06,.1,DARK*1.2,DARK,.01)
    for x in(-.36,.36):
        for z in(-.26,.26): bx(g,x,z,.07,.2,.0,.18,COP2,COP,.02)
    g.save('cart')
    # mineral formations
    for k in range(3):
        g=M()
        for x,z,w,h in((0,0,.72,.16),(-.2,.18,.42,.24),(.22,-.14,.4,.22),(.2,.24,.28,.28),(-.24,-.2,.3,.3)): bx(g,x,z,w,w,0,h,jit(RK),RK2)
        g.save(f'min{k}_base'); g=M()
        for x,z,w,h,a in((0,0,.3,.86,20+k*25),(-.21,.12,.2,.6,50),(.2,.1,.21,.66,10),(.05,-.23,.2,.58,35),(-.16,-.17,.15,.46,5),(.02,.27,.17,.48,60)):
            r_=srot(box(-w/2,-w/2,w/2,w/2),a); cube(g,translate(r_,x,z),.1,h,ONE,ONE*.72,.05)
        g.save(f'min{k}')
    # ore blocks: wood, stone, crystal ; hatches ; lanterns. Built at the origin facing +z.
    def block(g,top,side,h=.62): cube(g,box(-.38,-.31,.38,.03),0,h,top,side,.04)
    g=M(); block(g,WD2,WD); [bx(g,x,-.14,.05,.3,.62,.635,WD,WD,.005) for x in(-.24,-.08,.08,.24)]; [bx(g,x,.035,.05,.02,.05,.55,WD*.7,WD*.7,.003) for x in(-.2,0,.2)]; g.save('ore0')
    g=M(); block(g,RK3,RK); [bx(g,x,z,.14,.1,.62,.66,RK2,RK2,.01) for x,z in((-.2,-.08),(.12,-.2),(.24,-.05))]; g.save('ore1')
    g=M(); block(g,RK2,RK2); [bx(g,x,z,w,w,.55,h,C('8af0ff'),C('35b8d8'),.03) for x,z,w,h in((-.2,-.1,.17,.78),(.05,-.18,.2,.86),(.24,-.06,.14,.74))]; g.save('ore2')
    g=M(); cube(g,box(-.38,-.31,.38,.03),0,.66,BRK2,BRK,.04); bx(g,0,-.13,.6,.12,.66,.7,COP2,COP,.01); g.save('hatch')
    g=M(); bx(g,0,.035,.5,.02,.12,.5,ONE,ONE,.003); bx(g,0,-.13,.46,.07,.7,.715,ONE,ONE,.003); g.save('hatch_glow')
    g=M(); cube(g,box(-.38,-.31,.38,.03),0,.4,DARK*1.6,DARK,.04)
    for x in(-.25,.25):
        for z in(-.27,-.01): bx(g,x,z,.07,.07,.4,.9,COP2,COP*.8,.01)
    bx(g,0,-.14,.2,.16,.86,.98,COP2,COP,.02); g.save('lantern')
    g=M(); bx(g,0,-.14,.44,.27,.4,.88,ONE,ONE*.9,.04); g.save('lantern_glow')
    # the core: a cluster of cubes that rises from the shaft
    g=M(); cube(g,srot(box(-.34,-.34,.34,.34),45),0,.75,ONE,ONE*.7,.08); cube(g,box(-.22,-.22,.22,.22),.75,1.0,ONE,ONE*.8,.06); g.save('core')
    g=M()
    for k in range(4): t=k*math.pi/2; bx(g,.4*math.cos(t+.785),.4*math.sin(t+.785),.17,.17,0,.5,COP2,COP,.03)
    g.save('core_rim')
    # square lamps
    sq=box(-1,-1,1,1).buffer(-.2).buffer(.2,quad_segs=3); g=M(); g.extrude(sq.buffer(-.1),[(0,.0,ONE),(0,.012,ONE),(.05,.03,ONE)],ONE); g.save('i_sq')
    CR=C('fff1d6'); g=M(); g.extrude(sq.buffer(.1).difference(sq.buffer(-.08)),[(0,0,CR),(0,.012,CR),(.02,.02,CR)],CR); g.save('i_sq_rim')
def blk_art():
    q=.23; day={'g':('6fa957','69a253','76b05d','639b4e'),'r':('8d96a2','858e9a','959eaa','7d8692'),'d':('b9966a','b18e63','c09e73','ab885d'),'c':('4a5461','434c58','515c69','3d4652')}
    paths=[LineString([(.2,17.2),(1.5,11.5),(1.5,6.5)]),LineString([(.3,17.2),(3.3,11.8),(3.4,5)]),LineString([(-1.2,17.2),(-4.2,11.8),(-4.25,5)]),LineString([(-1,17),(-2,9),(-2,5.6)])]; pu=unary_union([p.buffer(.36) for p in paths])
    random.seed(33); cells=[]; fl=[]
    for j in range(int(21/q)+1):
        for i in range(int(10/q)+1):
            x,y=-5+(i+.5)*q,(j+.5)*q; w=random.uniform(-.35,.35); k='g'
            if y+w<6.6: k='r'
            if y+w>16.9: k='c'
            if k!='c' and pu.contains(Point(x+random.uniform(-.1,.1),y)) and (k=='g'): k='d'
            if math.hypot(x-CORE[0],y-CORE[1])<1.45: k='c'
            cells.append((x,y,k,random.randrange(4)))
            if k=='g' and random.random()<.035: fl.append((x,y,random.choice(('ffe27a','ffffff','ff9a8a','b9a0ff'))))
    veins=[]
    for _ in range(26):
        x,y=random.uniform(-3.4,3),random.uniform(.9,6.3); c=random.choice(('63e6ff','ff7ae0','ffc24d'))
        for _k in range(random.randint(2,5)): veins.append((x,y,c)); x+=random.choice((-q,0,q)); y+=random.choice((-q,0,q))
    def scene(night):
        o=[svg_open(2048)]; a=o.append; a('<rect x="-5" width="10" height="21" fill="#55606c"/>')
        def col(h,f=1):
            c=C(h)
            if night: c=c*np.array([.46,.56,.80])+np.array([.01,.02,.05])
            c=np.clip(c*f,0,1); return '#%02x%02x%02x'%tuple(int(255*v_) for v_ in c)
        for x,y,k,v_ in cells: a(f'<rect x="{x-q/2:.3f}" y="{y-q/2:.3f}" width="{q+.004}" height="{q+.004}" fill="{col(day[k][v_])}"/>')
        for x,y,k,v_ in cells: a(f'<path d="M{x-q/2+.01:.3f} {y+q/2-.012:.3f} V{y-q/2+.012:.3f} H{x+q/2-.01:.3f}" fill="none" stroke="{col(day[k][v_],1.12)}" stroke-width=".016" opacity=".8"/>')
        for x,y,c in veins: a(f'<rect x="{x-.075:.3f}" y="{y-.075:.3f}" width=".15" height=".15" rx=".02" fill="{col(c,1.0)}" opacity=".85"/>')
        for x,y,c in fl: a(f'<rect x="{x-.05:.3f}" y="{y-.05:.3f}" width=".1" height=".1" fill="{col(c)}"/>')
        # the shaft under the core
        for s_,c in((1.0,'2c333d'),(.8,'20262f'),(.6,'161b22'),(.42,'0d1116')): a(f'<rect x="{CORE[0]-s_*.75}" y="{CORE[1]-s_*.75}" width="{1.5*s_}" height="{1.5*s_}" rx=".05" fill="{col(c)}"/>')
        a(f'<rect x="{CORE[0]-.77}" y="{CORE[1]-.77}" width="1.54" height="1.54" rx=".06" fill="none" stroke="{col("d9793a")}" stroke-width=".07"/>')
        # track into the mine and hazard stripes at the outlanes
        for i in range(8): a(f'<rect x="1.14" y="{6.55+i*.27:.2f}" width=".72" height=".1" fill="{col("8a5f3e")}"/>')
        for x in(1.25,1.75): a(f'<rect x="{x-.025}" y="6.4" width=".05" height="2.3" fill="{col("f0a05c")}"/>')
        for x in(-4.35,3.47):
            a(f'<rect x="{x-.33}" y="14.5" width=".66" height="2.6" fill="{col("4a3a34")}"/>')
            for i in range(5): a(f'<rect x="{x-.22+(i%2)*.22}" y="{14.65+i*.47}" width=".22" height=".22" fill="{col("d9793a")}"/>')
        for i in range(4): a(f'<rect x="{CX-1.5+i*.3}" y="{17.6+i*.62}" width="{3-.6*i}" height=".14" fill="{col("d9793a")}" opacity="{.75-.13*i}"/>')
        a(f'<rect x="4.03" y="1" width=".8" height="19" fill="{col("5b4a3a")}"/>')
        for i in range(40): a(f'<rect x="4.1" y="{1.6+i*.42}" width=".6" height=".13" fill="{col("9a6a3e")}"/>')
        for x in(4.2,4.58): a(f'<rect x="{x-.02}" y="1.2" width=".05" height="18" fill="{col("f0a05c")}"/>')
        a('</svg>'); return ''.join(o)
    bake(scene(False),'playfield.png',2048,.7); bake(scene(True),'playfield1.png',1400,.6)
    # light mask: red = veins and mine, green = conduits from the core
    im=np.zeros((1470,700,3),np.uint8); H_,W_=im.shape[:2]; f_=W_/10
    red=Image.new('L',(W_,H_),0); d1=ImageDraw.Draw(red); gr=Image.new('L',(W_,H_),0); d2=ImageDraw.Draw(gr)
    for x,y,c in veins: d1.rectangle([(x+5-.08)*f_,(y-.08)*f_,(x+5+.08)*f_,(y+.08)*f_],fill=255)
    d1.rectangle([(1.0+5)*f_,6.4*f_,(2.0+5)*f_,8.7*f_],fill=120)
    for P_ in([(CX,11.3),(CX,8.3)],[(CX-.8,12.1),(-2.6,12.1),(-2.6,9.4)],[(CX-.8,12.3),(-4.3,12.3)],[(CX+.8,12.3),(3.4,12.3)],[(CX+.8,12.0),(2.47,12.0),(2.47,9.9)],[(CX,12.9),(CX,16.6),(-1.6,16.6),(-1.6,17.4)],[(CX,16.6),(.7,16.6),(.7,17.4)]): d2.line([((x+5)*f_,y*f_) for x,y in P_],fill=255,width=int(.11*f_))
    gl=lambda z_: np.clip(np.asarray(z_)/255.+1.1*gaussian_filter(np.asarray(z_)/255.,f_*.16),0,1)*255
    im[...,0]=gl(red); im[...,1]=gl(gr); Image.fromarray(im).save(A+'mask.png')
