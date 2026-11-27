extends Node
## Look tool for the rock feel pass (27/11/2026). Saves PNG frames into docs/quality/after/rocks/:
##   stages_<size>.png  SMALL / MEDIUM / LARGE rocks (rows) at crack stage 0..3 (columns),
##                      plus a stage-beat frame (jolt + chips + dust, ship below)
##   break_<size>.png   a MEDIUM and a LARGE break at 0.04 / 0.12 / 0.25 / 0.45 s
##   field_<size>.png   rocks at game spacing over the real background colour, mixed stages
## Needs a window; sizes are exact because the window is made borderless at runtime (qshot_run.gd).
## Run: godot --path . res://scenes/tools/quality/QRockView.tscn -- [--qv=small|tall] [--qv_out=/abs/dir]

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796)}
const OUT := "res://docs/quality/after/rocks"

var _size_name := "small"
var _out := ""
var _layer: Node2D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			_size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--qv_out="):
			_out = a.trim_prefix("--qv_out=")
	if _out == "":
		_out = ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(_out)
	SbKit.motion_override = 1.0
	GameState.current_level = 12
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _window() -> void:
	var want: Vector2i = SIZES.get(_size_name, SIZES["small"])
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			return


func _snap(name: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path: String = _out.path_join("%s_%s.png" % [name, _size_name])
	img.save_png(path)
	print("QROCK saved ", path, " ", img.get_size())


func _fresh_layer() -> void:
	if _layer != null:
		_layer.free()
	_layer = Node2D.new()
	add_child(_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.035, 0.08)
	bg.size = Vector2(2000, 3000)
	bg.position = Vector2(-500, -500)
	_layer.add_child(bg)
	var stars := Starry.new()
	_layer.add_child(stars)


func _rock(sz: int, pos: Vector2, stage: int, rot: float) -> Asteroid:
	var r := Asteroid.new()
	r.size = sz
	r.drift = Vector2.ZERO
	r.position = pos
	_layer.add_child(r)
	r.set_process(false)
	r.rotation = rot
	r.max_hp = 100
	var hp_for: Array = [100, 70, 45, 20]
	r.hp = hp_for[stage]
	r._crack_stage = Asteroid.crack_stage_for(r.hp, r.max_hp)
	r.queue_redraw()
	return r


func _label(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 26)
	l.modulate = Color(1, 1, 1, 0.75)
	_layer.add_child(l)


func _run() -> void:
	seed(12345)   # same rocks every capture (global RNG: this tool runs no game)
	await _window()
	# --- stages sheet ---
	_fresh_layer()
	var xs: Array = [110.0, 300.0, 490.0, 680.0]
	var ys: Array = [200.0, 470.0, 800.0]
	for c in 4:
		_label("stage %d" % c, Vector2(xs[c] - 50.0, 60.0))
	for row in 3:
		for c in 4:
			_rock(row, Vector2(xs[c], ys[row]), c, 0.3 + 0.9 * row + 0.4 * c)
	_label("stage beat: jolt + chips + dust (ship below)", Vector2(40.0, 1010.0))
	var ship := Node2D.new()
	ship.add_to_group(&"player")
	ship.position = Vector2(408.0, 1500.0)
	_layer.add_child(ship)
	var beats: Array = []
	for row in 3:
		var b := _rock(row, Vector2(150.0 + 250.0 * row, 1200.0), 1, 1.1 * row)
		b.hp = 49
		beats.append(b)
	await _frames(1)
	for b in beats:
		b._stage_beat(Time.get_ticks_msec())
		b._crack_stage = 2
		b.set_process(true)
		b.spin_speed = 0.0
	await _frames(4)
	await _snap("stages")
	# --- break strip ---
	_fresh_layer()
	var times: Array = [0.04, 0.12, 0.25, 0.45]
	for c in 4:
		_label("%.2f s" % times[c], Vector2(xs[c] - 40.0, 60.0))
	for row in 2:
		var sz: int = [Asteroid.Size.MEDIUM, Asteroid.Size.LARGE][row]
		for c in 4:
			var src := _rock(sz, Vector2(xs[c], 330.0 + 520.0 * row), 3, 0.5 + c)
			var burst := EnemyExplosion.new()
			burst.position = src.position
			burst.burst_radius = src.radius * 0.95
			burst.sound = &"none"
			burst.spark_count = 12 + int(src.radius / 4.0)
			burst.debris_count = 8 + int(src.radius / 8.0)
			burst.smoke_count = 6 + int(src.radius / 10.0)
			burst.base_color = src._rock_color
			burst.chunk_count = Asteroid.BREAK_CHUNKS[sz]
			burst.chunk_outline = src._shape_pts
			burst.chunk_rotation = src.rotation
			src.free()
			_layer.add_child(burst)
			burst.set_process(false)
			burst._time = times[c] * burst.lifetime / 0.7
			burst.queue_redraw()
	_label("MEDIUM", Vector2(20.0, 140.0))
	_label("LARGE", Vector2(20.0, 660.0))
	await _snap("break")
	# --- field: game spacing, mixed stages ---
	_fresh_layer()
	var spots: Array = [[0, 120, 260, 0], [1, 330, 200, 1], [2, 600, 330, 2], [0, 700, 620, 3], [1, 200, 640, 3],
		[2, 420, 900, 1], [0, 150, 1020, 2], [1, 680, 1080, 2], [2, 250, 1300, 3], [0, 560, 1350, 1]]
	for s in spots:
		_rock(int(s[0]), Vector2(float(s[1]), float(s[2])), int(s[3]), float(s[1]) * 0.01)
	await _snap("field")
	SbKit.motion_override = -1.0
	get_tree().quit(0)


## A few fixed stars so the sheet reads like the game's background.
class Starry extends Node2D:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 160:
			var p := Vector2(rng.randf_range(0, 816), rng.randf_range(0, 1452))
			draw_circle(p, rng.randf_range(0.6, 1.8), Color(1, 1, 1, rng.randf_range(0.2, 0.7)))
