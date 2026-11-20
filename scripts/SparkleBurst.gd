extends Node2D
class_name SparkleBurst
## A quick ring of bright flecks, for "you got something" moments. Cheap: a few
## lines and dots for a third of a second, then it frees itself. Spawned through
## Juice.sparkle().

var color: Color = Color(1.0, 0.9, 0.4)
var radius: float = 46.0
var count: int = 10
var lifetime: float = 0.36

var _time: float = 0.0
var _dirs: Array[Vector2] = []
var _reach: Array[float] = []
var _spin: float = 0.0


func _ready() -> void:
	z_index = 20
	lifetime *= randf_range(0.85, 1.25)
	_spin = randf_range(-1.5, 1.5)
	var offset: float = randf() * TAU
	for i in count:
		var a: float = offset + TAU * float(i) / float(count) + randf_range(-0.18, 0.18)
		_dirs.append(Vector2(cos(a), sin(a)))
		_reach.append(radius * randf_range(0.6, 1.25))


func _process(delta: float) -> void:
	_time += delta
	if _time >= lifetime:
		queue_free()
		return
	rotation += _spin * delta
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_time / lifetime, 0.0, 1.0)
	var out: float = 1.0 - pow(1.0 - t, 3.0)      # fast out, slow settle
	var a: float = 1.0 - t
	draw_arc(Vector2.ZERO, radius * (0.35 + 0.75 * out), 0.0, TAU, 28, Color(color.r, color.g, color.b, a * 0.55), 2.5 * a + 0.5, true)
	for i in _dirs.size():
		var tip: Vector2 = _dirs[i] * _reach[i] * out
		var tail: Vector2 = _dirs[i] * _reach[i] * maxf(0.0, out - 0.28)
		draw_line(tail, tip, Color(color.r, color.g, color.b, a), 2.0)
		draw_circle(tip, 2.2 * a + 0.6, Color(1, 1, 1, a))
