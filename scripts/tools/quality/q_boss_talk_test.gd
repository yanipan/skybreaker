extends Node

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
## Boss art install + boss comm window test (scenes/tools/QBossTalkTest.tscn, 28/11/2026). Display and sound
## only, so the checks are about what the player sees and hears and that the game is untouched:
## each boss type shows its own driver, name and line 1 after the name card; the phase line at the first phase
## change; the life-lost line; the defeat line with the defeated portrait and the bubble gag, which frees
## itself; one line at a time and priority; hit gap and quiet taunts; mini-bosses only say entrance and defeat;
## the window never touches the HUD rows, the pause button, the boss bar or the touch controls at 750x1334,
## 1290x2796 and 2048x2732 in en, de, he, ja (caption at least SbTheme.SMALL, two lines max, never clipped);
## a real touch at the window's centre still steers the ship; a missing clip = caption only; pause and mute
## silence it; reduce motion = no slide; a seeded boss fight (sector 8, child processes) is identical with the
## window on and off; Tortoise part sprites sit on the unchanged part boxes; every boss sprite's scaled size
## equals boss_size and hit_half is unchanged from HEAD.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QBossTalkTest.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
const PREFS := "user://q_boss_talk_test_prefs.cfg"
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const TYPES := [Boss.Type.BOSS1, Boss.Type.BOSS2, Boss.Type.BOSS3, Boss.Type.BOSS4, Boss.Type.BOSS5,
	Boss.Type.ARCHON, Boss.Type.HERALD, Boss.Type.FINAL]
## Recorded from HEAD a649266 (Boss.gd untouched there) at sector 8: [boss_size, sprite side, hit_half] per type,
## normal then mini, and the Tortoise part boxes [id, position, half] at full size.
const HEAD_SIZES := {
	"BOSS1": [320.0, 320.0, Vector2(136.0, 120.0)], "BOSS2": [360.0, 360.0, Vector2(46.0, 46.0)],
	"BOSS3": [380.0, 380.0, Vector2(161.5, 142.5)], "BOSS4": [360.0, 360.0, Vector2(153.0, 135.0)],
	"BOSS5": [400.0, 400.0, Vector2(170.0, 150.0)], "FINAL": [480.0, 480.0, Vector2(204.0, 180.0)],
	"ARCHON": [420.0, 420.0, Vector2(178.5, 157.5)], "HERALD": [400.0, 400.0, Vector2(170.0, 150.0)]}
const HEAD_MINI := {
	"BOSS1": [249.6, 249.6, Vector2(106.08, 93.6)], "BOSS2": [280.8, 280.8, Vector2(35.88, 35.88)],
	"BOSS3": [296.4, 296.4, Vector2(125.97, 111.15)], "BOSS4": [280.8, 280.8, Vector2(119.34, 105.3)],
	"BOSS5": [312.0, 312.0, Vector2(132.6, 117.0)], "FINAL": [374.4, 374.4, Vector2(159.12, 140.4)],
	"ARCHON": [327.6, 327.6, Vector2(139.23, 122.85)], "HERALD": [312.0, 312.0, Vector2(132.6, 117.0)]}
const HEAD_PARTS := [
	[&"plate_l", Vector2(-74, -6), Vector2(38, 34)], [&"plate_r", Vector2(74, -6), Vector2(38, 34)],
	[&"plate_f", Vector2(0, 74), Vector2(38, 34)], [&"turret_ul", Vector2(-118, -104), Vector2(30, 30)],
	[&"turret_ur", Vector2(118, -104), Vector2(30, 30)], [&"turret_ll", Vector2(-128, 96), Vector2(30, 30)],
	[&"turret_lr", Vector2(128, 96), Vector2(30, 30)]]

var runner := false
var passed := 0
var failed := 0
var _backups: Dictionary = {}
var _only: PackedStringArray = []
var _gs0: Dictionary = {}
const GS_FIELDS := ["sector_deaths", "run_deaths", "lives", "money", "current_level", "run_score", "mission_score",
	"mission_kills", "has_active_run", "high_score", "beam_gift_given", "intro_seen"]


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QBossTalkTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	_test_state.capture()
	GameState.sector_deaths = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	# every file under user:// as it was: put back (and new ones removed) at the end, so no save, retry
	# discount (sector_deaths), loss counter or pref this test causes reaches the next test in this home
	_backups = _snapshot("user://")
	_gs0 = _game_state()
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)
	SbKit.motion_override = 1.0
	SbKit.fake_insets = null
	Online.name_asked = true
	GameState.app_can_quit = true
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	Lang.apply("en")
	for t in ["t_sizes_and_hitboxes", "t_tortoise_part_sprites", "t_each_driver_entrance", "t_phase_hit_taunts",
			"t_one_line_priority", "t_life_lost_line", "t_defeat_line_and_gag", "t_mini_entrance_defeat_only",
			"t_clip_missing_mute_pause_motion", "t_touch_passes_through", "t_draws_under_threats", "t_lost_boss_and_retrack",
			"t_life_then_phase", "t_layout_never_covers", "t_seeded_on_off"]:
		if not _only.is_empty() and not _only.has(t):
			continue
		print("-- ", t)
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
		get_tree().paused = false
		Engine.time_scale = 1.0
		for k in _gs0:
			GameState.set(k, _gs0[k])
	get_tree().paused = false
	Engine.time_scale = 1.0
	BossComm.enabled = true
	BossComm.voice_dir = "res://assets/audio/boss_lines/"
	AudioManager.boss_music_abort()
	_wipe_prefs()
	_restore_state()
	_test_state.restore()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


