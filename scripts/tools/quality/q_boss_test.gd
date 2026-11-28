extends Node

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
## Boss feel pass test (scenes/tools/QBossTest.tscn, 27/11/2026). Display, feel and sound only, so every
## check is about what the player sees and hears and that the game itself is untouched: the warning comes
## before the spawn and the spawn time does not move, the bar never shows more than the real hp, the first
## volley keeps its time, a co-op puppet boss fires its arrival and phase moments once each, the boss music
## state machine (main -> intro -> fight -> enraged -> defeated -> main, and back to main on death, restart,
## quit to menu), mini and escort bosses keep the main track, hit-sound rate limits, the reduce-motion path,
## the global random generator is never touched by the new code, and no new label is clipped in en, de, he,
## ja at 750x1334, 1290x2796 and 2048x2732.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QBossTest.tscn [-- --only=t_a,t_b]

const MAIN := "res://scenes/main/Main.tscn"
const START := "res://scenes/main/StartScreen.tscn"
const PREFS := "user://q_boss_test_prefs.cfg"
const HEAD_SEQ := "res://docs/quality/after/boss/seq_head_s4.txt"
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const DT: float = 1.0 / 60.0

var runner := false
var passed := 0
var failed := 0
var _backups: Dictionary = {}
var _only: PackedStringArray = []


func _ready() -> void:
	if runner:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_run.call_deferred()
		return
	var r: Node = (get_script() as GDScript).new()
	r.set("runner", true)
	r.name = "QBossTestRunner"
	get_tree().root.add_child.call_deferred(r)


func _run() -> void:
	_test_state.capture()
	GameState.sector_deaths = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.trim_prefix("--only=").split(",")
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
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
	for t in ["t_global_rng_untouched", "t_hit_rate_limits", "t_bar_never_above_real", "t_first_volley_time",
			"t_reduce_motion", "t_puppet_events_once", "t_mini_and_escort_keep_main", "t_warning_and_full_fight",
			"t_abort_paths", "t_missing_audio_tolerated", "t_name_card_timeline", "t_no_clipping"]:
		if not _only.is_empty() and not _only.has(t):
			continue
		print("-- ", t)
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	Engine.time_scale = 1.0
	AudioManager.boss_music_abort()
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	_wipe_prefs()
	_test_state.restore()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _wipe_prefs() -> void:
	for f in [PREFS, PREFS + ".tmp"]:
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


func _start(level: int, spawner_on: bool = false, lives: int = 3) -> Node:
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
	if m._spawner != null and not spawner_on:
		m._spawner.set_process(false)
	_guard_ship()
	await _frames(2)
	return m


func _guard_ship() -> void:
	var p := get_tree().get_first_node_in_group(&"player")
	if p != null:
		p.set_deferred("monitoring", false)
		p.set_deferred("monitorable", false)
		p.hp = p.max_hp


func _quiet(m: Node) -> void:
	if m != null and m._spawner != null:
		m._spawner.set_process(false)
	for g in [&"enemies", &"enemy_bullets", &"bosses"]:
		for n in get_tree().get_nodes_in_group(g):
			if not (n is Boss) and not (n is BossPart):
				n.queue_free()


func _boss(m: Node, type: int, emit: bool = true, mini_b: bool = false, puppet: bool = false) -> Boss:
	var b := Boss.new()
	b.type = type
	b.mini = mini_b
	b.net_puppet = puppet
	if puppet:
		b.net_id = 900
		b.net_max_hp = 900
	b.position = Vector2(m.get_viewport().get_visible_rect().size.x * 0.5, -120.0)
	m.add_child(b)
	if emit:
		EventBus.boss_spawned.emit(b)
	return b


func _count(log: Array, what: String) -> int:
	var n := 0
	for x in log:
		if str(x) == what:
			n += 1
	return n


## Pushes a solo boss to the end of its slide by its own movement (the test only steps time).
func _arrive(b: Boss) -> void:
	b.position.y = b._target_y - 1.0
	await _until(func() -> bool: return b.shown_arrived, 2.0)


# ================================================================ tests

