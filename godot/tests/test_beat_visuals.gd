extends RefCounted
## Presentation-only contracts: same topology, model state and hitboxes.
const Board = preload("res://scripts/presentation/board_view.gd")
const Enemy = preload("res://scripts/presentation/enemy_view.gd")
const Extended = preload("res://scripts/presentation/extended_ability_art.gd")
const Shield = preload("res://scripts/presentation/ability_art.gd")
const Galactic = preload("res://scripts/presentation/galactic_art.gd")
const Worm = preload("res://scripts/presentation/machine_worm_art.gd")
const Hydra = preload("res://scripts/presentation/chaos_hydra_art.gd")
const Catalog = preload("res://scripts/data/enemy_appearance_catalog.gd")
const WormTests = preload("res://tests/test_machine_worm_art.gd")
const HydraTests = preload("res://tests/test_chaos_hydra_art.gd")
var _passed: int = 0
var _failures: Array[String] = []

class Recorder extends RefCounted:
	var _extended_flame_mesh: ArrayMesh
	var geometry: Array = []
	var light: float = 0.0
	var textured_draws: int = 0
	func tint(color: Color) -> void: light += (color.r+color.g+color.b)*color.a
	func draw_circle(at, radius, color, filled=true, sides=-1, antialiased=false):
		geometry.append(["circle",at,radius,filled,sides,antialiased]);tint(color)
	func draw_arc(at,radius,from,to,points,color,width=1.0,antialiased=false):
		geometry.append(["arc",at,radius,from,to,points,width,antialiased]);tint(color)
	func draw_line(from,to,color,width=1.0,antialiased=false):
		geometry.append(["line",from,to,width,antialiased]);tint(color)
	func draw_multiline(points,color,width=1.0,antialiased=false):
		geometry.append(["multiline", points.duplicate(), width, antialiased])
		tint(color)
	func draw_polyline(points,color,width=1.0,antialiased=false):
		geometry.append(["polyline",points.duplicate(),width,antialiased]);tint(color)
	func draw_polygon(points, colors):
		geometry.append(["polygon",points.duplicate()])
		for color in colors: tint(color)
	func draw_colored_polygon(points,color):
		geometry.append(["polygon",points.duplicate()]);tint(color)
	func draw_rect(rect,color,filled=true,width=-1.0,antialiased=false):
		geometry.append(["rect",rect,filled,width,antialiased]);tint(color)
	func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool = false,
			modulate: Color = Color(1, 1, 1, 1), transpose: bool = false) -> void:
		geometry.append(["texture", texture, rect, tile, transpose])
		textured_draws += 1
		tint(modulate)
	func draw_texture_rect_region(texture, rect, source, modulate=Color.WHITE, transpose=false):
		geometry.append(["atlas",texture,rect,source,transpose])
		textured_draws += 1
		tint(modulate)
	func draw_set_transform(at,angle=0.0,scale=Vector2.ONE):
		geometry.append(["transform",at,angle,scale])
	func draw_mesh(_mesh,_texture): pass

func check(ok: bool, message: String) -> void:
	if ok: _passed += 1
	else: _failures.append("Beat visuals: "+message)

func run(_tree: SceneTree) -> Dictionary:
	test_central_snapshot_lifecycle()
	test_fire_mesh_and_natural_motion()
	test_subtle_halos_without_extra_draws()
	test_boss_poses_and_hazards_unchanged()
	return {"passed":_passed,"failures":_failures}

func test_central_snapshot_lifecycle() -> void:
	var board = Board.new()
	board.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0})
	check(board.rhythm_accent()==Vector2.ONE,"audio snapshot gives full first-beat accent")
	board.set_animations_paused(true)
	board.set_rhythm_state({"active":true,"pulse":0.1,"downbeat":0.0})
	check(board.rhythm_accent()==Vector2.ONE,"paused board retains the exact last visible beat")
	board.set_animations_paused(false)
	board.set_rhythm_state({"active":true,"pulse":0.1,"downbeat":0.0})
	check(board.rhythm_accent().is_equal_approx(Vector2(.1,0)),"resume uses fresh audio phase without catch-up tween")
	for world in Board.RHYTHM_WORLD_STRENGTH:
		board.background_id = world
		board.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0})
		check(board.rhythm_accent().x>0 and board.rhythm_accent().x<=1,"bounded authored strength in "+world)
	board.skin_effects_enabled = false
	check(board.rhythm_accent()==Vector2.ZERO,"existing skin-effect switch also disables added halo accents")
	board.skin_effects_enabled = true
	board.set_rhythm_state({"active":true,"pulse":NAN,"downbeat":INF})
	check(board.rhythm_accent()==Vector2.ZERO,"malformed scalar values cannot reach drawing")
	board.set_rhythm_state({})
	check(board.rhythm_accent()==Vector2.ZERO,"disabled/no-music snapshot restores original visual state")
	board.free()

