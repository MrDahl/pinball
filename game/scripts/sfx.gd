class_name Sfx
extends Node
var pool: Array[AudioStreamPlayer] = []; var st := {}; var roll: AudioStreamPlayer
var sound := true; var haptic := true; var last_v := 0; var nxt := 0; var last := {}
func _ready() -> void:
	for n in ["flip","flop","bump","mini","sling","target","lane","wall","ramp","orbit","launch","bonus","multi","jackpot","drain","over","save","spin","drop","hole","eject","star","ufo","radio","landed","crash","brick","power","zap","clank","boss","boom","croak","splash","wood","season","chirp","pick","cart","dusk","dawn","forge","core"]:
		st[n] = load("res://assets/common/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	roll = AudioStreamPlayer.new(); add_child(roll)
	var r: AudioStreamWAV = load("res://assets/common/roll.wav"); r.loop_mode = AudioStreamWAV.LOOP_FORWARD
	r.loop_begin = 0; r.loop_end = int(r.get_length()*r.mix_rate) - 8; roll.stream = r; roll.volume_db = -80
func play(n: String, db := 0.0, pv := .05, tune := 1.0) -> void:
	if not sound: return
	var now := Time.get_ticks_msec()
	if now - int(last.get(n,-999)) < 35: return
	last[n] = now
	var p := pool[nxt]; nxt = (nxt+1) % pool.size()
	p.stream = st[n]; p.volume_db = db; p.pitch_scale = randf_range(1-pv,1+pv)*tune; p.play()
func rolling(speed: float) -> void:
	if not sound or speed < .5:
		if roll.playing: roll.stop()
		return
	if not roll.playing: roll.play()
	roll.volume_db = lerpf(-38,-15,clampf(speed/26.0,0,1)); roll.pitch_scale = lerpf(.7,1.7,clampf(speed/30.0,0,1))
func buzz(ms: int, amp: float, force := false) -> void:
	if not haptic: return
	var now := Time.get_ticks_msec()
	if now - last_v < 60 and not force: return
	last_v = now; Input.vibrate_handheld(ms, amp)
