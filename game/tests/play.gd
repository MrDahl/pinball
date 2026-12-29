extends SceneTree
const CXP := -0.44
## Plays whole games through the real touch input path.
var m; var fr := 0; var games := 0; var log := {}; var down := [0,0]; var pf := 0; var last := ""; var scores := []; var maxb := 0; var t0 := 0
func _initialize(): m = load("res://main.tscn").instantiate(); root.add_child(m)
func touch(i,x,y,p,c := false):
	var e := InputEventScreenTouch.new(); e.index=i; e.position=Vector2(x,y); e.pressed=p; e.canceled=c; m._input(e)
func drag(i,x,y): var e := InputEventScreenDrag.new(); e.index=i; e.position=Vector2(x,y); m._input(e)
func ck(n,v): print("PRINT ", "OK   " if v else "FAIL ", n)
func toys():
	for q in Tables.ALL:
		if q.has("rules"): continue
		var kinds := {}; for x in q.missions: kinds[x[0]] = true
		ck(q.name+": ni forskellige missioner, storm sidst", q.missions.size()==9 and kinds.size()==9 and q.missions[8][0]==Tables.STORM)
	for id in ["moon","mars"]:
		var tb: int = Tables.ALL.find_custom(func(q): return q.id==id)
		m.set_table(tb); m._new_game(); m._set_mission(2); ck(m.T.name+": figur-mission", m.mk==Tables.TOY and m.sim.toy_on)
		var need: int = m.sim.toy_goal
		for k in need:
			for i in 700:                       # let the figure move, then shoot straight at it
				m.sim.step()
			m.sim.balls[0].layer=0; m.sim.balls[0].p = m.sim.toy_p+Vector2(0,m.sim.toy_r+.5); m.sim.balls[0].v = Vector2(m.sim.toy_v.x,-15)
			for i in 40: m.sim.step()
			ck("%s: slag %d taeller" % [m.T.toy,k+1], m.sim.toy_hits==k+1)
			m.sim.balls[0].p = Vector2(4.39,17.4); m.sim.balls[0].v = Vector2.ZERO
			m._events()
		ck(m.T.toy+": mission klaret", m.mission==3 and m.m_total==1 and m.toy_t>0)
		if id=="moon": for i in 1200: m.sim.step()
		if id=="moon": ck("landeren staar paa pladsen", m.sim.toy_p.distance_to(Vector2(m.L.cx,12.75))<.02)
		else: ck("UFO'en er vaek", not m.sim.toy_on)
		m.toy_t=.01; m._process(.03); ck(m.T.toy+" kommer igen", m.sim.toy_on and m.sim.toy_hits==0)
		for k in 9: m._set_mission(k); m._mission_text()
	m.tops = {space=[500],moon=[300],mars=[]}; m.set_table(Tables.ALL.find_custom(func(q): return q.id=="moon")); ck("rekord pr. bane", m.best==300); m._store(); m.tops = {}; m._load(); ck("rekorder huskes", m.tops.space==[500] and m.tops.moon==[300]); m._menu()
