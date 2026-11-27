extends CanvasLayer
class_name SplashTitle
## Opening title splash (27/11/2026, method of docs/SPLASH.md). Boot puts it on the root after the publisher beat;
## it ends on the start screen's own key art, so there is no cut between splash and menu.
##
## The sting (assets/audio/music/splash_sting.wav, made FIRST by scripts/tools/make_splash_sting.py) sets every
## time below. One clock: `_t` is wall-clock time since the first drawn frame (minus the audio output latency),
## started on the same frame as the sting. Every element is a pure function of `_t`, so a tap, a slow frame or a
## hitch never moves picture and sound apart: after a 300 ms hitch the next frame simply shows second t.
##
## FULL (cold launch, at most once a day), 5.5 s:
##   0.00-1.50  dusk under the clouds; the ship climbs, the cloud deck streams past, it breaks out into night
##   1.50 / 2.00 / 2.50  three hits: a raider slides in from the left, one from the right, a scout from the top,
##              each to the spot it holds in the key art
##   3.00  the chord: the sky cracks around the ship, the SKYBREAKER title drops in and bounces, flash, sparks
##   4.00  Kai slides into her key-art pose; her headset goes "bip-bip"
##   4.45-5.30  the key art fades in over the scene (everything is already where the art has it)
##   5.50  done: Boot opens the start screen under this layer, which then glides to the real logo and fades out
## SHORT (other launches of the same day), 1.5 s: the key art fades in, the title lands on the one chord (0.55 s).
## CALM (reduce motion), 1.0 s: the key art cross-fades in, the title appears on the chord (0.25 s), nothing moves.
## A tap (after SKIP_AFTER_SEC) settles to the end frame in SKIP_SETTLE_SEC and fades the sting out.

signal done		## the end frame is on screen: the start screen may open now

const STING: AudioStream = preload("res://assets/audio/music/splash_sting.wav")
const KEYART: Texture2D = preload("res://assets/sprites/ui/keyart_start.png")
const LOGO: Texture2D = preload("res://assets/sprites/ui/gamelogo.png")
const SHIP: Texture2D = preload("res://assets/sprites/playership.png")
const SHIP_LEFT: Texture2D = preload("res://assets/sprites/playerbankingleft.png")
const SHIP_RIGHT: Texture2D = preload("res://assets/sprites/playerbankingright.png")
const RAIDER: Texture2D = preload("res://assets/sprites/enemy_grunt.png")
const SCOUT: Texture2D = preload("res://assets/sprites/enemy_strafer.png")
const KAI: Texture2D = preload("res://assets/sprites/pilot/kai_full_still.png")

## Beat times of the sting (seconds into the file). Do not change one without the other.
const HIT_SEC: Array[float] = [1.5, 2.0, 2.5]
const CHORD_SEC := 3.0
const KAI_SEC := 4.0
const STING_LEN_SEC := 6.0

const MODE_FULL := "full"
const MODE_SHORT := "short"
const MODE_CALM := "calm"
## Per mode: length on screen, where in the sting file it starts, when the title lands (screen time).
const LENGTH := {"full": 5.5, "short": 1.5, "calm": 1.0}
const STING_FROM := {"full": 0.0, "short": 2.45, "calm": 2.75}
const SETTLE_FROM := {"full": 4.45, "short": 0.0, "calm": 0.0}
const SETTLE_SEC := {"full": 0.85, "short": 0.35, "calm": 0.6}
const FADE_IN_SEC := 0.3
const TITLE_FALL_SEC := 0.3
const SKIP_AFTER_SEC := 0.25
const SKIP_SETTLE_SEC := 0.3
const STING_SKIP_FADE_SEC := 0.25
const HANDOVER_SEC := 0.4
## How long the end frame waits for the start screen to lay itself out before fading anyway.
const LAYOUT_WAIT_SEC := 1.0
## SbPrefs key: the local day ("YYYY-MM-DD") the full splash last played.
const PREF_DAY := "splash_full_day"

## Key art geometry (fractions of the 1080x1920 file; StartScreen's cover fit, KEYART_ANCHOR (0.4, 0.3)).
const ART_SIZE := Vector2(1080, 1920)
const ART_ANCHOR := Vector2(0.4, 0.3)
const LOGO_REGION := Rect2(0, 176, 1024, 672)
## Where each actor sits in the key art: centre (art px), scale (art px per sprite px), sprite box centre, turn.
const SHIP_AT := Vector2(752, 817)
const SHIP_SCALE := 0.562
const SHIP_BOX_CENTRE := Vector2(512.5, 426)
const SHIP_TURN := 0.105
const RAIDER_BOX_CENTRE := Vector2(511, 421.5)
const SCOUT_BOX_CENTRE := Vector2(511.5, 477)
## [texture index (0 raider, 1 scout), art centre, scale, from direction]
const ENEMIES := [
	[0, Vector2(122, 630), 0.122, Vector2(-1, -0.25)],
	[0, Vector2(946, 757), 0.143, Vector2(1, -0.2)],
	[1, Vector2(560, 690), 0.0946, Vector2(0, -1)],
]
## Kai: top-left of kai_full_still in the art (art px) and its scale, fitted to the key art's Kai by image search.
const KAI_AT := Vector2(8, 760)
const KAI_SCALE := 0.78
const ANTENNA_AT := Vector2(500, 882)
const ENGINE_AT := Vector2(745, 1005)

const OUTLINE := Color("#0e1030")
## The cloud deck: where its top settles (screen heights), how far the camera climbs, how thick it is.
const DECK_FINAL_TOP := 0.79
const DECK_TRAVEL := 2.6
const DECK_THICK := 0.75
const NIGHT_TOP := Color("#010d35")
const NIGHT_LOW := Color("#08277e")
const DUSK_TOP := Color("#1d1f5e")
const DUSK_MID := Color("#6b3f8f")
const DUSK_LOW := Color("#ff9b6a")
const CLOUD := Color("#b9c3f2")
const CLOUD_SHADE := Color("#6a7bd0")
const CLOUD_HI := Color("#f4f6ff")
const DUSK_CLOUD := Color("#d9c6ef")
const DUSK_CLOUD_SHADE := Color("#9b84c9")
const CYAN := Color("#35e0ff")
const GOLD := Color("#ffd23f")