## The new code never draws from the global generator (drops, coin values and fire jitter use it) or GameRng.
func t_global_rng_untouched() -> bool:
	var m := await _start(4)
	_quiet(m)
	var b := _boss(m, Boss.Type.BOSS1, false)
	b.set_process(false)
	m.set_process(false)
	await _frames(2)
	var rng_state_before: int = GameRng._rng.state
	seed(4242)
	# everything the boss show does, called straight
	m._feel_boss_warning(3.0)
	m._feel_boss_step()
	b._on_arrived()
	m._feel_boss_name_card("HORNET QUEEN", b)
	m._feel_boss_shake(12.0, 0.5)
	m._feel_boss_shake_tick(DT)
	m._feel_boss_phase(b, 1)
	m._feel_boss_phase(b, 2)
	Juice.boss_ring(m, Vector2(300, 300), 200.0, Color.RED)
	Juice.boss_dust(m, Rect2(0, 0, 816, 600), Color.WHITE, RandomNumberGenerator.new())
	b._update_feel(DT)
	b._update_hp_bar()
	b._feel_tint()
	AudioManager.play_boss_hit()
	AudioManager.play_boss_block()
	AudioManager.play_boss_part_hit()
	for n in AudioManager.boss_event_names():
		AudioManager.boss_event(n)
	b._feel_death()
	m._feel_boss_defeated_card()
	m._feel_boss_abort()
	var got: float = randf()
	seed(4242)
	var want_g: float = randf()
	_check(is_equal_approx(got, want_g), "boss show draws nothing from the global random generator", "%f vs %f" % [got, want_g])
	_check(GameRng._rng.state == rng_state_before, "boss show draws nothing from GameRng")
	m.set_process(true)
	b.queue_free()
	AudioManager.boss_music_abort()
	return true


## Hit ticks, shell tunks and part pings are rate limited and low priority.
func t_hit_rate_limits() -> bool:
	AudioManager.reset_voices_for_test()
	var h0: int = AudioManager.boss_hits_played
	var k0: int = AudioManager.boss_blocks_played
	var p0: int = AudioManager.boss_part_hits_played
	for i in 21:
		AudioManager.play_boss_hit(100000 + i * 10)
		AudioManager.play_boss_block(100000 + i * 10)
		AudioManager.play_boss_part_hit(100000 + i * 10)
	_check(AudioManager.boss_hits_played - h0 == 3, "core hit tick at most once per 70 ms (3 of 21 calls over 200 ms)", str(AudioManager.boss_hits_played - h0))
	_check(AudioManager.boss_blocks_played - k0 == 3, "shell tunk at most once per 90 ms (3 of 21 calls over 200 ms)", str(AudioManager.boss_blocks_played - k0))
	_check(AudioManager.boss_part_hits_played - p0 == 3, "part ping at most once per 70 ms (3 of 21 calls over 200 ms)", str(AudioManager.boss_part_hits_played - p0))
	# a tick never takes a voice from a bigger sound
	AudioManager.reset_voices_for_test()
	var now: int = 200000
	for i in AudioManager.POOL_SIZES[AudioManager.POOL_IMPACT]:
		AudioManager.play_on(AudioManager._arcade_stream("explosion_medium_1"), 0.0, 1.0, AudioManager.POOL_IMPACT, AudioManager.PRIO_NORMAL, now)
	var dropped0: int = AudioManager.voices_dropped
	AudioManager.play_boss_hit(now + 1)
	_check(AudioManager.voices_dropped == dropped0 + 1, "a hit tick is dropped, not stealing an explosion's voice")
	# through the real boss: a beam-like burst of 30 hits in one frame plays one tick
	var m := await _start(8)
	_quiet(m)
	AudioManager.reset_voices_for_test()
	var b := _boss(m, Boss.Type.BOSS2, false)
	await _frames(2)
	k0 = AudioManager.boss_blocks_played
	p0 = AudioManager.boss_part_hits_played
	for i in 30:
		b.take_damage(1)
	_check(AudioManager.boss_blocks_played - k0 == 1, "30 shell hits in one frame: one tunk", str(AudioManager.boss_blocks_played - k0))
	var part: BossPart = b._parts[0]
	for i in 30:
		part.take_damage(1)
	_check(AudioManager.boss_part_hits_played - p0 == 1, "30 part hits in one frame: one ping", str(AudioManager.boss_part_hits_played - p0))
	b.queue_free()
	return true


