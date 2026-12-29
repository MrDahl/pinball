extends SceneTree
var m; var ok := 0; var alive := 0; var fr := 0; var top := 99.0; var k := 0
func _initialize(): m = load("res://main.tscn").instantiate(); root.add_child(m)
func start():
	m._new_game(); m.save_armed = false; m.save_t = 0; m.sim.balls[0].p = Vector2(3.45 if k%2==0 else -4.33,14.6+k*.004); m.sim.balls[0].v = Vector2(0,4+k%7); fr = 0; top = 99
func _process(_d):
	if fr == 0 and k == 0: m.sfx.sound = false; start()
	fr += 1
	if m.sim.balls.size()>0 and fr<70: top = minf(top,m.sim.balls[0].p.y)
	if fr > 100:
		ok += int(top<11.5); alive += int(m.balls_left==3); k += 1
		if k >= 100: print("PRINT redning loefter kuglen ",ok,"/100, i spil efter 1,7 s ",alive,"/100"); launches(); quit()
		else: start()
	return false
func launches():
	for pw in [.3,.5,.7,.85,1.0]:
		var r := {}
		for s0 in 40:
			var s := Sim.new(m.L); s.rng.seed = s0; s.add_ball(Vector2(4.39,17.6)); for i in 200: s.step()
			s.launch(clampf(pw+(s0-20)*.001,0,1)); var lane := false; var tp := false; var out := "foerst til flipper"
			for i in 480*12:
				s.step(); var stop := false
				for e in s.events:
					if e[0]=="sensor" and str(e[1]).begins_with("lane"): lane = true
					if e[0]=="bump": tp = true
					if e[0]=="kick": out = "foerst til yderbane"; stop = true
					if e[0]=="flipball" or e[0]=="drain": stop = true
				s.events.clear()
				for f in s.flips: for b in s.balls: if b.on_flip > 0: stop = true
				if stop: break
			for q in ([["topbane"] if lane else [], ["bumper"] if tp else [], [out]]): for z in q: r[z] = r.get(z,0)+1
		print("PRINT kraft ",pw," ",r)
