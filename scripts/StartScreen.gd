extends Node2D
class_name StartScreen
## Pre-game start menu, the first scene after Boot.
##
## Built on the UI kit (SbKit / SbTheme / SbPrefs, docs/UI_KIT.md) on 27/11/2026. Display only: what each
## button does, what is saved and when, and every network call are the same as before the restyle.
##
##   CONTINUE: SECTOR n  primary when a run is saved (_on_continue, unchanged)
##   NEW GAME            primary for a new player; with a saved run it asks first, then _on_new_game (unchanged)
##   LEADERBOARD, CO-OP  staged: shown after the first finished run, each with a NEW badge once (one per visit);
##                       players who already had a save, a best score or a pilot name see them at once
##   gear                settings popup (language, controls side, joystick, vibration, reduce motion, tips, play stats)
##   EXIT                only where the app can close itself (not iOS)
##
## The layout is containers inside the kit's safe frame, so it fills a tall phone and a tablet with no empty band.
## The hero is a key-art slot: KEYART_PATH when that file exists, else the clean logo over the player ship.
## The run result card and the first-launch pilot name prompt are OnlineUI's (open_last_run / open_name_prompt,
## moved to the kit by the online screen pass); this screen only opens them, with the same triggers as before.

const StarfieldScript := preload("res://scripts/Starfield.gd")
const OnlineUIScript := preload("res://scripts/OnlineUI.gd")
const MAIN_SCENE_PATH: String = "res://scenes/main/Main.tscn"
## Preloaded so the new-game / continue transition swaps in instantly. With
## a runtime change_scene_to_file() call, Godot does the disk load + parse on
## the main thread AFTER freeing StartScreen, leaving the screen blank (grey
## clear color) for several seconds while Main.tscn instantiates. Preloading
## moves all of that cost to script-compile time so the transition is snappy.
const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")
## New key art (not made yet). When this file exists it fills the screen behind the menu.
const KEYART_PATH: String = "res://assets/sprites/ui/keyart_start.png"
## Temporary hero, made of existing art: the clean emblem over the player ship.
const LOGO_PATH: String = "res://assets/sprites/ui/gamelogo.png"
const SHIP_PATH: String = "res://assets/sprites/playership.png"
## The emblem sits in the middle band of its 1024x1024 image: only that band is drawn.
const LOGO_REGION := Rect2(0, 176, 1024, 672)

## SbPrefs keys of the staged reveal (display only, never in settings.cfg or the save).
const PREF_STAGE := "menu_stage"			## "" (never opened), "new" (simple menu), "full" (had played before)
const PREF_RUN_DONE := "menu_run_done"		## true once a finished run has been seen
const PREF_LB_NEW_SHOWN := "menu_lb_new_shown"
const PREF_COOP_NEW_SHOWN := "menu_coop_new_shown"

var _viewport_size: Vector2
var _starfield: Node2D
var _continue_btn: Button
var _new_btn: Button
var _lb_btn: Button
var _coop_btn: Button
var _exit_btn: Button
var _gear_btn: Button
var _side_btn: Button
## The CanvasLayer of the open settings popup (null when settings are closed). Read by tools.
var _settings_layer: CanvasLayer
var _settings_popup: SbKit.SbPopup
var _lang_popup: SbKit.SbPopup
var _lang_scroll: SbKit.SbScroll
var _stats_btn: Button
var _joy_btn: Button
var _haptic_btn: Button
var _motion_btn: Button
var _tips_btn: Button
## MUSIC / SOUND level readouts (filled pips) in the settings popup.
var _music_pips: Control
var _sound_pips: Control
var _online_ui: CanvasLayer
var _coop_ui: Node = null
## CanvasLayer that holds the menu (hero, buttons). Slides away when a run starts.
var _menu_layer: CanvasLayer
var _menu_root: Control
## Layer for this screen's own kit popups (new-game and exit confirms).
var _popup_layer: CanvasLayer
var _hero: Control
var _ship_holder: Control
var _ship: TextureRect
var _logo: TextureRect
var _confirm_popup: SbKit.SbPopup
## True after the player has clicked NEW GAME / CONTINUE: blocks further
## input so the player can't double-trigger the transition.
var _transitioning: bool = false
## Staged reveal of this visit (tests read them).
var show_leaderboard: bool = true
var show_coop: bool = true
var new_badge_on: String = ""		## "leaderboard", "coop" or ""