# ---------------------------------------------------------------- helpers

func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _snapshot(dir: String) -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		out[dir.path_join(f)] = FileAccess.get_file_as_bytes(dir.path_join(f))
	for sub in d.get_directories():
		if sub.begins_with("q_boss_talk_home_") or sub == "logs" or sub == "shader_cache" or sub == "vulkan":
			continue
		out.merge(_snapshot(dir.path_join(sub)))
	return out


func _game_state() -> Dictionary:
	var out := {}
	for k in GS_FIELDS:
		out[k] = GameState.get(k)
	return out


## Files back as they were, files this run made removed, GameState fields back, the seeded run's homes gone.
func _restore_state() -> void:
	var now := _snapshot("user://")
	for f in now:
		if not _backups.has(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	for f in _backups:
		if not now.has(f) or now[f] != _backups[f]:
			var w := FileAccess.open(f, FileAccess.WRITE)
			if w != null:
				w.store_buffer(_backups[f])
				w.close()
	for k in _gs0:
		GameState.set(k, _gs0[k])
	var d := DirAccess.open("user://")
	if d != null:
		for sub in d.get_directories():
			if sub.begins_with("q_boss_talk_home_"):
				_rm_tree("user://" + sub)
	var after := _snapshot("user://")
	var same: bool = after.size() == _backups.size()
	for f in _backups:
		same = same and after.has(f) and after[f] == _backups[f]
	print("STATE ", "restored" if same else "NOT restored")


func _rm_tree(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	for sub in d.get_directories():
		_rm_tree(dir.path_join(sub))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _wipe_prefs() -> void:
	for f in [PREFS, PREFS + ".tmp", PREFS + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _until(cond: Callable, limit: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _main() -> Node:
	var cs := get_tree().current_scene
	return cs if cs != null and "_hud_root" in cs else null


func _start(level: int = 8, lives: int = 3) -> Node:
	get_tree().paused = false
	Engine.time_scale = 1.0
	SbCoach.dismiss_all()
	GameState.begin_run(777)
	GameState.current_level = level
	GameState.lives = lives
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	GameState.sector_deaths = 0
	get_tree().change_scene_to_file(MAIN)
	await _until(func() -> bool: return _main() != null and _main().is_inside_tree(), 5.0)
	await _frames(3)
	var m := _main()
	for c in m.get_children():
		if c is MobileControls and not c.visible:
			c.force_visible = true
			c._ready()
	if m._spawner != null:
		m._spawner.set_process(false)
	m._drop_level_banner()
	_guard_ship()
	await _frames(2)
	return m


func _guard_ship() -> void:
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
		p.hp = p.max_hp


func _quiet() -> void:
	for g in [&"enemies", &"enemy_bullets"]:
		for n in get_tree().get_nodes_in_group(g):
			if not (n is Boss) and not (n is BossPart):
				n.queue_free()


## A boss on Main, announced like the spawner does, placed just above its fighting height so it arrives at once.
func _boss(m: Node, type: int, mini_b: bool = false) -> Boss:
	var b := Boss.new()
	b.type = type
	b.mini = mini_b
	b.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5, 199.0)
	m.add_child(b)
	EventBus.boss_spawned.emit(b)
	return b


func _comm(m: Node) -> BossComm:
	return m.get_node_or_null(^"BossComm") as BossComm if m != null and is_instance_valid(m) else null


func _drop_boss(m: Node) -> void:
	for b in get_tree().get_nodes_in_group(&"bosses"):
		b.queue_free()
	var c := _comm(m)
	if c != null:
		c._end_line()
	await _frames(2)


func _win_text(c: BossComm) -> Array:
	return [c._name_label.text, c._line_label.text]


# ---------------------------------------------------------------- tests

## Every boss sprite keeps its HEAD size on screen; hit_half and the collision box are HEAD's; the boss
## outline is thin (the art has its own), the enemies' outline unchanged.
func t_sizes_and_hitboxes() -> bool:
	GameState.current_level = 8
	var host := Node2D.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(host)
	for mini_b in [false, true]:
		for t in Boss.Type.values():
			var key: String = Boss.Type.keys()[t]
			var want: Array = (HEAD_MINI if mini_b else HEAD_SIZES)[key]
			var b := Boss.new()
			b.type = t
			b.mini = mini_b
			b.position = Vector2(400, -300)
			host.add_child(b)
			var side: Vector2 = b._sprite.texture.get_size() * b._sprite_base_scale
			var shape: RectangleShape2D = null
			for c in b.get_children():
				if c is CollisionShape2D:
					shape = c.shape as RectangleShape2D
			var tex_sq: bool = b._sprite.texture.get_width() == b._sprite.texture.get_height()
			_check(is_equal_approx(b.boss_size, want[0]) and absf(maxf(side.x, side.y) - float(want[1])) < 0.01 and tex_sq,
				"%s%s sprite on screen %.1f = boss_size %.1f (HEAD %.1f)" % [key, " mini" if mini_b else "", maxf(side.x, side.y), b.boss_size, want[1]])
			# the collision box is built before the Tortoise narrows hit_half (HEAD too); HitCheck reads hit_half
			var box: Vector2 = Vector2(b.boss_size * 0.425, b.boss_size * 0.375) if t == Boss.Type.BOSS2 else want[2]
			_check(b.hit_half.is_equal_approx(want[2]) and shape != null and shape.size.is_equal_approx(box * 2.0),
				"%s%s hit_half %s unchanged from HEAD" % [key, " mini" if mini_b else "", b.hit_half])
			b.free()
	host.free()
	var bo: float = float((Boss.cel_material(Boss.Type.BOSS1) as ShaderMaterial).get_shader_parameter(&"outline_px"))
	var en: Variant = Enemy.cel_material(0).get_shader_parameter(&"outline_px")
	_check(bo >= 0.0 and bo <= 1.0, "boss sprites: cel outline %.1f px (art has its own navy outline)" % bo)
	_check(en == null or float(en) == 2.5, "enemy sprites keep the shader's own outline (%s)" % str(en))
	return true


## The Tortoise shows the part sprites at the code's part positions and boxes, mirrored on the right; amber
## plate colour and target brackets stay; cracked art under half hull, broken turret art when destroyed.
func t_tortoise_part_sprites() -> bool:
	GameState.current_level = 8
	var host := Node2D.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(host)
	var b := Boss.new()
	b.type = Boss.Type.BOSS2
	b.position = Vector2(400, 300)
	host.add_child(b)
	_check(b._parts.size() == 7, "tortoise has 7 parts")
	for spec in HEAD_PARTS:
		var p: BossPart = null
		for q in b._parts:
			if q.part_id == spec[0]:
				p = q
		if p == null:
			_check(false, "part %s exists" % spec[0])
			continue
		var r: Rect2 = p.painted_rect()
		var plate: bool = p.kind == BossPart.Kind.PLATE
		var body: float = (r.size.x if plate else r.size.y) * BossPart.SPRITE_FILL
		var box: float = 2.0 * (p.hit_half.x if plate else p.hit_half.y)
		_check(p.position.is_equal_approx(spec[1]) and p.hit_half.is_equal_approx(spec[2]), "%s box unchanged %s %s" % [spec[0], p.position, p.hit_half])
		_check(p.painted_texture() != null and r.get_center().is_equal_approx(Vector2.ZERO) and absf(body - box) < 0.01,
			"%s painted on its box (centre %s, body %.1f = box %.1f)" % [spec[0], r.get_center(), body, box])
		_check(p.sprite_flip == (spec[1].x > 0.0), "%s mirrored only on the right" % spec[0])
		if plate:
			_check(p.color.is_equal_approx(Color(0.82, 0.50, 0.16)) and p.shields_core, "%s keeps the amber target colour and the shell rule" % spec[0])
	var pl: BossPart = b._parts[0]
	var tu: BossPart = b._parts[3]
	var t0: Texture2D = pl.painted_texture()
	pl.hp = int(pl.max_hp * 0.4)
	_check(pl.painted_texture() == pl.sprite_damaged_tex and pl.painted_texture() != t0, "plate under half hull shows the cracked plate")
	tu.alive = false
	_check(tu.painted_texture() == tu.sprite_broken_tex and tu.sprite_broken_tex != null, "broken turret shows the broken turret art")
	pl.alive = false
	_check(pl.painted_texture() == null, "a broken plate falls back to the scorched wreck")
	host.free()
	return true


## Each boss type: after the name card has gone, its own driver, name and line 1, taunt face.
func t_each_driver_entrance() -> bool:
	var m := await _start(8)
	for t in TYPES:
		_quiet()
		m.boss_feel_log.clear()
		var b := _boss(m, t)
		var cc: Array = [null]
		var card_seen := [false]
		var card_when_shown := [true]
		var got: bool = await _until(func() -> bool:
			cc[0] = _comm(m)
			var c: BossComm = cc[0]
			if m._hud_root.find_child("BossNameCard", true, false) != null:
				card_seen[0] = true
			if c != null and c.current_slot() == 1:
				card_when_shown[0] = m._hud_root.find_child("BossNameCard", true, false) != null
				return true
			return false, 6.0)
		var c: BossComm = cc[0]
		var drv: String = BossComm.DRIVER_FOR[t]
		var key: String = Boss.Type.keys()[t]
		if not got:
			_check(false, "%s: entrance line shown" % key)
			b.queue_free()
			continue
		var w: Control = c.window()
		_check(card_seen[0] and not card_when_shown[0] and m.boss_feel_log.has("name"), "%s: line 1 comes after the name card cleared" % key)
		_check(w.visible and String(w.get_meta(&"driver")) == drv and int(w.get_meta(&"slot")) == 1 and String(w.get_meta(&"mood")) == "taunt",
			"%s: window shows driver %s, line 1, taunt face" % [key, drv])
		_check(_win_text(c) == [tr(String(BossComm.DRIVER_NAME[drv])), tr(BossComm.LINES[drv][0])], "%s: name tag and caption" % key, str(_win_text(c)))
		var pic: TextureRect = w.find_child("Picture", true, false) as TextureRect
		_check(pic != null and pic.texture != null and pic.texture.resource_path.ends_with("boss_%s_taunt.png" % drv.to_lower()), "%s: driver portrait" % key)
		b.queue_free()
		c._end_line()
		await _frames(2)
	return true


func _fight(m: Node, t: int, mini_b: bool = false) -> Array:
	_quiet()
	var b := _boss(m, t, mini_b)
	await _until(func() -> bool: return _comm(m) != null and _comm(m).current_slot() == 1, 6.0)
	var c := _comm(m)
	return [b, c]


## Phase line at the first phase change; a hit line at most every 12 s, never over another line; taunts 2 and 5
## once each after 10 s without a line.
func t_phase_hit_taunts() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS3)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	# a hit while line 1 is up: no hit line
	b.take_damage(30)
	await _frames(2)
	_check(c.current_slot() == 1, "a hit never talks over another line")
	c._end_line()
	await _frames(1)
	b.take_damage(30)
	await _frames(2)
	_check(c.current_slot() == 3 and String(c.window().get_meta(&"mood")) == "hit", "a hit: line 3 with the hit face")
	c._end_line()
	b.take_damage(30)
	await _frames(2)
	_check(c.current_slot() == 0, "no second hit line inside 12 s")
	c._clock += 12.1
	c._last_line_end = c._clock
	b.take_damage(30)
	await _frames(2)
	_check(c.current_slot() == 3, "a hit line again after 12 s")
	c._end_line()
	# taunts
	c._clock += 10.1
	await _frames(2)
	_check(c.current_slot() == 2, "quiet 10 s: taunt line 2")
	c._end_line()
	c._clock += 5.0
	await _frames(2)
	_check(c.current_slot() == 0, "no taunt before 10 s of quiet")
	c._clock += 5.2
	await _frames(2)
	_check(c.current_slot() == 5, "next quiet stretch: taunt line 5")
	c._end_line()
	c._clock += 10.5
	c._hit_ready_at = c._clock + 99.0
	await _frames(2)
	_check(c.current_slot() == 0, "each taunt only once")
	# phase
	b.hp = int(b.max_hp * 0.6)
	await _frames(3)
	_check(c.current_slot() == 4 and c.window().get_meta(&"driver") == "MIMI", "first phase change: line 4", str(c.comm_log))
	c._end_line()
	b.hp = int(b.max_hp * 0.2)
	c._hit_ready_at = c._clock + 99.0
	await _frames(3)
	_check(c.current_slot() == 0, "the second phase change says nothing more")
	await _drop_boss(m)
	return true


## One window, one line; phase replaces a taunt; a taunt never replaces line 1; defeat replaces everything.
func t_one_line_priority() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS1)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	_check(not c.say(2) and c.current_slot() == 1, "a taunt never replaces the entrance line")
	c._end_line()
	_check(c.say(5) and c.current_slot() == 5, "taunt shown")
	b.hp = int(b.max_hp * 0.6)
	await _frames(3)
	_check(c.current_slot() == 4, "the phase line replaces a taunt")
	_check(not c.say(6) and c.current_slot() == 4, "an equal priority line waits its turn (dropped)")
	var wins := 0
	for n in m.find_children("BossCommWindow", "", true, false):
		wins += 1
	_check(wins == 1, "only one comm window exists (%d)" % wins)
	b.take_damage(b.max_hp * 50)
	await _frames(2)
	_check(c.current_slot() == 7, "defeat replaces the phase line")
	await _wait(1.8)
	await _drop_boss(m)
	return true


## The player loses a life during the fight: line 6.
func t_life_lost_line() -> bool:
	var m := await _start(8, 3)
	var bc: Array = await _fight(m, Boss.Type.ARCHON)
	var c: BossComm = bc[1]
	c._end_line()
	var lives0: int = GameState.lives
	EventBus.player_died.emit()
	await _frames(2)
	_check(c.current_slot() == 6 and String(c.window().get_meta(&"driver")) == "ARCHON", "life lost: line 6", str(c.comm_log))
	_check(GameState.lives == lives0 - 1, "the life itself is the game's (one life gone, as before)")
	await _wait(2.8)   # the death sequence reloads the sector
	return true


## Defeat: line 7, defeated face, the bubble gag floats up and frees itself; reward and score as the game pays.
func t_defeat_line_and_gag() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS4)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	var at: Vector2 = b.get_global_transform_with_canvas().origin
	var score0: int = GameState.run_score
	var reward: int = b.reward
	b.take_damage(b.max_hp * 50)
	await _frames(2)
	var w := c.window()
	var pic: TextureRect = w.find_child("Picture", true, false) as TextureRect
	_check(c.current_slot() == 7 and String(w.get_meta(&"mood")) == "defeated" and pic.texture.resource_path.ends_with("boss_lumi_defeated.png"),
		"defeat: line 7 with the defeated portrait")
	_check(c._line_label.text == tr(BossComm.LINES["LUMI"][6]), "defeat caption")
	var bubble: Control = c.holder().find_child("BossDefeatBubble", true, false) as Control
	_check(bubble != null, "bubble gag node appears")
	_check(GameState.run_score == score0 + reward, "score paid exactly the boss reward (%d)" % reward)
	if bubble != null:
		var wr: WeakRef = weakref(bubble)
		var y0: float = bubble.position.y + bubble.size.y * 0.5
		_check(absf(y0 - at.y) < 40.0, "bubble starts at the wreck (%.0f vs %.0f)" % [y0, at.y])
		_check(bubble.mouse_filter == Control.MOUSE_FILTER_IGNORE and bubble.find_children("*", "CollisionObject2D", true, false).is_empty(), "bubble takes no touch and has no collision")
		await _wait(0.75)
		_check(wr.get_ref() != null and (wr.get_ref() as Control).position.y < y0 - 100.0, "bubble floats up")
		await _wait(1.0)
		_check(wr.get_ref() == null, "bubble freed itself after about 1.5 s")
	_check(c.current_slot() == 7, "a real defeat keeps its line after the boss is gone")
	await _drop_boss(m)
	return true


