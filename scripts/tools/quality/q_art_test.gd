extends Node

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
## Art consistency round test (28/11/2026). The round is picture only, so this proves nothing else moved:
##  1. collision shapes, hit boxes and sprite sizes of every object the round touched (every enemy type, rocks,
##     the mega rock, every boss and its parts, every pickup, the co-op partner) equal a dump made on HEAD;
##  2. seeded runs equal HEAD line for line: rocks (q_rock_seq), every enemy type shot down with drops and
##     explosions (q_art_seq.gd record_enemy_seq), and the boss sectors 4 and 8 (q_boss_seq, run as child processes
##     with --fixed-fps 60; "~" lines are excluded, they differ between two runs of the same code);
##  3. background props never show over the HUD or the touch controls at 750x1334, 1290x2796, 2048x2732
##     (canvases with safe insets), are drawn through the dimming shader and at most 35% of the screen wide;
##  4. every shop card has a picture, from the cartoon icon set, and no player upgrade shows the orange ship;
##  5. every enemy and boss sprite uses the shared cel material; the blue enemies turn away from the hero hue;
##  6. the frame time measured with PerfProbe (docs/quality/after/artround/perf.txt) is within 0.2 ms of HEAD.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QArtTest.tscn
## Reference files are recorded on a copy of HEAD with q_art_seq.gd (QArtSeq.tscn), which uses the old API only.

const DIR := "res://docs/quality/after/artround/"
const SHAPES_HEAD := DIR + "shapes_head.txt"
const ENEMY_SEQ_HEAD := DIR + "seq_enemies_head.txt"
const ROCK_SEQ_HEAD := DIR + "seq_rocks_head.txt"
const BOSS_SEQ_HEAD := DIR + "seq_boss_s%d_head.txt"
const PERF_FILE := DIR + "perf.txt"
const RockSeq := preload("res://scripts/tools/quality/q_rock_seq.gd")
const ArtSeq := preload("res://scripts/tools/quality/q_art_seq.gd")
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}

var passed := 0
var failed := 0


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS  ", what)
	else:
		failed += 1
		print("FAIL  ", what, ("  [" + detail + "]") if detail != "" else "")


func _ready() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _head(path: String) -> PackedStringArray:
	if not FileAccess.file_exists(path):
		return PackedStringArray()
	return FileAccess.get_file_as_string(path).strip_edges().split("\n")


func _first_diff(a: PackedStringArray, b: PackedStringArray) -> String:
	for i in maxi(a.size(), b.size()):
		if i >= a.size() or i >= b.size() or a[i] != b[i]:
			return "line %d: %s | head: %s" % [i + 1, a[i] if i < a.size() else "-", b[i] if i < b.size() else "-"]
	return ""


