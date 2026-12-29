class_name Sim
extends RefCounted
## Deterministic pinball physics, fixed 480 Hz sub-steps, independent of rendering.
class Ball:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var layer := 0
	var s := 0.0
	var si := 0
	var h := 0.0       # visual height above support
	var hv := 0.0
	var inside := {}
	var cool := {}
	var anchor := Vector2.ZERO
	var still := 0.0
	var orbit := ""
	var orbit_t := -9.0
	var on_flip := -9.0
	var full := false
	var kicked := 0.0
	var hold := 0.0      # > 0 while travelling through a wormhole
	var hole := 0
	var hide := false
class Flipper:
	var piv := Vector2.ZERO
	var side := 1.0      # +1 left, -1 right
	var a := 0.0
	var w := 0.0
	var on := false
	var len := 1.7
	var up := 0.0
	var rest := 0.0

const R := Tuning.R
var A := PackedVector2Array(); var D := PackedVector2Array(); var IL := PackedFloat32Array(); var K := PackedInt32Array()
var RA := PackedVector2Array(); var RD := PackedVector2Array(); var RIL := PackedFloat32Array()
var grid: Array[PackedInt32Array] = []
var path := PackedVector2Array(); var ps := PackedFloat32Array(); var ph := PackedFloat32Array()
var bumpers: Array = []; var sensors: Array = []
var flips: Array[Flipper] = []
var balls: Array[Ball] = []
var events: Array = []
var up := 0.0; var rest := 0.0; var flen := 1.7
var pull := 0.0
var kick_on := [true,true]; var kick_to := Vector2(7,-21)      # speed of a rescued ball as it leaves the outlane
var holes: Array = []; var spinners: Array = []; var spin_w := [0.0,0.0]; var spin_a := [0.0,0.0]
var drop_down := [false,false,false]; var post := Vector2.ZERO; var post_r := .13; var post_on := false
var hole_open_at := 0.0; var hole_rest := Tuning.HOLE_REST
# table specifics
var grav := 1.0; var lspd := 1.0; var s_full := 6.6; var eject: Array = []
var toy := ""; var toy_pts: Array = []; var toy_r := .5; var toy_p := Vector2.ZERO; var toy_v := Vector2.ZERO; var toy_on := false; var toy_hits := 0; var toy_goal := 1
# elements that can be switched off or destroyed (segment kind 100 + id)
var off := PackedByteArray(); var ehp := PackedInt32Array(); var ekick := PackedFloat32Array(); var pass_through := false; var bad := {escape=0,nudge=0}
var lmin := Tuning.LAUNCH_MIN; var lmax := Tuning.LAUNCH_MAX
var t := 0.0
var rng := RandomNumberGenerator.new()