## Mini-bosses: entrance and defeat only (no phase, hit, taunt or life lines).
func t_mini_entrance_defeat_only() -> bool:
	var m := await _start(10)
	var bc: Array = await _fight(m, Boss.Type.BOSS2, true)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	_check(c != null and c.current_slot() == 1 and String(c.window().get_meta(&"driver")) == "BOLO", "mini-boss: entrance line")
	c._end_line()
	c.comm_log.clear()
	b.hp = int(b.max_hp * 0.5)
	for p in b._parts:
		p.destroy(true)
	b.take_damage(40)
	await _frames(3)
	c._clock += 30.0
	await _frames(3)
	c._on_player_died()
	await _frames(2)
	_check(c.comm_log.is_empty() and c.current_slot() == 0, "mini-boss: no phase, hit, taunt or life line", str(c.comm_log))
	b.take_damage(b.max_hp * 50)
	await _frames(2)
	_check(c.comm_log == ["BOLO:7"], "mini-boss: defeat line", str(c.comm_log))
	await _wait(1.8)
	await _drop_boss(m)
	return true


## Missing clip = caption only for 2.5 s, no sound; language folder then English; mute and pause keep it
## silent; reduce motion = the window just appears.
func t_clip_missing_mute_pause_motion() -> bool:
	_check(BossComm.voice_path("ZUZU", 1, "zz_test") == "res://assets/audio/boss_lines/en/zuzu_1.mp3", "missing language clip: English fallback")
	_check(BossComm.voice_path("ZUZU", 1, "he") == "res://assets/audio/boss_lines/en/zuzu_1.mp3", "Hebrew falls back to the English voice (English-only boss voices since 30/11)")
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS5)
	var c: BossComm = bc[1]
	c._end_line()
	var vp: AudioStreamPlayer = AudioManager.get("_voice_player")
	var vol0: float = AudioManager.get_sfx_volume()
	AudioManager.set_sfx_volume(0.8, false)		# a known volume, whatever the home's prefs held
	# clip present: plays, duration = clip + 0.6
	c.say(2)
	var clip: AudioStream = load("res://assets/audio/boss_lines/en/dusty_2.mp3")
	_check(c._cur_stream == clip and vp.stream == clip and absf(c._cur_until - c._clock - (clip.get_length() + 0.6)) < 0.05, "a clip plays and the line holds clip + 0.6 s")
	c._end_line()
	_check(vp.stream != clip or not vp.playing, "the clip stops with its line")
	# missing clip
	BossComm.voice_dir = "res://assets/audio/boss_lines_missing/"
	var ok := c.say(5)
	_check(ok and c.window().visible and c._line_label.text == tr(BossComm.LINES["DUSTY"][4]) and c._cur_stream == null and not bool(c.window().get_meta(&"clip"))
		and absf(c._cur_until - c._clock - 2.5) < 0.01, "missing clip: caption only for 2.5 s, no error")
	BossComm.voice_dir = "res://assets/audio/boss_lines/"
	c._end_line()
	# mute
	AudioManager.set_sfx_volume(0.0, false)
	c.say(6)
	_check(c._cur_stream == null and c.window().visible, "sound volume off: caption without sound")
	AudioManager.set_sfx_volume(0.8, false)
	c._end_line()
	# pause
	c.say(3)
	_check(c._cur_stream != null, "clip started")
	get_tree().paused = true
	await _frames(2)
	_check(not c.window().visible and (vp.stream != c._cur_stream or not vp.playing) and c.current_slot() == 0, "pause: the line and its voice stop")
	_check(not c.say(3) or c._cur_stream == null, "nothing plays while paused")
	get_tree().paused = false
	c._end_line()
	await _frames(1)
	# reduce motion
	SbKit.motion_override = 0.0
	c._hit_ready_at = 0.0
	c.say(4)
	var w := c.window()
	await _frames(2)
	_check(is_equal_approx(w.position.y, c._window_y) and w.modulate.a == 1.0 and w.get_meta(&"slot") == 4, "reduce motion: the window just appears (no slide)",
		"y %.1f / %.1f a %.2f slot %s log %s" % [w.position.y, c._window_y, w.modulate.a, str(w.get_meta(&"slot")), str(c.comm_log.slice(-4))])
	SbKit.motion_override = 1.0
	AudioManager.set_sfx_volume(vol0, false)
	await _drop_boss(m)
	return true


