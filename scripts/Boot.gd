extends Node2D
class_name Boot
## First scene the game opens to: ONE launch card (28/11/2026, owner: "we only need a second with both
## Skybreaker and Shimonster").
##
##   * The card: the Skybreaker emblem exactly where and as big as the engine's boot image (the same file,
##     project setting application/boot_splash/image, placed by the same rule as boot_splash/stretch_mode), so
##     the engine's picture simply stays; under it the publisher mark, small: the Shimonster mascot beside the
##     SHIMONSTER wordmark (Fredoka 700). Both are there from the first frame. No "presents" beat, no second
##     screen.
##   * Timing: the card stays CARD_SECONDS (1.0 s) from its first frame, or as long as the threaded load of
##     StartScreen.tscn needs if that is longer. A thin progress bar shows only if the load passes
##     BAR_AFTER_SECONDS (1.2 s); "TAP TO SKIP" only if the card is still up after HINT_AFTER_SECONDS (1.0 s).
##     A tap ends the hold as soon as the load is done. Then the start screen opens under the card and the card
##     fades out in FADE_SECONDS (0.25 s), straight into the menu.
##   * The menu music: AudioManager starts it at launch; it is stopped two frames in (still at -60 dB) and
##     started again at the hand-over, so the menu opens with the music beginning.
##   * Reduce motion (SbPrefs): the card is still (no float); the fade stays (it is not motion).
##   * The animated title splash (scripts/SplashTitle.gd, docs/SPLASH.md) is kept but off: TITLE_SPLASH_ON.
##     With it on, the title splash plays over the card after the hold and opens the menu itself.
## Launch cost: the card is a background, two textures and one label, built in _ready; the kit labels (hint,
## "loading") are built on the second frame.

const START_SCENE_PATH: String = "res://scenes/main/StartScreen.tscn"
## The animated title splash. Off since 28/11 (owner). True brings it back exactly as it was on 27/11.
const TITLE_SPLASH_ON := false
const TITLE_SCRIPT_PATH: String = "res://scripts/SplashTitle.gd"
const LOGO_PATH: String = "res://assets/sprites/ui/gamelogo.png"
const MASCOT_PATH: String = "res://assets/sprites/brand/shimmy_mascot.png"
const BRAND_FONT_PATH: String = "res://assets/fonts/Fredoka.ttf"
const BRAND_WORD := "SHIMONSTER"
## Where the emblem's artwork is inside its 1024x1024 image (alpha box, measured): the rest is transparent.
const LOGO_ART := Rect2(12, 369, 1000, 286)
## The mascot's artwork inside its 512x512 image.
const MASCOT_ART := Rect2(56, 31, 402, 438)

const CARD_SECONDS: float = 1.0
const BAR_AFTER_SECONDS: float = 1.2
const HINT_AFTER_SECONDS: float = 1.0
const FADE_SECONDS: float = 0.25
## Layer of the card: above the start screen's own layers while it fades out over them.
const CARD_LAYER := 95

var _viewport_size: Vector2
## Seconds since the card's first frame (the first _process).
var _time: float = -1.0
var _load_started: bool = false
var _switched: bool = false
var _tapped: bool = false
## 1.0, or 0.0 with reduce motion (SbPrefs / SbKit override).
var _motion: float = 1.0
## The card (tests read these).
var card: CanvasLayer
var card_root: Control
var emblem: TextureRect
var mascot: TextureRect
var wordmark: Label
var _mascot_base: Vector2
var _progress_bg: Panel
var _progress_rect: Panel
var _skip_hint: Label
var _dots_label: Label
## Seconds from the card's first frame to the scene switch (tests read it); -1 before.
var switched_at: float = -1.0
## The same, kept after Boot is freed (tests).
static var last_switched_at: float = -1.0
## Title splash (only with TITLE_SPLASH_ON): wanted until its script fails to load; the node once it is on.
var _title_wanted: bool = TITLE_SPLASH_ON
var _title: Node = null


func _ready() -> void:
	# The exported Linux Server build is a co-op room: export templates refuse a
	# scene path on the command line, so the room is entered from here.
	if OS.has_feature("dedicated_server"):
		set_process(false)
		get_tree().change_scene_to_file.call_deferred("res://scenes/net/ServerWorld.tscn")
		return
	# Local release-template smoke build (preset "macOS Smoke (local)", feature
	# "smoke", never shipped): `-- --smoke=DeathReloadTest` opens that test scene.
	# Run by scripts/tools/smoke.sh.
	if OS.has_feature("smoke"):
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--smoke="):
				set_process(false)
				get_tree().change_scene_to_file.call_deferred(
					"res://scenes/tools/%s.tscn" % a.trim_prefix("--smoke="))
				return
	last_switched_at = -1.0
	_viewport_size = get_viewport_rect().size
	_motion = SbKit.motion_scale()
	_hush_boot_music.call_deferred()
	_build_card()
	_late_build.call_deferred()
	# The threaded load starts on the next frame, after the card has been drawn once.
	call_deferred("_start_load")