## DEV (debug builds, desktop): drive the co-op lobby from the command line.
##   -- --lobby=http://127.0.0.1:24600 --name=ACE --coop_auto=menu|friend|join|quick [--pid=<uuid>] [--autopilot] [--coopshots=2]
## (never use --shots / --beats: those belong to scripts/tools/ShotDirector.gd)
func _coop_dev_args() -> void:
	if not OS.is_debug_build():
		return
	var auto: String = ""
	var pilot_wanted: bool = false
	var pilot_args := {"autopilot": false, "shot_every": 0.0, "name": "Pilot"}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		match kv[0]:
			"lobby":
				if kv.size() > 1: LobbyApi.url_override = a.trim_prefix("--lobby=")
			"name":
				if kv.size() > 1:
					CoopSession.name_override = kv[1]
					pilot_args["name"] = kv[1]
			"coop_auto":
				if kv.size() > 1: auto = kv[1]
			"pid":
				if kv.size() > 1: LobbyApi.player_id_override = kv[1]
			"scan":   # offer the QR scanner on desktop too (it is phones-only otherwise)
				load("res://scripts/net/CoopLobbyUI.gd").scan_on_desktop = true
			"autopilot":
				pilot_args["autopilot"] = true
				pilot_wanted = true
			"coopshots":
				if kv.size() > 1:
					pilot_args["shot_every"] = float(kv[1])
					pilot_wanted = true
	if pilot_wanted and get_tree().root.get_node_or_null("CoopDevPilot") == null:
		var h: Node = load("res://scripts/net/CoopDevPilot.gd").new()
		h.name = "CoopDevPilot"
		h.pilot = str(pilot_args["name"])
		h.autopilot = bool(pilot_args["autopilot"])
		h.shot_every = float(pilot_args["shot_every"])
		get_tree().root.add_child.call_deferred(h)
	if auto != "" and not _coop_dev_done:
		_coop_dev_done = true
		_coop_ui.dev_auto.call_deferred(auto)

static var _coop_dev_done: bool = false


func _ready() -> void:
	_viewport_size = get_viewport_rect().size
	# Make sure the tree isn't still paused from a prior session
	get_tree().paused = false
	# Backstop: a death cinematic interrupted by a scene change must never
	# leave the menu (or the next run) in slow motion.
	Engine.time_scale = 1.0
	_spawn_starfield()
	_build_ui()
	set_process(true)


# --- Drifting starfield ---

func _spawn_starfield() -> void:
	_starfield = StarfieldScript.new()
	_starfield.level = 1
	if "warp_factor" in _starfield:
		_starfield.warp_factor = 0.0
	add_child(_starfield)
	# The sector nebula band is sized for the gameplay field and shows as a stripe across the tall menu: off here.
	for k in ["_nebula_top", "_nebula_bottom"]:
		if k in _starfield:
			_starfield.set(k, Color(0, 0, 0, 0))


## The menu hides while an OnlineUI / co-op overlay is open, so no ghost of it shows through their dim.
## (Kit popups need nothing: their veil is opaque.)
func _process(_delta: float) -> void:
	if _menu_root == null:
		return
	var covered := false
	if _online_ui != null and is_instance_valid(_online_ui) and _online_ui.is_open():
		covered = true
	if _coop_ui != null and is_instance_valid(_coop_ui) and _coop_ui.get("_root") != null:
		covered = true
	if _menu_root.visible == covered:
		_menu_root.visible = not covered


# --- Staged reveal ---

## Which optional buttons this visit shows. Reads game state, writes only SbPrefs display flags.
func _decide_reveal() -> void:
	var stage := str(SbPrefs.get_value(PREF_STAGE, ""))
	var played_before: bool = GameState.has_active_run or GameState.high_score > 0 or Online.has_custom_name() \
			or not GameState.last_run.is_empty() or GameState.won_once
	if stage == "":
		# First visit since the kit menu: anyone who already played keeps the whole menu, with no badges.
		stage = "full" if played_before else "new"
		SbPrefs.set_value(PREF_STAGE, stage)
		if stage == "full":
			SbPrefs.set_value(PREF_LB_NEW_SHOWN, true)
			SbPrefs.set_value(PREF_COOP_NEW_SHOWN, true)
	var run_done: bool = bool(SbPrefs.get_value(PREF_RUN_DONE, false))
	if not run_done and (GameState.high_score > 0 or not GameState.last_run.is_empty() or GameState.won_once):
		run_done = true
		SbPrefs.set_value(PREF_RUN_DONE, true)
	var open := stage == "full" or run_done
	show_leaderboard = open
	show_coop = open and LobbyApi.available()
	new_badge_on = ""
	# One NEW badge per visit: the leaderboard first, co-op on a later visit.
	if show_leaderboard and not bool(SbPrefs.get_value(PREF_LB_NEW_SHOWN, false)):
		new_badge_on = "leaderboard"
		SbPrefs.set_value(PREF_LB_NEW_SHOWN, true)
	elif show_coop and not bool(SbPrefs.get_value(PREF_COOP_NEW_SHOWN, false)):
		new_badge_on = "coop"
		SbPrefs.set_value(PREF_COOP_NEW_SHOWN, true)


# --- Foreground UI ---

