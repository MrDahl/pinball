extends ArenaRules
## Skoven: find what the season has to offer. A river carries the ball, a frog throws it back, and the year moves on.
const NAMES := ["Forår","Sommer","Efterår","Vinter"]; const FIND := ["blomster","bær","nødder","iskrystaller"]
const CROWN := ["f2a9cf","4f9a3f","e07a2c","8a7a6a"]; const TINT := ["ffffff","fff6dc","ffe2c0","dfeaff"]; const AMB := ["cfe6c8","e8e2b8","e6c8a4","c8dcf4"]
const FLAKE := [Color("ffc4e0"),Color("fff3a0"),Color("e8702c"),Color("ffffff")]
var season := 0; var year := 1; var items := [false,false,false,false,false,false]; var item_n: Array = []; var animals: Array = []; var found := 0; var jumps := 0; var logs := 0; var caught := 0; var seasons := 0
var floor_m: ShaderMaterial; var crown_m: StandardMaterial3D; var snow: Node3D; var frog: Node3D; var frog_t := 0.0; var ripples: Array = []; var flakes: CPUParticles3D; var caps: Array = []; var gust := 0.0; var logv := 0.0; var texs: Array = []; var log_n: Node3D; var pad: Node3D
func setup() -> void:
	for i in 4: texs.append(load("res://assets/forest/playfield%s.png" % ("" if i==0 else str(i))))
	floor_m = ShaderMaterial.new(); floor_m.shader = load("res://scripts/arena/floor_mix.gdshader"); floor_m.set_shader_parameter("a",texs[0]); floor_m.set_shader_parameter("b",texs[0]); v.floor_node.material_override = floor_m
	crown_m = v.painted.duplicate(); crown_m.albedo_color = Color(CROWN[0]); v.mi("crowns",crown_m); snow = v.mi("snow",v.painted,Vector3.ZERO,v,false); snow.visible = false
	log_n = v.mi("log",v.painted)
	for i in L.bumpers.size():
		var b: Array = L.bumpers[i]; var stump: bool = i >= 5; var nm := "stump" if stump else ("mushA" if b[2] > .46 else "mushB"); var k: float = b[2]/(.36 if stump else (.5 if nm=="mushA" else .42)); var h := Node3D.new(); h.position = Vector3(b[0],0,b[1]); h.scale = Vector3(k,1,k); v.add_child(h)
		v.mi(nm+"_base",v.painted,Vector3.ZERO,h); var y := .4 if stump else .5; caps.append([v.mi(nm+"_cap",v.painted,Vector3(0,y,0),h),y])
	for q in L.animals:
		v.mi(q[0]+"_hole",v.painted,Vector3(q[1],0,q[2])); animals.append(v.mi(q[0],v.painted,Vector3(q[1],0,q[2])))
	for q in L.items:
		var h := Node3D.new(); h.position = Vector3(q[0],.02,q[1]); v.add_child(h); var a := []
		for k in 4: var n := v.mi("it%d"%k,v.painted,Vector3.ZERO,h); n.visible = k==0; a.append(n)
		item_n.append([h,a,1.0])
	pad = v.mi("pad",v.painted,Vector3(L.flow.pond[0]+.0,.03,L.flow.pond[1])); frog = v.mi("frog",v.painted,Vector3(L.flow.pond[0]-.0,.06,L.flow.pond[1]))
	for i in 12: ripples.append(v.quad(.9,_rip(),Vector3.ZERO))
	flakes = CPUParticles3D.new(); flakes.amount = 46; flakes.lifetime = 7.0; flakes.preprocess = 7.0; flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; flakes.emission_box_extents = Vector3(5.5,.2,10); flakes.position = Vector3(0,3.4,8); flakes.direction = Vector3(.3,-.35,1); flakes.spread = 18; flakes.gravity = Vector3.ZERO; flakes.initial_velocity_min = .5; flakes.initial_velocity_max = 1.0
	flakes.angular_velocity_min = -90; flakes.angular_velocity_max = 90; flakes.scale_amount_min = .6; flakes.scale_amount_max = 1.3; var qm := QuadMesh.new(); qm.size = Vector2(.13,.09); qm.orientation = PlaneMesh.FACE_Y; var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.vertex_color_use_as_albedo = true; fm.cull_mode = BaseMaterial3D.CULL_DISABLED; qm.material = fm; flakes.mesh = qm; flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.add_child(flakes)
	_reset_finds(); _apply(0,true)