## The bar counts up from empty as a DRAWN value and never shows more than the real hp; the white
## recent-damage strip holds, then catches up.
func t_bar_never_above_real() -> bool:
	var m := await _start(4)
	_quiet(m)
	var b := _boss(m, Boss.Type.BOSS1)
	_check(not b._hp_bar.visible and not b._hp_label.visible, "bar and name hidden during the slide")
	await _arrive(b)
	var hp0: int = b.hp
	var worst: float = 0.0
	var partial := false
	var hit1 := false
	var hit2 := false
	var trail_above_after_hit := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3200:
		await get_tree().process_frame
		# measured on what the bar drew this frame, before any test write below
		var real: float = b.bar_real_frac()
		var shown: float = b.bar_shown_frac()
		var w: float = b._hp_bar_width()
		worst = maxf(worst, shown - real)
		worst = maxf(worst, b._hp_bar.size.x / w - real)
		if b.bar_fill > 0.05 and b.bar_fill < 0.95:
			partial = true
		if hit2 and b.arrive_t < 2.1 and b.bar_trail > shown + 0.05:
			trail_above_after_hit = true
		# test writes on the game side: a big hit DURING the fill, another after it
		if b.arrive_t > 0.7 and not hit1:
			hit1 = true
			b.hp = int(b.max_hp * 0.25)
		if b.arrive_t > 1.75 and not hit2:
			hit2 = true
			b.hp = int(b.max_hp * 0.10)
	_check(worst <= 0.0005, "bar fill never shows more than the real hp", "worst %.4f" % worst)
	_check(partial, "bar fills from empty (a partly filled bar was drawn)")
	_check(is_equal_approx(b.bar_shown_frac(), b.bar_real_frac()) and absf(b._hp_bar.size.x - b._hp_bar_width() * 0.10) < 1.0, "after the fill the bar shows the real hp")
	_check(trail_above_after_hit, "white recent-damage strip holds above the fill after a big hit")
	_check(absf(b.bar_trail - b.bar_shown_frac()) < 0.01, "the strip catches up")
	_check(b.hp == int(b.max_hp * 0.10) and hp0 == b.max_hp, "bar code wrote no hp")
	_check(b._hp_label.visible and b._hp_label.get_theme_font_size(&"font_size") >= SbTheme.SMALL, "name under the bar at SbTheme.SMALL or bigger")
	_check(Boss.HP_BAR_H >= 18.0 and b._hp_frame.visible, "thicker framed bar")
	b.queue_free()
	return true


## Spawn -> first volley: slide 320 px at 130 px/s, then 1.5 s; same as HEAD (recorded seeded run).
func t_first_volley_time() -> bool:
	var m := await _start(4)
	_quiet(m)
	var host := Node2D.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	m.add_child(host)
	var b := Boss.new()
	b.type = Boss.Type.BOSS1
	b.position = Vector2(408, -120)
	host.add_child(b)
	EventBus.boss_spawned.emit(b)   # the whole show runs on Main
	var first := [-1]
	var arrive := [-1]
	var fr := [0]
	var on_add := func(n: Node) -> void:
		if n is EnemyBullet and bool(n.from_boss) and first[0] < 0:
			first[0] = fr[0]
	host.child_entered_tree.connect(on_add)
	while fr[0] < 400 and first[0] < 0:
		fr[0] += 1
		b._process(DT)
		if b.shown_arrived and arrive[0] < 0:
			arrive[0] = fr[0]
		await get_tree().process_frame
	var slide_frames: int = int(ceil(320.0 / 130.0 / DT))
	_check(absi(arrive[0] - slide_frames) <= 1, "arrival after the 2.46 s slide (%d frames)" % arrive[0])
	_check(absi(first[0] - arrive[0] - 90) <= 1, "first volley 1.5 s after arrival (%d frames)" % (first[0] - arrive[0]))
	var head_delta := -1
	if FileAccess.file_exists(HEAD_SEQ):
		var sp := -1
		var fv := -1
		for line in FileAccess.get_file_as_string(HEAD_SEQ).split("\n"):
			if line.contains(" boss spawn ") and sp < 0:
				sp = int(line.get_slice(" ", 0))
			elif line.ends_with("first boss volley") and fv < 0:
				fv = int(line.get_slice(" ", 0))
		head_delta = fv - sp
	_check(head_delta > 0 and absi(first[0] - head_delta) <= 1, "spawn to first volley equals HEAD's seeded run (%d vs %d frames)" % [first[0], head_delta])
	host.queue_free()
	AudioManager.boss_music_abort()
	return true


