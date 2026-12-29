extends ArenaRules
## Blockforge: gather resources, mine, forge a core, explore, survive the night and wake the ancient core.
## Six missions in a fixed order; day, night, mining and multiball each give the landscape its own light.
enum {GATHER, MINE, FORGE, WAYS, NIGHT, CORE}
const ORE := 0; const HATCH := 3; const LAN := 6; const FULL := 3; const BUMPS := 15; const NIGHT_T := 60.0; const DAWN_T := 7.0; const DOUBLE_T := 30.0
const NAMES := ["Træ","Sten","Krystal"]; const RCOL := [Color("d9974f"),Color("c9d3df"),Color("63e6ff")]; const MCOL := [Color("63e6ff"),Color("ff7ae0"),Color("ffc24d")]
var stage := GATHER; var world := 1; var worlds := 0; var done := 0; var res := [0,0,0]; var got := [false,false,false]; var hatch := [false,false,false]; var ways := [false,false,false]; var lan := [false,false,false]; var blink := [0,0,0]; var hit := [false,false,false]
var bumps := 0; var night_t := 0.0; var dawn_t := 0.0; var tries := 0; var double_t := 0.0; var core_up := false; var jackpots := 0; var trips := 0; var crafted := 0; var mined := 0
var fl: ShaderMaterial; var minerals: Array = []; var ores: Array = []; var hatches: Array = []; var lans: Array = []; var cart: Node3D; var cart_s := .5; var core_n: Node3D; var core_m: StandardMaterial3D; var core_h: StandardMaterial3D; var shaft_h: StandardMaterial3D; var smoke: CPUParticles3D; var sparks: CPUParticles3D; var flies: CPUParticles3D; var chips: Control; var pips: Array = []
var night := 0.0; var night_to := 0.0; var mine := 0.0; var energy := 0.0; var core_v := 0.0; var hurt := 0.0
func setup() -> void:
	fl = ShaderMaterial.new(); fl.shader = load("res://scripts/arena/floor_world.gdshader"); fl.set_shader_parameter("a",load("res://assets/blockforge/playfield.png")); fl.set_shader_parameter("b",load("res://assets/blockforge/playfield1.png")); fl.set_shader_parameter("mask",load("res://assets/blockforge/mask.png")); fl.set_shader_parameter("core",Vector2(L.core[0],L.core[1])); v.floor_node.material_override = fl
	v.mi("rail",v.painted)
	for i in L.bumpers.size():
		var p := Vector3(L.bumpers[i][0],0,L.bumpers[i][1]); v.mi("min%d_base"%i,v.painted,p); var m := v.glowmat(MCOL[i]); m.vertex_color_use_as_albedo = true; m.albedo_color = MCOL[i]; m.roughness = .2; var hm := v.halomat(MCOL[i]); v.quad(2.7,hm,p+Vector3(0,.05,0)); minerals.append([v.mi("min%d"%i,m,p),m,hm])
	for i in 3:
		ores.append(_block("ore%d"%i,L.ores[i],RCOL[i])); var h := _block("hatch",L.forge[i],Color("ff8a2c")); var hg := v.neon(Color("ff8a2c")); v.mi("hatch_glow",hg,Vector3.ZERO,h[0],false); h.append(hg); hatches.append(h)
		var l := _block("lantern",L.lanterns[i],Color("ffc85a")); var lg := v.neon(Color("ffc85a")); v.mi("lantern_glow",lg,Vector3.ZERO,l[0],false); l.append(lg); lans.append(l)
	cart = v.mi("cart",v.painted); var cp := Vector3(L.core[0],0,L.core[1]); v.mi("core_rim",v.painted,cp+Vector3(0,-.42,0),v,false)
	core_n = Node3D.new(); core_n.position = cp; v.add_child(core_n); core_m = v.glowmat(Color("b46bff")); core_m.vertex_color_use_as_albedo = true; core_m.albedo_color = Color("b46bff"); core_m.roughness = .15; v.mi("core",core_m,Vector3.ZERO,core_n); core_h = v.halomat(Color("b46bff")); v.quad(4.6,core_h,cp+Vector3(0,.06,0)); shaft_h = v.halomat(Color("d9b0ff")); v.quad(1.5,shaft_h,cp+Vector3(0,.075,0))
	smoke = _cubes(9,2.6,.13,Color(.85,.88,.92),Vector3(L.forge[0][0]+.08,1.65,7.1),Vector3(.25,.5,-.5)); sparks = _cubes(16,.9,.05,Color("ffb04d"),Vector3(L.forge[1][0],.75,7.9),Vector3(0,.8,.7)); sparks.spread = 60; sparks.emitting = false
	flies = _cubes(22,5.0,.05,Color("ffe98a"),Vector3(L.cx,.9,11),Vector3(.3,0,-.3)); flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; flies.emission_box_extents = Vector3(4,.3,7); flies.spread = 180; flies.emitting = false
	start()
