extends ArenaRules
## Neonbyen: break down the wall. Every wall has its own pattern, special bricks give powers.
const WALLS := [["1111111","1.1P1.1","1111111","......."],["...1...","..1P1..",".11111.","1111111"],["1.1.1.1","2P2.2P2","1.1.1.1","2222222"],["2111112","1P...P1","1.222.1","1111111"],["2222222","1P1P1P1","2222222","1.1.1.1"]]
const ROWC := ["ff3fc8","ff8a3c","ffe14d","3dff9e"]
const POW := [["fire","Ildkugle"],["double","Dobbelt point"],["save","Kugleredning"],["multi","Multikugle"]]
var bricks: Array = []; var wall := 1; var left := 0; var total := 1; var streak := 0; var saved := false; var broken := 0; var next_t := 0.0; var special := {}; var letters := [false,false,false,false]
var fire_t := 0.0; var double_t := 0.0; var pow_i := 0; var runs := 0; var disc: Node3D; var tube_m: Array = []; var tube_v := [0.0,0.0]; var let_m: Array = []; var glowm: Array = []; var disc_m: StandardMaterial3D
func setup() -> void:
	for q in [["glowA","ff3fc8"],["glowB","38e8ff"]]: var m := v.neon(Color(q[1])); glowm.append(m); v.mi(q[0],m,Vector3.ZERO,v,false)
	for i in L.bricks.size():
		var h := Node3D.new(); h.position = Vector3(L.bricks[i][0],0,L.bricks[i][1]); v.add_child(h); var m := v.neon(Color.WHITE); var cm := v.neon(Color.WHITE)
		v.mi("brick",_shade(m),Vector3.ZERO,h); v.mi("brick_core",cm,Vector3.ZERO,h,false); var hm := v.halomat(Color.WHITE); v.quad(1.5,hm,Vector3(0,.04,0),h); bricks.append({n=h,m=m,c=cm,h=hm,s=0.0})
	disc = Node3D.new(); disc.position = Vector3(L.disc[0],0,L.disc[1]); v.add_child(disc); v.mi("disc",v.painted,Vector3.ZERO,disc,false); disc_m = v.neon(Color("ff3fc8")); v.mi("disc_glow",disc_m,Vector3.ZERO,disc,false)
	for i in 2:
		var g := v.glass(Color("38e8ff"),.16); v.mi("tube%d"%i,g,Vector3.ZERO,v,false); var r := v.neon(Color("38e8ff")); v.mi("tube%d_rings"%i,r,Vector3.ZERO,v,false); tube_m.append([g,r])
	for i in 4:
		var m := v.neon(Color("3a2f7a")); v.mi("let_"+["n","e","o","n"][i],m,Vector3(L.letters[i][0],0,L.letters[i][1]),v,false); let_m.append(m)
	_build(1)
func _shade(m: StandardMaterial3D) -> StandardMaterial3D: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL; m.vertex_color_use_as_albedo = true; m.emission_enabled = true; m.roughness = .3; return m
func start() -> void: wall = 1; broken = 0; runs = 0; fire_t = 0; double_t = 0; next_t = 0; letters = [false,false,false,false]; sim.disc_w = L.disc[3]; _build(1)
func ball() -> void: streak = 0; saved = false
func _build(n: int) -> void:
	var p: Array = WALLS[(n-1)%WALLS.size()]; left = 0; special.clear()
	for i in bricks.size():
		var ch: String = p[i/7][i%7]; sim.off[i] = 1 if ch == "." else 0; sim.ehp[i] = 0 if ch == "." else (2 if ch == "2" or n > 5 else 1); sim.ekick[i] = 9.5
		if ch != ".": left += 1
		if ch == "P": special[i] = true
		_paint(i)
	total = maxi(left,1)
func _paint(i: int) -> void:
	var c := Color("ffffff") if special.has(i) else (Color("9fb4ff") if sim.ehp[i] > 1 else Color(ROWC[i/7])); var b: Dictionary = bricks[i]
	b.m.albedo_color = c.darkened(.25); b.m.emission = c; b.m.emission_energy_multiplier = .5; b.c.albedo_color = c.lightened(.55); b.h.albedo_color = Color(c,.3)
func event(e: Array) -> void:
	var pos: Vector2 = e[2]
	match e[0]:
		"el": _brick(e[1],pos)
		"tube_in": g.sfx.play("eject",-4,.03); g.sfx.buzz(25,.5); tube_v[e[1]] = 1.0
		"tube": runs += 1; tube_v[e[1]] = 1.0; var c: int = g._shot(); var p: int = g._add(1000*c); g._info(("Neonrør  +" if c<2 else "Combo ×%d  +"%c)+g.fmt(p)); g.sfx.play("orbit",-4,.03); sim.disc_w = -sim.disc_w
		"sensor":
			if str(e[1]).begins_with("let"):
				var k := int(str(e[1]).right(1)); if letters[k]: g._add(50); return
				letters[k] = true; g._add(500); g.sfx.play("star",-4,.02,[1.0,1.12,1.26,1.5][k])
				if letters.all(func(x): return x):
					letters = [false,false,false,false]; var p: int = g._add(5000)
					if g.multiball: g._info("NEON  +"+g.fmt(p))
					else: g._start_multi(2,"NEON tændt: riv muren ned!")
			else: g._add(500)
