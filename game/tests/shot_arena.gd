extends SceneTree
## Screenshots of the arena tables ($TABLE). Balls are placed by hand so every element is visible.
var n := 0; var m; var t := OS.get_environment("TABLE")
func _initialize(): m = load("res://main.tscn").instantiate(); m.safe_test = 131.0; root.add_child(m)
func snap(s): root.get_texture().get_image().save_png("/tmp/%s_%s.png" % [t,s])
func _process(_d):
	n += 1
	if n == 2:
		for i in Tables.ALL.size(): if Tables.ALL[i].id == t: m.set_table(i)
		m.sfx.sound = false; m._new_game()
	if n == 4:
		m.sim.balls[0].p = Vector2(-1.2,15.6); m.sim.balls[0].v = Vector2(3,-5); m.sim.flips[0].on = true; m.score = 48250; m.mult = 2; m.l_info.set_meta("t",0.0); m.sim.add_ball(Vector2(-.3,9.4),Vector2(2,-9))
	if n == 24: snap("play")
	if n == 26:
		if t == "neon": for i in [3,9,10,11,12,18,19,20,8]: m.sim.ehp[i] = 1; m.sim.off[i] = 1
		if t == "neon": m.rules.letters = [true,true,false,false]; m.rules.fire_t = 5.0
		if t == "blockforge": m.rules.res = [3,2,1]; m.rules._stage(4); m.rules.lan = [true,false,true]
		if t == "forest": m.rules._apply(3)
		if t == "machine": for i in [1,2,3]: m.sim.off[i] = 1
		if t == "machine": m.rules.hp = 3; m.rules.armour_t = 20
	if n == 100: snap("b")
	if n == 101 and t == "blockforge": m.rules._stage(5); m.rules._wake(); m.sim.balls[0].p = Vector2(1.5,7.2); m.sim.balls[0].v = Vector2(0,-14)
	if n == 160: snap("c"); quit()
	return false
