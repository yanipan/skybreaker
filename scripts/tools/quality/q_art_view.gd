extends Node
## Look capture for the art consistency round (28/11/2026): the shop cards, a staged line-up of every enemy
## type beside the hero and a co-op partner, a busy real fight, two skull-faced bosses, every pickup, rocks at
## every crack stage with explosions, and the background props placed at their worst spots (over the controls,
## mid field, in the HUD band). Old API only, so the same script captures the BEFORE frames from a copy of HEAD.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QArtView.tscn -- --qv=small|tall|tablet [--qv_out=/abs/dir]
## The run save is backed up and put back; prefs go to their own file.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const MAIN_SCENE := "res://scenes/main/Main.tscn"
const SHOP := preload("res://scripts/StarbaseShop.gd")

var director := false
var size_name := "tall"
var out_dir := ""
var only := ""
var bench_part := ""
var _backups: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not director:
		var d: Node = get_script().new()
		d.director = true
		d.name = "QArtViewDirector"
		get_tree().root.add_child.call_deferred(d)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--qv_out="):
			out_dir = a.trim_prefix("--qv_out=")
		elif a.begins_with("--qv_only="):
			only = a.trim_prefix("--qv_only=")
		elif a == "--qv_bench":
			only = "bench"
		elif a.begins_with("--qv_bench_part="):
			bench_part = a.trim_prefix("--qv_bench_part=")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/artround/after/" + size_name)
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	_run.call_deferred()


func _want(part: String) -> bool:
	return only == "" or only.split(",").has(part)


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = "user://q_art_view_prefs.cfg"
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	Online.name_asked = true
	await _setup_window()
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 0.0
	if _want("shop"):
		await _shop()
	if _want("lineup"):
		await _lineup()
	if _want("pickups"):
		await _pickups()
	if _want("rocks"):
		await _rocks()
	if _want("boss"):
		await _bosses()
	if _want("bg"):
		await _background()
	if _want("fight"):
		await _fight()
	if only == "bench":
		await _bench()
	get_tree().paused = false
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QARTVIEW done -> ", out_dir)
	get_tree().quit(0)


# ---------------------------------------------------------------- shop

func _shop() -> void:
	get_tree().unload_current_scene()
	await _frames(2)
	var host := Node.new()
	host.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(host)
	var bgl := CanvasLayer.new()
	bgl.layer = -10
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bgl.add_child(bg)
	host.add_child(bgl)
	var player: Player = load("res://scripts/Player.gd").new()
	player.position = Vector2(-500, -500)
	host.add_child(player)
	await _frames(3)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.max_shield = 2
	player.weapon_levels = {0: 3, 1: 2, 2: 1}
	player.max_torpedoes = 3
	player.torpedo_count = 1
	player.speed_tier = 1
	player.hp = int(player.max_hp * 0.6)
	get_tree().paused = true
	GameState.money = 18450
	var shop: CanvasLayer = SHOP.new()
	shop.player_ref = player
	host.add_child(shop)
	await _frames(4)
	await _snap("01_shop_top")
	shop._scroll.scroll_vertical = int(shop._scroll.get_v_scroll_bar().max_value * 0.45)
	await _frames(3)
	await _snap("02_shop_middle")
	shop._scroll.scroll_vertical = 100000
	await _frames(3)
	await _snap("03_shop_end")
	get_tree().paused = false
	host.queue_free()
	await _frames(3)


# ---------------------------------------------------------------- in-run states

func _start(level: int) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	seed(4242)
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = 3
	GameState.money = 1250
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	GameState.run_score = 0
	get_tree().change_scene_to_file(MAIN_SCENE)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree() and _main().get("_hud_root") != null, 6.0)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	if m._spawner != null:
		m._spawner.set_process(false)
	await _wait(3.6)   # the sector banner fades first
	var p := _player()
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
	return m


