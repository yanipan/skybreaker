extends Node2D
## Root scene of the game. For now, spawns a background, title, and player.

const PlayerScript := preload("res://scripts/Player.gd")
const EnemySpawnerScript := preload("res://scripts/EnemySpawner.gd")
const StarfieldScript := preload("res://scripts/Starfield.gd")


## Score awarded per second the player stays alive
const SURVIVAL_SCORE_PER_SECOND: int = 1

var _viewport_size: Vector2
## HUD (27/11 screen pass): everything the player reads lives on its own
## CanvasLayer above the play field, so it never shakes with the camera and no
## boss or shot draws over it. Tests and tools read these names: keep them.
var _money_label: Label        ## the coin counter's number
var _score_label: Label
var _high_score_label: Label
## Heart icons, one per possible life (MAX_LIVES), drawn by the kit (no font glyph).
var _lives_hearts: Array[Control] = []
var _hud_layer: CanvasLayer = null
var _hud_root: Control = null
var _hud_left: VBoxContainer = null
var _hud_right: VBoxContainer = null
var _money_counter: SbKit.SbCounter = null
var _hull_gauge: HullGauge = null
var _vignette: HudVignette = null
var _callout_root: Control = null
var _weapon_meters: Node2D = null
var _mobile_controls: MobileControls = null
var _score_shown: float = -1.0
var _hud_touch_seen: bool = false
## Curtains (warp fade, entry fade) sit on their own layer: above the HUD,
## below the touch controls, like before, but outside the camera shake.
var _curtain_layer: CanvasLayer = null
var _survival_accumulator: float = 0.0

# --- Death sequence ---
# Triggered by EventBus.player_died. Slow-mo + dwell + dramatic label, then
# either reload the same stage (lives left) or full reset (game over).
var _death_active: bool = false
var _death_time_left: float = 0.0
const DEATH_DURATION: float = 2.4
var _death_label: Label = null
var _death_subtitle: Control = null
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
var _level_banner: Control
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
var _warp_tally: SbKit.SbCounter = null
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
var _countdown_num: Label = null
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
	EventBus.boss_spawned.connect(_on_hud_boss_spawned)
	_refresh_hud()
	_layout_hud()
	get_viewport().size_changed.connect(_layout_hud)
	var back := SbKit.back_catcher()
	back.back_unhandled.connect(_on_back_pressed)
	add_child(back)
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
	var box := _make_banner("CoopDownBanner", [
		[tr("SHIP DOWN"), SbTheme.TITLE, SbTheme.DANGER, true],
		[tr("YOUR PARTNER CAN RESCUE YOU\nYOU RETURN IN THE NEXT SECTOR"), SbTheme.SMALL, SbTheme.PRIMARY, false],
	], 0.36)
	box.get_child(0).name = "CoopDownLabel"
	box.get_child(1).name = "CoopDownHint"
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
	var host: Node = _hud_root if _hud_root != null else self
	var l := host.get_node_or_null(node_name) as Control
	if text == "":
		if l != null:
			l.queue_free()
		return
	if l == null:
		l = _make_banner(node_name, [[tr(text), SbTheme.SMALL, SbTheme.PRIMARY, false]], y_frac)
		l.process_mode = Node.PROCESS_MODE_ALWAYS
	else:
		SbKit.set_text(l.get_child(0) as Label, tr(text))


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
	# 27/11: the kit card (veil hides the field, numbers count up, one primary).
	var pop := SbKit.popup(layer, tr(text), false)
	pop.name = "CoopResultPopup"
	var box: VBoxContainer = pop.body
	var res: Dictionary = Net.client.last_result if Net.client != null and is_instance_valid(Net.client) else {}
	var players: Array = res.get("players", [])
	# Kai beside the result (art pass): happy on a won run, sad-but-determined otherwise.
	var kai_mood: String = "happy" if text == "RUN COMPLETE" else ("surprised" if text == "CONNECTION LOST" else "sad")
	if players.is_empty():
		var kp := SbKit.portrait(kai_mood, SbTheme.PORTRAIT_SMALL)
		if kp != null:
			box.add_child(kp)
	else:
		box.add_child(_kai_row(kai_mood, SbKit.label(tr("SECTOR %d REACHED") % int(res.get("sector", GameState.current_level)), SbTheme.BODY, SbTheme.MUTED, "start", "line"), SbTheme.PORTRAIT_SMALL))
		var rows: Array = players.duplicate()
		rows.sort_custom(func(a, b) -> bool: return int(a[2]) > int(b[2]))
		var total: int = 0
		var i: int = 0
		for r in rows:
			total += int(r[2])
			var mine: bool = int(r[0]) == Net.my_peer
			# My own score is the one on my HUD (the server's copy can be a moment old).
			var sc: int = GameState.run_score if mine else int(r[2])
			var nm: String = str(r[1]) if str(r[1]) != "" else tr("PILOT")
			var fmt: String = tr("%s   %s   (YOU)") if mine else "%s   %s"
			var l := SbKit.label("", SbTheme.BUTTON if mine else SbTheme.BODY, SbTheme.PRIMARY if mine else SbTheme.TEXT, "center", "line")
			box.add_child(l)
			_count_up(l, func(v: int) -> String: return fmt % [nm, SbKit.fmt_int(v)], sc, 0.15 * i)
			i += 1
		var team := SbKit.label("", SbTheme.BODY, SbTheme.GOOD, "center", "line")
		box.add_child(team)
		_count_up(team, func(v: int) -> String: return tr("TEAM   %s") % SbKit.fmt_int(v), total, 0.15 * i)
	var b := SbKit.button(tr("CONTINUE"), "primary")
	b.name = "Continue"
	b.pressed.connect(_coop_leave_to_menu)
	box.add_child(b)
	pop.closed.connect(func(how: String) -> void:
		if how == "back":
			_coop_leave_to_menu.call_deferred())
	await get_tree().create_timer(COOP_RESULT_SECS, true, false, true).timeout
	if is_inside_tree():
		_coop_leave_to_menu()


## Writes `make.call(n)` into `l` while n counts from 0 to `to` (kit timing;
## exact at the end; instant with reduce-motion). Display only.
func _count_up(l: Label, make: Callable, to: int, delay: float = 0.0) -> void:
	var tw := SbKit.tween(l)
	if tw == null:
		SbKit.set_text(l, make.call(to))
		return
	l.text = make.call(to)		# measured at its widest first, so the card does not jump
	var sec: float = clampf(SbTheme.COUNT_MIN_SEC + 0.0015 * absf(float(to)), SbTheme.COUNT_MIN_SEC, SbTheme.COUNT_MAX_SEC)
	tw.tween_callback(func() -> void:
		if is_instance_valid(l): l.text = make.call(0))
	tw.tween_interval(maxf(0.0, delay) + SbTheme.POP_SEC)
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(l): l.text = make.call(int(round(v))), 0.0, float(to), sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.text = make.call(to)
			SbKit.bump(l, 0.12))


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
	_update_hud(delta)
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
	# 27/11: a compact row of three weapon chips in the HUD's left column.
	var holder := Control.new()
	holder.name = "WeaponMetersHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = WeaponMeters.block_size()
	holder.add_child(meters)
	if _hud_left != null:
		_hud_left.add_child(holder)
	else:
		add_child(holder)
	_weapon_meters = meters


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
	_shake(intensity, duration)


## Strongest a shake may get (canvas px).
const SHAKE_CAP: float = 22.0
## With reduce-motion on, every shake keeps this much of its strength.
const SHAKE_REDUCED: float = 0.25
## At most this many shakes START in any one second (Q-043: one per kill was
## a constant rattle). More arrive as a small nudge on the running one.
const SHAKE_STARTS_PER_SEC: int = 5
## Shakes at least this strong (death, boss death) always start.
const SHAKE_ALWAYS: float = 15.0
var _shake_starts: Array[int] = []


## THE one way to shake the screen (27/11): every shake in Main, and every
## EventBus.screen_shake_requested, comes through here. Respects the
## reduce-motion preference and a per-second cap. `hold` keeps a steady shake
## going (death dwell) instead of starting a new one. `pin` is the warp
## rumble, called every frame: full strength for `duration` from now, never
## weaker than the shake already running (the pre-27/11 warp feel).
func _shake(intensity: float, duration: float, hold: bool = false, pin: bool = false) -> void:
	if SbPrefs.reduce_motion():
		intensity *= SHAKE_REDUCED
	intensity = minf(intensity, SHAKE_CAP)
	if intensity <= 0.0 or duration <= 0.0:
		return
	if pin:
		_shake_intensity = maxf(_shake_intensity, intensity)
		_shake_time_left = duration
		_shake_duration = duration
		return
	if hold:
		if _shake_time_left <= 0.0:
			_shake_intensity = intensity
			_shake_time_left = duration
			_shake_duration = duration
		else:
			_shake_intensity = maxf(_shake_intensity, intensity)
			_shake_time_left = maxf(_shake_time_left, duration)
			_shake_duration = maxf(_shake_duration, _shake_time_left)
		return
	var now: int = Time.get_ticks_msec()
	while not _shake_starts.is_empty() and now - _shake_starts[0] > 1000:
		_shake_starts.pop_front()
	if _shake_starts.size() >= SHAKE_STARTS_PER_SEC and intensity < SHAKE_ALWAYS and _shake_time_left > 0.0:
		_shake_intensity = minf(_shake_intensity + intensity * 0.1, SHAKE_CAP)
		return
	_shake_starts.append(now)
	# The strongest shake leads. A weaker one arriving on top adds a third of
	# itself, so a chain of kills builds instead of being swallowed (capped).
	if intensity > _shake_intensity or _shake_time_left <= 0.0:
		_shake_intensity = intensity
		_shake_time_left = duration
		_shake_duration = duration
		_shake_phase = Vector2(randf() * TAU, randf() * TAU)
		_shake_dir = Vector2(randf_range(0.7, 1.3), randf_range(0.7, 1.3))
	else:
		_shake_intensity = minf(_shake_intensity + intensity * 0.33, SHAKE_CAP)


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
	_camera.offset += _feel_boss_shake_tick(delta)   # 27/11 boss show layer


## The HUD layer (27/11 screen pass, Q-010 / Q-017 / Q-045 / Q-056 / Q-083).
## Left column: hearts (lives), ONE health gauge (hull with the shield pips on
## top), coins, the three weapon chips. Right column: score and best. All of
## it on a CanvasLayer above the play field: no camera shake, no boss on top.
## The old in-game logo is gone: it sat under the Dynamic Island and took the
## room the hearts and health need.
func _spawn_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HudLayer"
	_hud_layer.layer = HUD_LAYER
	add_child(_hud_layer)
	_hud_root = Control.new()
	_hud_root.name = "HudRoot"
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.theme = SbTheme.make_theme()
	_hud_layer.add_child(_hud_root)
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Low-hull edge glow first, so every HUD widget draws over it.
	_vignette = HudVignette.new()
	_vignette.name = "HudVignette"
	_hud_root.add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_hud_left = VBoxContainer.new()
	_hud_left.name = "HudLeft"
	_hud_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_left.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	_hud_root.add_child(_hud_left)

	var hearts := HBoxContainer.new()
	hearts.name = "Hearts"
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.add_theme_constant_override(&"separation", 2)
	_hud_left.add_child(hearts)
	for i in GameState.MAX_LIVES:
		var heart := SbKit.icon("heart", HEART_PX)
		heart.name = "Heart%d" % i
		heart.visible = false
		hearts.add_child(heart)
		_lives_hearts.append(heart)
	# Clarity pass 27/11: the hearts say what they are (kid panels: three life meters, no word).
	var lives_word := SbKit.label(tr("LIVES"), SbTheme.SMALL, SbTheme.TEXT, "start", "line")
	lives_word.name = "LivesWord"
	lives_word.add_theme_font_override(&"font", SbTheme.strong_font())
	lives_word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lives_word.autowrap_mode = TextServer.AUTOWRAP_OFF		# one word: never squeezed by the row
	lives_word.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	hearts.add_child(lives_word)
	hearts.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)

	_hull_gauge = HullGauge.new()
	_hull_gauge.name = "HullGauge"
	_hud_left.add_child(_hull_gauge)

	_money_counter = SbKit.counter(GameState.money, "money", SbTheme.BODY)
	_money_counter.name = "Coins"
	_money_counter.alignment = BoxContainer.ALIGNMENT_BEGIN
	_money_counter.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hud_left.add_child(_money_counter)
	_money_label = _money_counter.value_label
	_coin_seen = GameState.money

	_hud_left.minimum_size_changed.connect(_queue_hud_layout)
	_hud_right = VBoxContainer.new()
	_hud_right.name = "HudRight"
	_hud_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_right.add_theme_constant_override(&"separation", -SbTheme.SPACE_S)
	_hud_right.custom_minimum_size.x = HUD_RIGHT_W
	_hud_root.add_child(_hud_right)
	_hud_right.minimum_size_changed.connect(_queue_hud_layout)
	_score_label = SbKit.label("", SbTheme.BUTTON, SbTheme.TEXT, "end", "line")
	_score_label.name = "ScoreLabel"
	_score_label.add_theme_font_override(&"font", SbTheme.strong_font())
	_hud_right.add_child(_score_label)
	_high_score_label = SbKit.label("", SbTheme.SMALL, SbTheme.PRIMARY, "end", "line")
	_high_score_label.name = "BestLabel"
	_hud_right.add_child(_high_score_label)
	# Friend challenge: the target stays on screen for the whole run.
	if GameState.challenge_code != "":
		var ch := SbKit.label(tr("BEAT %s  %d") % [GameState.challenge_name, GameState.challenge_target], SbTheme.SMALL, SbTheme.GOOD, "end", "line")
		ch.name = "ChallengeLabel"
		_hud_right.add_child(ch)

	# Combo callouts and big words land here (Juice looks the group up): above
	# the play field, under the HUD columns' reserved band, never shaking.
	_callout_root = Control.new()
	_callout_root.name = "Callouts"
	_callout_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout_root.add_to_group(&"sb_hud_callouts")
	_hud_root.add_child(_callout_root)
	_callout_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Guides draw above the touch controls (layer 50) so the arrow and bubble
	# are never under the wheel; below every popup.
	var gl := CanvasLayer.new()
	gl.name = "GuideLayer"
	gl.layer = GUIDE_LAYER
	add_child(gl)
	_guide_root = Control.new()
	_guide_root.name = "GuideRoot"
	_guide_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_root.theme = _hud_root.theme
	gl.add_child(_guide_root)
	_guide_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ensure_guide_placer.call_deferred()		# final round 28/11: it also places the shop's guide

	_curtain_layer = CanvasLayer.new()
	_curtain_layer.name = "CurtainLayer"
	_curtain_layer.layer = CURTAIN_LAYER
	add_child(_curtain_layer)


const HUD_LAYER: int = 40
const CURTAIN_LAYER: int = 45
const GUIDE_LAYER: int = 60
var _guide_root: Control = null
const HUD_RIGHT_W: float = 300.0
const HEART_PX: float = 40.0


## Places the two HUD columns inside the safe area, clear of the pause button.
## Runs at start, on every resize, on a language change, and whenever the touch
## layer or the pause button's place changes (_update_hud watches both).
## 27/11 (sim pass r1, finding 1): the pause button's room is kept even while
## the button is hidden (cutscene and its 0.6 s grace), so the score never
## spreads under it and nothing has to re-run when it comes back.
func _layout_hud() -> void:
	if _hud_left == null or not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var top: float = float(ins.top) + SbTheme.SPACE_S
	var mc := _touch_layer()
	# Clarity pass 27/11: the weapon levels show ONCE. With the touch layer the fire wheel carries the
	# picture and "LV n" of each gun, so the top-left chips stand down; without it (desktop) they stay.
	if _weapon_meters != null and is_instance_valid(_weapon_meters) and _weapon_meters.get_parent() is Control:
		(_weapon_meters.get_parent() as Control).visible = not (mc != null and mc.visible)
	_hud_left.position = Vector2(float(ins.left) + SbTheme.SPACE_M, top)
	_hud_left.size = _hud_left.get_combined_minimum_size()
	var right_edge: float = vp.x - float(ins.right) - SbTheme.SPACE_M
	var pause_rect := _pause_rect(mc)
	if pause_rect.size.x > 0.0:
		right_edge = minf(right_edge, pause_rect.position.x - SbTheme.SPACE_S)
	_hud_pause_seen = pause_rect
	var w: float = minf(HUD_RIGHT_W, right_edge - (_hud_left.position.x + _hud_left.size.x + SbTheme.SPACE_S))
	_hud_right.custom_minimum_size.x = w
	_hud_right.size = Vector2(w, _hud_right.get_combined_minimum_size().y)
	_hud_right.position = Vector2(right_edge - w, top)
	_hud_touch_seen = mc != null and mc.visible
	ScorePopup.hud_bottom = maxf(_hud_left.position.y + _hud_left.size.y, _hud_right.position.y + _hud_right.size.y)
	if score_dodged:
		_hud_right.position = _score_dodge_pos()
	_aim_popups()


