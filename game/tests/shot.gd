extends SceneTree
var n := 0; var m; var out := "/tmp/"
func _initialize(): m = load("res://main.tscn").instantiate(); m.safe_test = 131.0; root.add_child(m)
func snap(s): root.get_texture().get_image().save_png(out+s+".png")
func _process(_d):
	n += 1
	if n == 25: snap("s_menu"); m.seen_help = true; m._new_game()
	if n == 40: m.sim.pull = .5
	if n == 41: m.sim.pull = 0.0
	if n == 45: snap("s_ready"); m.sim.pull = 0.0; m.sim.balls[0].p = Vector2(-1.2,16.0); m.sim.balls[0].v = Vector2(3,1)
	if n == 46: m.m_done=2; m.mission=6; m.stars=[true,true,false,false,true]; m.sim.drop_down=[false,true,false]; m.sim.post_on=true; m.sim.spin_w=[20.0,14.0]; m.orb_side=[true,false]; m.m_prog=1; m.sim.flips[0].on = true; m.lanes=[true,false,true]; m.mult=3; m.bank=[true,false,false]; m.score=48250; m.sim.add_ball(Vector2(-2.0,8.5),Vector2(0,-24)); m.sim.add_ball(Vector2(1.2,9.5),Vector2(-1,-20))
	if n == 50: snap("s_multi")
	if n == 90: m.m_total=3; m._game_over()
	if n == 105: snap("s_over"); m._help(false)
	if n == 112: snap("s_help"); m._settings(m._menu)
	if n == 119: snap("s_set"); quit()
	return false