func _init(L: Dictionary) -> void:
	rng.randomize()
	for i in 11*24: grid.append(PackedInt32Array())
	for q in L.segs + L.gate:
		var a := Vector2(q[0],q[1]); var b := Vector2(q[2],q[3])
		if a.distance_squared_to(b) < 1e-8: continue
		var i := A.size()
		A.append(a); D.append(b-a); IL.append(1.0/(b-a).length_squared()); K.append(int(q[4]))
		var m := R + 0.12
		for gx in range(floori(minf(a.x,b.x)-m+5), floori(maxf(a.x,b.x)+m+5)+1):
			for gy in range(floori(minf(a.y,b.y)-m+1), floori(maxf(a.y,b.y)+m+1)+1):
				if gx>=0 and gx<11 and gy>=0 and gy<24: grid[gy*11+gx].append(i)
	for q in L.rsegs:
		var a := Vector2(q[0],q[1]); var b := Vector2(q[2],q[3])
		RA.append(a); RD.append(b-a); RIL.append(1.0/maxf((b-a).length_squared(),1e-9))
	for q in L.path: path.append(Vector2(q[0],q[1]))
	ps = PackedFloat32Array(L.s); ph = PackedFloat32Array(L.h)
	for b in L.bumpers: bumpers.append([Vector2(b[0],b[1]), float(b[2]), float(b[3]) if b.size()>3 else (Tuning.BUMP_V if bumpers.size()<3 else Tuning.MINI_V)])
	for s in L.sensors: sensors.append([s[0], Vector2(s[1],s[2]), float(s[3])])
	for h in L.holes: holes.append(Vector2(h[0],h[1]))
	for s in L.spinners: spinners.append(Vector2(s[0],s[1]))
	grav = L.grav; lspd = sqrt(grav); s_full = L.sfull; eject = L.eject
	if L.toy.has("kind"):
		toy = L.toy.kind; toy_r = L.toy.r; toy_on = true
		for q in L.toy.pts: toy_pts.append(Vector2(q[0],q[1]))
		toy_p = toy_pts[0]; toy_goal = toy_pts.size()-1 if toy == "lander" else 3
	post = Vector2(L.cpost[0],L.cpost[1]); post_r = L.cpost[2]
	rest = deg_to_rad(L.rest); up = deg_to_rad(L.up); flen = L.flen
	for sd in [1.0,-1.0]:
		var f := Flipper.new(); f.side = sd; f.a = rest; f.len = flen; f.up = up; f.rest = rest
		f.piv = Vector2(L.piv[0] if sd>0 else 2*L.cx-L.piv[0], L.piv[1]); flips.append(f)
	for q in L.get("flips",[]):          # extra flippers: x, y, side, length, rest, up
		var f := Flipper.new(); f.piv = Vector2(q[0],q[1]); f.side = q[2]; f.len = q[3]; f.rest = deg_to_rad(q[4]); f.up = deg_to_rad(q[5]); f.a = f.rest; flips.append(f)
	var ne := int(L.get("elements",0)); off.resize(ne); ehp.resize(ne); ekick.resize(ne); ehp.fill(-1)
	if L.has("kick_to"): kick_to = Vector2(L.kick_to[0],L.kick_to[1])
	if L.has("launch"): lmin = L.launch[0]; lmax = L.launch[1]

func add_ball(p: Vector2, v := Vector2.ZERO) -> Ball:
	var b := Ball.new(); b.p = p; b.v = v; b.anchor = p; balls.append(b); return b

func in_lane(b: Ball) -> bool: return b.layer==0 and b.p.x>4.03 and b.p.y>15.5
func lane_ball() -> Ball:
	for b in balls: if in_lane(b) and b.v.length()<3.0: return b
	return null
func launch(power: float) -> bool:
	var ok := false
	for b in balls:
		if in_lane(b): b.v = Vector2(0,-lerpf(lmin,lmax,power)*lspd); ok = true
	pull = 0.0
	return ok

func step(dt := Tuning.DT) -> void:
	t += dt
	for f in flips:
		var a0 := f.a
		if f.on:
			f.w = maxf(f.w - Tuning.FLIP_ACC*dt, -Tuning.FLIP_W); f.a = maxf(f.a + f.w*dt, f.up)
			if f.a <= f.up: f.w = 0.0
		else:
			f.w = minf(f.w + Tuning.FLIP_ACC*.5*dt, Tuning.FLIP_RET); f.a = minf(f.a + f.w*dt, f.rest)
			if f.a >= f.rest: f.w = 0.0
		if a0 == f.a: f.w = 0.0
	for i in 2:
		if spin_w[i] == 0.0: continue
		var n0 := floori(spin_a[i]/PI); spin_a[i] += spin_w[i]*dt; spin_w[i] *= 1.0-1.15*dt
		if floori(spin_a[i]/PI) != n0: events.append(["spin",i,spinners[i],absf(spin_w[i])])
		if absf(spin_w[i]) < 1.2: spin_w[i] = 0.0; spin_a[i] = roundf(spin_a[i]/PI)*PI
	if toy != "":
		var tp := toy_p
		if toy == "ufo": toy_p = toy_pts[0].lerp(toy_pts[1], .5-.5*cos(t*.85))
		else: toy_p = toy_p.move_toward(toy_pts[mini(toy_hits,toy_goal)], 2.2*dt)
		toy_v = (toy_p-tp)/dt
	_world(dt)
	var gone: Array = []
	for b in balls:
		if b.hold > 0.0:
			b.hold -= dt; b.anchor = b.p; b.still = 0.0
			if b.hold <= 0.0: _eject(b)
			continue
		if b.layer == 0: _table(b, dt)
		elif b.layer == 1: _ramp(b, dt)
		else: _travel(b, dt); continue
		var sp := b.v.length()
		if sp > Tuning.VMAX: b.v *= Tuning.VMAX/sp
		if b.h > 0.0 or b.hv > 0.0:
			b.hv -= 70.0*dt; b.h += b.hv*dt
			if b.h <= 0.0:
				b.h = 0.0
				if b.hv < -4.0: events.append(["wall",0,b.p,absf(b.hv)])
				b.hv = -b.hv*.3 if b.hv < -3.0 else 0.0
		if b.p.y > 20.75 and b.p.x < 3.9: gone.append(b)
		elif b.p.y > 23 or b.p.y < -1 or absf(b.p.x) > 5.2 or is_nan(b.p.x):
			bad.escape += 1; events.append(["escape",0,b.p,0.0]); b.p = Vector2(-0.4,9.8); b.v = Vector2(1,-2); b.layer = 0
		_stuck(b, dt)
	for b in gone: balls.erase(b); events.append(["drain",0,b.p,0.0])
	for i in balls.size():
		for j in range(i+1, balls.size()):
			var a := balls[i]; var c := balls[j]
			if a.layer != c.layer or a.hold > 0.0 or c.hold > 0.0: continue
			var d := c.p - a.p; var l := d.length()
			if l < 2*R and l > 1e-5:
				d /= l; var o := (2*R-l)*.5; a.p -= d*o; c.p += d*o
				var rv := (c.v-a.v).dot(d)
				if rv < 0.0:
					var im := d*rv*.95; a.v += im; c.v -= im
					if rv < -3.0: events.append(["wall",0,a.p,-rv])

