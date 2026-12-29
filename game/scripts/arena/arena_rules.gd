class_name ArenaRules
extends RefCounted
## Base class for tables with their own game. One instance per loaded table.
## `g` is the main scene: score, balls, sounds, messages. `sim` is the physics, `v` the view.
var g; var sim: ArenaSim; var v: ArenaView; var L: Dictionary; var T: Dictionary
func init(main) -> void: g = main; sim = main.sim; v = main.view; L = main.L; T = main.T; v.rules = self; setup()
func setup() -> void: pass                       # create nodes
func gone() -> void: pass                        # the table is being replaced
func start() -> void: pass                       # new game
func ball() -> void: pass                        # new ball
func event(_e: Array) -> void: pass
func tick(_dt: float) -> void: pass              # only while a ball is in play
func draw(_dt: float) -> void: pass
func lights() -> void: pass
func attract() -> void: pass
func text() -> String: return ""
func help() -> Array: return []
func stats() -> String: return ""
func bonus() -> int: return 0
func common_lights() -> void:
	v.lamp("save",1.0 if g.save_t>0 or g.save_armed else 0.0,0.0 if g.save_armed or g.save_t>3 else 3.0)
	v.lamp("outL",1.0 if sim.kick_on[0] else 0.0); v.lamp("outR",1.0 if sim.kick_on[1] else 0.0)