## A target block turned towards the playfield: [node, position, direction, halo]
func _block(n: String, q: Array, c: Color) -> Array:
	var nd := Node3D.new(); nd.position = Vector3(q[0],0,q[1]); nd.rotation.y = atan2(q[2],q[3]); v.add_child(nd); v.mi(n,v.painted,Vector3.ZERO,nd); var hm := v.halomat(c); v.quad(1.9,hm,Vector3(0,.97,.1),nd); return [nd,Vector3(q[0],0,q[1]),Vector3(q[2],0,q[3]),hm]
func _cubes(n: int, life: float, sz: float, c: Color, p: Vector3, dir: Vector3) -> CPUParticles3D:
	var e := CPUParticles3D.new(); e.amount = n; e.lifetime = life; e.direction = dir.normalized(); e.initial_velocity_min = dir.length()*.6; e.initial_velocity_max = dir.length()*1.3; e.spread = 14; e.gravity = Vector3.ZERO; e.scale_amount_min = .6; e.scale_amount_max = 1.4; e.color = c
	var b := BoxMesh.new(); b.size = Vector3.ONE*sz; var m := v.neon(Color.WHITE); m.vertex_color_use_as_albedo = true; b.material = m; e.mesh = b; var cv := Curve.new(); cv.add_point(Vector2(0,.2)); cv.add_point(Vector2(.25,1)); cv.add_point(Vector2(1,0)); e.scale_amount_curve = cv; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; e.position = p; v.add_child(e); return e
func gone() -> void: if chips: chips.queue_free(); chips = null
func start() -> void:
	world = 1; worlds = 0; done = 0; jackpots = 0; trips = 0; crafted = 0; mined = 0; double_t = 0; res = [0,0,0]; core_up = false; night_to = 0; dawn_t = 0; sim.movers[0].on = false
	for i in sim.ekick.size(): sim.ekick[i] = 5.0
	_stage(GATHER)
func ball() -> void: if core_up: _world_done()
func _stage(s: int) -> void:
	stage = s; got = [false,false,false]; hatch = [false,false,false]; ways = [false,false,false]; lan = [false,false,false]; hit = [false,false,false]; tries = 0; dawn_t = 0
	if s != MINE: bumps = 0      # minerals mined while gathering count towards the expedition
	if s == NIGHT: _dusk()
	else: night_to = 0
	if s == CORE: blink = [randi()%3,HATCH+randi()%3,LAN+randi()%3]
func _dusk() -> void: night_to = 1.0; night_t = NIGHT_T; dawn_t = 0; g.sfx.play("dusk",-3,0)
func _mission(note: String, pts: int, next: int) -> void:
	done += 1; var p: int = g._add(pts) if pts > 0 else 0; sim.kick_on = [true,true]; g.shake = .15; g.sfx.play("bonus",-1,0); g.sfx.buzz(80,.8,true); v.burst(Vector2(L.core[0],L.core[1]),Color("ffd76a"),44); g._big(note+("\n+"+g.fmt(p) if p > 0 else ""),1.3); _stage(next)
	for k in 6: v.flash("m%d"%k,.8)