var _hud_layout_queued: bool = false

## Wrapped labels report their real height a frame late: lay out again then.
func _queue_hud_layout() -> void:
	if _hud_layout_queued:
		return
	_hud_layout_queued = true
	(func() -> void:
		_hud_layout_queued = false
		_layout_hud()).call_deferred()


## Where the pause button sits (visible or not) while the touch layer is shown; empty otherwise.
## In the touch layer's own coordinates, which are the HUD's (both layers are unscaled, full screen).
var _hud_pause_seen: Rect2 = Rect2()

func _pause_rect(mc: MobileControls) -> Rect2:
	if mc == null or not mc.visible or mc._pause_btn == null or not is_instance_valid(mc._pause_btn):
		return Rect2()
	return Rect2(mc._pause_btn.position, mc._pause_btn.size)


func _touch_layer() -> MobileControls:
	if _mobile_controls != null and is_instance_valid(_mobile_controls):
		return _mobile_controls
	return null


func _refresh_hud() -> void:
	if _money_counter != null:
		_money_counter.set_value(GameState.money)
	_refresh_score(false)
	# One heart per remaining life — caps at MAX_LIVES, none on GAME OVER.
	var shown_lives: int = clamp(0 if _game_over else GameState.lives, 0, GameState.MAX_LIVES)
	for i in _lives_hearts.size():
		_lives_hearts[i].visible = i < shown_lives
	if _cmp_lives != null:
		_cmp_lives.text = SbKit.fmt_int(shown_lives)


## Score counts up to the real number (exact at the end); best follows it live.
func _refresh_score(animate: bool) -> void:
	if _score_label == null:
		return
	var target: float = float(GameState.run_score)
	if _score_shown < 0.0 or not animate or not SbKit.animating():
		_score_shown = target
	_write_score()


## The two formats, translated once per scene (and again on a language change).
var _fmt_score: String = ""
var _fmt_best: String = ""
## What the labels show now: a label is written only when its number changes.
var _score_written: int = -1
var _best_written: int = -1


func _write_score() -> void:
	if _score_label == null:
		return
	if _fmt_score == "":
		_fmt_score = tr("SCORE  %s")
		_fmt_best = tr("BEST %s")
	var shown: int = int(round(_score_shown))
	if shown != _score_written:
		_score_written = shown
		_score_label.text = _fmt_score % SbKit.fmt_int(shown)
	if _high_score_label != null:
		# Display round 2 (28/11): no BEST on the very first run (no saved record yet): it only ever repeated
		# SCORE and kids asked which number they chase (panel review r2).
		var has_record: bool = GameState.high_score > 0
		if _high_score_label.visible != has_record:
			_high_score_label.visible = has_record
		# Show the higher of saved best vs the current run, so a new record
		# updates live as the player passes their previous best.
		var best: int = max(GameState.high_score, GameState.run_score)
		if best != _best_written:
			_best_written = best
			_high_score_label.text = _fmt_best % SbKit.fmt_int(best)


## Per-frame HUD upkeep: score count-up, health gauge, low-hull warning,
## shield and boss moments, guides. Reads the game, never writes it.
var _hud_hp_frac: float = 1.0
var _hud_shield: float = -1.0
var _hud_low: bool = false
var _hud_boss_phase: Dictionary = {}
## The live player and bosses, looked up again only when they change (no
## group array or tree search per frame). Untyped on purpose: a freed node
## must never be assigned into a typed variable.
var _hud_player = null
var _hud_bosses: Array = []


func _hud_player_node() -> Node2D:
	if not is_instance_valid(_hud_player) or not _hud_player.is_inside_tree() or not _hud_player.is_in_group(&"player"):
		_hud_player = get_tree().get_first_node_in_group(&"player")
	return _hud_player as Node2D if is_instance_valid(_hud_player) else null


func _update_hud(delta: float) -> void:
	if _hud_root == null:
		return
	var mc := _touch_layer()
	if (mc != null and mc.visible) != _hud_touch_seen or _pause_rect(mc) != _hud_pause_seen:
		_layout_hud()
	var target: float = float(GameState.run_score)
	if not is_equal_approx(_score_shown, target):
		if not SbKit.animating() or absf(target - _score_shown) < 1.0:
			_score_shown = target
		else:
			_score_shown = move_toward(_score_shown, target, maxf(30.0, absf(target - _score_shown) * 6.0) * delta)
		_write_score()
	var p := _hud_player_node()
	if p != null and "weapon_mark_hidden" in p:
		p.weapon_mark_hidden = mc != null and mc.visible		# the wheel shows the active gun
	if p != null and "hp" in p and "max_hp" in p:
		var frac: float = clampf(float(p.hp) / maxf(1.0, float(p.max_hp)), 0.0, 1.0)
		var sh: float = float(p.shield) if "shield" in p else 0.0
		var msh: int = int(p.max_shield) if "max_shield" in p else 0
		if _hud_shield >= 0.0 and not _death_active:
			if floorf(sh) < floorf(_hud_shield):
				if sh < 1.0:
					_feel_shield_break()
				else:
					_feel_shield_hit()
		_hud_shield = sh
		_hud_hp_frac = frac
		if _hull_gauge != null:
			_hull_gauge.set_values(frac, sh, msh)
		if _cmp_bars != null:
			_cmp_bars.set_values(frac, sh, msh)
		var low: bool = frac <= LOW_HULL_FRAC and frac > 0.0 and not _death_active
		if low != _hud_low:
			_hud_low = low
			_feel_low_hull(low)
	var boss_count: int = get_tree().get_node_count_in_group(&"bosses")
	if boss_count == 0:
		if not _hud_bosses.is_empty():
			_hud_bosses.clear()
	else:
		if boss_count != _hud_bosses.size():
			_hud_bosses = get_tree().get_nodes_in_group(&"bosses")
		var stale: bool = false
		for b in _hud_bosses:
			if not is_instance_valid(b) or not b.is_inside_tree():
				stale = true
				continue
			if not "_phase" in b:
				continue
			# 27/11: display phase (co-op puppets compute it from hp; solo = _phase)
			var ph: int = int(b.display_phase()) if b.has_method(&"display_phase") else int(b._phase)
			var key: int = b.get_instance_id()
			if _hud_boss_phase.has(key) and ph > int(_hud_boss_phase[key]):
				_feel_boss_phase(b, ph)
			_hud_boss_phase[key] = ph
		if stale:
			_hud_bosses.clear()		# looked up again next frame
	_update_boss_mode(boss_count > 0 and boss_hud_enabled)
	_update_score_fade(boss_count > 0, delta)
	_update_hud_backing(boss_count > 0 and not boss_mode, delta)
	_feel_boss_warning_poll()
	_update_guides(delta)
	arbitrate_text_layers()


const LOW_HULL_FRAC: float = 0.3

## Clarity pass 27/11: while a boss is on screen the SCORE / BEST block faded to 15%. Display round 2
## (28/11): that was not enough when the boss sprite sits on it (kid panels, frames 84 / 89). Now the block
## stays fully shown while no boss touches it; when a boss's picture overlaps it, the block moves under the
## left column (below the coins), and if a boss covers that spot too it hides until the way is clear. The
## boss itself is never touched. Display only.
const SCORE_BOSS_ALPHA: float = 0.15
const SCORE_FADE_PER_SEC: float = 3.0
## Space kept between the block and a boss's picture.
const SCORE_BOSS_GAP: float = 12.0
var score_dodged: bool = false		## the block sits under the left column now (tests read it)
var _score_align: Dictionary = {}		## label -> its home alignment


func _update_score_fade(boss_up: bool, delta: float) -> void:
	if _hud_right == null or boss_mode or boss_mode_k > 0.0:
		return		# boss mode owns the columns' alpha
	# Final round 28/11 (kid panel B, art director): the score keeps ONE home, top right, in every boss fight.
	# The HUD layer draws above the boss and a soft dark backing (_update_hud_backing) keeps it readable, so the
	# block no longer moves under the coins or hides.
	var want_dodge: bool = false
	var want: float = 1.0
	if want_dodge != score_dodged:
		score_dodged = want_dodge
		_place_score_block()
	var a: float = _hud_right.modulate.a
	if is_equal_approx(a, want):
		return
	a = want if not SbKit.animating() else move_toward(a, want, SCORE_FADE_PER_SEC * 2.0 * delta)
	_hud_right.modulate.a = a


## Where the score block's words are (canvas), at home (top right) or dodged (under the left column).
func score_rect(dodged: bool) -> Rect2:
	var w: float = 0.0
	for c in _hud_right.get_children():
		if c is Label and (c as Label).visible:
			var l := c as Label
			var px: int = l.get_theme_font_size(&"font_size")
			w = maxf(w, l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	w = minf(w + 8.0, _hud_right.size.x)
	var h: float = _hud_right.size.y
	if dodged:
		return Rect2(_score_dodge_pos(), Vector2(w, h))
	var home: Vector2 = _score_home_pos()
	return Rect2(Vector2(home.x + _hud_right.size.x - w, home.y), Vector2(w, h))


func _score_home_pos() -> Vector2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var right_edge: float = vp.x - float(ins.right) - SbTheme.SPACE_M
	var pr := _pause_rect(_touch_layer())
	if pr.size.x > 0.0:
		right_edge = minf(right_edge, pr.position.x - SbTheme.SPACE_S)
	return Vector2(right_edge - _hud_right.size.x, float(ins.top) + SbTheme.SPACE_S)


func _score_dodge_pos() -> Vector2:
	return Vector2(_hud_left.position.x, _hud_left.position.y + _hud_left.size.y + SbTheme.SPACE_S)


## True when any boss's picture (its size box, grown by SCORE_BOSS_GAP) overlaps `r`.
func _hud_bosses_over(r: Rect2) -> bool:
	for b in _hud_bosses:
		if not is_instance_valid(b) or not b.is_inside_tree() or not "boss_size" in b:
			continue
		var xf: Transform2D = (b as Node2D).get_global_transform_with_canvas()
		var half: float = 0.5 * float(b.boss_size) * absf(xf.get_scale().x)
		if Rect2(xf.origin - Vector2(half, half), Vector2(half, half) * 2.0).grow(SCORE_BOSS_GAP).intersects(r):
			return true
	return false


## Puts the block at home (right aligned) or under the left column (left aligned).
func _place_score_block() -> void:
	if _hud_right == null:
		return
	for c in _hud_right.get_children():
		if c is Label:
			var l := c as Label
			if not _score_align.has(l):
				_score_align[l] = l.horizontal_alignment
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if score_dodged else int(_score_align[l])
	_hud_right.position = _score_dodge_pos() if score_dodged else _score_home_pos()
	_aim_popups()


## Display round 2: score popups fly into SCORE, coin popups into the coin counter (canvas points).
func _aim_popups() -> void:
	if _score_label != null and _hud_right != null:
		var r := score_rect(score_dodged)
		ScorePopup.score_target = Vector2(r.position.x + r.size.x * 0.5, r.position.y + _score_label.size.y * 0.5)
	if _money_counter != null:
		var mr: Rect2 = _money_counter.get_global_rect()
		ScorePopup.coin_target = mr.position + Vector2(minf(mr.size.x, 60.0) * 0.5, mr.size.y * 0.5)


## Writes every HUD number at once (screenshot tools call it).
func _snap_hud() -> void:
	_score_shown = float(GameState.run_score)
	_write_score()
	if _money_counter != null:
		_money_counter.set_value(GameState.money, false)


func _on_money_changed(_value: int) -> void:
	if _money_counter != null:
		if GameState.money > _coin_seen and _coin_seen >= 0:
			_coin_tick()
		_coin_seen = GameState.money
		_money_counter.set_value(GameState.money)
	_refresh_hud()


## Final round 28/11 (panels r4: "my coin number says 0 with coins everywhere"): the moment a coin is taken
## the counter ticks: the number lights white and fades back to gold, and the row bumps (the bump obeys
## reduce motion; the colour flash is not motion). Display only.
var _coin_seen: int = -1
var coin_ticks: int = 0		## how many times the counter ticked (tests)
const COIN_TICK_SECS: float = 0.35


func _coin_tick() -> void:
	coin_ticks += 1
	var l: Label = _money_label
	if l == null or not is_instance_valid(l) or not l.is_inside_tree():
		return
	if _money_counter != null and is_instance_valid(_money_counter) and _money_counter.is_inside_tree():
		SbKit.bump(_money_counter, 0.18)
	l.self_modulate = Color(2.2, 2.2, 2.2, 1.0)
	if _coin_tick_tw != null and _coin_tick_tw.is_valid():
		_coin_tick_tw.kill()
	_coin_tick_tw = l.create_tween()
	if _coin_tick_tw == null:
		l.self_modulate = Color.WHITE
		return
	_coin_tick_tw.tween_property(l, "self_modulate", Color.WHITE, COIN_TICK_SECS)


var _coin_tick_tw: Tween = null


# ---------------------------------------------------------------- final round 28/11: boss HUD backing
# The HUD layer already draws above the boss, but a boss picture behind LIVES / SHIELD / coins / SCORE made
# them hard to read (frames 84, 89). While a boss is here, a soft dark rounded panel sits behind each HUD
# column. Display only.
const HUD_BACK_ALPHA: float = 0.62
## Test hook (QBossHudSeq): false = the HUD never enters boss mode. Display only either way.
static var boss_hud_enabled: bool = true
var _hud_back: Array[Panel] = []


func _update_hud_backing(boss_up: bool, delta: float) -> void:
	if _hud_root == null or _hud_left == null:
		return
	if _hud_back.is_empty():
		for i in 2:
			var pn := Panel.new()
			pn.name = "HudBackLeft" if i == 0 else "HudBackRight"
			pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(SbTheme.OUTLINE, HUD_BACK_ALPHA)
			sb.set_corner_radius_all(SbTheme.SPACE_M)
			pn.add_theme_stylebox_override(&"panel", sb)
			pn.modulate.a = 0.0
			pn.visible = false
			_hud_root.add_child(pn)
			_hud_root.move_child(pn, _hud_left.get_index())
			_hud_back.append(pn)
	var want: float = 1.0 if boss_up else 0.0
	for i in 2:
		var pn := _hud_back[i]
		var col: Control = _hud_left if i == 0 else _hud_right
		var want_i: float = want
		if i == 0 and want > 0.0 and _boss_lock_under(Rect2(col.position, col.size).grow(SbTheme.SPACE_S)):
			want_i = HUD_BACK_UNDER_LOCK / HUD_BACK_ALPHA   # 28/11 finale locks: a live gold lock shows through
		var a: float = want_i if not SbKit.animating() else move_toward(pn.modulate.a, want_i, 4.0 * delta)
		pn.modulate.a = a
		pn.visible = a > 0.01
		if pn.visible:
			var r := Rect2(col.position, col.size)
			if i == 1:
				r = score_rect(false)
			r = r.grow(SbTheme.SPACE_S)
			pn.position = r.position
			pn.size = r.size


## The HUD's backing panels (tests).
func hud_backing() -> Array[Panel]:
	return _hud_back


# ---------------------------------------------------------------- boss mode (owner, TestFlight 43, 28/11)
# "The bosses are hidden behind the top info / bars." While a boss (or mini-boss) is on screen the wide top
# HUD steps aside: a narrow column hugs the left safe edge BELOW the lowest point any boss on screen reaches
# (its stop line, its bob and its size: bosses never come lower, so the column never sits on one), with the
# lives as one heart and a number, and the shield and health as two slim vertical bars with their pictures on
# top (no words, no backing box, dark outlines). Coins and SCORE / BEST step away and come back after. The
# boss bar, its name and the driver talk stay where they are. The switch is a 0.25 s kit tween (reduce
# motion: at once). The finale's "fade the backing over a live lock" hook is never reached in boss mode (no
# backing is drawn there); it stays, harmless, for boss_hud_enabled = false. Display only.

const BOSS_MODE_SECS: float = 0.25
const CMP_W: float = 88.0
var boss_mode: bool = false			## the compact column is the HUD now (tests read it)
var boss_mode_k: float = 0.0:			## 0 = wide HUD, 1 = compact column
	set(v):
		boss_mode_k = v
		_apply_boss_mode_k()
var _hud_compact: Control = null
var _cmp_lives: Label = null
var _cmp_bars: CompactBars = null
var _bm_tw: Tween = null
var _cmp_floor: float = 0.0		## lowest bottom of the driver talk window seen this boss fight


func _build_compact() -> void:
	_hud_compact = VBoxContainer.new()
	_hud_compact.name = "HudCompact"
	_hud_compact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_compact.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	_hud_compact.visible = false
	_hud_root.add_child(_hud_compact)
	var row := HBoxContainer.new()
	row.name = "Lives"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 2)
	row.add_child(SbKit.icon("heart", HEART_PX))
	_cmp_lives = SbKit.label(SbKit.fmt_int(clampi(GameState.lives, 0, GameState.MAX_LIVES)), SbTheme.SMALL, SbTheme.TEXT, "start", "line")
	_cmp_lives.name = "LivesNumber"
	_cmp_lives.add_theme_font_override(&"font", SbTheme.strong_font())
	_cmp_lives.add_theme_color_override(&"font_outline_color", SbTheme.OUTLINE)
	_cmp_lives.add_theme_constant_override(&"outline_size", SbTheme.TEXT_OUTLINE)
	_cmp_lives.autowrap_mode = TextServer.AUTOWRAP_OFF
	_cmp_lives.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
	_cmp_lives.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_cmp_lives)
	_hud_compact.add_child(row)
	_cmp_bars = CompactBars.new()
	_cmp_bars.name = "Bars"
	_hud_compact.add_child(_cmp_bars)
	if _hull_gauge != null:
		_cmp_bars.set_values(_hull_gauge.hp_frac, _hull_gauge.shield, _hull_gauge.max_shield)


