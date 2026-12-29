class_name TableView
extends Node3D
## Everything you see on the table. No rules in here.
var A := "res://assets/space/"; const COM := "res://assets/common/"
var T: Dictionary; var toy: Node3D; var toy_glow: StandardMaterial3D; var flag: Node3D; var toy_s := 1.0; var toy_spin := 0.0
var L: Dictionary; var lamps := {}; var flips: Array[Node3D] = []; var caps: Array = []; var rings: Array = []; var lenses: Array = []
var slings: Array = []; var tgts: Array = []; var plunger: Node3D; var spring: Node3D
var balls: Array = []; var halo: Texture2D; var kick := {}; var clock := 0.0; var bursts: Array = []; var bi := 0; var hot_bumpers := false; var hot_holes := false
var drops: Array = []; var swirls: Array = []; var plates: Array = []; var cpost: Node3D
var painted: StandardMaterial3D; var floor_node: MeshInstance3D
func mi(n: String, mat: Material, p := Vector3.ZERO, par: Node = self, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = load((COM if n.begins_with("i_") else A)+n+".obj"); m.material_override = mat; m.position = p
	if not shadow: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	par.add_child(m); return m
func glowmat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c.lerp(Color(T.lamp_off).lightened(.08),.62); m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.0; m.roughness = .35; return m
func halomat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = halo; m.albedo_color = Color(c,0); m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; return m
func quad(sz: float, mat: Material, p: Vector3, par: Node = self) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(sz,sz); q.orientation = PlaneMesh.FACE_Y; m.mesh = q
	m.material_override = mat; m.position = p; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; par.add_child(m); return m
func build(lay: Dictionary, theme: Dictionary) -> void:
	L = lay; T = theme; A = "res://assets/%s/" % T.id; halo = load(COM+"halo.png")
	painted = StandardMaterial3D.new(); painted.vertex_color_use_as_albedo = true; painted.vertex_color_is_srgb = true; painted.roughness = .5; painted.metallic_specular = .45
	var two: StandardMaterial3D = painted.duplicate(); two.cull_mode = BaseMaterial3D.CULL_DISABLED
	var metal: StandardMaterial3D = painted.duplicate(); metal.metallic = .75; metal.roughness = .28
	var floor_m := StandardMaterial3D.new(); floor_m.albedo_texture = load(A+"playfield.png"); floor_m.roughness = .42; floor_m.metallic_specular = .3; floor_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(10,21); fl.mesh = pm; fl.material_override = floor_m; fl.position = Vector3(0,0,10.5); add_child(fl)
	floor_node = fl; mi("table",painted); mi("gate",metal); _elements(two)
	_shared(metal)
## The parts that only the three space tables have.
func _elements(two: StandardMaterial3D) -> void:
	mi("ramp",two)
	for i in 2:
		var n := "slingL" if i==0 else "slingR"; var g := glowmat(Color(T.sling)); mi(n,painted); mi(n+"_glow",g,Vector3.ZERO,self,false); slings.append(g)
	for i in L.targets.size():
		var c := Color("ffc94d") if i<3 else (Color("ff6b5e") if i==3 else Color("b48cff")); var g := glowmat(c); var hold := Node3D.new(); add_child(hold)
		mi("target%d"%i,painted,Vector3.ZERO,hold); mi("target%d_glow"%i,g,Vector3.ZERO,hold,false); tgts.append([hold,g,Vector2(L.targets[i][2],L.targets[i][3])])
	for i in L.bumpers.size():
		var b: Array = L.bumpers[i]; var n := "bump" if i<3 else "mini"; var p := Vector3(b[0],0,b[1]); var h := .56 if i<3 else .4
		var c := Color(T.hues[i]); mi(n+"_base",painted,p); var rm := glowmat(c); mi(n+"_ring",rm,p+Vector3(0,h-.08,0)); rings.append(rm)
		var cap := Node3D.new(); cap.position = p+Vector3(0,h,0); add_child(cap); mi(n+"_cap",painted,Vector3.ZERO,cap); var lm := glowmat(Color(T.lens[0]) if i<3 else Color(T.lens[1])); mi(n+"_lens",lm,Vector3.ZERO,cap,false)
		caps.append([cap,h]); lenses.append(lm)
		var hm := halomat(c); quad(float(b[2])*5.2,hm,p+Vector3(0,.05,0)); rm.set_meta("halo",hm)
	for i in 3: drops.append(mi("drop%d"%i,painted))
	for h in L.holes:
		mi("hole",painted,Vector3(h[0],.004,h[1]),self,false); var sm0 := StandardMaterial3D.new(); sm0.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm0.albedo_texture = load(COM+"swirl.png"); sm0.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var hh := halomat(Color(T.swirl)); quad(2.4,hh,Vector3(h[0],.07,h[1])); swirls.append([quad(.74,sm0,Vector3(h[0],.03,h[1])),hh])
	for s in L.spinners: plates.append(mi("spinner",painted,Vector3(s[0],.34,s[1])))
	cpost = mi("cpost",painted,Vector3(L.cpost[0],-.6,L.cpost[1])); mi("cpost_rim",painted,Vector3(L.cpost[0],0,L.cpost[1]),self,false)
	if T.id != "space": mi("props",painted)
	if L.toy.has("kind"):
		toy = Node3D.new(); add_child(toy); mi("toy",painted,Vector3.ZERO,toy); toy_glow = glowmat(Color("ff9a3c") if L.toy.kind=="lander" else Color("c4f04a")); mi("toy_glow",toy_glow,Vector3.ZERO,toy,false)
		if L.toy.kind == "lander": flag = mi("flag",painted,Vector3(L.cx+.72,0,12.75)); flag.scale = Vector3.ONE*.01; flag.visible = false
func _shared(metal: StandardMaterial3D) -> void:
	for i in 2:
		var f := mi("flipper",painted); f.position = Vector3(L.piv[0] if i==0 else 2*L.cx-L.piv[0],.02,L.piv[1]); flips.append(f)
	for q in L.get("flips",[]):
		var f := mi("flipper",painted); f.position = Vector3(q[0],.02,q[1]); var k: float = q[3]/L.flen; f.scale = Vector3(k,1,k); flips.append(f)
	plunger = mi("plunger",painted,Vector3(4.39,.3,17.95)); spring = mi("spring",metal,Vector3(4.39,.3,18.15))
	var ink: StandardMaterial3D = painted.duplicate()
	for l in L.lights:
		var c := Color(l.col); var m := glowmat(c); var nd := Node3D.new(); nd.position = Vector3(l.x,.004,l.y); nd.rotation.y = -deg_to_rad(l.rot); add_child(nd)
		var a := mi("i_"+l.shape,m,Vector3.ZERO,nd,false); a.scale = Vector3(l.size,1,l.size)
		var r := mi("i_"+l.shape+"_rim",ink,Vector3.ZERO,nd,false); r.scale = a.scale
		var hm := halomat(c); quad(l.size*6.0,hm,Vector3(0,.045,0),nd)
		lamps[l.id] = {m=m,h=hm,lv=0.0,to=0.0,pulse=0.0,flash=0.0,c=c}
	for i in 4:
		var ps := CPUParticles3D.new(); ps.emitting = false; ps.one_shot = true; ps.amount = 26; ps.lifetime = .8; ps.explosiveness = .95
		var sm := SphereMesh.new(); sm.radius=.06; sm.height=.12; sm.radial_segments=8; sm.rings=4
		var pmx := StandardMaterial3D.new(); pmx.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; pmx.vertex_color_use_as_albedo = true; sm.material = pmx; ps.mesh = sm
		ps.direction = Vector3.UP; ps.spread = 75; ps.initial_velocity_min=2.5; ps.initial_velocity_max=6; ps.gravity=Vector3(0,-9,3); ps.scale_amount_min=.5; ps.scale_amount_max=1.2
		ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ps); bursts.append(ps)
