extends Node2D
class_name ScorePopup
## Floating "+N" number that drifts upward and fades. Spawned by Enemy on death
## for arcade-y kill feedback. Self-destructs when its lifetime expires.

@export var amount: int = 0
@export var lifetime: float = 0.9
@export var rise: float = 60.0  ## Pixels it floats up over its lifetime
@export var text_color: Color = Color(1, 1, 1)
## Set to show words ("x5 GREAT!") instead of "+amount".
var text: String = ""
## 0 = pick the size from the amount.
var font_size: int = 0

var _label: Label
var _age: float = 0.0
var _start_pos: Vector2
var _tilt: float = 0.0       ## each popup leans a little, a different way every time
var _drift_x: float = 0.0    ## and wanders sideways as it rises


func _ready() -> void:
	_start_pos = position
	_label = Label.new()
	_tilt = randf_range(-0.13, 0.13)
	_drift_x = randf_range(-22.0, 22.0)
	rise *= randf_range(0.85, 1.3)
	_label.text = text if text != "" else "+%d" % amount
	_label.add_theme_font_size_override("font_size", font_size if font_size > 0 else _font_size_for_amount())
	_label.add_theme_color_override("font_color", text_color if text != "" or text_color != Color(1, 1, 1) else _color_for_amount())
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 4)
	# Center the label on this node by sizing it and offsetting half its width.
	_label.size = Vector2(360, 52)
	_label.position = Vector2(-180, -26)
	_label.pivot_offset = Vector2(180, 26)
	_label.rotation = _tilt
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)


func _process(delta: float) -> void:
	_age += delta
	var k: float = _age / lifetime
	if k >= 1.0:
		queue_free()
		return
	# Ease-out rise: fast at first, slows toward the top
	var ease_k: float = 1.0 - pow(1.0 - k, 2.0)
	position.y = _start_pos.y - rise * ease_k
	position.x = _start_pos.x + _drift_x * ease_k
	# Hold full alpha for the first 60%, then fade
	var a: float = 1.0 if k < 0.6 else (1.0 - (k - 0.6) / 0.4)
	if _label != null:
		_label.modulate = Color(1, 1, 1, a)
		# Pop: starts small, shoots past full size, settles (a back-ease by hand)
		var p: float = clamp(_age / 0.2, 0.0, 1.0)
		var s: float = 1.0 + 0.55 * sin(p * PI) * (1.0 - p * 0.35) if p < 1.0 else 1.0
		s *= 0.55 + 0.45 * clamp(_age / 0.05, 0.0, 1.0)
		_label.scale = Vector2(s, s)


## Small kills print white, good ones yellow, big ones gold.
func _color_for_amount() -> Color:
	if amount >= 60:
		return Color(1.0, 0.72, 0.2)
	elif amount >= 25:
		return Color(1.0, 0.93, 0.45)
	return Color(1, 1, 1)


## Bigger numbers print bigger so a tank kill feels chunkier than a grunt.
func _font_size_for_amount() -> int:
	if amount >= 60:
		return 36
	elif amount >= 25:
		return 30
	return 24