## Tests: when >= 0 this is "now" in microseconds instead of the system clock.
static var test_now_usec: int = -1
## Tests: force a mode ("" = choose by the rules).
static var test_mode: String = ""

var mode := MODE_FULL
var is_done := false
## Screen time of the first frame that showed the title landed (tests read it); -1 before.
var landed_at := -1.0
## Screen time of every drawn frame, newest last (tests read it).
var frame_times: PackedFloat64Array = PackedFloat64Array()
var taps := 0

var _view: Control
var _player: AudioStreamPlayer
var _start_usec := -1
var _latency := 0.0
var _t := 0.0
var _skip_at := -1.0
var _done_at := -1.0
var _menu_seen_at := -1.0
var _hand_at := -1.0
var _hand_from_art := Rect2()
var _hand_to_art := Rect2()
var _hand_from_logo := Rect2()
var _hand_to_logo := Rect2()
var _sting_db := 0.0
var _sting_on := false
var _art := Rect2()
var _logo_rect := Rect2()
var _stars: Array = []
var _decks: Array = []
var _puffs: Array = []
var _streaks: Array = []
var _sparks: Array = []
var _cracks: Array = []
var _shake := Vector2.ZERO
var _deck_top: Array = []
var _deck_top2: Array = []
var _deck_under: Array = []
var _glow: GradientTexture2D
var _est_size := Vector2.ZERO
var _est_art := Rect2()
var _est_logo := Rect2()


## Which version plays now: calm with reduce motion, the full one once a day, the short one otherwise.
static func pick_mode(today: String = "") -> String:
	if test_mode != "":
		return test_mode
	if SbKit.motion_scale() <= 0.0:
		return MODE_CALM
	if today == "":
		today = Time.get_date_string_from_system()
	if str(SbPrefs.get_value(PREF_DAY, "")) == today:
		return MODE_SHORT
	return MODE_FULL


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "SplashTitle"
	mode = pick_mode()
	if mode == MODE_FULL:
		SbPrefs.set_value(PREF_DAY, Time.get_date_string_from_system())
	_view = Control.new()
	_view.name = "View"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.modulate.a = 0.0
	_view.draw.connect(_paint)
	add_child(_view)
	_player = AudioStreamPlayer.new()
	_player.name = "Sting"
	_player.bus = &"Music"
	_player.stream = STING
	add_child(_player)
	_seed_scene()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_glow = GradientTexture2D.new()
	_glow.gradient = g
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = 128
	_glow.height = 128


func _now_usec() -> int:
	return test_now_usec if test_now_usec >= 0 else Time.get_ticks_usec()


func _process(_delta: float) -> void:
	if _start_usec < 0:
		# The clock and the sting start on the same frame, the first one this layer draws.
		_start_usec = _now_usec()
		_start_sting()
	_t = maxf(0.0, float(_now_usec() - _start_usec) / 1e6 - _latency)
	frame_times.append(_t)
	_update_sting()
	_update_flow()
	_layout()
	_view.modulate.a = _alpha_in(_t) * _alpha_out()
	if landed_at < 0.0 and _t >= title_land_sec() and _skip_at < 0.0:
		landed_at = _t
	_view.queue_redraw()


## Screen time the title lands in this mode.
func title_land_sec() -> float:
	return CHORD_SEC - float(STING_FROM[mode])