func _gain(i: int) -> void: res[i] = mini(res[i]+1,FULL); mined += 1; v.flash("r%d%d"%[i,res[i]-1],.5)
func _full() -> bool: return res[0] >= FULL and res[1] >= FULL and res[2] >= FULL
func event(e: Array) -> void:
	var pos: Vector2 = e[2]
	match e[0]:
		"bump":
			var i: int = e[1]; v.hit("min%d"%i); g.bumps += 1; g._add(100); g.sfx.play("pick",-3,.12); g.sfx.buzz(14,.35); v.burst(pos,MCOL[i],7)
			if stage <= MINE and bumps < BUMPS:
				bumps += 1
				if stage == MINE and bumps % 5 == 0: _gain(res.find(res.min()))
				if stage == MINE and bumps == BUMPS: g._info("Vognen er lastet: skyd op i minen!"); g.sfx.play("power",-3)
		"el": _el(e[1],pos)
		"mover": _core_hit(pos)
		"sensor": _way(str(e[1]),pos)
		"orbit": g.orbits += 1; var c: int = g._shot(); var p: int = g._add(750*c); g.sfx.play("orbit",-3,.02); g.sfx.buzz(25,.5); g._info(("Rundt om landet  +" if c<2 else "Combo ×%d  +"%c)+g.fmt(p))
		"tube_in": g.sfx.play("cart",-4,.03); g.sfx.buzz(40,.4)
		"tube": _delivered(pos)
func _el(i: int, pos: Vector2) -> void:
	v.hit("el%d"%i); g.sfx.buzz(24,.55)
	if stage == CORE and not core_up and i in blink:
		var k: int = blink.find(i)
		if not hit[k]:
			hit[k] = true; g._add(1500); g.sfx.play("zap",-3,.03); v.burst(pos,Color("c88aff"),20); var n: int = hit.count(true)
			if n == 3: _wake()
			else: g._info("Kernen vågner  %d/3" % n)
			return
	if i < HATCH: _ore(i,pos)
	elif i < LAN:
		var k := i-HATCH; g.sfx.play("forge",-5,.05)
		if stage == FORGE and not hatch[k]:
			hatch[k] = true; g._add(750); v.burst(pos,Color("ff9a3c"),18); sparks.emitting = true
			if hatch.count(true) == 3: crafted += 1; res = [0,0,0]; double_t = DOUBLE_T; g.factor = 2; _mission("Energikerne smedet!\nAlt ×2 i 30 s",0,WAYS); g.sfx.play("power",-2)
			else: g._info("Værkstedet arbejder  %d/3" % hatch.count(true))
		else: g._add(150)
	else:
		var k := i-LAN; g.sfx.play("target",-5,.03)
		if stage == NIGHT and dawn_t <= 0 and not lan[k]:
			lan[k] = true; g._add(1000); v.burst(pos,Color("ffd76a"),20); g.sfx.play("star",-2,.02)
			if lan.count(true) == 3:
				var x: bool = g._extra(); _mission("Natten er overlevet!"+("\nEkstra kugle" if x else ""),0 if x else 10000,CORE); g.sfx.play("dawn",-2)
			else: g._info("Lanterne tændt  %d/3" % lan.count(true))
		else: g._add(150)
func _ore(i: int, pos: Vector2) -> void:
	g._add(250); g.sfx.play(["wood","clank","pick"][i],-3,.05); v.burst(pos,RCOL[i],12); var more: bool = res[i] < FULL
	if more: _gain(i)
	if stage == GATHER:
		if not got[i]:
			got[i] = true
			if got.count(true) == 3: _mission("Ressourcer samlet",2500,MINE); return
		g._info("%s  %d/%d" % [NAMES[i],res[i],FULL])
	elif stage == FORGE or stage == MINE: g._info("%s  %d/%d" % [NAMES[i],res[i],FULL])
	elif _full(): crafted += 1; res = [0,0,0]; var p: int = g._add(5000); g._info("Ekstra energikerne  +"+g.fmt(p)); g.sfx.play("forge",-2); sparks.emitting = true
	elif more: g._info("%s  %d/%d" % [NAMES[i],res[i],FULL])
func _way(id: String, pos: Vector2) -> void:
	if id.begins_with("out"): g._add(500); return
	if not id.begins_with("way"): return
	for b in sim.balls:
		if b.layer == 0 and b.p.distance_to(pos) < .6 and b.v.y < 0.0: g._add(200); _explore(0 if id == "wayL" else 1); return
