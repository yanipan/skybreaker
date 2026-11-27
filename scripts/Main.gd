extends Node2D
## Root scene of the game. For now, spawns a background, title, and player.

const PlayerScript := preload("res://scripts/Player.gd")
const EnemySpawnerScript := preload("res://scripts/EnemySpawner.gd")
const StarfieldScript := preload("res://scripts/Starfield.gd")


## Score awarded per second the player stays alive
const SURVIVAL_SCORE_PER_SECOND: int = 1

var _viewport_size: Vector2
var _money_label: Label
var _score_label: Label
var _high_score_label: Label
## Heart shapes, one per possible life (MAX_LIVES). Drawn as polygons because
## neither Rajdhani nor Orbitron carries a U+2665 glyph — a ♥ label renders blank.
var _lives_hearts: Array[Polygon2D] = []
var _survival_accumulator: float = 0.0

# --- Death sequence ---
# Triggered by EventBus.player_died. Slow-mo + dwell + dramatic label, then
# either reload the same stage (lives left) or full reset (game over).
var _death_active: bool = false
var _death_time_left: float = 0.0
const DEATH_DURATION: float = 2.4
var _death_label: Label = null
var _death_subtitle: Label = null
## True when the current death used the last life. The run wipe + save happen
## immediately in _on_player_died; _finish_death_sequence is visual only.
var _game_over: bool = false

# --- Pause overlay ---
# Toggled with P. Pauses the tree and shows Resume / Main Menu / Quit.
var _pause_layer: CanvasLayer = null
## Solo game over: SCORE with PLAY AGAIN / MAIN MENU (21/11). See _show_game_over.
var _game_over_layer: CanvasLayer = null
## True between a background notification and the deferred overlay build.
## add_child() fails inside _notification (the tree is propagating it, so
## every parent is "busy setting up children"), so the overlay is built on
## the next idle frame while the tree is already paused.
var _pause_pending: bool = false
var _physics_watchdog: PhysicsWatchdog = null

# --- Level state ---
var _starfield: Node2D
var _spawner: EnemySpawner
var _level_data: Dictionary = {}
var _level_banner: Label
var _banner_time_left: float = 0.0
var _level_transitioning: bool = false
## Finale: the boss is dead, the ending is waiting FINALE_HOLD_SECS (22/11).
var _finale_hold: bool = false
const FINALE_HOLD_SECS: float = 2.8
## Game over card: sector reached and money kept (set at the wipe).
var _go_sector: int = 1
var _go_kept: int = 0
# Warp transition — when a level completes we ramp the starfield's warp_factor
# from 0 → 1 and fly the player off the top of the screen for ~1.6s before
# reloading the scene. Way cooler than just snapping to the new sector.
var _warp_total: float = 1.6
var _warp_time_left: float = 0.0
var _warp_active: bool = false
var _warp_label: Label = null
# Full-screen black curtain that fades up at the tail of the warp and fades
# back down at the head of the entry sequence. Its whole job is to HIDE the
# scene reload hitch — `get_tree().reload_current_scene()` causes a short
# freeze while every node gets freed and re-instantiated, and players were
# seeing that freeze as a visible stutter mid-transition. With the curtain
# fully opaque around the reload, the freeze happens off-camera.
var _warp_curtain: ColorRect = null

# Entry sequence — after a warp completes the next scene plays an "arrive
# from below" cinematic: ship slides up from off-screen while warp streaks
# linger for a beat, then settle into normal scrolling.
var _entry_total: float = 1.4
var _entry_time_left: float = 0.0
var _entry_active: bool = false
var _entry_player_target_y: float = 0.0
var _entry_player_start_y: float = 0.0

# Cutscene overlay — true while the story cutscene is on screen between
# sectors. Blocks pause, blocks level-complete re-checks, and freezes
# the spawner (via get_tree().paused from inside Cutscene). The cutscene
# emits `finished` when dismissed and Main either starts the warp
# transition (mid-game triggers) or bounces to StartScreen (ending).
var _cutscene_active: bool = false
# Resume countdown (CONTINUE from the start screen) — tree is paused under a
# 3-2-1-GO overlay so the player can get their thumb in place.
var _resume_countdown_active: bool = false
var _focus_lost_in_countdown: bool = false

# --- Screen shake ---
var _camera: Camera2D
var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.0
var _shake_clock: float = 0.0
var _shake_phase: Vector2 = Vector2.ZERO   ## fresh for each shake, so no two look the same
var _shake_dir: Vector2 = Vector2.ONE      ## each shake leans a little more one way


## CO-OP (docs/MULTIPLAYER_PLAN.md). True while this Main is one phone of a
## co-op room: the server owns the enemies and the sector flow, so there is no
## local EnemySpawner, no cutscenes, no real pause, and nothing is reported
## to the solo leaderboard or written to the solo save.
var _coop: bool = false
var _coop_level: int = 0          ## Sector this scene was loaded for
var _partners: Dictionary = {}    ## peer -> PartnerShip
var _coop_over: bool = false
## This phone's ship has no lives left: it waits for a rescue (the partner
## flies through its pod) or for the next sector, where it returns anyway.
var _coop_down: bool = false


func _ready() -> void:
	_coop = Net.is_client() and Net.client != null and is_instance_valid(Net.client)
	Telemetry.reset_sector_counters()
	# Same run seed + sector = same waves (friend challenges).
	GameRng.seed_sector(GameState.run_seed, GameState.current_level)
	print("=== Skybreaker booting ===")
	_viewport_size = get_viewport_rect().size
	print("Viewport size = ", _viewport_size)

	GameState.reset_mission_stats()
	_level_data = Levels.get_level(GameState.current_level)
	# Snapshot carry_sidekick BEFORE spawning the player — Player._ready calls
	# GameState.clear_carry(), which would otherwise wipe the flag before we
	# get a chance to act on it.
	var should_restore_sidekick: bool = GameState.carry_sidekick
	_spawn_starfield()
	# Parallax layer (planets, nebulae, wreckage) draws AFTER the starfield so
	# it sits in front of the opaque starfield backdrop rect. Visually this
	# reads correctly: distant stars first, then large celestial bodies in
	# front of them, then gameplay on top.
	_spawn_parallax_bg()
	_spawn_camera()
	_spawn_title()
	_spawn_hud()
	_spawn_weapon_meters()
	_spawn_player()
	if not _coop:
		_spawn_enemy_spawner()
	_spawn_level_banner()
	_spawn_mobile_controls()
	_spawn_physics_watchdog()
	# If we just warped here from the previous sector, kick off the entry
	# cinematic — the player arrives from below the screen and the warp
	# streaks linger for a moment before settling into normal scrolling.
	var warped_in: bool = GameState.pending_warp_entry
	var story_key: StringName = GameState.pending_story_key
	GameState.pending_story_key = &""
	if _coop:
		story_key = &""   # story stays in solo
	if GameState.pending_warp_entry:
		GameState.pending_warp_entry = false
		_begin_entry_sequence()
		# Act story between sectors: the entry starts under its black curtain,
		# the cutscene pauses the tree on top of it, and the fly-in continues
		# once the slides are dismissed.
		if story_key != &"":
			call_deferred("_begin_cutscene", story_key, false)
	# Re-spawn the sidekick if one was alive at the end of the previous sector.
	if should_restore_sidekick:
		GameState.carry_sidekick = false
		var player := get_tree().get_first_node_in_group(&"player")
		if player != null and player.has_method("_grant_sidekick"):
			player._grant_sidekick()

	# Intro cutscene — plays once on first-ever entry to sector 1, then
	# `intro_seen` is persisted so a returning player skips it. Deferred one
	# frame so every _ready finishes before the cutscene pauses the tree.
	if _coop:
		GameState.resume_pending = false
	elif GameState.resume_pending:
		# CONTINUE from the start screen: never replay the intro (even if the
		# run was saved before it finished), count the player back in instead.
		# A warp entry is already a safe fly-in, so no countdown on top of it.
		GameState.resume_pending = false
		GameState.intro_seen = true
		if not warped_in:
			call_deferred("_begin_resume_countdown")
	elif GameState.current_level == 1 and not GameState.intro_seen and not warped_in:
		call_deferred("_begin_cutscene", CutsceneData.INTRO_KEY, false)

	queue_redraw()

	# Keep the HUD in sync with GameState as money/score change
	EventBus.money_changed.connect(_on_money_changed)
	EventBus.score_changed.connect(_on_score_changed)
	EventBus.screen_shake_requested.connect(_on_screen_shake_requested)
	EventBus.player_died.connect(_on_player_died)
	_refresh_hud()
	if _coop:
		_coop_setup()

	print("=== Boot complete ===")


# --- Co-op ---