func _quiet(m: Node) -> void:
	for g in [&"enemies", &"enemy_bullets", &"pickups"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	for c in m.get_children():
		if c is ParallaxBg:
			c.visible = false


func _lineup() -> void:
	var m: Node = await _start(14)
	_quiet(m)
	await _frames(2)
	var vs := get_viewport().get_visible_rect().size
	var types: Array = [Enemy.Type.GRUNT, Enemy.Type.DODGER, Enemy.Type.TANK, Enemy.Type.STRAFER, Enemy.Type.BOMBER,
		Enemy.Type.SWARMER, Enemy.Type.LANCER, Enemy.Type.BROODER, Enemy.Type.REAPER, Enemy.Type.SHADE,
		Enemy.Type.ARTILLERY, Enemy.Type.MINELAYER, Enemy.Type.SPLITTER, Enemy.Type.PULSAR, Enemy.Type.HUNTER,
		Enemy.Type.BEAMER, Enemy.Type.JINKER]
	var cols := 4
	for i in types.size():
		var e: Enemy = Enemy.new()
		e.type = types[i]
		e.position = Vector2(vs.x * (0.14 + 0.24 * (i % cols)), vs.y * (0.19 + 0.105 * (i / cols)))
		m.add_child(e)
		e.set_process(false)
		e.set_physics_process(false)
	var p := _player()
	p.position = Vector2(vs.x * 0.36, vs.y * 0.78)
	if "_target_position" in p:
		p._target_position = p.position
	var partner: PartnerShip = PartnerShip.new()
	m.add_child(partner)
	partner.apply_state({"p": Vector2(vs.x * 0.64, vs.y * 0.78), "a": true, "w": 0, "l": 3, "f": false, "s": 0})
	partner.set_process(false)
	await _wait(0.4)
	await _snap("04_enemy_lineup_hero_partner")
	partner.queue_free()


func _pickups() -> void:
	var m: Node = await _start(3)
	_quiet(m)
	await _frames(2)
	var vs := get_viewport().get_visible_rect().size
	var kinds: Array = [Pickup.Type.POWER_PHASER, Pickup.Type.POWER_BEAM, Pickup.Type.POWER_MISSILE,
		Pickup.Type.TORPEDO, Pickup.Type.HEALTH_SMALL, Pickup.Type.HEALTH_FULL, Pickup.Type.LIFE,
		Pickup.Type.SIDEKICK, Pickup.Type.WEAPON_CHANGE, Pickup.Type.MONEY, Pickup.Type.MONEY, Pickup.Type.MONEY]
	var values := [0, 0, 0, 0, 0, 0, 0, 0, 0, 8, 30, 90]
	for i in kinds.size():
		var pk: Pickup = Pickup.new()
		pk.type = kinds[i]
		pk.money_value = values[i]
		pk.fall_speed = 0.0
		pk.magnet_radius = 0.0
		pk.position = Vector2(vs.x * (0.2 + 0.3 * (i % 3)), vs.y * (0.22 + 0.13 * (i / 3)))
		m.add_child(pk)
	var p := _player()
	p.position = Vector2(vs.x * 0.5, vs.y * 0.86)
	await _wait(0.35)
	for pk in get_tree().get_nodes_in_group(&"pickups"):
		pk.set_process(false)
		pk.set("_time", 0.6)
		pk.set("_spin_phase", 0.0)
		pk.queue_redraw()
	await _frames(2)
	await _snap("05_pickups")


func _rocks() -> void:
	var m: Node = await _start(7)
	_quiet(m)
	await _frames(2)
	var vs := get_viewport().get_visible_rect().size
	seed(777)
	for sz in 3:
		for st in 4:
			var r: Asteroid = Asteroid.new()
			r.size = sz
			r.spin_speed = 0.4
			r.drift = Vector2.ZERO
			r.position = Vector2(vs.x * (0.14 + 0.24 * st), vs.y * (0.15 + 0.12 * sz))
			m.add_child(r)
			r.set_process(false)
			r.rotation = 0.7 * float(st + sz)
			var hp_frac: Array = [1.0, 0.7, 0.45, 0.2]
			r.hp = maxi(1, int(round(float(r.max_hp) * hp_frac[st])))
			r._crack_stage = Asteroid.crack_stage_for(r.hp, r.max_hp)
			r.queue_redraw()
	var mega: MegaAsteroid = MegaAsteroid.new()
	mega.drift = Vector2.ZERO
	mega.position = Vector2(vs.x * 0.30, vs.y * 0.68)
	m.add_child(mega)
	mega.set_process(false)
	mega.hp = int(mega.max_hp * 0.6)
	mega.queue_redraw()
	# explosions frozen part way: an enemy burst and a rock break
	var times := [0.06, 0.16, 0.32]
	for i in times.size():
		var ex: EnemyExplosion = EnemyExplosion.new()
		ex.sound = &"none"
		ex.burst_radius = 46.0
		ex.position = Vector2(vs.x * 0.78, vs.y * (0.55 + 0.11 * i))
		m.add_child(ex)
		ex.set_process(false)
		ex._time = ex.lifetime * float(times[i]) / 0.7 * 0.7
		ex.queue_redraw()
	await _frames(3)
	await _snap("06_rocks_stages_mega_explosions")
	# a rock break, frozen at three moments
	for c in m.get_children():
		if c is Asteroid or c is EnemyExplosion:
			c.queue_free()
	await _frames(2)
	for i in 3:
		var rr: Asteroid = Asteroid.new()
		rr.size = Asteroid.Size.LARGE
		rr.drift = Vector2.ZERO
		rr.position = Vector2(vs.x * (0.2 + 0.3 * i), vs.y * 0.4)
		m.add_child(rr)
		await _frames(1)
		rr._spawn_burst()
		rr.queue_free()
	await _frames(1)
	var k := 0
	for c in m.get_children():
		if c is EnemyExplosion:
			c.set_process(false)
			c._time = c.lifetime * [0.08, 0.22, 0.4][k % 3]
			c.queue_redraw()
			k += 1
	for c in m.get_children():
		if c is ScorePopup:
			c.queue_free()
	await _frames(2)
	await _snap("07_rock_break_explosions")


func _bosses() -> void:
	for t in [Boss.Type.BOSS3, Boss.Type.FINAL]:
		var m: Node = await _start(4)
		_quiet(m)
		var vs := get_viewport().get_visible_rect().size
		var b: Boss = Boss.new()
		b.type = t
		b.position = Vector2(vs.x * 0.5, -150)
		m.add_child(b)
		EventBus.boss_spawned.emit(b)
		await _until(func() -> bool: return b._entry_done, 8.0)
		await _wait(1.5)
		b.position = Vector2(vs.x * 0.5, vs.y * 0.32)
		b.set_process(false)
		b.set_physics_process(false)
		for n in get_tree().get_nodes_in_group(&"enemy_bullets"):
			n.queue_free()
		await _wait(0.3)
		await _snap("08_boss_%s" % ("skull_orange" if t == Boss.Type.BOSS3 else "final"))
		get_tree().paused = false


func _background() -> void:
	var m: Node = await _start(9)
	_quiet(m)
	var bg: ParallaxBg = null
	for c in m.get_children():
		if c is ParallaxBg:
			bg = c
	if bg == null:
		return
	bg.visible = true
	var vs := get_viewport().get_visible_rect().size
	for b in bg._bodies:
		if is_instance_valid(b["sprite"]):
			b["sprite"].queue_free()
	bg._bodies.clear()
	var all: Array = bg._planet_textures.duplicate()
	var pick := func(file: String) -> Texture2D:
		for t in all:
			if (t as Texture2D).resource_path.ends_with(file):
				return t
		return all[0]
	# the review's worst cases: jellyfish over the controls, the cruiser mid field, crystals in the HUD band,
	# the ice moon (same size and shape as the mega rock) above the ship
	var plan := [["bioluminescent_jellyfish.png", 2, Vector2(0.74, 0.80)], ["derelict_cruiser.png", 2, Vector2(0.55, 0.45)],
		["crystalline_shard_cluster.png", 1, Vector2(0.18, 0.09)], ["ice_moon_aurora.png", 1, Vector2(0.28, 0.62)]]
	seed(99)
	for row in plan:
		bg._planet_textures = [pick.call(row[0])]
		bg._spawn_body(int(row[1]), true)
		var body: Dictionary = bg._bodies[bg._bodies.size() - 1]
		body["speed"] = 0.0
		body["spin"] = 0.0
		body["band"] = 9   # never refilled by the band count
		var sp: Sprite2D = body["sprite"]
		sp.position = Vector2(vs.x * row[2].x, vs.y * row[2].y)
		sp.rotation = 0.0
	bg._planet_textures = []   # no refill: only the four placed bodies
	bg._nebula_cooldown = 9999.0
	# a few real enemies so the props are judged next to the action
	for i in 4:
		var e: Enemy = Enemy.new()
		e.type = [Enemy.Type.GRUNT, Enemy.Type.BOMBER, Enemy.Type.TANK, Enemy.Type.DODGER][i]
		e.position = Vector2(vs.x * (0.2 + 0.2 * i), vs.y * 0.3)
		m.add_child(e)
		e.set_process(false)
	await _wait(0.5)
	await _snap("09_background_props")


func _fight() -> void:
	var m: Node = await _start(20)
	seed(2020)
	m._spawner.set_process(true)
	var p := _player()
	var t := 0.0
	while t < 9.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if is_instance_valid(p):
			p.hp = p.max_hp
			if "_is_firing" in p:
				p._is_firing = true
	await _snap("10_busy_fight")


# ---------------------------------------------------------------- shader cost

## Frame cost of the art round's materials in a busy sector 24, measured in one process: the same fight
## alternates every PHASE_SECS between materials ON (as shipped) and OFF (null), ten times each, with
## no frame cap and no vsync. The toggle loop runs in both phases, so the difference is the materials
## (GPU fill of the outline / dimming / rock-light shaders and any lost batching). Prints one line.
func _bench() -> void:
	var m: Node = await _start(24)
	var vs := get_viewport().get_visible_rect().size
	# a fixed, crowded field (more sprites than any real wave), frozen, so both phases draw the same frame
	var types: Array = Enemy.Type.values()
	for i in 48:
		var e: Enemy = Enemy.new()
		e.type = types[i % types.size()]
		e.position = Vector2(vs.x * (0.08 + 0.12 * (i % 8)), vs.y * (0.12 + 0.09 * (i / 8)))
		m.add_child(e)
		e.set_process(false)
	for i in 12:
		var r: Asteroid = Asteroid.new()
		r.size = i % 3
		r.drift = Vector2.ZERO
		r.position = Vector2(vs.x * (0.1 + 0.16 * (i % 6)), vs.y * (0.68 + 0.08 * (i / 6)))
		m.add_child(r)
		r.set_process(false)
	var b: Boss = Boss.new()
	b.type = Boss.Type.FINAL
	b.position = Vector2(vs.x * 0.5, vs.y * 0.45)
	b.shown_arrived = true
	m.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _wait(1.0)
	var deltas: Array = []
	var on_all: Array = []
	var off_all: Array = []
	for k in 30:
		var pair := []
		for on in [true, false]:
			_set_materials(m, on)
			for i in 10:
				await get_tree().process_frame
			var last := Time.get_ticks_usec()
			for i in 90:
				await get_tree().process_frame
			pair.append(float(Time.get_ticks_usec() - last) / 1000.0 / 90.0)
		on_all.append(pair[0])
		off_all.append(pair[1])
		deltas.append(pair[0] - pair[1])
	deltas.sort()
	on_all.sort()
	off_all.sort()
	print("ARTBENCH static %s part %s (48 enemies, 12 rocks, final boss, props): frame ms ON median %.3f, OFF median %.3f, paired delta median %.3f (p25 %.3f, p75 %.3f)" % [
		size_name, bench_part if bench_part != "" else "all", on_all[15], off_all[15], deltas[15], deltas[7], deltas[22]])
	Engine.max_fps = 60


func _set_materials(m: Node, on_all: bool) -> void:
	for c in m.get_children():
		var on := on_all
		if bench_part != "" and not on_all:
			var part := "enemies" if c is Enemy else ("boss" if c is Boss else ("rocks" if c is Asteroid else ("bg" if c is ParallaxBg else "")))
			on = part != bench_part   # OFF phase: only the measured part loses its material
		if c is Enemy and c._sprite != null:
			c._sprite.material = Enemy.cel_material(c.type) if on else null
		elif c is Boss and c._sprite != null:
			c._sprite.material = Boss.cel_material(c.type) if on else null
		elif c is MegaAsteroid:
			c.material = Asteroid.rock_material(c.radius, MegaAsteroid.MEGA_INSIDE_R) if on else null
		elif c is Asteroid:
			c.material = Asteroid.rock_material(c.radius, Asteroid.ROCK_INSIDE_R) if on else null
		elif c is ParallaxBg:
			for b in c._bodies:
				if is_instance_valid(b["sprite"]):
					b["sprite"].material = ParallaxBg.prop_material() if on else null


# ---------------------------------------------------------------- helpers

func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _setup_window() -> void:
	var want: Vector2i = SIZES.get(size_name, SIZES["tall"])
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
	push_warning("framebuffer never matched %s" % want)


func _snap(state: String) -> void:
	var m := _main()
	if m != null and m.get("_pause_layer") != null:
		m._close_pause()
	SbCoach.dismiss_all()
	await _frames(2)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QARTVIEW_SNAP ", state, " ", img.get_size())


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time()