func length_sec() -> float:
	return float(LENGTH[mode])


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if _hand_at >= 0.0 or _menu_seen_at >= 0.0:
		return		# the start screen is live under the fade: its buttons get the taps
	var tap: bool = (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	var key: bool = event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo
	if not tap and not key:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and (event as InputEventMouseButton).device == InputEvent.DEVICE_ID_EMULATION:
		return		# the click the engine makes from a touch: the touch already counted
	if _start_usec < 0 or _t < SKIP_AFTER_SEC or _skip_at >= 0.0 or is_done:
		return
	taps += 1
	_skip_at = _t


func _notification(what: int) -> void:
	# Sent to the background mid-splash: the audio stops with the app, so end now rather than drift.
	if what == NOTIFICATION_APPLICATION_PAUSED and not is_done and _start_usec >= 0:
		if _skip_at < 0.0:
			_skip_at = maxf(0.0, _t - SKIP_SETTLE_SEC)
		_stop_sting()


# ---------------------------------------------------------------- sound

func _start_sting() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	var vol := 1.0
	if am != null:
		vol = float(am.call("get_music_volume"))
		_sting_db = float(am.get("MUSIC_TARGET_DB")) + float(am.call("volume_to_db", vol))
	_latency = clampf(AudioServer.get_output_latency(), 0.0, 0.15) if test_now_usec < 0 else 0.0
	if vol <= 0.001 or STING == null:
		return		# sound off: the clock still runs, nothing is started
	_player.volume_db = _sting_db + _gain_db(0.0)
	_player.play(float(STING_FROM[mode]))
	_sting_on = true


## Sting level in dB at screen time t, on top of the music level: short fade-ins for the versions that start
## mid-file, the fade-out after a skip, and the fade over the last 0.3 s of the short / calm versions.
func _gain_db(t: float) -> float:
	var g := 1.0
	if mode != MODE_FULL:
		g *= clampf(t / 0.06, 0.0, 1.0)
		g *= clampf((length_sec() - t) / 0.3, 0.0, 1.0) if t > length_sec() - 0.3 else 1.0
	if _skip_at >= 0.0:
		g *= clampf(1.0 - (t - _skip_at) / STING_SKIP_FADE_SEC, 0.0, 1.0)
	return linear_to_db(maxf(g, 0.0001))


func _update_sting() -> void:
	if not _sting_on:
		return
	var db := _gain_db(_t)
	if db <= -79.0 and (_skip_at >= 0.0 or _t >= length_sec()):
		_stop_sting()
		return
	_player.volume_db = _sting_db + db


func _stop_sting() -> void:
	_sting_on = false
	if _player != null:
		_player.stop()


## Is the sting still sounding (tests)?
func sting_playing() -> bool:
	return _player != null and _player.playing


# ---------------------------------------------------------------- flow: end frame, hand-over

func _update_flow() -> void:
	if not is_done:
		var end := length_sec() if _skip_at < 0.0 else _skip_at + SKIP_SETTLE_SEC
		if _t >= end:
			is_done = true
			_done_at = _t
			done.emit()
		return
	var menu: Node = get_tree().current_scene
	if _hand_at < 0.0:
		if menu == null or menu.get("art_rect") == null:
			return		# still Boot: wait for the start screen
		if _menu_seen_at < 0.0:
			_menu_seen_at = _t
		var art_ready: bool = (menu.get("art_rect") as Rect2).size.x > 1.0
		var logo := menu.find_child("Logo", true, false) as Control
		var logo_ready: bool = logo != null and logo.size.x > 1.0 and logo.get_global_rect().position.y > -5000.0
		if (art_ready and logo_ready and _t - _menu_seen_at >= 0.1) or _t - _menu_seen_at >= LAYOUT_WAIT_SEC:
			_begin_handover(menu, logo if logo_ready else null)
		return
	if _t - _hand_at >= HANDOVER_SEC:
		_finish()


func _begin_handover(menu: Node, logo: Control) -> void:
	_hand_at = _t
	_hand_from_art = _art
	_hand_from_logo = _logo_rect
	var real_art: Rect2 = menu.get("art_rect") as Rect2
	_hand_to_art = real_art if real_art.size.x > 1.0 else _art
	_hand_to_logo = logo.get_global_rect() if logo != null else _logo_rect
	_stop_sting()
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.call("play_music", am.get("BG_MUSIC"), 1.5)


func _finish() -> void:
	_stop_sting()
	set_process(false)
	set_process_input(false)
	queue_free()


func _alpha_in(t: float) -> float:
	var span := 0.6 if mode == MODE_CALM else FADE_IN_SEC
	return _smooth(t / span)


func _alpha_out() -> float:
	if _hand_at < 0.0:
		return 1.0
	return 1.0 - _smooth((_t - _hand_at - HANDOVER_SEC * 0.35) / (HANDOVER_SEC * 0.65))


# ---------------------------------------------------------------- layout (canvas units)

func _layout() -> void:
	var vs := _view.size
	if _est_size != vs:
		_est_size = vs
		_est_art = _estimate_art(vs)
		_art = _est_art
		_est_logo = _estimate_logo(vs)
	_art = _est_art
	_logo_rect = _est_logo
	if _hand_at >= 0.0:
		var u := _smooth((_t - _hand_at) / (HANDOVER_SEC * 0.6))
		_art = Rect2(_hand_from_art.position.lerp(_hand_to_art.position, u), _hand_from_art.size.lerp(_hand_to_art.size, u))
		_logo_rect = Rect2(_hand_from_logo.position.lerp(_hand_to_logo.position, u), _hand_from_logo.size.lerp(_hand_to_logo.size, u))


## The start screen's layout, worked out the same way it does (StartScreen._layout_art / _place_art_items) from
## what it will show, so the end frame is already where the menu will be. Only a first guess: the hand-over
## reads the real rects and glides to them (a few px on phones; see docs/SPLASH.md).
## Heights of the start screen's kit buttons in English (measured 27/11: text and padding make them taller
## than their 104 / 88 minimum).
const PRIMARY_ROW := 116.0
const OTHER_ROW := 107.0


func _menu_rows() -> Array:
	var rows: Array = []
	var run := bool(GameState.has_active_run)
	if run:
		rows.append(PRIMARY_ROW)
	rows.append(OTHER_ROW if run else PRIMARY_ROW)
	var played: bool = GameState.high_score > 0 or not GameState.last_run.is_empty() or GameState.won_once
	if str(SbPrefs.get_value("menu_stage", "")) == "full" or played or run or bool(SbPrefs.get_value("menu_run_done", false)):
		rows.append(OTHER_ROW)
	if bool(GameState.app_can_quit):
		rows.append(OTHER_ROW)
	return rows


func _estimate_art(vs: Vector2) -> Rect2:
	var k := maxf(vs.x / ART_SIZE.x, vs.y / ART_SIZE.y)
	var sz := ART_SIZE * k
	var pos := (vs - sz) * ART_ANCHOR
	var ins := SbKit.safe_insets(get_viewport())
	var rows := _menu_rows()
	var h := float(SbTheme.SPACE_S) * float(rows.size() - 1)
	for r: float in rows:
		h += r
	var btn_top := vs.y - float(ins.bottom) - float(SbTheme.SPACE_M) - h
	var chin_room := btn_top - float(SbTheme.SPACE_L)
	var face_end := 0.605
	if pos.y + face_end * sz.y > chin_room:
		pos.y = maxf(vs.y - sz.y, chin_room - face_end * sz.y)
	return Rect2(pos, sz)


func _estimate_logo(vs: Vector2) -> Rect2:
	var ins := SbKit.safe_insets(get_viewport())
	var ratio := LOGO_REGION.size.x / LOGO_REGION.size.y
	var m := float(SbTheme.SPACE_M)
	var gap := float(SbTheme.SPACE_S)
	var top_y := float(ins.top) + m
	var pill := 89.0
	var pills := 2 if GameState.high_score > 0 else 1
	var ship := Rect2(_art.position + Vector2(0.51, 0.32) * _art.size, Vector2(0.36, 0.215) * _art.size)
	var band_h := ship.position.y - gap - top_y
	var gear_w := SbTheme.ICON_BUTTON.x + m + gap
	var stack := minf(band_h - pill * pills - gap, (vs.x - 2.0 * gear_w) / ratio)
	if stack >= 150.0:
		var lh := minf(stack, 340.0)
		var y := top_y + maxf(0.0, (band_h - pill * pills - gap - lh) * 0.35)
		return Rect2((vs.x - lh * ratio) * 0.5, y, lh * ratio, lh)
	# short screens: top left above Kai's hair, the tagline under it
	var left_w := ship.position.x - gap - m - float(ins.left)
	var left_bottom := _art.position.y + 0.405 * _art.size.y - gap
	var raider_top := _art.position.y + 0.30 * _art.size.y - gap
	var below := pill + (53.0 if pills > 1 else 0.0)		# the tagline, and the best score when it does not fit right
	if raider_top - top_y - below - gap >= 150.0:
		left_bottom = minf(left_bottom, raider_top)
	var lh2 := clampf(minf(left_bottom - top_y - below - gap, left_w / ratio), 60.0, 340.0)
	var lx := m + float(ins.left)
	return Rect2(lx + (left_w - lh2 * ratio) * 0.5, top_y, lh2 * ratio, lh2)


func _ap(art_px: Vector2) -> Vector2:
	return _art.position + art_px * (_art.size.x / ART_SIZE.x)


func _ak() -> float:
	return _art.size.x / ART_SIZE.x


# ---------------------------------------------------------------- seeded scene data

func _seed_scene() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2611
	for i in 150:
		_stars.append([rng.randf(), rng.randf(), rng.randf_range(1.2, 3.4), rng.randf() * TAU, rng.randf_range(0.4, 1.0), rng.randf() < 0.12])
	# Dusk cloud clusters the camera climbs past: [world y (screen heights; above the screen is negative),
	# x from, x to (screen widths), puff radius (screen widths), parallax, puffs]
	for c in [[0.12, -0.15, 0.42, 0.06, 1.0], [0.3, 0.6, 1.15, 0.07, 1.15], [-0.25, 0.35, 0.95, 0.05, 0.8],
			[-0.6, -0.2, 0.5, 0.075, 1.1], [-0.85, 0.55, 1.2, 0.06, 0.9], [-1.25, -0.1, 0.4, 0.05, 0.85]]:
		_decks.append([float(c[0]), float(c[1]), float(c[2]), float(c[3]), float(c[4]), _puff_row(rng, float(c[1]), float(c[2]))])
	# The deck the ship breaks through, which settles as the key art's cloud band: two puff rows on top, one under.
	_deck_top = _puff_row(rng, -0.12, 1.12)
	_deck_top2 = _puff_row(rng, -0.12, 1.12)
	_deck_under = _puff_row(rng, -0.12, 1.12)
	# The puff burst when the ship breaks out: [angle, distance (ship widths), size]
	for i in 16:
		_puffs.append([rng.randf_range(-PI, 0.0) if i % 3 != 0 else rng.randf() * TAU, rng.randf_range(0.5, 1.4), rng.randf_range(0.6, 1.2)])
	for i in 18:
		_streaks.append([rng.randf(), rng.randf(), rng.randf_range(0.6, 1.4)])
	var pal: Array[Color] = [GOLD, CYAN, Color.WHITE, Color("#ff8a1f"), GOLD]
	for i in 26:
		_sparks.append([rng.randf() * TAU, rng.randf_range(200.0, 620.0), rng.randf_range(8.0, 16.0), pal[i % pal.size()], rng.randf() * TAU])
	# Sky cracks from the ship's engines, in art px: each branch a jagged line, some with a twig.
	for i in 8:
		var ang := lerpf(deg_to_rad(-25.0), deg_to_rad(205.0), (float(i) + rng.randf_range(0.2, 0.8)) / 8.0)
		var pts := PackedVector2Array([Vector2.ZERO])
		var p := Vector2.ZERO
		var dir := Vector2.from_angle(ang)
		var segs := rng.randi_range(5, 8)
		var seg_len := rng.randf_range(38.0, 62.0)
		for s in segs:
			dir = dir.rotated(rng.randf_range(-0.55, 0.55)).lerp(Vector2.from_angle(ang), 0.35).normalized()
			p += dir * seg_len * rng.randf_range(0.7, 1.2)
			pts.append(p)
		var twig := PackedVector2Array()
		if rng.randf() < 0.6:
			var from := pts[rng.randi_range(2, pts.size() - 2)]
			twig.append(from)
			var td := Vector2.from_angle(ang + rng.randf_range(0.6, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0))
			for s in 3:
				from += td.rotated(rng.randf_range(-0.5, 0.5)) * rng.randf_range(25.0, 40.0)
				twig.append(from)
		_cracks.append([pts, twig])


func _puff_row(rng: RandomNumberGenerator, x0: float, x1: float) -> Array:
	var puffs: Array = []
	var x := x0
	while x <= x1:
		puffs.append([x, rng.randf_range(0.6, 1.4), rng.randf_range(-0.35, 0.35)])
		x += rng.randf_range(0.06, 0.13)
	return puffs


# ---------------------------------------------------------------- easing

static func _smooth(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func _ease_in_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


static func _back_out(x: float, c: float = 1.70158) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


## 1 at the moment of an event, falling to 0 over `length` seconds; 0 before it.
static func _pulse(since: float, length: float) -> float:
	if since < 0.0 or since >= length:
		return 0.0
	return pow(1.0 - since / length, 2.0)


# ---------------------------------------------------------------- drawing

func _paint() -> void:
	var vs := _view.size
	if vs.x < 8.0 or vs.y < 8.0:
		return
	var t := _t
	if mode == MODE_FULL:
		_paint_full(t, vs)
		var settle := _smooth((t - float(SETTLE_FROM[mode])) / float(SETTLE_SEC[mode]))
		var over := maxf(settle, _skip_amount(t))
		if over > 0.0:
			_paint_end(vs, over, false)
		_paint_title(t, vs)
		_paint_flash(t, vs)
	else:
		_paint_end(vs, 1.0, false)
		_paint_title(t, vs)
		if mode == MODE_SHORT:
			_paint_flash(t, vs)


func _skip_amount(t: float) -> float:
	return 0.0 if _skip_at < 0.0 else _smooth((t - _skip_at) / SKIP_SETTLE_SEC)


## The end frame: the key art where the start screen draws it, its bottom scrim, at `alpha`.
func _paint_end(vs: Vector2, alpha: float, _with_title: bool) -> void:
	_view.draw_texture_rect(KEYART, _art, false, Color(1, 1, 1, alpha))
	var top := vs.y * 0.62
	var steps := 24
	for i in steps:
		var y0 := lerpf(top, vs.y, float(i) / steps)
		var y1 := lerpf(top, vs.y, float(i + 1) / steps)
		var f := (float(i) + 0.5) / steps
		var a := lerpf(0.0, 0.55, f / 0.3) if f < 0.3 else lerpf(0.55, 0.8, (f - 0.3) / 0.7)
		_view.draw_rect(Rect2(0, y0, vs.x, y1 - y0 + 0.5), Color(SbTheme.BG, a * alpha))


## How far the camera has climbed (0 under the clouds, 1 above them), and how fast (per second).
func _climb(t: float) -> float:
	return _ease_in_out(t / 1.75)


func _climb_speed(t: float) -> float:
	var dt := 0.02
	return (_climb(t + dt) - _climb(t - dt)) / (2.0 * dt)


func _paint_full(t: float, vs: Vector2) -> void:
	var since := t - CHORD_SEC
	var trauma := 0.0
	for h in HIT_SEC:
		trauma += _pulse(t - h, 0.25) * 0.5
	trauma += _pulse(since, 0.45)
	_shake = Vector2(sin(t * 83.0) + 0.5 * sin(t * 131.0), cos(t * 71.0) + 0.5 * sin(t * 109.0)) * 9.0 * trauma * trauma
	var night := _smooth((t - 0.95) / 0.5)
	_paint_sky(t, vs, night)
	_paint_stars(t, vs, night)
	_paint_clusters(t, vs, night)
	_paint_streaks(t, vs)
	_paint_cracks(t)
	_paint_enemies(t)
	_paint_ship(t, vs)
	_paint_deck(t, vs, night)
	_paint_ship_in_cloud(t)
	_paint_breakout(t)
	_paint_kai(t, vs)


func _paint_sky(t: float, vs: Vector2, night: float) -> void:
	var top := DUSK_TOP.lerp(NIGHT_TOP, night)
	var mid := DUSK_MID.lerp(NIGHT_TOP.lerp(NIGHT_LOW, 0.5), night)
	var low := DUSK_LOW.lerp(NIGHT_LOW, night)
	var m := vs.y * 0.55
	_view.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(vs.x, 0), Vector2(vs.x, m), Vector2(0, m)]),
		PackedColorArray([top, top, mid, mid]))
	_view.draw_polygon(PackedVector2Array([Vector2(0, m), Vector2(vs.x, m), vs, Vector2(0, vs.y)]),
		PackedColorArray([mid, mid, low, low]))
	# the low sun under the clouds, sinking away as the ship climbs
	if night < 1.0:
		var sun := Vector2(vs.x * 0.5, vs.y * (1.02 + 0.4 * _climb(t)))
		_soft(sun, vs.x * 0.9, Color(1.0, 0.8, 0.55, 0.55 * (1.0 - night)))
		_soft(sun, vs.x * 0.35, Color(1.0, 0.95, 0.8, 0.7 * (1.0 - night)))
	if night > 0.0:
		# soft nebula patches like the key art's
		for n: Array in [[0.28, 0.33, 0.7, Color("#4a35b8")], [0.85, 0.22, 0.55, Color("#2f48c0")], [0.6, 0.5, 0.5, Color("#3a2a9a")]]:
			_soft(Vector2(vs.x * float(n[0]), vs.y * float(n[1])) + _shake, vs.x * float(n[2]), Color(n[3] as Color, 0.32 * night))


