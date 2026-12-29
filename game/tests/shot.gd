extends SceneTree
## Saves screenshots of the table in $TABLE (space, moon, mars) to $OUT or /tmp.
var n := 0; var m; var t := OS.get_environment("TABLE") if OS.has_environment("TABLE") else "space"
func _initialize(): m = load("res://main.tscn").instantiate(); m.safe_test = 131.0; root.add_child(m)
func snap(s): root.get_texture().get_image().save_png("/tmp/%s_%s.png" % [t,s])
func _process(_d):
	n += 1
	if n == 2:
		for i in Tables.ALL.size(): if Tables.ALL[i].id == t: m.set_table(i)
		m.sfx.sound = false; m._menu()
	if n == 14: snap("menu"); m._new_game()
	if n == 18:
		m.sim.balls[0].p = Vector2(-1.2,15.6); m.sim.balls[0].v = Vector2(3,1); m.sim.flips[0].on = true; m.lanes=[true,false,true]; m.mult=3; m.bank=[true,false,false]; m.score=48250; m.ball_no=2; m.balls_left=2
		m.m_done=2; m._set_mission(2); m.m_prog=1; m.stars=[true,true,false,false,true]; m.sim.post_on=true; m.sim.spin_w=[20.0,14.0]; m.l_info.set_meta("t",0.0)
		if t != "space": m.sim.toy_hits = 1
		m.sim.add_ball(Vector2(1.6,14.8),Vector2(-2,-14))
	if n == 24: snap("play")
	if n == 25: m.sim.toy_hits = 5; m.sim.toy_p = m.sim.toy_pts[-1] if m.sim.toy == "lander" else m.sim.toy_p; m.sim.t += .9
	if n == 55: snap("toy"); quit()
	return false