## A real touch at the window's centre reaches the ship (the window and all its children ignore touches).
func t_touch_passes_through() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS1)
	var c: BossComm = bc[1]
	await _wait(0.4)
	var w := c.window()
	var bad: Array = []
	for n in [w] + w.find_children("*", "Control", true, false):
		if (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			bad.append(n.name)
	_check(bad.is_empty(), "every node of the window ignores touches", str(bad))
	var p: Node = get_tree().get_first_node_in_group(&"player")
	var at: Vector2 = w.get_global_rect().get_center()
	var before: Vector2 = p._target_position
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = get_viewport().get_final_transform() * at
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await _frames(2)
	var steered: bool = p._is_dragging and p._target_position.distance_to(before) > 50.0
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.position = e.position
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await _frames(2)
	_check(steered, "a touch at the window centre steers the ship (%s -> %s)" % [before, p._target_position])
	await _drop_boss(m)
	return true


## Fairness: the window and the bubble draw UNDER every threat. An enemy shot, an enemy, a pickup and the
## ship placed inside the window rect come later in the same world canvas at the same or a higher z.
func t_draws_under_threats() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS3)
	var c: BossComm = bc[1]
	var w := c.window()
	await _wait(0.35)		# the slide-in is over
	var h: Node2D = c.holder()
	_check(h != null and h.get_parent() == m and h.get_canvas_layer_node() == null, "window lives in the world canvas, on no CanvasLayer")
	var mid: Vector2 = w.get_global_rect().get_center()
	var shot := EnemyBullet.new()
	shot.position = mid
	shot.direction = Vector2.DOWN
	m.add_child(shot)		# where Boss._spawn_bullet_at puts its shots
	var foe := Enemy.new()
	foe.position = mid
	m.add_child(foe)
	var pk := Pickup.new()
	pk.type = Pickup.Type.MONEY
	pk.position = mid
	m.add_child(pk)
	await _frames(1)
	var ship: Node = get_tree().get_first_node_in_group(&"player")
	for n in [shot, foe, pk, ship, bc[0]]:
		if n == null or not is_instance_valid(n):
			continue
		_check(_draws_over(n as CanvasItem, h), "%s draws over the comm window (z %d vs %d, later in the tree)" % [n.get_class() if n.get_script() == null else String((n.get_script() as Script).resource_path.get_file()), _z(n as CanvasItem), _z(h)])
	_check(w.get_global_rect().has_point(mid), "the test shot sits inside the window rect")
	var sb := w.get_theme_stylebox(&"panel") as StyleBoxFlat
	_check(sb != null and sb.bg_color.a <= 0.6, "window backing is see-through (alpha %.2f)" % (sb.bg_color.a if sb != null else 1.0))
	var vp_h: float = m.get_viewport().get_visible_rect().size.y
	_check(w.size.y <= vp_h * 0.12, "window %.0f px tall, at most 12%% of the screen (%.0f)" % [w.size.y, vp_h * 0.12])
	var lab: Control = bc[0]._hp_label
	_check(w.position.y >= lab.position.y + lab.size.y and w.position.y - (lab.position.y + lab.size.y) <= 36.0 + SbTheme.SPACE_XS + 1.0,
		"window sits directly under the boss name line (gap %.0f px)" % (w.position.y - (lab.position.y + lab.size.y)))
	for n in [shot, foe, pk]:
		if is_instance_valid(n):
			n.queue_free()
	await _drop_boss(m)
	return true