## Hooks for ArenaSim
func _world(_dt: float) -> void: pass
func _forces(_b: Ball, _dt: float) -> bool: return false
func _travel(_b: Ball, _dt: float) -> void: pass

## The ball leaves through the other wormhole: up into the bumpers on the left, towards the left flipper on the right.
func _eject(b: Ball) -> void:
	b.hold = 0.0; b.hole = 1 - b.hole; b.p = holes[b.hole]; b.orbit = ""
	b.v = Vector2(eject[b.hole][0]+rng.randf_range(-.6,.6), eject[b.hole][1])*lspd
	events.append(["eject",b.hole,b.p,0.0])

func _stuck(b: Ball, dt: float) -> void:
	if b.p.distance_squared_to(b.anchor) > .09 or in_lane(b) or t-b.on_flip < .1 and flips.any(func(f): return f.on):
		b.anchor = b.p; b.still = 0.0; return
	b.still += dt
	if b.still > 2.0:
		b.still = 0.0; b.v += Vector2(rng.randf_range(-7,7), rng.randf_range(-10,-5)); bad.nudge += 1; bad[str(b.p.round())] = bad.get(str(b.p.round()),0)+1; events.append(["nudge",0,b.p,0.0])

func _hit(b: Ball, n: Vector2, e: float, sv := Vector2.ZERO) -> float:
	var rv := b.v - sv; var vn := rv.dot(n)
	if vn >= 0.0: return 0.0
	if vn > -Tuning.REST_MIN_V: e = 0.0
	b.v -= n*vn*(1.0+e)
	if vn < -Tuning.REST_MIN_V:
		var tg := n.orthogonal(); b.v -= tg*(rv.dot(tg)*Tuning.FRICTION*3.0)
	return -vn

func _ready_hit(b: Ball, id: int, d := .12) -> bool:
	if t - b.cool.get(id,-9.0) < d: return false
	b.cool[id] = t; return true