func _update_boss_mode(on: bool) -> void:
	if _hud_root == null:
		return
	if _hud_compact == null:
		_build_compact()
	if on and boss_mode:
		_place_compact()
	if on == boss_mode:
		return
	boss_mode = on
	if on:
		_cmp_floor = 0.0
		_place_compact()
	if _bm_tw != null and _bm_tw.is_valid():
		_bm_tw.kill()
	var to: float = 1.0 if on else 0.0
	_bm_tw = SbKit.tween(self)
	if _bm_tw == null:
		boss_mode_k = to
		return
	_bm_tw.tween_property(self, "boss_mode_k", to, BOSS_MODE_SECS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _apply_boss_mode_k() -> void:
	var k: float = boss_mode_k
	for col in [_hud_left, _hud_right]:
		if col != null and is_instance_valid(col):
			(col as Control).modulate.a = 1.0 - k
			(col as Control).visible = k < 0.99
	if _hud_compact != null and is_instance_valid(_hud_compact):
		_hud_compact.modulate.a = k
		_hud_compact.visible = k > 0.01


## The column hugs the left safe edge, its top under the lowest point of every boss on screen.
func _place_compact() -> void:
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var top: float = float(ins.top) + SbTheme.SPACE_S
	for b in _hud_bosses:
		if not is_instance_valid(b) or not b.is_inside_tree() or not "boss_size" in b:
			continue
		var xf: Transform2D = (b as Node2D).get_global_transform_with_canvas()
		var stop: float = float(b._target_y) if "_target_y" in b else (b as Node2D).position.y
		var low: float = (xf * Vector2(0, stop - (b as Node2D).position.y)).y + BOSS_BOB + 0.5 * float(b.boss_size) * absf(xf.get_scale().y)
		top = maxf(top, low + SbTheme.SPACE_S)
	# the driver talk window stays where it is: the column goes below the lowest place it has been this fight
	var comm: Node = get_node_or_null(^"BossComm")
	if comm != null and comm.has_method(&"window"):
		var w: Variant = comm.call(&"window")
		if w != null and is_instance_valid(w) and (w as Control).is_visible_in_tree():
			var wxf: Transform2D = (w as Control).get_global_transform_with_canvas()
			var vh: float = get_viewport().get_visible_rect().size.y
			var wb: float = (wxf * Vector2(0, (w as Control).size.y)).y
			if (w as Control).size.y < vh * 0.25 and wb < vh * 0.6:		# a window still measuring its text is ignored
				_cmp_floor = maxf(_cmp_floor, wb + SbTheme.SPACE_S)
	top = maxf(top, _cmp_floor)
	_hud_compact.size = Vector2(CMP_W, 0)
	_hud_compact.size = Vector2(CMP_W, _hud_compact.get_combined_minimum_size().y)
	_hud_compact.position = Vector2(float(ins.left) + SbTheme.SPACE_XS, top)


## Boss.gd's vertical bob (sin * 18 around its stop line), read here for the column's place.
const BOSS_BOB: float = 18.0


## Lives the compact column shows (tests).
func compact_lives() -> int:
	return int(_cmp_lives.text) if _cmp_lives != null else -1


## Health fraction, shield and low warning the compact bars show (tests).
func compact_values() -> Dictionary:
	if _cmp_bars == null:
		return {}
	return {"hp": _cmp_bars.hp_frac, "shield": _cmp_bars.shield, "low": _cmp_bars.low}


## Every lasting HUD element on screen now, canvas rects (tests measure how much of a boss they cover):
## the left column's rows, the score block, the backing panels, the boss-mode column. Not the pause button
## (MobileControls), not passing words (callouts, banners), not the boss's own bar.
func hud_element_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _hud_left != null and _hud_left.is_visible_in_tree() and _hud_left.modulate.a > 0.05:
		for c in _hud_left.get_children():
			if c is Control and (c as Control).visible:
				out.append((c as Control).get_global_rect())
	if _hud_right != null and _hud_right.is_visible_in_tree() and _hud_right.modulate.a > 0.05:
		out.append(score_rect(score_dodged))
	for pn in _hud_back:
		if is_instance_valid(pn) and pn.visible and pn.modulate.a > 0.05:
			out.append(pn.get_global_rect())
	if _hud_compact != null and _hud_compact.is_visible_in_tree() and _hud_compact.modulate.a > 0.05:
		for c in _hud_compact.get_children():
			if c is Control and (c as Control).visible:
				out.append((c as Control).get_global_rect())
	return out


## Finale locks (28/11, display only): the lives column's backing fades to this alpha while a live gold lock of the
## finale sits under it (at the left end of its drift), so the target reads through; the HUD text stays as it is.
const HUD_BACK_UNDER_LOCK: float = 0.15


func _boss_lock_under(r: Rect2) -> bool:
	for b in _hud_bosses:
		if is_instance_valid(b) and b.is_inside_tree() and b.has_method("live_lock_canvas_rects"):
			for lr in b.live_lock_canvas_rects():
				if (lr as Rect2).intersects(r):
					return true
	return false


# ---------------------------------------------------------------- final round 28/11: text layers
# Kids and the art director saw a pickup tag, a combo word, a boss banner and a guide box on top of each other.
# One layer wins by priority: boss banner > guide > combo word > pickup tag. A lower one that would touch a
# higher one waits (hidden) until the way is clear; while a boss banner is up no pickup tag shows at all.
# Display only: reads the screen, hides words, never changes what they say or anything in the game.

## Visible text boxes per layer, canvas coordinates: {"boss": [], "guide": [], "combo": [], "tags": []}.
## `include_hidden`: also the ones this rule is holding back (tests).
func text_layer_rects(include_hidden: bool = false) -> Dictionary:
	var out := {"boss": [], "guide": [], "combo": [], "tags": []}
	if not is_inside_tree():
		return out
	if _hud_root != null:
		for n in [_boss_warning, _hud_root.get_node_or_null(^"BossNameCard"), _hud_root.get_node_or_null(^"BossDefeatedCard")]:
			if not is_instance_valid(n) or not (n as CanvasItem).is_visible_in_tree():
				continue
			var band: Control = (n as Node).get_node_or_null(^"BossWarningBand") as Control
			var c: Control = band if band != null else n as Control
			out.boss.append(c.get_global_rect())
	for b in _hud_bosses:
		if not is_instance_valid(b) or not b.is_inside_tree():
			continue
		for h in (b as Node).get_children():
			if h is Label and String(h.name).begins_with("BossHint") and (h as Label).is_visible_in_tree() and (h as Label).modulate.a > 0.05:
				var hl := h as Label
				out.boss.append(Rect2(hl.get_global_transform_with_canvas().origin, hl.size * hl.get_global_transform_with_canvas().get_scale()))
	var c0 := SbCoach.current()
	if c0 != null and c0._bubble != null and is_instance_valid(c0._bubble) and c0._bubble.is_visible_in_tree():
		out.guide.append(c0._bubble.get_global_rect())
	if _callout_root != null:
		var destroyed: String = tr("DESTROYED!")
		for n in _callout_root.get_children():
			if n is ScorePopup:
				var sp := n as ScorePopup
				if sp._label == null or (not include_hidden and not sp.visible):
					continue
				var r := sp._label.get_global_rect()
				(out.boss if sp.text == destroyed else out.combo).append(r)
			elif String(n.name).contains(Pickup.TAG_NAME) and n is Control and (include_hidden or (n as Control).visible):
				out.tags.append((n as Control).get_global_rect())
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		if is_instance_valid(pk) and pk.has_method(&"flight_tag_canvas_rect"):
			var fr: Rect2 = pk.flight_tag_canvas_rect()
			if fr.size.x > 0.0:
				out.tags.append(fr)
	return out


func _exit_tree() -> void:
	Pickup.tags_held = false
	Pickup.tag_blockers = []


## Runs every frame after the HUD: hides lower text layers that touch higher ones.
func arbitrate_text_layers() -> void:
	if not is_inside_tree():
		return
	var L: Dictionary = text_layer_rects(true)
	var boss: Array = L.boss
	var guide: Array = []
	# a guide box gives way (waits, hidden) while it would touch a boss banner
	var c0 := SbCoach.current()
	if c0 != null and c0._bubble != null and is_instance_valid(c0._bubble):
		var gr: Rect2 = c0._bubble.get_global_rect()
		var wait: bool = _touches(gr, boss)
		if c0.visible == wait:
			c0.visible = not wait
		if not wait:
			guide.append(gr.grow(SbTheme.SPACE_S))		# a margin: lower words also move during the frame
	# combo words give way to a boss banner or a guide
	var combo_up: Array[Rect2] = []
	if _callout_root != null:
		var destroyed: String = tr("DESTROYED!")
		for n in _callout_root.get_children():
			if n is ScorePopup and (n as ScorePopup)._label != null and (n as ScorePopup).text != destroyed:
				var sp := n as ScorePopup
				var r := sp._label.get_global_rect()
				var rg := r.grow_individual(r.size.x * 0.3, r.size.y * 0.3, r.size.x * 0.3, r.size.y * 0.3)		# it pops and rises
				var hide: bool = _touches(rg, boss) or _touches(rg, guide)
				sp.visible = not hide
				if not hide:
					combo_up.append(r)
	# pickup tags give way to everything above them
	var block: Array[Rect2] = []
	for r in guide:
		block.append(r)
	for r in combo_up:
		block.append(r.grow_individual(r.size.x * 0.3, r.size.y * 0.3, r.size.x * 0.3, r.size.y * 0.3))		# room for the pop-in growth
	Pickup.tags_held = not boss.is_empty()
	Pickup.tag_blockers = block
	if _callout_root != null:
		for n in _callout_root.get_children():
			if String(n.name).contains(Pickup.TAG_NAME) and n is Control:
				var tr_: Rect2 = (n as Control).get_global_rect()
				(n as Control).visible = not (Pickup.tags_held or _touches(tr_, block))


static func _touches(r: Rect2, list: Array) -> bool:
	for o in list:
		if (o as Rect2).intersects(r):
			return true
	return false


func _on_score_changed(_value: int) -> void:
	_refresh_score(true)


# ================================================================ feel hooks
# Each hook is called at the right moment and does its VISUAL part now. The
# sound / haptic agent adds its part inside the same function.

## Hull at or under LOW_HULL_FRAC (on) or back above it / dead (off): the
## screen edges pulse red and the health gauge pulses. Reduce-motion: a
## steady red edge, no pulse.
func _feel_low_hull(on: bool) -> void:
	if _cmp_bars != null:
		_cmp_bars.low = on
	if _vignette != null:
		_vignette.set_low(on)
	if _hull_gauge != null:
		_hull_gauge.low = on
		_hull_gauge.queue_redraw()


func _feel_shield_hit() -> void:
	if _cmp_bars != null:
		_cmp_bars.flash_shield(0.6)
	if _hull_gauge != null:
		_hull_gauge.flash_shield(0.6)
	if _vignette != null:
		_vignette.flash(SbTheme.SECONDARY, 0.18)


func _feel_shield_break() -> void:
	if _cmp_bars != null:
		_cmp_bars.flash_shield(1.0)
	if _hull_gauge != null:
		_hull_gauge.flash_shield(1.0)
		SbKit.wiggle(_hull_gauge)
	if _vignette != null:
		_vignette.flash(SbTheme.SECONDARY, 0.35)


func _feel_boss_arrive() -> void:
	AudioManager.event(&"boss_arrive")
	if _vignette != null:
		_vignette.flash(SbTheme.DANGER, 0.35)


func _feel_boss_phase(b: Variant = null, ph: int = 1) -> void:
	boss_feel_log.append("phase%d" % ph)
	var music: bool = b != null and is_instance_valid(b) and _boss_is_headliner(b) and AudioManager.boss_music_state != &"main"
	if ph >= 2:
		# 27/11: ENRAGED: its own stab with the short roar, the boss track moves
		# to boss_b on the next bar line, a red flash (the sprite pulses red).
		AudioManager.event(&"boss_phase_enraged")
		AudioManager.event(&"boss_roar_short")
		if music:
			AudioManager.boss_music_enrage()
		if _vignette != null:
			_vignette.flash(SbTheme.DANGER, 0.40)
		return
	AudioManager.event(&"boss_phase")
	if music:
		# one beat of the boss track drops out under the sting, then comes back
		AudioManager.duck_music(-14.0, int(AudioManager.MUSIC_BAR_SEC * 250.0))
	if _vignette != null:
		_vignette.flash(SbTheme.WARNING, 0.30)


func _feel_sector_clear() -> void:
	AudioManager.event(&"sector_clear")
	if _vignette != null:
		_vignette.flash(SbTheme.GOOD, 0.22)


func _feel_game_over() -> void:
	AudioManager.event(&"game_over")
	if _vignette != null:
		_vignette.set_low(false)


func _feel_victory() -> void:
	AudioManager.event(&"victory")
	Juice.flash(Color(1.0, 0.9, 0.6), 0.5, 0.6)


## One step of the 3-2-1-GO count (n = 3, 2, 1, then 0 for GO).
func _feel_countdown_tick(n: int) -> void:
	AudioManager.event([&"countdown_go", &"countdown_1", &"countdown_2", &"countdown_3"][clampi(n, 0, 3)])
	if _countdown_num != null and is_instance_valid(_countdown_num):
		SbKit.bump(_countdown_num, 0.5 if n == 0 else 0.35)


func _on_hud_boss_spawned(_boss: Node) -> void:
	_feel_boss_warning_end()
	if _boss == null or not is_instance_valid(_boss):
		_feel_boss_arrive()
		return
	boss_feel_log.append("spawned")
	BossComm.on_boss_spawned(self, _boss)   # 28/11 boss comm window (display and sound only)
	# 27/11: the headline boss gets its own music (boss_intro from here, boss_a at
	# the roar); mini-bosses and escort bosses keep the main track and the sting.
	var already: bool = "shown_arrived" in _boss and bool(_boss.shown_arrived)
	var music: bool = _boss_is_headliner(_boss) and AudioManager.boss_music_begin(_boss, already)
	if music:
		if _vignette != null:
			_vignette.flash(SbTheme.DANGER, 0.35)
	else:
		_feel_boss_arrive()
	if _boss.has_signal(&"arrived") and not _boss.arrived.is_connected(_feel_boss_arrived):
		_boss.arrived.connect(_feel_boss_arrived)
		_boss.defeated.connect(_feel_boss_defeated)
	if not EventBus.player_died.is_connected(_feel_boss_abort):
		EventBus.player_died.connect(_feel_boss_abort)


# ================================================================ boss show (27/11)
# Warning before the boss, arrival roar, name card, defeat card, boss music cues.
# Display and sound only: reads the spawner's clock and the boss, writes nothing
# of the game. Shakes here use their own RandomNumberGenerator (never the global
# one, which drives drops) but the same caps as _shake.
const BOSS_WARN_SECS: float = 3.0
const BOSS_STEPS: int = 4
const BOSS_STEP_FIRST: float = 0.9
const BOSS_NAME_AT: float = 0.25
const BOSS_NAME_HOLD: float = 0.75
const BOSS_LOOT_AT: float = 0.9
const BOSS_CARD_AT: float = 1.6
const BOSS_CARD_SECS: float = 1.8
## What the boss show did, in order (tests read it).
var boss_feel_log: Array = []
var _boss_warned: bool = false
var _boss_warning: Control = null
var _boss_fx_rng := RandomNumberGenerator.new()


## Headline boss of this sector: the level's boss type and not a mini-boss (the
## finale's escort is another type). Works on a co-op phone too (level data only).
func _boss_is_headliner(b: Variant) -> bool:
	if b == null or not is_instance_valid(b) or not (b is Boss) or (b as Boss).mini:
		return false
	return bool(_level_data.get("has_boss", false)) and int((b as Boss).type) == int(_level_data.get("boss_type", -1))


## About BOSS_WARN_SECS before the spawner's boss time: the warning. Reads the
## spawner's clock only (co-op phones have no spawner: no warning there yet).
func _feel_boss_warning_poll() -> void:
	if _boss_warned or _coop or _spawner == null or not is_instance_valid(_spawner):
		return
	if not _spawner._boss_enabled or _spawner._boss_spawned or _death_active or _cutscene_active:
		return
	var left: float = _spawner._boss_spawn_time - _spawner.get_mission_time()
	if left > BOSS_WARN_SECS or left <= 0.25:
		return
	_boss_warned = true
	_feel_boss_warning(left)


## The band sits in the upper part of the screen, or lower when the ship is up
## there; it never covers the ship or the fire controls and never takes a tap.
func boss_warning_band_y(vp: Vector2, band_h: float) -> float:
	var y: float = vp.y * 0.27
	var p := _hud_player_node()
	if p != null and absf(p.global_position.y - (y + band_h * 0.5)) < band_h * 0.5 + 110.0:
		y = vp.y * 0.50
	return y


func _feel_boss_warning(secs: float = BOSS_WARN_SECS) -> void:
	boss_feel_log.append("warning")
	AudioManager.event(&"boss_warning")
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var root := Control.new()
	root.name = "BossWarning"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = vp
	var host: Node = _hud_root if _hud_root != null else self
	host.add_child(root)
	if _hud_root != null and _callout_root != null:
		_hud_root.move_child(root, _callout_root.get_index())
	_boss_warning = root
	# A dark shadow grows over the top of the screen: something big is coming.
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.85))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 8
	gt.height = 64
	var shadow := TextureRect.new()
	shadow.name = "BossShadow"
	shadow.texture = gt
	shadow.stretch_mode = TextureRect.STRETCH_SCALE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.position = Vector2.ZERO
	shadow.size = Vector2(vp.x, vp.y * 0.26)
	root.add_child(shadow)
	# Band: WARNING, BOSS AHEAD! and the name of the boss that is coming
	var who: String = _feel_boss_next_name()
	var band := ColorRect.new()
	band.name = "BossWarningBand"
	band.color = Color(0.22, 0.0, 0.02, 0.80)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(band)
	var lines: Array = []
	for i in 2:
		var line := ColorRect.new()
		line.color = SbTheme.DANGER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.add_child(line)
		lines.append(line)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", 0)
	var x0: float = float(ins.left) + SbTheme.SPACE_M
	var cw: float = vp.x - x0 - float(ins.right) - SbTheme.SPACE_M
	col.position = Vector2(x0, 14)
	col.custom_minimum_size.x = cw
	band.add_child(col)
	var warn := SbKit.label(tr("WARNING"), SbTheme.HEADING, SbTheme.PRIMARY, "center", "line")
	warn.name = "BossWarningTitle"
	warn.add_theme_font_override(&"font", SbTheme.strong_font())
	col.add_child(warn)
	var sub := SbKit.label(tr("BOSS AHEAD!"), SbTheme.TITLE, SbTheme.TEXT, "center", "line")
	sub.name = "BossWarningText"
	sub.add_theme_font_override(&"font", SbTheme.strong_font())
	col.add_child(sub)
	var rows: Array = [warn, sub]
	if who != "":
		var nm := SbKit.label(who, SbTheme.HEADING, Color(1.0, 0.55, 0.55), "center", "line")
		nm.name = "BossWarningName"
		nm.add_theme_font_override(&"font", SbTheme.strong_font())
		col.add_child(nm)
		rows.append(nm)
	for l in rows:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The band takes the height of its rows (kit labels measure their real height
	# only once they know their width), placed clear of the ship.
	var fit := func() -> void:
		if not is_instance_valid(col) or not is_instance_valid(band):
			return
		col.size = Vector2(cw, 0)
		var h: float = col.get_combined_minimum_size().y + 28.0
		band.size = Vector2(vp.x, h)
		band.position = Vector2(0, boss_warning_band_y(vp, h))
		(lines[0] as ColorRect).position = Vector2.ZERO
		(lines[0] as ColorRect).size = Vector2(vp.x, 5)
		(lines[1] as ColorRect).position = Vector2(0, h - 5.0)
		(lines[1] as ColorRect).size = Vector2(vp.x, 5)
	col.minimum_size_changed.connect(fit)
	fit.call()
	var tw := SbKit.tween(root)
	if tw != null:
		root.modulate.a = 0.0
		tw.tween_property(root, "modulate:a", 1.0, 0.15)
		shadow.size.y = 0.0
		var ts := SbKit.tween(shadow)
		ts.tween_property(shadow, "size:y", vp.y * 0.26, maxf(0.5, secs)).set_trans(Tween.TRANS_SINE)
		var tf := SbKit.tween(warn)
		tf.set_loops(int(ceil(secs / 0.46)))
		tf.tween_property(warn, "modulate:a", 0.55, 0.23)
		tf.tween_property(warn, "modulate:a", 1.0, 0.23)
	# Footsteps on the beat: a thump and a light shake each.
	for i in BOSS_STEPS:
		var at: float = BOSS_STEP_FIRST + float(i) * AudioManager.MUSIC_BAR_SEC * 0.25
		if at < secs - 0.1:
			get_tree().create_timer(at, false).timeout.connect(_feel_boss_step)
	get_tree().create_timer(maxf(0.1, secs - 0.05), false).timeout.connect(_feel_boss_warning_end)


## Name of the boss the spawner sends next (read only), "" when unknown.
func _feel_boss_next_name() -> String:
	if _spawner == null or not is_instance_valid(_spawner) or _spawner._boss_queue.is_empty():
		return ""
	var probe := Boss.new()
	probe.type = clampi(int(_spawner._boss_queue[0].get("type", 0)), 0, Boss.Type.size() - 1)
	probe._configure()
	var nm: String = str(_spawner._boss_queue[0].get("name", ""))
	if nm == "":
		nm = probe.boss_name
	probe.free()
	return tr(nm)


func _feel_boss_step() -> void:
	boss_feel_log.append("step")
	AudioManager.event(&"boss_step")
	_feel_boss_shake(4.0, 0.16)


func _feel_boss_warning_end() -> void:
	if _boss_warning == null or not is_instance_valid(_boss_warning):
		_boss_warning = null
		return
	var w: Control = _boss_warning
	_boss_warning = null
	var tw := SbKit.tween(w)
	if tw == null:
		w.queue_free()
		return
	tw.tween_property(w, "modulate:a", 0.0, 0.2)
	tw.tween_callback(w.queue_free)


## The slide is over (Boss.arrived): roar, shockwave, the arena shakes, then the
## name card. All inside the 1.5 s before the first volley.
func _feel_boss_arrived(b: Boss) -> void:
	boss_feel_log.append("arrived")
	AudioManager.event(&"boss_roar")
	AudioManager.haptic_medium()
	if is_instance_valid(b) and b.get_parent() != null:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		Juice.boss_ring(b.get_parent(), b.global_position, b.boss_size * 1.25, b.accent_color, 0.65, 12.0)
		Juice.boss_dust(b.get_parent(), Rect2(0, 90, vp.x, vp.y * 0.42), b.primary_color.lightened(0.35), _boss_fx_rng)
	_feel_boss_shake(12.0, 0.5)
	var nm: String = tr(String(b.boss_name)) if is_instance_valid(b) else ""
	get_tree().create_timer(BOSS_NAME_AT, false).timeout.connect(_feel_boss_name_card.bind(nm, b))


## The boss name slams in big under the boss, holds, then shrinks into the bar label.
func _feel_boss_name_card(text: String, b: Variant = null) -> void:
	if text == "" or not is_inside_tree():
		return
	boss_feel_log.append("name")
	AudioManager.event(&"boss_name")
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var cy: float = vp.y * 0.40
	if b != null and is_instance_valid(b):
		cy = b.global_position.y + b.boss_size * 0.5 + 150.0
	cy = clampf(cy, vp.y * 0.28, vp.y * 0.52)
	# _make_banner: kit label that shrinks to one line, then wraps; never clipped
	var card := _make_banner("BossNameCard", [[text, SbTheme.DISPLAY, SbTheme.PRIMARY, true]], cy / vp.y)
	if card.get_child_count() > 0:
		(card.get_child(0) as Control).add_theme_constant_override(&"outline_size", 14)
	card.pivot_offset = card.size * 0.5
	var tw := SbKit.tween(card)
	if tw == null:
		get_tree().create_timer(BOSS_NAME_HOLD + 0.3, false).timeout.connect(card.queue_free)
		return
	card.scale = Vector2(1.6, 1.6)
	card.modulate.a = 0.0
	tw.tween_property(card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(card, "modulate:a", 1.0, 0.08)
	tw.tween_callback(_feel_boss_shake.bind(6.0, 0.18))
	tw.tween_interval(BOSS_NAME_HOLD)
	tw.tween_callback(_feel_boss_card_shrink.bind(card, b))


## Second half of the name card: into the bar label, where the label is NOW
## (the boss drifts while the card holds).
func _feel_boss_card_shrink(card: Control, b: Variant) -> void:
	if not is_instance_valid(card):
		return
	var to: Vector2 = card.position + Vector2(0, -60)
	if b != null and is_instance_valid(b) and b._hp_label != null:
		var lab: Control = b._hp_label
		to = lab.global_position + lab.size * 0.5 - card.size * 0.5
	var small: float = float(SbTheme.SMALL) / float(SbTheme.DISPLAY)
	var tw := SbKit.tween(card)
	if tw == null:
		card.queue_free()
		return
	tw.tween_property(card, "position", to, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(card, "scale", Vector2(small, small), 0.28)
	tw.parallel().tween_property(card, "modulate:a", 0.0, 0.16).set_delay(0.12)
	tw.tween_callback(card.queue_free)


## Boss.defeated: the headline boss's music is cut at the kill so the big
## explosion rings alone, then the loot sparkle, the jingle and BOSS DEFEATED!.
func _feel_boss_defeated(b: Boss) -> void:
	boss_feel_log.append("defeated")
	_boss_card_text = b.victory_card_text() if is_instance_valid(b) and b.has_method("victory_card_text") else ""
	var head: bool = _boss_is_headliner(b) and AudioManager.boss_music_state != &"main"
	if head:
		AudioManager.boss_music_defeated()
		get_tree().create_timer(BOSS_LOOT_AT, false).timeout.connect(_feel_boss_loot)
		get_tree().create_timer(BOSS_CARD_AT, false).timeout.connect(_feel_boss_defeated_card)
	else:
		get_tree().create_timer(0.5, false).timeout.connect(_feel_boss_loot)


## The end card's text for the boss that just died ("" = BOSS DEFEATED!). Display only.
var _boss_card_text: String = ""


func _feel_boss_loot() -> void:
	AudioManager.event(&"boss_loot")


func _feel_boss_defeated_card() -> void:
	if not is_inside_tree() or _death_active:
		return
	boss_feel_log.append("defeated_card")
	var card_text: String = tr(_boss_card_text) if _boss_card_text != "" else tr("BOSS DEFEATED!")   # finale: THE GIANT IS FREE!
	var card := _make_banner("BossDefeatedCard", [[card_text, SbTheme.TITLE, SbTheme.PRIMARY, true]], 0.30)
	# dark backing so pickups and shots behind never mix with the letters
	var back := ColorRect.new()
	back.name = "BossDefeatedBack"
	back.color = Color(0.03, 0.05, 0.16, 0.72)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.get_parent().add_child(back)
	card.get_parent().move_child(back, card.get_index())
	var fit_back := func() -> void:
		if is_instance_valid(back) and is_instance_valid(card):
			var r: Rect2 = card.get_rect().grow_individual(SbTheme.SPACE_S, SbTheme.SPACE_S, SbTheme.SPACE_S, SbTheme.SPACE_S)
			back.position = r.position
			back.size = r.size
	fit_back.call()
	card.resized.connect(fit_back)
	card.item_rect_changed.connect(fit_back)
	card.tree_exiting.connect(back.queue_free)
	if card.get_child_count() > 0:
		SbKit.bump(card.get_child(0) as Control, 0.3)
	var tw := SbKit.tween(card)
	if tw == null:
		get_tree().create_timer(BOSS_CARD_SECS, false).timeout.connect(card.queue_free)
		return
	tw.tween_interval(BOSS_CARD_SECS - 0.3)
	tw.tween_property(card, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(back, "modulate:a", 0.0, 0.3)
	tw.tween_callback(card.queue_free)


## The player died while a boss was here: the boss music gives way at once
## (the sector reload or the game over card follow with the main track).
func _feel_boss_abort() -> void:
	_feel_boss_warning_end()
	if AudioManager.boss_music_state != &"main" and AudioManager.boss_music_state != &"defeated":
		boss_feel_log.append("abort")
		AudioManager.boss_music_abort()


## Shake for the boss show. A layer of its own on top of _shake: it never
## touches _shake's state or start count and draws from its own random numbers,
## because _shake's choices decide when the global generator (which drives drops
## and fire jitter) is used. Same reduce-motion share, effects scale and cap: the
## two layers together never pass SHAKE_CAP.
var _boss_shake_amp: float = 0.0
var _boss_shake_left: float = 0.0
var _boss_shake_dur: float = 0.0
var _boss_shake_clock: float = 0.0
var _boss_shake_phase: Vector2 = Vector2.ZERO


func _feel_boss_shake(intensity: float, duration: float) -> void:
	intensity *= Juice.effects_scale
	if SbPrefs.reduce_motion():
		intensity *= SHAKE_REDUCED
	intensity = minf(intensity, SHAKE_CAP)
	if intensity <= 0.0 or duration <= 0.0:
		return
	var cur: float = _boss_shake_amp * (_boss_shake_left / _boss_shake_dur) if _boss_shake_dur > 0.0 else 0.0
	if intensity >= cur:
		_boss_shake_amp = intensity
		_boss_shake_left = duration
		_boss_shake_dur = duration
		_boss_shake_phase = Vector2(_boss_fx_rng.randf() * TAU, _boss_fx_rng.randf() * TAU)


## Camera offset of the boss layer this frame (called from _update_shake).
func _feel_boss_shake_tick(delta: float) -> Vector2:
	if _boss_shake_left <= 0.0:
		return Vector2.ZERO
	_boss_shake_left = maxf(0.0, _boss_shake_left - delta)
	var k: float = _boss_shake_left / _boss_shake_dur if _boss_shake_dur > 0.0 else 0.0
	var main_amp: float = _shake_intensity * (_shake_time_left / _shake_duration) if _shake_time_left > 0.0 and _shake_duration > 0.0 else 0.0
	var amp: float = minf(_boss_shake_amp * k, maxf(0.0, SHAKE_CAP - main_amp))
	_boss_shake_clock += delta / maxf(Engine.time_scale, 0.0001)
	var t: float = _boss_shake_clock
	return Vector2((sin(t * 57.0 + _boss_shake_phase.x) * 0.6 + sin(t * 31.0 + _boss_shake_phase.y) * 0.4) * amp,
		(sin(t * 49.0 + _boss_shake_phase.y) * 0.6 + sin(t * 27.0 + _boss_shake_phase.x) * 0.4) * amp)


## Android back / Escape with no popup open: the same guarded toggle the P key
## and the pause button use (pause opens only when it may).
func _on_back_pressed() -> void:
	if _death_active or _warp_active or _entry_active or _cutscene_active or _resume_countdown_active or _game_over_layer != null:
		return
	# Deferred: the OS back press arrives as a notification that is still
	# propagating through the tree, where add_child() fails (same as focus-out).
	_toggle_pause.call_deferred()


# ================================================================ one-time guides
# Q-000: a new player who only drags never fires. Guides (SbCoach) in the first
# seconds of the first run: DRAG TO MOVE on the ship, then HOLD HERE TO FIRE on
# the wheel until the first shot. Later, when first useful: torpedo, weapon
# switch, the shop beacon. The kit shows at most two new guides per session;
# the fire guide is exempt (it must show in the first run whatever happened).

signal _guide_ship_moved
signal _guide_first_shot
signal _guide_weapon_switched

const GUIDE_MOVE := "hud_move"
const GUIDE_FIRE := "hud_fire"
const GUIDE_TORPEDO := "hud_torpedo"
const GUIDE_SWITCH := "hud_switch"
const GUIDE_SHOP := "hud_shop"
## SbPrefs key: the player has fired at least once (the fire guide's real "done").
const PREF_FIRED := "hud_fired_once"
var _guide_play_secs: float = 0.0
var _guide_ship_start: Vector2 = Vector2.INF
var _guide_weapon: int = -1
var _guide_fire_shown: bool = false
## PREF_FIRED as last read or written here (-1 = not read yet). The pref is
## written once, on the first shot, never per frame.
var _guide_fired: int = -1
## Offering a guide (tree reads, tr(), the kit's checks) runs a few times a
## second, not every frame; the facts the guides wait for are still read
## every frame.
const GUIDE_CHECK_SECS: float = 0.25
var _guide_check_in: float = 0.0


func _guides_quiet() -> bool:
	return _death_active or _warp_active or _entry_active or _cutscene_active \
		or _resume_countdown_active or _level_transitioning or _game_over_layer != null \
		or _pause_layer != null or _coop or get_tree().paused


func _update_guides(delta: float) -> void:
	var p := _hud_player_node()
	if p == null:
		return
	# Facts the guides wait for (display only: read, never written).
	if _guide_fired < 0:
		_guide_fired = 1 if bool(SbPrefs.get_value(PREF_FIRED, false)) else 0
	var firing: bool = bool(p.get("_is_firing")) and not bool(p.get("firing_locked"))
	if firing:
		if _guide_fired != 1:
			_guide_fired = 1
			SbPrefs.set_value(PREF_FIRED, true)		# the one write, on the first shot
			_guide_first_shot_at = _guide_play_secs
		if SbCoach.is_up():
			_guide_first_shot.emit()
	if _guide_ship_start == Vector2.INF:
		_guide_ship_start = p.position
	elif SbCoach.is_up() and p.position.distance_squared_to(_guide_ship_start) > 3600.0:
		_guide_ship_moved.emit()
	var wt: int = int(p.get("weapon_type")) if "weapon_type" in p else 0
	if _guide_weapon >= 0 and wt != _guide_weapon:
		_guide_weapon_switched.emit()
	_guide_weapon = wt
	_guard_guides(delta)
	if _guides_quiet() or _guide_root == null:
		return
	_guide_play_secs += delta
	if _guide_fired == 0 and _guide_combat and not SbCoach.is_up():
		_fire_quiet_secs += delta		# no shot yet, enemies on screen, nothing on screen to teach it
	_guide_check_in -= delta
	if _guide_check_in > 0.0:
		return
	_guide_check_in = GUIDE_CHECK_SECS
	_guide_combat = _enemies_on_screen()
	if SbCoach.is_up() or not SbPrefs.tips_on() or _guides_held():
		return
	var names_up: bool = _touch_layer() != null and _touch_layer().wheel_names_up()
	var fired: bool = bool(SbPrefs.get_value(PREF_FIRED, false))
	_guide_fired = 1 if fired else 0
	var mc := _touch_layer()
	var touch: bool = mc != null and mc.visible
	# 0. (Display round 2 showed the wheel's names once here. Final round 28/11: the names are on the wheel's
	# slices all the time, so the one-time name boxes would only repeat them on top of the wheel.)
	# 1. DRAG TO MOVE, on the ship, a second into the first run.
	if _guide_play_secs > 1.0 and not SbPrefs.is_seen(GUIDE_MOVE) and not names_up:
		var ship_top: Vector2 = p.get_global_transform_with_canvas().origin - Vector2(0, 0.5 * float(p.get("ship_size")) if "ship_size" in p else 30.0)
		if _offer(GUIDE_MOVE, tr("DRAG TO MOVE"), ship_top, {"action": _guide_ship_moved, "side": "above", "timeout": GUIDE_SHORT_SECS}) != "budget":
			return
	# 2. HOLD HERE TO FIRE, on the wheel, until the first shot. Display round 2: in a fight it is capped
	# (GUIDE_COMBAT_CAP_SECS); then, in sector 1, it comes back after FIRE_RETURN_SECS without a shot while
	# enemies are on screen, at most FIRE_RETURNS_MAX times. Never again once the player has fired.
	if touch and not fired and _guide_play_secs > 1.5:
		if not bool(SbPrefs.get_value(PREF_FIRE_CAPPED, false)):
			_offer_fire_guide(mc)
		elif GameState.current_level == 1 and _fire_quiet_secs >= FIRE_RETURN_SECS and fire_guide_returns() < FIRE_RETURNS_MAX:
			if _offer_fire_guide(mc):
				SbPrefs.set_value(PREF_FIRE_RETURNS, fire_guide_returns() + 1)
				_fire_quiet_secs = 0.0
		return
	if not touch:
		return
	# Clarity pass 27/11: the later guides wait until moving and firing are learned (the weapon-switch tip
	# could show in the first second, before DRAG TO MOVE; Hebrew panel, he-15).
	if not fired or not SbPrefs.is_seen(GUIDE_MOVE):
		return
	# 3. Torpedo: the first time one is loaded and the screen is busy or a boss is here.
	if not SbPrefs.is_seen(GUIDE_TORPEDO) and int(p.get("torpedo_count")) > 0 and _guide_play_secs > 8.0:
		if get_tree().get_node_count_in_group(&"bosses") > 0 or get_tree().get_node_count_in_group(&"enemies") >= 6:
			_offer(GUIDE_TORPEDO, tr("TAP TO FIRE A TORPEDO"), mc._torpedo_btn, {"timeout": GUIDE_SHORT_SECS})
			return
	# 4. Weapon switch: the first time another gun has been powered up.
	if not SbPrefs.is_seen(GUIDE_SWITCH) and "weapon_levels" in p:
		var levels: Dictionary = p.weapon_levels
		for i in 3:
			if i != wt and int(levels.get(i, 1)) > 1:
				_offer(GUIDE_SWITCH, tr("SLIDE TO SWITCH GUNS"), mc._pad, {"action": _guide_weapon_switched, "timeout": GUIDE_SHORT_SECS})
				return
	# 5. The shop: clarity pass 27/11, no guide bubble any more. The station's own beacon (Starbase.gd, a green
	# sign with an arrow) already says it; the second bubble sat half over it (kid panels, frames 71 / 125).


# ---------------------------------------------------------------- display round 2 (28/11): guide rules
# Kids saw "TAP TO FIRE A TORPEDO" over several frames of a fight and two boxes at once at the starbase
# (panel A rank 5 and 8). Rules, everywhere in a run: one guide (or the wheel names) on screen at a time;
# none while the boss warning, the boss name card or the starbase sign is up (an open guide gives way);
# in a fight (enemies on screen) a guide stays at most GUIDE_COMBAT_CAP_SECS. Display only.

const GUIDE_COMBAT_CAP_SECS: float = 5.0
const FIRE_RETURN_SECS: float = 5.0
const FIRE_RETURNS_MAX: int = 3
const WHEEL_NAMES_AFTER: float = 1.0
## SbPrefs keys: the fire guide was cut by the fight cap at least once (from then on it only comes back by
## the return rule); how many times it came back; the wheel names were shown.
const PREF_FIRE_CAPPED := "hud_fire_capped"
const PREF_FIRE_RETURNS := "hud_fire_returns"
const PREF_WHEEL_NAMES := "hud_wheel_names"
var _guide_combat: bool = false
var _guide_combat_secs: float = 0.0
var _guide_combat_id: int = 0
var _fire_quiet_secs: float = 0.0
var _guide_first_shot_at: float = -1.0
var _guide_cap_closing: bool = false


static func fire_guide_returns() -> int:
	return int(SbPrefs.get_value(PREF_FIRE_RETURNS, 0))


## Something big has the screen: no guide may show, and an open one gives way.
func _guides_held() -> bool:
	if _boss_warning != null and is_instance_valid(_boss_warning):
		return true
	if _hud_root != null and _hud_root.get_node_or_null(^"BossNameCard") != null:
		return true
	return get_tree().get_node_count_in_group(&"starbases") > 0


## Enemies (bosses included) whose centre is on screen.
func _enemies_on_screen() -> bool:
	var vr := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(e) and e is Node2D and vr.has_point((e as Node2D).get_global_transform_with_canvas().origin):
			return true
	return false


## Runs every frame: the fight cap and the "something big is up" rule for the guide on screen.
func _guard_guides(delta: float) -> void:
	var c := SbCoach.current()
	var mc := _touch_layer()
	if mc != null and mc._pad != null and is_instance_valid(mc._pad):
		(mc._pad as MobileFireWheel).teach = c != null and c.guide_id == GUIDE_FIRE
	if c == null:
		_guide_combat_secs = 0.0
		return
	if c.get_instance_id() != _guide_combat_id:
		_guide_combat_id = c.get_instance_id()
		_guide_combat_secs = 0.0
	if _guides_held():
		_guide_cap_closing = true
		c.close("interrupted")
		_guide_cap_closing = false
		return
	if _guide_combat and not get_tree().paused:
		_guide_combat_secs += delta
		if _guide_combat_secs >= GUIDE_COMBAT_CAP_SECS:
			if c.guide_id == GUIDE_FIRE:
				SbPrefs.set_value(PREF_FIRE_CAPPED, true)
				_fire_quiet_secs = 0.0
			c.close("timeout")


func _offer(id: String, text: String, at: Variant, opts: Dictionary) -> String:
	var got := SbCoach.try_offer(_guide_root, id, text, at, opts)
	if got == "shown":
		_ensure_guide_placer()
		# one teaching thing at a time: a guide that is due (a torpedo in a fight) wins over the wheel names
		var mc := _touch_layer()
		if mc != null:
			mc.hide_wheel_names()
	return got


## Guides that wait for a tap or a timeout go after this many seconds (the kit's default is 8).
const GUIDE_SHORT_SECS: float = 4.5


func _ensure_guide_placer() -> void:
	if _guide_placer == null or not is_instance_valid(_guide_placer):
		_guide_placer = GuidePlacer.new()
		_guide_placer.name = "GuidePlacer"
		_guide_placer.main = self
		add_child(_guide_placer)


var _guide_placer: GuidePlacer = null


## Rects a guide bubble must never cover, in canvas coordinates: the ship and the space around it where
## enemy shots come in, the fire wheel, the torpedo button, the stick and the pause button.
func guide_keep_out(with_tags: bool = false) -> Array[Rect2]:
	var out: Array[Rect2] = []
	# Final round 28/11 (tablet 121: the torpedo guide sat on "+1 TORPEDO" and REPAIR): when a guide picks its
	# place, the pickup words on screen are kept clear too. (Afterwards a tag that drifts under it waits.)
	if with_tags and is_inside_tree():
		for pk in get_tree().get_nodes_in_group(&"pickups"):
			if is_instance_valid(pk) and pk.has_method(&"flight_tag_box"):
				var fr: Rect2 = pk.flight_tag_box()
				if fr.size.x > 0.0:
					out.append(fr.grow(SbTheme.SPACE_XS))
		for r in text_layer_rects(true).tags:
			out.append((r as Rect2).grow(SbTheme.SPACE_XS))
	var p := _hud_player_node()
	if p != null:
		out.append(guide_ship_rect(p))
	var mc := _touch_layer()
	if mc != null and mc.visible:
		for c in [mc._pad, mc._torpedo_hit, mc._torpedo_btn, mc._joystick, mc._pause_btn]:
			if c != null and is_instance_valid(c) and (c as Control).visible:
				out.append((c as Control).get_global_rect())
	return out


## Final round 28/11 (frame 126, de 16: "TAP BUY TO UPGRADE YOUR SHIP" covered the card's words): for a guide
## shown by another screen (the shop), every visible word and button of that screen except the guide's own
## target, in canvas coordinates, clipped to scroll lists.
func guide_text_keep_out(c: SbCoach) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if c == null or not is_instance_valid(c) or c.get_parent() == null or not is_inside_tree() or not c.is_inside_tree():
		return out
	var view := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	_collect_text_rects(c.get_parent(), c, c.target, view, out)
	return out


func _collect_text_rects(n: Node, coach: Node, target: Node, clip: Rect2, out: Array[Rect2]) -> void:
	for ch in n.get_children():
		if ch == coach or ch == target:
			continue
		if ch is CanvasItem and not (ch as CanvasItem).visible:
			continue
		var cl := clip
		if ch is Control:
			var ctl := ch as Control
			var r := ctl.get_global_rect()
			if ch is ScrollContainer:
				cl = clip.intersection(r)
			var words: bool = (ch is Label and (ch as Label).text.strip_edges() != "") or (ch is Button and (ch as Button).text != "")
			if words and ctl.modulate.a > 0.05:
				var vis := cl.intersection(r)
				if vis.size.x > 1.0 and vis.size.y > 1.0:
					out.append(vis)
		_collect_text_rects(ch, coach, target, cl, out)


## The ship's rect plus a margin for shots near it (tests read the same rect).
const GUIDE_SHIP_MARGIN: float = 70.0
## The arrow may pass through the shot margin around the ship, never over the ship itself.
const GUIDE_ARROW_SHIP_SLACK: float = 60.0

func guide_ship_rect(p: Node2D) -> Rect2:
	var half: float = 0.5 * float(p.get("ship_size")) if "ship_size" in p else 48.0
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	return Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0).grow(GUIDE_SHIP_MARGIN)


## Clarity pass 27/11 (kit request: a "keep out" option for SbCoach): runs after the guide has placed itself
## each frame (higher process priority) and, when its bubble would cover the ship, the shots around it or a
## fire control, slides it to the nearest clear spot on the same side of the target. The arrow then runs from
## the bubble to the same tip. Display only; the guide's rules (when, how long, what closes it) are the kit's.
class GuidePlacer extends Node:
	var main: Node = null
	var _last: Vector2 = Vector2.INF
	var _last_id: int = 0

	func _init() -> void:
		process_priority = 1000
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		var c := SbCoach.current()
		if c == null or main == null or not is_instance_valid(main) or not main.is_inside_tree() or not is_inside_tree() \
				or not c.is_inside_tree() or c._bubble == null or not is_instance_valid(c._bubble):
			return
		if c.get_parent() != main._guide_root:
			_place_foreign(c)
			return
		# the first moments of a guide (its bubble measures its text a frame or two late): keep off the tags too
		var fresh: bool = c.get_instance_id() != _last_id or _last == Vector2.INF or c._age < 0.35
		var keep: Array[Rect2] = main.guide_keep_out(fresh)
		var p: Node2D = main._hud_player_node()
		_ship = main.guide_ship_rect(p) if p != null else Rect2()
		var bs: Vector2 = c._bubble.size
		var view: Vector2 = c.get_viewport_rect().size
		var ins: Dictionary = SbKit.safe_insets(c.get_viewport())
		var top_lim: float = maxf(float(ins.top) + SbTheme.SPACE_M, ScorePopup.hud_bottom + SbTheme.SPACE_S)
		var bot_lim: float = view.y - float(ins.bottom) - SbTheme.SPACE_M
		var lo: float = float(ins.left) + SbTheme.SPACE_M
		var hi: float = maxf(lo, view.x - float(ins.right) - SbTheme.SPACE_M - bs.x)
		var tip: Vector2 = c._tip
		_tip = tip
		var above: bool = c._dir == Vector2.DOWN
		var kit_pos: Vector2 = c._bubble.position
		if c.get_instance_id() != _last_id:
			_last_id = c.get_instance_id()
			_last = Vector2.INF
		var pick: Vector2 = Vector2.INF
		if _last != Vector2.INF and _clear(Rect2(_last, bs), keep, top_lim, bot_lim):
			pick = _last
		elif _clear(Rect2(kit_pos, bs), keep, top_lim, bot_lim):
			pick = kit_pos
		else:
			pick = _search(kit_pos, bs, keep, top_lim, bot_lim, lo, hi, tip, above, true)
			if pick == Vector2.INF:
				pick = _search(kit_pos, bs, keep, top_lim, bot_lim, lo, hi, tip, above, false)
		if pick == Vector2.INF:
			return		# nowhere clear: the kit's own place stays
		_last = pick
		c._bubble.position = pick
		var b := Rect2(pick, bs)
		var tx: float = clampf(tip.x, b.position.x + 34.0, b.end.x - 34.0)
		c._tail = Vector2(tx, b.end.y if tip.y >= b.end.y else b.position.y)
		var d: Vector2 = tip - c._tail
		if d.length() > 1.0:
			c._dir = d.normalized()

	## Nearest clear spot on the target's side, stepping away from it; `arrow`: the arrow must miss the ship too.
	func _search(kit_pos: Vector2, bs: Vector2, keep: Array[Rect2], top_lim: float, bot_lim: float, lo: float, hi: float,
			tip: Vector2, above: bool, arrow: bool) -> Vector2:
		_check_arrow = arrow
		var pick := Vector2.INF
		if true:
			var xs: Array[float] = [kit_pos.x, lo, hi, clampf(tip.x - bs.x * 0.5, lo, hi), clampf(_ship.position.x - bs.x - SbTheme.SPACE_S, lo, hi), clampf(_ship.end.x + SbTheme.SPACE_S, lo, hi)]
			var step: float = 24.0
			for k in 60:
				var dy: float = step * float(k)
				var y: float = kit_pos.y - dy if above else kit_pos.y + dy
				for x in xs:
					var cand := Vector2(x, y)
					if _clear(Rect2(cand, bs), keep, top_lim, bot_lim):
						pick = cand
						break
				if pick != Vector2.INF:
					break
		_check_arrow = true
		return pick

	var _check_arrow: bool = true
	var _ship: Rect2 = Rect2()
	var _tip: Vector2 = Vector2.ZERO
	var _foreign_id: int = 0
	var _foreign_pick: Vector2 = Vector2.INF
	var _foreign_below: bool = false

	## Final round 28/11: a guide from another screen (the shop) is moved off that screen's words. It tries
	## above its target, then below (the arrow then points up at the target's bottom edge), and takes the
	## nearest spot where neither the bubble nor its arrow crosses a word. Nowhere clear: the kit's place stays.
	func _place_foreign(c: SbCoach) -> void:
		if c.target == null or not is_instance_valid(c.target) or not c.target.is_inside_tree():
			return
		var t: Rect2 = c.target.get_global_rect()
		var bs: Vector2 = c._bubble.size
		var view: Vector2 = c.get_viewport_rect().size
		var ins: Dictionary = SbKit.safe_insets(c.get_viewport())
		var top_lim: float = float(ins.top) + SbTheme.SPACE_M
		var bot_lim: float = view.y - float(ins.bottom) - SbTheme.SPACE_M
		var lo: float = float(ins.left) + SbTheme.SPACE_M
		var hi: float = maxf(lo, view.x - float(ins.right) - SbTheme.SPACE_M - bs.x)
		var keep: Array[Rect2] = main.guide_text_keep_out(c)
		if c.get_instance_id() != _foreign_id:
			_foreign_id = c.get_instance_id()
			_foreign_pick = Vector2.INF
		if _foreign_pick == Vector2.INF or not _foreign_ok(Rect2(_foreign_pick, bs), _foreign_below, t, keep, top_lim, bot_lim):
			_foreign_pick = Vector2.INF
			var kit_pos: Vector2 = c._bubble.position
			if _foreign_ok(Rect2(kit_pos, bs), kit_pos.y + bs.y <= t.position.y, t, keep, top_lim, bot_lim):
				_foreign_pick = kit_pos
				_foreign_below = kit_pos.y + bs.y > t.position.y
			else:
				var cx: float = clampf(t.get_center().x - bs.x * 0.5, lo, hi)
				var xs: Array[float] = [cx, lo, hi]
				for k in 80:
					for below in [true, false]:
						var y: float = (t.end.y + SbCoach.GAP * 0.5 + 12.0 * k) if below else (t.position.y - SbCoach.GAP * 0.5 - bs.y - 12.0 * k)
						for x in xs:
							if _foreign_pick == Vector2.INF and _foreign_ok(Rect2(Vector2(x, y), bs), below, t, keep, top_lim, bot_lim):
								_foreign_pick = Vector2(x, y)
								_foreign_below = below
					if _foreign_pick != Vector2.INF:
						break
		if _foreign_pick == Vector2.INF:
			return
		c._bubble.position = _foreign_pick
		var b := Rect2(_foreign_pick, bs)
		var tx: float = clampf(t.get_center().x, b.position.x + 34.0, b.end.x - 34.0)
		if _foreign_below:
			c._tip = Vector2(tx, t.end.y + 6.0)
			c._tail = Vector2(tx, b.position.y)
			c._dir = Vector2.UP
		else:
			c._tip = Vector2(tx, t.position.y - 6.0)
			c._tail = Vector2(tx, b.end.y)
			c._dir = Vector2.DOWN

	func _foreign_ok(r: Rect2, below: bool, t: Rect2, keep: Array[Rect2], top_lim: float, bot_lim: float) -> bool:
		if r.position.y < top_lim - 0.5 or r.end.y > bot_lim + 0.5:
			return false
		var g := r.grow(4.0)
		if g.intersects(t):
			return false
		for k in keep:
			if g.intersects(k):
				return false
		var tx: float = clampf(t.get_center().x, r.position.x + 34.0, r.end.x - 34.0)
		var y0: float = t.end.y if below else r.end.y
		var y1: float = r.position.y if below else t.position.y
		if y1 < y0:
			return false		# the bubble is on the wrong side of the target
		var arrow := Rect2(Vector2(tx - 12.0, y0), Vector2(24.0, y1 - y0))
		for k in keep:
			if arrow.intersects(k):
				return false
		return true

	func _clear(r: Rect2, keep: Array[Rect2], top_lim: float, bot_lim: float) -> bool:
		if r.position.y < top_lim - 0.5 or r.end.y > bot_lim + 0.5:
			return false
		var g := r.grow(4.0)
		for k in keep:
			if g.intersects(k):
				return false
		# the arrow from this bubble to the tip must not cross the ship either (unless it points at the ship)
		if _check_arrow and _ship.size.x > 0.0 and not _ship.has_point(_tip):
			var tail := Vector2(clampf(_tip.x, r.position.x + 34.0, r.end.x - 34.0), r.end.y if _tip.y >= r.end.y else r.position.y)
			for i in 13:
				if _ship.grow(-GUIDE_ARROW_SHIP_SLACK).has_point(tail.lerp(_tip, float(i) / 12.0)):
					return false
		return true


## The fire guide stays up until the first shot: no timeout, a stray tap does
## not close it. If something closes it first (pause, death, a cutscene), it
## is not remembered and comes back. It never counts against the kit's limit
## of two new guides per session.
func _offer_fire_guide(mc: MobileControls) -> bool:
	if mc._pad == null or not is_instance_valid(mc._pad):
		return false
	_unsee(GUIDE_FIRE)
	var got := _offer(GUIDE_FIRE, tr("HOLD HERE TO FIRE"), mc._pad, {"action": _guide_first_shot, "timeout": 100000.0, "side": "above", "budget": false})
	if got != "shown":
		return false
	_guide_fire_shown = true
	fire_guide_shows += 1
	var c := SbCoach.current()
	if c != null:
		c.set_process_input(false)
		c.closed.connect(_on_fire_guide_closed)
	return true


## How many times this scene showed the fire guide (tests).
var fire_guide_shows: int = 0


func _on_fire_guide_closed(_id: String, how: String) -> void:
	if how != "action":
		_unsee(GUIDE_FIRE)


func _unsee(id: String) -> void:
	if not SbPrefs.is_seen(id):
		return
	var keep := PackedStringArray()
	for s in SbPrefs.seen():
		if s != id:
			keep.append(s)
	SbPrefs.set_value(SbPrefs.SEEN_KEY, keep)


func _spawn_title() -> void:
	pass   # 27/11: the in-game logo is gone (see _spawn_hud)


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
	_mobile_controls = mc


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
	# Big centred sector title that fades out after a few seconds, with what is
	# ahead when the level data says so (display only, Q-088).
	var rows: Array = [[tr(String(_level_data.get("name", "Sector"))), SbTheme.TITLE, SbTheme.TEXT, true]]
	if bool(_level_data.get("has_boss", false)):
		rows.append([tr("BOSS AHEAD!"), SbTheme.TITLE, SbTheme.DANGER, true])
	elif _level_data.has("mini_boss"):
		rows.append([tr("MINI-BOSS AHEAD!"), SbTheme.HEADING, SbTheme.WARNING, true])
	_level_banner = _make_banner("LevelBanner", rows, 0.37)
	_banner_time_left = 3.0


## A centred banner on the HUD layer: kit labels that shrink to fit, then wrap
## (never clipped, never off screen, never shaking). rows: [text, size, colour,
## is_title]. Replaces the old world-space labels and _fit_banner.
func _make_banner(node_name: String, rows: Array, y_frac: float) -> VBoxContainer:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ins: Dictionary = SbKit.safe_insets(get_viewport())
	var box := VBoxContainer.new()
	box.name = node_name
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	var x0: float = float(ins.left) + SbTheme.SPACE_M
	var w: float = vp.x - x0 - float(ins.right) - SbTheme.SPACE_M
	for r in rows:
		var l: Label
		if r.size() > 3 and bool(r[3]):
			# Heavy rounded face: the thin display face was hard to read over the
			# play field (reviewer, 27/11).
			l = SbKit.label(str(r[0]), int(r[1]), r[2], "center", "line")
			l.add_theme_font_override(&"font", SbTheme.strong_font())
		else:
			l = SbKit.label(str(r[0]), int(r[1]), r[2], "center", "line")
		box.add_child(l)
	var host: Control = _hud_root if _hud_root != null else null
	if host == null:
		add_child(box)
	else:
		host.add_child(box)
		if _callout_root != null:
			host.move_child(box, _callout_root.get_index())
	box.custom_minimum_size.x = w
	# Wrapped kit labels measure tall before they get their width, and a
	# container never shrinks by itself: re-fit to the real height (and keep
	# the banner centred on its line) whenever the content settles.
	var cy: float = vp.y * y_frac
	var fit := func() -> void:
		if is_instance_valid(box):
			box.size = Vector2(w, 0)
			box.position = Vector2(x0, cy - box.size.y * 0.5)
	box.minimum_size_changed.connect(fit)
	box.resized.connect(func() -> void:
		if is_instance_valid(box) and box.size.y > box.get_combined_minimum_size().y + 1.0:
			fit.call_deferred())
	fit.call()
	return box


## One big banner at a time (Q-059): the sector title gives way to the warp or
## death text.
const BANNER_YIELD_SECS: float = 0.35

func _drop_level_banner() -> void:
	if _level_banner != null and is_instance_valid(_level_banner):
		_level_banner.queue_free()
	_level_banner = null
	_banner_time_left = 0.0


func _update_level_banner(delta: float) -> void:
	if _level_banner == null or _banner_time_left <= 0.0:
		return
	# Clarity pass 27/11: a starbase on screen has its own sign; the sector title fades at once instead of
	# running across it (kid panels, frames 71 / 125). Display only.
	if _banner_time_left > BANNER_YIELD_SECS and get_tree().get_node_count_in_group(&"starbases") > 0:
		_banner_time_left = BANNER_YIELD_SECS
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
				if is_inside_tree():		# the scene may have gone meanwhile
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
	AudioManager.event(&"warp")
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
	# Big "WARP" headline plus the sector's tally (27/11, Q-086): the coins
	# picked up in this sector count up while the ship warps out. Display only:
	# the warp timing is unchanged.
	var box := _make_banner("WarpBanner", [
		[tr("WARPING TO SECTOR %d") % min(GameState.current_level + 1, GameState.MAX_LEVEL), SbTheme.TITLE, SbTheme.TEXT, true],
	], 0.40)
	_warp_label = box.get_child(0) as Label
	_drop_level_banner()
	var tally := HBoxContainer.new()
	tally.name = "SectorTally"
	tally.alignment = BoxContainer.ALIGNMENT_CENTER
	tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tally.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var tl := SbKit.label(tr("COINS THIS SECTOR"), SbTheme.BODY, SbTheme.TEXT, "end", "line")
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tally.add_child(tl)
	var coins := SbKit.counter(0, "money", SbTheme.HEADING)
	coins.name = "TallyCoins"
	coins.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coins.alignment = BoxContainer.ALIGNMENT_BEGIN
	tally.add_child(coins)
	box.add_child(tally)
	coins.set_value(maxi(0, GameState.mission_money))
	_warp_tally = coins
	_feel_sector_clear()
	# Black fade curtain — alpha starts at 0 and ramps to 1 during the last
	# stretch of the warp so the reload_current_scene() hitch happens under
	# a solid black screen instead of a visibly frozen starfield.
	_warp_curtain = _make_curtain(0.0)


## Full-screen black curtain on its own layer (above the HUD, below the touch
## controls, outside the camera shake). Never takes taps.
func _make_curtain(alpha: float) -> ColorRect:
	var c := ColorRect.new()
	c.name = "WarpCurtain"
	c.color = Color(0, 0, 0, alpha)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _curtain_layer != null:
		_curtain_layer.add_child(c)
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		c.size = _viewport_size
		c.z_index = 4096
		add_child(c)
	return c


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
	_shake(3.0 + 6.0 * eased, 0.15, false, true)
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
	# Coins the magnet sweep scoops up still land on the tally.
	if _warp_tally != null and is_instance_valid(_warp_tally) and _warp_tally.value != GameState.mission_money:
		_warp_tally.set_value(maxi(0, GameState.mission_money))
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
	_warp_curtain = _make_curtain(1.0)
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
	# Heavy time-extended shake: wobbles for the whole sequence (it replaces
	# whatever was shaking, as before).
	_shake_time_left = 0.0
	_shake(18.0, DEATH_DURATION, true)
	_show_death_text()


## SHIP DESTROYED plus what happens next (27/11, Q-003 / Q-017 / Q-047): lives
## left in big white words, the same sector again, upgrades kept, a weaker
## boss when that is true. On the HUD layer, so it does not shake. The wait
## itself is NOT skippable: the dwell drives the respawn reload, the slow
## motion and the survival score, so a skip would not be display only.
func _show_death_text() -> void:
	_drop_level_banner()
	var head := _make_banner("DeathBanner", [[tr("SHIP DESTROYED"), SbTheme.DISPLAY, SbTheme.DANGER, true]], 0.32)
	_death_label = head.get_child(0) as Label
	_death_label.modulate = Color(1, 1, 1, 0)
	var rows: Array = []
	if not _game_over:
		rows.append([(tr("%d LIFE LEFT") if GameState.lives == 1 else tr("%d LIVES LEFT")) % GameState.lives, SbTheme.HEADING, SbTheme.TEXT, false])
		rows.append([tr("YOU TRY THIS SECTOR AGAIN"), SbTheme.BODY, SbTheme.PRIMARY, false])
		rows.append([tr("YOU KEEP YOUR UPGRADES"), SbTheme.BODY, SbTheme.GOOD, false])
		if bool(_level_data.get("has_boss", false)) and not _coop and Boss.mercy_cut() > 0.0:
			rows.append([tr("THE BOSS WILL BE WEAKER"), SbTheme.SMALL, SbTheme.MUTED, false])
	else:
		rows.append([tr("GAME OVER"), SbTheme.HEADING, SbTheme.TEXT, false])
	_death_subtitle = _make_banner("DeathInfo", rows, 0.47)
	_death_subtitle.modulate = Color(1, 1, 1, 0)
	SbCoach.dismiss_all()
	AudioManager.event(&"death")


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
		_death_label.modulate = Color(1, 1, 1, clamp(t * 4.0, 0.0, 1.0))
	if _death_subtitle != null:
		# 27/11: readable within the first half second (display only; the
		# dwell itself is unchanged).
		_death_subtitle.modulate = Color(1, 1, 1, clamp((t - 0.08) * 5.0, 0.0, 1.0))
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
	layer.name = "CountdownLayer"
	layer.layer = 105
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	# A light dim, not a popup: the player must still see the ship to put a
	# thumb on it. The veil colour is the kit's.
	var dim := ColorRect.new()
	dim.color = Color(SbTheme.BG, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_M)
	layer.add_child(col)
	col.position = Vector2(SbTheme.SPACE_M, _viewport_size.y * 0.26)
	col.size = Vector2(_viewport_size.x - 2.0 * SbTheme.SPACE_M, _viewport_size.y * 0.3)
	var ready_lbl := SbKit.label(tr("GET READY"), SbTheme.TITLE, SbTheme.TEXT, "center", "line")
	ready_lbl.add_theme_font_override(&"font", SbTheme.strong_font())
	col.add_child(ready_lbl)
	# The count is the one thing on screen: twice the display size (digits only,
	# so no fit is needed).
	var num := Label.new()
	num.name = "CountdownNumber"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_font_override(&"font", SbTheme.strong_font())
	num.add_theme_font_size_override(&"font_size", SbTheme.DISPLAY * 2)
	num.add_theme_color_override(&"font_color", SbTheme.PRIMARY)
	num.add_theme_color_override(&"font_outline_color", SbTheme.OUTLINE)
	num.add_theme_constant_override(&"outline_size", SbTheme.TEXT_OUTLINE * 2)
	col.add_child(num)
	_countdown_num = num
	var n: int = 3
	for step in ["3", "2", "1", "GO!"]:
		num.text = tr(step)
		_feel_countdown_tick(n)
		n -= 1
		await get_tree().create_timer(0.55 if step == "GO!" else 0.85, true).timeout
		if not is_inside_tree():
			return
	_countdown_num = null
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
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_fmt_score = ""
		_score_written = -1
		_best_written = -1
		if _score_label != null and is_inside_tree():
			_write_score()
			_queue_hud_layout()
		return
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
	_pause_layer.name = "PauseLayer"
	_pause_layer.layer = 110
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	# 27/11: a kit popup. Its veil hides everything behind (banners included),
	# X / Android back / Escape close it like RESUME. Pause ownership and the
	# save stay here, above.
	var p := SbKit.popup(_pause_layer, tr("PAUSED"))
	p.name = "PausePopup"
	p.close_button.name = "PauseCloseButton"
	var where := SbKit.label(tr(String(_level_data.get("name", "Sector"))), SbTheme.BODY, SbTheme.TEXT, "start", "line")
	where.name = "PauseSector"
	p.body.add_child(_kai_row("neutral", where, SbTheme.PORTRAIT_SMALL))
	if not _coop:
		var note := SbKit.label(tr("YOUR RUN IS SAVED. IF YOU LEAVE, THIS SECTOR STARTS AGAIN."), SbTheme.SMALL, SbTheme.MUTED, "center", "para")
		note.name = "PauseNote"
		p.body.add_child(note)
	var resume_btn := SbKit.button(tr("RESUME"), "primary")
	resume_btn.name = "ResumeButton"
	resume_btn.pressed.connect(_close_pause)
	p.body.add_child(resume_btn)
	var menu_btn := SbKit.button(tr("MAIN MENU"), "secondary")
	menu_btn.name = "MainMenuButton"
	menu_btn.pressed.connect(_on_main_menu)
	p.body.add_child(menu_btn)
	if GameState.app_can_quit:
		var quit_btn := SbKit.button(tr("QUIT"), "danger")
		quit_btn.name = "QuitButton"
		quit_btn.pressed.connect(_on_quit_app)
		p.body.add_child(quit_btn)
	p.closed.connect(_on_pause_popup_closed)
	# Q-018: the physics status line is no longer on the player's pause card
	# (PhysicsWatchdog still logs it).


## The popup closed itself (X, Android back, Escape): resume exactly as RESUME.
func _on_pause_popup_closed(_how: String) -> void:
	if _pause_layer != null:
		_close_pause()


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
	layer.name = "VictoryLayer"
	layer.layer = 120
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	# The sector banner may still be fading in: the kit veil hides it anyway;
	# keep it hidden too (display only; it still frees itself as before).
	if _level_banner != null and is_instance_valid(_level_banner):
		_level_banner.visible = false
	SbCoach.dismiss_all()
	var p := SbKit.popup(layer, tr("VICTORY!"), false, {"silent": true})   # the victory sting is its sound
	p.name = "VictoryPopup"
	var box: VBoxContainer = p.body
	# Three stars: the win must not look like the game over card (reviewer).
	var stars := HBoxContainer.new()
	stars.name = "VictoryStars"
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var st := SbKit.icon("star", SbTheme.DISPLAY * (1.3 if i == 1 else 1.0))
		stars.add_child(st)
	box.add_child(stars)
	box.move_child(stars, 0)
	SbKit.arrive(stars.get_children())
	p.panel_box.add_theme_stylebox_override(&"panel", _victory_panel_style())
	box.add_child(_kai_row("happy", SbKit.label(tr("ALL %d SECTORS CLEARED") % GameState.MAX_LEVEL, SbTheme.BODY, SbTheme.SECONDARY, "start", "para")))
	var score: int = int(card.get("score", 0))
	var new_best: bool = bool(card.get("best", false))
	var sc := SbKit.label("", SbTheme.HEADING, SbTheme.PRIMARY, "center", "line")
	sc.name = "VictoryScore"
	sc.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(sc)
	var vfmt: String = tr("NEW BEST!  %s") if new_best else tr("SCORE  %s")		# once, not per count-up step
	_count_up(sc, func(v: int) -> String: return vfmt % SbKit.fmt_int(v), score)
	var secs: int = int(card.get("secs", 0.0))
	box.add_child(SbKit.label(tr("TIME  %s") % ("%d:%02d" % [secs / 60, secs % 60]), SbTheme.BODY, SbTheme.TEXT, "center", "line"))
	box.add_child(SbKit.label(tr("DEATHS  %d") % int(card.get("deaths", 0)), SbTheme.BODY, SbTheme.TEXT, "center", "line"))
	if Juice.best_combo >= 3:
		box.add_child(SbKit.label(tr("BEST COMBO  x%d") % Juice.best_combo, SbTheme.BODY, SbTheme.WARNING, "center", "line"))
	# Q-021 / Q-090: the veteran bonus in coins (icon, no "$"), said plainly.
	box.add_child(SbKit.label(tr("YOUR NEXT RUN STARTS WITH A BONUS:"), SbTheme.SMALL, SbTheme.GOOD, "center", "para"))
	var bonus := SbKit.counter(0, "money", SbTheme.HEADING)
	bonus.name = "VeteranBonus"
	box.add_child(bonus)
	bonus.set_value(GameState.VETERAN_BONUS)
	box.add_child(SbKit.label(tr("VEX WANTS A REMATCH. BEAT YOUR TIME!"), SbTheme.SMALL, SbTheme.MUTED, "center", "para"))
	var btn := SbKit.button(tr("CONTINUE"), "primary")
	btn.name = "VictoryContinue"
	btn.pressed.connect(_on_victory_continue)
	box.add_child(btn)
	p.closed.connect(func(how: String) -> void:
		if how == "back":
			_on_victory_continue.call_deferred())
	_feel_victory()
	if new_best:
		_new_best_sound_later(p)


## The victory card's panel: the kit panel with a gold rim.
func _victory_panel_style() -> StyleBoxFlat:
	var st := SbKit.panel_style("panel")
	st.border_color = SbTheme.PRIMARY
	st.set_border_width_all(SbTheme.OUTLINE_W * 2)
	return st


func _on_victory_continue() -> void:
	if not is_inside_tree():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/StartScreen.tscn")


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
	_game_over_layer.name = "GameOverLayer"
	_game_over_layer.layer = 110
	_game_over_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_game_over_layer)
	# 27/11 (Q-015, Q-035, Q-046, Q-084, Q-085, Q-129): a kit card. The veil
	# hides the frozen field completely; what you got comes first and counts
	# up; one kind tip; PLAY AGAIN is the one primary button. The score is the
	# number the start screen's RUN OVER card shows (GameState.last_run).
	var p := SbKit.popup(_game_over_layer, tr("GAME OVER"), false, {"silent": true})   # the game over sting is its sound
	p.name = "GameOverPopup"
	var box: VBoxContainer = p.body
	box.name = "GameOverCard"
	var score: int = _final_score()
	# NEW BEST by the high score commit's own rule: commit_high_score (already
	# run, after the death dwell) keeps run_score when it beats the record, so
	# this run holds the record when its run_score is the saved best. Not the
	# shown number: the dwell may have added a few survival points to it.
	var best: bool = GameState.run_score > 0 and GameState.run_score >= GameState.high_score
	# Kai beside the kind headline (art pass): sad but determined, happy on a new best.
	var head := VBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 0)
	head.add_child(SbKit.label(tr("GOOD FLYING, PILOT!"), SbTheme.BUTTON, SbTheme.SECONDARY, "start", "para"))
	head.add_child(SbKit.label(tr("SECTOR %d REACHED") % _go_sector, SbTheme.BODY, SbTheme.TEXT, "start", "line"))
	box.add_child(_kai_row("happy" if best else "sad", head))
	var sc := SbKit.label("", SbTheme.HEADING, SbTheme.PRIMARY, "center", "line")
	sc.name = "GameOverScore"
	sc.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(sc)
	var gfmt: String = tr("NEW BEST!  %s") if best else tr("SCORE  %s")		# once, not per count-up step
	_count_up(sc, func(v: int) -> String: return gfmt % SbKit.fmt_int(v), score)
	if not best and GameState.high_score > 0:
		box.add_child(SbKit.label(tr("BEST %s") % SbKit.fmt_int(GameState.high_score), SbTheme.SMALL, SbTheme.MUTED, "center", "line"))
	if Juice.best_combo >= 3:
		box.add_child(SbKit.label(tr("BEST COMBO  x%d") % Juice.best_combo, SbTheme.BODY, SbTheme.WARNING, "center", "line"))
	# Coins kept, with the coin icon (no "$"), counting up.
	box.add_child(SbKit.label(tr("YOU KEEP HALF YOUR COINS"), SbTheme.SMALL, SbTheme.TEXT, "center", "para"))
	var kc := SbKit.counter(0, "money", SbTheme.HEADING)
	kc.name = "CoinsKept"
	box.add_child(kc)
	kc.set_value(_go_kept)
	box.add_child(SbKit.label(tr("A NEW RUN STARTS AT SECTOR 1."), SbTheme.SMALL, SbTheme.MUTED, "center", "para"))
	var tip := SbKit.card("", "inset")
	tip.name = "GameOverTip"
	var tip_row := HBoxContainer.new()
	tip_row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	tip_row.add_child(SbKit.icon("info", SbTheme.BODY))
	var tl := SbKit.label(_game_over_tip(), SbTheme.SMALL, SbTheme.TEXT, "start", "para")
	tl.name = "TipText"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip_row.add_child(tl)
	SbKit.card_body(tip).add_child(tip_row)
	box.add_child(tip)
	var again_btn := SbKit.button(tr("PLAY AGAIN"), "primary")
	again_btn.name = "PlayAgainButton"
	again_btn.pressed.connect(_on_play_again)
	box.add_child(again_btn)
	var menu_btn := SbKit.button(tr("MAIN MENU"), "secondary")
	menu_btn.name = "MainMenuButton"
	menu_btn.pressed.connect(_on_game_over_menu)
	box.add_child(menu_btn)
	p.closed.connect(func(how: String) -> void:
		if how == "back":
			_on_game_over_menu.call_deferred())
	_feel_game_over()
	if best:
		_new_best_sound_later(p)


## Kai's portrait beside a card's text (art pass 27/11): a row inside the card, portrait at most about 22% of
## the card's height, popping in with the kit. Without the portrait file the text stands alone, as before.
func _kai_row(mood: String, text: Control, px: float = SbTheme.PORTRAIT_CARD) -> Control:
	var kp := SbKit.portrait(mood, px)
	if kp == null:
		return text
	var row := HBoxContainer.new()
	row.name = "KaiRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	row.add_child(kp)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	if SbTheme.is_rtl():
		row.move_child(kp, -1)		# layout stays left to right: Kai goes on the reading start side (right)
	return row


## NEW BEST! plays about 1.5 s after its card appears (after the game over /
## victory sting has started), only if the card is still up. The tree is
## paused under the card, so the timer runs while paused.
func _new_best_sound_later(card: Control) -> void:
	var ref: WeakRef = weakref(card)   # the card may be freed first: never capture it directly
	get_tree().create_timer(SbTheme.NEW_BEST_SOUND_SEC, true, false, true).timeout.connect(func() -> void:
		var c: Object = ref.get_ref()
		if c != null and (c as Control).is_inside_tree() and not bool(c.get("closing")):
			AudioManager.event(&"new_best"))


## The run's score as the start screen's RUN OVER card shows it: the number
## sent when the run ended (Online.finish_run), not one the death dwell may
## have added to since (Q-105 is a logic fix, not done here).
##
## Final round 28/11 (frames 103 to 105: "NEW BEST! 84,251" then "BEST RUN: 84,253"): the death dwell adds a
## few survival points after Online.finish_run, and commit_high_score saves the record WITH them. When this
## run holds the saved record, the card shows the saved record, so the game over card, the RUN OVER card and
## its best line all read the same number. Stored as last_run["shown_score"] (memory only, never saved) for
## the RUN OVER card. Display only: the score, the record and what is sent are unchanged.
func _final_score() -> int:
	var s: int = GameState.run_score
	if not GameState.last_run.is_empty() and GameState.last_run.has("score"):
		s = int(GameState.last_run["score"])
	if GameState.run_score > 0 and GameState.run_score >= GameState.high_score and GameState.high_score > s:
		s = GameState.high_score
	if not GameState.last_run.is_empty():
		GameState.last_run["shown_score"] = s
	return s


## One useful tip from simple facts this screen already knows.
func _game_over_tip() -> String:
	var fired: float = 0.0
	for v in Telemetry.fire_secs:
		fired += float(v)
	if fired <= 0.0 and not bool(SbPrefs.get_value(PREF_FIRED, false)):
		return tr("TIP: HOLD THE FIRE WHEEL TO SHOOT.")
	if fired <= 0.0:
		return tr("TIP: KEEP A THUMB ON THE FIRE WHEEL. YOUR SHIP ONLY SHOOTS WHILE YOU HOLD IT.")
	if not get_tree().get_nodes_in_group(&"bosses").is_empty():
		return tr("TIP: THE BEAM IS STRONG AGAINST BOSSES. SLIDE TO IT ON THE WHEEL.")
	if _go_kept >= 100:
		return tr("TIP: SPEND COINS AT THE STARBASE TO MAKE YOUR SHIP STRONGER.")
	return tr("TIP: MOVE AWAY FROM ENEMY SHOTS.")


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


# ================================================================ HUD widgets

## The ONE health display (27/11, Q-017): a fat hull bar (green, amber under
## half, red when low) with the shield pips as blue blocks along its top. Kids
## read one thing: blue = shield, the long bar = ship. Drawn, no font needed.
## Boss mode's shield and health: two slim vertical bars side by side, each with its picture on top (the same
## shield and cross the wide gauge uses), filling from the bottom, dark outlines so they read on any boss.
## Shield = one segment per pip; health = green, amber under half, red when low (pulses like the wide gauge).
class CompactBars extends Control:
	var hp_frac: float = 1.0
	var shield: float = 0.0
	var max_shield: int = 1
	var low: bool = false:
		set(v):
			low = v
			queue_redraw()
	var _flash: float = 0.0
	var _t: float = 0.0
	const BAR_W := 26.0
	const BAR_H := 170.0
	const ICON := 34.0
	const GAP := 10.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(BAR_W * 2.0 + GAP + 16.0, ICON + 8.0 + BAR_H)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func set_values(frac: float, sh: float, msh: int) -> void:
		if is_equal_approx(frac, hp_frac) and is_equal_approx(sh, shield) and msh == max_shield:
			return
		hp_frac = frac
		shield = sh
		max_shield = msh
		queue_redraw()

	func flash_shield(amount: float) -> void:
		_flash = maxf(_flash, amount)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 3.0)
			queue_redraw()
		elif low and SbKit.animating():
			queue_redraw()

	func _bar(x: float) -> Rect2:
		return Rect2(x, ICON + 8.0, BAR_W, BAR_H)

	func _round(r: Rect2, c: Color, rad: float) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(rad))
		draw_style_box(sb, r)

	func _draw() -> void:
		var x0: float = (size.x - (BAR_W * 2.0 + GAP)) * 0.5
		var xs := [x0, x0 + BAR_W + GAP]
		# shield (left)
		SbKit.draw_glyph(self, "shield", Vector2(xs[0] + BAR_W * 0.5, ICON * 0.5 + 2.0), ICON * 0.45, SbTheme.SECONDARY)
		var sr: Rect2 = _bar(xs[0])
		_round(sr.grow(4.0), SbTheme.OUTLINE, 10.0)
		_round(sr, SbTheme.BG.lerp(SbTheme.PANEL, 0.5), 8.0)
		var n: int = maxi(1, max_shield)
		var seg: float = (sr.size.y - 4.0 * float(n - 1)) / float(n)
		for i in n:
			var fill: float = clampf(shield - float(i), 0.0, 1.0)
			if fill <= 0.0:
				continue
			var c: Color = SbTheme.SECONDARY if fill >= 1.0 else SbTheme.SECONDARY.darkened(0.45)
			c = c.lerp(SbTheme.TEXT, _flash * 0.6)
			var y1: float = sr.end.y - float(i) * (seg + 4.0)
			_round(Rect2(sr.position.x + 3.0, y1 - seg + 1.0, sr.size.x - 6.0, seg - 2.0), c, 6.0)
		# health (right)
		var low_now: bool = low
		var hc: Color = SbTheme.GOOD
		if hp_frac <= 0.3:
			hc = SbTheme.DANGER
		elif hp_frac <= 0.5:
			hc = SbTheme.WARNING
		SbKit.draw_glyph(self, "plus", Vector2(xs[1] + BAR_W * 0.5, ICON * 0.5 + 2.0), ICON * 0.45, SbTheme.DANGER if low_now else SbTheme.GOOD)
		var hr: Rect2 = _bar(xs[1])
		_round(hr.grow(4.0), SbTheme.OUTLINE, 10.0)
		_round(hr, SbTheme.BG.lerp(SbTheme.PANEL, 0.4), 8.0)
		var fh: float = (hr.size.y - 6.0) * clampf(hp_frac, 0.0, 1.0)
		if fh > 0.5:
			var col: Color = hc
			if low_now and SbKit.animating():
				col = hc.lerp(SbTheme.TEXT, 0.35 * (0.5 + 0.5 * sin(_t * 8.0)))
			_round(Rect2(hr.position.x + 3.0, hr.end.y - 3.0 - fh, hr.size.x - 6.0, fh), col, 6.0)