func _build_ui() -> void:
	_decide_reveal()
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_menu_layer = layer
	_menu_root = Control.new()
	_menu_root.name = "MenuRoot"
	_menu_root.theme = SbTheme.make_theme()
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_menu_root)

	var keyart: Texture2D = load(KEYART_PATH) as Texture2D if ResourceLoader.exists(KEYART_PATH) else null
	if keyart != null:
		var art := TextureRect.new()
		art.name = "KeyArt"
		art.texture = keyart
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_menu_root.add_child(art)
		_menu_root.add_child(_bottom_scrim())

	var frame := SbKit.safe_frame(SbTheme.SPACE_M)
	_menu_root.add_child(frame)
	var col := VBoxContainer.new()
	col.name = "Column"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	frame.add_child(col)

	# Top bar: the gear on the right (start side in a right-to-left language is still the right: layout is LTR).
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var top_space := Control.new()
	top_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_space)
	_gear_btn = SbKit.icon_button("gear", "SettingsButton")
	_gear_btn.pressed.connect(_open_settings)
	top.add_child(_gear_btn)

	# Hero: fills whatever height the buttons leave, so there is never an empty band.
	_hero = Control.new()
	_hero.name = "Hero"
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero.custom_minimum_size = Vector2(0, 240)
	_hero.clip_contents = false
	col.add_child(_hero)
	_build_hero(keyart != null)

	var tagline := SbKit.label(tr("%d SECTORS  ·  ONE SHIP  ·  BREAK THE SKY") % GameState.MAX_LEVEL,
			SbTheme.SMALL, SbTheme.PRIMARY, "center", "line")
	tagline.name = "Tagline"
	col.add_child(tagline)

	var best: Control = null
	if GameState.high_score > 0:
		best = HBoxContainer.new()
		best.name = "BestRow"
		best.alignment = BoxContainer.ALIGNMENT_CENTER
		best.mouse_filter = Control.MOUSE_FILTER_IGNORE
		best.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
		best.add_child(SbKit.icon("star", SbTheme.SMALL + 8, SbTheme.PRIMARY))
		var bl := SbKit.label(tr("BEST RUN: %s") % SbKit.fmt_int(GameState.high_score), SbTheme.BODY, SbTheme.TEXT, "center", "line")
		bl.name = "BestLabel"
		# kit labels have no width of their own (min 1): give it its text width so the row does not squeeze it
		var bt_w: float = SbTheme.body_font().get_string_size(bl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.BODY).x + 2.0
		bl.custom_minimum_size.x = minf(bt_w, _viewport_size.x - 2.0 * SbTheme.SPACE_XL - SbTheme.SMALL)
		best.add_child(bl)
		col.add_child(best)

	# Buttons, at most 720 wide, centred (a tablet gets a column, not a stretched bar).
	var avail: float = _viewport_size.x - 2.0 * SbTheme.SPACE_M - _side_insets()
	var bw: float = minf(720.0, avail)
	var buttons := VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.custom_minimum_size = Vector2(bw, 0)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buttons.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	col.add_child(buttons)
	var arrive: Array = [_logo, _ship_holder, tagline, best]

	if GameState.has_active_run:
		_continue_btn = SbKit.button(tr("CONTINUE: SECTOR %d") % GameState.current_level, "primary")
		_continue_btn.name = "ContinueButton"
		_continue_btn.pressed.connect(_on_continue)
		buttons.add_child(_continue_btn)
		arrive.append(_continue_btn)
	_new_btn = SbKit.button(tr("NEW GAME"), "secondary" if GameState.has_active_run else "primary")
	_new_btn.name = "NewGameButton"
	_new_btn.pressed.connect(_on_new_game_pressed)
	buttons.add_child(_new_btn)
	arrive.append(_new_btn)

	if show_leaderboard or show_coop:
		var row := HBoxContainer.new()
		row.name = "OnlineRow"
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
		buttons.add_child(row)
		if show_leaderboard:
			_lb_btn = SbKit.button(tr("LEADERBOARD"), "secondary")
			_lb_btn.name = "LeaderboardButton"
			_lb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_lb_btn.pressed.connect(func() -> void:
				if not _transitioning:
					_drop_badge(_lb_btn)
					_online_ui.open_leaderboard())
			row.add_child(_lb_btn)
			arrive.append(_lb_btn)
		if show_coop:
			_coop_btn = SbKit.button(tr("CO-OP"), "secondary")
			_coop_btn.name = "CoopButton"
			_coop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_coop_btn.pressed.connect(func() -> void:
				if not _transitioning:
					_drop_badge(_coop_btn)
					_coop_ui.open_menu())
			row.add_child(_coop_btn)
			arrive.append(_coop_btn)
	if GameState.app_can_quit:
		_exit_btn = SbKit.button(tr("EXIT"), "quiet")
		_exit_btn.name = "ExitButton"
		_exit_btn.add_theme_color_override(&"font_color", SbTheme.DANGER)
		_exit_btn.add_theme_color_override(&"font_hover_color", SbTheme.DANGER)
		_exit_btn.add_theme_color_override(&"font_pressed_color", SbTheme.DANGER)
		_exit_btn.add_theme_color_override(&"font_focus_color", SbTheme.DANGER)
		_exit_btn.custom_minimum_size.x = maxf(SbTheme.MIN_TOUCH.x, bw * 0.5 - SbTheme.SPACE_S * 0.5)
		_exit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_exit_btn.pressed.connect(_on_exit)
		buttons.add_child(_exit_btn)
		arrive.append(_exit_btn)
	arrive.append(_gear_btn)

	if new_badge_on == "leaderboard" and _lb_btn != null:
		SbKit.badge(_lb_btn, tr("NEW!"), SbTheme.GOOD)
	elif new_badge_on == "coop" and _coop_btn != null:
		SbKit.badge(_coop_btn, tr("NEW!"), SbTheme.GOOD)

	_popup_layer = CanvasLayer.new()
	_popup_layer.name = "PopupLayer"
	_popup_layer.layer = 40
	add_child(_popup_layer)
	var back := SbKit.back_catcher()
	back.back_unhandled.connect(_on_back)
	add_child(back)

	_online_ui = OnlineUIScript.new()
	_online_ui.host = self
	add_child(_online_ui)
	_coop_ui = preload("res://scripts/net/CoopLobbyUI.gd").new()
	_coop_ui.host = self
	add_child(_coop_ui)
	_coop_dev_args()
	if not GameState.last_run.is_empty():
		_online_ui.call_deferred("open_last_run")
	elif Online.should_ask_name():
		# First launch (9/11): ask the pilot's name once. LATER keeps the
		# server's Pilot-#### name; the prompt stays reachable from the
		# leaderboard screen.
		_online_ui.call_deferred("open_name_prompt", Callable(), true)

	var list: Array = []
	for n in arrive:
		if n != null:
			list.append(n)
	SbKit.arrive(list)
	_start_hero_motion()


