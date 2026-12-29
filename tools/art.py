import cairosvg, io, math, numpy as np, random
from PIL import Image, ImageFilter, ImageDraw
from scipy.ndimage import gaussian_filter
import layout as Y
random.seed(7); CX=Y.CX; PX=204.8; HH=21.0
o=[]; a=o.append
a(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-5 0 10 {HH}" width="2048" height="{int(HH*PX)}">')
a('''<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b3a86"/><stop offset=".45" stop-color="#22307a"/><stop offset="1" stop-color="#2a2468"/></linearGradient>
<radialGradient id="p1" cx=".35" cy=".3" r=".8"><stop offset="0" stop-color="#5d4bb0"/><stop offset="1" stop-color="#372c82"/></radialGradient></defs>''')
a(f'<rect x="-5" y="0" width="10" height="{HH}" fill="url(#bg)"/>')
# broad soft colour bands sweeping like orbits
for r,c,w,op in((9.2,'#3c3a99',1.5,.55),(7.2,'#33459c',1.0,.55),(5.5,'#46389a',.8,.5)):
    a(f'<ellipse cx="{CX}" cy="12.75" rx="{r*.62}" ry="{r}" fill="none" stroke="{c}" stroke-width="{w}" opacity="{op}" transform="rotate(18 {CX} 12.75)"/>')
# lower waves
for i,(r,c) in enumerate(((4.6,'#3a2f86'),(3.9,'#4a3798'),(3.2,'#5d44ab'),(2.5,'#7552bd'))): a(f'<circle cx="{CX}" cy="21.3" r="{r}" fill="{c}"/>')
# reactor pad beneath bumpers
a('<path d="M-.2 3.2 L1.6 3.2 Q2.75 3.3 2.75 4.45 Q2.7 5.2 1.75 6.3 Q1.4 7.05 .7 7.05 Q0 7.05 -.35 6.3 Q-1.3 5.2 -1.3 4.45 Q-1.3 3.3 -.2 3.2Z" fill="#31308a" stroke="#7a68d0" stroke-width=".05"/>')
for x,y,r in Y.bumpers:
    a(f'<circle cx="{x}" cy="{y}" r="{r+.2}" fill="#1d2763" stroke="#3fd3c6" stroke-width=".06"/>')
    if r>.5: a(f'<circle cx="{x}" cy="{y}" r="{r+.34}" fill="none" stroke="#3fd3c6" stroke-width=".035" stroke-dasharray=".12 .14" opacity=".8"/>')
for x,y in Y.holes:
    a(f'<circle cx="{x}" cy="{y}" r=".62" fill="#2a2270"/><circle cx="{x}" cy="{y}" r=".56" fill="none" stroke="#b48cff" stroke-width=".045" stroke-dasharray=".22 .13"/>')
# reactor traces
for p in('M-.2 5.2 V5.7 L.1 6','M1.6 5.2 V5.7 L1.3 6','M.4 4.45 H1.0'): a(f'<path d="{p}" fill="none" stroke="#ffc94d" stroke-width=".07" stroke-linecap="round"/>')
# central planet with ring
a(f'<circle cx="{CX}" cy="12.75" r="2.02" fill="#1c265f" stroke="#7d6bd6" stroke-width=".05"/>')
a(f'<circle cx="{CX}" cy="12.75" r="1.24" fill="url(#p1)"/>')
a(f'<clipPath id="k"><circle cx="{CX}" cy="12.75" r="1.24"/></clipPath><g clip-path="url(#k)" opacity=".75">')
for y,h,c in((11.75,.22,'#6f5cc4'),(12.2,.3,'#4c7cc9'),(12.95,.16,'#7e69d0'),(13.35,.34,'#3f6fc0')): a(f'<path d="M{CX-1.4} {y} q.7 .25 1.4 0 t1.4 0 v{h} q-.7 .25 -1.4 0 t-1.4 0z" fill="{c}"/>')
a('</g>')
a(f'<g transform="rotate(-20 {CX} 12.75)"><path d="M{CX-1.2} 12.62 A2.35 .55 0 1 0 {CX+1.2} 12.62" fill="none" stroke="#ff7a68" stroke-width=".15" stroke-linecap="round"/><path d="M{CX-1.32} 12.5 A2.65 .72 0 1 0 {CX+1.32} 12.5" fill="none" stroke="#ffd7a0" stroke-width=".05" stroke-linecap="round"/></g>')
for k in range(48):
    t=k/48*2*math.pi; l=.12 if k%4 else .2
    if abs(((math.degrees(t)+90+180)%360)-180)<78: continue
    x,y=math.cos(t),math.sin(t); a(f'<line x1="{CX+x*1.93:.3f}" y1="{12.75+y*1.93:.3f}" x2="{CX+x*(1.93-l):.3f}" y2="{12.75+y*(1.93-l):.3f}" stroke="#9b8ae6" stroke-width=".035"/>')
# guide strokes to shots
for p,c in(('M-3.3 14.0 C-3.6 12.6 -4.1 11.2 -4.33 8.4','#3fd3c6'),('M2.45 13.6 C2.7 12 3.1 10.4 3.45 8.4','#3fd3c6'),('M-1.5 11.0 Q-1.85 10.3 -1.98 9.2','#b48cff'),('M.55 11.0 V8.7','#ff7a68')):
    a(f'<path d="{p}" fill="none" stroke="{c}" stroke-width=".5" opacity=".16" stroke-linecap="round"/>')
# small planets, comets, stars
for x,y,r,c,c2 in((-2.7,10.9,.33,'#ff7a68','#d9505c'),(2.2,11.4,.24,'#3fd3c6','#279f9c'),(2.25,1.55,.0,'#fff','#fff'),(-3.0,6.6,.0,'#fff','#fff'),(1.9,15.4,.0,'#ffc94d','#e09a2b')):
    if r: a(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/><path d="M{x-r*.6} {y+r*.8} A{r} {r} 0 0 0 {x+r*.8} {y-r*.6} A{r*1.3} {r*1.3} 0 0 1 {x-r*.6} {y+r*.8}Z" fill="{c2}"/>')
a('<ellipse cx="2.2" cy="11.4" rx=".45" ry=".11" fill="none" stroke="#fff1d6" stroke-width=".045" transform="rotate(-24 2.2 11.4)"/>')
def star(x,y,s,c='#fff1d6',op=.9): a(f'<path d="M{x} {y-s} Q{x} {y} {x+s} {y} Q{x} {y} {x} {y+s} Q{x} {y} {x-s} {y} Q{x} {y} {x} {y-s}Z" fill="{c}" opacity="{op}"/>')
for i in range(120): a(f'<circle cx="{random.uniform(-4.8,4.0):.2f}" cy="{random.uniform(.3,18):.2f}" r="{random.choice((.018,.025,.035))}" fill="#cfd6ff" opacity="{random.uniform(.35,.8):.2f}"/>')
for x,y,s in((-3.2,9.3,.17),(1.6,9.9,.16),(-1.6,15.9,.2),(.75,15.6,.16),(2.2,14.1,.18),(-2.6,1.2,.2),(2.4,1.7,.18),(-.44,16.7,.22),(-.3,8.3,.14)): star(x,y,s)
# rollover lanes, in/out lanes, launch lane
for x in(-1,0,1): a(f'<rect x="{x-.36}" y="1.75" width=".72" height="1.0" rx=".2" fill="#1c265f" stroke="#7d6bd6" stroke-width=".035"/>')
for x in(-4.33,2*CX+4.33): a(f'<rect x="{x-.33}" y="14.5" width=".66" height="2.6" rx=".2" fill="#5a2350" opacity=".85"/>')
for x in(-3.48,2*CX+3.48): a(f'<rect x="{x-.35}" y="14.5" width=".7" height="2.1" rx=".2" fill="#33297c" opacity=".9"/>')
a('<rect x="4.03" y="4.0" width=".8" height="16" fill="#1b2459"/>')
for i in range(11):
    y=16.6-i*1.05; a(f'<path d="M4.17 {y} L4.39 {y-.24} L4.61 {y}" fill="none" stroke="#ff7a68" stroke-width=".07" stroke-linecap="round" stroke-linejoin="round" opacity="{.95-i*.07}"/>')
a('</svg>')
if Y.TID!='space': import art_themes; o=[art_themes.svg()]
im=Image.open(io.BytesIO(cairosvg.svg2png(''.join(o).encode()))).convert('RGB')
# baked contact shadow / ambient occlusion
q=51.2; w,h=512,int(HH*q); mk=Image.new('L',(w,h),0); dr=ImageDraw.Draw(mk)
def pg(g):
    dr2=[((x+5)*q,y*q) for x,y in g.exterior.coords]; dr.polygon(dr2,fill=255)
    for r in g.interiors: dr.polygon([((x+5)*q,y*q) for x,y in r.coords],fill=0)
fr=Y.frame; pg(fr)
for g in Y.walls+[Y.sl,Y.sr,Y.island,Y.bankback,Y.missback,*Y.targets,*Y.drops,*Y.rampwalls]: pg(g)
for x,y,r in Y.bumpers: dr.ellipse([(x+5-r)*q,(y-r)*q,(x+5+r)*q,(y+r)*q],fill=255)
m=np.asarray(mk)/255.; ao=.55*gaussian_filter(m,5)+.5*gaussian_filter(m,15)+.35*gaussian_filter(m,38)
mul=np.clip(1.06-ao*.85,.22,1); mul=np.asarray(Image.fromarray((mul*255).astype('uint8')).resize(im.size,Image.BICUBIC))/255.
arr=np.asarray(im)/255.; tint=np.array([.78,.8,1.0]); arr=arr*(mul[...,None]**np.array([1.1,1.05,.9]))
Image.fromarray((np.clip(arr,0,1)*255).astype('uint8')).save(f'../game/assets/{Y.TID}/playfield.png')
y,x=np.mgrid[-1:1:256j,-1:1:256j]; r=np.hypot(x,y); th=np.arctan2(y,x); w=.5+.5*np.cos(3*th+7*r); w=w**1.6*np.clip(r*1.5,0,1)
c0=np.array([.06,.03,.18]); c1=np.array([.72,.50,1.0]); c2=np.array([.25,.88,.85]); mx=c1*(1-r[...,None].clip(0,1))+c2*r[...,None].clip(0,1)
col=c0+(mx-c0)*w[...,None]; al=np.clip((1-r)/.04,0,1)
Image.fromarray((np.dstack([np.clip(col,0,1),al])*255).astype('uint8')).save('../game/assets/common/swirl.png')
# halo sprite, studio environment for ball reflections
y,x=np.mgrid[-1:1:128j,-1:1:128j]; r=np.hypot(x,y); g=np.clip(1-r,0,1)**2.2
Image.fromarray(np.dstack([np.full((128,128,3),255,'uint8'),(g*255).astype('uint8')])).save('../game/assets/common/halo.png')
W,H=512,256; e=np.zeros((H,W,3)); t=np.linspace(0,1,H)[:,None,None]
e[:]=np.array([.62,.64,.86])*(1-t)+np.array([.10,.09,.25])*t
yy,xx=np.mgrid[0:H,0:W]
for cx,cy,sx,sy,v in((120,45,44,20,1.),(330,60,60,14,.9),(230,20,30,10,.8)): e+= (np.exp(-(((xx-cx)/sx)**6+((yy-cy)/sy)**6))*v)[...,None]
e+= (np.exp(-((yy-128)/9.)**2)*-.25)[...,None]
Image.fromarray((np.clip(e,0,1)*255).astype('uint8')).save('../game/assets/common/studio.png')
ic=cairosvg.svg2png(f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 432 432" width="432" height="432"><rect width="432" height="432" fill="#2a2f7d"/><circle cx="216" cy="330" r="190" fill="#4a3798"/><circle cx="216" cy="360" r="150" fill="#6a4cb4"/>
<g transform="rotate(-20 216 190)"><path d="M100 190 A150 42 0 0 1 332 190" fill="none" stroke="#ffd7a0" stroke-width="12"/><circle cx="216" cy="190" r="66" fill="#e8edf6"/><circle cx="196" cy="168" r="22" fill="#fff"/><path d="M160 226 A66 66 0 0 0 281 200 A80 80 0 0 1 160 226Z" fill="#9aa6c8"/><path d="M100 190 A150 42 0 0 0 332 190" fill="none" stroke="#ff6b5e" stroke-width="16" stroke-linecap="round"/></g>
<g stroke-linecap="round" stroke-width="30"><path d="M118 292 L190 326" stroke="#ef5a55"/><path d="M314 292 L242 326" stroke="#ef5a55"/></g><g stroke-linecap="round" stroke-width="14"><path d="M118 292 L190 326" stroke="#f6e3c5"/><path d="M314 292 L242 326" stroke="#f6e3c5"/></g></svg>'''.encode())
open('../game/icon.png','wb').write(ic)

# chrome matcap for the ball
y,x=np.mgrid[-1:1:256j,-1:1:256j]; r=np.hypot(x,y); z=np.sqrt(np.clip(1-r*r,0,1))
def sm(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
sil=np.array([.80,.85,.95]); top=np.array([.97,.98,1.0]); low=np.array([.42,.44,.66]); rim=np.array([.88,.86,1.0])
g=sm(-.85,.35,y)[...,None]; c=top*(1-g)+sil*g*.9
band=(np.exp(-((y-.42+.25*x*x)/.13)**2)*.75)[...,None]; c=c*(1-band)+low*band
c=c+(np.exp(-((y-.72)/.13)**2)*.22)[...,None]*np.array([.9,.7,1.2])
e=sm(.86,1.,r)[...,None]; c=c*(1-e*.55)+np.array([.3,.3,.55])*e*.55
h=(np.exp(-(((x+.34)/.24)**2+((y+.42)/.17)**2)**2))[...,None]; c=c*(1-h)+h
Image.fromarray((np.clip(c,0,1)*255).astype('uint8')).save('../game/assets/common/chrome.png')