func _run() -> void:
	_test_state.capture()
	GameState.sector_deaths = 0
	# leave no trace: the run save and the display prefs are put back at the end (other tests read them)
	var backups := {}
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		backups[f] = FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else null
	var prefs_path: String = SbPrefs.file_path
	SbPrefs.file_path = "user://q_art_test_prefs.cfg"
	SbPrefs.reread()
	# 1. shapes and sizes
	var seq: Node = ArtSeq.new()
	add_child(seq)
	var shapes: PackedStringArray = await seq.dump_shapes()
	var shead := _head(ProjectSettings.globalize_path(SHAPES_HEAD))
	var d := _first_diff(shapes, shead)
	_check(shead.size() > 60 and d == "", "collision shapes, hit boxes and sprite sizes equal HEAD (%d lines)" % shapes.size(), d)

	# 2a. rocks seeded run
	for n in get_tree().get_nodes_in_group(&"pickups"):
		n.free()
	await _frames(1)
	var rs: Node = RockSeq.new()
	add_child(rs)
	var rlines: PackedStringArray = await rs.record(rs)
	rs.queue_free()
	var rhead := _head(ProjectSettings.globalize_path(ROCK_SEQ_HEAD))
	d = _first_diff(rlines, rhead)
	_check(rhead.size() > 100 and d == "", "seeded rock run (deaths, drops, coins, score, both RNGs) equals HEAD (%d lines)" % rlines.size(), d)

	# 2b. enemies seeded run
	for n in get_tree().get_nodes_in_group(&"pickups"):
		n.free()
	await _frames(1)
	var elines: PackedStringArray = await seq.record_enemy_seq(seq)
	var ehead := _head(ProjectSettings.globalize_path(ENEMY_SEQ_HEAD))
	d = _first_diff(elines, ehead)
	var kills := 0
	for l in elines:
		if l.contains(" kill "):
			kills += 1
	_check(ehead.size() > 50 and d == "", "seeded enemy run (every type: kills, drops, score, both RNGs) equals HEAD (%d lines)" % elines.size(), d)
	_check(kills >= 25, "the seeded enemy run kills %d enemies" % kills)

	# 2c. boss sectors, real Main scene, child processes at a fixed frame rate. Each child gets a FRESH home
	# folder: the player's carried weapon levels (which pick the boss's power drop) come from the save, so a
	# home that earlier runs played in gives a different drop on any tree (the HEAD files were made the same way).
	for sec in [4, 8]:
		var home := OS.get_user_data_dir().path_join("q_art_home_%d_%d" % [sec, Time.get_ticks_usec()])
		DirAccess.make_dir_recursive_absolute(home)
		var out := home.path_join("boss_s%d.txt" % sec)
		var args := PackedStringArray(["HOME=" + home, OS.get_executable_path(), "--headless", "--fixed-fps", "60",
			"--path", ProjectSettings.globalize_path("res://"), "res://scenes/tools/quality/QBossSeq.tscn", "--",
			"--boss_seq_out=" + out, "--boss_seq_sector=%d" % sec])
		OS.execute("/usr/bin/env", args)
		var mine := _solid(_head(out))
		var bhead := _solid(_head(ProjectSettings.globalize_path(BOSS_SEQ_HEAD % sec)))
		d = _first_diff(mine, bhead)
		_check(bhead.size() > 30 and d == "", "seeded boss sector %d (Main scene, background on): spawns, hp, shots, kill, drops, score, GameRng equal HEAD (%d lines)" % [sec, mine.size()], d)

	# 3. background props vs HUD and controls
	await _t_background()

	# 4. shop pictures
	await _t_shop()

	# 5. materials and hues
	_t_materials()

	# 6. frame time
	var perf := FileAccess.get_file_as_string(ProjectSettings.globalize_path(PERF_FILE)) if FileAccess.file_exists(ProjectSettings.globalize_path(PERF_FILE)) else ""
	var delta := 999.0
	for l in perf.split("\n"):
		if l.begins_with("delta_ms "):
			delta = float(l.trim_prefix("delta_ms "))
	_check(delta <= 0.2, "PerfProbe busy sector: frame time after - HEAD = %.3f ms (budget 0.2; %s)" % [delta, PERF_FILE])

	for f in backups:
		if backups[f] == null:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		else:
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(backups[f])
			w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.file_path = prefs_path
	_test_state.restore()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _solid(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for l in lines:
		if not l.begins_with("~"):
			out.append(l)
	return out


# ---------------------------------------------------------------- 3. background zones

func _t_background() -> void:
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		GameState.begin_run(777)
		GameState.current_level = 9
		GameState.lives = 3
		GameState.has_active_run = true
		GameState.pending_warp_entry = false
		GameState.resume_pending = false
		var m: Node = load("res://scenes/main/Main.tscn").instantiate()
		vp.add_child(m)
		await _frames(4)
		for c in m.get_children():
			if c is MobileControls and not c.visible:
				c.force_visible = true
				c._ready()
		if m._spawner != null:
			m._spawner.set_process(false)
		await _frames(4)
		var bg: ParallaxBg = null
		for c in m.get_children():
			if c is ParallaxBg:
				bg = c
		var zones: Array[Rect2] = []
		var screen := Rect2(Vector2.ZERO, Vector2(vp.size))
		var mc: MobileControls = m._mobile_controls
		if mc != null:
			for c in mc.find_children("*", "Control", true, false):
				var cc := c as Control
				if cc.is_visible_in_tree() and cc.size.x > 8.0 and cc.size.y > 8.0 and cc.size.x < screen.size.x * 0.7:
					zones.append(cc.get_global_rect())
		var hud_n := 0
		for c in m._hud_root.find_children("*", "Control", true, false):
			var hc := c as Control
			if hc.is_visible_in_tree() and hc.size.x > 8.0 and hc.size.y > 8.0 and hc.size.x < screen.size.x * 0.7 \
					and hc.get_global_rect().position.y < screen.size.y * 0.5:
				zones.append(hc.get_global_rect())
				hud_n += 1
		var bad: Array[String] = []
		var shown := 0
		var widest := 0.0
		var not_dimmed := 0
		if bg != null:
			bg.set_process(false)
			for step in 1800:
				bg._process(0.25)
				for b in bg._bodies:
					var sp: Sprite2D = b["sprite"]
					if not is_instance_valid(sp):
						continue
					if sp.material == null or not (sp.material is ShaderMaterial):
						not_dimmed += 1
					if int(b.get("band", -1)) < 0:
						continue   # nebula sheets: a faint sky wash, not an object
					if not sp.visible or sp.modulate.a <= 0.003:
						continue
					shown += 1
					var r: float = ParallaxBg.art_radius(sp.texture) * sp.scale.x
					widest = maxf(widest, r * 2.0 / screen.size.x)
					var box := Rect2(sp.position - Vector2(r, r), Vector2(r, r) * 2.0)
					for z in zones:
						if z.intersects(box) and bad.size() < 4:
							bad.append("%s over %s at step %d" % [sp.texture.resource_path.get_file(), str(z), step])
		_check(bg != null and shown > 200 and hud_n >= 3 and zones.size() >= 6 and bad.is_empty(),
			"%s: background props never over the HUD or the controls (%d prop frames seen, %d zones)" % [size_name, shown, zones.size()], "; ".join(PackedStringArray(bad)))
		_check(widest <= ParallaxBg.PROP_MAX_W_FRAC + 0.001 and widest > 0.05, "%s: widest prop %.0f%% of the screen (cap %.0f%%)" % [size_name, widest * 100.0, ParallaxBg.PROP_MAX_W_FRAC * 100.0])
		_check(not_dimmed == 0, "%s: every background body draws through the dimming shader" % size_name)
		get_tree().paused = false
		m.queue_free()
		await _frames(2)
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null


# ---------------------------------------------------------------- 4. shop

func _t_shop() -> void:
	var host := Node.new()
	add_child(host)
	var player: Player = load("res://scripts/Player.gd").new()
	player.position = Vector2(-500, -500)
	host.add_child(player)
	await _frames(2)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var shop: CanvasLayer = load("res://scripts/StarbaseShop.gd").new()
	shop.player_ref = player
	host.add_child(shop)
	await _frames(3)
	var missing: Array[String] = []
	var painted: Array[String] = []
	var n := 0
	for it in StarbaseShop.ITEMS:
		var kind: StringName = it[0]
		var pic := shop.find_child("ShopPic_%s" % kind, true, false) as TextureButton
		n += 1
		if pic == null or pic.texture_normal == null:
			missing.append(String(kind))
			continue
		if not pic.texture_normal.resource_path.contains("/ui/icons_q/"):
			painted.append("%s %s" % [kind, pic.texture_normal.resource_path.get_file()])
	_check(n == 11 and missing.is_empty(), "every shop card (%d) has a picture" % n, ", ".join(PackedStringArray(missing)))
	_check(painted.is_empty(), "every shop card shows the cartoon icon set (ui/icons_q)", ", ".join(PackedStringArray(painted)))
	var orange: Array[String] = []
	for kind in [&"shield", &"speed", &"repair", &"charge", &"power_phaser", &"power_beam", &"power_missile"]:
		var pic := shop.find_child("ShopPic_%s" % kind, true, false) as TextureButton
		if pic != null and pic.texture_normal != null:
			var f: String = pic.texture_normal.resource_path.get_file()
			if f in ["buyshieldupgrade.png", "upgradeshipspeed.png", "sidekick.png", "buysidekick.png"]:
				orange.append(String(kind))
	var sk := shop.find_child("ShopPic_sidekick", true, false) as TextureButton
	_check(orange.is_empty() and sk != null and sk.texture_normal.resource_path.ends_with("icons_q/sidekick.png"),
		"no player upgrade shows the orange ship; the sidekick card shows Pepper's", ", ".join(PackedStringArray(orange)))
	var bay := shop.find_child("ShopPic_torp_bay", true, false)
	var war := shop.find_child("ShopPic_torp_power", true, false)
	_check(bay != null and war != null and bay.find_child("CardBadge", true, false) != null and war.find_child("CardBadge", true, false) != null,
		"torpedo bay and warhead cards carry their badge (they share the torpedo icon)")
	host.queue_free()
	await _frames(2)


# ---------------------------------------------------------------- 5. materials

func _t_materials() -> void:
	var host := Node2D.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(host)
	var no_mat: Array[String] = []
	var hues := {}
	for t in Enemy.Type.values():
		var e: Enemy = Enemy.new()
		e.type = t
		host.add_child(e)
		if e._sprite == null or not (e._sprite.material is ShaderMaterial):
			no_mat.append(Enemy.Type.keys()[t])
		else:
			hues[t] = float(e._sprite.material.get_shader_parameter(&"blue_hue_to"))
	_check(no_mat.is_empty(), "every enemy sprite draws through the shared cel material", ", ".join(PackedStringArray(no_mat)))
	var blue_ok := true
	for t in [Enemy.Type.BEAMER, Enemy.Type.SPLITTER, Enemy.Type.STRAFER]:
		var h: float = float(hues.get(t, -1.0))
		if h < 0.72 and h > 0.05:
			blue_ok = false
	var distinct := {}
	for t in [Enemy.Type.BEAMER, Enemy.Type.SPLITTER, Enemy.Type.STRAFER]:
		distinct[hues.get(t, -1.0)] = true
	_check(blue_ok and distinct.size() == 3, "beamer, splitter, strafer turn their blue to three different raider hues (%.2f, %.2f, %.2f)" % [
		float(hues.get(Enemy.Type.BEAMER, -1.0)), float(hues.get(Enemy.Type.SPLITTER, -1.0)), float(hues.get(Enemy.Type.STRAFER, -1.0))])
	var bno: Array[String] = []
	for t in Boss.Type.values():
		var b: Boss = Boss.new()
		b.type = t
		host.add_child(b)
		b._on_arrived()
		if b._sprite != null and not (b._sprite.material is ShaderMaterial):
			bno.append(Boss.Type.keys()[t])
	_check(bno.is_empty(), "every boss sprite keeps the cel material once it has arrived", ", ".join(PackedStringArray(bno)))
	var mats := {}
	for t in [Enemy.Type.GRUNT, Enemy.Type.TANK, Enemy.Type.DODGER]:
		mats[Enemy.cel_material(t)] = true
	_check(mats.size() == 1, "enemies without a hue of their own share ONE material (batching)")
	host.free()
