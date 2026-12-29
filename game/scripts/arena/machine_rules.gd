extends ArenaRules
## Maskinen: a boss fight. Break the armour plates, hit the Guardian in the jaw and survive its machinery.
const HEAD := 0; const PLATE := 1; const LASER := 4; const GENE := 6
var level := 1; var hp := 8; var maxhp := 8; var kills := 0; var hits := 0; var down_t := 0.0; var armour_t := 0.0; var las_t := 0.0; var las := 0; var power_t := 0.0; var belt_t := 0.0; var gens := [false,false]; var magnets := 0
var boss: Node3D; var eye_m: StandardMaterial3D; var pupil: Node3D; var plates: Array = []; var fists: Array = []; var arms: Array = []; var beams: Array = []; var gen_m: Array = []; var chev: Array = []; var gears: Array = []; var hurt := 0.0; var sink := 0.0; var eye_h: StandardMaterial3D; var magv := 0.0
func setup() -> void:
	boss = Node3D.new(); v.add_child(boss); v.mi("boss",v.painted,Vector3.ZERO,boss); var hp0 := Vector3(L.head[0],.95,L.head[1]); v.mi("boss_rim",v.painted,hp0,boss); eye_m = v.neon(Color("ff4a35")); v.mi("boss_eye",eye_m,hp0,boss,false); pupil = v.mi("boss_pupil",v.painted,hp0+Vector3(0,.2,0),boss,false); eye_h = v.halomat(Color("ff4a35")); v.quad(4.4,eye_h,hp0+Vector3(0,.3,0),boss)
	for q in L.plates: plates.append(v.mi("plate",v.painted,Vector3(q[0],0,q[1])))
	for i in 2:
		fists.append(v.mi("fist",v.painted)); arms.append(v.mi("arm",v.painted)); var m := v.neon(Color("5cc8ff")); gen_m.append(m); v.mi("gen%d"%i,v.painted); var hm := v.halomat(Color("5cc8ff")); v.quad(1.8,hm,Vector3(L.gens[i][0],.66,L.gens[i][1])); gen_m[i] = hm
		var b := MeshInstance3D.new(); var bx := BoxMesh.new(); var q: Array = L.lasers[i]; bx.size = Vector3(q[1][0]-q[0][0]-.2,.05,.05); b.mesh = bx; var lm := v.neon(Color("ff6a50")); b.material_override = lm; b.position = Vector3((q[0][0]+q[1][0])*.5,.4,q[0][1]); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(b); var lh := v.halomat(Color("ff4a35")); var h := v.quad(1.0,lh,Vector3(0,-.33,0),b); h.scale = Vector3(bx.size.x*1.35,1,.9); beams.append([b,lh])
	v.mi("mag_rim",v.painted,Vector3(L.pits[0].x,.01,L.pits[0].y),v,false)
	for i in L.belts.size():
		for k in 6: var n := Node3D.new(); v.add_child(n); var m := v.neon(Color("ffb52e")); v.mi("i_arrow",m,Vector3.ZERO,n,false).scale = Vector3(.24,1,.24); chev.append([n,i,k])
	for q in [["gearB",-4.62,.62,.62,1.0],["gearB",4.55,.75,.62,-1.0],["gearA",-4.15,20.35,.62,.8],["gearB",-3.32,20.9,.62,-1.2]]: gears.append([v.mi(q[0],v.painted,Vector3(q[1],q[3],q[2])),q[4]])
	_reset(1)
func start() -> void: kills = 0; hits = 0; magnets = 0; down_t = 0; power_t = 0; belt_t = 0; sim.belt_dir = 1.0; gens = [false,false]; _reset(1)
func _reset(n: int) -> void: level = n; maxhp = mini(6+2*n,16); hp = maxhp; down_t = 0; sim.ekick[HEAD] = 13.0; _armour()
func _armour() -> void:
	armour_t = 0
	for i in 3: sim.ehp[PLATE+i] = 1 if level < 2 else 2; sim.off[PLATE+i] = 0; sim.ekick[PLATE+i] = 8.0
	for i in 2: sim.ekick[LASER+i] = 10.0; sim.ekick[GENE+i] = 5.0