## Become the world of the co-op session: puppets and enemy shots are added
## to this node, the server is asked for everything alive (SYNC) and told
## this phone has the sector loaded (READY).
func _coop_setup() -> void:
	_coop_level = GameState.current_level
	var c: Node = Net.client
	c.sector_started.connect(_coop_on_sector_started)
	c.sector_cleared.connect(_coop_on_sector_cleared)
	c.game_over.connect(_coop_on_game_over)
	c.partner_state.connect(_coop_on_partner_state)
	c.revived.connect(_coop_on_revived)
	c.link_failed.connect(_coop_on_disconnected)
	c.link_lost.connect(_coop_notice.bind("CoopLinkNotice", "RECONNECTING...", 0.30))
	c.link_restored.connect(_coop_notice.bind("CoopLinkNotice", "", 0.30))
	c.partner_link.connect(_coop_on_partner_link)
	if c.reconnecting:
		_coop_notice("CoopLinkNotice", "RECONNECTING...", 0.30)
	# Shared shop: the server opens and closes it for both phones.
	var shop: Node = load("res://scripts/net/CoopShop.gd").new()
	shop.name = "CoopShop"
	add_child(shop)
	shop.setup(self, c)
	c.attach(self, _coop_level)
	print("CO-OP: sector ", _coop_level, " seat ", Net.seat)


## The server started a sector. Normally it is the one this scene was loaded
## for. If this phone fell behind (it was in its death sequence when the
## sector ended), jump straight to the server's sector.
func _coop_on_sector_started(level: int) -> void:
	if level == _coop_level or _coop_over:
		return
	print("CO-OP: behind the server (", _coop_level, " -> ", level, "), jumping")
	if _coop_down:
		_coop_down = false   # a downed ship flies again in a new sector
		GameState.lives = 1
	GameState.current_level = level
	GameState.pending_warp_entry = true
	Engine.time_scale = 1.0
	_level_transitioning = true
	get_tree().reload_current_scene.call_deferred()


## The server says the sector is done: play the normal warp. A phone that is
## busy dying keeps dying; the next sector_started pulls it forward.
func _coop_on_sector_cleared(level: int) -> void:
	if level != _coop_level or _level_transitioning or _death_active or _coop_over:
		return
	if _coop_down:
		# No ship to fly the warp with: come back with one life in the next sector.
		_coop_return(mini(level + 1, GameState.MAX_LEVEL), true)
		return
	_begin_warp_transition()


## Out of lives in co-op: DOWN, not game over. The gear is kept, a rescue pod
## appears on the server where the ship fell, and this phone watches.
func _coop_go_down() -> void:
	_coop_down = true
	var player := get_tree().get_first_node_in_group(&"player") as Node2D
	var at: Vector2 = player.global_position if player != null else _viewport_size * Vector2(0.5, 0.6)
	if player != null:
		GameState.stash_respawn(player)
	GameState.lives = 0
	Net.send(0, [Net.M.DOWN, at])
	_refresh_hud()
	var l := Label.new()
	l.name = "CoopDownLabel"
	l.text = tr("SHIP DOWN")
	l.add_theme_font_override("font", Fonts.HEADLINE)
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", Color(1.0, 0.30, 0.25))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.size = Vector2(_viewport_size.x, 80)
	l.position = Vector2(0, _viewport_size.y * 0.36)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.z_index = 4000
	add_child(l)
	var s2 := Label.new()
	s2.name = "CoopDownHint"
	s2.text = tr("YOUR PARTNER CAN RESCUE YOU\nYOU RETURN IN THE NEXT SECTOR")
	s2.add_theme_font_size_override("font_size", 26)
	s2.add_theme_color_override("font_color", Color(1.0, 0.85, 0.40))
	s2.add_theme_color_override("font_outline_color", Color.BLACK)
	s2.add_theme_constant_override("outline_size", 5)
	s2.size = Vector2(_viewport_size.x, 80)
	s2.position = Vector2(0, _viewport_size.y * 0.36 + 84.0)
	s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s2.z_index = 4000
	add_child(s2)
	print("CO-OP: ship down, waiting for rescue")


func _coop_on_revived(peer: int, _by: int) -> void:
	if peer == Net.my_peer and _coop_down and not _coop_over:
		_coop_return(_coop_level, false)


## Back in the fight with one life: the same scene reload a normal respawn
## uses (the gear stashed when the ship went down is restored by Player).
func _coop_return(level: int, warp_in: bool) -> void:
	_coop_down = false
	GameState.lives = 1
	GameState.current_level = level
	GameState.pending_warp_entry = warp_in
	Engine.time_scale = 1.0
	_level_transitioning = true
	print("CO-OP: back with one life in sector ", level)
	get_tree().reload_current_scene.call_deferred()


func _coop_on_partner_state(peer: int, st: Dictionary) -> void:
	var ship = _partners.get(peer)
	if ship == null or not is_instance_valid(ship):
		var script_path: String = "res://scripts/net/PartnerShip.gd"
		if not ResourceLoader.exists(script_path):
			return
		ship = load(script_path).new()
		ship.peer = peer
		add_child(ship)
		# Draw it just under this phone's own ship: same layer as the game
		# objects (a negative z_index would put it behind the star backdrop),
		# earlier in the child order than the player.
		var me = get_tree().get_first_node_in_group(&"player")
		if me != null and is_instance_valid(me) and me.get_parent() == self:
			move_child(ship, me.get_index())
		_partners[peer] = ship
	ship.apply_state(st)


func _coop_on_game_over(won: bool) -> void:
	_coop_end("RUN COMPLETE" if won else "RUN OVER")


func _coop_on_disconnected() -> void:
	_coop_end("CONNECTION LOST")


func _coop_on_partner_link(_peer: int, state: int) -> void:
	_coop_notice("CoopPartnerNotice", ["PARTNER RECONNECTING...", "", "PARTNER LEFT THE RUN"][clampi(state, 0, 2)], 0.115)
	if state == 2:
		get_tree().create_timer(4.0).timeout.connect(_coop_notice.bind("CoopPartnerNotice", "", 0.115))


## A one-line co-op notice at `y_frac` of the screen; empty text removes it.
func _coop_notice(node_name: String, text: String, y_frac: float) -> void:
	var l := get_node_or_null(node_name) as Label
	if text == "":
		if l != null:
			l.queue_free()
		return
	if l == null:
		l = Label.new()
		l.name = node_name
		l.process_mode = Node.PROCESS_MODE_ALWAYS
		l.add_theme_font_size_override("font_size", 28)
		l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.40))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		l.size = Vector2(_viewport_size.x, 40)
		l.position = Vector2(0, _viewport_size.y * y_frac)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.z_index = 4000
		add_child(l)
	l.text = tr(text)


## Co-op is over for this phone: say why and show both pilots' scores, then
## back to the menu with the solo run, money and lives exactly as they were
## before co-op started. CONTINUE leaves at once; otherwise after RESULT_SECS.
const COOP_RESULT_SECS: float = 20.0

func _coop_end(text: String) -> void:
	if _coop_over:
		return
	_coop_over = true
	Telemetry.track("coop_end", {"pk": int(Net.client.partner_kind) if Net.client != null and is_instance_valid(Net.client) else 0,
			"sector": GameState.current_level, "why": text, "score": GameState.run_score})
	_level_transitioning = true
	Engine.time_scale = 1.0
	var layer := CanvasLayer.new()
	layer.name = "CoopResult"
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.05, 0.82)
	dim.size = _viewport_size
	layer.add_child(dim)
	var box := VBoxContainer.new()
	box.position = Vector2(_viewport_size.x * 0.07, _viewport_size.y * 0.22)
	box.size = Vector2(_viewport_size.x * 0.86, _viewport_size.y * 0.5)
	box.add_theme_constant_override("separation", 14)
	layer.add_child(box)
	box.add_child(_coop_result_label(tr(text), 58, Color(0.65, 0.95, 1.0), true))
	var res: Dictionary = Net.client.last_result if Net.client != null and is_instance_valid(Net.client) else {}
	var players: Array = res.get("players", [])
	if not players.is_empty():
		box.add_child(_coop_result_label(tr("SECTOR %d REACHED") % int(res.get("sector", GameState.current_level)), 28, Color(0.78, 0.80, 0.92), false))
		var rows: Array = players.duplicate()
		rows.sort_custom(func(a, b) -> bool: return int(a[2]) > int(b[2]))
		var total: int = 0
		for r in rows:
			total += int(r[2])
			var mine: bool = int(r[0]) == Net.my_peer
			# My own score is the one on my HUD (the server's copy can be a moment old).
			var sc: int = GameState.run_score if mine else int(r[2])
			var nm: String = str(r[1]) if str(r[1]) != "" else tr("PILOT")
			box.add_child(_coop_result_label((tr("%s   %s   (YOU)") if mine else "%s   %s") % [nm, _coop_fmt(sc)], 36,
					Color(1.0, 0.85, 0.40) if mine else Color(1, 1, 1), true))
		box.add_child(_coop_result_label(tr("TEAM   %s") % _coop_fmt(total), 30, Color(0.55, 1.0, 0.65), true))
	var b := Button.new()
	b.name = "Continue"
	b.text = tr("CONTINUE")
	b.add_theme_font_override("font", Fonts.HEADLINE)
	b.add_theme_font_size_override("font_size", 32)
	b.custom_minimum_size = Vector2(_viewport_size.x * 0.86, 88)
	b.add_theme_color_override("font_color", Color(0.55, 0.95, 1.0))
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 5)
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.22, 0.28, 0.75 if state == "normal" else 0.95)
		sb.border_color = Color(0.55, 0.95, 1.0)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(_coop_leave_to_menu)
	box.add_child(b)
	await get_tree().create_timer(COOP_RESULT_SECS, true, false, true).timeout
	if is_inside_tree():
		_coop_leave_to_menu()


