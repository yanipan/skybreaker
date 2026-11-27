extends Node2D
class_name Boot
## First scene the game opens to. Exists purely to kill the gray flash players
## see while StartScreen + its preloaded Main.tscn graph compile and import.
##
## Strategy:
##   * Boot is small: a background, the publisher splash, the game emblem, a
##     progress bar and a few drifting stars. No heavy preloads. It mounts in a
##     few ms even on a cold launch.
##   * As soon as we're mounted we kick off ResourceLoader.load_threaded_request
##     for StartScreen.tscn. The request runs on Godot's worker pool so the
##     main thread keeps drawing the loader while the disk read + script
##     parse + texture imports happen in the background.
##   * _process polls the load status, advances a progress bar, and when
##     the resource is ready calls change_scene_to_packed(), which is
##     instant because the PackedScene is already in memory.
##
## Look (27/11/2026): the UI kit tokens (SbTheme colours, kit labels, Fredoka), the same emblem as the engine's
## boot image (assets/sprites/ui/gamelogo.png) so the hand-over is seamless, no engine logo. A "TAP TO SKIP"
## hint is on screen from the first frame. A tap skips the publisher splash, and a tap during the title hold
## that follows skips the rest of the hold. Fixed holds cut by about 2 s on 27/11 (splash 2.4 -> 1.8 s, title hold
## 1.5 -> 0.1 s): the publisher splash is fully readable for about 1.2 s, the rest of the time is the load.
## Motion obeys the reduce-motion preference (SbPrefs): things appear at once, nothing floats.
## Launch cost: only the background, stars and splash are built before the first frame; the emblem, the bar and
## the kit labels (SbKit) are built on the second frame, so nothing new is paid before the first picture.
##
## Publisher splash ("Shimonster presents"): plays on top of the same dark
## background for SPLASH_SECONDS while the threaded load runs underneath.
## The loader UI lives under _loader_root (alpha 0 during the splash) and
## fades in as the splash fades out.
## The scene switch waits for both the load AND the end of the splash.
##
## Title splash (27/11/2026, docs/SPLASH.md): when the publisher splash starts to fade, SplashTitle
## (scripts/SplashTitle.gd, loaded on a worker thread with its art and sting from the first frame) is put on the
## root above Boot. It plays the full, short or calm version, ends on the start screen's key art and stays on
## top while Boot switches to the start screen underneath, then glides to the menu and frees itself. The menu
## music starts at that hand-over (it is stopped at boot so it never plays under the sting). If the title
## splash cannot load, Boot falls back to the loader as before.

const START_SCENE_PATH: String = "res://scenes/main/StartScreen.tscn"
const TITLE_SCRIPT_PATH: String = "res://scripts/SplashTitle.gd"
const LOGO_PATH: String = "res://assets/sprites/ui/gamelogo.png"
## The emblem sits in the middle band of its 1024x1024 image: only that band is drawn.
const LOGO_REGION := Rect2(0, 176, 1024, 672)

var _viewport_size: Vector2
var _time: float = 0.0
var _dots_label: Label
var _progress_rect: Panel
var _progress_bg: Panel
var _skip_hint: Label
var _stars: Array = []          ## Array of {rect, speed, base_alpha}
var _load_started: bool = false
var _switched: bool = false
## Minimum time we hold the loader on screen even if the threaded load
## finishes instantly: prevents an ugly one-frame flash on fast desktops
## while still feeling snappy on phones.
const MIN_HOLD_SECONDS: float = 0.45
## The title card stays at least this long after the publisher splash ends (unless the player taps).
const TITLE_HOLD_SECONDS: float = 0.1

# --- Publisher splash ---
const MASCOT_PATH: String = "res://assets/sprites/brand/shimmy_mascot.png"
const BRAND_FONT_PATH: String = "res://assets/fonts/Fredoka.ttf"
## Total splash length, fade-out included. Max time the splash can add.
const SPLASH_SECONDS: float = 1.8
## Cross-fade from splash to the loader at the end of the splash.
const SPLASH_FADE_SECONDS: float = 0.3
## Faster cross-fade used when the player taps to skip.
const SPLASH_SKIP_FADE_SECONDS: float = 0.2