func _z(n: CanvasItem) -> int:
	var z: int = 0
	var p: Node = n
	while p != null and p is CanvasItem:
		z += (p as CanvasItem).z_index
		if not (p as CanvasItem).z_as_relative:
			break
		p = p.get_parent()
	return z


## True when `n` is drawn after `under`: higher z, or the same z and later in the tree (same canvas).
func _draws_over(n: CanvasItem, under: CanvasItem) -> bool:
	if n.get_canvas() != under.get_canvas():
		return false
	var zn: int = _z(n)
	var zu: int = _z(under)
	return zn > zu or (zn == zu and n.is_greater_than(under))


## The tracked boss leaves without a defeat (despawn, co-op end): line and voice end, tracking stops.
## A new boss while the old one lives: the old one's signals are cut and its defeat says nothing.
func t_lost_boss_and_retrack() -> bool:
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS4)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	AudioManager.set_sfx_volume(0.8, false)
	c._end_line()
	c.say(2)
	var vp: AudioStreamPlayer = AudioManager.get("_voice_player")
	var st: AudioStream = c._cur_stream
	b.queue_free()		# a network despawn: no defeated signal
	await _frames(2)
	_check(c.current_slot() == 0 and not c.window().visible and c._boss == null, "boss gone without a defeat: the line ends and tracking stops")
	_check(st != null and (vp.stream != st or not vp.playing), "its voice stops")
	c._clock += 30.0
	await _frames(3)
	_check(c.current_slot() == 0, "nothing more is said after the boss is gone")
	# re-track while the old boss lives
	var a := _boss(m, Boss.Type.BOSS1)
	await _until(func() -> bool: return c.current_slot() == 1, 6.0)
	c._end_line()
	var nb := _boss(m, Boss.Type.BOSS5)
	await _frames(2)
	_check(not a.defeated.is_connected(c._on_defeated) and not a.arrived.is_connected(c._on_arrived), "the old boss's signals are cut when a new boss is tracked")
	c.comm_log.clear()
	a.take_damage(a.max_hp * 50)
	await _frames(2)
	_check(not c.comm_log.has("ZUZU:7") and c._boss == nb, "a defeat of a boss no longer followed says nothing", str(c.comm_log))
	await _wait(1.8)
	await _drop_boss(m)
	return true