func _table(b: Ball, dt: float) -> void:
	b.v.y += Tuning.GRAVITY*grav*dt
	b.v *= 1.0 - Tuning.DRAG*dt
	if _forces(b,dt): return
	var y0 := b.p.y
	b.p += b.v*dt
	# a rescued ball is steered towards the middle as it leaves the outlane
	if b.kicked != 0.0 and b.p.y < 13.62:
		b.v = Vector2(b.kicked*kick_to.x,kick_to.y*lspd); b.kicked = 0.0
	# ramp mouth
	if y0 >= path[0].y and b.p.y < path[0].y and absf(b.p.x-path[0].x) < .63 and b.v.y < 0.0:
		b.layer = 1; b.s = 0.0; b.si = 0; b.full = false; events.append(["ramp_in",0,b.p,b.v.length()]); return
	# plunger
	if b.p.x > 4.03 and b.p.y > 14.0:
		var fl := 17.95 + pull*1.05 - R
		if b.p.y > fl:
			b.p.y = fl
			if b.v.y > 0.0: b.v.y = -b.v.y*.25 if b.v.y > 2.0 else 0.0
	var gx := floori(b.p.x+5); var gy := floori(b.p.y+1)
	if gx>=0 and gx<11 and gy>=0 and gy<24:
		for i in grid[gy*11+gx]:
			var u := clampf((b.p-A[i]).dot(D[i])*IL[i],0.0,1.0)
			var d := b.p - (A[i]+D[i]*u); var l2 := d.length_squared()
			if l2 >= R*R or l2 < 1e-12: continue
			var l := sqrt(l2); var n := d/l; var k := K[i]
			if k >= 100:
				if off[k-100]: continue
				if pass_through and ehp[k-100] > 0:
					ehp[k-100] = 0; off[k-100] = 1; events.append(["el",k-100,b.p,9.0]); continue
			elif k >= 20 and drop_down[k-20]: continue
			if k == 3:  # one-way gate : blocks only from the playfield side
				var gn := Vector2(D[i].y,-D[i].x)
				if gn.x > 0.0: gn = -gn
				if d.dot(gn) <= 0.0 or b.v.dot(gn) >= 0.0: continue
			b.p += n*(R-l)
			var imp := _hit(b, n, Tuning.REST_WALL)
			if imp > .8 and (k==1 or k==2) and _ready_hit(b,k):
				b.v += n*maxf(0.0, Tuning.SLING_V - b.v.dot(n)); events.append(["sling",k-1,b.p,imp])
			elif k >= 100:
				if imp > .5:
					if ekick[k-100] > 0.0: b.v += n*maxf(0.0, ekick[k-100]-b.v.dot(n))
					if _ready_hit(b,k,.12):
						if ehp[k-100] > 0:
							ehp[k-100] -= 1
							if ehp[k-100] == 0: off[k-100] = 1
						events.append(["el",k-100,b.p,imp])
			elif k >= 20 and imp > 1.0: drop_down[k-20] = true; events.append(["drop",k-20,b.p,imp])
			elif k >= 10 and k < 20 and imp > 1.2 and _ready_hit(b,k,.25): events.append(["target",k-10,b.p,imp])
			elif imp > 2.5: events.append(["wall",0,b.p,imp])
	for i in bumpers.size():
		var d: Vector2 = b.p - bumpers[i][0]; var rr: float = bumpers[i][1]+R
		if d.length_squared() < rr*rr:
			var n := d.normalized(); b.p = bumpers[i][0] + n*rr
			var imp := _hit(b,n,.5)
			if imp > .3:
				var kv: float = bumpers[i][2]
				b.v += n.rotated(rng.randf_range(-.05,.05))*maxf(0.0, kv - b.v.dot(n))
				if _ready_hit(b,100+i,.08): events.append(["bump",i,b.p,imp])
	if toy_on:
		var td := b.p - toy_p; var tr := toy_r + R
		if td.length_squared() < tr*tr and td.length_squared() > 1e-9:
			var tn := td.normalized(); b.p = toy_p + tn*tr
			var ti := _hit(b, tn, .6, toy_v)
			if ti > 1.5 and _ready_hit(b,90,.4):
				if toy_hits < toy_goal: toy_hits += 1; events.append(["toy",toy_hits,b.p,ti])
				else: events.append(["wall",0,b.p,ti])
	if post_on:
		var pd := b.p - post
		if pd.length_squared() < (post_r+R)*(post_r+R) and pd.length_squared() > 1e-9:
			var pn := pd.normalized(); b.p = post + pn*(post_r+R)
			if _hit(b,pn,.75) > 2.0: events.append(["post",0,b.p,0.0])
	for i in holes.size():
		if b.p.distance_squared_to(holes[i]) < .085 and b.v.length() < 27.0 and t >= hole_open_at:
			b.hold = Tuning.HOLE_TIME; b.hole = i; hole_open_at = t + hole_rest; b.p = holes[i]; b.v = Vector2.ZERO; events.append(["hole",i,b.p,0.0]); return
	for i in spinners.size():
		var sy: float = spinners[i].y
		if (y0-sy)*(b.p.y-sy) < 0.0 and absf(b.p.x-spinners[i].x) < .5:
			spin_w[i] = clampf(-b.v.y*1.7,-46.0,46.0); b.v *= .97
	for f in flips: _flip(b,f)
	for s in sensors:
		var ins: bool = b.p.distance_squared_to(s[1]) < s[2]*s[2]
		if ins and not b.inside.has(s[0]):
			b.inside[s[0]] = true
			if s[0] == "orbL" or s[0] == "orbR":
				if b.orbit != "" and b.orbit != s[0] and t - b.orbit_t < 3.0 and b.v.y > 0.0:
					events.append(["orbit", 0 if s[0]=="orbR" else 1, b.p, 0.0]); b.orbit = ""
				elif b.v.y < 0.0: b.orbit = s[0]; b.orbit_t = t
				else: b.orbit = ""
			elif s[0] == "outL" or s[0] == "outR":
				var side := 0 if s[0]=="outL" else 1
				if b.v.y > 0.0:
					if kick_on[side]: kick_on[side] = false; b.v = Vector2(0,-Tuning.KICK_V*lspd); b.kicked = 1.0 if side==0 else -1.0; events.append(["kick",side,b.p,0.0])
					else: events.append(["sensor",s[0],b.p,0.0])
			else: events.append(["sensor",s[0],b.p,0.0])
		elif not ins and b.inside.has(s[0]): b.inside.erase(s[0])