## Reduce-motion: no slide zoom, no ring or dust, the bar is full at once, the name card does not slam,
## shakes keep 25% (as _shake), the warning does not pulse.
func t_reduce_motion() -> bool:
	SbPrefs.set_reduce_motion(true)
	SbKit.motion_override = -1.0
	var m := await _start(4)
	_quiet(m)
	var b := _boss(m, Boss.Type.BOSS1)
	b.position.y = 40.0
	await _frames(3)
	_check(b._sprite.scale.is_equal_approx(b._sprite_base_scale), "reduce-motion: no zoom during the slide")
	_check(Juice.boss_ring(m, Vector2(100, 100), 100.0, Color.RED) == null and Juice.boss_dust(m, Rect2(0, 0, 100, 100), Color.RED, RandomNumberGenerator.new()) == null, "reduce-motion: no ring, no dust")
	await _arrive(b)
	await _until(func() -> bool: return b.arrive_t >= Boss.BAR_FILL_AT + 0.05, 2.0)
	_check(b.bar_fill == 1.0, "reduce-motion: bar is full at once (no count-up)")
	var card: Control = m._hud_root.find_child("BossNameCard", true, false)
	_check(card != null and card.scale == Vector2.ONE and card.modulate.a == 1.0, "reduce-motion: name card shows still, no slam")
	m._feel_boss_shake(12.0, 0.5)
	_check(is_equal_approx(m._boss_shake_amp, 12.0 * m.SHAKE_REDUCED), "reduce-motion: boss shake keeps 25%")
	m._feel_boss_warning(3.0)
	var w: Control = m._hud_root.find_child("BossWarning", true, false)
	_check(w != null and w.modulate.a == 1.0 and (w.find_child("BossShadow", true, false) as Control).size.y > 10.0, "reduce-motion: warning shows still")
	SbPrefs.set_reduce_motion(false)
	SbKit.motion_override = 1.0
	m._feel_boss_shake(12.0, 0.5)
	_check(is_equal_approx(m._boss_shake_amp, 12.0), "full motion: boss shake 12 (under the cap)")
	m._feel_boss_shake(40.0, 0.5)
	_check(m._boss_shake_amp <= m.SHAKE_CAP, "boss shake capped at SHAKE_CAP")
	Juice.effects_scale = 0.0
	m._boss_shake_amp = 0.0
	m._feel_boss_shake(12.0, 0.5)
	_check(m._boss_shake_amp == 0.0 and Juice.boss_ring(m, Vector2.ZERO, 10.0, Color.RED) == null, "effects off: no boss shake, no ring")
	Juice.effects_scale = 1.0
	b.queue_free()
	return true