## A life-lost line just before the first phase change: the phase line still comes once it ends.
func t_life_then_phase() -> bool:
	var m := await _start(8, 3)
	var bc: Array = await _fight(m, Boss.Type.BOSS5)
	var b: Boss = bc[0]
	var c: BossComm = bc[1]
	c._end_line()
	c._hit_ready_at = c._clock + 999.0
	c.say(6)
	b.hp = int(b.max_hp * 0.6)
	await _frames(3)
	_check(c.current_slot() == 6 and not c._phase_said, "phase line waits while the life-lost line is up")
	c._end_line()
	await _frames(2)
	_check(c.current_slot() == 4, "phase line comes when the life-lost line ends", str(c.comm_log))
	# a life lost while the phase line is up: queued, then shown
	c._pending_slot = 0
	c.comm_log.clear()
	c._on_player_died()
	_check(c._pending_slot == 6, "life-lost line under an equal line waits its turn")
	c._end_line()
	await _frames(2)
	_check(c.current_slot() == 6, "then it is shown", str(c.comm_log))
	await _drop_boss(m)
	return true


## Window never on the HUD rows, the pause button, the boss bar and name, the fire wheel, the torpedo button or
## the stick; inside the screen; caption >= SMALL, at most two lines, never clipped. 3 sizes x en de he ja,
## every boss, the longest slots, the boss at both ends of its bob and at both sides.
func t_layout_never_covers() -> bool:
	SbKit.motion_override = 0.0
	get_tree().change_scene_to_file(START)
	await _frames(4)
	get_tree().unload_current_scene()
	await _frames(4)
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			Lang.apply(code)
			GameState.begin_run(777)
			GameState.current_level = 8
			GameState.lives = 3
			GameState.has_active_run = true
			GameState.pending_warp_entry = false
			GameState.resume_pending = false
			var m: Node = load(MAIN).instantiate()
			vp.add_child(m)
			await _frames(4)
			for c in m.get_children():
				if c is MobileControls and not c.visible:
					c.force_visible = true
					c._ready()
			if m._spawner != null:
				m._spawner.set_process(false)
			m._drop_level_banner()
			await _frames(3)
			var problems: Array = []
			var checked := 0
			var drafts: Dictionary = {}
			var dpath := "res://docs/art/bosses/lines/%s.json" % code
			if code != "en" and FileAccess.file_exists(dpath):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dpath))
				if parsed is Dictionary:
					drafts = parsed
			for t in TYPES:
				var b := Boss.new()
				b.type = t
				b.position = Vector2(vp.size.x * 0.5, 200.0)
				m.add_child(b)
				EventBus.boss_spawned.emit(b)
				b.set_process(false)
				b._entry_done = true
				b._on_arrived()
				b.arrive_t = 99.0
				b.bar_fill = 1.0
				b._set_bar_visible(true)
				b._hp_label.visible = true
				var c := _comm(m)
				for slot in [1, 4, 7]:
					c._end_line()
					c.say(slot, BossComm.DRIVER_FOR[t])
					# translations are not built yet: measure the draft line files (docs/art/bosses/lines/<code>.json)
					# where one exists, so German length and Japanese wrapping are what the fit check sees
					if drafts.has(String(BossComm.DRIVER_FOR[t])):
						SbKit.set_text(c._line_label, String(drafts[BossComm.DRIVER_FOR[t]][slot - 1]))
					await _frames(2)
					for bx in [b.boss_size * 0.5 + 20.0, vp.size.x * 0.5, vp.size.x - b.boss_size * 0.5 - 20.0]:
						for by in [b._target_y - 18.0, b._target_y + 18.0]:
							b.position = Vector2(bx, by)
							b._update_hp_bar()
							c._place_window(true)
							await _frames(1)
							checked += 1
							var why := _layout_problem(m, b, c, vp)
							if why != "":
								problems.append("%s %s %s slot %d: %s" % [size_name, code, Boss.Type.keys()[t], slot, why])
				b.free()
				c._end_line()
			_check(problems.is_empty() and checked == 8 * 3 * 6, "%s %s: window clear of HUD, bar and controls, caption fits (%d placements%s)" % [size_name, code, checked, ", draft lines" if not drafts.is_empty() else ""],
				"; ".join(PackedStringArray(problems.slice(0, 3))))
			m.free()
			await _frames(2)
		vp.free()
	SbKit.fake_insets = null
	SbKit.motion_override = 1.0
	Lang.apply("en")
	return true