func _coop_result_label(text: String, size_px: int, col: Color, headline: bool) -> Label:
	var l := Label.new()
	l.text = text
	if headline:
		l.add_theme_font_override("font", Fonts.HEADLINE)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_viewport_size.x * 0.86, 0)
	return l


## 12345 -> "12,345"
static func _coop_fmt(n: int) -> String:
	var t: String = str(absi(n))
	var out: String = ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if n < 0 else "") + t + out


var _coop_left: bool = false

func _coop_leave_to_menu() -> void:
	if _coop_left or not is_inside_tree():
		return
	_coop_left = true
	get_tree().paused = false
	Net.leave_coop()
	get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# Toggle pause overlay with P or Esc. Doesn't fire while dying, warping,
	# entering, or during a story cutscene so the player can't pause out
	# of a dramatic transition.
	if _death_active or _warp_active or _entry_active or _cutscene_active or _resume_countdown_active or _game_over_layer != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
			_toggle_pause()


func _process(delta: float) -> void:
	# Survival score — one point per second of staying alive (not while this
	# ship is down in co-op, and not once the co-op run is over)
	if _coop_over or _coop_down:
		_survival_accumulator = 0.0
	_survival_accumulator += delta if not (_coop_over or _coop_down) else 0.0
	if _survival_accumulator >= 1.0:
		var ticks: int = int(_survival_accumulator)
		_survival_accumulator -= ticks
		GameState.add_score(ticks * SURVIVAL_SCORE_PER_SECOND)
	if not _coop and not _cutscene_active and not _game_over:
		GameState.run_secs += delta
	_update_shake(delta)
	_update_level_banner(delta)
	_update_warp(delta)
	if not is_inside_tree():
		return
	_update_entry(delta)
	if not is_inside_tree():
		return
	_update_death(delta)
	if not is_inside_tree():
		return
	_check_level_complete()


func _draw() -> void:
	# Solid backdrop in case starfield isn't ready yet — Starfield draws over this.
	draw_rect(Rect2(Vector2.ZERO, _viewport_size), Color(0.03, 0.03, 0.08), true)


## Far-distance parallax layer (planets, debris). Must be spawned BEFORE the
## starfield so it naturally ends up behind it in the tree; the node also
## sets z_index = -10 as a belt-and-braces against z-order bugs.
## Three vertical weapon power meters anchored to the left edge of the screen.
## Driven by the new per-weapon level system in Player.gd. Spawned BEFORE the
## player so the widget exists by the time the player polls.
func _spawn_weapon_meters() -> void:
	var script: GDScript = load("res://scripts/WeaponMeters.gd") as GDScript
	if script == null:
		print("WeaponMeters script missing — skipping")
		return
	var meters: Node2D = script.new() as Node2D
	if meters == null:
		return
	add_child(meters)


func _spawn_parallax_bg() -> void:
	var script: GDScript = load("res://scripts/ParallaxBg.gd") as GDScript
	if script == null:
		return
	var bg: Node2D = script.new() as Node2D
	if bg == null:
		return
	add_child(bg)


func _spawn_starfield() -> void:
	_starfield = StarfieldScript.new()
	# Starfield picks its own per-act palette from the level number.
	# We additionally apply the per-level theme_color tint on top so neighbors
	# in the same act still read distinctly.
	_starfield.level = GameState.current_level
	var tint: Color = _level_data.get("theme_color", Color(1, 1, 1))
	_starfield.modulate = tint
	add_child(_starfield)


func _spawn_camera() -> void:
	# Camera2D is the cleanest way to do screen shake — we just nudge its offset.
	# It's centered on the viewport and stays put unless shake is active.
	_camera = Camera2D.new()
	_camera.position = _viewport_size * 0.5
	add_child(_camera)
	_camera.make_current()


func _on_screen_shake_requested(intensity: float, duration: float) -> void:
	# The strongest shake leads. A weaker one arriving on top adds a third of
	# itself, so a chain of kills builds instead of being swallowed (capped).
	if intensity > _shake_intensity or _shake_time_left <= 0.0:
		_shake_intensity = intensity
		_shake_time_left = duration
		_shake_duration = duration
		_shake_phase = Vector2(randf() * TAU, randf() * TAU)
		_shake_dir = Vector2(randf_range(0.7, 1.3), randf_range(0.7, 1.3))
	else:
		_shake_intensity = minf(_shake_intensity + intensity * 0.33, 22.0)


func _update_shake(delta: float) -> void:
	if _camera == null:
		return
	if _shake_time_left > 0.0:
		_shake_time_left = max(0.0, _shake_time_left - delta)
		# Decay intensity smoothly toward zero so the shake settles
		var k: float = _shake_time_left / _shake_duration if _shake_duration > 0.0 else 0.0
		var amp: float = _shake_intensity * k
		# Two sines at unrelated rates per axis: a hard, readable rattle. A new
		# random offset every frame (the old way) reads as static, not impact.
		_shake_clock += delta / maxf(Engine.time_scale, 0.0001)
		var ox: float = (sin(_shake_clock * 61.0 + _shake_phase.x) * 0.65 + sin(_shake_clock * 37.0 + _shake_phase.y) * 0.35) * amp * _shake_dir.x
		var oy: float = (sin(_shake_clock * 53.0 + _shake_phase.y) * 0.65 + sin(_shake_clock * 29.0 + _shake_phase.x) * 0.35) * amp * _shake_dir.y
		_camera.offset = Vector2(ox, oy)
	else:
		_camera.offset = Vector2.ZERO


func _spawn_title() -> void:
	# In-game HUD title — uses the gamelogo art instead of plain text so the
	# top-of-screen branding matches the start menu. Centered horizontally
	# and scaled to a comfortable banner height.
	# load() instead of preload() so the script doesn't fail to parse on the
	# very first run after the PNG is added (Godot's importer hasn't yet
	# generated the .import sidecar at parse time).
	var logo_raw: Texture2D = load("res://assets/sprites/ui/gamelogo.png") as Texture2D
	if logo_raw == null:
		print("Title logo missing — skipping title spawn")
		return
	# The PNG's white background is already keyed out to alpha (baked
	# offline by scripts/tools/strip_backgrounds.gd).
	var logo: Texture2D = logo_raw
	var sprite := Sprite2D.new()
	sprite.texture = logo
	sprite.centered = true
	# Banner anchored to the LEFT side of the HUD — sits above the FUNDS/lives
	# column instead of dead-center, so it stops competing with the score
	# block on the right and reads as a proper top-left brand.
	var target_h: float = 120.0
	var src: Vector2 = logo.get_size()
	if src.y > 0:
		var s: float = target_h / src.y
		# Cap so the logo never reaches the score column on the right. On
		# mobile the score block is 260 px wide + 112 px pause-button inset
		# + margins, so leave the right 420 px of the canvas to it.
		var max_w: float = _viewport_size.x * 0.55
		if OS.has_feature("mobile"):
			max_w = min(max_w, _viewport_size.x - 420.0)
		if src.x * s > max_w:
			s = max_w / src.x
		sprite.scale = Vector2(s, s)
	# Centered sprite — place its center a bit in from the left edge so the
	# left side of the artwork lines up roughly with the FUNDS label.
	var logo_w: float = src.x * sprite.scale.x
	sprite.position = Vector2(20.0 + logo_w * 0.5, 70)
	add_child(sprite)
	print("Title spawned (logo)")


