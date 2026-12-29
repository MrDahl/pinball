class_name ArenaView
extends TableView
## View for the arena tables: the shared parts come from TableView, the rest is built by the table's rules.
var rules: ArenaRules
func _elements(_two: StandardMaterial3D) -> void: mi("props",painted)
func _sync_elements(_sim: Sim, dt: float) -> void: if rules: rules.draw(dt)
func target_light(_i: int, _v: float) -> void: pass
## Unlit, self-coloured material for neon and energy.
func neon(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; return m
func glass(c: Color, a := .25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(c,a); m.roughness = .1; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = .35; m.cull_mode = BaseMaterial3D.CULL_BACK; return m
