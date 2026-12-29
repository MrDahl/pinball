extends SceneTree
func _init():
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/layout.json" % (OS.get_environment("TABLE") if OS.has_environment("TABLE") else "space")))
	# 1) launch power sweep
	for pw in [0.0,.3,.5,.6,.7,.8,.9,1.0]:
		var s := Sim.new(L); s.add_ball(Vector2(4.39,17.6)); for i in 240: s.step()
		s.launch(pw); var log := []
		for i in 480*5:
			s.step()
			for e in s.events: if e[0] in ["sensor","bump","ramp","orbit","escape","nudge","sling"] and log.size()<7: log.append(str(e[0],":",e[1]))
			s.events.clear()
		print("launch ",pw," ",log)
	# 2) shot map: ball rolling down each inlane, flip at varying times
	for side in 2:
		var hits := {}
		for k in 60:
			var s := Sim.new(L); var x := -3.45 if side==0 else 2*float(L.cx)+3.45
			var b := s.add_ball(Vector2(x,15.0)); var first := ""; var fl := false; var sp := 0.0; var top := 99.0
			for i in 480*4:
				var pv := s.flips[side].piv; var off := (b.p.x-pv.x)*(1 if side==0 else -1)
				if not fl and off > .15+1.75*k/60.0 and b.p.y>17: s.flips[side].on = true; fl = true
				s.step()
				if fl: sp = maxf(sp,b.v.length()); top = minf(top,b.p.y)
				for e in s.events:
					if fl and first=="" and e[0] in ["orbit","ramp","target","bump","ramp_in","drain"]: first = str(e[0],e[1])
					if e[0]=="ramp": first = "RAMP"
					if e[0]=="orbit": first = "ORBIT%d"%e[1]
				s.events.clear()
				if s.balls.is_empty(): break
			if not hits.has(first): hits[first]=[]
			hits[first].append("%d(v%.0f)"%[k,sp])
		print("flipper ",side); for q in hits: print("   ",q,": ",hits[q].size(),"  ",hits[q][0],"..",hits[q][-1])
	# 3) bot play
	var t0 := Time.get_ticks_msec(); var tot := {}; var times := []; var simt := 0.0
	for g in 60:
		var s := Sim.new(L); s.rng.seed = g; s.add_ball(Vector2(4.39,17.6)); var life := 0.0; var hold := [0.0,0.0]
		s.launch(.6+.4*(g%10)/9.0)
		while s.balls.size()>0 and life<120.0:
			for q in 2:
				var f := s.flips[q]; hold[q] -= Tuning.DT; var want := false
				for b in s.balls:
					var off := (b.p.x-f.piv.x)*f.side; var ex: float = f.piv.y + off*tan(s.rest)
					if off>.55+.4*(g%3) and off<1.95 and b.p.y>ex-.62 and b.v.y>-1 : want = true
				if want and hold[q]<-.25: hold[q]=.14
				f.on = hold[q]>0
			if s.lane_ball() and life>1: s.launch(.9)
			s.step(); life += Tuning.DT
			for e in s.events: var kk := str(e[0],e[1]) if e[0] in ["target","bump","orbit","sensor"] else str(e[0]); tot[kk]=tot.get(kk,0)+1
			s.events.clear()
		times.append(snappedf(life,.1)); simt += life
	times.sort(); print("ball times ",times); print("median ",times[30]," sim s ",simt," wall s ",(Time.get_ticks_msec()-t0)/1000.0); print(tot)
	quit()