func _explore(k: int) -> void:
	if stage != WAYS or ways[k]: return
	ways[k] = true; g._add(1000); g.sfx.play("lane",-2,.02,1.0+.15*ways.count(true))
	if ways.count(true) == 3: _mission("Nye horisonter",10000,NIGHT)
	else: g._info("Bane udforsket  %d/3" % ways.count(true))
func _delivered(pos: Vector2) -> void:
	trips += 1; g.ramps += 1; var c: int = g._shot(); var p: int = g._add(1000*c); g.sfx.play("ramp",-4,.02); v.burst(pos,Color("f0a05c"),12)
	if stage == MINE and bumps >= BUMPS: res = [FULL,FULL,FULL]; _mission("Lasten er hjemme",5000,FORGE); return
	g._info(("Minevogn  +" if c<2 else "Combo ×%d  +"%c)+g.fmt(p)); _explore(2)
func _wake() -> void:
	done += 1; core_up = true; sim.movers[0].on = true; hurt = 1.0; sim.kick_on = [true,true]; var p: int = g._add(25000); g.sfx.play("core",0,0); v.burst(Vector2(L.core[0],L.core[1]),Color("c88aff"),60); g._start_multi(2,"Jackpot  +"+g.fmt(p)); g._big("Den gamle kerne\n+"+g.fmt(p),1.5)
func _core_hit(pos: Vector2) -> void:
	hurt = 1.0; jackpots += 1; var p: int = g._add(5000); g._info("Jackpot  +"+g.fmt(p)); g.sfx.play("jackpot",-4,.03); g.sfx.buzz(50,.9,true); v.burst(pos,Color("c88aff"),24); g.shake = .1
func _world_done() -> void:
	core_up = false; sim.movers[0].on = false; worlds += 1; world += 1; g.mult = mini(g.mult+1,6); res = [0,0,0]; g._big("Verden %d"%world+"\nAlt ganges med %d"%g.mult,1.4); g.sfx.play("dawn",-2); _stage(GATHER)
func tick(dt: float) -> void:
	if core_up and not g.multiball: _world_done()
	if double_t > 0:
		double_t -= dt
		if double_t <= 0: g.factor = 1
	if stage == NIGHT:
		if dawn_t > 0:
			dawn_t -= dt
			if dawn_t <= 0: _dusk(); g._info("Natten falder på igen")
		else:
			night_t -= dt
			if night_t <= 0:      # the first failed night puts the lanterns out, after that they stay lit
				tries += 1; dawn_t = DAWN_T; night_to = 0; g.sfx.play("dawn",-6); g._info("Solen står op: prøv igen")
				if tries == 1: lan = [false,false,false]