func burst(p: Vector2, c: Color, n := 26) -> void:
	var b: CPUParticles3D = bursts[bi]; bi = (bi+1)%bursts.size(); b.position = Vector3(p.x,.6,p.y); b.color = c; b.amount = n; b.restart()
func lamp(id: String, to: float, pulse := 0.0) -> void: lamps[id].to = to; lamps[id].pulse = pulse
func flash(id: String, t := .5) -> void: lamps[id].flash = t
func hit(id: String) -> void: kick[id] = 1.0
func _ball_node() -> Dictionary:
	var n := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = Tuning.R; s.height = Tuning.R*2; s.radial_segments = 40; s.rings = 20; n.mesh = s
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/chrome.gdshader"); m.set_shader_parameter("cap",load(COM+"chrome.png")); n.material_override = m; add_child(n)
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.albedo_texture = halo; bm.albedo_color = Color(0,0,.05,.95); bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var bl := quad(1.05,bm,Vector3.ZERO); var tr := []
	for i in 9: tr.append(quad(.5-.03*i,halomat(Color("bfe6ff")),Vector3.ZERO))
	return {n=n,b=bl,tr=tr,hist=[]}
func sync(sim: Sim, dt: float, effects: bool) -> void:
	clock += dt
	for i in flips.size(): flips[i].rotation.y = -sim.flips[i].a if sim.flips[i].side>0 else sim.flips[i].a - PI
	plunger.position.z = 17.95 + sim.pull*1.05; spring.position.z = plunger.position.z+.2; spring.scale.z = maxf(.2,(19.7-spring.position.z))
	while balls.size() < sim.balls.size(): balls.append(_ball_node())
	for i in balls.size():
		var q: Dictionary = balls[i]; var vis := i < sim.balls.size(); q.n.visible = vis; q.b.visible = vis
		if not vis:
			q.hist.clear(); for x in q.tr: x.visible = false
			continue
		var b := sim.balls[i]; var h := sim.ramp_h(b); var y := Tuning.R + h
		var sc := 1.0
		if b.hold > 0.0 and (b.hole < 10 or b.hide): sc = clampf((b.hold-(Tuning.HOLE_TIME-.18))/.18,0.0,1.0); y = Tuning.R*sc - .1*(1.0-sc); q.b.visible = false
		q.n.visible = sc > 0.02; q.n.scale = Vector3.ONE*maxf(sc,.02)
		q.n.position = Vector3(b.p.x,y,b.p.y); q.b.position = Vector3(b.p.x+.03,.022+(h if b.layer==1 and b.s<sim.s_full else 0.0),b.p.y+.05)
		q.hist.push_front(q.n.position); if q.hist.size()>19: q.hist.pop_back()
		var sp := b.v.length()
		for k in q.tr.size():
			var x: MeshInstance3D = q.tr[k]; var idx: int = (k+1)*2; x.visible = effects and sp > 15 and idx < q.hist.size()
			if x.visible: x.position = q.hist[idx]; x.material_override.albedo_color.a = clampf((sp-15)/16,0,1)*.32*(1-k/9.0)
	for k in kick.keys():
		kick[k] = maxf(0.0,kick[k]-dt*6.5)
	_sync_elements(sim,dt)
	for id in lamps:
		var l: Dictionary = lamps[id]; var to: float = l.to
		if l.pulse > 0.0: to *= .5+.5*sin(clock*l.pulse*TAU)
		if l.flash > 0.0: l.flash -= dt; to = 1.25 if fmod(l.flash,.16) > .08 or not effects else .1
		l.lv = lerpf(l.lv,to,1.0-exp(-dt*18)); l.m.albedo_color = l.c.lerp(Color(T.lamp_off),.74).lerp(l.c*.85,minf(l.lv,1)); l.m.emission_energy_multiplier = l.lv*.75; l.h.albedo_color.a = l.lv*.38
