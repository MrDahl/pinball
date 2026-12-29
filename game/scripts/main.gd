extends Node3D
## Game rules, input and screens.
enum {MENU, PLAY, PAUSE, OVER}
var L: Dictionary; var sim: Sim; var view: TableView; var sfx: Sfx; var cam: Camera3D; var sun: DirectionalLight3D
var state := MENU; var acc := 0.0
var score := 0; var shown := 0.0; var ball_no := 1; var balls_left := 3; var mult := 1
var lanes := [false,false,false]; var bank := [false,false,false]; var ramp_lit := false; var multiball := false
var core := 0; var save_t := 0.0; var save_armed := false; var combo := 0; var combo_t := 0.0
var ramps := 0; var orbits := 0; var jackpots := 0; var bumps := 0; var best_combo := 0; var extra_given := false
var queue: Array = []          # timed auto-launches
var wait_t := -1.0; var after := ""
var touches := {}; var drag0 := {}; var keys := [false,false]; var key_pull := false
var best := 0; var top: Array = []; var seen_help := false; var shake := 0.0; var shake_on := true
var hud: Control; var l_score: Label; var l_mult: Label; var l_info: Label; var l_big: Label; var dots: Array = []; var ui: Control; var hint: Label
var title_f: Font; var text_f: Font; var hud_h := 260.0; var cam0 := Vector3.ZERO
var mission := 0; var m_prog := 0; var m_done := 0; var m_total := 0; var orb_side := [false,false]; var storm := 0.0
var safe_test := -1.0          # tests fake the camera cut-out with this
var MISS: Array = Tables.ALL[0].missions; var mk := 0      # mk = kind of the current mission
var tb := 0; var T: Dictionary = Tables.ALL[0]; var tops := {}; var env: Environment; var toy_t := 0.0; var rules: ArenaRules; var factor := 1; var extras := 0; var updater: Updater; var upd := {}; var quiet := false      # quiet: tests skip all drawing
const RANKS := ["Raketlærling","Raketsvend","Raketmester","Planetmester","Solmester","Galaksemester"]
const TEMPO_NAMES := ["rolig","normal","hurtig"]
var tempo := 1; var stars := [false,false,false,false,false]; var star_save := true; var post_t := 0.0; var drop_t := 0.0; var holes := 0; var spins := 0
const SAVE := "user://kredsloeb.cfg"

func _ready() -> void:
	title_f = load("res://assets/common/title.woff2"); text_f = load("res://assets/common/text.woff2")
	sfx = Sfx.new(); add_child(sfx); updater = Updater.new(); add_child(updater); updater.done.connect(_update_result); _load(); env = Environment.new(); env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_energy = .42
	var sky := Sky.new(); var pan := PanoramaSkyMaterial.new(); pan.panorama = load("res://assets/common/studio.png"); sky.sky_material = pan; env.sky = sky; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-58,38,0); sun.light_energy = .62; sun.shadow_enabled = true
	sun.shadow_blur = 1.6; sun.shadow_opacity = .72; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.0; add_child(sun)
	cam = Camera3D.new(); cam.fov = 24; cam.near = 5; add_child(cam)
	set_table(tb); _build_hud(); get_viewport().size_changed.connect(_fit); _fit(); _menu()

## Swaps the whole table: geometry, look, missions and high scores.
func set_table(i: int) -> void:
	tb = posmod(i,Tables.ALL.size()); T = Tables.ALL[tb]; MISS = T.missions; mk = MISS[0][0]; mission = 0
	L = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s/layout.json" % T.id)); sim = ArenaSim.new(L) if T.has("rules") else Sim.new(L); rules = null
	if view: view.queue_free()
	view = ArenaView.new() if T.has("rules") else TableView.new(); add_child(view); view.build(L,T)
	if T.has("rules"): rules = load(T.rules).new(); rules.init(self)
	env.background_color = Color(T.bg); env.ambient_light_color = Color(T.ambient); sun.light_color = Color(T.sun)
	top = tops.get(T.id,[]); best = top[0] if top.size()>0 else 0
func _load() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return
	for q in Tables.ALL:
		var t = c.get_value("s","top" if q.id == "space" else "top_"+q.id,[]); tops[q.id] = t.filter(func(x): return x is int) if t is Array else []
	tb = clampi(int(c.get_value("s","table",0)),0,Tables.ALL.size()-1)
	sfx.sound = bool(c.get_value("s","sound",true)); sfx.haptic = bool(c.get_value("s","haptic",true)); shake_on = bool(c.get_value("s","fx",true)); tempo = clampi(int(c.get_value("s","tempo",1)),0,2); seen_help = bool(c.get_value("s","help",false))
func _store() -> void:
	var c := ConfigFile.new(); tops[T.id] = top
	for q in Tables.ALL: c.set_value("s","top" if q.id == "space" else "top_"+q.id,tops.get(q.id,[]))
	c.set_value("s","table",tb); c.set_value("s","sound",sfx.sound); c.set_value("s","haptic",sfx.haptic); c.set_value("s","fx",shake_on); c.set_value("s","tempo",tempo); c.set_value("s","help",seen_help); c.save(SAVE)