func _start_load() -> void:
	_load_started = true
	ResourceLoader.load_threaded_request(START_SCENE_PATH)
	if _title_wanted and ResourceLoader.load_threaded_request(TITLE_SCRIPT_PATH) != OK:
		_title_wanted = false
	# Warm the audio cache in the background while the scene loads (AudioManager defers its decodes).
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("warm_assets"):
		am.call_deferred("warm_assets")


# --- The card ---

## Where the engine drew its boot image, in canvas units: the same rule as boot_splash/stretch_mode
## (0 = the image's own pixel size, centred in the window; 1 and up = fitted into the window, aspect kept).
static func engine_image_rect(visible: Rect2, window_px: Vector2, image_px: Vector2, stretch_mode: int) -> Rect2:
	if window_px.x <= 0.0 or window_px.y <= 0.0:
		window_px = visible.size
	var px := Rect2(((window_px - image_px) * 0.5).floor(), image_px)
	if stretch_mode != 0:
		var k := minf(window_px.x / image_px.x, window_px.y / image_px.y)
		var sz := image_px * k
		px = Rect2((window_px - sz) * 0.5, sz)
	var f := visible.size / window_px
	return Rect2(visible.position + px.position * f, px.size * f)


## The card's layout for a canvas (pure, tests call it): emblem rect, brand row (mascot + wordmark), bar, hint.
## The emblem takes the engine's place; only if its artwork would not fit between the side margins (the engine
## image is 1024 px: wider than a 750 px phone) it is scaled down about the same centre, so nothing is cut.
static func layout(visible: Rect2, window_px: Vector2, insets: Dictionary, stretch_mode: int, font: Font,
		word_size: int) -> Dictionary:
	var vs := visible.size
	var img := Vector2(1024, 1024)
	var r := engine_image_rect(Rect2(Vector2.ZERO, vs), window_px, img, stretch_mode)
	var k := r.size.x / img.x
	var art := Rect2(r.position + LOGO_ART.position * k, LOGO_ART.size * k)
	var room := vs.x - 2.0 * float(SbTheme.SPACE_L) - float(insets.left) - float(insets.right)
	var fitted := false
	if art.size.x > room:
		var s := room / art.size.x
		var c := art.get_center()
		r = Rect2(c + (r.position - c) * s, r.size * s)
		k *= s
		art = Rect2(r.position + LOGO_ART.position * k, LOGO_ART.size * k)
		fitted = true
	# brand row under the emblem's artwork: mascot, then the wordmark
	var mh := clampf(vs.y * 0.075, 72.0, 140.0)
	var mw := mh * MASCOT_ART.size.x / MASCOT_ART.size.y
	var ww := font.get_string_size(BRAND_WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size).x if font != null else word_size * 6.0
	var gap := float(SbTheme.SPACE_S)
	var row_w := mw + gap + ww
	var row_y := art.end.y + float(SbTheme.SPACE_L)
	var bottom_room := vs.y - float(insets.bottom) - float(SbTheme.SPACE_XL) - float(SbTheme.SMALL) * 1.6 - float(SbTheme.SPACE_M) * 2.0
	if row_y + mh > bottom_room:
		row_y = maxf(art.end.y + float(SbTheme.SPACE_S), bottom_room - mh)
	var x0 := (vs.x - row_w) * 0.5
	var mascot_r := Rect2(x0, row_y, mw, mh)
	var word_h := float(word_size) * 1.25
	var word_r := Rect2(x0 + mw + gap, row_y + (mh - word_h) * 0.5, ww, word_h)
	var bar_w := minf(vs.x * 0.5, 420.0)
	var bar_r := Rect2((vs.x - bar_w) * 0.5, row_y + mh + float(SbTheme.SPACE_M), bar_w, float(SbTheme.SPACE_S))
	var hint_r := Rect2(0.0, vs.y - float(insets.bottom) - float(SbTheme.SPACE_XL) - float(SbTheme.SMALL) * 1.6, vs.x, float(SbTheme.SMALL) * 1.6)
	return {"emblem": r, "emblem_art": art, "mascot": mascot_r, "word": word_r, "bar": bar_r, "hint": hint_r,
		"fitted": fitted}