class HullGauge extends Control:
	## Clarity pass 27/11: two labelled rows a child can read. Top: the shield picture and the word SHIELD over
	## the shield pips. Bottom: the green cross (the same cross the repair pickups carry) and the word HEALTH
	## over the health bar. Words are kit labels (they fit and never clip), the bars are drawn.
	var hp_frac: float = 1.0
	var shield: float = 0.0
	var max_shield: int = 1
	var low: bool = false:
		set(v):
			low = v
			if _pulse != null:
				_pulse.visible = v
				_pulse.self_modulate.a = _pulse_alpha()
	var _shield_flash: float = 0.0
	var _t: float = 0.0
	const W := 300.0
	const PIP_H := 38.0
	const ROW_GAP := 6.0
	const BAR_H := 40.0
	const ICON_W := 46.0
	const WORD_PAD := 10.0
	## The low-hull pulse: the cross and the red bar drawn once more in the
	## text colour on a child, whose alpha is the pulse (0.4 / 0.35 of the
	## old colour lerp, exactly). The gauge itself does not redraw per frame.
	const PULSE_CROSS := 0.4
	const PULSE_BAR := 0.35
	var _pulse: Control = null
	var shield_word: Label = null
	var health_word: Label = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(W, PIP_H + ROW_GAP + BAR_H)
		process_mode = Node.PROCESS_MODE_ALWAYS
		_pulse = Control.new()
		_pulse.name = "LowPulse"
		_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pulse.visible = false
		add_child(_pulse)
		_pulse.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pulse.draw.connect(_draw_pulse)
		draw.connect(_pulse.queue_redraw)
		shield_word = _word("ShieldWord", TranslationServer.translate("SHIELD"), 0.0, PIP_H)
		health_word = _word("HealthWord", TranslationServer.translate("HEALTH"), PIP_H + ROW_GAP, BAR_H)

	## A word inside a bar, at the left of it (right in he / ar), never wider than the bar.
	func _word(n: String, text: String, y: float, h: float) -> Label:
		var l := SbKit.label(text, SbTheme.SMALL, SbTheme.TEXT, "start", "line")
		l.name = n
		l.add_theme_font_override(&"font", SbTheme.strong_font())
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_OFF		# one word on one line, inside the bar
		l.add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())	# no padding: the word fits its bar row
		add_child(l)
		_place_word(l, y, h)
		return l

	## Centred on its row (a word taller than the row hangs out evenly; the test keeps it inside the gauge).
	func _place_word(l: Label, y: float, h: float) -> void:
		var w: float = W - ICON_W - 4.0 - 2.0 * WORD_PAD
		var mh: float = l.get_combined_minimum_size().y
		l.size = Vector2(w, mh)
		l.position = Vector2(ICON_W + 4.0 + WORD_PAD, y + (h - mh) * 0.5)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_READY and shield_word != null:
			# measured again in the tree (the font sizes are only final there)
			(func() -> void:
				if is_instance_valid(shield_word):
					_place_word(shield_word, 0.0, PIP_H)
					_place_word(health_word, PIP_H + ROW_GAP, BAR_H)).call_deferred()
		if what == NOTIFICATION_TRANSLATION_CHANGED and shield_word != null:
			SbKit.set_text(shield_word, TranslationServer.translate("SHIELD"))
			SbKit.set_text(health_word, TranslationServer.translate("HEALTH"))
			_place_word(shield_word, 0.0, PIP_H)
			_place_word(health_word, PIP_H + ROW_GAP, BAR_H)

	func _pulse_alpha() -> float:
		if not low:
			return 0.0
		return PULSE_CROSS * (0.5 + 0.5 * sin(_t * TAU * 1.6)) if SbKit.animating() else PULSE_CROSS

	## One style box for every rounded rect (the draw copies it at once): nothing is allocated per redraw.
	var _sb: StyleBoxFlat = StyleBoxFlat.new()

	## A redraw only when a value changes. The low-hull pulse is the alpha of
	## _pulse (reduce-motion: steady), never a redraw per frame.
	func set_values(frac: float, sh: float, msh: int) -> void:
		if is_equal_approx(frac, hp_frac) and is_equal_approx(sh, shield) and maxi(0, msh) == max_shield:
			return
		hp_frac = frac
		shield = sh
		max_shield = maxi(0, msh)
		if shield_word != null:
			shield_word.visible = max_shield > 0
		queue_redraw()

	func flash_shield(amount: float) -> void:
		_shield_flash = maxf(_shield_flash, amount)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _shield_flash > 0.0:
			_shield_flash = maxf(0.0, _shield_flash - delta * 2.5)
			queue_redraw()
		if low:
			_pulse.self_modulate.a = _pulse_alpha()

	func _bar_fill(inner2: Rect2) -> Rect2:
		return Rect2(inner2.position, Vector2(maxf(inner2.size.y, inner2.size.x * hp_frac), inner2.size.y))

	func _inner_bar() -> Rect2:
		var x0: float = ICON_W + 4.0
		return Rect2(x0, PIP_H + ROW_GAP, size.x - x0, BAR_H).grow(-3.0)

	## The pulse layer (see _pulse): drawn when the gauge draws, faded by alpha.
	func _draw_pulse() -> void:
		if not low:
			return
		var ic := Vector2(ICON_W * 0.5, PIP_H + ROW_GAP + BAR_H * 0.5)
		SbKit.draw_glyph(_pulse, "plus", ic, BAR_H * 0.5, SbTheme.TEXT)
		if hp_frac > 0.0 and hp_frac <= 0.3:
			_sb.bg_color = Color(SbTheme.TEXT, PULSE_BAR / PULSE_CROSS)
			_sb.set_corner_radius_all(10)
			_pulse.draw_style_box(_sb, _bar_fill(_inner_bar()))

	func _draw() -> void:
		var x0: float = ICON_W + 4.0
		var bw: float = size.x - x0
		# Shield row: the kit's shield picture, then one pip per shield level, lit while charged.
		if max_shield > 0:
			SbKit.draw_glyph(self, "shield", Vector2(ICON_W * 0.5, PIP_H * 0.5), PIP_H * 0.42, SbTheme.SECONDARY)
			var gap: float = 4.0
			var pw: float = (bw - gap * float(max_shield - 1)) / float(max_shield)
			for i in max_shield:
				var r := Rect2(x0 + float(i) * (pw + gap), 0.0, pw, PIP_H)
				_round(r, SbTheme.OUTLINE, 10.0)
				var inner := r.grow(-3.0)
				var fill: float = clampf(shield - float(i), 0.0, 1.0)
				_round(inner, SbTheme.BG.lerp(SbTheme.PANEL, 0.5), 8.0)
				if fill > 0.0:
					var c: Color = SbTheme.SECONDARY if fill >= 1.0 else SbTheme.SECONDARY.darkened(0.45)
					c = c.lerp(SbTheme.TEXT, _shield_flash * 0.6)
					_round(Rect2(inner.position, Vector2(inner.size.x * fill, inner.size.y)), c, 8.0)
		# Health row: the green cross (red when low; the pulse is _pulse), then the bar.
		var ic := Vector2(ICON_W * 0.5, PIP_H + ROW_GAP + BAR_H * 0.5)
		SbKit.draw_glyph(self, "plus", ic, BAR_H * 0.5, SbTheme.DANGER if low else SbTheme.GOOD)
		var bar := Rect2(x0, PIP_H + ROW_GAP, bw, BAR_H)
		_round(bar, SbTheme.OUTLINE, 12.0)
		var inner2 := bar.grow(-3.0)
		_round(inner2, SbTheme.BG.lerp(SbTheme.PANEL, 0.4), 10.0)
		var col: Color = SbTheme.GOOD
		if hp_frac <= 0.3:
			col = SbTheme.DANGER
		elif hp_frac <= 0.6:
			col = SbTheme.WARNING
		if hp_frac > 0.0:
			_round(_bar_fill(inner2), col, 10.0)
			_round(Rect2(inner2.position + Vector2(5, 4), Vector2(maxf(0.0, inner2.size.x * hp_frac - 10.0), 5.0)), Color(1, 1, 1, 0.3), 2.0)

	func _round(r: Rect2, c: Color, rad: float) -> void:
		_sb.bg_color = c
		_sb.set_corner_radius_all(int(rad))
		draw_style_box(_sb, r)