func _paint_stars(t: float, vs: Vector2, night: float) -> void:
	if night <= 0.0:
		return
	var speed := _climb_speed(t)
	var drift := _climb(t) * 0.6 + t * 0.01
	for s in _stars:
		var p := Vector2(float(s[0]) * vs.x, fposmod(float(s[1]) + drift * float(s[4]), 1.0) * vs.y) + _shake
		var tw := 0.65 + 0.35 * sin(t * 4.0 + float(s[3]))
		var col: Color = CYAN if bool(s[5]) else Color.WHITE
		col.a = night * float(s[4]) * tw
		var r := float(s[2]) * 0.55
		var streak := speed * 40.0 * float(s[4])
		if streak > 2.0:
			_view.draw_line(p - Vector2(0, streak), p, col, r)
		_view.draw_circle(p, r, col)


## The planet's limb, risen into view under the cloud deck once the ship is out.
## A soft round glow (radial gradient texture), centre `at`, radius `r`.
func _soft(at: Vector2, r: float, col: Color) -> void:
	_view.draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## Cel cloud banks. The deck (front) scrolls past the ship and settles as the key art's cloud band.
## Screen y of a world height (screen heights) once the camera has climbed: everything streams down past it.
func _world_y(t: float, wy: float, parallax: float, vs: Vector2) -> float:
	return (wy + DECK_TRAVEL * parallax * _climb(t)) * vs.y + _shake.y