## Co-op: a puppet boss spawned by NetClient tells the HUD (arrival once) and its display phase fires the
## phase moments once each; _phase and _fire_timer stay untouched.
func t_puppet_events_once() -> bool:
	var m := await _start(4)
	_quiet(m)
	m.boss_feel_log.clear()
	var nc := NetClient.new()
	nc.world = m
	nc._spawn(901, "boss", {"t": 0, "p": Vector2(408, -120), "mh": 900, "mi": false, "hs": 1.0, "nm": ""})
	var b: Boss = nc.puppets.get(901)
	_check(b != null and b.net_puppet, "NetClient spawned a puppet boss")
	_check(_count(m.boss_feel_log, "spawned") == 1, "puppet spawn reached Main (boss_spawned emitted once)")
	_check(AudioManager.boss_music_state == &"intro", "puppet headline boss starts the boss music", str(AudioManager.boss_music_state))
	var fire0: float = b._fire_timer
	while b.position.y < b._target_y:
		b.position.y = minf(b._target_y, b.position.y + 130.0 * DT * 3.0)
		await get_tree().process_frame
	await _frames(30)
	_check(_count(m.boss_feel_log, "arrived") == 1, "puppet arrival show once", str(m.boss_feel_log))
	b.hp = int(b.max_hp * 0.6)
	await _frames(20)
	b.hp = int(b.max_hp * 0.3)
	await _frames(20)
	b.hp = int(b.max_hp * 0.2)
	await _frames(20)
	_check(_count(m.boss_feel_log, "phase1") == 1 and _count(m.boss_feel_log, "phase2") == 1, "puppet phase 1 and 2 once each", str(m.boss_feel_log))
	_check(b._phase == 0 and b._fire_timer == fire0 and b.display_phase() == 2, "puppet _phase and _fire_timer untouched, display phase 2")
	_check(AudioManager.boss_music_state == &"enraged", "puppet enraged moves the music", str(AudioManager.boss_music_state))
	# rebuilt in place (reconnect SYNC): no second entrance show
	var n_arr: int = _count(m.boss_feel_log, "arrived")
	nc._spawn(902, "boss", {"t": 0, "p": Vector2(408, 200), "mh": 900})
	await _frames(10)
	_check(_count(m.boss_feel_log, "arrived") == n_arr and (nc.puppets.get(902) as Boss)._hp_bar.visible, "a puppet rebuilt mid-fight shows its bar at once, no second entrance")
	for id in [901, 902]:
		if is_instance_valid(nc.puppets.get(id)):
			nc.puppets.get(id).queue_free()
	await _frames(3)
	_check(AudioManager.boss_music_state == &"main", "puppet gone: main track back", str(AudioManager.boss_music_state))
	nc.free()
	return true


func t_mini_and_escort_keep_main() -> bool:
	var m := await _start(6)
	_quiet(m)
	AudioManager.boss_music_abort()
	var mb := _boss(m, Boss.Type.BOSS1, true, true)
	await _frames(2)
	_check(AudioManager.boss_music_state == &"main", "mini-boss keeps the main track")
	mb.queue_free()
	m = await _start(24)
	_quiet(m)
	var esc := _boss(m, Boss.Type.HERALD)
	await _frames(2)
	_check(AudioManager.boss_music_state == &"main", "finale escort (HERALD) keeps the main track")
	esc.queue_free()
	await _frames(2)
	var head := _boss(m, Boss.Type.FINAL)
	await _frames(2)
	_check(AudioManager.boss_music_state == &"intro", "finale headline boss gets the boss music", str(AudioManager.boss_music_state))
	head.queue_free()
	await _frames(3)
	return true


