extends "res://scripts/presentation/enemy_view.gd"
## Opt-in benchmark observer; no normal scene uses this script.
var draw_costs: Array[float] = []
func _draw() -> void:
	var begin: int = Time.get_ticks_usec()
	super._draw()
	draw_costs.append((Time.get_ticks_usec()-begin)/1000.0)