func _rip() -> StandardMaterial3D: var m := v.halomat(Color("d8f4ff")); m.albedo_color.a = .0; return m
func start() -> void: year = 1; found = 0; jumps = 0; logs = 0; seasons = 0; caught = 0; _reset_finds(); _apply(0,true)
func _reset_finds() -> void:
	items = [false,false,false,false,false,false]; caught = 0
	for i in animals.size(): sim.ehp[i] = 1; sim.off[i] = 0; sim.ekick[i] = 9.0
func count() -> int: return items.count(true)+caught
func _apply(s: int, now := false) -> void:
	floor_m.set_shader_parameter("a",texs[season]); season = s; floor_m.set_shader_parameter("b",texs[s]); sim.ice = s == 3; sim.wind = 0.0; snow.visible = s == 3; flakes.color = FLAKE[s]
	for q in item_n: for k in 4: q[1][k].visible = k == s
	if now: floor_m.set_shader_parameter("a",texs[s]); floor_m.set_shader_parameter("k",1.0); crown_m.albedo_color = Color(CROWN[s]); v.painted.albedo_color = Color(TINT[s]); g.env.ambient_light_color = Color(AMB[s])
	else:
		var tw: Tween = v.create_tween(); tw.set_parallel(true); tw.tween_method(func(x): floor_m.set_shader_parameter("k",x),0.0,1.0,1.6); tw.tween_property(crown_m,"albedo_color",Color(CROWN[s]),1.6); tw.tween_property(v.painted,"albedo_color",Color(TINT[s]),1.6); tw.tween_property(g.env,"ambient_light_color",Color(AMB[s]),1.6)
func _next() -> void:
	seasons += 1; var p: int = g._add(12000); g.mult = mini(g.mult+1,6); sim.kick_on = [true,true]; g.sfx.play("season",0,0); g.sfx.buzz(90,.7,true); var s := (season+1)%4
	if s == 0: year += 1; g._add(40000); g._big("Et helt år!"+("\nEkstra kugle" if g._extra() else ""),1.5)
	else: g._big(NAMES[s]+"\n+"+g.fmt(p),1.3)
	_reset_finds(); _apply(s)
func event(e: Array) -> void:
	var pos: Vector2 = e[2]
	match e[0]:
		"bump": v.hit("m%d"%e[1]); g.bumps += 1; g._add(120 if e[1] < 5 else 40); g.sfx.play("bump" if e[1] < 5 else "wood",-4,.1,1.15 if e[1] < 5 else 1.0); g.sfx.buzz(13,.33)
		"el":
			caught += 1; var nm: String = ["Ræven","Haren","Pindsvinet","Egernet"][e[1]]; var p: int = g._add(750); g._info(nm+" fundet  +"+g.fmt(p)); g.sfx.play("chirp",-2,.06); g.sfx.play("wood",-6); g.sfx.buzz(25,.5); v.burst(pos,FLAKE[season],16); _check()
		"sensor":
			if str(e[1]).begins_with("item"):
				var k := int(str(e[1]).right(1)); if items[k]: g._add(20); return
				items[k] = true; found += 1; g._add(300); g.sfx.play("star",-5,.02,1.0+.07*count()); v.burst(pos,FLAKE[season],10); _check()
			else: g._add(500)
		"pit": frog_t = 1.05; g.sfx.play("splash",-3); g.sfx.buzz(30,.4)
		"pit_out":
			jumps += 1; var c: int = g._shot(); var p: int = g._add(1500*c); g.sfx.play("croak",-1,.05); g.sfx.buzz(45,.7,true); v.burst(pos,Color("8fd6f2"),20)
			if jumps % 3 == 0 and not g.multiball: g._start_multi(2,"Frøregn!")
			else: g._info("Frøspring %d/3  +%s" % [(jumps-1)%3+1,g.fmt(p)])
		"tube_in": logv = 1.0; g.sfx.play("wood",-2,.05,.8)
		"tube": logs += 1; logv = 1.0; var c: int = g._shot(); var p: int = g._add(1000*c); g.sfx.play("ramp",-4,.02); g._info(("Gennem træstammen  +" if c<2 else "Combo ×%d  +"%c)+g.fmt(p))