## Holds every loader node (emblem, bar, dots). Hidden during the splash.
var _loader_root: Node2D
## Holds every splash node; freed once the splash has faded out.
var _splash_root: Node2D
var _mascot: Sprite2D
var _mascot_base_pos: Vector2
var _sparkles: Array = []       ## Array of {node, phase, speed}
var _splash_time: float = 0.0
var _splash_ending: bool = false
## True once the splash has fully faded out (or there was none). Gates the switch.
var _splash_done: bool = false
var _splash_done_at: float = 0.0
## A tap after the splash: do not wait out the rest of the title hold.
var _hold_skipped: bool = false
## 1.0, or 0.0 with reduce motion (SbPrefs).
var _motion: float = 1.0
var _presents_y: float = 0.0
## Title splash: wanted until its script fails to load; the node once it is on the root.
var _title_wanted: bool = true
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
	_viewport_size = get_viewport_rect().size
	_motion = 0.0 if SbPrefs.reduce_motion() else 1.0
	_hush_boot_music.call_deferred()
	_build_bg()
	_spawn_stars()
	_build_splash()
	_late_build.call_deferred()
	# Kick off the threaded load on the very next frame so the loader has
	# already drawn at least once before we start hammering the disk.
	call_deferred("_start_load")


func _start_load() -> void:
	_load_started = true
	ResourceLoader.load_threaded_request(START_SCENE_PATH)
	if ResourceLoader.load_threaded_request(TITLE_SCRIPT_PATH) != OK:
		_title_wanted = false
	# Warm the audio cache in the background while the threaded scene load
	# is running. AudioManager defers all its MP3 decodes now, so this is
	# the right place to pay that cost: loader is already on screen, the
	# main thread is mostly idle waiting on the scene load.
	if Engine.has_singleton("AudioManager") or get_node_or_null("/root/AudioManager") != null:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("warm_assets"):
			am.call_deferred("warm_assets")


# --- UI build ---

func _build_bg() -> void:
	# Solid background: the first frame is the game's dark blue, never gray.
	var bg := ColorRect.new()
	bg.color = SbTheme.BG
	bg.size = _viewport_size
	bg.position = Vector2.ZERO
	bg.z_index = -10
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Everything below belongs to the loader look and starts invisible while
	# the publisher splash plays; it fades in when the splash fades out.
	_loader_root = Node2D.new()
	_loader_root.modulate.a = 0.0
	add_child(_loader_root)


## Second frame: emblem, progress bar, kit labels ("loading", "presents", "TAP TO SKIP").
func _late_build() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_build_loader()
	_build_presents()
	_build_skip_hint()


func _build_loader() -> void:
	var vw: float = _viewport_size.x
	var vh: float = _viewport_size.y
	# The game emblem, the same picture the engine shows while it starts.
	var logo_w: float = minf(vw - 2.0 * SbTheme.SPACE_L, 720.0)
	var logo_h: float = logo_w * LOGO_REGION.size.y / LOGO_REGION.size.x
	var logo_tex: Texture2D = load(LOGO_PATH) as Texture2D
	var logo_y: float = vh * 0.44 - logo_h * 0.5
	if logo_tex != null:
		var at := AtlasTexture.new()
		at.atlas = logo_tex
		at.region = LOGO_REGION
		var logo := TextureRect.new()
		logo.name = "Logo"
		logo.texture = at
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.position = Vector2((vw - logo_w) * 0.5, logo_y)
		logo.size = Vector2(logo_w, logo_h)
		_loader_root.add_child(logo)

	# Progress bar: a chunky kit track with a yellow fill.
	var bar_w: float = minf(vw * 0.6, 520.0)
	var bar_h: float = float(SbTheme.SPACE_M)
	var bar_x: float = (vw - bar_w) * 0.5
	var bar_y: float = logo_y + logo_h + SbTheme.SPACE_L
	_progress_bg = Panel.new()
	_progress_bg.name = "ProgressTrack"
	_progress_bg.add_theme_stylebox_override(&"panel", _bar_style(SbTheme.BG.lerp(SbTheme.PANEL, 0.6), true))
	_progress_bg.size = Vector2(bar_w, bar_h)
	_progress_bg.position = Vector2(bar_x, bar_y)
	_progress_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loader_root.add_child(_progress_bg)
	_progress_rect = Panel.new()
	_progress_rect.name = "ProgressFill"
	_progress_rect.add_theme_stylebox_override(&"panel", _bar_style(SbTheme.PRIMARY, false))
	_progress_rect.size = Vector2(bar_h, bar_h)
	_progress_rect.position = Vector2(bar_x, bar_y)
	_progress_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loader_root.add_child(_progress_rect)

	# Animated "loading" label
	_dots_label = SbKit.label(tr("loading"), SbTheme.BODY, SbTheme.MUTED, "center", "line")
	_dots_label.name = "Loading"
	_dots_label.size = Vector2(vw, SbTheme.BODY * 1.6)
	_dots_label.position = Vector2(0, bar_y + bar_h + SbTheme.SPACE_S)
	_loader_root.add_child(_dots_label)