func _side_insets() -> float:
	var ins := SbKit.safe_insets(get_viewport())
	return float(ins.left) + float(ins.right)


## Key art: only the emblem in the slot. No key art yet: emblem over the player ship with a soft blue glow.
func _build_hero(has_keyart: bool) -> void:
	var logo_tex: Texture2D = load(LOGO_PATH) as Texture2D
	if not has_keyart:
		var ship_tex: Texture2D = load(SHIP_PATH) as Texture2D
		if ship_tex != null:
			_ship_holder = Control.new()
			_ship_holder.name = "ShipHolder"
			_ship_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hero.add_child(_ship_holder)
			var glow := TextureRect.new()
			glow.name = "Glow"
			glow.texture = _glow_texture()
			glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glow.stretch_mode = TextureRect.STRETCH_SCALE
			glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_ship_holder.add_child(glow)
			_ship = TextureRect.new()
			_ship.name = "Ship"
			_ship.texture = ship_tex
			_ship.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_ship.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_ship.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_ship_holder.add_child(_ship)
	if logo_tex != null:
		var at := AtlasTexture.new()
		at.atlas = logo_tex
		at.region = LOGO_REGION
		_logo = TextureRect.new()
		_logo.name = "Logo"
		_logo.texture = at
		_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hero.add_child(_logo)
	_hero.resized.connect(_layout_hero)


## Emblem at the top of the hero; the ship fills the rest and tucks under the emblem's lower edge.
func _layout_hero() -> void:
	if _hero == null:
		return
	var w: float = _hero.size.x
	var h: float = _hero.size.y
	var ratio: float = LOGO_REGION.size.x / LOGO_REGION.size.y
	var logo_h: float = 0.0
	if _logo != null:
		var lw: float = minf(minf(w, 760.0), h * (0.42 if _ship_holder != null else 0.9) * ratio)
		logo_h = lw / ratio
		_logo.position = Vector2((w - lw) * 0.5, 0.0)
		_logo.size = Vector2(lw, logo_h)
		_logo.pivot_offset = _logo.size * 0.5
	if _ship_holder != null:
		var top: float = logo_h * 0.72
		var s: float = minf(w * 1.1, h - top)		# the ship image has a wide empty margin
		_ship_holder.position = Vector2((w - s) * 0.5, top + (h - top - s) * 0.5)
		_ship_holder.size = Vector2(s, s)
		_ship_holder.pivot_offset = _ship_holder.size * 0.5
	if _logo != null:
		_logo.move_to_front()


## Radial glow in the ship blue, fading to nothing.
func _glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(SbTheme.SECONDARY, 0.45), Color(SbTheme.SECONDARY, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 128
	t.height = 128
	return t


## Darkens the bottom of the key art so the buttons stay readable.
func _bottom_scrim() -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(SbTheme.BG, 0.0), Color(SbTheme.BG, 0.85)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.5, 0.45)
	t.fill_to = Vector2(0.5, 1.0)
	var r := TextureRect.new()
	r.name = "Scrim"
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