## Screen-edge glow on the HUD layer: a steady or pulsing red frame while the
## hull is low (Q-012), and a short coloured flash for shield, boss and sector
## moments. With reduce-motion the low-hull frame is steady and flashes are
## half as strong. Never takes taps.
class HudVignette extends Control:
	var _low: bool = false
	var _flash_col: Color = Color(1, 1, 1, 0)
	var _flash: float = 0.0
	var _t: float = 0.0
	const DEPTH := 90.0
	const STEPS := 12
	## The low-hull frame is drawn once at this strength; its pulse is the
	## node's alpha (no redraw, no 48 rects per frame). Flashes still redraw
	## while they fade, at their real strength.
	const LOW_REF := 0.55

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_PAUSABLE

	func set_low(on: bool) -> void:
		_low = on
		_sync_alpha()
		queue_redraw()

	func _low_alpha() -> float:
		return (0.30 + 0.25 * (0.5 + 0.5 * sin(_t * TAU * 1.2))) if SbKit.animating() else 0.40

	func _sync_alpha() -> void:
		self_modulate.a = _low_alpha() / LOW_REF if _low and _flash <= 0.0 else 1.0

	func is_low() -> bool:
		return _low

	func flash(c: Color, strength: float) -> void:
		_flash_col = c
		_flash = maxf(_flash, strength * (1.0 if SbKit.animating() else 0.5))
		_sync_alpha()
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _flash > 0.0:
			_flash = maxf(0.0, _flash - delta * 1.6)
			queue_redraw()
		if _low or _flash > 0.0 or self_modulate.a != 1.0:
			_sync_alpha()

	func _draw() -> void:
		var a_low: float = 0.0
		if _low:
			a_low = _low_alpha() if _flash > 0.0 else LOW_REF
		if a_low <= 0.0 and _flash <= 0.0:
			return
		for i in STEPS:
			var k: float = 1.0 - float(i) / float(STEPS)
			var w: float = DEPTH / float(STEPS)
			var c := Color(0, 0, 0, 0)
			if a_low > 0.0:
				c = Color(SbTheme.DANGER, a_low * k * k)
			if _flash > 0.0:
				var fc := Color(_flash_col, _flash * k * k)
				c = fc if fc.a > c.a else c
			var r := Rect2(Vector2(w * i, w * i), size - Vector2(2.0 * w * i, 2.0 * w * i))
			draw_rect(Rect2(r.position, Vector2(r.size.x, w)), c)
			draw_rect(Rect2(Vector2(r.position.x, r.end.y - w), Vector2(r.size.x, w)), c)
			draw_rect(Rect2(Vector2(r.position.x, r.position.y + w), Vector2(w, r.size.y - 2.0 * w)), c)
			draw_rect(Rect2(Vector2(r.end.x - w, r.position.y + w), Vector2(w, r.size.y - 2.0 * w)), c)