func draw(dt: float) -> void:
	var c := v.clock; var ease := 1.0-exp(-dt*1.6); var menu: bool = g.state == 0
	night = lerpf(night,(.5-.5*cos(c*.35)) if menu else night_to,ease); mine = lerpf(mine,1.0 if stage == MINE and not menu else 0.0,ease*2); energy = lerpf(energy,1.0 if core_up else 0.0,ease*2); hurt = maxf(0,hurt-dt*3)
	core_v = lerpf(core_v,1.0 if core_up else 0.0,1.0-exp(-dt*4))
	fl.set_shader_parameter("night",night); fl.set_shader_parameter("mine",mine); fl.set_shader_parameter("energy",energy); fl.set_shader_parameter("clock",c)
	g.sun.light_energy = lerpf(lerpf(.62,.2,night),.32,energy); g.sun.light_color = Color(T.sun).lerp(Color("9db4ff"),night).lerp(Color("d6a8ff"),energy); g.env.ambient_light_energy = lerpf(.42,.36,night); g.env.ambient_light_color = Color(T.ambient).lerp(Color("5c78c8"),night).lerp(Color("9a70e0"),energy); g.env.background_color = Color(T.bg).lerp(Color("0b1024"),night).lerp(Color("1a0c30"),energy)
	for i in 3:
		var k: float = v.kick.get("min%d"%i,0.0); var m: Array = minerals[i]; m[0].scale = Vector3(1+.12*k,1-.22*sin(k*PI),1+.12*k); m[1].emission_energy_multiplier = .22+.25*night+mine*(.35+.3*sin(c*5+i*2))+k*1.6; m[2].albedo_color.a = .1+.2*night+mine*.25+k*.5
		_push(ores[i],"el%d"%(ORE+i)); _push(hatches[i],"el%d"%(HATCH+i)); _push(lans[i],"el%d"%(LAN+i))
		var bl := .5+.5*sin(c*9); var bk := stage == CORE and not core_up
		ores[i][3].albedo_color = Color(RCOL[i],.4*bl if stage == GATHER and not got[i] else 0.0)
		if bk and blink[0] == i and not hit[0]: ores[i][3].albedo_color = Color(Color("c88aff"),.75*bl)
		var fire := (1.0 if hatch[i] else .45+.4*bl) if stage == FORGE else (.55+.15*sin(c*7+i) if double_t > 0 else .16+.05*sin(c*3+i)); var fc := Color("3a1c14").lerp(Color("ff8a2c"),fire).lerp(Color("ffe08a"),maxf(0,fire-.7)); var fh := .55*fire if stage == FORGE else .1
		if bk and blink[1] == HATCH+i and not hit[1]: fc = Color("3a1c5a").lerp(Color("d9a8ff"),bl); hatches[i][3].albedo_color = Color(Color("c88aff"),.75*bl)
		else: hatches[i][3].albedo_color = Color(Color("ff8a2c"),fh)
		hatches[i][4].albedo_color = fc
		var on := 1.0 if lan[i] or (menu or stage == CORE and not core_up and night > .1) else (.18+.35*bl if stage == NIGHT and dawn_t <= 0 else .12); var lc := Color("3c3428").lerp(Color("ffd76a"),on)
		if bk and blink[2] == LAN+i and not hit[2]: lc = Color("3a1c5a").lerp(Color("d9a8ff"),bl); lans[i][3].albedo_color = Color(Color("c88aff"),.75*bl)
		else: lans[i][3].albedo_color = Color(Color("ffc85a"),(.6 if on > .9 else .35*bl if stage == NIGHT and dawn_t <= 0 else 0.0))
		lans[i][4].albedo_color = lc; fl.set_shader_parameter("lan%d"%i,Vector3(lans[i][1].x,lans[i][1].z,1.0 if on > .9 else 0.0))
	core_n.position.y = lerpf(-.94,0.0,core_v)+(.05*sin(c*4) if core_up else 0.0); core_n.rotation.y = c*(1.5 if core_up else 0.0)*core_v; core_n.scale = Vector3.ONE*(1.0+.12*hurt); core_m.emission_energy_multiplier = .15+.12*done/6.0+core_v*(.5+.3*sin(c*9))+hurt; core_h.albedo_color.a = core_v*(.5+.2*sin(c*7))+.3*hurt; shaft_h.albedo_color.a = (.25+.1*sin(c*2)) if stage != CORE else .4+.3*sin(c*6)
	_cart(dt); smoke.speed_scale = 1.8 if stage == FORGE or double_t > 0 else 1.0; sparks.emitting = stage == FORGE or double_t > 0; flies.emitting = night > .5; flies.visible = night > .15; smoke.color = Color(.85,.88,.92).lerp(Color(.3,.36,.5),night)
	_chips()
func _push(q: Array, id: String) -> void: q[0].position = q[1]-q[2]*.09*sin(v.kick.get(id,0.0)*PI)
## The cart carries the ball along the track and then rolls back to the mine.
func _cart(dt: float) -> void:
	var q: Dictionary = sim.tubes[0]; var run := false
	for b in sim.balls: if b.layer == 2: cart_s = b.s; run = true; break
	if not run: cart_s = move_toward(cart_s,.75,dt*7.0)
	var s := clampf(cart_s,.02,q.len-.02); var i: int = clampi(q.s.bsearch(s)-1,0,q.p.size()-2); var u: float = clampf((s-q.s[i])/maxf(q.s[i+1]-q.s[i],1e-5),0,1); var p: Vector2 = q.p[i].lerp(q.p[i+1],u); var d: Vector2 = q.p[i+1]-q.p[i]
	cart.position = Vector3(p.x,lerpf(q.h[i],q.h[i+1],u)-.02+(.02*sin(v.clock*40) if run else 0.0),p.y); cart.rotation = Vector3(atan2(q.h[i+1]-q.h[i],d.length()),atan2(-d.x,-d.y),0)
