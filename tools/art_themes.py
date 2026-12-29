"""Playfield artwork for the Moon and Mars tables, as SVG."""
import math, random
import layout as Y
CX=Y.CX; DY=12.75
def svg():
    random.seed(11); o=[]; a=o.append; mo=Y.MOON
    P=dict(top='#7c8090',mid='#656978',bot='#4b4e60',dark='#33364a',line='#d4d8e4',pad='#4a4e62',hot='#ffa94d',cool='#7fd0ff',dot='#dfe6fa') if mo else dict(top='#8a3b2e',mid='#74302b',bot='#55233a',dark='#43192c',line='#f0a35e',pad='#5a2430',hot='#c4f04a',cool='#4fe3a0',dot='#ffd9a8')
    a('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-5 0 10 21" width="2048" height="4300">')
    a(f'<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{P["top"]}"/><stop offset=".5" stop-color="{P["mid"]}"/><stop offset="1" stop-color="{P["bot"]}"/></linearGradient>')
    a('<radialGradient id="earth" cx=".36" cy=".3" r=".8"><stop offset="0" stop-color="#6cc4f5"/><stop offset=".6" stop-color="#2b78c9"/><stop offset="1" stop-color="#1c3f86"/></radialGradient><radialGradient id="slime" cx=".4" cy=".35" r=".8"><stop offset="0" stop-color="#b9f25a"/><stop offset="1" stop-color="#4d9a3c"/></radialGradient></defs>')
    a('<rect x="-5" y="0" width="10" height="21" fill="url(#bg)"/>')
    def crater(x,y,r,op=1):
        a(f'<g opacity="{op}"><circle cx="{x}" cy="{y}" r="{r}" fill="{P["dark"]}" opacity=".55"/><path d="M{x-r} {y} A{r} {r} 0 0 0 {x+r} {y} A{r*1.05} {r*.8} 0 0 1 {x-r} {y}Z" fill="{P["line"]}" opacity=".28"/><circle cx="{x}" cy="{y}" r="{r*1.08}" fill="none" stroke="{P["line"]}" stroke-width="{.03+r*.05}" opacity=".32"/></g>')
    if mo:
        for y,h,c in((3.0,2.2,'#737787'),(8.2,1.6,'#6e7282'),(16.4,2.4,'#555869')): a(f'<path d="M-5 {y} q2.5 -.9 5 0 t5 0 v{h} q-2.5 .8 -5 0 t-5 0z" fill="{c}" opacity=".8"/>')
        for q in((-4.0,10.0,.5),(3.1,13.2,.42),(-3.3,12.6,.55),(2.6,11.6,.3),(.6,9.4,.34),(-1.9,9.9,.26),(-1.6,16.0,.36),(.9,16.6,.28),(3.3,4.6,.3),(-3.0,3.2,.0),(1.6,7.9,.0),(.5,1.0,.36),(-1.6,.95,.22),(.1,7.9,.42),(-.1,6.4,.2)): 
            if q[2]: crater(*q)
        # the Earth, rising behind the bumpers
        a('<g transform="translate(-1.55 4.95)"><circle r="2.02" fill="#2c3353"/><circle r="1.86" fill="url(#earth)"/><clipPath id="e"><circle r="1.86"/></clipPath><g clip-path="url(#e)"><path d="M-1.7 -.9 Q-.9 -1.5 -.3 -1.0 T.1 -.1 Q-.5 .3 -.3 .9 T-1.1 1.5 Q-1.5 .6 -1.7 -.9Z M.7 -1.6 Q1.6 -1.1 1.5 -.3 T.9 .3 Q.5 -.4 .7 -1.6Z M.5 .9 Q1.3 .6 1.5 1.1 T.6 1.7Z" fill="#58b87a"/><path d="M-1.9 .2 Q-.8 -.2 .2 .2 T1.9 .1 M-1.6 -.7 Q-.6 -1.0 .5 -.6 M-.7 1.2 Q.2 .9 1.4 1.4" fill="none" stroke="#fff" stroke-width=".16" stroke-linecap="round" opacity=".75"/></g></g>')
        for r,c in((4.6,'#565a6e'),(3.8,'#64697e'),(3.0,'#757b92'),(2.3,'#8a91aa')): a(f'<circle cx="{CX}" cy="21.4" r="{r}" fill="{c}"/>')
        # landing pad with approach line
        a(f'<path d="M{CX} 9.0 V11.0" stroke="{P["hot"]}" stroke-width=".07" stroke-dasharray=".18 .16" stroke-linecap="round"/>')
        a(f'<circle cx="{CX}" cy="{DY}" r="2.02" fill="{P["dark"]}" stroke="{P["line"]}" stroke-width=".05"/><circle cx="{CX}" cy="{DY}" r="1.2" fill="#5a5e74" stroke="{P["hot"]}" stroke-width=".09"/><circle cx="{CX}" cy="{DY}" r=".82" fill="none" stroke="#fff" stroke-width=".05" stroke-dasharray=".3 .13"/>')
        for k in range(4): a(f'<path d="M{CX-.16} {DY-1.13} L{CX} {DY-.86} L{CX+.16} {DY-1.13}Z" fill="{P["hot"]}" transform="rotate({90*k+45} {CX} {DY})"/>')
        # boot prints walking off to the left flipper
        for k in range(9):
            x=-1.0-.16*k+(.1 if k%2 else -.1); y=15.15+.0*k-k*.0+ (k*.16); x,y=(2.35-.2*k+(.09 if k%2 else -.09),12.2+.42*k+(.05 if k%2 else 0))
            a(f'<g transform="translate({x} {y}) rotate(24)" fill="{P["dark"]}" opacity=".75"><rect x="-.075" y="-.15" width=".15" height=".3" rx=".07"/><path d="M-.07 -.06H.07M-.07 0H.07M-.07 .06H.07" stroke="{P["mid"]}" stroke-width=".022"/></g>')
    else:
        for y,h,c in((2.4,1.5,'#934231'),(7.6,1.3,'#83382d'),(10.6,1.0,'#7d3430'),(14.6,1.5,'#662a34'),(17.4,1.2,'#5c2639')): a(f'<path d="M-5 {y} q1.7 -.8 3.4 0 t3.4 0 t3.4 0 v{h} q-1.7 .7 -3.4 0 t-3.4 0 t-3.4 0z" fill="{c}" opacity=".85"/>')
        for q in((3.0,13.1,.4),(-3.3,13.3,.34),(2.5,9.0,.0),(.5,8.6,.0),(-1.0,9.9,.0),(-1.7,16.2,.32),(.9,16.7,.26),(3.4,5.0,.22),(.4,.95,.4),(-1.3,1.0,.22),(2.55,7.0,.24),(-4.35,3.9,.2)):
            if q[2]: crater(*q)
        a(f'<circle cx="-1.85" cy="5.4" r="1.28" fill="{P["dark"]}" stroke="{P["cool"]}" stroke-width=".04"/>')
        a('<path d="M.3 3.1 H2.3 Q2.85 3.2 2.8 4.4 Q2.75 5.4 2.1 6.3 Q1.4 7.0 .8 6.4 Q.1 5.4 .05 4.2 Q0 3.2 .3 3.1Z" fill="#4f2036" stroke="#c4f04a" stroke-width=".045"/>')
        for d,w in(('M.82 4.1 L2.1 4.5 L1.4 5.95Z',.06),): a(f'<path d="{d}" fill="none" stroke="#c4f04a" stroke-width="{w}" stroke-linejoin="round"/>')
        for x,y,r in((-3.35,9.7,.3),(2.45,11.6,.26),(-2.35,14.0,.24)): a(f'<path d="M{x-r*1.5} {y} q{r*.2} {-r} {r*1.4} {-r*.9} t{r*1.6} {r*.9} q-{r*.1} {r*.9} {-r*1.3} {r*.8} t{-r*1.7} {-r*.8}Z" fill="url(#slime)" stroke="#2f5f2a" stroke-width=".03"/><circle cx="{x+r*.3}" cy="{y-r*.2}" r="{r*.2}" fill="#e6ffb0" opacity=".8"/>')
        for r,c in((4.6,'#64284a'),(3.8,'#742f5a'),(3.0,'#85386b'),(2.3,'#9a447d')): a(f'<circle cx="{CX}" cy="21.4" r="{r}" fill="{c}"/>')
        # alien sign: concentric rings with satellites, and the pilot's face in the middle
        a(f'<circle cx="{CX}" cy="{DY}" r="2.02" fill="{P["dark"]}" stroke="{P["hot"]}" stroke-width=".05"/><circle cx="{CX}" cy="{DY}" r="1.2" fill="#6b2b45" stroke="{P["cool"]}" stroke-width=".06"/>')
        for k in range(6):
            t=math.radians(60*k+30); x,y=CX+math.cos(t)*.95,DY+math.sin(t)*.95; a(f'<circle cx="{x:.3f}" cy="{y:.3f}" r=".13" fill="{P["hot"]}"/><line x1="{x:.3f}" y1="{y:.3f}" x2="{CX+math.cos(t)*.6:.3f}" y2="{DY+math.sin(t)*.6:.3f}" stroke="{P["hot"]}" stroke-width=".05"/>')
        a(f'<path d="M-2.3 10.45 H1.45" stroke="{P["cool"]}" stroke-width=".05" stroke-dasharray=".16 .14" stroke-linecap="round" opacity=".8"/>')
    # tick marks around the dial
    for k in range(36):
        t=k/36*2*math.pi; c,s=math.cos(t),math.sin(t); a(f'<line x1="{CX+c*1.95:.3f}" y1="{DY+s*1.95:.3f}" x2="{CX+c*1.87:.3f}" y2="{DY+s*1.87:.3f}" stroke="{P["line"]}" stroke-width=".035"/>')
    # shot guides
    sg=[(f'M{Y.UPX} 11.2 V9.1',P['cool'] if not mo else P['hot']),(f'M{Y.IX-(.45 if Y.MARS else 0)} 10.6 L{Y.IX} 8.7','#ff6b5e')]
    sg+=[('M-3.3 14.0 C-3.6 12.6 -4.1 11.2 -4.33 8.4',P['hot']),('M2.45 13.6 C2.7 12 3.1 10.4 3.45 8.4',P['hot'])] if not mo else [('M-3.3 13.6 C-3.55 12 -4.0 10.4 -4.33 8.4',P['cool']),('M2.4 14.0 C2.7 12.6 3.2 11.2 3.45 8.4',P['cool'])]
    for d,c in sg: a(f'<path d="{d}" fill="none" stroke="{c}" stroke-width=".5" opacity=".17" stroke-linecap="round"/>')
    for x,y,r in Y.bumpers:
        a(f'<circle cx="{x}" cy="{y}" r="{r+.2}" fill="{P["pad"]}" stroke="{P["cool"] if mo else P["hot"]}" stroke-width=".06"/>')
        if r>.4 and mo: a(f'<circle cx="{x}" cy="{y}" r="{r+.33}" fill="none" stroke="#fff" stroke-width=".035" stroke-dasharray=".12 .14" opacity=".8"/>')
    for x,y in Y.holes: a(f'<circle cx="{x}" cy="{y}" r=".62" fill="{P["dark"]}"/><circle cx="{x}" cy="{y}" r=".56" fill="none" stroke="{P["hot"]}" stroke-width=".045" stroke-dasharray=".22 .13"/>')
    for i in range(130): a(f'<circle cx="{random.uniform(-4.8,4.0):.2f}" cy="{random.uniform(.3,18):.2f}" r="{random.choice((.018,.026,.038))}" fill="{P["dot"]}" opacity="{random.uniform(.2,.55):.2f}"/>')
    for x in(-1,0,1): a(f'<rect x="{x-.36}" y="1.75" width=".72" height="1.0" rx=".2" fill="{P["dark"]}" stroke="{P["line"]}" stroke-width=".035"/>')
    for x in(-4.33,2*CX+4.33): a(f'<rect x="{x-.33}" y="14.5" width=".66" height="2.6" rx=".2" fill="#6b2230" opacity=".75"/>')
    for x in(-3.48,2*CX+3.48): a(f'<rect x="{x-.35}" y="14.5" width=".7" height="2.1" rx=".2" fill="{P["dark"]}" opacity=".85"/>')
    a(f'<rect x="4.03" y="4.0" width=".8" height="16" fill="{P["dark"]}"/>')
    for i in range(11):
        y=16.6-i*1.05; a(f'<path d="M4.17 {y} L4.39 {y-.24} L4.61 {y}" fill="none" stroke="{P["hot"]}" stroke-width=".07" stroke-linecap="round" stroke-linejoin="round" opacity="{.95-i*.07}"/>')
    a('</svg>'); return ''.join(o)
