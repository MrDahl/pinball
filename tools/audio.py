import numpy as np, wave
from scipy.signal import butter,lfilter
R=44100; rg=np.random.default_rng(3)
def T(d): return np.arange(int(R*d))/R
def bp(x,a,b): return lfilter(*butter(2,[a/(R/2),b/(R/2)],'band'),x)
def nz(d): return rg.standard_normal(int(R*d))
def env(t,k,a=.001): return np.minimum(t/a,1)*np.exp(-t*k)
def tone(f,d,k,h=((1,1),),f1=None):
    t=T(d); ff=np.full_like(t,f) if f1 is None else f*(f1/f)**(t/d); p=2*np.pi*np.cumsum(ff)/R
    return sum(a*np.sin(p*m)*np.exp(-t*k*(m-1)*.4) for m,a in h)*env(t,k)
def mix(*xs):
    n=max(o+len(x) for o,x in((int(R*s),x) for s,x in xs)); y=np.zeros(n)
    for s,x in xs: o=int(R*s); y[o:o+len(x)]+=x
    return y
def save(n,x,v=.8):
    x=x/np.max(np.abs(x))*v; f=min(200,len(x)//4); x[-f:]*=np.linspace(1,0,f)
    w=wave.open(f'../game/assets/common/{n}.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
B=((1,1),(2.76,.5),(5.4,.25),(8.9,.1))
t=T(.09); save('flip',bp(nz(.09),300,2600)*env(t,70)+tone(150,.09,50,f1=70)*1.6,.7)
t=T(.06); save('flop',bp(nz(.06),200,1500)*env(t,90)+tone(110,.06,70)*.8,.4)
save('bump',mix((0,tone(210,.28,16,f1=80)*1.4),(0,bp(nz(.28),500,4000)*env(T(.28),60)),(0,tone(880,.28,14,B)*.35)))
save('mini',mix((0,tone(300,.18,24,f1=130)),(0,tone(1320,.18,20,B)*.4),(0,bp(nz(.05),800,5000)*env(T(.05),90))),.7)
save('sling',mix((0,bp(nz(.14),700,5000)*env(T(.14),45)),(0,tone(260,.14,30,f1=110)*1.3)),.7)
save('target',mix((0,bp(nz(.05),900,5000)*env(T(.05),90)),(0,tone(988,.4,9,B)*.7),(.06,tone(1319,.4,9,B)*.7)),.7)
save('lane',tone(1175,.35,11,B),.5)
save('wall',mix((0,bp(nz(.05),500,3500)*env(T(.05),110)),(0,tone(420,.05,90))),.5)
save('ramp',mix(*[(i*.055,tone(f,.4,9,((1,1),(2,.3),(3,.1)))) for i,f in enumerate((523,659,784,1047))]),.7)
save('orbit',mix(*[(i*.05,tone(f,.35,10,((1,1),(2,.35)))) for i,f in enumerate((1047,880,1047,1319))]),.65)
save('launch',mix((0,tone(90,.45,7,((1,1),(2,.5),(3,.3)),f1=320)),(0,bp(nz(.45),300,3000)*env(T(.45),14)*.8)),.8)
save('bonus',mix(*[(i*.08,tone(f,.6,6,((1,1),(2,.4),(3,.15)))) for i,f in enumerate((523,659,784,1047,1319))]),.75)
save('multi',mix(*[(i*.09,tone(f,.5,6,((1,1),(2,.5),(3,.3),(4,.1)))) for i,f in enumerate((392,523,659,784,659,784,1047,1319))]),.8)
save('jackpot',mix(*[(i*.06,tone(f,.8,5,B)) for i,f in enumerate((784,988,1175,1568,1976,1568,1976,2349))]),.8)
save('drain',tone(330,.8,4,((1,1),(2,.4)),f1=82),.6)
save('over',mix(*[(i*.2,tone(f,.8,4,((1,1),(2,.4),(3,.2)))) for i,f in enumerate((523,440,349,262))]),.7)
save('save',mix((0,tone(440,.25,8,((1,1),(2,.4)),f1=880)),(.14,tone(880,.4,8,B))),.65)
n=nz(2.0); n=np.r_[n[:0],bp(np.r_[n,n],80,520)[len(n):]]; w=wave.open('../game/assets/common/roll.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((n/np.abs(n).max()*.6*32767).astype('<i2').tobytes()); w.close()

save('spin',mix((0,bp(nz(.03),1500,7000)*env(T(.03),160)),(0,tone(1500,.05,80)*.6)),.4)
save('drop',mix((0,tone(180,.16,30,f1=90)*1.2),(0,bp(nz(.06),700,4500)*env(T(.06),80)),(.02,tone(740,.25,14,B)*.5)),.7)
save('hole',mix((0,tone(700,.7,3,((1,1),(2,.4),(3,.2)),f1=120)),(0,tone(705,.7,3,((1,.7),(2,.3)),f1=124))),.65)
save('eject',mix((0,tone(140,.35,8,((1,1),(2,.5),(3,.2)),f1=760)),(0,bp(nz(.12),400,3000)*env(T(.12),30))),.7)
save('star',mix((0,tone(1568,.4,10,B)),(.05,tone(2093,.4,10,B)*.7)),.5)

save('ufo',mix((0,tone(620,.45,4,((1,1),(2,.35)),f1=980)),(.09,tone(940,.45,4,((1,1),(2,.35)),f1=560))),.55)
save('radio',mix((0,bp(nz(.05),900,3500)*env(T(.05),50)*.5),(.03,tone(2525,.14,3)),(.03,tone(180,.2,20,f1=90)*1.2)),.45)
save('landed',mix((0,bp(nz(1.1),120,1400)*env(T(1.1),3,.2)*.7),*[(.25+i*.1,tone(f,.8,5,((1,1),(2,.4),(3,.2)))) for i,f in enumerate((392,523,659,784,1047))]),.8)
save('crash',mix((0,tone(900,.8,3,((1,1),(2,.4)),f1=90)),(.45,bp(nz(.5),90,1800)*env(T(.5),8)*1.6),(.6,tone(523,.5,6,B)*.5),(.7,tone(784,.6,6,B)*.5)),.8)
# --- the arena tables
save('brick',mix((0,tone(660,.22,14,((1,1),(2,.5),(3,.35),(4,.2),(5,.12)))),(0,bp(nz(.02),2000,8000)*env(T(.02),200)*.5)),.5)
save('power',mix(*[(i*.045,tone(f,.3,9,((1,1),(2,.6),(3,.4),(4,.2)))) for i,f in enumerate((440,554,659,880,1109,1319))]),.65)
save('zap',mix((0,bp(nz(.18),1500,9000)*env(T(.18),22)*(1+np.sin(2*np.pi*95*T(.18)))),(0,tone(1800,.18,14,((1,1),(2,.5)),f1=240)*.5)),.5)
save('clank',mix((0,tone(310,.4,11,((1,1),(2.32,.8),(4.25,.6),(6.63,.4)))),(0,bp(nz(.05),1200,7000)*env(T(.05),80))),.65)
save('boss',mix((0,tone(110,.9,3,((1,1),(2,.8),(3,.7),(5,.4),(7,.25)),f1=52)*(1+.6*np.sin(2*np.pi*27*T(.9)))),(0,bp(nz(.9),90,700)*env(T(.9),4)*.6)),.8)
save('boom',mix((0,bp(nz(1.4),40,900)*env(T(1.4),4)*1.6),(0,tone(95,1.2,4,f1=32)*1.3),(.12,bp(nz(.6),600,5000)*env(T(.6),9)*.5)),.9)
save('croak',mix(*[(i*.16,bp(nz(.13),200,1100)*env(T(.13),14,.01)*(1+np.sign(np.sin(2*np.pi*46*T(.13))))) for i in range(2)],*[(i*.16,tone(190,.13,10,((1,1),(2,.7),(3,.5)),f1=250)*.6) for i in range(2)]),.65)
save('splash',mix((0,bp(nz(.5),700,5200)*env(T(.5),9,.01)),(.04,tone(420,.2,16,f1=900)*.4),(.12,tone(620,.2,16,f1=1300)*.35)),.55)
save('wood',mix((0,tone(330,.16,32,((1,1),(2.7,.5)),f1=280)),(0,bp(nz(.03),500,3000)*env(T(.03),120))),.65)
save('season',mix(*[(i*.13,tone(f,1.1,3.2,((1,1),(2,.35),(4,.12)))) for i,f in enumerate((392,494,587,740,784))]),.7)
save('chirp',mix(*[(i*.09,tone(f,.08,18,f1=f*1.35)) for i,f in enumerate((2300,2700,2500))]),.45)
# --- Blockforge
save('pick',mix((0,tone(1240,.2,24,((1,1),(2.4,.6),(4.1,.35)),f1=1180)*.8),(0,bp(nz(.05),900,6000)*env(T(.05),70)),(0,tone(190,.12,30,f1=90))),.6)
save('cart',mix(*[(i*.13,mix((0,bp(nz(.05),700,3600)*env(T(.05),70)),(0,tone(240,.07,40)*.8),(.045,bp(nz(.04),900,4200)*env(T(.04),90)*.6))) for i in range(11)]),.45)
save('dusk',mix(*[(i*.22,tone(f,1.5,2.4,((1,1),(2,.25),(3,.08)))) for i,f in enumerate((587,494,392,294))]),.65)
save('dawn',mix(*[(i*.12,tone(f,.9,4,((1,1),(2,.3),(4,.1)))) for i,f in enumerate((392,494,587,784,988))]),.65)
save('forge',mix((0,tone(410,.7,7,((1,1),(2.76,.8),(5.4,.5),(8.9,.25)))),(0,bp(nz(.06),1200,8000)*env(T(.06),60)),(.02,bp(nz(.4),2500,9000)*env(T(.4),12)*.3)),.7)
save('core',mix((0,tone(55,1.6,1.8,((1,1),(2,.8),(3,.5),(4,.4)),f1=220)),(.5,tone(440,1.1,3,((1,1),(2,.5),(3,.3)),f1=880)*.6),(0,bp(nz(1.4),80,900)*env(T(1.4),2,.5)*.8)),.8)