func event(e: Array) -> void:
	var pos: Vector2 = e[2]
	match e[0]:
		"el": _el(e[1],pos)
		"mover": g._add(250); g.sfx.play("clank",-5,.08); g.sfx.buzz(18,.45); v.hit("fist%d"%e[1])
		"pit": magv = 1.0; g.sfx.play("zap",-6,0,.6); g.sfx.buzz(60,.4)
		"pit_out": magnets += 1; var p: int = g._add(2000); g._info("Magnetskud  +"+g.fmt(p)); g.sfx.play("launch",-3); g.sfx.buzz(40,.8,true)
		"sensor": g._add(500)
func _el(i: int, pos: Vector2) -> void:
	if i == HEAD:
		if down_t > 0: g._add(100); return
		hits += 1; hp -= 1; hurt = 1.0; g.shake = .12; var p: int = g._add(3500); g.sfx.play("clank",0,.05,.75); g.sfx.buzz(50,.9,true); v.burst(pos,Color("ff8a3c"),24); g._info("Fuldtræffer!  +"+g.fmt(p))
		if hp <= 0: _defeat()
	elif i < LASER:
		var dead: bool = sim.off[i] == 1; g._add(1500 if dead else 500); g.sfx.play("clank",-2,.06,1.1); g.sfx.buzz(30,.6); v.hit("plate%d"%(i-PLATE)); v.burst(pos,Color("c9d2e0"),14 if dead else 6)
		if dead and sim.off[PLATE] and sim.off[PLATE+1] and sim.off[PLATE+2]: armour_t = 30.0; g._info("Panseret er væk: ram kæben!"); g.sfx.play("boss",-5,.03,1.2); g._add(7500)
	elif i < GENE: g._add(50); g.sfx.play("zap",-7,.08); g.sfx.buzz(20,.5)
	else:
		var k := i-GENE; g.sfx.play("target",-4,.03); g._add(400)
		if power_t <= 0 and not gens[k]:
			gens[k] = true; v.burst(pos,Color("5cc8ff"),12)
			if gens[0] and gens[1]: gens = [false,false]; power_t = 14.0; g._info("Strømsvigt! Næver og lasere står stille"); g.sfx.play("crash",-4); g._add(2000)
			else: g._info("Generator 1/2")
func _defeat() -> void:
	kills += 1; var p: int = g._add(35000); down_t = 7.0; g.shake = .5; g.sfx.play("boom",1,0); g.sfx.buzz(260,1.0,true); sim.kick_on = [true,true]; g.mult = mini(g.mult+1,6)
	for k in 3: v.burst(Vector2(L.head[0]+(k-1)*1.1,L.head[1]+.4),[Color("ff4a35"),Color("ffc23d"),Color("ffffff")][k],40)
	var xb: bool = kills % 2 == 1 and g._extra()
	if g.multiball: g._big("Vogteren er slået!\n+"+g.fmt(p),1.5)
	else: g._start_multi(2,"Vogter MK %d slået  +%s" % [level,g.fmt(p)]); g._big("Vogteren er slået!"+("\nEkstra kugle" if xb else ""),1.6)
func tick(dt: float) -> void:
	if down_t > 0:
		down_t -= dt
		if down_t <= 0: _reset(level+1); g._info("Vogter MK %d vågner" % level); g.sfx.play("boss",-1,0)
	if armour_t > 0 and down_t <= 0:
		armour_t -= dt
		if armour_t <= 0: _armour(); g._info("Panseret er repareret"); g.sfx.play("clank",-4,0,.6)
	las_t += dt
	if las_t > 3.2: las_t = 0; las = (las+1)%3
	if power_t > 0: power_t -= dt
	belt_t += dt
	if belt_t > 10.0: belt_t = 0; sim.belt_dir = -sim.belt_dir
	var quiet := power_t > 0 or down_t > 0
	for i in 2: sim.off[LASER+i] = 0 if (las == i and not quiet) else 1; sim.movers[i].speed = 0.0 if quiet else ((1.0+.12*level)*(1.6 if hp*5 <= maxhp*2 else 1.0))