func flip_dir(f: Flipper) -> Vector2: return Vector2(cos(f.a)*f.side, sin(f.a))

func _flip(b: Ball, f: Flipper) -> void:
	var r := b.p - f.piv
	if r.length_squared() > 6.0: return
	var dir := flip_dir(f)
	var u := clampf(r.dot(dir)/f.len, 0.0, 1.0)
	var rad := lerpf(.235,.145,u) + R
	var d := r - dir*(u*f.len); var l := d.length()
	if l >= rad or l < 1e-5: return
	var n := d/l; b.p += n*(rad-l); b.on_flip = t
	var q := r - n*R; var w := f.w*f.side
	var imp := _hit(b, n, Tuning.REST_FLIP, Vector2(-q.y*w, q.x*w))
	if imp > 3.0: events.append(["flipball",0,b.p,imp])

func _ramp(b: Ball, dt: float) -> void:
	var i := b.si
	while i < path.size()-1 and b.p.distance_squared_to(path[i+1]) < b.p.distance_squared_to(path[i]): i += 1
	while i > 0 and b.p.distance_squared_to(path[i-1]) < b.p.distance_squared_to(path[i]): i -= 1
	b.si = i
	var j := clampi(i,1,path.size()-2)
	var tg := (path[j+1]-path[j-1]).normalized()
	b.s = ps[i] + (b.p-path[i]).dot(tg)
	var sl := (ph[j+1]-ph[j-1])/(ps[j+1]-ps[j-1])
	b.v += (Vector2(0,Tuning.GRAVITY) - tg*(Tuning.GZ*sl))*(grav*dt)
	b.v *= 1.0 - Tuning.DRAG*dt
	b.p += b.v*dt
	if not b.full and b.s > s_full: b.full = true; events.append(["ramp",0,b.p,0.0])
	if b.s < -.01 or (i==0 and b.p.y > path[0].y+.02):
		b.layer = 0; b.p.y = maxf(b.p.y, path[0].y+.03); return
	if b.s >= ps[ps.size()-1]-.02:
		b.layer = 0; b.h = ph[ph.size()-1]; b.hv = 0.0; b.v *= .75; return
	var n0 := path.size()-1
	for side in 2:
		for k in range(maxi(0,i-4), mini(n0,i+5)):
			var q := side*n0 + k
			var u := clampf((b.p-RA[q]).dot(RD[q])*RIL[q],0.0,1.0)
			var d := b.p - (RA[q]+RD[q]*u); var l2 := d.length_squared()
			if l2 < R*R and l2 > 1e-12:
				var l := sqrt(l2); b.p += d/l*(R-l); _hit(b,d/l,.2)

func ramp_h(b: Ball) -> float:
	if b.layer == 0: return b.h
	var i := clampi(b.si,0,ps.size()-2)
	return lerpf(ph[i],ph[i+1],clampf((b.s-ps[i])/(ps[i+1]-ps[i]),0,1))