## A row of cel cloud puffs (outline, shade, body, highlight) along y, radius r.
func _puffs_at(puffs: Array, y: float, r: float, vs: Vector2, body: Color, shade: Color, hi: Color, a: float,
		dx: float = 0.0, outline: bool = true) -> void:
	var o := Vector2(_shake.x + dx * vs.x, 0)
	if outline:
		for p: Array in puffs:
			_view.draw_circle(Vector2(float(p[0]) * vs.x, y + float(p[2]) * r) + o, r * float(p[1]) + 3.5, Color(OUTLINE, a))
	for p: Array in puffs:
		_view.draw_circle(Vector2(float(p[0]) * vs.x, y + float(p[2]) * r) + o, r * float(p[1]), Color(shade, a))
	for p: Array in puffs:
		_view.draw_circle(Vector2(float(p[0]) * vs.x - r * 0.1, y + float(p[2]) * r - r * 0.13) + o, r * float(p[1]) * 0.84, Color(body, a))
	for p: Array in puffs:
		_view.draw_circle(Vector2(float(p[0]) * vs.x - r * 0.32, y + float(p[2]) * r - r * 0.42) + o, r * float(p[1]) * 0.3, Color(hi, 0.8 * a))


## The dusk clusters the ship climbs past (behind the ship).
func _paint_clusters(t: float, vs: Vector2, night: float) -> void:
	if night >= 1.0:
		return
	for c: Array in _decks:
		var r := float(c[3]) * vs.x
		var y := _world_y(t, float(c[0]), float(c[4]), vs)
		if y - r * 2.0 > vs.y or y + r * 2.0 < 0.0:
			continue
		var a := 1.0 - night
		# a lower row of smaller, darker puffs, then the main row on top: a cel cloud pile, no flat bar
		_puffs_at(c[5], y + r * 0.55, r * 0.7, vs, DUSK_CLOUD_SHADE, DUSK_CLOUD_SHADE.darkened(0.2), DUSK_CLOUD, a, 0.045)
		_puffs_at(c[5], y, r, vs, DUSK_CLOUD, DUSK_CLOUD_SHADE, CLOUD_HI, a)