func _brick(i: int, pos: Vector2) -> void:
	streak += 1; var pts: int = g._add((60 if sim.off[i] else 30)*mini(streak,6)); g.sfx.play("brick",-4,.0,pow(1.0595,[0,2,4,7,9,12,14,16,19,21,24][mini(streak-1,10)])); g.sfx.buzz(12,.3)
	if not sim.off[i]: _paint(i); bricks[i].s = 1.25; return
	broken += 1; left -= 1; v.burst(pos,Color(ROWC[i/7]),14)
	if streak in [5,10,20]: g._info("%d i træk!  +%s" % [streak,g.fmt(pts)])
	if special.has(i): special.erase(i); _power()
	if left <= 0:
		var b: int = g._add(6000); g._big("Mur %d væltet!\n+%s" % [wall,g.fmt(b)],1.3); g.sfx.play("multi",-1,0); g.sfx.buzz(110,.9,true); g.shake = .25; sim.kick_on[wall%2] = true
		if wall % 5 == 0 and g._extra(): g._info("Ekstra kugle!")
		if wall % 2 == 0: g.mult = mini(g.mult+1,6)
		wall += 1; next_t = 1.6
func _power() -> void:
	var q: Array = POW[pow_i%POW.size()]; pow_i += 1
	if q[0] == "multi" and g.multiball or q[0] == "save" and saved: q = POW[1]
	g.sfx.play("power",-1,.0); g._info(q[1]+"!")
	match q[0]:
		"fire": fire_t = 7.0; sim.pass_through = true
		"double": double_t = 20.0; g.factor = 2
		"save": saved = true; g.save_t = maxf(g.save_t,12.0); g.save_armed = false
		"multi": g._start_multi(1,"Riv muren ned!")
func tick(dt: float) -> void:
	if fire_t > 0:
		fire_t -= dt
		if fire_t <= 0: sim.pass_through = false
	if double_t > 0:
		double_t -= dt
		if double_t <= 0: g.factor = 1
	for b in sim.balls: if t_on_flip(b): streak = 0
	if next_t > 0:
		next_t -= dt
		if next_t <= 0:
			if sim.balls.any(func(b): return b.layer == 0 and b.p.y > 3.1 and b.p.y < 6.3 and b.p.x < 3.0) and next_t > -3.0: next_t = .05
			else: _build(wall); g._info("Mur %d" % wall); g.sfx.play("season",-6,0)
func t_on_flip(b) -> bool: return sim.t - b.on_flip < .03
func draw(dt: float) -> void:
	disc.rotation.y = -sim.disc_a; var c := v.clock
	for i in bricks.size():
		var b: Dictionary = bricks[i]; var on := 0.0 if sim.off[i] else 1.0; b.s = lerpf(b.s,on,1.0-exp(-dt*(14.0 if on < .5 else 7.0))); b.n.visible = b.s > .04; b.n.scale = Vector3.ONE*maxf(b.s,.04)
		if special.has(i): b.m.emission = Color.from_hsv(fmod(c*.5+i*.13,1.0),.7,1.0); b.h.albedo_color = Color(b.m.emission,.45)
	for i in 2:
		tube_v[i] = maxf(0.0,tube_v[i]-dt*.9); tube_m[i][0].albedo_color.a = .14+.3*tube_v[i]; tube_m[i][0].emission_energy_multiplier = .25+1.2*tube_v[i]; tube_m[i][1].albedo_color = Color("38e8ff").lerp(Color.WHITE,tube_v[i]*.8)
	for i in 4: let_m[i].albedo_color = Color("ffe14d") if letters[i] else Color("5a3cc0").lerp(Color("8a5cff"),.5+.5*sin(c*2+i))
	glowm[0].albedo_color = Color("ff5a2c").lerp(Color("ffe14d"),.5+.5*sin(c*14)) if fire_t > 0 else Color("ff3fc8").lerp(Color("ff8ae2"),.25+.25*sin(c*1.7)); disc_m.albedo_color = Color("ff3fc8") if sim.disc_w > 0 else Color("38e8ff")
func lights() -> void:
	common_lights(); var c := v.clock
	for k in 3: var x := maxf(0,sin(c*7+k*1.1)); v.lamp("tl%d"%k,.25+.75*x); v.lamp("tr%d"%k,.25+.75*x)
	for k in 5: v.lamp("pw%d"%k,1.0 if (fire_t > k*1.4 or double_t > k*4.0) else 0.0)
func text() -> String:
	if next_t != 0.0 and left <= 0: return "Ny mur på vej ..."
	return "Mur %d:  %d klodser tilbage" % [wall,left] + ("  ×2" if g.factor > 1 else "")
func help() -> Array: return [["Muren","Riv alle klodser ned. Flere klodser i træk uden at røre flipperne giver flere point."],["Hvide klodser","Giver en kraft: ildkugle, dobbelt point, kugleredning eller multikugle."],["Fire flippere","Siderne styrer både de nederste og de øverste flippere."],["Neonrør","Skyd op i siderne, så sendes kuglen om bag muren."],["NEON","Rul over de fire bogstaver for multikugle."]]
func stats() -> String: return "Mure %d     Klodser %d\nNeonrør %d" % [wall-1,broken,runs]
func bonus() -> int: return broken*50+runs*200