# ---------- camera : fits the table between HUD and screen bottom on any portrait ratio
func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size; var win := Vector2(DisplayServer.window_get_size()); var safe := 0.0
	if OS.has_feature("mobile"): safe = float(DisplayServer.get_display_safe_area().position.y)*vs.y/maxf(win.y,1)
	if safe_test >= 0: safe = safe_test
	var y0 := maxf(safe-104.0,12.0); hud_h = y0 + 190.0
	hud.position = Vector2(0,y0); hud.size = Vector2(vs.x,190)
	var asp := vs.x/vs.y; var top_ndc := 1.0 - 2.0*(hud_h+2)/vs.y; var th := tan(deg_to_rad(cam.fov*.5)); var best_d := 1e9
	for pdeg in range(66,79,2):
		var p := deg_to_rad(pdeg); var f := Vector3(0,-sin(p),-cos(p)); var up := Vector3(0,cos(p),-sin(p))
		var lo := 20.0; var hi := 140.0
		for it in 40:
			var d := (lo+hi)*.5; var zc := _zc(d,f,up,th)
			var pos := Vector3(0,0,zc) - f*d; var r := Vector3(0,.6,.0)-pos; var ty := r.dot(up)/(r.dot(f)*th)
			var q := Vector3(4.93,.6,19.0)-pos; var qx := q.x/(q.dot(f)*th*asp)
			if ty <= top_ndc and qx <= 1.0: hi = d
			else: lo = d
		if hi < best_d-.4: best_d = hi; cam0 = Vector3(0,0,_zc(hi,f,up,th)) - f*hi; cam.rotation = Vector3(-p,0,0)
	cam.position = cam0; cam.far = best_d+25; sun.directional_shadow_max_distance = best_d+16
func _zc(d: float, f: Vector3, up: Vector3, th: float) -> float:
	var a := -10.0; var b := 30.0
	for i in 40:
		var z := (a+b)*.5; var r := Vector3(0,0,20.95)-(Vector3(0,0,z)-f*d); var y := r.dot(up)/(r.dot(f)*th)
		if y > -1.0: b = z
		else: a = z
	return a

# ---------- UI
func _lab(par: Node, txt: String, sz: int, col := Color("fff1d6"), f: Font = null) -> Label:
	var l := Label.new(); l.text = txt; l.add_theme_font_override("font", f if f else text_f); l.add_theme_font_size_override("font_size",sz); l.add_theme_color_override("font_color",col); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; par.add_child(l); return l
func _build_hud() -> void:
	var cl := CanvasLayer.new(); add_child(cl); hud = Control.new(); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(hud)
	l_score = _lab(hud,"0",92,Color("fff1d6"),title_f); l_score.position = Vector2(52,-6)
	l_mult = _lab(hud,"×1",58,Color("ffc94d"),title_f); l_mult.anchor_left = 1; l_mult.anchor_right = 1; l_mult.position = Vector2(-330,14)
	for i in 5:
		var d := Panel.new(); var s := StyleBoxFlat.new(); s.bg_color = Color("dfe6f5"); s.set_corner_radius_all(20); s.shadow_color = Color(0,0,0,.35); s.shadow_size = 5; d.add_theme_stylebox_override("panel",s)
		d.anchor_left = 1; d.anchor_right = 1; d.position = Vector2(-90-44*i,36); d.size = Vector2(34,34); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(d); dots.append(d)
	l_info = _lab(hud,"",52,Color("a5f7ec")); l_info.position = Vector2(56,106)
	for l in [l_score,l_mult,l_info]: l.add_theme_color_override("font_outline_color",Color(.08,.06,.16,.75)); l.add_theme_constant_override("outline_size",12)
	l_big = _lab(cl,"",112,Color("fff1d6"),title_f); l_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); l_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_big.add_theme_color_override("font_outline_color",Color("2a1a50")); l_big.add_theme_constant_override("outline_size",28); l_big.add_theme_constant_override("line_spacing",-24); l_big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l_big.modulate.a = 0
	hint = _lab(cl,"Træk ned og slip",68,Color("fff1d6")); hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hint.anchor_top = .725; hint.anchor_bottom = .725; hint.offset_top = 0; hint.offset_bottom = 90; hint.offset_right = -96; hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_outline_color",Color("2a1a50")); hint.add_theme_constant_override("outline_size",18); hint.visible = false
	ui = Control.new(); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(ui)
func _sheet(dim := .62) -> VBoxContainer:
	for c in ui.get_children(): c.queue_free()
	var bg := ColorRect.new(); bg.color = Color(.09,.06,.2,dim); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(bg)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.add_child(cc)
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 760; v.add_theme_constant_override("separation",30); v.alignment = BoxContainer.ALIGNMENT_CENTER; cc.add_child(v); return v
func _btn(v: Node, txt: String, cb: Callable, main := false) -> Button:
	var b := Button.new(); b.text = txt; b.custom_minimum_size = Vector2(760,150 if main else 122); b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font",title_f); b.add_theme_font_size_override("font_size",68 if main else 48)
	var c := Color("ef5a55") if main else Color("4b3a96"); var e := Color("a8323f") if main else Color("2f2468")
	for st in ["normal","hover","pressed"]:
		var s := StyleBoxFlat.new(); s.bg_color = c if st!="pressed" else c.darkened(.12); s.set_corner_radius_all(46); s.border_color = e; s.border_width_bottom = 14 if st!="pressed" else 4; s.content_margin_bottom = 14; b.add_theme_stylebox_override(st,s)
	for st in ["font_color","font_hover_color","font_pressed_color"]: b.add_theme_color_override(st,Color("fff1d6"))
	b.pressed.connect(func(): sfx.play("lane"); cb.call()); v.add_child(b); return b