## The deck: comes down over the ship (its underside first), hides it for a moment, and settles as the band at
## the bottom of the key art. In front of the ship, behind Kai.
func _paint_deck(t: float, vs: Vector2, night: float) -> void:
	var top := _world_y(t, DECK_FINAL_TOP - DECK_TRAVEL, 1.0, vs)
	var bottom := top + DECK_THICK * vs.y
	if top > vs.y + 40.0 or bottom < -vs.x * 0.2:
		return
	var r := vs.x * 0.085
	var body := DUSK_CLOUD.lerp(CLOUD, night)
	var shade := DUSK_CLOUD_SHADE.lerp(CLOUD_SHADE, night)
	var deep := DUSK_CLOUD_SHADE.lerp(Color("#123c9e"), night)
	var deeper := DUSK_CLOUD_SHADE.darkened(0.25).lerp(Color("#0a2c80"), night)
	# underside: hanging puffs, then the body (lighter at the top, the planet's blue showing through at night)
	if bottom > 0.0:
		_puffs_at(_deck_under, bottom, r * 1.15, vs, shade.lerp(body, 0.35), shade, body, 1.0)
	var y0 := maxf(top + r * 0.3, -10.0)
	var y1 := minf(bottom, vs.y + 10.0)
	if y1 > y0:
		_view.draw_rect(Rect2(-10, y0 - 3.5, vs.x + 20, 3.5), OUTLINE)
		var mid := minf(y1, top + vs.y * 0.12)
		_view.draw_polygon(PackedVector2Array([Vector2(-10, y0), Vector2(vs.x + 10, y0), Vector2(vs.x + 10, maxf(mid, y0)), Vector2(-10, maxf(mid, y0))]),
			PackedColorArray([shade, shade, deep, deep]))
		if y1 > mid:
			_view.draw_polygon(PackedVector2Array([Vector2(-10, mid), Vector2(vs.x + 10, mid), Vector2(vs.x + 10, y1), Vector2(-10, y1)]),
				PackedColorArray([deep, deep, deeper, deeper]))
	# soft volumes inside the deck (no outline), so the inside of the cloud is not one flat colour
	for w in 5:
		var wy := top + vs.y * (0.1 + 0.17 * w) if w < 3 else bottom - vs.y * (0.1 + 0.13 * float(w - 3))
		if wy < vs.y + r and wy > -r:
			var dw := mini(w, 2)
			_puffs_at(_deck_top2, wy, r * (0.8 - 0.12 * dw), vs, shade.lerp(deep, 0.25 + 0.25 * dw), shade.lerp(deep, 0.45 + 0.25 * dw),
				shade, 0.55, 0.05 * float(w + 1), false)
	_puffs_at(_deck_top, top, r, vs, body, shade, CLOUD_HI, 1.0)


func _paint_streaks(t: float, vs: Vector2) -> void:
	var speed := _climb_speed(t)
	if speed < 0.15:
		return
	for s in _streaks:
		var y := fposmod(float(s[1]) + t * 2.6 * float(s[2]), 1.3) * vs.y - 0.15 * vs.y
		var len := vs.y * 0.12 * float(s[2]) * speed
		_view.draw_line(Vector2(float(s[0]) * vs.x, y), Vector2(float(s[0]) * vs.x, y + len), Color(1, 1, 1, 0.22 * minf(speed, 1.0)), 3.0)


## The ship: climbs from below the screen to its key-art spot by the first hit, banks towards each arrival.
func _ship_pos(t: float) -> Vector2:
	var vs := _view.size
	var target := _ap(SHIP_AT)
	var u := _ease_out((t - 0.05) / 1.4)
	var from := Vector2(vs.x * 0.5, vs.y + 420.0 * _ak() / 0.75)
	var p := Vector2(lerpf(from.x, target.x, _ease_in_out(u)), lerpf(from.y, target.y, u))
	p.y += sin(t * 2.4) * 6.0 * _smooth((t - 1.4) / 0.5)
	p.y -= _pulse(t - CHORD_SEC, 0.5) * 18.0
	return p + _shake


func _paint_ship(t: float, vs: Vector2) -> void:
	var p := _ship_pos(t)
	var k := SHIP_SCALE * _ak()
	var tex := SHIP
	if t > 0.35 and t < 1.15:
		tex = SHIP_RIGHT if _ap(SHIP_AT).x > vs.x * 0.5 else SHIP_LEFT
	elif t > HIT_SEC[0] - 0.12 and t < HIT_SEC[0] + 0.22:
		tex = SHIP_LEFT
	elif t > HIT_SEC[1] - 0.12 and t < HIT_SEC[1] + 0.22:
		tex = SHIP_RIGHT
	var turn := SHIP_TURN * _smooth((t - 0.8) / 0.7)
	# the wing waggle answering Kai's "bip-bip"
	var reply := t - (KAI_SEC + 0.2)
	if reply >= 0.0 and reply < 0.45:
		turn += 0.16 * sin(reply / 0.45 * TAU * 1.5) * (1.0 - reply / 0.45)
	# engine flames under the two engines (sprite px), longer while climbing and on the chord
	var burn := 0.6 + 0.8 * _climb_speed(t) + 1.2 * _pulse(t - CHORD_SEC, 0.6)
	for ex in [-62.0, 62.0]:
		var base := p + Vector2(ex, 330.0).rotated(turn) * k
		var len := (90.0 + 24.0 * sin(t * 41.0 + ex)) * burn * k
		var w := 34.0 * k
		var dir := Vector2(0, 1).rotated(turn)
		var side := dir.orthogonal()
		_view.draw_colored_polygon(PackedVector2Array([base - side * w, base + side * w, base + dir * len]), Color(CYAN, 0.75))
		_view.draw_colored_polygon(PackedVector2Array([base - side * w * 0.5, base + side * w * 0.5, base + dir * len * 0.6]), Color(1, 1, 1, 0.9))
	_view.draw_set_transform(p, turn, Vector2(k, k))
	_view.draw_texture(tex, -SHIP_BOX_CENTRE)
	var glint := _pulse(t - CHORD_SEC, 0.35)
	if glint > 0.0:
		_view.draw_texture(tex, -SHIP_BOX_CENTRE, Color(1, 1, 1, glint * 0.6))
	_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Inside the deck the ship is a dark shape pushing up through the cloud, its engines glowing through.