## Three small resource counters under the ball counter.
func _chips() -> void:
	if not g.hud: return
	if not chips:
		chips = Control.new(); chips.anchor_left = 1; chips.anchor_right = 1; chips.position = Vector2(-262,94); chips.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.hud.add_child(chips); pips.clear()
		for i in 3:
			_panel(Vector2(i*76,0),Vector2(58,40),RCOL[i],10); var a := []
			for k in 3: a.append(_panel(Vector2(i*76+k*20,48),Vector2(18,18),RCOL[i],5))
			pips.append(a)
	for i in 3: for k in 3: pips[i][k].modulate = Color.WHITE if k < res[i] else Color(.25,.25,.32,.75)
func _panel(p: Vector2, s: Vector2, c: Color, r: int) -> Panel:
	var n := Panel.new(); var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(r); b.border_color = c.darkened(.35); b.border_width_bottom = int(s.y*.2); b.shadow_color = Color(0,0,0,.35); b.shadow_size = 3; n.add_theme_stylebox_override("panel",b); n.position = p; n.size = s; n.mouse_filter = Control.MOUSE_FILTER_IGNORE; chips.add_child(n); return n
func lights() -> void:
	common_lights(); var c := v.clock
	for i in 3:
		for k in 3: v.lamp("r%d%d"%[i,k],1.0 if k < res[i] else 0.0)
		var ch := maxf(0,sin(c*7-i*1.1)); var w := stage == WAYS
		v.lamp("wL%d"%i,(1.0 if ways[0] else ch) if w else .1); v.lamp("wR%d"%i,(1.0 if ways[1] else ch) if w else .1); v.lamp("wM%d"%i,(1.0 if ways[2] else ch) if w else (ch if stage == MINE and bumps >= BUMPS else .15))
		v.lamp("f%d"%i,(1.0 if hatch[i] else .9) if stage == FORGE else .05,0.0 if hatch[i] or stage != FORGE else 2.0); v.lamp("l%d"%i,1.0 if lan[i] else (.9 if stage == NIGHT and dawn_t <= 0 else .05),0.0 if lan[i] or stage != NIGHT else 2.0)
	for k in 6: v.lamp("m%d"%k,1.0 if k <= stage else 0.0,0.0 if k < stage else 1.2)
func text() -> String:
	match stage:
		GATHER: return "Saml træ, sten, krystal  %d/3" % got.count(true)
		MINE: return "Udvind mineraler  %d/%d" % [bumps,BUMPS] if bumps < BUMPS else "Skyd op i minen"
		FORGE: return "Ram værkstedet  %d/3" % hatch.count(true)
		WAYS: return "Udforsk tre baner  %d/3" % ways.count(true)
		NIGHT: return "Snart bliver det nat igen" if dawn_t > 0 else "Tænd lanterner  %d/3  %d s" % [lan.count(true),ceili(night_t)]
	return "Jackpot: ram kernen" if core_up else "Ram de blinkende mål  %d/3" % hit.count(true)
func help() -> Array: return [["Saml og udvind","Ram træ, sten og krystal til venstre. Mineralerne øverst giver også ressourcer, når minen er i gang."],["Minen","Skyd op i skakten til højre. Vognen kører kuglen hjem til venstre flipper."],["Værkstedet","Tre luger midt på banen. Med alle ressourcer smeder de en energikerne: alt ×2 i 30 sekunder."],["Natten","Tænd de tre lanterner, før tiden løber ud, og få en ekstra kugle."],["Den gamle kerne","Ram de blinkende mål. Så stiger kernen op og giver multikugle og jackpots."]]
func stats() -> String: return "Missioner %d     Verdener %d\nRessourcer %d     Energikerner %d\nMinevogne %d     Jackpots %d" % [done,worlds,mined,crafted,trips,jackpots]
func bonus() -> int: return mined*100+trips*200