func test_fire_mesh_and_natural_motion() -> void:
	var off: Vector2 = Extended.flame_accent(5,Vector2.ZERO)
	var beat: Vector2 = Extended.flame_accent(5,Vector2(1,0))
	var bar: Vector2 = Extended.flame_accent(5,Vector2.ONE)
	check(off==Vector2(1,0) and beat.x>1 and bar.x>beat.x,"each beat grows fire and first beat is stronger")
	check(bar.x<=1.18 and bar.y<=1,"fire size/brightness modulation is bounded")
	check(Extended.flame_accent(480,Vector2.ONE).x<bar.x,"dense fire field softens decoration without removing flames")
	for count in [1,60,480]:
		var state: Dictionary = {"flames":[]}
		for index in range(count): state.flames.append({"cell":Vector2i(index%24,index/24),"remaining":1.5})
		var original: Dictionary = state.duplicate(true)
		var a = Recorder.new();var b = Recorder.new();var c = Recorder.new()
		var events: Array[Dictionary] = []
		Extended.draw(a,state,Vector2(100,100),PackedVector2Array(),.2,events,Vector2.ZERO)
		Extended.draw(b,state,Vector2(100,100),PackedVector2Array(),.2,events,Vector2.ONE)
		Extended.draw(c,state,Vector2(100,100),PackedVector2Array(),.31,events,Vector2.ZERO)
		var aa: Array = a._extended_flame_mesh.surface_get_arrays(0)
		var ba: Array = b._extended_flame_mesh.surface_get_arrays(0)
		var ca: Array = c._extended_flame_mesh.surface_get_arrays(0)
		check(aa[Mesh.ARRAY_VERTEX].size()==count*9 and ba[Mesh.ARRAY_VERTEX].size()==count*9,"identical triangle budget for %d flames"%count)
		check(aa[Mesh.ARRAY_VERTEX]!=ba[Mesh.ARRAY_VERTEX],"beat changes flame tips for %d flames"%count)
		check(aa[Mesh.ARRAY_VERTEX]!=ca[Mesh.ARRAY_VERTEX],"natural flame motion remains between beats for %d flames"%count)
		var energy_a: float = 0;var energy_b: float = 0
		for color in aa[Mesh.ARRAY_COLOR]: energy_a+=(color.r+color.g+color.b)*color.a
		for color in ba[Mesh.ARRAY_COLOR]: energy_b+=(color.r+color.g+color.b)*color.a
		check(energy_b>energy_a,"beat increases flame light for %d flames"%count)
		check(state==original,"no flame lifetime/cell/status mutation for %d flames"%count)

func test_subtle_halos_without_extra_draws() -> void:
	var events: Array[Dictionary] = []
	var state: Dictionary = {"shield_charges":1}
	var a = Recorder.new();var b = Recorder.new()
	Shield.draw(a,Vector2(100,100),state,events,.2,Vector2.ZERO)
	Shield.draw(b,Vector2(100,100),state,events,.2,Vector2.ONE)
	check(a.geometry.size()==b.geometry.size() and b.light>a.light,"shield light accent adds no draw calls")
	a = Recorder.new();b = Recorder.new()
	Galactic.head(a,Vector2(100,100),true,{},events,.2,Vector2.ZERO)
	Galactic.head(b,Vector2(100,100),true,{},events,.2,Vector2.ONE)
	check(a.geometry.size()==b.geometry.size() and b.light>a.light,"cosmic ring accent stays inside existing fixed primitive budget")
	a = Recorder.new();b = Recorder.new()
	state={"static_radius":3,"black_hole":true}
	var original: Dictionary = state.duplicate(true)
	Extended.draw(a,state,Vector2(100,100),PackedVector2Array(),.2,events,Vector2.ZERO)
	Extended.draw(b,state,Vector2(100,100),PackedVector2Array(),.2,events,Vector2.ONE)
	check(a.geometry.size()==b.geometry.size() and b.light>a.light,"static and black-hole accents retain existing draw count")
	check(a._extended_flame_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==b._extended_flame_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size(),"black-hole swirl topology does not grow on bass accents")
	check(state==original,"static field and black hole effect configuration stays unchanged")

func test_boss_poses_and_hazards_unchanged() -> void:
	var worm_fixture = WormTests.new()
	var hydra_fixture = HydraTests.new()
	for world in Board.RHYTHM_WORLD_STRENGTH:
		for entry in [["machine_worm",Worm,worm_fixture.fixture()],["chaos_hydra",Hydra,hydra_fixture.fixture()]]:
			var id: String = entry[0];var art = entry[1];var state: Dictionary = entry[2]
			var original: Dictionary = state.duplicate(true)
			var view = Enemy.new()
			view.present(state,world)
			var before: Array[Dictionary] = view.geometry_snapshot()
			view.set_rhythm_state({"active":true,"pulse":1.0,"downbeat":1.0})
			check(view.geometry_snapshot()==before and state==original,"beat leaves complete boss/attack geometry unchanged: "+id+"/"+world)
			var a = Recorder.new();var b = Recorder.new()
			var appearance: Dictionary = Catalog.appearance(id,world)
			var regions: Array[Dictionary] = art.geometry(state)
			if id == "machine_worm":
				art.draw_boss(a,state,appearance,.2,regions,60.0,0.0,PackedVector2Array())
				art.draw_boss(b,state,appearance,.2,regions,60.0,1.0,PackedVector2Array())
			else:
				art.draw_boss(a,state,appearance,.2,regions,60.0,0.0)
				art.draw_boss(b,state,appearance,.2,regions,60.0,1.0)
			check(a.geometry==b.geometry and b.light>a.light,"only luminous boss colours react, not silhouette or warnings: "+id+"/"+world)
			check(a.textured_draws > 0 and a.textured_draws == b.textured_draws,
				"comic boss textures are recorded consistently: "+id+"/"+world)
			var strength: float = view._rhythm_strength
			view.set_animations_paused(true)
			view.set_rhythm_state({"active":true,"pulse":0.0,"downbeat":0.0})
			check(view._rhythm_strength==strength,"boss pulse freezes with existing visual pause: "+id+"/"+world)
			view.set_rhythm_state({})
			check(view._rhythm_strength==0.0,"disabled rhythm removes boss accents: "+id+"/"+world)
			view.free()