func _layout_problem(m: Node, b: Boss, c: BossComm, vp: SubViewport) -> String:
	var w: Control = c.window()
	if not w.visible:
		return "window hidden"
	var r: Rect2 = w.get_global_rect()
	if not Rect2(Vector2.ZERO, Vector2(vp.size)).grow(0.5).encloses(r):
		return "off screen %s" % r
	var avoid := {}
	for key in ["_hud_left", "_hud_right"]:
		var col: Control = m.get(key)
		if col != null and col.is_visible_in_tree():
			for ch in col.get_children():
				if ch is Control and (ch as Control).is_visible_in_tree():
					avoid[String(ch.name)] = (ch as Control).get_global_rect()
	for n in [b._hp_frame, b._hp_bar_bg, b._hp_label]:
		if n != null and n.visible:
			avoid["boss " + String(n.name)] = Rect2(n.position, n.size)
	var mc: MobileControls = m._touch_layer()
	if mc == null:
		return "no touch layer"
	for n in [mc._pad, mc._torpedo_btn, mc._pause_btn, mc._joystick]:
		if n != null and is_instance_valid(n) and n.is_visible_in_tree():
			avoid["control " + String(n.name)] = n.get_global_rect()
	if not avoid.has("control FIRE_WHEEL") and mc._pad == null:
		return "no fire wheel found"
	for k in avoid:
		if r.intersects(avoid[k] as Rect2):
			return "covers %s %s (window %s)" % [k, avoid[k], r]
	for l in [c._name_label, c._line_label]:
		if l.get_theme_font_size(&"font_size") < SbTheme.SMALL:
			return "%s font %d < SMALL" % [l.name, l.get_theme_font_size(&"font_size")]
		var why := SbKit.overflow_reason(l)
		if why != "":
			return "%s %s" % [l.name, why]
		if not w.get_global_rect().grow(1.0).encloses(l.get_global_rect()):
			return "%s outside the window" % l.name
	if r.size.y > vp.size.y * 0.12:
		return "window %.0f tall > 12%% of %d (name %s %d lines, caption %s %d lines)" % [r.size.y, vp.size.y, c._name_label.size, c._name_label.get_line_count(), c._line_label.size, c._line_label.get_line_count()]
	var sb := w.get_theme_stylebox(&"panel") as StyleBoxFlat
	if sb == null or sb.bg_color.a > 0.6:
		return "backing not see-through"
	if c._line_label.get_line_count() > 2:
		return "caption %d lines" % c._line_label.get_line_count()
	if c._name_label.get_line_count() > 1:
		return "name %d lines" % c._name_label.get_line_count()
	return ""


