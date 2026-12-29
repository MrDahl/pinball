extends SceneTree
## Function tests for Neonbyen, Skoven and Maskinen, through physics wherever possible.
var m
func ck(n,ok): print("PRINT ","OK   " if ok else "FAIL ",n)
func _initialize(): m = load("res://main.tscn").instantiate(); root.add_child(m)
func use(id): 
	for i in Tables.ALL.size(): if Tables.ALL[i].id == id: m.set_table(i)
	m._new_game(); m.save_armed = false
func shoot(p: Vector2, v: Vector2, steps := 120):
	var b = m.sim.balls[0]; b.p = p; b.v = v; b.layer = 0; b.h = 0; b.hold = 0; b.cool = {}; b.inside = {}
	for i in steps: m.sim.step()
	m._events(); return b
func ticks(sec: float): for i in int(sec*60): m.rules.tick(1.0/60)
func _process(_d):
	m.set_process(false); m.sfx.sound = false; m.sfx.haptic = false
	# --- Neonbyen
	use("neon"); var r = m.rules; var L: Dictionary = m.L
	ck("neon: fire flippere, oeverste foelger siden", m.sim.flips.size()==4); m.keys[0]=true; m._apply(false); ck("neon: venstre side loefter to flippere", m.sim.flips[0].on and m.sim.flips[2].on and not m.sim.flips[1].on and not m.sim.flips[3].on); m.keys[0]=false; m._apply(false)
	var n0: int = r.left; shoot(Vector2(L.bricks[14][0],L.bricks[14][1]+.9),Vector2(0,-15),40); ck("neon: klods knuses af kuglen", r.left==n0-1 and m.sim.off[14]==1); ck("neon: kuglen springer tilbage", m.sim.balls[0].v.y>0)
	var b = shoot(Vector2(L.tubes[0].pts[0][0],10.2),Vector2(0,-20),40); ck("neon: roeret fanger kuglen", b.layer==2); for i in 480*2: m.sim.step(); if b.layer==0: break
	ck("neon: roeret slipper den bag muren", b.layer==0 and b.p.y<3.2); m._events(); ck("neon: roer taeller", r.runs==1)
	r.fire_t=5; m.sim.pass_through=true; n0=r.left; m.sim.balls[0].p=Vector2(4.39,17); shoot(Vector2(L.bricks[15][0],6.6),Vector2(0,-24),70); ck("neon: ildkugle braender igennem flere", r.left<=n0-2); r.tick(6); ck("neon: ildkugle slutter", not m.sim.pass_through)
	for i in 28: if not m.sim.off[i]: m.sim.off[i]=1; m.sim.ehp[i]=0; m.sim.events.append(["el",i,Vector2.ZERO,5.0])
	m._events(); ck("neon: mur vaeltet", r.wall==2 and r.left<=0); m.sim.balls[0].p=Vector2(4.39,17); ticks(3); ck("neon: ny mur bygges", r.left>10)
	m.multiball=false; for k in 4: m.sim.events.append(["sensor","let%d"%k,Vector2.ZERO,0.0])
	m._events(); ck("neon: NEON giver multikugle", m.multiball)
	# --- Skoven
	use("forest"); r = m.rules; L = m.L
	shoot(Vector2(L.animals[1][1],L.animals[1][2]+.95),Vector2(0,-14),40); ck("skov: haren findes", r.caught==1 and m.sim.off[1]==1)
	b = shoot(Vector2(-.5,7.3),Vector2.ZERO,200); ck("skov: stroemmen foerer mod soeen", b.p.x<-.5)
	b = shoot(Vector2(L.pits[0].x+.5,L.pits[0].y),Vector2(0,1),400); ck("skov: froeen fanger", b.hold>0 or r.jumps>0); for i in 900: m.sim.step()
	m._events(); ck("skov: froespring", r.jumps>=1)
	b = shoot(Vector2(3.36,10.4),Vector2(0,-16),50); ck("skov: ind i traestammen", b.layer==2); for i in 700: m.sim.step(); if b.layer==0: break
	m._events(); ck("skov: ud af stammen", b.layer==0 and b.p.y<5.6 and r.logs==1)
	for k in 6: r.items[k]=true
	for k in 4: if m.sim.off[k]==0: m.sim.off[k]=1; m.sim.events.append(["el",k,Vector2.ZERO,3.0])
	m._events(); ck("skov: sommer", r.season==1 and r.count()==0 and m.sim.off[0]==0)
	for s in 2:
		for k in 6: m.sim.events.append(["sensor","item%d"%k,Vector2.ZERO,0.0])
		for k in 4: m.sim.off[k]=1; m.sim.events.append(["el",k,Vector2.ZERO,3.0])
		m._events()
	ck("skov: vinter med is", r.season==3 and m.sim.ice)
	b = shoot(Vector2(L.pits[0].x,L.pits[0].y-.1),Vector2(0,.5),20); var bl: int = m.balls_left
	for k in 6: m.sim.events.append(["sensor","item%d"%k,Vector2.ZERO,0.0])
	for k in 4: m.sim.off[k]=1; m.sim.events.append(["el",k,Vector2.ZERO,3.0])
	m._events(); ck("skov: et aar giver ekstra kugle", r.season==0 and r.year==2 and m.balls_left>=bl+1)
	# --- Maskinen
	use("machine"); r = m.rules; L = m.L
	for k in 3: shoot(Vector2(L.plates[k][0],5.5),Vector2(0,-15),40)
	ck("maskine: panser brydes", m.sim.off[1]==1 and m.sim.off[2]==1 and m.sim.off[3]==1 and r.armour_t>0)
	var h0: int = r.hp; shoot(Vector2(L.head[0]+.2,5.3),Vector2(0,-15),40); ck("maskine: kaeben tager skade", r.hp==h0-1)
	b = shoot(Vector2(L.pits[0].x,L.pits[0].y+.5),Vector2(0,-9),60); ck("maskine: magnet griber", b.hold>0); for i in 520: m.sim.step(); if b.hold<=0: break
	ck("maskine: magnet skyder op", b.v.y<-20); m._events(); ck("maskine: magnetskud taeller", r.magnets==1)
	b = shoot(Vector2(-4.3,9),Vector2.ZERO,200); ck("maskine: baand baerer op", b.p.y<8.2); m.sim.belt_dir=-1.0; b = shoot(Vector2(-4.3,7),Vector2.ZERO,150); ck("maskine: baand vender", b.p.y>7.3); m.sim.belt_dir=1.0
	r.power_t=0; r.las=0; r.las_t=0; r.tick(.01); ck("maskine: laser spaerrer", m.sim.off[4]==0); b = shoot(Vector2(-2.9,9.8),Vector2(0,-14),45); ck("maskine: kuglen afvises af laser", b.p.y>8.9)
	for k in 2: m.sim.events.append(["el",6+k,Vector2.ZERO,3.0])
	m._events(); r.tick(.01); ck("maskine: stroemsvigt stopper alt", r.power_t>0 and m.sim.off[4]==1 and m.sim.movers[0].speed==0.0)
	bl = m.balls_left; for k in r.hp: m.sim.events.append(["el",0,Vector2.ZERO,5.0])
	m._events(); ck("maskine: vogter slaaet", r.kills==1 and r.down_t>0 and m.balls_left==bl+1 and m.multiball); ticks(8); ck("maskine: MK 2 vaagner staerkere", r.level==2 and r.hp==10 and m.sim.off[1]==0)
	# --- Blockforge
	use("blockforge"); r = m.rules; L = m.L; ck("blok: foerste bane i menuen", Tables.ALL[0].id=="blockforge")
	for q in L.ores: shoot(Vector2(q[0]+q[2]*.9,q[1]+q[3]*.9),Vector2(-q[2],-q[3])*12,60)
	ck("blok: tre malme samler ressourcer", r.stage==1 and r.res==[1,1,1])
	for i in 3: shoot(Vector2(L.bumpers[i][0],L.bumpers[i][1]+1.0),Vector2(0,-10),12)
	ck("blok: mineraler udvindes", r.bumps>=3); for i in 15: m.sim.events.append(["bump",0,Vector2.ZERO,5.0])
	m._events(); ck("blok: minen er fuld", r.bumps==15 and r.stage==1)
	b = shoot(Vector2(1.5,9.0),Vector2(0,-14),60); ck("blok: vognen tager kuglen", b.layer==2); for i in 480*4: m.sim.step(); if b.layer==0: break
	ck("blok: vognen afleverer til venstre", b.layer==0 and b.p.y>12.5 and b.p.x<-2.5); m._events(); ck("blok: vaerkstedet aabner", r.stage==2 and r.res==[3,3,3])
	for q in L.forge: shoot(Vector2(q[0],q[1]+1.0),Vector2(0,-14),60)
	ck("blok: energikerne giver x2", r.stage==3 and m.factor==2 and r.crafted==1); ticks(31); ck("blok: x2 slutter", m.factor==1)
	shoot(Vector2(-4.25,7.9),Vector2(0,-22),50); ck("blok: venstre bane", r.ways[0]); shoot(Vector2(3.42,7.9),Vector2(0,-22),50); ck("blok: hoejre bane", r.ways[1])
	b = shoot(Vector2(1.5,9.0),Vector2(0,-14),60); for i in 480*4: m.sim.step(); if b.layer==0: break
	m._events(); ck("blok: nat efter tre baner", r.stage==4 and r.night_to==1.0); ticks(61); ck("blok: solopgang naar tiden er gaaet", r.night_to==0.0 and r.stage==4); ticks(8); ck("blok: natten kommer igen", r.night_to==1.0)
	bl = m.balls_left; for q in L.lanterns: shoot(Vector2(q[0]+q[2]*1.0,q[1]+q[3]*1.0),Vector2(-q[2],-q[3])*13,50)
	ck("blok: lanterner giver ekstra kugle", r.stage==5 and m.balls_left==bl+1)
	for k in 3: m.sim.events.append(["el",r.blink[k],Vector2.ZERO,5.0])
	m._events(); ck("blok: kernen vaagner med multikugle", r.core_up and m.multiball and m.queue.size()==2 and m.sim.movers[0].on)
	shoot(Vector2(L.core[0],L.core[1]+1.4),Vector2(0,-14),60); ck("blok: kernen giver jackpot", r.jackpots>=1)
	m.multiball=false; r.tick(.01); ck("blok: naeste verden", r.world==2 and r.stage==0 and not m.sim.movers[0].on)
	# --- shared
	for i in 6: m.extras=3; bl = m.balls_left; m._extra(); if m.balls_left!=bl: ck("loft paa ekstra kugler",false)
	ck("loft paa ekstra kugler", m.balls_left==bl)
	m.tops={}      # start from empty lists: old bot scores would push the test scores out of the top 10
	for i in Tables.ALL.size():
		m.set_table(i); m._new_game(); for q in 200: m._process(1.0/60)
		m._pause(); m._help(false); m._scores(); m._menu(); m._new_game(); m.score=1000+i; m._game_over()
	m.tops={}; m._load(); var good := true; for i in Tables.ALL.size(): good = good and (1000+i) in m.tops[Tables.ALL[i].id]
	ck("syv separate rekordlister gemmes", good); quit(); return true