func _bar_style(fill: Color, outlined: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(int(SbTheme.SPACE_M * 0.5))
	if outlined:
		s.set_border_width_all(SbTheme.OUTLINE_W)
		s.border_color = SbTheme.OUTLINE
	return s


## "TAP TO SKIP" from the first frame, above the safe bottom edge.
func _build_skip_hint() -> void:
	var ins := SbKit.safe_insets(get_viewport())
	_skip_hint = SbKit.label(tr("TAP TO SKIP"), SbTheme.SMALL, SbTheme.MUTED, "center", "line")
	_skip_hint.name = "SkipHint"
	_skip_hint.size = Vector2(_viewport_size.x, SbTheme.SMALL * 1.6)
	_skip_hint.position = Vector2(0, _viewport_size.y - float(ins.bottom) - SbTheme.SPACE_XL - _skip_hint.size.y)
	add_child(_skip_hint)


# --- Publisher splash ("Shimonster presents") ---
# Beats (seconds from Boot mount):
#   0.00-0.70  mascot elastic pop, scale 0 -> 1 (then continuous bob/wobble)
#   0.30+      sparkles fade in and twinkle around the mascot
#   0.35-1.15  "SHIMONSTER" letters drop in, 0.05 s stagger, back ease
#   1.15-1.55  "presents" fades in
#   2.05-2.40  splash fades out, the loader fades in
func _build_splash() -> void:
	var vw: float = _viewport_size.x
	var vh: float = _viewport_size.y
	_splash_root = Node2D.new()
	add_child(_splash_root)

	# Mascot: height ~32% of the viewport, centred a bit above the middle.
	var mascot_h: float = minf(vh * 0.32, vw * 0.6)
	var mascot_tex: Texture2D = load(MASCOT_PATH) as Texture2D
	_mascot_base_pos = Vector2(vw * 0.5, vh * 0.36)
	var target_scale := Vector2.ONE
	if mascot_tex != null:
		_mascot = Sprite2D.new()
		_mascot.texture = mascot_tex
		_mascot.centered = true
		var s: float = mascot_h / float(mascot_tex.get_height())
		target_scale = Vector2(s, s)
		_mascot.scale = Vector2.ZERO
		_mascot.position = _mascot_base_pos
		_splash_root.add_child(_mascot)
		if _motion == 0.0:
			_mascot.scale = target_scale
		else:
			var mt := _mascot.create_tween()
			mt.tween_property(_mascot, "scale", target_scale, 0.50) \
				.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	_spawn_sparkles(mascot_h)

	# Wordmark: one Label per letter so they can drop in with a stagger.
	var brand_font := _make_brand_font()
	var word: String = "SHIMONSTER"
	var font_size: int = int(minf(vw * 0.13, SbTheme.DISPLAY * 1.5))
	var word_w: float = brand_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if word_w > vw * 0.84:
		font_size = int(font_size * (vw * 0.84) / word_w)
		word_w = brand_font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var word_y: float = _mascot_base_pos.y + mascot_h * 0.5 + vh * 0.015
	var x: float = (vw - word_w) * 0.5
	var drop: float = vh * 0.05
	for i in word.length():
		var ch: String = word[i]
		var lbl := Label.new()
		lbl.text = ch
		lbl.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_override("font", brand_font)
		lbl.add_theme_font_size_override("font_size", font_size)
		lbl.add_theme_color_override("font_color", SbTheme.TEXT)
		lbl.add_theme_color_override("font_outline_color", SbTheme.OUTLINE)
		lbl.add_theme_constant_override("outline_size", SbTheme.TEXT_OUTLINE + 4)
		lbl.add_theme_color_override("font_shadow_color", Color(SbTheme.SECONDARY, 0.6))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", max(2, int(font_size * 0.07)))
		lbl.add_theme_constant_override("shadow_outline_size", max(4, int(font_size * 0.16)))
		lbl.position = Vector2(x, word_y)
		_splash_root.add_child(lbl)
		x += brand_font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if _motion == 0.0:
			continue
		var lt := lbl.create_tween()
		lbl.position.y = word_y - drop
		lbl.modulate.a = 0.0
		var delay: float = 0.08 + i * 0.025
		lt.set_parallel(true)
		lt.tween_property(lbl, "position:y", word_y, 0.28).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lt.tween_property(lbl, "modulate:a", 1.0, 0.15).set_delay(delay)

	_presents_y = word_y + font_size * 1.45 + SbTheme.SPACE_S


## "presents": small, muted, fades in after the wordmark lands (built on the second frame, kit label).
func _build_presents() -> void:
	if _splash_root == null:
		return
	var vw: float = _viewport_size.x
	var presents := SbKit.label(tr("presents"), SbTheme.BODY, SbTheme.TEXT, "center", "line")
	presents.name = "Presents"
	presents.size = Vector2(vw, SbTheme.BODY * 1.6)
	presents.position = Vector2(0, _presents_y)
	_splash_root.add_child(presents)
	var pt := SbKit.tween(presents)
	if pt != null:
		presents.modulate.a = 0.0
		pt.tween_property(presents, "modulate:a", 1.0, 0.25).set_delay(maxf(0.0, 0.40 - _splash_time))


## Fredoka at weight 700 via FontVariation; falls back to the plain file.
func _make_brand_font() -> Font:
	var base: Font = load(BRAND_FONT_PATH) as Font
	if base == null:
		return ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return fv


## Soft four-point sparkles orbiting the mascot; twinkled in _process.
func _spawn_sparkles(mascot_h: float) -> void:
	var count: int = 8
	for i in count:
		var p := Polygon2D.new()
		var r: float = mascot_h * randf_range(0.035, 0.06)
		var t: float = r * 0.28
		p.polygon = PackedVector2Array([
			Vector2(0, -r), Vector2(t, -t), Vector2(r, 0), Vector2(t, t),
			Vector2(0, r), Vector2(-t, t), Vector2(-r, 0), Vector2(-t, -t),
		])
		p.color = SbTheme.PRIMARY.lerp(SbTheme.TEXT, randf_range(0.3, 0.9))
		var ang: float = TAU * float(i) / float(count) + randf_range(-0.3, 0.3)
		var dist: float = mascot_h * randf_range(0.55, 0.72)
		p.position = _mascot_base_pos + Vector2(cos(ang) * dist * 1.1, sin(ang) * dist * 0.85)
		p.scale = Vector2.ZERO
		_splash_root.add_child(p)
		_sparkles.append({"node": p, "phase": randf() * TAU, "speed": randf_range(3.0, 5.5)})


## Per-frame splash motion: mascot bob/wobble, sparkle twinkle, auto end.
func _process_splash(delta: float) -> void:
	if _splash_root == null:
		return
	_splash_time += delta
	var m: float = _motion
	if _mascot != null:
		_mascot.position = _mascot_base_pos + Vector2(0, sin(_splash_time * 3.2) * _viewport_size.y * 0.008 * m)
		_mascot.rotation = sin(_splash_time * 2.1) * deg_to_rad(3.0) * m
	var sparkle_in: float = clamp((_splash_time - 0.15) / 0.3, 0.0, 1.0) if m > 0.0 else 1.0
	for sp in _sparkles:
		var node: Polygon2D = sp["node"]
		var tw: float = 0.5 + 0.5 * sin(_splash_time * sp["speed"] + sp["phase"]) if m > 0.0 else 1.0
		node.scale = Vector2.ONE * (0.35 + 0.65 * tw) * sparkle_in
		node.rotation += delta * 0.8 * m
		node.modulate.a = (0.35 + 0.65 * tw) * sparkle_in
	if not _splash_ending and _splash_time >= SPLASH_SECONDS - SPLASH_FADE_SECONDS:
		_end_splash(SPLASH_FADE_SECONDS)


## Cross-fade splash -> loader. Safe to call more than once.
func _end_splash(fade: float) -> void:
	if _splash_ending:
		return
	_splash_ending = true
	if _try_start_title():
		_loader_root.visible = false		# the title splash covers it; its fade-in would only flicker
	var t: Tween = create_tween() if _motion > 0.0 else null
	if t == null:
		if _splash_root != null:
			_splash_root.modulate.a = 0.0
		_loader_root.modulate.a = 1.0
		_on_splash_faded()
		return
	t.set_parallel(true)
	if _splash_root != null:
		t.tween_property(_splash_root, "modulate:a", 0.0, fade)
	# Loader starts in the second half so the two layouts don't overlap.
	t.tween_property(_loader_root, "modulate:a", 1.0, fade * 0.5).set_delay(fade * 0.5)
	t.chain().tween_callback(_on_splash_faded)


func _on_splash_faded() -> void:
	_splash_done = true
	_splash_done_at = _time
	_sparkles.clear()
	_mascot = null
	if _splash_root != null:
		_splash_root.queue_free()
		_splash_root = null


## Tap or click anywhere: during the splash it ends the splash; after it, it ends the title hold.
## _input (not _unhandled_input) because the full-screen background stops GUI mouse events.
func _input(event: InputEvent) -> void:
	# A left click or a touch; a mouse wheel notch is not a tap.
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not pressed or _switched:
		return
	get_viewport().set_input_as_handled()
	if not _splash_ending:
		_end_splash(SPLASH_SKIP_FADE_SECONDS)
	elif _splash_done:
		_hold_skipped = true


# --- Tiny background star layer ---
# We can't use Starfield.gd here because that would defeat the whole point
# (it pulls in textures). A handful of slowly-drifting ColorRects is enough
# to make the loader feel like part of the game and not a static splash.
func _spawn_stars() -> void:
	for i in 40:
		var r := ColorRect.new()
		var s: float = randf_range(1.0, 3.0)
		r.size = Vector2(s, s)
		r.position = Vector2(randf() * _viewport_size.x, randf() * _viewport_size.y)
		var a: float = randf_range(0.25, 0.85)
		r.color = Color(SbTheme.TEXT, a)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		_stars.append({"rect": r, "speed": randf_range(12.0, 60.0), "base_alpha": a})


func _process(delta: float) -> void:
	_time += delta
	_process_splash(delta)

	# Drift stars downward, wrap at bottom: same direction as in-game so the
	# transition into StartScreen reads as one continuous starfield.
	var m: float = _motion
	for s in _stars:
		var r: ColorRect = s["rect"]
		r.position.y += s["speed"] * delta * m
		if r.position.y > _viewport_size.y:
			r.position.y = -4.0
			r.position.x = randf() * _viewport_size.x
		# Subtle twinkle so the field doesn't feel dead
		var ba: float = s["base_alpha"]
		var twinkle: float = 0.85 + 0.15 * sin(_time * 3.0 + r.position.x * 0.1) * m
		r.color.a = ba * twinkle

	# Animated dots after "loading"
	if _dots_label != null:
		var n: int = int(_time * 2.4) % 4
		_dots_label.text = tr("loading") + ".".repeat(n)

	# Poll the threaded load. Advance the progress bar to whatever the
	# loader reports (0..1), and when the load completes AND we've held
	# for the minimum time, swap to StartScreen.
	if not _load_started or _switched:
		return
	var progress: Array = []
	var status: int = ResourceLoader.load_threaded_get_status(START_SCENE_PATH, progress)
	var pct: float = 0.0
	if progress.size() > 0:
		pct = float(progress[0])
	if _progress_rect != null and _progress_bg != null:
		_progress_rect.size.x = maxf(_progress_bg.size.y, _progress_bg.size.x * clamp(pct, 0.05, 1.0))

	# Also wait for the publisher splash to finish (or be skipped), and the title hold (or a tap).
	var held: bool = _hold_skipped or _time - _splash_done_at >= TITLE_HOLD_SECONDS
	if _title_wanted:
		# the title splash, not the hold, decides when the menu opens: when its end frame is on screen
		if _title == null and _splash_ending:
			_try_start_title()
		held = _title != null and bool(_title.get("is_done"))
	if status == ResourceLoader.THREAD_LOAD_LOADED and _time >= MIN_HOLD_SECONDS and _splash_done and held:
		if not _title_wanted:
			_restart_music()
		var packed: PackedScene = ResourceLoader.load_threaded_get(START_SCENE_PATH) as PackedScene
		if packed != null:
			_switched = true
			get_tree().change_scene_to_packed(packed)
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		# Fall back to the path-based loader so the player still gets to
		# the menu even if the threaded request hit a snag.
		_switched = true
		if _title == null:
			_restart_music()
		get_tree().change_scene_to_file(START_SCENE_PATH)


# --- Title splash hand-over ---

## Puts SplashTitle on the root once its script (and the art and sting it preloads) is loaded. False while it is
## still loading; a failed load turns the title splash off for this launch (the loader then works as before).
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


## The menu music would start under the publisher splash and then fight the sting: stop it at once (it is at
## -60 dB, two frames into its fade-in). SplashTitle starts it again at the hand-over; the fallback does too.
func _hush_boot_music() -> void:
	await get_tree().process_frame
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("stop_music") and _title_wanted:
		am.call("stop_music", 0.05)


func _restart_music() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.call("play_music", am.get("BG_MUSIC"), 2.0)