func _build_card() -> void:
	card = CanvasLayer.new()
	card.name = "LaunchCard"
	card.layer = CARD_LAYER
	add_child(card)
	card_root = Control.new()
	card_root.name = "Card"
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.size = _viewport_size
	card.add_child(card_root)
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.color = SbTheme.BG		# = application/boot_splash/bg_color
	bg.size = _viewport_size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(bg)

	var font := _brand_font()
	var word_size := int(clampf(_viewport_size.y * 0.032, 34.0, 60.0))
	var lay := layout(get_viewport().get_visible_rect(), Vector2(DisplayServer.window_get_size()),
		SbKit.safe_insets(get_viewport()), int(ProjectSettings.get_setting("application/boot_splash/stretch_mode", 0)),
		font, word_size)

	var logo_tex: Texture2D = load(LOGO_PATH) as Texture2D
	if logo_tex != null:
		emblem = TextureRect.new()
		emblem.name = "Emblem"
		emblem.texture = logo_tex
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_SCALE
		emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var er: Rect2 = lay["emblem"]
		emblem.position = er.position
		emblem.size = er.size
		card_root.add_child(emblem)

	var mascot_tex: Texture2D = load(MASCOT_PATH) as Texture2D
	var mr: Rect2 = lay["mascot"]
	if mascot_tex != null:
		var at := AtlasTexture.new()
		at.atlas = mascot_tex
		at.region = MASCOT_ART
		mascot = TextureRect.new()
		mascot.name = "Mascot"
		mascot.texture = at
		mascot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		mascot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mascot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mascot.position = mr.position
		mascot.size = mr.size
		mascot.pivot_offset = Vector2(mr.size.x * 0.5, mr.size.y)
		card_root.add_child(mascot)
		_mascot_base = mr.position

	var wr: Rect2 = lay["word"]
	wordmark = Label.new()
	wordmark.name = "Wordmark"
	wordmark.text = BRAND_WORD
	wordmark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED		# a name, the same in every language
	wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wordmark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wordmark.add_theme_font_override("font", font)
	wordmark.add_theme_font_size_override("font_size", word_size)
	wordmark.add_theme_color_override("font_color", SbTheme.TEXT)
	wordmark.add_theme_color_override("font_outline_color", SbTheme.OUTLINE)
	wordmark.add_theme_constant_override("outline_size", SbTheme.TEXT_OUTLINE)
	wordmark.add_theme_color_override("font_shadow_color", Color(SbTheme.SECONDARY, 0.6))
	wordmark.add_theme_constant_override("shadow_offset_x", 0)
	wordmark.add_theme_constant_override("shadow_offset_y", maxi(2, int(word_size * 0.07)))
	wordmark.add_theme_constant_override("shadow_outline_size", maxi(4, int(word_size * 0.16)))
	wordmark.position = wr.position
	wordmark.size = wr.size
	card_root.add_child(wordmark)

	var br: Rect2 = lay["bar"]
	_progress_bg = Panel.new()
	_progress_bg.name = "ProgressTrack"
	_progress_bg.add_theme_stylebox_override(&"panel", _bar_style(SbTheme.BG.lerp(SbTheme.PANEL, 0.6), true))
	_progress_bg.position = br.position
	_progress_bg.size = br.size
	_progress_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_bg.visible = false
	card_root.add_child(_progress_bg)
	_progress_rect = Panel.new()
	_progress_rect.name = "ProgressFill"
	_progress_rect.add_theme_stylebox_override(&"panel", _bar_style(SbTheme.PRIMARY, false))
	_progress_rect.position = br.position
	_progress_rect.size = Vector2(br.size.y, br.size.y)
	_progress_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_rect.visible = false
	card_root.add_child(_progress_rect)
	card_root.set_meta(&"hint_rect", lay["hint"])
	card_root.set_meta(&"layout", lay)


## Second frame: the kit labels, hidden until they are needed ("TAP TO SKIP", "loading").
func _late_build() -> void:
	await get_tree().process_frame
	if not is_inside_tree() or card_root == null or not is_instance_valid(card_root):
		return
	var hr: Rect2 = card_root.get_meta(&"hint_rect")
	_skip_hint = SbKit.label(tr("TAP TO SKIP"), SbTheme.SMALL, SbTheme.MUTED, "center", "line")
	_skip_hint.name = "SkipHint"
	_skip_hint.position = hr.position
	_skip_hint.size = hr.size
	_skip_hint.visible = false
	card_root.add_child(_skip_hint)
	if _progress_bg != null:
		_dots_label = SbKit.label(tr("loading"), SbTheme.SMALL, SbTheme.MUTED, "center", "line")
		_dots_label.name = "Loading"
		_dots_label.position = Vector2(0.0, _progress_bg.position.y + _progress_bg.size.y + SbTheme.SPACE_XS)
		_dots_label.size = Vector2(_viewport_size.x, SbTheme.SMALL * 1.6)
		_dots_label.visible = false
		card_root.add_child(_dots_label)


