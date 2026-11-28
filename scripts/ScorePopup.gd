extends Node2D
class_name ScorePopup
## Floating "+N" number that drifts upward and fades. Spawned by Enemy on death
## for arcade-y kill feedback. Self-destructs when its lifetime expires.
## 27/11 screen pass (Q-011, Q-050): kit font (upright zero) at the readable
## floor; coin popups carry a drawn coin and the money colour, so they never
## look like score; at most MAX_ALIVE of each kind on screen and MAX_PER_SEC
## new ones a second (extras are simply not shown); never inside the HUD band
## at the top (hud_bottom, set by Main).

@export var amount: int = 0
@export var lifetime: float = 0.9
@export var rise: float = 60.0  ## Pixels it floats up over its lifetime
@export var text_color: Color = Color(1, 1, 1)
## Set to show words ("x5 GREAT!") instead of "+amount".
var text: String = ""
## 0 = pick the size from the amount.
var font_size: int = 0
## "score" (plain +N), "coin" (coin icon, money colour) or "word" (callouts,
## pickup words: never capped).
var kind: String = ""

## Canvas y under the HUD columns; popups start below it. 0 = no HUD.
static var hud_bottom: float = 0.0
## Display round 2 (28/11): kids read every "+10" as coins while the coin counter stayed 0 (panel B, frames
## 55 to 63). A score popup is now always the score's white (never gold) and, after its pop, flies into
## SCORE; a coin popup carries the coin and the money colour and flies into the coin counter. (A star icon was
## tried first: the reviewer's kids read it as a coin, because the painted coin has a star on it.) Canvas points set by Main
## (INF = no HUD: the old rise and fade). Amounts and caps are unchanged; no random draw is added.
static var score_target: Vector2 = Vector2.INF
static var coin_target: Vector2 = Vector2.INF
## Share of the lifetime spent popping and rising before the flight starts.
const FLY_FROM: float = 0.4
const FLY_END_SCALE: float = 0.55
const MAX_ALIVE: int = 4
const MAX_PER_SEC: int = 6
const HUD_GAP: float = 24.0
static var _alive: Dictionary = {}      # kind -> Array[WeakRef]
static var _recent: Dictionary = {}     # kind -> Array[int] (msec)

var _label: Label
var _age: float = 0.0
var _start_pos: Vector2
var _tilt: float = 0.0       ## each popup leans a little, a different way every time
var _drift_x: float = 0.0    ## and wanders sideways as it rises
var _coin: Control = null
var _fly_target: Vector2 = Vector2.INF
var _fly_from: Vector2 = Vector2.ZERO
var _fly_started: bool = false


func _ready() -> void:
	if kind == "":
		kind = "score" if text == "" else "word"
	if kind != "word":
		if not _admit(kind):
			visible = false
			queue_free()
			return
		(_alive[kind] as Array).append(weakref(self))
		(_recent[kind] as Array).append(Time.get_ticks_msec())
	_tilt = randf_range(-0.13, 0.13)
	_drift_x = randf_range(-22.0, 22.0)
	rise *= randf_range(0.85, 1.3)
	# Keep the whole flight under the HUD band (money, hearts, score).
	if hud_bottom > 0.0:
		var screen_y: float = get_global_transform_with_canvas().origin.y
		var lowest_ok: float = hud_bottom + HUD_GAP + rise + 26.0
		if screen_y < lowest_ok:
			position.y += lowest_ok - screen_y
	_start_pos = position
	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.text = text if text != "" else "+%d" % amount
	var px: int = font_size if font_size > 0 else _font_size_for_amount()
	px = maxi(SbTheme.SMALL, px)
	var col: Color = text_color if text != "" or text_color != Color(1, 1, 1) else _color_for_amount()
	if kind == "coin":
		col = SbTheme.MONEY
	elif kind == "score":
		col = SbTheme.TEXT		# the score's own colour (the HUD SCORE is white)
	_label.add_theme_font_override(&"font", SbTheme.strong_font())
	_label.add_theme_font_size_override(&"font_size", px)
	_label.add_theme_color_override(&"font_color", col)
	_label.add_theme_color_override(&"font_outline_color", SbTheme.OUTLINE)
	_label.add_theme_constant_override(&"outline_size", SbTheme.TEXT_OUTLINE)
	# Center the label on this node by sizing it and offsetting half its width.
	var w: float = 520.0
	_label.size = Vector2(w, px * 1.6)
	_label.position = Vector2(-w * 0.5, -px * 0.8)
	_label.pivot_offset = Vector2(w * 0.5, px * 0.8)
	_label.rotation = _tilt
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)
	if kind == "coin":
		# A coin left of the number: money never reads as score (Q-050).
		var tw: float = SbTheme.strong_font().get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var cs: float = maxf(px * 1.1, 32.0)		# big enough for the painted coin (SbTheme.PAINTED_MIN_PX)
		_coin = SbKit.icon("coin", cs)
		_label.add_child(_coin)
		_coin.size = Vector2(cs, cs)
		_coin.position = Vector2(w * 0.5 - tw * 0.5 - cs - 6.0, px * 0.8 - cs * 0.5)
		_coin.name = "CoinIcon"
	if SbKit.motion_scale() > 0.0:
		if kind == "score":
			_fly_target = score_target
		elif kind == "coin":
			_fly_target = coin_target


