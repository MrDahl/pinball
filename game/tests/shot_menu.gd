extends SceneTree
## Screenshots of the menu and of the mining and night light on Blockforge.
var n := 0; var m
func _initialize(): m = load("res://main.tscn").instantiate(); m.safe_test = 131.0; root.add_child(m)
func snap(s): root.get_texture().get_image().save_png("/tmp/menu_%s.png" % s)
func _process(_d):
	n += 1; RenderingServer.render_loop_enabled = n % 40 > 33       # skip frames nobody looks at; needs --fixed-fps
	if n == 39: snap("a"); m.sfx.sound = false; m.seen_help = true; m._new_game()
	if n == 41: m.rules._stage(1); m.rules.bumps = 9; m.rules.res = [2,1,1]; m.sim.balls[0].p = Vector2(1.5,9.0); m.sim.balls[0].v = Vector2(0,-15)
	if n == 79: snap("mine"); m.rules._stage(4); m.rules.lan = [true,true,false]
	if n == 215: m.sim.balls[0].layer = 0; m.sim.balls[0].p = Vector2(-1.8,13); m.sim.balls[0].v = Vector2(1,-9)
	if n == 239: snap("night"); quit()
	return false