## The same seeded boss sector 8 (Main scene, fixed frame time, child processes) gives the same boss HP
## timeline, shots, kill, drops, score and GameRng with the comm window on and off.
func t_seeded_on_off() -> bool:
	var runs := {}
	var lines_said := {}
	var randf_end := {}
	for mode in ["on", "off"]:
		var home := OS.get_user_data_dir().path_join("q_boss_talk_home_%s_%d" % [mode, Time.get_ticks_usec()])
		DirAccess.make_dir_recursive_absolute(home)
		var out := home.path_join("boss_s8.txt")
		var args := PackedStringArray(["HOME=" + home, OS.get_executable_path(), "--headless", "--fixed-fps", "60",
			"--path", ProjectSettings.globalize_path("res://"), "res://scenes/tools/quality/QBossSeq.tscn", "--",
			"--boss_seq_out=" + out, "--boss_seq_sector=8", "--boss_comm_trace"])
		if mode == "off":
			args.append("--boss_comm=off")
		var outp: Array = []
		OS.execute("/usr/bin/env", args, outp, true)
		var said := 0
		for chunk in outp:
			said += String(chunk).count("BOSSCOMM ")
		lines_said[mode] = said
		runs[mode] = _solid(out)
		randf_end[mode] = _line_starting(out, "~ end randf")
	var on: PackedStringArray = runs["on"]
	var off: PackedStringArray = runs["off"]
	var diff := ""
	for i in maxi(on.size(), off.size()):
		var a: String = on[i] if i < on.size() else "<none>"
		var z: String = off[i] if i < off.size() else "<none>"
		if a != z:
			diff = "line %d: on '%s' off '%s'" % [i, a, z]
			break
	var kill := false
	for l in on:
		if l.contains("boss killed"):
			kill = true
	_check(on.size() > 30 and kill and diff == "", "seeded sector 8: boss hp timeline, shots, kill, drops, score, GameRng equal with the comm window on and off (%d lines)" % on.size(), diff)
	_check(int(lines_said["on"]) >= 2 and int(lines_said["off"]) == 0, "the enabled run really talked (%d lines), the disabled one did not (%d)" % [lines_said["on"], lines_said["off"]])
	# The recorder's "~ end randf" line differs between two runs of the SAME code (fodder fire jitter reads
	# wall-clock checks: measured 28/11, off/off 402214 vs 204169, on/on 961937 vs 767051, every solid line
	# equal), so it cannot be compared across runs. Instead: every comm call, run in this process between a
	# seed and a draw, leaves the global generator and GameRng exactly where they were.
	var m := await _start(8)
	var bc: Array = await _fight(m, Boss.Type.BOSS2)
	var c: BossComm = bc[1]
	var b: Boss = bc[0]
	seed(4242)
	var want: float = randf()
	seed(4242)
	var gstate: Variant = (GameRng.get("_rng") as RandomNumberGenerator).state
	for slot in [2, 3, 4, 5, 6]:
		c._end_line()
		c.say(slot)
		c._place_window(true)
	c._watch_boss()
	c._defeat_gag("BOLO", b.global_position)
	c.say(7, "BOLO")
	var got: float = randf()
	var gstate2: Variant = (GameRng.get("_rng") as RandomNumberGenerator).state
	_check(got == want and gstate == gstate2, "comm calls draw nothing from the global generator or GameRng (%f == %f)" % [got, want])
	_check(String(randf_end["on"]).begins_with("~ end randf") and String(randf_end["off"]).begins_with("~ end randf"), "both runs reached the end (%s / %s; not comparable, see above)" % [randf_end["on"], randf_end["off"]])
	await _wait(1.7)
	await _drop_boss(m)
	return true


func _line_starting(path: String, head: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	for l in FileAccess.get_file_as_string(path).split("\n"):
		if l.begins_with(head):
			return l
	return ""


func _solid(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not FileAccess.file_exists(path):
		return out
	for l in FileAccess.get_file_as_string(path).split("\n"):
		if l != "" and not l.begins_with("~"):
			out.append(l)
	return out