func _sync_elements(sim: Sim, dt: float) -> void:
	for i in 3: drops[i].position.y = lerpf(drops[i].position.y,-.62 if sim.drop_down[i] else 0.0,1.0-exp(-dt*22))
	cpost.position.y = lerpf(cpost.position.y,0.0 if sim.post_on else -.62,1.0-exp(-dt*14))
	for i in 2: plates[i].rotation.x = sim.spin_a[i]
	if toy: _sync_toy(sim,dt)
	for i in swirls.size():
		var v: float = kick.get("hole%d"%i,0.0); var open := 1.0 if sim.t >= sim.hole_open_at or v > 0.0 else .45; swirls[i][0].scale = Vector3.ONE*lerpf(swirls[i][0].scale.x,open,1.0-exp(-dt*8)); swirls[i][0].rotation.y += dt*(1.6+v*14.0); swirls[i][1].albedo_color.a = (.34+.22*sin(clock*5) if hot_holes else .12)+v*.6
	for i in caps.size():
		var v: float = kick.get("bump%d"%i,0.0); caps[i][0].position.y = caps[i][1] - .13*sin(v*PI)
		var e := (.65+.45*sin(clock*6+i*2) if hot_bumpers else .22) + v*2.2; rings[i].emission_energy_multiplier = e; lenses[i].emission_energy_multiplier = .45+v*2.0
		var hm: StandardMaterial3D = rings[i].get_meta("halo"); hm.albedo_color.a = .10+v*.55
	for i in 2: slings[i].emission_energy_multiplier = .3 + 2.0*kick.get("sling%d"%i,0.0)
	for i in tgts.size():
		var v: float = kick.get("target%d"%i,0.0); var n: Vector2 = tgts[i][2]; tgts[i][0].position = Vector3(-n.x,0,-n.y)*.1*sin(v*PI)