## Real sector 4: warning about 3 s before the spawner's boss time (time unchanged, never on the ship or
## the controls), footsteps, spawn, intro, arrival show, boss_a, phase 2 -> boss_b on a bar line,
## kill -> music cut, jingle, BOSS DEFEATED!, main track.
func t_warning_and_full_fight() -> bool:
	AudioManager.boss_music_abort()
	var m := await _start(4, true)
	var sp: EnemySpawner = m._spawner
	var dur: float = float(Levels.get_level(4).get("duration", 0.0))
	_check(is_equal_approx(sp._boss_spawn_time, dur * 0.35), "spawn time is the level's 35%% (%.2f s)" % sp._boss_spawn_time)
	var t_spawn: float = sp._boss_spawn_time
	sp._mission_time = t_spawn - 3.4
	var left_at_warn := [-1.0]
	var spawned_at := [-1.0]
	var on_sp := func(_b: Node) -> void:
		spawned_at[0] = sp.get_mission_time()
	EventBus.boss_spawned.connect(on_sp)
	var ok := await _until(func() -> bool:
		_guard_ship()
		if left_at_warn[0] < 0.0 and m.boss_feel_log.has("warning"):
			left_at_warn[0] = t_spawn - sp.get_mission_time()
		return spawned_at[0] >= 0.0, 6.0)
	EventBus.boss_spawned.disconnect(on_sp)
	_check(ok and left_at_warn[0] > 2.6 and left_at_warn[0] <= 3.0 + 0.02, "warning %.2f s before the spawn" % left_at_warn[0])
	_check(spawned_at[0] >= t_spawn and spawned_at[0] - t_spawn < 0.05 and is_equal_approx(sp._boss_spawn_time, t_spawn), "boss spawned on its unchanged time (%.3f vs %.3f)" % [spawned_at[0], t_spawn])
	_check(_count(m.boss_feel_log, "step") == Main_BOSS_STEPS(m), "footsteps on the beat (%d)" % _count(m.boss_feel_log, "step"))
	_check(m.boss_feel_log.find("warning") < m.boss_feel_log.find("spawned"), "warning comes before the spawn")
	# band placement, measured on a fresh band (the first one has faded)
	var p: Node2D = m._hud_player_node()
	for y_frac in [0.82, 0.35]:
		p.global_position.y = m.get_viewport().get_visible_rect().size.y * y_frac
		p._target_position = p.global_position
		m._feel_boss_warning(3.0)
		await _frames(2)
		var band: Control = m._boss_warning.find_child("BossWarningBand", true, false)
		var r: Rect2 = band.get_global_rect()
		var ship := Rect2(p.global_position - Vector2(70, 70), Vector2(140, 140))
		var hits_ctrl := false
		var mc: MobileControls = m._mobile_controls
		for c in [mc._pad, mc._torpedo_btn, mc._pause_btn, mc._joystick]:
			if c != null and is_instance_valid(c) and (c as Control).is_visible_in_tree() and (c as Control).get_global_rect().intersects(r):
				hits_ctrl = true
		_check(not r.intersects(ship) and not hits_ctrl and band.mouse_filter == Control.MOUSE_FILTER_IGNORE, "warning band clear of the ship (ship at %d%% height) and the controls, takes no taps" % int(y_frac * 100))
		m._feel_boss_warning_end()
	p.global_position.y = m.get_viewport().get_visible_rect().size.y * 0.82
	p._target_position = p.global_position
	var b: Boss = get_tree().get_first_node_in_group(&"bosses")
	_check(AudioManager.boss_music_state == &"intro", "boss_intro starts at the spawn", str(AudioManager.boss_music_state))
	_quiet(m)
	await _until(func() -> bool: return b.shown_arrived, 4.0)
	var arrive_ms := Time.get_ticks_msec()
	await _until(func() -> bool: return m.boss_feel_log.has("name"), 1.0)
	var name_ms := Time.get_ticks_msec() - arrive_ms
	_check(m.boss_feel_log.find("arrived") < m.boss_feel_log.find("name") and name_ms < 600, "roar first, then the name card (%d ms)" % name_ms)
	await _until(func() -> bool: return AudioManager.boss_music_state == &"fight", 3.0)
	_check(AudioManager.boss_music_state == &"fight" and AudioManager._music_player.stream.resource_path.ends_with("boss_a.mp3"), "boss_a after the 2-bar intro", str(AudioManager.boss_music_state))
	b.hp = int(b.max_hp * 0.30)
	await _until(func() -> bool: return AudioManager._boss_live_b, 3.0)
	var pos: float = AudioManager._music_player.get_playback_position()
	var bar: float = AudioManager.MUSIC_BAR_SEC
	var off: float = fposmod(pos - AudioManager.BOSS_FIRST_DOWNBEAT_SEC + AudioManager.LOOP_LEAD_SEC, bar)
	_check(AudioManager.boss_music_state == &"enraged" and AudioManager._music_player.stream.resource_path.ends_with("boss_b.mp3") and (off < 0.12 or off > bar - 0.02), "phase 2: boss_b on a bar line (%.3f s past the hand-over point)" % off)
	_check(m.boss_feel_log.has("phase2"), "enraged moment played")
	b.take_damage(b.max_hp * 10)
	await _frames(1)
	_check(AudioManager.boss_music_state == &"defeated", "kill: boss track cut", str(AudioManager.boss_music_state))
	await _until(func() -> bool: return AudioManager._boss_jingle_on, 2.5)
	_check(AudioManager._music_player.stream != null and AudioManager._music_player.stream.resource_path.ends_with("boss_defeated.wav"), "jingle after the explosion")
	await _until(func() -> bool: return m.boss_feel_log.has("defeated_card"), 1.0)
	_check(m._hud_root.find_child("BossDefeatedCard", true, false) != null, "BOSS DEFEATED! card")
	await _until(func() -> bool: return AudioManager.boss_music_state == &"main", 4.0)
	await _frames(2)
	_check(AudioManager.boss_music_state == &"main" and AudioManager._music_player.stream == AudioManager.BG_MUSIC and AudioManager._music_section == 0, "main track body back after the jingle")
	var lg: Array = AudioManager.boss_music_log.slice(AudioManager.boss_music_log.rfind(&"intro"))
	_check(lg == [&"intro", &"fight", &"enraged", &"defeated", &"main"], "music states in order", str(lg))
	return true