func _spawn_hud() -> void:
	# Money — left column, tucked BELOW the logo banner (logo center y=70,
	# height ~120, so its bottom edge sits near y=130).
	_money_label = Label.new()
	_money_label.position = Vector2(30, 140)
	_money_label.add_theme_font_override("font", Fonts.HEADLINE)
	_money_label.add_theme_font_size_override("font_size", 28)
	_money_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	add_child(_money_label)

	# Score — top-right. Width pinned to the right edge with a bit of padding
	# so the label can grow with longer numbers without running off-screen.
	# On mobile the column respects the notch/safe area and stays clear of
	# MobileControls' pause button (top-right, ~107 px wide incl. inset).
	var safe: Rect2 = _hud_safe_rect()
	var score_top: float = safe.position.y
	var score_right: float = safe.position.x + safe.size.x
	if OS.has_feature("mobile"):
		score_right -= 112.0
	var score_w: float = 260.0
	var score_x: float = score_right - score_w - 16.0
	# Below the Dynamic Island / notch with a 12 px margin; desktop keeps 60.
	var score_y: float = max(60.0, score_top + 12.0)
	_score_label = Label.new()
	_score_label.position = Vector2(score_x, score_y)
	_score_label.size = Vector2(score_w, 40)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_label.add_theme_font_override("font", Fonts.HEADLINE)
	_score_label.add_theme_font_size_override("font_size", 28)
	_score_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(_score_label)

	# High score — under score, dimmer/smaller
	_high_score_label = Label.new()
	_high_score_label.position = Vector2(score_x, score_y + 36)
	_high_score_label.size = Vector2(score_w, 28)
	_high_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_high_score_label.add_theme_font_override("font", Fonts.SUBHEAD)
	_high_score_label.add_theme_font_size_override("font_size", 20)
	_high_score_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(_high_score_label)
	# Friend challenge: the target stays on screen for the whole run.
	if GameState.challenge_code != "":
		var ch := Label.new()
		ch.position = Vector2(score_x - 120.0, score_y + 62)
		ch.size = Vector2(score_w + 120.0, 26)
		ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		ch.clip_text = true
		ch.add_theme_font_override("font", Fonts.SUBHEAD)
		ch.add_theme_font_size_override("font_size", 18)
		ch.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
		ch.add_theme_color_override("font_outline_color", Color.BLACK)
		ch.add_theme_constant_override("outline_size", 3)
		ch.text = tr("BEAT %s  %d") % [GameState.challenge_name, GameState.challenge_target]
		add_child(ch)

	# Lives — under money on the left, hearts read instantly across the HUD.
	# Parametric heart curve, ~26 px wide, one polygon per possible life.
	var heart_pts := PackedVector2Array()
	for i in 32:
		var t: float = TAU * float(i) / 32.0
		var hx: float = 16.0 * pow(sin(t), 3)
		var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		heart_pts.append(Vector2(hx, hy) * 0.8)
	for i in GameState.MAX_LIVES:
		var heart := Polygon2D.new()
		heart.polygon = heart_pts
		heart.color = Color(1.0, 0.35, 0.40)
		heart.position = Vector2(30 + 13 + i * 34, 178 + 16)
		heart.visible = false
		add_child(heart)
		_lives_hearts.append(heart)



## Safe area in viewport coordinates, same conversion MobileControls uses for
## its buttons, so HUD text and touch buttons agree on notch insets.
func _hud_safe_rect() -> Rect2:
	return MobileControls.safe_rect_canvas(get_viewport())

func _refresh_hud() -> void:
	if _money_label != null:
		_money_label.text = "$%d" % GameState.money
	if _score_label != null:
		_score_label.text = tr("SCORE %d") % GameState.run_score
	if _high_score_label != null:
		# Show the higher of saved best vs the current run, so a new record
		# updates live as the player passes their previous best.
		var best: int = max(GameState.high_score, GameState.run_score)
		_high_score_label.text = tr("BEST %d") % best
	# One heart per remaining life — caps at MAX_LIVES, none on GAME OVER.
	var shown_lives: int = clamp(0 if _game_over else GameState.lives, 0, GameState.MAX_LIVES)
	for i in _lives_hearts.size():
		_lives_hearts[i].visible = i < shown_lives


func _on_money_changed(_value: int) -> void:
	_refresh_hud()


func _on_score_changed(_value: int) -> void:
	_refresh_hud()


func _spawn_player() -> void:
	var player: Area2D = PlayerScript.new()
	# Lower portion of screen — classic shmup player position
	player.position = Vector2(_viewport_size.x * 0.5, _viewport_size.y * 0.78)
	add_child(player)
	print("Player spawned at ", player.position)


func _spawn_enemy_spawner() -> void:
	_spawner = EnemySpawnerScript.new()
	add_child(_spawner)
	print("EnemySpawner active")


## Touch overlay for mobile builds — torpedo + weapon-switch buttons and a
## finger ring at the touch position. Auto-hides on desktop unless the
## script's force_visible export is flipped for editor testing.
func _spawn_mobile_controls() -> void:
	var mc := preload("res://scripts/MobileControls.gd").new()
	add_child(mc)


func _spawn_physics_watchdog() -> void:
	_physics_watchdog = PhysicsWatchdog.new()
	_physics_watchdog.unrecovered.connect(_on_physics_unrecovered)
	add_child(_physics_watchdog)


## Collisions are still dead after forcing the physics server on. Reload the
## sector from a no-penalty snapshot, at most twice per launch so a truly
## broken device cannot loop. A transition already under way resets it anyway.
func _on_physics_unrecovered() -> void:
	if GameState.physics_reloads >= 2:
		return
	if _death_active or _warp_active or _entry_active or _cutscene_active or _level_transitioning or get_tree().paused:
		return
	GameState.physics_reloads += 1
	_level_transitioning = true
	_snapshot_and_save()
	get_tree().reload_current_scene.call_deferred()


func _spawn_level_banner() -> void:
	# Big centered "Sector N: Name" title that fades out after a couple seconds.
	_level_banner = Label.new()
	_level_banner.text = tr(String(_level_data.get("name", "Sector")))
	_level_banner.add_theme_font_override("font", Fonts.HEADLINE)
	_level_banner.add_theme_font_size_override("font_size", 56)
	_level_banner.add_theme_color_override("font_color", Color(1, 1, 1))
	_level_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_level_banner.add_theme_constant_override("outline_size", 6)
	_level_banner.size = Vector2(_viewport_size.x, 80)
	_level_banner.position = Vector2(0, _viewport_size.y * 0.35)
	_level_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit_banner(_level_banner, Fonts.HEADLINE, 56, 6)
	add_child(_level_banner)
	_banner_time_left = 3.0


## Full-viewport-width, centred, single-line banner. Shrinks the font so the
## text (plus outline) fits in 90% of the viewport width — Orbitron at 60 px
## is wider than the 816 px design width for "WARPING TO SECTOR 20".
func _fit_banner(label: Label, font: Font, base_size: int, outline: int) -> void:
	var vw: float = get_viewport_rect().size.x
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position.x = 0.0
	label.size.x = vw
	var w: float = font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, base_size).x + outline * 2
	var font_size: int = base_size
	if w > vw * 0.9:
		font_size = max(12, int(floor(base_size * vw * 0.9 / w)))
	label.add_theme_font_size_override("font_size", font_size)


func _update_level_banner(delta: float) -> void:
	if _level_banner == null or _banner_time_left <= 0.0:
		return
	_banner_time_left = max(0.0, _banner_time_left - delta)
	# Fade out over the last second
	var a: float = clamp(_banner_time_left, 0.0, 1.0)
	_level_banner.modulate = Color(1, 1, 1, a if _banner_time_left < 1.0 else 1.0)
	if _banner_time_left <= 0.0:
		_level_banner.queue_free()
		_level_banner = null


func _check_level_complete() -> void:
	if _level_transitioning or _entry_active or _spawner == null or _cutscene_active or _death_active:
		return
	# Boss stages: every queued boss must have entered and died (a bare
	# "no boss alive" check let the timer end a stage between two bosses).
	# The finale ends the moment its last boss dies; other stages still
	# run out their timer.
	var bosses_done: bool = _spawner.boss_sequence_done()
	if not bosses_done:
		return
	var finale_kill: bool = _spawner.ends_on_boss() and _spawner.bosses_spawned() > 0
	if not finale_kill and _spawner.get_mission_time() < _spawner.get_level_duration():
		return
	# Story intercept. The ending plays right here (no warp follows). Act
	# cutscenes play AFTER the warp: warp → new sector loads under black →
	# story slides → ship flies in and the sector starts (see _ready).
	var trigger_key: StringName = CutsceneData.TRIGGERS.get(GameState.current_level, &"")
	if trigger_key == CutsceneData.ENDING_KEY:
		# 22/11 audit (peak-end): the biggest kill of the game got one frame
		# before the ending cut in. Hold FINALE_HOLD_SECS so the boss death
		# plays out; the ship cannot be hurt meanwhile.
		if not _finale_hold:
			_finale_hold = true
			_level_transitioning = true
			for b in get_tree().get_nodes_in_group(&"enemy_bullets"):
				b.queue_free()
			var pl := get_tree().get_first_node_in_group(&"player")
			if pl != null and "_i_frame_timer" in pl:
				pl._i_frame_timer = FINALE_HOLD_SECS + 1.0
			if _spawner != null:
				_spawner.set_process(false)
			get_tree().create_timer(FINALE_HOLD_SECS, false).timeout.connect(func() -> void:
				_begin_cutscene(trigger_key, true))
		return
	GameState.pending_story_key = trigger_key
	_begin_warp_transition()