func draw(dt: float) -> void:
	var c := v.clock; hurt = maxf(0,hurt-dt*3); magv = maxf(0,magv-dt); sink = lerpf(sink,1.0 if down_t > .6 else 0.0,1.0-exp(-dt*3))
	boss.position = Vector3(.07*sin(c*70)*hurt,-.35*sink,.06*hurt); boss.rotation = Vector3(0,.05*sin(c*41)*hurt+.07*sink,.05*sink)
	var tg := Vector2(L.head[0],12); var bd := 1e9
	for b in sim.balls: if b.p.y < bd: bd = b.p.y; tg = b.p
	var d := (tg-Vector2(L.head[0],L.head[1])); d = d.limit_length(1.0)*.24; pupil.position = pupil.position.lerp(Vector3(L.head[0]+d.x,1.13,L.head[1]+d.y),1.0-exp(-dt*10)); pupil.visible = sink < .4
	var angry := hp*5 <= maxhp*2; var col := Color("ffb02e").lerp(Color("ff2a1a"),1.0-float(hp)/maxhp); if hurt > .5: col = Color.WHITE
	if angry: col = col.lerp(Color("ff8a6a"),.5+.5*sin(c*12))
	eye_m.albedo_color = col.lerp(Color("2a1a1a"),sink); eye_h.albedo_color = Color(col,.32*(1-sink)+.4*hurt)
	for i in 3: plates[i].position.y = lerpf(plates[i].position.y,-.75 if sim.off[PLATE+i] else 0.0,1.0-exp(-dt*12)); plates[i].position.z = L.plates[i][1]-.08*sin(v.kick.get("plate%d"%i,0.0)*PI)
	for i in 2:
		var p: Vector2 = sim.movers[i].p; fists[i].position = Vector3(p.x,.0,p.y); fists[i].rotation.y += dt*sim.movers[i].speed*(2.0 if i==0 else -2.0); var x0 := -3.75 if i==0 else 2.87; arms[i].position = Vector3((x0+p.x)*.5,.0,p.y); arms[i].scale = Vector3(maxf(.05,absf(p.x-x0)-.3),1,1)
		var on: bool = sim.off[LASER+i] == 0; beams[i][0].visible = on; beams[i][0].scale = Vector3(1,1+.7*sin(c*50),1+.7*sin(c*43)); beams[i][1].albedo_color.a = .55
		gen_m[i].albedo_color.a = .05 if power_t > 0 else (.7 if gens[i] else .28+.18*sin(c*4+i))
	for q in chev:
		var r: Rect2 = sim.belts[q[1]]; var u := fposmod(q[2]/6.0-sim.belt_dir*c*.32,1.0); q[0].position = Vector3(r.position.x+r.size.x*.5,.01,r.position.y+.35+u*(r.size.y-.7)); q[0].rotation.y = 0.0 if sim.belt_dir > 0 else PI; q[0].scale = Vector3.ONE*maxf(.02,minf(1.0,sin(u*PI)*2.2))
	for q in gears: q[0].rotation.y += dt*q[1]*(.15 if power_t > 0 else .9)
func lights() -> void:
	common_lights(); var c := v.clock; var open := bool(sim.off[PLATE]) and bool(sim.off[PLATE+1]) and bool(sim.off[PLATE+2])
	for k in 10: v.lamp("hp%d"%k,1.0 if down_t <= 0 and k < ceili(10.0*hp/maxhp) else 0.0)
	v.lamp("mag",1.0 if magv > 0 else (.75 if sim.t >= sim.pits[0].open_at else .05),0.0 if magv > 0 else .8)
	for k in 2: v.lamp("gen%d"%k,1.0 if gens[k] else (.0 if power_t > 0 else .5),0.0 if gens[k] else 1.0)
	for k in 3: v.lamp("aim%d"%k,maxf(0,sin(c*(9 if open else 4)+k*1.1)) if down_t <= 0 else 0.0)
func text() -> String:
	if down_t > 0: return "Vogteren genstarter ..."
	var n := 3-sim.off[PLATE]-sim.off[PLATE+1]-sim.off[PLATE+2]
	return "Vogter MK %d:  %s" % [level,("bryd panseret, %d tilbage" % n) if n > 0 else ("ram kæben, %d/%d" % [hp,maxhp])]
func help() -> Array: return [["Vogteren","Bryd de tre panserplader, og ram robotten i kæben, til den bryder sammen. Den kommer igen, stærkere."],["Magneten","Fanger kuglen midt på banen og skyder den op mod robotten."],["Samlebånd","Bærer kuglen op eller ned. Pilene viser retningen, og den skifter."],["Generatorer","Ram dem begge i siderne, så stopper lasere og næver i 14 sekunder."]]
func stats() -> String: return "Vogtere slået %d     Fuldtræffere %d\nMagnetskud %d" % [kills,hits,magnets]
func bonus() -> int: return hits*250+magnets*100