func Main_BOSS_STEPS(m: Node) -> int:
	return int(m.BOSS_STEPS)


## Player death, game over, restart (scene reload) and quit to menu while a boss lives: main track.
func t_abort_paths() -> bool:
	var m := await _start(4)
	_quiet(m)
	var b := _boss(m, Boss.Type.BOSS1)
	await _frames(2)
	_check(AudioManager.boss_music_state == &"intro", "boss music on")
	EventBus.player_died.emit()   # what Player does; Main's own handler and the boss show both hear it
	await _frames(2)
	_check(AudioManager.boss_music_state == &"main" and m.boss_feel_log.has("abort"), "player death: main track back at once")
	m = await _start(4, false, 1)
	_quiet(m)
	b = _boss(m, Boss.Type.BOSS1)
	await _frames(2)
	EventBus.player_died.emit()   # last life: game over
	await _frames(2)
	_check(AudioManager.boss_music_state == &"main", "game over: main track back")
	m = await _start(4)
	_quiet(m)
	b = _boss(m, Boss.Type.BOSS1)
	await _frames(2)
	get_tree().reload_current_scene()
	await _frames(6)
	_check(AudioManager.boss_music_state == &"main" and AudioManager._music_player.stream == AudioManager.BG_MUSIC, "sector restart (scene reload): main track back")
	m = await _start(4)
	_quiet(m)
	b = _boss(m, Boss.Type.BOSS1)
	await _frames(2)
	get_tree().change_scene_to_file(START)
	await _frames(6)
	_check(AudioManager.boss_music_state == &"main" and AudioManager._music_player.stream == AudioManager.BG_MUSIC, "quit to menu: main track back")
	return true


## Name card: slams in big under the boss, holds, then shrinks into the bar label, all before the first volley.
func t_name_card_timeline() -> bool:
	var m := await _start(4)
	_quiet(m)
	var b := _boss(m, Boss.Type.BOSS1)
	await _arrive(b)
	var big_hold := 0
	var max_scale := 0.0
	var end_t := -1.0
	var start_t := -1.0
	var card_y := []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
		var c: Control = m._hud_root.find_child("BossNameCard", true, false)
		if c == null or c.is_queued_for_deletion():
			if start_t >= 0.0 and end_t < 0.0:
				end_t = b.arrive_t
			continue
		if start_t < 0.0:
			start_t = b.arrive_t
		max_scale = maxf(max_scale, c.scale.x)
		if absf(c.scale.x - 1.0) < 0.02 and c.modulate.a > 0.95:
			big_hold += 1
			card_y.append(c.get_global_rect().get_center().y)
	print("   card from %.2f to %.2f s after arrival, max scale %.2f, %d frames held at full size" % [start_t, end_t, max_scale, big_hold])
	_check(start_t > 0.1 and start_t < 0.45 and max_scale > 1.3, "name card slams in (from %.2fx) just after the roar" % max_scale)
	_check(big_hold >= 30, "name card holds at full size (%d frames)" % big_hold)
	var by: float = b._hp_bar.global_position.y
	_check(not card_y.is_empty() and float(card_y[0]) > by, "name card sits under the boss bar while it holds")
	_check(end_t > 0.0 and end_t <= 1.5, "name card gone into the bar label before the first volley (%.2f s)" % end_t)
	b.queue_free()
	AudioManager.boss_music_abort()
	return true