## Spawn the cutscene overlay, play the beat list for `key`, and hook the
## `finished` signal to whatever should happen next.
##
## `then_warp` controls post-dismissal routing:
##   * true  — mid-game trigger (sectors 5/10/15/19): continue with warp
##             transition to the next sector.
##   * false — intro trigger OR ending trigger: no warp follows. For
##             ending, we additionally bounce back to StartScreen and
##             wipe the run so the player lands on the menu.
func _begin_cutscene(key: StringName, then_warp: bool) -> void:
	if _cutscene_active:
		return
	var beats: Array = CutsceneData.beats_for(key)
	if beats.is_empty():
		# No beats defined — fall through to whatever would have happened.
		if then_warp:
			_begin_warp_transition()
		return
	_cutscene_active = true
	EventBus.cutscene_started.emit()
	# Freeze the spawner so nothing keeps ticking behind the overlay. The
	# cutscene also pauses the whole tree via get_tree().paused, but the
	# explicit spawner freeze is defense-in-depth.
	if _spawner != null:
		_spawner.set_process(false)

	var cs: Cutscene = preload("res://scripts/Cutscene.gd").new()
	add_child(cs)
	var is_ending: bool = key == CutsceneData.ENDING_KEY
	cs.finished.connect(func() -> void:
		_cutscene_active = false
		EventBus.cutscene_finished.emit()
		# Mark intro as seen regardless of whether player tapped skip —
		# once they've been shown it, we don't subject them to it again.
		if key == CutsceneData.INTRO_KEY and not GameState.intro_seen:
			GameState.intro_seen = true
			_snapshot_and_save()
		if is_ending:
			# Ending: wipe the run and bounce to StartScreen. No warp.
			# The finale never reaches _finish_warp_transition, so the win is
			# reported here as the last sector_complete (won = true).
			var fin: Dictionary = Telemetry.snapshot(get_tree().get_first_node_in_group(&"player"))
			fin["won"] = true
			Telemetry.track("sector_complete", fin)
			Telemetry.flush()
			GameState.won_once = true
			Online.record_sector(GameState.current_level, _spawner.get_mission_time() if _spawner != null else 0.0)
			Online.finish_run(true)
			# 22/11 audits: the win gets its own card, sector 24 counts for
			# BEST RUN (commit was missing here), and the next run starts with a
			# veteran bonus instead of the whole bank (that made the replay trivial).
			var new_best: bool = GameState.run_score > GameState.high_score
			var card := {"score": GameState.run_score, "best": new_best,
				"secs": GameState.run_secs, "deaths": GameState.run_deaths}
			GameState.commit_high_score()
			GameState.money = GameState.VETERAN_BONUS
			GameState.has_active_run = false
			GameState.current_level = 1
			GameState.lives = GameState.STARTING_LIVES
			GameState.clear_carry()
			GameState.clear_respawn()
			GameState.save_run_state()
			_show_victory(card)
		elif then_warp:
			_begin_warp_transition()
		else:
			# Intro / arrival story: resume gameplay. Spawner already frozen;
			# unfreeze unless the warp fly-in still owns it (it re-enables
			# spawns when it finishes).
			if _spawner != null and not _entry_active:
				_spawner.set_process(true)
	)
	cs.play(beats)