func _paint_ship_in_cloud(t: float) -> void:
	var a := _smooth((t - 0.9) / 0.1) * (1.0 - _smooth((t - 1.17) / 0.06))
	if a <= 0.0:
		return
	var p := _ship_pos(t)
	var k := SHIP_SCALE * _ak()
	_soft(p + Vector2(0, 300.0 * k), 260.0 * k, Color(CYAN, 0.55 * a))
	_view.draw_set_transform(p, SHIP_TURN * _smooth((t - 0.8) / 0.7), Vector2(k, k))
	_view.draw_texture(SHIP, -SHIP_BOX_CENTRE, Color(0.25, 0.27, 0.55, 0.55 * a))
	_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_breakout(t: float) -> void:
	var since := t - 1.2
	if since < 0.0 or since > 0.38:
		return
	var p := _ship_pos(t) + Vector2(0, 60.0 * _ak())
	var w := 220.0 * _ak() / 0.75
	var a := 1.0 - since / 0.38
	for q: Array in _puffs:
		var d := Vector2.from_angle(float(q[0])) * float(q[1]) * w * _ease_out(since / 0.3)
		var r := 52.0 * float(q[2]) * sqrt(a) * _ak() / 0.75
		if r < 1.5:
			continue
		_view.draw_circle(p + d, r + 3.0, Color(OUTLINE, a))
		_view.draw_circle(p + d, r, Color(CLOUD_SHADE, a))
		_view.draw_circle(p + d - Vector2(r, r) * 0.15, r * 0.8, Color(CLOUD, a))


func _paint_enemies(t: float) -> void:
	for i in ENEMIES.size():
		var e: Array = ENEMIES[i]
		var hit: float = HIT_SEC[i]
		var since := t - hit
		if since < -0.32:
			continue
		var tex: Texture2D = RAIDER if int(e[0]) == 0 else SCOUT
		var box: Vector2 = RAIDER_BOX_CENTRE if int(e[0]) == 0 else SCOUT_BOX_CENTRE
		var to := _ap(e[1])
		# on screens narrower than the art the spot can be at the very edge: keep the whole ship in view while
		# it flies in, and drift onto the art's spot while it shrinks to the art's size
		var half := 0.5 * 900.0 * float(e[2]) * _ak() * 1.75 + float(SbTheme.SPACE_S)
		var inside := Vector2(clampf(to.x, half, _view.size.x - half), to.y)
		# while flying they hold a little higher, clear of the hero ship's wings
		inside.y -= _view.size.y * (0.12 if i == 1 else 0.06)
		to = inside.lerp(to, _smooth((t - 3.9) / 0.55))
		var from: Vector2 = to + (e[3] as Vector2) * _view.size.x * 0.75
		var u := clampf((since + 0.32) / 0.32, 0.0, 1.0)
		var p := from.lerp(to, 1.0 - pow(1.0 - u, 3.0))
		# a small overshoot past the spot and back, then a slow hover
		p += (e[3] as Vector2) * -14.0 * sin(clampf(since / 0.3, 0.0, 1.0) * PI) * (1.0 if since > 0.0 else 0.0)
		p.y += sin(t * 2.0 + float(i) * 1.7) * 4.0 * _smooth(since / 0.5)
		p += (p - _ap(SHIP_AT)).normalized() * 16.0 * _pulse(t - CHORD_SEC, 0.4)
		p += _shake
		# closer (bigger) while they fly in, down to their key-art size before the art fades in
		# each hit bigger than the last (x1.55, x1.8, x2.05), down to the key-art size before the art fades in
		var big := 0.55 + 0.25 * float(i)
		var k := float(e[2]) * _ak() * (1.0 + big * (1.0 - _smooth((t - 3.9) / 0.55)))
		var squash := Vector2.ONE + Vector2(0.3, -0.22) * _pulse(since, 0.25)
		_view.draw_set_transform(p, 0.0, Vector2(k, k) * squash)
		_view.draw_texture(tex, -box)
		_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if since >= 0.0 and since < 0.35:
			var a := 1.0 - since / 0.35
			_soft(p, (120.0 + 60.0 * float(i)) * _ak(), Color(1.0, 0.55, 0.4, 0.55 * a))
			_view.draw_arc(p, 20.0 + since * (380.0 + 120.0 * float(i)) * _ak(), 0.0, TAU, 40, Color(1, 0.45, 0.4, 0.9 * a), 6.0 + 2.0 * float(i), true)
			for s in 6 + 2 * i:
				var d := Vector2.from_angle(float(s) * TAU / float(6 + 2 * i) + float(i)) * (30.0 + since * (300.0 + 100.0 * float(i))) * _ak()
				_star(p + d, (10.0 + 3.0 * float(i)) * a, since * 8.0, Color(GOLD, a))


func _paint_cracks(t: float) -> void:
	var since := t - CHORD_SEC
	if since < 0.0:
		return
	# the impact: the sky cracks open right across from where the title hits, then heals (0.9 s)
	if since < 0.9:
		var c := _title_rect(t).get_center()
		var fade := 1.0 - _smooth((since - 0.35) / 0.55)
		var g := _ease_out(since / 0.12)
		var sk := _view.size.x / 700.0
		for cr: Array in _cracks:
			var pts: PackedVector2Array = cr[0]
			var line := PackedVector2Array()
			for i in int(ceil(g * float(pts.size() - 1))) + 1:
				line.append(c + pts[mini(i, pts.size() - 1)].rotated(PI) * sk * 2.2)
			if line.size() > 1:
				_view.draw_polyline(line, Color(CYAN, 0.25 * fade), 14.0, true)
				_view.draw_polyline(line, Color(1, 1, 1, 0.95 * fade), 3.0, true)
	var origin := _ap(ENGINE_AT) + Vector2(0, -6.0 * _pulse(since, 0.5)) + _shake
	var k := _ak()
	var grow := _ease_out(since / 0.16)
	var a := 0.75 + 0.25 * _pulse(since, 0.5) + 0.06 * sin(t * 13.0)
	for c in _cracks:
		var pts: PackedVector2Array = c[0]
		var n := int(ceil(grow * float(pts.size() - 1)))
		var line := PackedVector2Array()
		for i in mini(n + 1, pts.size()):
			line.append(origin + pts[i] * k)
		if line.size() < 2:
			continue
		_view.draw_polyline(line, Color(CYAN, 0.22 * a), 12.0 * k / 0.75, true)
		_view.draw_polyline(line, Color("#9ef3ff", 0.9 * a), 3.5 * k / 0.75, true)
		_view.draw_polyline(line, Color(1, 1, 1, a), 1.4, true)
		var twig: PackedVector2Array = c[1]
		if twig.size() > 1 and grow >= 1.0:
			var tl := PackedVector2Array()
			for q in twig:
				tl.append(origin + q * k)
			_view.draw_polyline(tl, Color("#9ef3ff", 0.7 * a), 2.5 * k / 0.75, true)
	var burst := _pulse(since, 0.45)
	if burst > 0.0:
		_view.draw_circle(origin, 120.0 * k * (1.0 + since * 4.0), Color(CYAN, 0.35 * burst))