## No boss track on disk: the boss keeps the main track and nothing errors.
func t_missing_audio_tolerated() -> bool:
	_check(AudioManager.boss_stream("res://assets/audio/music/no_such_boss.mp3") == null, "a missing boss file loads as null, no error")
	_check(not AudioManager.boss_event(&"no_such_boss_sound"), "unknown boss sound does nothing")
	var missing: Array = []
	for n in AudioManager.boss_event_names():
		if AudioManager.named_stream(n) == null:
			missing.append(n)
	for f in AudioManager.BOSS_HIT_FILES + AudioManager.BOSS_PART_FILES + ["boss_block"]:
		if AudioManager.boss_stream(AudioManager.BOSS_SFX_DIR + f + ".wav") == null:
			missing.append(f)
	for path in [AudioManager._PATH_BOSS_INTRO, AudioManager._PATH_BOSS_A, AudioManager._PATH_BOSS_B, AudioManager._PATH_BOSS_DEFEATED]:
		if AudioManager.boss_stream(path) == null:
			missing.append(path.get_file())
	_check(missing.is_empty(), "every boss sound and track is on disk and imported", str(missing))
	return true


## Warning band, every boss name card, the bar label (with SHELL n) and BOSS DEFEATED! in en, de, he, ja at
## the three canvases: nothing clipped, on screen, nothing over the touch controls.
func t_no_clipping() -> bool:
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
			await _frames(3)
			var bad: Array[String] = []
			var seen := [0]
			m._feel_boss_warning(3.0)
			await _frames(3)
			_scan(vp, m, bad, seen, "warning")
			m._feel_boss_warning_end()
			for t in Boss.Type.values():
				var probe := Boss.new()
				probe.type = t
				probe._configure()
				m._feel_boss_name_card(tr(probe.boss_name), null)
				probe.free()
				await _frames(2)
				_scan(vp, m, bad, seen, "name card %d" % t)
				for c in m._hud_root.find_children("BossNameCard", "", true, false):
					c.free()
			var b := Boss.new()
			b.type = Boss.Type.BOSS2
			b.position = Vector2(vp.size.x * 0.5, 200.0)
			m.add_child(b)
			b._on_arrived()
			b.arrive_t = 99.0
			b._set_bar_visible(true)
			b._hp_label.visible = true
			await _frames(4)
			_scan(vp, m, bad, seen, "bar label")
			b.free()
			m._feel_boss_defeated_card()
			await _frames(3)
			_scan(vp, m, bad, seen, "defeated card")
			m.queue_free()
			await _frames(3)
			_check(bad.is_empty() and seen[0] >= 12, "no boss text clipped or off screen, none on the controls: %s %s (%d labels)" % [size_name, code, seen[0]], "; ".join(PackedStringArray(bad.slice(0, 3))))
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	SbKit.motion_override = 1.0
	Lang.apply("en")
	return true


func _scan(vp: SubViewport, m: Node, bad: Array[String], seen: Array, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
	var mc: MobileControls = m._mobile_controls
	var controls: Array[Rect2] = []
	if mc != null and mc.visible:
		for c in [mc._pad, mc._torpedo_btn, mc._pause_btn, mc._joystick]:
			if c != null and is_instance_valid(c) and (c as Control).visible:
				controls.append((c as Control).get_global_rect())
	for n in vp.find_children("*", "Label", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or (mc != null and (mc.is_ancestor_of(c))):
			continue
		var nm := String(c.name)
		var parent_nm := String(c.get_parent().name) if c.get_parent() != null else ""
		var ours: bool = nm.begins_with("Boss") or parent_nm.begins_with("Boss") or c.get_parent() is Boss \
				or (c.get_parent() != null and c.get_parent().get_parent() != null and String(c.get_parent().get_parent().name).begins_with("Boss"))
		if not ours or (c as Label).text.strip_edges() == "":
			continue
		seen[0] += 1
		var why := SbKit.overflow_reason(c)
		if why != "":
			bad.append("%s %s: %s" % [where, c.name, why])
		var r := c.get_global_rect()
		if not screen.grow(1.0).encloses(r):
			bad.append("%s %s off screen %s" % [where, c.name, r])
		if c.get_theme_font_size(&"font_size") < SbTheme.SMALL:
			bad.append("%s %s font %d under SMALL" % [where, c.name, c.get_theme_font_size(&"font_size")])
		for cr in controls:
			if cr.intersects(r):
				bad.append("%s %s over a touch control" % [where, c.name])
