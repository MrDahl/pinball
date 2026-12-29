extends SceneTree
## Lets the bot play $GAMES whole games on $TABLE and prints how long and how well it did.
## Used to keep all tables equally hard: aim for the same median playing time.
var m; var down := {0:0,1:0}
func _initialize(): m = load("res://main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var id := OS.get_environment("TABLE"); var goal := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 16
	for i in Tables.ALL.size(): if Tables.ALL[i].id == id: m.set_table(i)
	m.set_process(false); m.quiet = true; m.sfx.sound = false; m.sfx.haptic = false; m.tempo = 1; seed(5)
	var secs := []; var scores := []; var balls := []; var stat := {}
	for gm in goal:
		m._new_game(); m.sim.rng.seed = gm; var fr := 0; var pf := 0; var used := 0
		while m.state == 1 and fr < 60*900:
			fr += 1
			var want := [false,false]
			for f in m.sim.flips:
				for b in m.sim.balls:
					if b.layer != 0: continue
					var off: float = (b.p.x-f.piv.x)*f.side
					if off>(.35+.2*(fr/200%3))*f.len and off<1.09*f.len and b.p.y>f.piv.y+off*tan(f.rest)-.75 and b.p.y < f.piv.y+1.2 and b.v.y>-1: want[0 if f.side>0 else 1] = true
			for q in 2:
				if want[q] and down[q] <= -14: down[q] = 9; m.keys[q] = true; m._apply(false)
				down[q] -= 1
				if down[q] == 0: m.keys[q] = false; m._apply(false)
			if m.sim.lane_ball() and m.queue.is_empty():
				pf += 1
				if pf == 30: m.sim.pull = .55+.05*(gm*7%10); m._fire(); pf = 0
			m._process(1.0/60)
		secs.append(fr/60); scores.append(m.score); balls.append(m.ball_no-1)
		if m.rules: stat[m.rules.stats()] = 1
	var a := secs.duplicate(); a.sort(); var s := scores.duplicate(); s.sort(); var tot := 0; for x in secs: tot += x
	var nb := 0; for x in balls: nb += x
	print("PRINT %s: median %d s  middel %d s  pr. kugle %.1f s  score median %d  max %d  %s" % [id,a[goal/2],tot/goal,float(tot)/nb,s[goal/2],s[-1],m.sim.bad]); print("PRINT ",a); if m.rules: print("PRINT ",stat.keys().slice(0,3))
	quit(); return true