## Kicks off the warp animation. Locks transition state, stops new spawns,
## clears the active enemies/bullets so the warp screen reads as clean space,
## and starts the warp_factor ramp on the starfield.
func _begin_warp_transition() -> void:
	_level_transitioning = true
	_warp_active = true
	_warp_time_left = _warp_total
	# Stop further spawns and pickup drops mid-warp
	if _spawner != null:
		_spawner.set_process(false)
	var fire_player := get_tree().get_first_node_in_group(&"player")
	if fire_player != null:
		fire_player.firing_locked = true
	# Clear current enemies + bullets so the warp jump looks like deep space.
	# Pickups are intentionally NOT cleared here — _update_warp magnetises them
	# to the player during the ramp so the player scoops up anything still on
	# the field as a reward for clearing the sector.
	for grp in [&"enemies", &"enemy_bullets", &"player_bullets", &"bosses", &"starbases"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	# Big "WARP" headline label
	_warp_label = Label.new()
	_warp_label.text = tr("WARPING TO SECTOR %d") % min(GameState.current_level + 1, GameState.MAX_LEVEL)
	_warp_label.add_theme_font_override("font", Fonts.HEADLINE)
	_warp_label.add_theme_font_size_override("font_size", 60)
	_warp_label.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	_warp_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_warp_label.add_theme_constant_override("outline_size", 6)
	_warp_label.size = Vector2(_viewport_size.x, 80)
	_warp_label.position = Vector2(0, _viewport_size.y * 0.40)
	_warp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit_banner(_warp_label, Fonts.HEADLINE, 60, 6)
	add_child(_warp_label)
	# Black fade curtain — alpha starts at 0 and ramps to 1 during the last
	# stretch of the warp so the reload_current_scene() hitch happens under
	# a solid black screen instead of a visibly frozen starfield.
	_warp_curtain = ColorRect.new()
	_warp_curtain.color = Color(0, 0, 0, 0)
	_warp_curtain.size = _viewport_size
	_warp_curtain.position = Vector2.ZERO
	_warp_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warp_curtain.z_index = 4096
	add_child(_warp_curtain)


## Drives the warp ramp each frame. Eases warp_factor 0 → 1, flies the player
## up off the screen, then commits the carry slots and reloads the scene.
func _update_warp(delta: float) -> void:
	if not _warp_active:
		return
	_warp_time_left = max(0.0, _warp_time_left - delta)
	var t: float = 1.0 - (_warp_time_left / _warp_total)   # 0..1 progress
	# Smoothstep for an easy-out feel
	var eased: float = t * t * (3.0 - 2.0 * t)
	if _starfield != null:
		_starfield.warp_factor = eased
	# Camera shake from the engines straining
	_shake_intensity = max(_shake_intensity, 3.0 + 6.0 * eased)
	_shake_time_left = 0.15
	_shake_duration = 0.15
	# Fly the player upward off the top of the screen
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and is_instance_valid(player):
		var fly_speed: float = 200.0 + 1100.0 * eased
		player.position.y -= fly_speed * delta
		# Override the drag target so the player doesn't snap back down
		if "_target_position" in player:
			player._target_position = player.position
		# Magnet sweep: any pickups still floating on the field accelerate
		# toward the player so the warp jump scoops them all up. Speed ramps
		# with the warp progress so leftover drops streak in like tracer
		# rounds right before the cut.
		var magnet_speed: float = 700.0 + 2400.0 * eased
		for p in get_tree().get_nodes_in_group(&"pickups"):
			if not is_instance_valid(p):
				continue
			var to_player: Vector2 = player.position - p.position
			var dist: float = to_player.length()
			if dist < 4.0:
				# Close enough — let the normal Area2D collision trigger the
				# pickup effect rather than teleporting it.
				continue
			var step: float = magnet_speed * delta
			if step >= dist:
				p.position = player.position
			else:
				p.position += to_player / dist * step
	# Pulse the warp label
	if _warp_label != null:
		var k: float = 0.7 + 0.3 * sin(_warp_time_left * 14.0)
		_warp_label.modulate = Color(1, 1, 1, k)
	# Curtain fade-in during the last 55% of warp. By t=1.0 the screen is
	# fully black so the scene reload freeze is invisible.
	if _warp_curtain != null:
		var curtain_a: float = clamp((t - 0.45) / 0.55, 0.0, 1.0)
		_warp_curtain.color = Color(0, 0, 0, curtain_a)
	if _warp_time_left <= 0.0:
		_finish_warp_transition()


## Stashes carry state and reloads the scene to the next sector.
func _finish_warp_transition() -> void:
	_warp_active = false
	# Backstop: never carry slow-mo into the next sector.
	Engine.time_scale = 1.0
	GameState.sector_deaths = 0
	GameState.commit_high_score()
	var player := get_tree().get_first_node_in_group(&"player")
	Telemetry.track("sector_complete", Telemetry.snapshot(player))
	Telemetry.flush()
	if not _coop:
		Online.record_sector(GameState.current_level, _spawner.get_mission_time() if _spawner != null else 0.0)
	if player != null:
		GameState.snapshot_player(player)
	# Sidekick survives the jump if one is currently in the field.
	GameState.carry_sidekick = get_tree().get_first_node_in_group(&"sidekick") != null
	if GameState.current_level < GameState.MAX_LEVEL:
		GameState.current_level += 1
	GameState.pending_warp_entry = true
	# commit_high_score earlier in this function already fired a save, but
	# it ran BEFORE the carry_* and current_level updates above. Save again
	# now so the on-disk state matches what we're about to reload into.
	GameState.save_run_state()
	print("Level complete — advancing to ", GameState.current_level)
	get_tree().reload_current_scene()


# --- Entry sequence (warp arrival) ---

## Plays the "drop in from below" cinematic at the start of a sector that
## was reached via warp. Pushes the player off the bottom of the screen,
## holds the starfield in warp streak mode, and slides everything into
## place over _entry_total seconds. Spawns are frozen until it finishes.
func _begin_entry_sequence() -> void:
	_entry_active = true
	_entry_time_left = _entry_total
	# Start the new scene under a full-black curtain and fade it out during
	# the first stretch of the entry — matches the fade-in at the end of the
	# previous sector's warp so the transition reads as one continuous fade
	# through black instead of a freeze-jump.
	_warp_curtain = ColorRect.new()
	_warp_curtain.color = Color(0, 0, 0, 1)
	_warp_curtain.size = _viewport_size
	_warp_curtain.position = Vector2.ZERO
	_warp_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warp_curtain.z_index = 4096
	add_child(_warp_curtain)
	# Hold spawns until the cinematic ends so the player isn't shot at
	# while their ship is still flying onto the field.
	if _spawner != null:
		_spawner.set_process(false)
	# Starfield begins streaking, settles to normal as the entry plays out.
	if _starfield != null:
		_starfield.warp_factor = 0.85
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and is_instance_valid(player):
		player.firing_locked = true
		_entry_player_target_y = player.position.y
		_entry_player_start_y = _viewport_size.y + 120.0
		player.position.y = _entry_player_start_y
		# Make the player drag target follow so they don't snap back.
		if "_target_position" in player:
			player._target_position = player.position
		# Disable collision while flying in so they can't be hit before they're "real".
		player.set_deferred("monitoring", false)
		player.set_deferred("monitorable", false)


func _update_entry(delta: float) -> void:
	if not _entry_active:
		return
	_entry_time_left = max(0.0, _entry_time_left - delta)
	var t: float = 1.0 - (_entry_time_left / _entry_total)   # 0..1 progress
	# Ease-out for the slide so the ship arrives gently into place.
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	# Warp streaks fade out: hold high early, drop fast at the end.
	if _starfield != null:
		_starfield.warp_factor = (1.0 - eased) * 0.85
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and is_instance_valid(player):
		player.position.y = lerp(_entry_player_start_y, _entry_player_target_y, eased)
		if "_target_position" in player:
			player._target_position = player.position
	# Fade the black curtain out during the first 55% of the entry so the
	# new sector reveals smoothly under the incoming ship.
	if _warp_curtain != null:
		var curtain_a: float = clamp(1.0 - t / 0.55, 0.0, 1.0)
		_warp_curtain.color = Color(0, 0, 0, curtain_a)
	if _entry_time_left <= 0.0:
		_finish_entry_sequence()


func _finish_entry_sequence() -> void:
	_entry_active = false
	if _starfield != null:
		_starfield.warp_factor = 0.0
	if _warp_curtain != null and is_instance_valid(_warp_curtain):
		_warp_curtain.queue_free()
	_warp_curtain = null
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and is_instance_valid(player):
		player.firing_locked = false
		player.position.y = _entry_player_target_y
		if "_target_position" in player:
			player._target_position = player.position
		player.set_deferred("monitoring", true)
		player.set_deferred("monitorable", true)
	if _spawner != null:
		_spawner.set_process(true)


# --- Death sequence ---

## Triggered by EventBus.player_died from Player._die(). Stashes a respawn
## snapshot, decrements lives, then plays a slow-motion explosion dwell. After
## DEATH_DURATION seconds we either reload the same stage (lives > 0) or
## perform the full game-over reset to Sector 1.
func _on_player_died() -> void:
	if _death_active:
		return
	# Sector already cleared and warping out — the warp wins, ignore the death
	# so we never stash respawn/carry from a dead player one sector ahead.
	if _warp_active or _level_transitioning:
		return
	if _coop and GameState.lives - 1 <= 0:
		_coop_go_down()
		return
	_death_active = true
	_death_time_left = DEATH_DURATION
	GameState.run_deaths += 1
	GameState.sector_deaths += 1   # boss mercy on the retry (Boss.mercy_cut)
	# Any mid-level carry snapshot (pause / shop / focus-out) is superseded
	# by the respawn slot — drop it so its sidekick flag etc. can't leak
	# into the respawned stage.
	GameState.clear_carry()
	# Stash respawn snapshot BEFORE decrementing — this captures their gear
	# at the moment of death (50% rounded up).
	var player := get_tree().get_first_node_in_group(&"player")
	var lives_after: int = GameState.lives - 1
	var tdeath: Dictionary = Telemetry.snapshot(player)
	tdeath["boss"] = not get_tree().get_nodes_in_group(&"bosses").is_empty()
	Telemetry.track("death", tdeath)
	if lives_after <= 0:
		Telemetry.track("game_over", {"score": GameState.run_score})
		Telemetry.end_run()
		if _coop:
			Net.send(0, [Net.M.DOWN])   # out of lives: the partner plays on
		else:
			Online.finish_run(false)
	Telemetry.flush()
	if player != null and lives_after > 0:
		GameState.stash_respawn(player)
	GameState.lives = max(0, lives_after)
	_game_over = lives_after <= 0
	if _game_over:
		# Full game over — wipe the run and persist it NOW. If the OS kills
		# the app during the death cinematic, relaunch must not offer
		# Continue into a 0-life run with un-halved money.
		# Cash penalty: losing the run burns 50% of the player's funds so the
		# stakes don't feel weightless. Rounded down, floored at 0.
		var lost: int = GameState.money / 2
		GameState.money = max(0, GameState.money - lost)
		print("GAME OVER — lost $%d (50%%)" % lost)
		# For the game over card (22/11 audit): where you got, what you keep.
		_go_sector = GameState.current_level
		_go_kept = GameState.money
		GameState.has_active_run = false
		GameState.current_level = 1
		GameState.lives = GameState.STARTING_LIVES
		GameState.clear_carry()
		GameState.clear_respawn()
		# Saves unconditionally (mission_score still intact for the record).
		GameState.commit_high_score()
		EventBus.money_changed.emit(GameState.money)
	else:
		# Persist death + respawn slot immediately. If the OS kills the app
		# during the death cinematic, the player's respawn gear is still there.
		GameState.save_run_state()
	_refresh_hud()
	# Freeze new spawns and clear the field so the dramatic moment reads clean.
	if _spawner != null:
		_spawner.set_process(false)
	# Heavy time-extended shake — wobbles for the whole sequence
	_shake_intensity = 18.0
	_shake_time_left = DEATH_DURATION
	_shake_duration = DEATH_DURATION
	# Big centered SHIP DESTROYED label
	_death_label = Label.new()
	_death_label.text = tr("SHIP DESTROYED")
	_death_label.add_theme_font_override("font", Fonts.HEADLINE)
	_death_label.add_theme_font_size_override("font_size", 72)
	_death_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.25))
	_death_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_death_label.add_theme_constant_override("outline_size", 8)
	_death_label.size = Vector2(_viewport_size.x, 90)
	_death_label.position = Vector2(0, _viewport_size.y * 0.38)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit_banner(_death_label, Fonts.HEADLINE, 72, 8)
	_death_label.modulate = Color(1, 1, 1, 0)
	add_child(_death_label)
	# Subtitle — either lives remaining or GAME OVER
	_death_subtitle = Label.new()
	if not _game_over:
		_death_subtitle.text = (tr("%d LIFE REMAINING") if GameState.lives == 1 else tr("%d LIVES REMAINING")) % GameState.lives
		_death_subtitle.add_theme_color_override("font_color", Color(1.0, 0.85, 0.40))
	else:
		_death_subtitle.text = tr("GAME OVER")
		_death_subtitle.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	_death_subtitle.add_theme_font_size_override("font_size", 38)
	_death_subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	_death_subtitle.add_theme_constant_override("outline_size", 5)
	_death_subtitle.size = Vector2(_viewport_size.x, 50)
	_death_subtitle.position = Vector2(0, _viewport_size.y * 0.50)
	_death_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fit_banner(_death_subtitle, Fonts.BODY, 38, 5)
	_death_subtitle.modulate = Color(1, 1, 1, 0)
	add_child(_death_subtitle)


## Drives the death dwell. Engine.time_scale ramps to slow-mo and the labels
## fade in. When the timer expires we reload the scene with the appropriate
## GameState — same level for a respawn, level 1 for a game over.
func _update_death(delta: float) -> void:
	if not _death_active:
		return
	_death_time_left = max(0.0, _death_time_left - delta)
	var t: float = 1.0 - (_death_time_left / DEATH_DURATION)
	# Slow-mo ramps in over the first 0.4s, then back to normal at the end
	var slow: float = 1.0 - 0.65 * clamp(t * 2.5, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, t))
	Engine.time_scale = clamp(slow, 0.25, 1.0)
	if _death_label != null:
		_death_label.modulate = Color(1, 1, 1, clamp(t * 2.0, 0.0, 1.0))
	if _death_subtitle != null:
		_death_subtitle.modulate = Color(1, 1, 1, clamp((t - 0.2) * 2.5, 0.0, 1.0))
	if _death_time_left <= 0.0:
		_finish_death_sequence()