func _check() -> void: if count() >= 10: _next()
func tick(dt: float) -> void:
	if season == 2: gust += dt; sim.wind = 6.0*sin(gust*.9)*maxf(0.0,sin(gust*.31))
func draw(dt: float) -> void:
	var c := v.clock
	for i in caps.size(): var k: float = v.kick.get("m%d"%i,0.0); caps[i][0].position.y = caps[i][1]-.14*sin(k*PI); caps[i][0].scale = Vector3(1+.12*sin(k*PI),1-.2*sin(k*PI),1+.12*sin(k*PI))
	for i in animals.size(): var up := sim.off[i] == 0; animals[i].position.y = lerpf(animals[i].position.y,.02*sin(c*3+i) if up else -1.3,1.0-exp(-dt*(9 if up else 13))); animals[i].visible = animals[i].position.y > -1.2; animals[i].rotation.y = .12*sin(c*1.3+i*2)
	for i in item_n.size(): var q: Array = item_n[i]; q[2] = lerpf(q[2],0.0 if items[i] else 1.0,1.0-exp(-dt*10)); q[0].visible = q[2] > .04; q[0].scale = Vector3.ONE*maxf(q[2],.04)*(1.15+.08*sin(c*3+i)); q[0].rotation.y = .3*sin(c+i)
	for i in ripples.size():
		var u := fmod(c*.13+float(i)/ripples.size(),1.0); var k: float = u*(sim.flow_p.size()-1); var a := int(k); var p: Vector2 = sim.flow_p[a].lerp(sim.flow_p[mini(a+1,sim.flow_p.size()-1)],k-a); var s := .32*sin(i*5.1)
		ripples[i].position = Vector3(p.x-sim.flow_d[a].y*s,.03,p.y+sim.flow_d[a].x*s); ripples[i].material_override.albedo_color.a = 0.0 if season == 3 else .34*sin(u*PI)
	if frog_t > 0: frog_t -= dt
	var j := clampf(1.0-frog_t/.35,0,1) if frog_t > 0 and frog_t < .35 else 0.0; frog.position.y = .07+.9*sin(j*PI)+.012*sin(c*4); frog.scale = Vector3.ONE*(1.25 if frog_t > .35 else 1.0); frog.rotation.x = -.6*(1.0-j); frog.visible = season != 3; pad.visible = season != 3; pad.rotation.y += dt*.25
	logv = maxf(0,logv-dt*2); log_n.position.x = .03*sin(c*60)*logv
	flakes.speed_scale = 1.0+absf(sim.wind)*.25
func lights() -> void:
	common_lights(); var c := v.clock
	for k in 3: v.lamp("log%d"%k,.2+.8*maxf(0,sin(c*6-k*1.1)) if true else 0.0)
	for k in 4: v.lamp("sea%d"%k,1.0 if k <= season else 0.0,1.0 if k == season else 0.0)
func text() -> String: return "%s: %s og dyr  %d/10" % [NAMES[season],FIND[season],count()]
func help() -> Array: return [["Årstiderne","Find de seks ting på jorden og de fire dyr, så skifter årstiden. Et helt år giver en ekstra kugle."],["Floden","Strømmen fører kuglen ned mod søen. Om vinteren fryser den til."],["Frøen","Ligger kuglen i søen, spytter frøen den op igen. Tre frøspring giver multikugle."],["Træstammen","Skyd op i den hule stamme til højre."],["Vind","Om efteråret kan et vindstød skubbe til kuglen."]]
func stats() -> String: return "Årstider %d     Fund %d\nFrøspring %d     Stammer %d" % [seasons,found,jumps,logs]
func bonus() -> int: return found*100+jumps*150+logs*150