func _sync_toy(sim: Sim, dt: float) -> void:
	var v: float = kick.get("toy",0.0); toy_s = lerpf(toy_s,1.0 if sim.toy_on else 0.0,1.0-exp(-dt*(9.0 if sim.toy_on else 3.5)))
	toy.visible = toy_s > .03; toy.scale = Vector3.ONE*maxf(toy_s,.03)
	if sim.toy == "ufo":
		toy_spin += dt*(1.2 if sim.toy_on else 16.0)          # a hit saucer spins away
		toy.position = Vector3(sim.toy_p.x,.12+.06*sin(clock*3)+(1.0-toy_s)*1.6,sim.toy_p.y); toy.rotation = Vector3(.12*sin(clock*2.3),toy_spin if not sim.toy_on else .25*sin(clock*1.7),-sim.toy_v.x*.09+v*.5*sin(clock*40))
		toy_glow.emission_energy_multiplier = .5+.45*sin(clock*9)+v*2.0
	else:
		var landed := sim.toy_hits >= sim.toy_goal and sim.toy_p.distance_to(sim.toy_pts[sim.toy_goal]) < .05
		var burn := 1.0 if sim.toy_v.length() > .1 else (0.0 if landed else .35)
		toy.position = Vector3(sim.toy_p.x,(0.0 if landed else .16+.04*sin(clock*3))+v*.12,sim.toy_p.y); toy.rotation = Vector3(v*.22*sin(clock*30),0,.05*sin(clock*2.1)*(0.0 if landed else 1.0))
		toy_glow.emission_energy_multiplier = burn*(1.2+.6*sin(clock*31)); toy_glow.albedo_color = Color("ff9a3c")*burn
		flag.scale = Vector3.ONE*lerpf(flag.scale.x,1.0 if landed else .01,1.0-exp(-dt*6)); flag.visible = flag.scale.x > .04
func target_light(i: int, v: float) -> void: tgts[i][1].emission_energy_multiplier = v
