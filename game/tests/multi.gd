extends SceneTree
var m; var f := 0; var mx := 0; var esc := 0
func _initialize(): m = load("res://main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	f += 1
	if f == 3: m.sfx.sound = false; m._new_game(); m.sim.balls[0].p = Vector2(-.44,20.0); m.save_armed = false; m.save_t = 5.0
	if f == 30: print("PRINT kugleredning: tilbage=",m.balls_left," koe/kugler=",m.queue.size()+m.sim.balls.size())
	if f == 100: m._start_multi()
	if f > 100:
		mx = maxi(mx,m.sim.balls.size()); for q in 2: m.sim.flips[q].on = f%40<8
		if f > 110 and not m.multiball: print("PRINT multikugle sluttede efter s ",(f-100)/60.0," max kugler ",mx," kugler nu ",m.sim.balls.size()," tilbage ",m.balls_left," score ",m.score," jackpots ",m.jackpots); quit()
	if f > 20000: print("PRINT timeout"); quit()
	return false
