extends SceneTree
func _init():
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/layout.json" % (OS.get_environment("TABLE") if OS.has_environment("TABLE") else "space"))); var o := ""
	for k in 49:
		var s := Sim.new(L); s.rng.seed = 1; s.add_ball(Vector2(4.39,17.6)); for i in 200: s.step()
		s.launch(k/48.0); var r := "tilbage"
		for i in 480*4:
			s.step()
			for e in s.events: if e[0] in ["sensor","bump","sling"] and r=="tilbage": r = str(e[0],e[1])
			s.events.clear()
		o += "%.2f:%s " % [lerpf(Tuning.LAUNCH_MIN,Tuning.LAUNCH_MAX,k/48.0),r]
	print("PRINT ",o); quit()