# --- Pause overlay ---

## CONTINUE from the start screen: hold the tree paused under a dimmed
## 3-2-1-GO overlay so the player can settle their thumb before the action
## resumes. Timers run in process-always mode because the tree is paused.
## Public entry for other systems that hold the tree paused and want the
## player counted back in (the starbase shop on LEAVE). The countdown keeps
## the tree paused and unpauses itself at GO.
func begin_resume_countdown() -> void:
	if _resume_countdown_active or _cutscene_active:
		return   # whoever is running owns the pause and will release it
	_begin_resume_countdown()


func _begin_resume_countdown() -> void:
	if _resume_countdown_active or _cutscene_active:
		return
	_resume_countdown_active = true
	_focus_lost_in_countdown = false
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 105
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.size = _viewport_size
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	var ready_lbl := Label.new()
	ready_lbl.text = tr("GET READY")
	ready_lbl.add_theme_font_override("font", Fonts.HEADLINE)
	ready_lbl.add_theme_font_size_override("font_size", 44)
	ready_lbl.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	ready_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	ready_lbl.add_theme_constant_override("outline_size", 6)
	ready_lbl.size = Vector2(_viewport_size.x, 60)
	ready_lbl.position = Vector2(0, _viewport_size.y * 0.30)
	ready_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(ready_lbl)
	var num := Label.new()
	num.add_theme_font_override("font", Fonts.HEADLINE)
	num.add_theme_font_size_override("font_size", 180)
	num.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	num.add_theme_color_override("font_outline_color", Color.BLACK)
	num.add_theme_constant_override("outline_size", 10)
	num.size = Vector2(_viewport_size.x, 220)
	num.position = Vector2(0, _viewport_size.y * 0.36)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.pivot_offset = num.size * 0.5
	layer.add_child(num)
	for step in ["3", "2", "1", "GO!"]:
		num.text = tr(step)
		num.scale = Vector2(1.5, 1.5)
		num.modulate.a = 1.0
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(num, "scale", Vector2.ONE, 0.35)
		await get_tree().create_timer(0.55 if step == "GO!" else 0.85, true).timeout
		if not is_inside_tree():
			return
	layer.queue_free()
	_resume_countdown_active = false
	get_tree().paused = false
	if _focus_lost_in_countdown:
		# The app went to the background mid-countdown: come back paused.
		_focus_lost_in_countdown = false
		_toggle_pause()


## Single entry point for keyboard AND the mobile pause button, so the state
## guard lives here. Closing is always allowed; opening is refused while
## dying, warping, entering, in a cutscene, or while something else (the
## starbase shop) already holds the tree paused.
func _toggle_pause() -> void:
	if _pause_layer != null:
		_close_pause()
	elif _can_open_pause():
		_open_pause()


func _can_open_pause() -> bool:
	if _death_active or _warp_active or _entry_active or _cutscene_active or _level_transitioning or _resume_countdown_active:
		return false
	if get_tree().paused:
		return false
	return true


## Snapshot the live player into the carry slot (no penalty) and save. Every
## mid-level save must go through here — Player._ready already consumed the
## carry/respawn slots, so a bare save would persist default gear.
func _snapshot_and_save() -> void:
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null:
		GameState.snapshot_player(player)
	GameState.save_run_state()


## App backgrounded (home swipe, call, notification shade): open the pause
## overlay, which snapshots + saves. Main only exists during gameplay, so this
## never runs on StartScreen.
func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_APPLICATION_FOCUS_OUT:
		return
	if _coop:
		return   # the room does not stop for one phone (phase 4: ghost the ship)
	if not is_inside_tree() or not GameState.has_active_run:
		return
	if _pause_layer != null or _pause_pending:
		return
	if _death_active or _warp_active or _entry_active or _cutscene_active or _level_transitioning:
		return
	if _resume_countdown_active:
		# Countdown holds the tree paused; persist now and let the countdown
		# open the pause overlay instead of unpausing when it ends.
		_focus_lost_in_countdown = true
		_snapshot_and_save()
		return
	if get_tree().paused:
		# Shop holds the tree paused — don't stack the pause overlay on it,
		# just persist the current loadout.
		_snapshot_and_save()
		return
	# Save + freeze NOW (the OS may suspend us right after this returns), but
	# build the overlay deferred: we're inside SceneTree's propagate_notification,
	# so add_child() here fails with "Parent node is busy setting up children"
	# and the tree would stay paused with no overlay. The deferred call runs on
	# the first idle frame after return; nothing auto-resumes on FOCUS_IN.
	Telemetry.track("app_background", Telemetry.snapshot(get_tree().get_first_node_in_group(&"player")))
	Telemetry.flush()
	_snapshot_and_save()
	get_tree().paused = true
	_pause_pending = true
	call_deferred("_open_pause")


func _open_pause() -> void:
	# Pause is the most common quit precursor on mobile (player swipes home
	# or gets a call) — save the full run state before freezing so the app
	# can die mid-pause without losing anything.
	_pause_pending = false
	if _pause_layer != null:
		return
	_snapshot_and_save()
	get_tree().paused = not _coop   # co-op: the menu opens, the world keeps going
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 110
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.size = _viewport_size
	dim.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_layer.add_child(dim)

	var title := Label.new()
	title.text = tr("PAUSED")
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 6)
	title.size = Vector2(_viewport_size.x, 90)
	title.position = Vector2(0, _viewport_size.y * 0.25)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_layer.add_child(title)

	var btn_w: float = 460
	var btn_h: float = 92
	var col_x: float = (_viewport_size.x - btn_w) * 0.5
	var col_y: float = _viewport_size.y * 0.42
	var gap: float = 24

	var resume_btn := _make_pause_button(tr("RESUME"), btn_w, btn_h, _BTN_MAIN)
	resume_btn.position = Vector2(col_x, col_y)
	resume_btn.pressed.connect(_close_pause)
	_pause_layer.add_child(resume_btn)

	var menu_btn := _make_pause_button(tr("MAIN MENU"), btn_w, btn_h, _BTN_NEUTRAL)
	menu_btn.position = Vector2(col_x, col_y + (btn_h + gap))
	menu_btn.pressed.connect(_on_main_menu)
	_pause_layer.add_child(menu_btn)

	if GameState.app_can_quit:
		var quit_btn := _make_pause_button(tr("QUIT"), btn_w, btn_h, _BTN_NEUTRAL)
		quit_btn.name = "QuitButton"
		quit_btn.position = Vector2(col_x, col_y + (btn_h + gap) * 2)
		quit_btn.pressed.connect(_on_quit_app)
		_pause_layer.add_child(quit_btn)

	# Small status line: tells a device bug report whether collisions are alive.
	if _physics_watchdog != null and OS.is_debug_build():
		var diag := Label.new()
		var ship := get_tree().get_first_node_in_group(&"player") as Area2D
		var ship_state: String = "ship %d/%d" % [int(ship.monitoring), int(ship.monitorable)] if ship != null else "no ship"
		diag.text = "%s  %s" % [_physics_watchdog.diag_text(), ship_state]
		diag.add_theme_font_size_override("font_size", 20)
		diag.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
		diag.size = Vector2(_viewport_size.x, 30)
		diag.position = Vector2(0, col_y + (btn_h + gap) * 3 + 8.0)
		diag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_pause_layer.add_child(diag)


## Overlay button colours (QW1, 27/11): the start screen's COL_GREEN for the
## main action, its COL_CYAN for everything else.
const _BTN_MAIN := Color(0.55, 1.0, 0.65)
const _BTN_NEUTRAL := Color(0.55, 0.95, 1.0)
## Start-screen buttons are never shorter than this (canvas px).
const _BTN_MIN_H: float = 88.0