func _mid(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func _gap(v: Node, h: int) -> void: var c := Control.new(); c.custom_minimum_size.y = h; v.add_child(c)
func _clear_ui() -> void: for c in ui.get_children(): c.queue_free()
func fmt(n: int) -> String:
	var s := str(n); var o := ""
	while s.length()>3: o = "."+s.right(3)+o; s = s.left(-3)
	return s+o
func _menu() -> void:
	state = MENU; hud.visible = false; hint.visible = false; l_big.modulate.a = 0; sim.balls.clear(); queue.clear(); wait_t = -1; sfx.rolling(0)
	var v := _sheet(.5); var t := _mid(_lab(v,"KREDSLØB",158,Color("fff1d6"),title_f)); t.add_theme_color_override("font_shadow_color",Color("ef5a55")); t.add_theme_constant_override("shadow_offset_x",0); t.add_theme_constant_override("shadow_offset_y",10)
	_gap(v,20); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",20); v.add_child(h)
	var flip := func(d: int): set_table(tb+d); _store(); _menu()
	var p := _btn(h,"<",flip.bind(-1)); p.custom_minimum_size = Vector2(130,200)
	var mid := VBoxContainer.new(); mid.custom_minimum_size.x = 460; mid.alignment = BoxContainer.ALIGNMENT_CENTER; mid.add_theme_constant_override("separation",0); h.add_child(mid)
	_mid(_lab(mid,T.name,92,Color("ffc94d"),title_f)); _mid(_lab(mid,T.tag,34)); _mid(_lab(mid,("Rekord  "+fmt(best)) if best>0 else "Ikke spillet endnu",40,Color("8ff0e4")))
	for l in mid.get_children(): l.add_theme_color_override("font_outline_color",Color("1b1236")); l.add_theme_constant_override("outline_size",16)
	var nx := _btn(h,">",flip.bind(1)); nx.custom_minimum_size = Vector2(130,200); _gap(v,20)
	_btn(v,"Spil",func(): if seen_help: _new_game() else: _help(true),true); _btn(v,"Bedste resultater",_scores); _btn(v,"Sådan spiller du",_help.bind(false)); _btn(v,"Indstillinger",_settings.bind(_menu))
func _help(start: bool) -> void:
	var v := _sheet(.86); _mid(_lab(v,"Sådan spiller du",76,Color("fff1d6"),title_f)); _gap(v,10)
	var rows: Array = [["Flippere","Hold venstre eller højre side af skærmen nede."],["Affyring","Træk ned i højre side og slip."]]+rules.help()+[["Pause","Tryk på pointtallet, eller brug telefonens tilbage-knap."]] if rules else [["Flippere","Hold venstre eller højre side af skærmen nede."],["Affyring","Træk ned i højre side og slip. Trækket styrer, hvilken bane du rammer."],["Missioner","Følg linjen under pointtallet og de blinkende lys. Fire missioner giver en ekstra kugle."],["Multikugle","Ram de tre gule mål, og skyd så op ad rampen."],["Multiplikator","Tænd de tre baner i toppen. Flipperne flytter lysene."],["Udforsk","De to huller hænger sammen. Vælt de tre faldmål, og midterpælen rejser sig. Rul over alle fem stjerner eller sten for ny kugleredning."],["Redning","Pilene i yderbanerne skyder kuglen op igen, én gang hver."],["Pause","Tryk på pointtallet, eller brug telefonens tilbage-knap."]]
	for q in rows:
		var b := VBoxContainer.new(); b.add_theme_constant_override("separation",2); v.add_child(b); _lab(b,q[0],46,Color("ffc94d"),title_f); var l := _lab(b,q[1],40); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 760
	_gap(v,14); _btn(v,"Start" if start else "Tilbage",func(): seen_help = true; _store(); if start: _new_game() else: _menu(),true)
func _scores() -> void:
	var v := _sheet(.86); _mid(_lab(v,"Bedst: "+T.name,76,Color("fff1d6"),title_f)); _gap(v,10)
	if top.is_empty(): _mid(_lab(v,"Ingen endnu. Tag et spil!",44))
	for i in top.size():
		var h := HBoxContainer.new(); v.add_child(h); var a := _lab(h,"%d."%(i+1),52,Color("8ff0e4"),title_f); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _lab(h,fmt(top[i]),52,Color("ffc94d") if i==0 else Color("fff1d6"),title_f)
	_gap(v,20); _btn(v,"Tilbage",_menu,true)
func _settings(back: Callable) -> void:
	var v := _sheet(.86); _mid(_lab(v,"Indstillinger",76,Color("fff1d6"),title_f)); _gap(v,20)
	_btn(v,"Tempo: "+TEMPO_NAMES[tempo],func(): tempo = (tempo+1)%3; _store(); _settings(back))
	_btn(v,"Lyd: "+("til" if sfx.sound else "fra"),func(): sfx.sound = not sfx.sound; _store(); _settings(back))
	_btn(v,"Vibration: "+("til" if sfx.haptic else "fra"),func(): sfx.haptic = not sfx.haptic; _store(); _settings(back))
	_btn(v,"Rystelser og blink: "+("til" if shake_on else "fra"),func(): shake_on = not shake_on; _store(); _settings(back))
	_btn(v,"Se efter opdateringer",_updates.bind(back))
	_gap(v,20); _btn(v,"Tilbage",back,true); _mid(_lab(v,"Version "+Updater.current(),36,Color("cfc6f5")))
func _updates(back: Callable) -> void:
	var v := _sheet(.86); _mid(_lab(v,"Opdatering",76,Color("fff1d6"),title_f)); _gap(v,20)
	var l := _mid(_lab(v,"Spørger GitHub ...",46)); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 760
	var slot := VBoxContainer.new(); slot.add_theme_constant_override("separation",30); v.add_child(slot)
	_gap(v,20); _btn(v,"Tilbage",func(): updater.cancel(); _settings(back))
	upd = {l=l,slot=slot,back=back}; updater.check()
func _update_result(q: Dictionary) -> void:
	if not is_instance_valid(upd.get("l")) or upd.l.is_queued_for_deletion(): return      # the player has left the screen
	match q.state:
		"new":
			upd.l.text = "Version %s er klar. Du har %s.\n\nHent filen (%d MB), og tryk på den for at installere. Dine rekorder bliver." % [q.version,Updater.current(),ceili(q.mb)]
			_btn(upd.slot,"Hent",OS.shell_open.bind(q.url),true)
		"latest": upd.l.text = "Du har den nyeste version (%s)." % Updater.current()
		"none": upd.l.text = "Der er ingen ny version at hente endnu."
		_:
			upd.l.text = "Kunne ikke få forbindelse til GitHub. Tjek internettet, og prøv igen."
			_btn(upd.slot,"Prøv igen",_updates.bind(upd.back),true)
func _pause() -> void:
	if state != PLAY and state != PAUSE: return
	state = PAUSE; _release_all(); sfx.rolling(0); hint.visible = false
	var v := _sheet(.72); _mid(_lab(v,"Pause",110,Color("fff1d6"),title_f)); _gap(v,30)
	_btn(v,"Fortsæt",func(): _clear_ui(); state = PLAY,true); _btn(v,"Start forfra",_new_game); _btn(v,"Indstillinger",_settings.bind(_pause)); _btn(v,"Hovedmenu",_menu)
func _game_over() -> void:
	state = OVER; _release_all(); sfx.rolling(0); sfx.play("over",0,0); hint.visible = false
	var rec := score > best and score > 0; top.append(score); top.sort(); top.reverse(); top = top.filter(func(x): return x>0).slice(0,10); best = top[0] if top.size()>0 else 0; _store()
	var v := _sheet(.8); _mid(_lab(v,"Ny rekord!" if rec else "Spillet er slut",84,Color("ffc94d") if rec else Color("fff1d6"),title_f)); _mid(_lab(v,fmt(score),150,Color("fff1d6"),title_f))
	if not rec: _mid(_lab(v,"Rekord  "+fmt(best),46,Color("8ff0e4")))
	_gap(v,6)
	if rules: _mid(_lab(v,rules.stats(),44,Color("cfc6f5")))
	else: _mid(_lab(v,"Missioner %d     Ramper %d     Baner %d\nBumperslag %d     Jackpots %d     Combo %d" % [m_total,ramps,orbits,bumps,jackpots,best_combo],40,Color("cfc6f5"))); _mid(_lab(v,"Rang: "+_rank(),50,Color("ffc94d"),title_f))
	_gap(v,20); _btn(v,"Spil igen",_new_game,true); _btn(v,"Hovedmenu",_menu)
	if rec: sfx.play("jackpot",-3,0)

# ---------- rules
func _new_game() -> void:
	_clear_ui(); state = PLAY; hud.visible = true; score = 0; shown = 0; balls_left = 3; ball_no = 1; mult = 1; ramp_lit = false; multiball = false; core = 0; extra_given = false
	ramps = 0; orbits = 0; jackpots = 0; bumps = 0; best_combo = 0; mission = 0; mk = MISS[0][0]; toy_t = 0; sim.toy_hits = 0; sim.toy_on = sim.toy != ""; sim.hole_open_at = 0; m_prog = 0; m_done = 0; m_total = 0; orb_side = [false,false]; storm = 0; bank = [false,false,false]; stars = [false,false,false,false,false]; post_t = 0; drop_t = 0; holes = 0; spins = 0; sim.drop_down = [false,false,false]; sim.post_on = false; sim.spin_w = [0.0,0.0]; sim.balls.clear(); sim.events.clear(); queue.clear(); wait_t = -1; acc = 0; factor = 1; extras = 0; _release_all()
	if rules: rules.start()
	_next_ball()
func _next_ball() -> void:
	lanes = [false,false,false]; sim.kick_on = [true,true]; combo = 0; star_save = true; save_t = 0; save_armed = true; sim.pull = 0; sim.add_ball(Vector2(4.39,17.4)); _info("Kugle %d" % ball_no)
	if rules: rules.ball()
func _info(s: String) -> void: l_info.text = s; l_info.modulate.a = 1; l_info.set_meta("t",2.2)
func _big(s: String, t := 1.3) -> void:
	l_big.text = s; l_big.pivot_offset = l_big.size*.5; var tw := create_tween(); l_big.modulate.a = 1; l_big.scale = Vector2(.7,.7); tw.tween_property(l_big,"scale",Vector2.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(t); tw.tween_property(l_big,"modulate:a",0.0,.3)
## Extra balls are capped per game, so all tables last about equally long.
func _extra() -> bool:
	if extras >= Tuning.MAX_EXTRA: return false
	extras += 1; balls_left += 1; return true
func _add(n: int) -> int:
	var g := n*mult*factor*(3 if storm > 0 else 1); score += g
	if not extra_given and score >= Tuning.EXTRA_BALL_AT:
		extra_given = true
		if _extra(): _big("Ekstra kugle!"); sfx.play("bonus")
	return g
func _mission_text() -> String:
	if rules: return rules.text()
	if mk == Tables.STORM: return "%s!  Alt ×3 i %d s" % [T.storm,ceili(storm)]
	return "%s  %d/%d" % [MISS[mission][2],m_prog,MISS[mission][3]]
func _advance(kind: int) -> void:
	if mk != kind or kind == Tables.STORM: return
	m_prog += 1
	if m_prog >= MISS[mission][3]: _mission_done()
func _mission_done() -> void:
	var nm: String = MISS[mission][1]; var old := _rank(); storm = 0; m_done += 1; m_total += 1; sim.kick_on = [true,true]
	var g := _add(Tuning.MISSION); view.burst(Vector2(L.cx,12.75),Color("ffc94d"),50); sfx.play("bonus",0,0); sfx.buzz(80,.8,true); shake = .2
	if m_done >= MISS.size():
		m_done = 0; _add(Tuning.ALL_MISSIONS); _big("Alle missioner!"+("\nEkstra kugle" if _extra() else "")); sfx.play("jackpot",0,0)
	elif m_done == 4 and _extra(): _big(nm+"\nEkstra kugle!",1.4)
	elif _rank() != old: _big(nm+"\n"+_rank()+"!",1.5)
	else: _big(nm+"\n+"+fmt(g),1.1)
	_set_mission((mission+1)%MISS.size())
	for k in 9: view.flash("mult%d"%k,.8)
func _set_mission(k: int) -> void:
	mission = k; mk = MISS[k][0]; m_prog = 0; orb_side = [false,false]
	# a new mission always starts from a clean set of things to hit
	if mk == Tables.BANK: bank = [false,false,false]
	elif mk == Tables.STAR: stars = [false,false,false,false,false]
	elif mk == Tables.HOLE: sim.hole_open_at = 0.0
	elif mk == Tables.TOY: toy_t = 0; sim.toy_hits = 0; sim.toy_on = true
	elif mk == Tables.DROP and drop_t <= 0: drop_t = .6
	elif mk == Tables.STORM: storm = 30.0; _info(T.storm+"! Alt giver ×3")
## Violet target: swap to another mission. Solar Storm has to be earned, so it is skipped over.
func _skip_mission() -> void:
	_add(Tuning.PTS.target)
	if mk == Tables.STORM or multiball: return
	_set_mission((mission+1)%(MISS.size()-1)); _info("Ny mission: "+MISS[mission][1])
func _shot() -> int:
	combo = combo+1 if combo_t > 0 else 1; combo_t = Tuning.COMBO_T; best_combo = maxi(best_combo,combo); return combo
func _events() -> void:
	var P := Tuning.PTS
	for e in sim.events:
		var pos: Vector2 = e[2]
		if rules and not e[0] in ["wall","flipball","kick","drain","sling"]: rules.event(e); continue
		match e[0]:
			"wall": if e[3] > 4.0: sfx.play("wall",lerpf(-22,-6,clampf(e[3]/25,0,1)),.12)
			"flipball": sfx.play("wall",lerpf(-20,-8,clampf(e[3]/30,0,1)),.1)
			"bump":
				var i: int = e[1]; view.hit("bump%d"%i); sfx.play("bump" if i<3 else "mini",-3,.07); sfx.buzz(14,.35); bumps += 1; _add(P.bump if i<3 else P.mini); _advance(Tables.BUMP); core += 1; view.flash("core",.12)
				if core >= 25: core = 0; var g := _add(P.core*10); _info("Reaktor opladet  +"+fmt(g)); sfx.play("bonus",-3); view.flash("core",1.0); view.burst(Vector2(L.cx,12.75),Color("3fe0d0"))
			"sling": view.hit("sling%d"%e[1]); sfx.play("sling",-5,.07); sfx.buzz(12,.3); _add(P.sling)
			"target": _target(e[1],pos)
			"sensor": _sensor(e[1],pos)
			"ramp_in": if not multiball: sfx.play("flop",-6)
			"ramp":
				ramps += 1; var c := _shot(); var g := _add(P.ramp*c); sfx.play("ramp",-3,.02); sfx.buzz(25,.5); for k in 3: view.flash("ramp%d"%k,.7)
				_info(("Rampe  +" if c<2 else "Combo ×%d  +"%c)+fmt(g))
				_advance(Tables.RAMP)
				if ramp_lit and not multiball: _start_multi()
			"orbit":
				orbits += 1; var c := _shot(); var g := _add(P.orbit*c); sfx.play("orbit",-3,.02); sfx.buzz(25,.5); for k in 3: view.flash("orbL%d"%k,.7); view.flash("orbR%d"%k,.7)
				_info((T.orbit+"  +" if c<2 else "Combo ×%d  +"%c)+fmt(g))
				if mk == Tables.ORBIT and not orb_side[e[1]]: orb_side[e[1]] = true; _advance(Tables.ORBIT)
			"kick":
				var sd: int = e[1]; _add(P.outlane); view.flash("outL" if sd==0 else "outR",.8); view.burst(pos,Color("ff8a5c"),16); sfx.play("save",-2,0); sfx.buzz(45,.8,true); _info("Skudt op igen!")
			"toy": _toy(e[1],pos)
			"drop": _drop(e[1],pos)
			"hole":
				holes += 1; var c := _shot(); var g := _add(P.hole*c); view.hit("hole%d"%e[1]); sfx.play("hole",-2,.03); sfx.buzz(60,.5,true); _info((T.hole+"  +" if c<2 else "Combo ×%d  +"%c)+fmt(g)); _advance(Tables.HOLE)
			"eject": view.hit("hole%d"%e[1]); view.burst(pos,Color("b48cff"),18); sfx.play("eject",-3,.04); sfx.buzz(35,.7,true)
			"spin": spins += 1; sfx.play("spin",-7,.08); _add(P.spin); _advance(Tables.SPIN)
			"post": sfx.play("wall",-6,.05); sfx.buzz(18,.4)
			"drain": _drain()
	sim.events.clear()
func _target(i: int, pos: Vector2) -> void:
	view.hit("target%d"%i); sfx.buzz(22,.55)
	if i == 4: sfx.play("target",-3); view.flash("miss"); _skip_mission(); return
	if i == 3:
		if multiball: jackpots += 1; var g := _add(Tuning.PTS.jackpot); _big("Jackpot\n+"+fmt(g),1.0); sfx.play("jackpot",0,0); sfx.buzz(90,.9,true); view.burst(pos,Color("ff8a5c"),40); shake = .25
		else: sfx.play("target",-4); _add(Tuning.PTS.target); view.flash("jack0"); view.flash("jack1")
		return
	sfx.play("target",-3,.02)
	if bank[i]: _add(Tuning.PTS.target/5); return
	bank[i] = true; _add(Tuning.PTS.target); view.flash("tgt%d"%i); _advance(Tables.BANK)
	if bank.all(func(x): return x):
		var g := _add(Tuning.PTS.bank); bank = [false,false,false]; for k in 3: view.flash("tgt%d"%k,1.2)
		sfx.play("bonus",-2,0); view.burst(pos,Color("ffc94d"))
		if multiball: _info("Alle mål  +"+fmt(g))
		else:
			ramp_lit = true; _info("Multikugle klar: skyd rampen")
			if l_big.modulate.a < .1: _big("Skyd rampen!",1.0)
func _sensor(id: String, pos: Vector2) -> void:
	if id.begins_with("lane"):
		var k := int(id.right(1)); sfx.play("lane",-5,.02); _add(Tuning.PTS.lane); lanes[k] = true; view.flash(id)
		if lanes.all(func(x): return x):
			lanes = [false,false,false]; sim.kick_on = [true,true]; mult = mini(mult+1,6); for q in 3: view.flash("lane%d"%q,1.2)
			_big("×%d"%mult,.8); _info("Alt ganges med %d"%mult); sfx.play("bonus",-2,0); view.burst(pos,Color("ffc94d"))
	elif id.begins_with("star"): _star(int(id.right(1)),pos)
	elif id == "inL" or id == "inR": sfx.play("lane",-12,.02); _add(Tuning.PTS.inlane); view.flash(id,.3)
	else: _add(Tuning.PTS.outlane)
## Moon: every hit pushes the lander one step closer to its pad. Mars: three hits bring the saucer down.
func _toy(n: int, pos: Vector2) -> void:
	view.hit("toy"); sfx.buzz(40,.7); _add(Tuning.PTS.toy); sfx.play("ufo" if sim.toy == "ufo" else "radio",-3,.05); view.burst(pos,Color("c4f04a") if sim.toy == "ufo" else Color("ffb35c"),12)
	_info("%s ramt  %d/%d" % [T.toy,n,sim.toy_goal])
	if n >= sim.toy_goal:
		var g := _add(Tuning.PTS.toy_done); toy_t = Tuning.TOY_REST; shake = .2
		if sim.toy == "ufo": sim.toy_on = false; sfx.play("crash",0,0); view.burst(sim.toy_p,Color("7dff8a"),44); _info("UFO skudt ned  +"+fmt(g))
		else: sfx.play("landed",0,0); view.burst(sim.toy_pts[sim.toy_goal],Color("e8f0ff"),44); _info("Landet på Månen!  +"+fmt(g))
	_advance(Tables.TOY)
func _star(k: int, pos: Vector2) -> void:
	view.flash("star%d"%k,.25)
	if stars[k]: _add(10); return
	stars[k] = true; _add(Tuning.PTS.star); sfx.play("star",-5,.03); _advance(Tables.STAR)
	if stars.all(func(x): return x):
		stars = [false,false,false,false,false]; for q in 5: view.flash("star%d"%q,1.0)
		var g := _add(Tuning.PTS.stars); 
		if star_save: star_save = false; save_t = maxf(save_t,12.0); save_armed = false; _info("Kugleredning tændt  +"+fmt(g))
		else: _info("Alle stjerner  +"+fmt(g))
		sfx.play("save",-1,0); view.burst(pos,Color("fff1d6"))
func _drop(k: int, pos: Vector2) -> void:
	_add(Tuning.PTS.drop); sfx.play("drop",-2,.05); sfx.buzz(25,.55); view.burst(pos,Color("ff8a5c"),10); _advance(Tables.DROP)
	if sim.drop_down.all(func(x): return x):
		var g := _add(Tuning.PTS.drops); drop_t = 2.0; post_t = Tuning.POST_TIME; sim.post_on = true; _info("Midterpæl oppe  +"+fmt(g)); sfx.play("bonus",-2,0)
func _rank() -> String: return RANKS[mini(m_total/2,RANKS.size()-1)]
func _start_multi(extra := 2, note := "Ram det røde mål for jackpot") -> void:
	ramp_lit = false; multiball = true; save_t = maxf(save_t,10.0); save_armed = false; queue = [.5,1.5].slice(0,extra); _big("Multikugle!"); _info(note); sfx.play("multi",0,0); sfx.buzz(140,.9,true); shake = .3
func _drain() -> void:
	if save_t > -Tuning.SAVE_GRACE and save_t != 0.0:
		queue.append(.4); sfx.play("save",-2,0)
		if not multiball: _big("Reddet!",.7); save_t = minf(save_t,4.0)
		return
	if multiball and sim.balls.size()+queue.size() <= 1: multiball = false; _info("Multikugle slut")
	if sim.balls.is_empty() and queue.is_empty():
		multiball = false; sfx.play("drain",0,0); sfx.buzz(60,.4,true); _release_all()
		var bonus: int = rules.bonus() if rules else (ramps*200+orbits*200+bumps*10); score += bonus
		if bonus > 0: _info("Kuglebonus  +"+fmt(bonus))
		balls_left -= 1; ball_no += 1; wait_t = 1.3; after = "over" if balls_left <= 0 else "ball"

# ---------- input
func _release_all() -> void:
	touches.clear(); drag0.clear(); keys = [false,false]; key_pull = false; sim.pull = 0
	for f in sim.flips: f.on = false
func _apply(sound := true) -> void:
	for i in 2:
		var on: bool = keys[i] or touches.values().has(i)
		if on != sim.flips[i].on:
			for f in sim.flips: if (f.side > 0) == (i == 0): f.on = on
			if sound: sfx.play("flip" if on else "flop",-5 if on else -12,.04)
			if on:
				sfx.buzz(9,.22); lanes = [lanes[1],lanes[2],lanes[0]] if i==0 else [lanes[2],lanes[0],lanes[1]]
func _fire() -> void:
	if sim.pull > .05:
		var p := sim.pull
		if sim.launch(p): sfx.play("launch",lerpf(-10,-1,p),.03); sfx.buzz(30,.3+.5*p)
	sim.pull = 0
func _input(e: InputEvent) -> void:
	if state != PLAY: return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			if e.position.y < hud_h and wait_t < 0: _pause(); return
			var w := get_viewport().get_visible_rect().size.x
			if e.position.x < w*.5: touches[e.index] = 0
			elif sim.lane_ball() and queue.is_empty() and not touches.values().has(2): touches[e.index] = 2; drag0[e.index] = e.position.y
			else: touches[e.index] = 1
			_apply()
		elif touches.has(e.index):
			var s: int = touches[e.index]; touches.erase(e.index)
			if s == 2:
				if e.canceled: sim.pull = 0
				else: _fire()
			_apply()
	elif e is InputEventScreenDrag and touches.get(e.index,-1) == 2: sim.pull = clampf((e.position.y-drag0[e.index]-10)/330.0,0,1)
	elif e is InputEventKey and not e.echo:
		if e.keycode in [KEY_LEFT,KEY_A]: keys[0] = e.pressed; _apply()
		elif e.keycode in [KEY_RIGHT,KEY_D]: keys[1] = e.pressed; _apply()
		elif e.keycode == KEY_SPACE:
			key_pull = e.pressed
			if not e.pressed: _fire()
		elif e.keycode == KEY_ESCAPE and e.pressed: _pause()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == PLAY: _pause()
		elif state == PAUSE: _clear_ui(); state = PLAY
		elif state == MENU: get_tree().quit()
		else: _menu()
	elif (w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_APPLICATION_FOCUS_OUT) and state == PLAY and sim and not OS.has_feature("editor"): _pause()

# ---------- frame
func _process(dt: float) -> void:
	dt = minf(dt,.05)
	if state == PLAY:
		if key_pull: sim.pull = minf(1,sim.pull+dt*.9)
		acc += dt*Tuning.TEMPO[tempo]
		while acc >= Tuning.DT: acc -= Tuning.DT; sim.step()
		_events()
		var held := false; var fast := 0.0
		for b in sim.balls:
			if b.p.x > 4.03 and b.p.y > 4.5: held = true
			fast = maxf(fast,b.v.length() if b.h <= 0 else 0.0)
		sfx.rolling(fast)
		if save_armed and not held and not sim.balls.is_empty(): save_armed = false; save_t = float(T.get("save",Tuning.BALL_SAVE))
		if save_t > -Tuning.SAVE_GRACE and save_t != 0.0 and not save_armed: save_t -= dt
		if storm > 0 and not held and not sim.balls.is_empty():
			storm -= dt
			if storm <= 0: _mission_done()
		if combo_t > 0:
			combo_t -= dt
			if combo_t <= 0: combo = 0
		if drop_t > 0:
			drop_t -= dt
			if drop_t <= 0: sim.drop_down = [false,false,false]; sfx.play("flop",-4)
		if post_t > 0 and not held:
			post_t -= dt
			if post_t <= 0: sim.post_on = false; sfx.play("flop",-4)
		if toy_t > 0:
			toy_t -= dt
			if toy_t <= 0: sim.toy_hits = 0; sim.toy_on = true
		if rules and not sim.balls.is_empty() and (not held or sim.balls.size() > 1): rules.tick(dt)
		for i in queue.size(): queue[i] -= dt
		if not queue.is_empty() and queue[0] <= 0 and not held:
			queue.pop_front(); var b := sim.add_ball(Vector2(4.39,17.5)); b.v = Vector2(0,-(randf_range(L.auto[0],L.auto[1]) if L.has("auto") else randf_range(25.3,26.6))*sim.lspd); sfx.play("launch",-5)
		if wait_t > 0:
			wait_t -= dt
			if wait_t <= 0:
				wait_t = -1
				if after == "over": _game_over()
				else: _next_ball()
		hint.visible = state == PLAY and sim.lane_ball() != null and queue.is_empty() and sim.pull < .05; hint.modulate.a = .65+.35*sin(view.clock*4)
	if not quiet: _lights(); view.sync(sim, dt if state != PAUSE else 0.0, shake_on)
	shown = lerpf(shown,score,1-exp(-dt*14)); if absf(shown-score) < 3: shown = score
	l_score.text = fmt(int(shown)); l_mult.text = "×%d"%mult
	for i in dots.size(): dots[i].visible = i < balls_left
	var it: float = l_info.get_meta("t",0.0) - dt; l_info.set_meta("t",it)
	if it < 0 and state == PLAY: l_info.text = _mission_text() if not multiball or rules else "Jackpot: ram det røde mål"
	l_info.add_theme_color_override("font_color",Color("a5f7ec") if it >= 0 else (Color(T.storm_col) if storm > 0 or multiball or factor > 1 else Color("f3d9e4")))
	shake = maxf(0,shake-dt); cam.position = cam0 + (Vector3(randf_range(-1,1),0,randf_range(-1,1))*shake*.14 if shake_on else Vector3.ZERO)
func _lights() -> void:
	var v := view; var c := v.clock
	if state == MENU or state == OVER:
		var i := 0
		for id in v.lamps: v.lamp(id,maxf(0,sin(c*2.2-v.L.lights[i].y*.55))); i += 1
		if rules: rules.attract(); return
		for k in 5: v.target_light(k,.4)
		return
	if rules: rules.lights(); return
	for k in 3:
		v.lamp("lane%d"%k,1.0 if lanes[k] else 0.0)
		var ym := mk == Tables.BANK; v.lamp("tgt%d"%k,1.0 if bank[k] else (1.0 if ym else .3),0.0 if bank[k] else (2.0 if ym else 1.0)); v.target_light(k,.9 if bank[k] else (.5+.4*sin(c*12) if ym else .2))
		var ch := maxf(0,sin(c*7+k*1.1)); var hot := ramp_lit or mk == Tables.RAMP
		v.lamp("ramp%d"%k,ch if hot else .12)
		v.lamp("orbL%d"%k,maxf(0,sin(c*7+k*1.1)) if (mk == Tables.SPIN or mk == Tables.ORBIT and not orb_side[0]) else .12); v.lamp("orbR%d"%k,ch if (mk == Tables.SPIN or mk == Tables.ORBIT and not orb_side[1]) else .12)
	for k in 2: v.lamp("jack%d"%k,1.0 if multiball else .05,2.5 if multiball else 0.0)
	v.target_light(3,(.9+.8*sin(c*14)) if multiball else .15); v.target_light(4,.3); v.lamp("miss",.35)
	v.hot_bumpers = mk == Tables.BUMP or storm > 0; v.hot_holes = mk == Tables.HOLE; sim.hole_rest = Tuning.HOLE_REST_MISSION if mk == Tables.HOLE else Tuning.HOLE_REST
	for k in 5: v.lamp("star%d"%k,1.0 if stars[k] else (.75 if mk == Tables.STAR else .1),0.0 if stars[k] or mk != Tables.STAR else 1.5)
	for k in 3: v.lamp("drop%d"%k,1.0 if sim.drop_down[k] else (.9 if mk == Tables.DROP else .1),0.0 if sim.drop_down[k] or mk != Tables.DROP else 2.0)
	for k in 9: v.lamp("mult%d"%k,1.0 if k <= m_done else 0.0,1.0 if k == m_done else 0.0)
	v.lamp("core",.25+.75*core/25.0); v.lamp("save",1.0 if save_t>0 or save_armed else 0.0,0.0 if save_armed or save_t>3 else 3.0)
	v.lamp("inL",.35); v.lamp("inR",.35); v.lamp("outL",1.0 if sim.kick_on[0] else 0.0); v.lamp("outR",1.0 if sim.kick_on[1] else 0.0)
