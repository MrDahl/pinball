class_name ArenaSim
extends Sim
## Physics for the "arena" tables. Adds destructible elements, tubes, pits, currents, belts,
## a spinning disc and moving obstacles. Everything is described in layout.json.
var tubes: Array = []; var pits: Array = []; var movers: Array = []; var belts: Array = []
var disc := Vector3.ZERO; var disc_w := 0.0; var disc_a := 0.0
var flow_p := PackedVector2Array(); var flow_d := PackedVector2Array(); var flow_r := .8; var flow_k := 0.0; var pond := Vector3.ZERO; var pond_k := 0.0
var wind := 0.0; var ice := false; var fire := false; var belt_dir := 1.0; var trap := Rect2(99,99,0,0)      # inside a hollow solid: always travel on through its tube

func _init(L: Dictionary) -> void:
	super(L)
	for q in L.get("tubes",[]):
		var pts := PackedVector2Array(); var s := PackedFloat32Array(); var tot := 0.0
		for i in q.pts.size():
			pts.append(Vector2(q.pts[i][0],q.pts[i][1]))
			if i > 0: tot += pts[i].distance_to(pts[i-1])
			s.append(tot)
		tubes.append({p=pts,s=s,h=PackedFloat32Array(q.h),len=tot,speed=float(q.speed),exit=Vector2(q.exit[0],q.exit[1]),on=true})
	for q in L.get("pits",[]): pits.append({p=Vector2(q.x,q.y),r=float(q.r),vmax=float(q.vmax),time=float(q.time),exit=Vector2(q.exit[0],q.exit[1]),jit=float(q.jit),rest=float(q.rest),hide=bool(q.hide),open_at=0.0,on=true})
	for q in L.get("movers",[]): movers.append({r=float(q.r),a=Vector2(q.a[0],q.a[1]),b=Vector2(q.b[0],q.b[1]),w=float(q.w),ph=float(q.ph),p=Vector2(q.a[0],q.a[1]),v=Vector2.ZERO,on=true,speed=1.0})
	for q in L.get("belts",[]): belts.append(Rect2(q[0],q[1],q[2],q[3]))
	if L.has("trap"): trap = Rect2(L.trap[0],L.trap[1],L.trap[2],L.trap[3])
	if L.has("disc"): disc = Vector3(L.disc[0],L.disc[1],L.disc[2]); disc_w = L.disc[3]
	if L.has("flow"):
		for q in L.flow.pts: flow_p.append(Vector2(q[0],q[1]))
		for i in flow_p.size(): flow_d.append((flow_p[mini(i+1,flow_p.size()-1)]-flow_p[maxi(i-1,0)]).normalized())
		flow_r = L.flow.r; flow_k = L.flow.k; pond = Vector3(L.flow.pond[0],L.flow.pond[1],L.flow.pond[2]); pond_k = 1.0

func _world(dt: float) -> void:
	disc_a = fposmod(disc_a + disc_w*dt, TAU)
	for m in movers:
		if not m.on: m.v = Vector2.ZERO; continue
		var o: Vector2 = m.p; m.ph += m.w*m.speed*dt; m.p = m.a.lerp(m.b,.5-.5*cos(m.ph)); m.v = (m.p-o)/dt

func _forces(b: Ball, dt: float) -> bool:
	if wind != 0.0: b.v.x += wind*dt
	if ice: b.v *= 1.0 + Tuning.DRAG*.7*dt
	if disc.z > 0.0:
		var d := b.p - Vector2(disc.x,disc.y)
		if d.length_squared() < disc.z*disc.z: b.v += (Vector2(-d.y,d.x)*disc_w - b.v)*minf(1.0,1.5*dt)
	for r in belts:
		if r.has_point(b.p):
			var goal := -13.0 if belt_dir > 0 else 12.0
			if belt_dir > 0 and b.p.y < r.position.y+1.1: goal = -19.0; b.v.x += (9.0 if b.p.x < -.4 else -9.0)*dt      # thrown off at the top
			if (goal-b.v.y)*goal > 0.0: b.v.y += (goal-b.v.y)*minf(1.0,6.0*dt)
	if flow_k > 0.0 and not ice:
		var best := flow_r*flow_r; var bi := -1
		for i in flow_p.size():
			var q := b.p.distance_squared_to(flow_p[i])
			if q < best: best = q; bi = i
		if bi >= 0: b.v += (flow_d[bi]*7.5 - b.v)*minf(1.0,flow_k*dt)
	if pond_k > 0.0 and not ice and t >= pits[0].open_at:      # the pond is calm while the frog rests
		var d := b.p - Vector2(pond.x,pond.y); var l := d.length()
		if l < pond.z and l > .01:
			var n := d/l; b.v += (n.orthogonal()*-6.0 - n*22.0 - Vector2(0,Tuning.GRAVITY*.9))*pond_k*dt; b.v *= 1.0-2.4*dt
	for i in tubes.size():
		var q: Dictionary = tubes[i]
		if q.on and b.p.distance_squared_to(q.p[0]) < .2 and b.v.dot((q.p[1]-q.p[0]).normalized()) > 5.0:
			b.layer = 2; b.si = i; b.s = 0.0; b.kicked = 0.0; events.append(["tube_in",i,b.p,0.0]); return true
	if trap.has_point(b.p): b.layer = 2; b.si = 0; b.s = maxf(0.0,tubes[0].p[0].y-b.p.y); events.append(["tube_in",0,b.p,0.0]); return true
	for i in pits.size():
		var q: Dictionary = pits[i]
		if q.on and t >= q.open_at and b.p.distance_squared_to(q.p) < q.r*q.r and b.v.length() < q.vmax:
			b.hold = q.time; b.hole = 10+i; b.hide = q.hide; b.p = q.p; b.v = Vector2.ZERO; q.open_at = t + q.time + q.rest; events.append(["pit",i,b.p,0.0]); return true
	for i in movers.size():
		var m: Dictionary = movers[i]
		if not m.on: continue
		var d: Vector2 = b.p - m.p; var rr: float = m.r + R
		if d.length_squared() < rr*rr and d.length_squared() > 1e-9:
			var n := d.normalized(); b.p = m.p + n*rr; var imp := _hit(b,n,.75,m.v)
			if imp > 1.5 and _ready_hit(b,200+i,.3): events.append(["mover",i,b.p,imp])
	return false

func _travel(b: Ball, dt: float) -> void:
	var q: Dictionary = tubes[b.si]; b.s += q.speed*dt; b.anchor = b.p; b.still = 0.0
	if b.s >= q.len:
		b.layer = 0; b.p = q.p[-1]; b.h = q.h[-1]; b.hv = 0.0; b.v = q.exit*lspd + Vector2(rng.randf_range(-.8,.8),rng.randf_range(-.8,.8)); events.append(["tube",b.si,b.p,0.0]); return
	var i: int = clampi(q.s.bsearch(b.s)-1,0,q.p.size()-2); var u: float = clampf((b.s-q.s[i])/maxf(q.s[i+1]-q.s[i],1e-5),0,1)
	b.p = q.p[i].lerp(q.p[i+1],u); b.h = lerpf(q.h[i],q.h[i+1],u); b.v = (q.p[i+1]-q.p[i]).normalized()*q.speed

func _eject(b: Ball) -> void:
	var q: Dictionary = pits[b.hole-10]; b.hold = 0.0; b.hide = false
	b.v = (q.exit + Vector2(rng.randf_range(-q.jit,q.jit),0))*lspd; events.append(["pit_out",b.hole-10,b.p,0.0])

func ramp_h(b: Ball) -> float: return b.h