func _process(_d):
	fr += 1
	if fr == 3:
		m.sfx.sound = false; toys(); m.set_table(Tables.ALL.find_custom(func(q): return q.id=="space")); m.top = []; m.best = 0; m._new_game()
		# input checks
		touch(0,200,1500,true); ck("venstre flipper",m.sim.flips[0].on and not m.sim.flips[1].on)
		m.sim.balls[0].p = Vector2(0,10); touch(1,900,1500,true); ck("begge samtidig",m.sim.flips[0].on and m.sim.flips[1].on)
		drag(0,900,1500); touch(1,900,1500,false); ck("finger tilhoerer sin side",m.sim.flips[0].on and not m.sim.flips[1].on)
		touch(0,900,1500,false,true); ck("annulleret touch slipper",not m.sim.flips[0].on)
		touch(0,200,1500,true); m._pause(); ck("pause slipper flippere",not m.sim.flips[0].on and m.state==2)
		var p: Vector2 = m.sim.balls[0].p; m._process(.05); ck("pause fryser kuglen",m.sim.balls[0].p==p); m._clear_ui(); m.state = 1
		touch(3,300,100,true); ck("tryk paa point giver pause",m.state==2); m._clear_ui(); m.state = 1
		m.lanes=[true,true,false]; m._sensor("lane2",Vector2(1,2)); ck("baner giver x2",m.mult==2)
		for i in 3: m._target(i,Vector2.ZERO)
		ck("maal taender rampen",m.ramp_lit); m._new_game()
		for i in 15: m.sim.events.append(["bump",0,Vector2.ZERO,5.0])
		m._events(); ck("mission 1 faerdig",m.mission==1 and m.m_total==1 and m.m_done==1)
		for i in 2: m.sim.events.append(["ramp",0,Vector2.ZERO,0.0])
		m._events(); ck("mission 2 faerdig",m.mission==2)
		for i in 3: m._target(i,Vector2.ZERO)
		ck("mission 3 faerdig, rampe taendt",m.mission==3 and m.ramp_lit)
		var bl: int = m.balls_left
		for i in 5: m._sensor("star%d"%i,Vector2.ZERO)
		ck("stjerner: mission 4, ekstra kugle og kugleredning",m.mission==4 and m.balls_left>=bl+1 and m.save_t>=12)
		m.sim.events.append(["orbit",0,Vector2.ZERO,0.0]); m.sim.events.append(["orbit",0,Vector2.ZERO,0.0]); m._events(); ck("samme side taeller kun een gang",m.mission==4 and m.m_prog==1)
		m.sim.events.append(["orbit",1,Vector2.ZERO,0.0]); m._events(); ck("kredsloeb faerdig",m.mission==5)
		m.sim.balls[0].p=Vector2(2.3,6.5); m.sim.balls[0].v=Vector2(9,0); for i in 60: m.sim.step()
		ck("meteor vaelter ved fysisk slag",m.sim.drop_down[1]); m.sim.drop_down=[true,true,true]; m._events(); m._advance(5); m._advance(5)
		ck("meteorer: midterpael oppe",m.sim.post_on and m.mission==6)
		m.sim.balls[0].p=Vector2(CXP,17.6); m.sim.balls[0].v=Vector2(0,12); var low := 0.0
		for i in 200: m.sim.step(); low = maxf(low,m.sim.balls[0].p.y if m.sim.balls.size()>0 else 99.0)
		ck("midterpael stopper kuglen",low<19.0)
		m.sim.events.clear(); m.sim.balls[0].p=Vector2(2.1,9.4); m.sim.balls[0].v=Vector2(0,-9); for i in 120: m.sim.step()
		ck("ormehul fanger",m.sim.balls[0].hold>0); m._events(); for i in 330: m.sim.step()
		ck("ormehul sender videre til venstre",m.sim.balls[0].hold<=0 and m.sim.balls[0].p.x<-1.5 and m.sim.balls[0].v.y<0); m._events(); m._advance(6)
		ck("ormehul-mission faerdig",m.mission==7)
		m.sim.balls[0].p=Vector2(3.45,7.6); m.sim.balls[0].v=Vector2(0,-22); m.sim.balls[0].layer=0; for i in 1500: m.sim.step()
		m._events(); ck("snurrer taeller (%d)"%m.m_prog,m.m_prog>=4 or m.mission==8); while m.mission==7: m._advance(7)
		ck("solstorm",m.mission==8 and m.storm>29); m.mult=1; var s0: int = m.score; m._add(100); ck("solstorm x3",m.score-s0==300)
		if m.sim.balls.is_empty(): m.sim.add_ball(Vector2.ZERO)
		m.storm=.01; m.sim.balls[0].p=Vector2(0,10); m._process(.03); ck("alle ni missioner",m.mission==0 and m.m_total==9 and m._rank()=="Solmester")
		m.post_t=.01; m._process(.03); ck("midterpael saenkes igen",not m.sim.post_on)
		m._new_game(); m._skip_mission(); ck("violet maal skifter mission",m.mission==1)
		m.ramp_lit=true; m.sim.events.append(["ramp",0,Vector2.ZERO,0.0]); m._events(); ck("rampe starter multikugle",m.multiball and m.queue.size()==2)
		for i in Tables.ALL.size(): if Tables.ALL[i].id == (OS.get_environment("TABLE") if OS.has_environment("TABLE") else "space"): m.set_table(i)
		m.top = []; m.best = 0; print("PRINT bane: ",m.T.name); m._new_game(); return false
	if fr < 5: return false
	if m.state == 3:
		games += 1; scores.append(m.score); log["M%d"%m.m_total]=log.get("M%d"%m.m_total,0)+1; print("PRINT spil ",games," score ",m.score," sek ",fr/60-t0," missioner ",m.m_total," kugler ",m.ball_no-1); log["sek"]=log.get("sek",0)+fr/60-t0; t0=fr/60; 
		if games >= int(OS.get_environment("GAMES") if OS.has_environment("GAMES") else "10"):
			scores.sort(); print("PRINT scores ",scores," max kugler samtidig ",maxb," frames ",fr)
			var c := ConfigFile.new(); c.load("user://kredsloeb.cfg"); ck("top 10 gemt",c.get_value("s","top" if m.T.id=="space" else "top_"+m.T.id)==m.top and m.top.size()==mini(games,10) and m.top[0]==scores[-1]); print("PRINT ",log); quit()
		else: m._new_game()
		return false
	if m.state != 1: return false
	maxb = maxi(maxb,m.sim.balls.size())
	for q in 2:
		var f = m.sim.flips[q]; var want := false
		for b in m.sim.balls:
			var off: float = (b.p.x-f.piv.x)*f.side
			if off>.6+.35*(fr/200%3) and off<1.95 and b.p.y>f.piv.y+off*tan(m.sim.rest)-.75 and b.v.y>-1: want = true
		if want and down[q] <= -14: down[q] = 9; touch(q,200 if q==0 else 900,1800,true)
		down[q] -= 1
		if down[q] == 0: touch(q,200,1800,false)
	if m.sim.lane_ball() and m.queue.is_empty():
		pf += 1
		if pf == 20: touch(5,950,1500,true)
		if pf > 20 and pf < 50: drag(5,950,1500+(pf-20)*11)
		if pf == 50: touch(5,950,1800,false); pf = 0
	if m.l_info.text != last:
		last = m.l_info.text; var k: String = last.split("  ")[0].split(":")[0]; log[k] = log.get(k,0)+1
	return false