## Pause / game over / victory button in the start screen's look (same font,
## outline, neon border and fills as StartScreen._make_button, copied here so
## StartScreen stays untouched). A long translation shrinks the font so the
## button keeps its width and stays centred where the caller puts it.
func _make_pause_button(text: String, w: float, h: float, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	h = maxf(h, _BTN_MIN_H)
	var fs: int = 36
	var font: Font = Fonts.HEADLINE
	while fs > 20 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36.0 + 10.0 > w:
		fs -= 2
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_stylebox_override("normal", _pause_btn_style(color, 0.18))
	b.add_theme_stylebox_override("hover", _pause_btn_style(color, 0.32))
	b.add_theme_stylebox_override("pressed", _pause_btn_style(color, 0.46))
	b.add_theme_stylebox_override("disabled", _pause_btn_style(Color(0.5, 0.5, 0.55), 0.10))
	b.add_theme_stylebox_override("focus", _pause_btn_style(color, 0.32))
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	return b


func _pause_btn_style(color: Color, fill_alpha: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color.r * 0.25, color.g * 0.25, color.b * 0.25, fill_alpha + 0.35)
	s.border_color = color
	s.set_border_width_all(3)
	s.set_corner_radius_all(14)
	s.shadow_color = Color(color.r, color.g, color.b, 0.45)
	s.shadow_size = 8
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _close_pause() -> void:
	if _pause_layer != null:
		_pause_layer.queue_free()
		_pause_layer = null
	get_tree().paused = false


func _on_main_menu() -> void:
	Engine.time_scale = 1.0
	# No-penalty carry snapshot so Continue from the start screen restores the
	# player's current loadout exactly. has_active_run stays true so Continue
	# is enabled. Never snapshot a finished (0-life) run.
	var player := get_tree().get_first_node_in_group(&"player")
	if GameState.has_active_run and not _game_over:
		Telemetry.track("run_quit", Telemetry.snapshot(player))
		Telemetry.flush()
	if player != null and GameState.lives > 0 and GameState.has_active_run:
		GameState.snapshot_player(player)
	GameState.commit_high_score()
	# commit_high_score already saves — but this is an explicit quit-ish
	# action, so the redundancy is cheap insurance against a store crash.
	GameState.save_run_state()
	get_tree().paused = false
	if _coop:
		Net.send(0, [Net.M.DOWN])
		Net.leave_coop()
	get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn")


func _on_quit_app() -> void:
	if not GameState.app_can_quit:
		# Nothing would happen, and unpausing would leave the fight running
		# behind the menu: leave the run the way MAIN MENU does.
		_on_main_menu()
		return
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().quit()


func _finish_death_sequence() -> void:
	_level_transitioning = true
	_death_active = false
	Engine.time_scale = 1.0
	GameState.commit_high_score()
	if not _game_over:
		# Respawn slot already stashed in _on_player_died — just reload current stage.
		print("Respawning at sector ", GameState.current_level)
		get_tree().reload_current_scene()
	else:
		# Game over — the run wipe and 50% money penalty were already applied
		# and saved in _on_player_died. Visual only: bounce to the start screen.
		GameState.reset_mission_stats()
		if _coop:
			print("GAME OVER — returning to start screen")
			Net.leave_coop()   # solo run, money and lives back as they were
			get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn")
		else:
			_show_game_over()


## Solo game over (21/11): stay on the wreck and let the player choose. PLAY
## AGAIN starts a fresh run at once, without the trip through the main menu.
## The run was already wiped and saved in _on_player_died, so closing the app
## here loses nothing.
## Victory card (22/11): after the ending, a real "you did it" moment with the
## run's numbers, the veteran bonus and a hint that more is coming. CONTINUE
## goes to the start screen (where the online result shows as before).
func _show_victory(card: Dictionary) -> void:
	get_tree().paused = true
	var layer := CanvasLayer.new()
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.08, 0.94)
	dim.size = _viewport_size
	layer.add_child(dim)
	# The sector banner may still be fading in on the root canvas: keep it from
	# showing through the card (display only; it still frees itself as before).
	if _level_banner != null and is_instance_valid(_level_banner):
		_level_banner.visible = false
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.position = Vector2(_viewport_size.x * 0.05, 0)
	box.size = Vector2(_viewport_size.x * 0.90, _viewport_size.y)
	box.add_theme_constant_override("separation", 14)
	layer.add_child(box)
	var secs: int = int(card.get("secs", 0.0))
	var rows: Array = [
		[tr("VICTORY!"), 80, Color(1.0, 0.85, 0.35), Fonts.HEADLINE],
		[tr("ALL %d SECTORS CLEARED") % GameState.MAX_LEVEL, 30, Color(0.7, 0.95, 1.0), null],
		["", 10, Color.WHITE, null],
		[(tr("NEW BEST!  %d") if card.get("best", false) else tr("SCORE  %d")) % int(card.get("score", 0)), 42, Color(1.0, 0.9, 0.5), null],
		[tr("TIME  %s") % ("%d:%02d" % [secs / 60, secs % 60]), 30, Color(0.9, 0.95, 1.0), null],
		[tr("DEATHS  %d") % int(card.get("deaths", 0)), 30, Color(0.9, 0.95, 1.0), null],
		["", 10, Color.WHITE, null],
		[tr("VETERAN BONUS: $%d FOR YOUR NEXT RUN") % GameState.VETERAN_BONUS, 26, Color(0.6, 1.0, 0.7), null],
		[tr("HARDER CHALLENGES ARE COMING. STAY SHARP, PILOT."), 24, Color(0.8, 0.82, 0.95), null],
	]
	for r in rows:
		var l := Label.new()
		l.text = r[0]
		if r[3] != null:
			l.add_theme_font_override("font", r[3])
		l.add_theme_font_size_override("font_size", int(r[1]))
		l.add_theme_color_override("font_color", r[2])
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(_viewport_size.x * 0.90, 0)
		box.add_child(l)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)
	var btn := _make_pause_button(tr("CONTINUE"), 460, 92, _BTN_MAIN)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn"))
	box.add_child(btn)
	Juice.flash(Color(1.0, 0.9, 0.6), 0.5, 0.6)


func _show_game_over() -> void:
	if _game_over_layer != null:
		return
	print("GAME OVER — waiting for PLAY AGAIN or MAIN MENU")
	if _death_label != null:
		_death_label.visible = false
	if _death_subtitle != null:
		_death_subtitle.visible = false
	get_tree().paused = true
	_game_over_layer = CanvasLayer.new()
	_game_over_layer.layer = 110
	_game_over_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_game_over_layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.size = _viewport_size
	_game_over_layer.add_child(dim)

	# QW1 (27/11): one column (title, score, sector + kept funds, buttons) so a
	# long or wrapped line pushes the buttons down instead of sitting under them.
	var box := VBoxContainer.new()
	box.name = "GameOverCard"
	# Centred in the band above the thumb controls (fire wheel, torpedo) so the
	# buttons never sit on them on short screens (tablet).
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.position = Vector2(0, _viewport_size.y * 0.10)
	box.size = Vector2(_viewport_size.x, _viewport_size.y * 0.65)
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_over_layer.add_child(box)

	var title := Label.new()
	title.text = tr("GAME OVER")
	title.add_theme_font_override("font", Fonts.HEADLINE)
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(1.0, 0.30, 0.25))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	title.size = Vector2(_viewport_size.x, 90)
	title.custom_minimum_size = Vector2(_viewport_size.x, 90)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fit_banner(title, Fonts.HEADLINE, 72, 8)
	box.add_child(title)

	var score := Label.new()
	var best: bool = GameState.run_score > 0 and GameState.run_score >= GameState.high_score
	score.text = (tr("NEW BEST!  %d") if best else tr("SCORE  %d")) % GameState.run_score
	score.add_theme_font_size_override("font_size", 40)
	score.add_theme_color_override("font_color", Color(1.0, 0.85, 0.40))
	score.add_theme_color_override("font_outline_color", Color.BLACK)
	score.add_theme_constant_override("outline_size", 5)
	score.custom_minimum_size = Vector2(_viewport_size.x, 54)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score)
	# 22/11 audit: a near miss, not a blank wipe: how far you got and what you keep.
	var info := Label.new()
	info.text = tr("SECTOR %d REACHED") % _go_sector + "\n" + tr("YOU KEEP $%d (HALF YOUR FUNDS)") % _go_kept
	info.add_theme_font_size_override("font_size", 26)
	info.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	info.add_theme_color_override("font_outline_color", Color.BLACK)
	info.add_theme_constant_override("outline_size", 4)
	info.add_theme_constant_override("line_spacing", 6)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(_viewport_size.x * 0.9, 0)
	info.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	var btn_w: float = 460
	var btn_h: float = 92
	var again_btn := _make_pause_button(tr("PLAY AGAIN"), btn_w, btn_h, _BTN_MAIN)
	again_btn.name = "PlayAgainButton"
	again_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	again_btn.pressed.connect(_on_play_again)
	box.add_child(again_btn)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	var menu_btn := _make_pause_button(tr("MAIN MENU"), btn_w, btn_h, _BTN_NEUTRAL)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.pressed.connect(_on_game_over_menu)
	box.add_child(menu_btn)


## The same fresh start as NEW GAME on the start screen (always an ordinary
## run, even after a friend challenge), minus the intro cutscene the player
## has already seen.
func _on_play_again() -> void:
	if _game_over_layer == null:
		return
	_game_over_layer.queue_free()
	_game_over_layer = null
	GameState.begin_run(randi_range(1, 2147483646))
	Online.start_run()
	GameState.lives = GameState.STARTING_LIVES
	GameState.current_level = 1
	GameState.clear_carry()
	Telemetry.start_run("again")
	GameState.clear_respawn()
	GameState.has_active_run = true
	GameState.save_run_state()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_game_over_menu() -> void:
	if _game_over_layer == null:
		return
	_game_over_layer.queue_free()
	_game_over_layer = null
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn")