## Room for one more popup of `k`? Records it when yes.
static func _admit(k: String) -> bool:
	var now: int = Time.get_ticks_msec()
	var alive: Array = _alive.get(k, [])
	var keep: Array = []
	for wr in alive:
		var n: Variant = (wr as WeakRef).get_ref()
		if n != null and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			keep.append(wr)
	var rec: Array = _recent.get(k, [])
	var rkeep: Array = []
	for t in rec:
		if now - int(t) < 1000:
			rkeep.append(t)
	_recent[k] = rkeep
	_alive[k] = keep
	if keep.size() >= MAX_ALIVE or rkeep.size() >= MAX_PER_SEC:
		return false
	return true


func _process(delta: float) -> void:
	if _label == null:
		return
	_age += delta
	var k: float = _age / lifetime
	if k >= 1.0:
		queue_free()
		return
	if _fly_target != Vector2.INF and k >= FLY_FROM:
		_fly(k)
		return
	# Ease-out rise: fast at first, slows toward the top
	var ease_k: float = 1.0 - pow(1.0 - k, 2.0)
	position.y = _start_pos.y - rise * ease_k
	position.x = _start_pos.x + _drift_x * ease_k
	# Hold full alpha for the first 60%, then fade
	var a: float = 1.0 if k < 0.6 else (1.0 - (k - 0.6) / 0.4)
	if _fly_target != Vector2.INF:
		a = 1.0
	_label.modulate = Color(1, 1, 1, a)
	# Pop: starts small, shoots past full size, settles (a back-ease by hand)
	var p: float = clamp(_age / 0.2, 0.0, 1.0)
	var s: float = 1.0 + 0.55 * sin(p * PI) * (1.0 - p * 0.35) if p < 1.0 else 1.0
	s *= 0.55 + 0.45 * clamp(_age / 0.05, 0.0, 1.0)
	_label.scale = Vector2(s, s)


## Second part of a score or coin popup's life: it flies into its counter (ease in), shrinks and fades as it
## arrives. The target is a canvas point; the popup lives on the play field, so it is converted every frame.
func _fly(k: float) -> void:
	if not _fly_started:
		_fly_started = true
		_fly_from = get_global_transform_with_canvas().origin
		_label.scale = Vector2.ONE
	var u: float = clampf((k - FLY_FROM) / (1.0 - FLY_FROM), 0.0, 1.0)
	var e: float = u * u
	var at: Vector2 = _fly_from.lerp(_fly_target, e)
	var parent_xf: Transform2D = (get_parent() as CanvasItem).get_global_transform_with_canvas() if get_parent() is CanvasItem else Transform2D.IDENTITY
	position = parent_xf.affine_inverse() * at
	var sc: float = lerpf(1.0, FLY_END_SCALE, e)
	_label.scale = Vector2(sc, sc)
	_label.modulate = Color(1, 1, 1, 1.0 if u < 0.7 else 1.0 - (u - 0.7) / 0.3)


## Where the popup is on the canvas now (tests).
func canvas_pos() -> Vector2:
	return get_global_transform_with_canvas().origin


## Score is white; big kills yellow. Never the money colour (coins have it).
func _color_for_amount() -> Color:
	if amount >= 60:
		return SbTheme.PRIMARY
	return SbTheme.TEXT


## Bigger numbers print bigger so a tank kill feels chunkier than a grunt.
func _font_size_for_amount() -> int:
	if amount >= 60:
		return SbTheme.HEADING
	elif amount >= 25:
		return SbTheme.BODY
	return SbTheme.SMALL