## Kai slides into her key-art pose for the KAI_SEC beat; her headset sends two radio rings ("bip-bip").
func _paint_kai(t: float, vs: Vector2) -> void:
	var since := t - KAI_SEC
	if since < -0.22:
		return
	var k := KAI_SCALE * _ak()
	var to := _ap(KAI_AT)
	var from := to + Vector2(-vs.x * 0.55, vs.y * 0.3)
	var u := _back_out((since + 0.22) / 0.22, 1.2)
	var p := from.lerp(to, u)
	var tilt := -0.12 * (1.0 - _smooth((since + 0.22) / 0.3))
	# lands with a squash at her feet, then a small head-tilt on the bip
	var sq := _pulse(since, 0.22)
	var sc := Vector2(k * (1.0 + 0.08 * sq), k * (1.0 - 0.1 * sq))
	tilt += 0.035 * sin(clampf((since - 0.1) / 0.3, 0.0, 1.0) * PI)
	var feet := Vector2(KAI.get_width() * 0.5, KAI.get_height())
	_view.draw_set_transform(p + feet * k, tilt, sc)
	_view.draw_texture(KAI, -feet)
	_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for b in [0.0, 0.125]:
		var s2: float = since - float(b)
		if s2 >= 0.0 and s2 < 0.4:
			var a: float = 1.0 - s2 / 0.4
			var c := _ap(ANTENNA_AT)
			for ring in 2:
				var r: float = (18.0 + s2 * 160.0 + ring * 14.0) * _ak() / 0.75
				_view.draw_arc(c, r, -PI * 0.9, -PI * 0.1, 18, Color(CYAN, a * (1.0 - ring * 0.4)), 4.0, true)


## Full version: the title lands big in the middle of the sky, then flies up to the menu's logo place while Kai
## arrives (3.8-4.5 s). The other versions land straight in the menu's place.
func _title_rect(t: float) -> Rect2:
	var r := _logo_rect
	if mode != MODE_FULL:
		return r
	var vs := _view.size
	var w := minf(vs.x * 0.8, 820.0)
	var h := w * LOGO_REGION.size.y / LOGO_REGION.size.x
	var big := Rect2(Vector2((vs.x - w) * 0.5, vs.y * 0.2 - h * 0.3), Vector2(w, h))
	var u := _smooth((t - 3.8) / 0.7)
	u = maxf(u, _skip_amount(t))
	return Rect2(big.position.lerp(r.position, u), big.size.lerp(r.size, u))


## The title: falls in, lands exactly on the chord, squashes and bounces; sparks and a ring on the landing.
func _paint_title(t: float, vs: Vector2) -> void:
	var since := t - title_land_sec()
	var r := _title_rect(t)
	var calm := mode == MODE_CALM
	var appear := 1.0
	var settle_in := maxf(_skip_amount(t), 0.0)
	if calm:
		appear = _smooth(since / 0.2)
	elif since < -TITLE_FALL_SEC and settle_in <= 0.0:
		return
	var lift := 0.0
	var squash := Vector2.ONE
	var tilt := 0.0
	if not calm:
		if since < 0.0:
			var u := 1.0 + since / TITLE_FALL_SEC
			lift = -(r.end.y + 40.0) * (1.0 - u * u)
			squash = Vector2(0.93, 1.1)
		else:
			lift = -r.size.y * 0.26 * exp(-5.0 * since) * absf(sin(since * 9.0))
			var wob := exp(-8.0 * since) * cos(since * 21.0)
			squash = Vector2(1.0 + 0.16 * wob, 1.0 - 0.22 * wob)
			tilt = 0.03 * exp(-4.0 * since) * sin(since * 17.0)
		# a tap before the landing: the title settles in with the end frame instead of falling
		if settle_in > 0.0 and since < 0.0:
			lift = 0.0
			squash = Vector2.ONE
			appear = settle_in
	var foot := Vector2(r.get_center().x, r.end.y + lift)
	if not calm and since >= 0.0 and since < 0.55:
		var a := 1.0 - since / 0.55
		_view.draw_arc(r.get_center(), 60.0 + since * 1300.0, 0.0, TAU, 72, Color(1, 1, 1, 0.7 * a), 10.0, true)
	if not calm and since >= 0.0 and since < 1.1:
		for s in _sparks:
			var dir := Vector2.from_angle(float(s[0]))
			var sp := r.get_center() + dir * float(s[1]) * (1.0 - exp(-3.2 * since)) + Vector2(0, 220.0 * since * since)
			var col: Color = s[3]
			col.a = clampf(1.0 - since / 1.1, 0.0, 1.0)
			_star(sp, float(s[2]) * (1.0 - since * 0.5), float(s[4]) + since * 6.0, col)
	_view.draw_set_transform(foot, tilt, squash)
	_view.draw_texture_rect_region(LOGO, Rect2(-r.size.x * 0.5, -r.size.y, r.size.x, r.size.y), LOGO_REGION, Color(1, 1, 1, appear))
	_view.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_flash(t: float, vs: Vector2) -> void:
	var since := t - title_land_sec()
	if since >= 0.0 and since < 0.3 and _skip_at < 0.0:
		var a := 1.0 - since / 0.3
		_soft(_title_rect(t).get_center(), vs.x * (0.7 + since * 2.0), Color(1, 1, 1, 0.85 * a * a))
		if since < 0.1:
			_view.draw_rect(Rect2(Vector2.ZERO, vs), Color(1, 1, 1, 0.12 * (1.0 - since / 0.1)))


func _star(at: Vector2, radius: float, turn: float, col: Color) -> void:
	if radius < 1.0 or col.a <= 0.01:
		return
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(at + Vector2.from_angle(turn + float(i) * TAU / 8.0) * (radius if i % 2 == 0 else radius * 0.38))
	_view.draw_colored_polygon(pts, col)