## Slow float of the ship (none with reduce motion).
func _start_hero_motion() -> void:
	if _ship == null:
		return
	SbKit._stop(_ship, &"_bob")
	_ship.position.y = 0.0
	var tw := SbKit.tween(_ship)
	if tw == null:
		if not _ship.is_inside_tree():
			_ship.tree_entered.connect(_start_hero_motion, CONNECT_ONE_SHOT)
		return
	_ship.set_meta(&"_bob", tw)
	tw.set_loops()
	tw.tween_property(_ship, "position:y", -float(SbTheme.SPACE_S), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_ship, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _drop_badge(b: Control) -> void:
	if b == null:
		return
	for c in b.get_children():
		if c.name == "SbBadge":
			c.queue_free()


## Android back / Escape with no kit popup open.
func _on_back() -> void:
	if _transitioning:
		return
	if _online_ui != null and _online_ui.is_open():
		_online_ui.close()
		return
	if _coop_ui != null and _coop_ui.get("_root") != null:
		return		# the co-op screens own their way out (a room may be open)
	if GameState.app_can_quit:
		_confirm_exit()


func _confirm_exit() -> void:
	if _confirm_popup != null and is_instance_valid(_confirm_popup) and not _confirm_popup.closing:
		return
	var p := SbKit.popup(_popup_layer, tr("LEAVE THE GAME?"))
	p.name = "ExitConfirm"
	_confirm_popup = p
	var stay := SbKit.button(tr("KEEP PLAYING"), "primary")
	stay.name = "StayButton"
	stay.pressed.connect(func() -> void: p.close("button"))
	p.body.add_child(stay)
	var leave := SbKit.button(tr("EXIT"), "danger")
	leave.name = "ExitConfirmButton"
	leave.pressed.connect(_on_exit)
	p.body.add_child(leave)


## Display-level guard (27/11): with a saved run, NEW GAME asks first. Confirming calls _on_new_game unchanged.
func _on_new_game_pressed() -> void:
	if _transitioning:
		return
	if not GameState.has_active_run:
		_on_new_game()
		return
	if _confirm_popup != null and is_instance_valid(_confirm_popup) and not _confirm_popup.closing:
		return
	var p := SbKit.popup(_popup_layer, tr("START A NEW GAME?"))
	p.name = "NewGameConfirm"
	_confirm_popup = p
	p.body.add_child(SbKit.label(tr("Your saved run at sector %d will end.") % GameState.current_level,
			SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var keep := SbKit.button(tr("KEEP MY RUN"), "primary")
	keep.name = "KeepRunButton"
	keep.pressed.connect(func() -> void: p.close("button"))
	p.body.add_child(keep)
	var go := SbKit.button(tr("NEW GAME"), "danger")
	go.name = "ConfirmNewGameButton"
	go.pressed.connect(func() -> void:
		p.close("button")
		_on_new_game())
	p.body.add_child(go)


func _on_new_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	GameState.begin_run(randi_range(1, 2147483646))
	# Registers the run for the leaderboard in the background (gets a token);
	# play never waits for it. Offline = the run is simply not ranked.
	Online.start_run()
	_prepare_new_run()


## From the challenge-code screen: needs the server for the challenger's seed.
func start_challenge(code: String, target: int, who: String, msg: Label) -> void:
	if _transitioning:
		return
	_transitioning = true
	# begin_run wipes the solo run before the server answers. Keep a copy so a
	# failed challenge puts every field it changes back.
	var snap_money: int = GameState.money
	var snap_run_score: int = GameState.run_score
	var snap_run_seed: int = GameState.run_seed
	var snap_run_token: String = GameState.run_token
	var snap_run_sectors: Array = GameState.run_sectors.duplicate(true)
	var snap_challenge_code: String = GameState.challenge_code
	var snap_challenge_target: int = GameState.challenge_target
	var snap_challenge_name: String = GameState.challenge_name
	var snap_run_deaths: int = GameState.run_deaths
	var snap_sector_deaths: int = GameState.sector_deaths
	var snap_run_secs: float = GameState.run_secs
	var snap_beam_gift_given: bool = GameState.beam_gift_given
	var snap_mission_score: int = GameState.mission_score
	var snap_mission_money: int = GameState.mission_money
	var snap_mission_kills: int = GameState.mission_kills
	var snap_mission_damage_taken: int = GameState.mission_damage_taken
	var snap_dda_level: int = Dda.level
	var snap_dda_clean: int = Dda._clean_streak
	var snap_dda_waves: int = Dda._waves_in_window
	var snap_dda_hull: int = Dda._hull_lost_in_window
	var snap_dda_shield: int = Dda._shield_lost_in_window
	var snap_juice_combo: int = Juice.combo
	var snap_juice_last_ms: int = Juice._combo_last_ms
	GameState.begin_run(0, code, target, who)
	var r: Dictionary = await Online.start_run(code)
	if not r.get("success", false) or GameState.run_seed <= 0:
		_transitioning = false
		GameState.money = snap_money
		GameState.run_score = snap_run_score
		GameState.run_seed = snap_run_seed
		GameState.run_token = snap_run_token
		GameState.run_sectors = snap_run_sectors
		GameState.challenge_code = snap_challenge_code
		GameState.challenge_target = snap_challenge_target
		GameState.challenge_name = snap_challenge_name
		GameState.run_deaths = snap_run_deaths
		GameState.sector_deaths = snap_sector_deaths
		GameState.run_secs = snap_run_secs
		GameState.beam_gift_given = snap_beam_gift_given
		GameState.mission_score = snap_mission_score
		GameState.mission_money = snap_mission_money
		GameState.mission_kills = snap_mission_kills
		GameState.mission_damage_taken = snap_mission_damage_taken
		Dda.level = snap_dda_level
		Dda._clean_streak = snap_dda_clean
		Dda._waves_in_window = snap_dda_waves
		Dda._hull_lost_in_window = snap_dda_hull
		Dda._shield_lost_in_window = snap_dda_shield
		Juice.combo = snap_juice_combo
		Juice._combo_last_ms = snap_juice_last_ms
		if r.get("success", false):
			# The server answered but the seed is no good: Online.start_run already saved the wiped run,
			# so the restored solo run goes back on disk through the normal save.
			GameState.save_run_state()
		if is_instance_valid(msg):
			msg.text = tr("Could not start the challenge. Check your connection.")
		return
	_online_ui.close()
	_prepare_new_run()


func _prepare_new_run() -> void:
	GameState.lives = GameState.STARTING_LIVES
	GameState.current_level = 1
	GameState.clear_carry()
	Telemetry.start_run("new")
	GameState.clear_respawn()
	GameState.reset_mission_stats()
	# New Game means "new story from the beginning" — replay the intro
	# cutscene for returning players too. Anyone bored of it can tap SKIP.
	# Without this reset, a player who already watched the intro once would
	# never see it again even after starting a fresh run.
	GameState.intro_seen = false
	GameState.has_active_run = true
	# Persist the fresh-run state immediately so a crash-to-home-screen
	# right after New Game still lets Continue resume at sector 1.
	GameState.save_run_state()
	_animate_menu_out()


func _on_continue() -> void:
	if _transitioning:
		return
	if not GameState.has_active_run:
		return
	_transitioning = true
	GameState.resume_pending = true
	Telemetry.start_run("continue")
	_animate_menu_out()


## Slide the menu layer up off the screen, then switch to the gameplay scene. Through the kit: with reduce
## motion the switch is immediate.
func _animate_menu_out() -> void:
	if _menu_layer == null or not is_instance_valid(_menu_layer):
		get_tree().change_scene_to_packed(MAIN_SCENE)
		return
	# Block button clicks during the animation so the user can't re-trigger
	for c in _menu_layer.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween: Tween = SbKit.tween(_menu_layer)
	if tween == null:
		get_tree().change_scene_to_packed(MAIN_SCENE)
		return
	var slide_dur: float = 0.55
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(_menu_layer, "offset:y", -_viewport_size.y, slide_dur)
	tween.tween_property(_menu_layer, "rotation", -0.06, slide_dur)
	tween.set_parallel(false)
	tween.tween_callback(func() -> void:
		get_tree().change_scene_to_packed(MAIN_SCENE)
	)


# --- Settings popup ---

func _open_settings() -> void:
	if _transitioning or _settings_layer != null:
		return
	_settings_layer = CanvasLayer.new()
	_settings_layer.name = "SettingsLayer"
	_settings_layer.layer = 20
	add_child(_settings_layer)
	var p := SbKit.popup(_settings_layer, tr("SETTINGS"))
	p.name = "SettingsPopup"
	_settings_popup = p
	p.closed.connect(func(_how: String) -> void: _close_settings())
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var lang_btn := _setting_row(rows, "LanguageButton", _lang_text(), _open_language_picker)
	lang_btn.set_meta(&"lang_row", true)
	_side_btn = _setting_row(rows, "SideButton", _side_text(), _on_side)
	_joy_btn = _setting_row(rows, "JoystickButton", _joy_text(), _on_joy)
	_haptic_btn = _setting_row(rows, "VibrationButton", _haptic_text(), _on_haptic)
	_motion_btn = _setting_row(rows, "ReduceMotionButton", _motion_text(), _on_motion)
	_tips_btn = _setting_row(rows, "TipsButton", _tips_text(), _on_tips)
	_music_pips = _volume_row(rows, "Music", tr("MUSIC"), AudioManager.get_music_volume, AudioManager.set_music_volume)
	_sound_pips = _volume_row(rows, "Sound", tr("SOUND"), AudioManager.get_sfx_volume, AudioManager.set_sfx_volume)
	_stats_btn = _setting_row(rows, "StatsButton", _stats_text(), _on_stats)
	var note := SbKit.label(tr("Play stats help us make the game better. They never include your name. No account, no ads."),
			SbTheme.SMALL, SbTheme.TEXT, "center", "para")
	note.name = "StatsNote"
	rows.add_child(note)
	var pid := SbKit.label(tr("Player ID: %s") % Telemetry.player_id.substr(0, 8), SbTheme.SMALL, SbTheme.MUTED, "center", "line")
	pid.name = "PlayerId"
	rows.add_child(pid)
	var scroll := _scroll_box(rows, _popup_body_room(p))
	scroll.name = "SettingsScroll"
	p.body.add_child(scroll)
	_tint_toggles()
	SbKit.arrive(rows.get_children())


## ON rows read green, OFF rows grey, so a child sees the state without reading the word.
func _tint_toggles() -> void:
	var states := [[_joy_btn, GameState.joystick_enabled], [_haptic_btn, GameState.haptics_enabled],
		[_motion_btn, SbPrefs.reduce_motion()], [_tips_btn, SbPrefs.tips_on()], [_stats_btn, Telemetry.enabled]]
	for st in states:
		var b: Button = st[0]
		if b == null:
			continue
		var col: Color = SbTheme.GOOD if bool(st[1]) else SbTheme.MUTED
		for k in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			b.add_theme_color_override(k, col)


func _setting_row(rows: VBoxContainer, node_name: String, text: String, cb: Callable, kind: String = "quiet") -> Button:
	var b := SbKit.button(text, kind)
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		var sc := rows.get_parent() as SbKit.SbScroll
		if sc != null and sc.blocked():
			return
		cb.call())
	rows.add_child(b)
	return b


## Height a scroll list may take inside a popup: the screen minus the safe insets, the popup's margins, its
## padding and its title row.
func _popup_body_room(_p: Node) -> float:
	var ins := SbKit.safe_insets(get_viewport())
	var h: float = _viewport_size.y - float(ins.top) - float(ins.bottom)
	return h - 2.0 * SbTheme.SPACE_M - 2.0 * SbTheme.SPACE_M - 12.0 - SbTheme.ICON_BUTTON.y - SbTheme.SPACE_M - SbTheme.SPACE_M


## A drag-scrollable box around `content`: as tall as the content, never taller than `max_h` (the kit list).
func _scroll_box(content: Control, max_h: float) -> SbKit.SbScroll:
	return SbKit.scroll_list(content, max_h)


## Volume steps: 0 (silent) to VOLUME_STEPS (as designed). The pips show the step.
const VOLUME_STEPS := 5


## One MUSIC / SOUND row: the word, [-], the level as pips, [+]. Sets the volume through AudioManager (which
## saves it); the kit click on +/- is the test sound at the new level. Returns the pips control.
func _volume_row(rows: VBoxContainer, what: String, text: String, getter: Callable, setter: Callable) -> Control:
	var row := HBoxContainer.new()
	row.name = what + "Row"
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := SbKit.label(text, SbTheme.BUTTON, SbTheme.TEXT, "start", "line")
	l.name = what + "Label"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var down := SbKit.icon_button("minus", what + "Down")
	var pips := _VolumePips.new()
	pips.name = what + "Level"
	pips.custom_minimum_size = Vector2(SbTheme.SPACE_L * VOLUME_STEPS, SbTheme.MIN_TOUCH.y)
	pips.steps = VOLUME_STEPS
	var up := SbKit.icon_button("plus", what + "Up")
	var show := func() -> void:
		var step: int = clampi(int(round(float(getter.call()) * VOLUME_STEPS)), 0, VOLUME_STEPS)
		pips.step = step
		pips.queue_redraw()
		down.disabled = step <= 0
		up.disabled = step >= VOLUME_STEPS
	var change := func(d: int) -> void:
		var sc := rows.get_parent() as SbKit.SbScroll
		if sc != null and sc.blocked():
			return
		var step: int = clampi(int(round(float(getter.call()) * VOLUME_STEPS)) + d, 0, VOLUME_STEPS)
		setter.call(float(step) / float(VOLUME_STEPS))
		show.call()
		SbKit.bump(pips, 0.08)
	down.pressed.connect(change.bind(-1))
	up.pressed.connect(change.bind(1))
	row.add_child(down)
	row.add_child(pips)
	row.add_child(up)
	rows.add_child(row)
	show.call()
	return pips


## Filled / empty bars for a volume step (a child reads the level without reading a number).
class _VolumePips extends Control:
	var steps := 5
	var step := 5

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var gap := float(SbTheme.SPACE_XS)
		var w := (size.x - gap * float(steps - 1)) / float(steps)
		for i in steps:
			var h := size.y * (0.35 + 0.5 * float(i + 1) / float(steps))
			var r := Rect2(Vector2(float(i) * (w + gap), (size.y - h) * 0.5), Vector2(w, h))
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(int(minf(w, h) * 0.3))
			box.set_border_width_all(SbTheme.OUTLINE_W)
			box.border_color = SbTheme.OUTLINE
			box.bg_color = SbTheme.GOOD if i < step else SbTheme.BG.lerp(SbTheme.PANEL, 0.3)
			draw_style_box(box, r)


func _lang_text() -> String:
	var name: String = tr("AUTO (%s)") % Lang.display_name(Lang.current) if GameState.language == "" else Lang.display_name(Lang.current)
	return tr("LANGUAGE: %s") % name


## Scrollable list of languages, each shown in its own script. Picking one
## applies it at once and reopens the start screen so every label is rebuilt.
## The list scrolls by finger drag from anywhere on it (a drag never picks a language).
func _open_language_picker() -> void:
	if _settings_layer == null:
		return
	var p := SbKit.popup(_settings_layer, tr("LANGUAGE"))
	p.name = "LanguagePopup"
	_lang_popup = p
	var box := VBoxContainer.new()
	box.name = "Languages"
	box.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var codes: Array[String] = [""]
	codes.append_array(Lang.SUPPORTED)
	for code in codes:
		var label: String = tr("AUTO (%s)") % Lang.display_name(Lang.detect()) if code == "" else Lang.display_name(code)
		var b := SbKit.button(label, "secondary" if code == GameState.language else "quiet")
		b.name = "Lang_" + (code if code != "" else "auto")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			if _lang_scroll != null and _lang_scroll.blocked():
				return
			Lang.set_language(code)
			get_tree().reload_current_scene())
		box.add_child(b)
	_lang_scroll = _scroll_box(box, _popup_body_room(p))
	_lang_scroll.name = "LanguageScroll"
	p.body.add_child(_lang_scroll)


func _haptic_text() -> String:
	return tr("VIBRATION: ON") if GameState.haptics_enabled else tr("VIBRATION: OFF")


func _on_haptic() -> void:
	GameState.set_haptics_enabled(not GameState.haptics_enabled)
	_toggle_sound(GameState.haptics_enabled)
	if _haptic_btn != null:
		SbKit.set_text(_haptic_btn, _haptic_text())
		_tint_toggles()
	# Turning it on answers with a buzz, so the player feels what it does.
	AudioManager.haptic_medium()


func _joy_text() -> String:
	return tr("JOYSTICK: ON") if GameState.joystick_enabled else tr("JOYSTICK: OFF  (DRAG ONLY)")


func _on_joy() -> void:
	GameState.set_joystick_enabled(not GameState.joystick_enabled)
	_toggle_sound(GameState.joystick_enabled)
	if _joy_btn != null:
		SbKit.set_text(_joy_btn, _joy_text())
		_tint_toggles()


func _stats_text() -> String:
	return tr("PLAY STATS: ON") if Telemetry.enabled else tr("PLAY STATS: OFF")


func _on_stats() -> void:
	if Telemetry.enabled:
		Telemetry.track("settings_changed", {"stats": false})
		Telemetry.flush()
	Telemetry.set_enabled(not Telemetry.enabled)
	_toggle_sound(Telemetry.enabled)
	if _stats_btn != null:
		SbKit.set_text(_stats_btn, _stats_text())
		_tint_toggles()


## Display preference (SbPrefs only): menus, popups and kit motion stand still.
func _motion_text() -> String:
	return tr("REDUCE MOTION: ON") if SbPrefs.reduce_motion() else tr("REDUCE MOTION: OFF")


func _on_motion() -> void:
	SbPrefs.set_reduce_motion(not SbPrefs.reduce_motion())
	_toggle_sound(SbPrefs.reduce_motion())
	if _motion_btn != null:
		SbKit.set_text(_motion_btn, _motion_text())
		_tint_toggles()
	_start_hero_motion()


## Display preference (SbPrefs only): the one-time guides (SbCoach).
func _tips_text() -> String:
	return tr("TIPS: ON") if SbPrefs.tips_on() else tr("TIPS: OFF")


func _on_tips() -> void:
	SbPrefs.set_tips_on(not SbPrefs.tips_on())
	_toggle_sound(SbPrefs.tips_on())
	if _tips_btn != null:
		SbKit.set_text(_tips_btn, _tips_text())
		_tint_toggles()


## ON / OFF answer of a settings switch (instead of the plain click of the same tap).
func _toggle_sound(on: bool) -> void:
	SbKit.ui_sound(&"toggle_on" if on else &"toggle_off")


func _close_settings() -> void:
	if _settings_layer != null:
		Telemetry.track("settings_changed", {
			"side": "right" if GameState.controls_side == GameState.ControlsSide.RIGHT else "left",
			"joystick": GameState.joystick_enabled,
			"haptics": GameState.haptics_enabled,
		})
		_haptic_btn = null
		_stats_btn = null
		_joy_btn = null
		_motion_btn = null
		_tips_btn = null
		var layer := _settings_layer
		_settings_layer = null
		_side_btn = null
		_lang_scroll = null
		if _lang_popup != null and is_instance_valid(_lang_popup) and not _lang_popup.closing:
			_lang_popup.close("code")
		if _settings_popup != null and is_instance_valid(_settings_popup) and not _settings_popup.closing:
			_settings_popup.close("code")
		_lang_popup = null
		_settings_popup = null
		# The popups play their leave; the layer goes once they are gone.
		# Bound to the layer itself, not to this screen: if the screen (and the layer) go first, the
		# connection goes with them.
		if layer != null and is_instance_valid(layer):
			get_tree().create_timer(SbTheme.LEAVE_SEC + 0.1, true, false, true).timeout.connect(layer.queue_free)


func _side_text() -> String:
	if GameState.controls_side == GameState.ControlsSide.LEFT:
		return tr("WEAPONS LEFT  ·  STICK RIGHT")
	return tr("WEAPONS RIGHT  ·  STICK LEFT")


func _on_side() -> void:
	var next: int = GameState.ControlsSide.RIGHT if GameState.controls_side == GameState.ControlsSide.LEFT else GameState.ControlsSide.LEFT
	GameState.set_controls_side(next)
	if _side_btn != null:
		SbKit.set_text(_side_btn, _side_text())


func _on_exit() -> void:
	get_tree().quit()