func _brand_font() -> Font:
	var base: Font = load(BRAND_FONT_PATH) as Font
	if base == null:
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return fv


func _bar_style(fill: Color, outlined: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(int(SbTheme.SPACE_S * 0.5))
	if outlined:
		s.set_border_width_all(SbTheme.OUTLINE_W)
		s.border_color = SbTheme.OUTLINE
	return s


# --- Input ---

## A tap or click anywhere ends the hold once the start screen is loaded (until then it is remembered).
## _input (not _unhandled_input): the card's background would stop GUI mouse events.
func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed or _switched:
		return
	get_viewport().set_input_as_handled()
	_tapped = true


# --- Per frame ---

func _process(delta: float) -> void:
	if _time < 0.0:
		_time = 0.0		# the card's first frame
	else:
		_time += delta
	# a slow float of the mascot (none with reduce motion)
	if mascot != null and _motion > 0.0:
		mascot.position = _mascot_base + Vector2(0.0, sin(_time * 3.0) * 3.0)
		mascot.rotation = sin(_time * 2.1) * deg_to_rad(2.5)
	if not _load_started or _switched:
		return
	var progress: Array = []
	var status: int = ResourceLoader.load_threaded_get_status(START_SCENE_PATH, progress)
	var loaded := status == ResourceLoader.THREAD_LOAD_LOADED
	var pct: float = float(progress[0]) if progress.size() > 0 else 0.0
	# the bar and the dots only on a slow load, the hint only once the card has been up for a second
	var slow := not loaded and _time >= BAR_AFTER_SECONDS
	if _progress_bg != null:
		_progress_bg.visible = slow
		_progress_rect.visible = slow
		_progress_rect.size.x = maxf(_progress_bg.size.y, _progress_bg.size.x * clampf(pct, 0.05, 1.0))
	if _dots_label != null:
		_dots_label.visible = slow
		_dots_label.text = tr("loading") + ".".repeat(int(_time * 2.4) % 4)
	if _skip_hint != null:
		_skip_hint.visible = _time >= HINT_AFTER_SECONDS + 0.1		# not on the frame a normal hold ends

	var held: bool = _time >= CARD_SECONDS or _tapped
	if _title_wanted:
		# the animated title splash (off by default) decides when the menu opens: when its end frame is up
		if _title == null and _time >= CARD_SECONDS:
			_try_start_title()
		held = _title != null and bool(_title.get("is_done"))
	if loaded and held:
		var packed: PackedScene = ResourceLoader.load_threaded_get(START_SCENE_PATH) as PackedScene
		if packed != null:
			_switch(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		# the player still gets to the menu if the threaded request hit a snag
		_switched = true
		switched_at = _time
		last_switched_at = _time
		if _title == null:
			_restart_music()
		get_tree().change_scene_to_file(START_SCENE_PATH)


## Opens the start screen under the card, then fades the card out over it and frees it.
func _switch(packed: PackedScene) -> void:
	_switched = true
	switched_at = _time
	last_switched_at = _time
	if card != null and is_instance_valid(card):
		card.reparent(get_tree().root)		# the card outlives Boot for its fade
		card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var c := card
		var tw := c.create_tween()
		tw.tween_property(card_root, "modulate:a", 0.0, FADE_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(c.queue_free)
	if _title == null:
		_restart_music()
	get_tree().change_scene_to_packed(packed)


# --- Animated title splash (off: TITLE_SPLASH_ON) ---

## Puts SplashTitle on the root once its script (and the art and sting it preloads) is loaded. False while it is
## still loading; a failed load turns the title splash off for this launch.
func _try_start_title() -> bool:
	if _title != null:
		return true
	if not _title_wanted or not _load_started:
		return false
	var status: int = ResourceLoader.load_threaded_get_status(TITLE_SCRIPT_PATH)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	var script: Script = ResourceLoader.load_threaded_get(TITLE_SCRIPT_PATH) as Script \
		if status == ResourceLoader.THREAD_LOAD_LOADED else null
	if script == null:
		_title_wanted = false
		return false
	_title = script.new()
	get_tree().root.add_child(_title)
	return true


# --- Music ---

## The menu music would start under the card: stop it at once (it is at -60 dB, two frames into its fade-in).
## It starts again at the hand-over (_restart_music, or SplashTitle when that is on).
func _hush_boot_music() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("stop_music") and not _switched:
		am.call("stop_music", 0.05)


func _restart_music() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.call("play_music", am.get("BG_MUSIC"), 2.0)
