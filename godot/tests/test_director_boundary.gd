extends RefCounted
## The scheduling boundary must include the static-field movement slow that
## EnemyBase._countdown applies; otherwise one frame splits into ~17 ticks.

const Rules = preload("res://scripts/core/snake_rules.gd")
const Director = preload("res://scripts/enemies/enemy_director.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _case: String = ""


func run() -> Dictionary:
	for method in ["test_static_slow_boundary_is_reached_in_one_slice", "test_unslowed_boundary_is_unchanged"]:
		_case = method
		var before: int = _failures.size()
		call(method)
		if before == _failures.size(): _passed += 1
	return {"passed": _passed, "failures": _failures.duplicate()}


func _expect(ok: bool, detail: String) -> void:
	if not ok: _failures.append("Director boundary / %s: %s" % [_case, detail])


func _beetle(slow: float):
	var rules = Rules.new(40, 20, 4)
	rules.start_round()
	var director = Director.new(4)
	director.start_round(2, rules) # Round 2: two beetles.
	if director.actors.is_empty(): return []
	while director.actors.size() > 1: director.actors.pop_back()
	var actor = director.actors[0]
	actor._activate(rules)
	# Real static-field path: a large radius covers the beetle, multiplier = 1 - slow.
	director.configure_extended(rules, 40.0 if slow < 1.0 else 0.0, 1.0 - slow, [], 0.0, [], false)
	return [director, actor, rules]


func test_static_slow_boundary_is_reached_in_one_slice() -> void:
	var setup: Array = _beetle(0.6)
	_expect(not setup.is_empty(), "Fixture: round 2 creates a beetle.")
	if setup.is_empty(): return
	var director = setup[0]
	var actor = setup[1]
	_expect(actor.phase == "active" and actor.phase_left > 0.0, "Fixture: an active beetle with a running move clock.")
	var boundary: float = director.next_update_boundary()
	_expect(is_equal_approx(boundary, actor.phase_left / 0.6), "Boundary includes the 0.6 slow (%.6f vs %.6f)." % [boundary, actor.phase_left / 0.6])
	var cell: Vector2i = actor.cell
	var slices := 0
	while actor.cell == cell and slices < 30:
		director.advance_time(maxf(0.000000001, director.next_update_boundary()), setup[2])
		slices += 1
	_expect(slices == 1, "The slowed step completes in one slice (took %d)." % slices)


func test_unslowed_boundary_is_unchanged() -> void:
	var setup: Array = _beetle(1.0)
	_expect(not setup.is_empty(), "Fixture: round 2 creates a beetle.")
	if setup.is_empty(): return
	_expect(is_equal_approx(setup[0].next_update_boundary(), setup[1].phase_left), "Without slow the boundary is the plain phase clock.")
