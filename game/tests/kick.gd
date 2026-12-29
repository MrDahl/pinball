extends SceneTree
func _init():
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/layout.json" % (OS.get_environment("TABLE") if OS.has_environment("TABLE") else "space")))
	for sd in 2:
		var top := 0.0; var r := {}
		for k in 100:
			var s := Sim.new(L); s.rng.seed = k; var b := s.add_ball(Vector2(-4.33 if sd==0 else 3.45,14.6+k*.002),Vector2((k%5-2)*.3,3+k%7)); var t := 99.0; var o := "?"
			for i in 480*6:
				s.step(); t = minf(t,b.p.y)
				for e in s.events: if o=="?" and e[0]=="sensor" and e[1] in ["outL","outR","inL","inR"]: o = e[1]
				s.events.clear()
				if o=="?" and b.on_flip>0: o = "flipper"
				if o != "?": break
			top += t/100; r[o] = r.get(o,0)+1
		print("PRINT side ",sd," gns top y ",top," ",r)
	quit()
