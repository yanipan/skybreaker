extends Node
## Rock feel pass test (27/11/2026): cracks by damage stage, crunch + chips + jolt per
## stage, the rate-limited hit tick, the last-hit streak and freeze, break chunks, reduce
## motion, co-op puppets, and the seeded-run proof (a recorded rock run must equal the
## one recorded from HEAD before this pass, docs/quality/after/rocks/seq_head.txt).
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: HOME=<private> godot --headless --path . res://scenes/tools/QRockTest.tscn

const SEQ_HEAD := "res://docs/quality/after/rocks/seq_head.txt"
const SeqScript := preload("res://scripts/tools/quality/q_rock_seq.gd")

var passed := 0
var failed := 0
var _host: Node2D


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("PASS  ", what)
	else:
		failed += 1
		print("FAIL  ", what)


func _ready() -> void:
	call_deferred("_run")


func _rock(sz: int, hp_override: int = -1) -> Asteroid:
	var r := Asteroid.new()
	r.size = sz
	r.position = Vector2(400, 600)
	r.drift = Vector2.ZERO
	_host.add_child(r)
	r.set_process(false)
	if hp_override > 0:
		r.max_hp = hp_override
		r.hp = hp_override
	return r


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _run() -> void:
	GameState.current_level = 7
	SbKit.motion_override = 1.0
	_host = Node2D.new()
	add_child(_host)

	# 1. crack stage follows hull at 75 / 50 / 25 %
	for sz in [Asteroid.Size.SMALL, Asteroid.Size.MEDIUM, Asteroid.Size.LARGE]:
		var r := _rock(sz, 100)
		var stages: Array = []
		for h in [100, 76, 75, 51, 50, 26, 25, 1]:
			r.hp = h + 1
			r.take_damage(1)
			stages.append(r.crack_stage())
		_check(stages == [0, 0, 1, 1, 2, 2, 3, 3], "size %d: crack stage by hull 99/75/74/50/49/25/24/0 %% -> %s" % [sz, str(stages)])
		_check(r._crack_lines.size() == 5 and Array(r._crack_stage_of) == [1, 2, 2, 3, 3], "size %d: 5 crack lines pre-built (stage 1: 1, 2: +2, 3: +2)" % sz)
		r.free()
	_check(Asteroid.crack_stage_for(7, 10) == 1 and Asteroid.crack_stage_for(8, 10) == 0 and Asteroid.crack_stage_for(5, 10) == 2 \
		and Asteroid.crack_stage_for(2, 10) == 3 and Asteroid.crack_stage_for(3, 4) == 1, "crack_stage_for at real hulls (10 hp, 4 hp)")
	var a1 := _rock(Asteroid.Size.LARGE)
	var a2 := _rock(Asteroid.Size.LARGE)
	_check(Array(a1._crack_lines[0]) != Array(a2._crack_lines[0]) or a1._shape_pts == a2._shape_pts, "two rocks crack differently")
	a1.free()
	a2.free()

	# 2. tick: 20 hits in 0.3 s on one rock -> at most one per 70 ms
	AudioManager.reset_voices_for_test()
	var tr := _rock(Asteroid.Size.LARGE, 100000)
	var t0: int = AudioManager.rock_ticks_played
	var start_ms: int = Time.get_ticks_msec()
	for i in 20:
		tr.take_damage(1)
		await _wait(0.015)
	var span: int = Time.get_ticks_msec() - start_ms
	var ticks: int = AudioManager.rock_ticks_played - t0
	var most: int = span / AudioManager.ROCK_TICK_GAP_MS + 1
	_check(ticks >= 2 and ticks <= most, "20 hits in %d ms -> %d ticks (limit %d)" % [span, ticks, most])
	_check(tr.crack_stage() == 0, "tick rock stayed whole (no crunch mixed in)")
	# many rocks at once: the shared gap holds too
	var rocks: Array = []
	for i in 12:
		rocks.append(_rock(Asteroid.Size.MEDIUM, 100000))
	await _wait(0.1)
	t0 = AudioManager.rock_ticks_played
	start_ms = Time.get_ticks_msec()
	for i in 20:
		for r in rocks:
			r.take_damage(1)
		await _wait(0.015)
	span = Time.get_ticks_msec() - start_ms
	ticks = AudioManager.rock_ticks_played - t0
	_check(ticks <= span / AudioManager.ROCK_TICK_ALL_GAP_MS + 1, "12 rocks x 20 hits in %d ms -> %d ticks (shared limit %d)" % [span, ticks, span / AudioManager.ROCK_TICK_ALL_GAP_MS + 1])
	for r in rocks:
		r.free()
	tr.free()
	# priority: a tick never takes a voice from an explosion
	AudioManager.reset_voices_for_test()
	var boom: AudioStream = load(AudioManager.ARCADE_DIR + "explosion_medium_1.wav")
	var now: int = 500000
	for i in AudioManager.POOL_SIZES[AudioManager.POOL_IMPACT]:
		AudioManager.play_on(boom, -6.0, 1.0, AudioManager.POOL_IMPACT, AudioManager.PRIO_NORMAL, now)
	AudioManager.play_on(AudioManager.rock_stream("rock_tick_1"), AudioManager.ROCK_TICK_DB, 1.0, AudioManager.POOL_IMPACT, AudioManager.PRIO_LOW, now + 5)
	_check(AudioManager.busy_voices(AudioManager.POOL_IMPACT, now + 10) == AudioManager.POOL_SIZES[AudioManager.POOL_IMPACT] \
		and not AudioManager.voice_holding(AudioManager.rock_stream("rock_tick_1"), now + 10), "a tick finds no voice when explosions hold them all")
	AudioManager.reset_voices_for_test()

	# 3. one crunch per stage (MEDIUM / LARGE); SMALL ticks instead
	for sz in [Asteroid.Size.MEDIUM, Asteroid.Size.LARGE]:
		var r := _rock(sz, 40)
		var c0: int = AudioManager.rock_crunches_played
		var b0: int = Asteroid.stage_beats
		for i in 39:
			r.take_damage(1)
			if i % 3 == 2:
				await _wait(0.022)
		_check(Asteroid.stage_beats - b0 == 3, "size %d: 3 stage beats over the rock's life (%d)" % [sz, Asteroid.stage_beats - b0])
		_check(AudioManager.rock_crunches_played - c0 == 3, "size %d: one crunch per stage (%d)" % [sz, AudioManager.rock_crunches_played - c0])
		r.free()
	var sr := _rock(Asteroid.Size.SMALL, 4)
	var c1: int = AudioManager.rock_crunches_played
	var b1: int = Asteroid.stage_beats
	for i in 3:
		sr.take_damage(1)
		await _wait(0.04)
	_check(Asteroid.stage_beats - b1 == 3 and AudioManager.rock_crunches_played == c1, "SMALL rock: stages show, no crunch (tick only)")
	sr.free()
	# a big hit across two stages is one beat
	var jr := _rock(Asteroid.Size.LARGE, 100)
	b1 = Asteroid.stage_beats
	jr.take_damage(60)
	_check(jr.crack_stage() == 2 and Asteroid.stage_beats - b1 == 1, "one hit 100 -> 40 %: stage 2, one beat")
	jr.free()

	# 4. chips + jolt from the hit side; reduce motion removes jolt, chips and the freeze
	var ship := Node2D.new()
	ship.add_to_group(&"player")
	ship.position = Vector2(400, 1300)
	_host.add_child(ship)
	await get_tree().process_frame
	var mr := _rock(Asteroid.Size.MEDIUM, 40)
	var ch0: int = Asteroid.chip_bursts
	mr.take_damage(10)
	_check(mr._jolt_left > 0.0 and Asteroid.chip_bursts == ch0 + 1, "stage beat: rock jolts, one chip burst")
	_check(mr._jolt_dir.y < -0.9, "jolt pushes away from the ship below (dir %s)" % str(mr._jolt_dir))
	var chips = Asteroid.last_chips
	_check(chips != null and chips.global_position.y > mr.global_position.y and chips.busy(), "chips start on the ship's side of the rock")
	_check(mr.position == Vector2(400, 600), "the jolt never moves the body")
	SbKit.motion_override = 0.0
	ch0 = Asteroid.chip_bursts
	mr._jolt_left = 0.0
	mr.take_damage(10)
	_check(mr.crack_stage() == 2 and mr._jolt_left == 0.0 and Asteroid.chip_bursts == ch0, "reduce motion: crack shows, no jolt, no chips")
	var big := _rock(Asteroid.Size.LARGE)
	var med := _rock(Asteroid.Size.MEDIUM)
	_check(big.break_stop_secs() == 0.0, "reduce motion: no freeze on a LARGE break")
	SbKit.motion_override = 1.0
	_check(big.break_stop_secs() > 0.0 and big.break_stop_secs() <= 0.05, "LARGE break freezes %.3f s (2-3 frames)" % big.break_stop_secs())
	_check(med.break_stop_secs() == 0.0, "MEDIUM break: no freeze")
	big.free()
	med.free()
	mr.free()
	ship.free()   # drops below look up the real ship's weapons
	# the chip pool never grows past its size
	var many := _rock(Asteroid.Size.LARGE, 100000)
	for i in 40:
		many._stage_beat(Time.get_ticks_msec())
	_check(Asteroid._chip_pool.size() <= Asteroid.CHIP_POOL_SIZE, "chip pool stays at %d nodes after 40 bursts" % Asteroid._chip_pool.size())
	many.free()

	# 5. last hit: streak climbs the pentatonic, top three turn over, a gap resets
	var steps: Array = []
	var ms0: int = 9000000
	for i in 12:
		steps.append(AudioManager.next_rock_step(ms0 + i * 300))
	_check(steps == [0, 1, 2, 3, 4, 5, 6, 7, 8, 6, 7, 8], "rock streak steps %s" % str(steps))
	_check(AudioManager.next_rock_step(ms0 + 11 * 300 + AudioManager.ROCK_STREAK_GAP_MS + 1) == 0, "a pause restarts the streak")
	var l0: int = AudioManager.rock_last_hits_played
	var lr := _rock(Asteroid.Size.LARGE, 3)
	lr.take_damage(3)
	var sm := _rock(Asteroid.Size.SMALL, 2)
	await _wait(0.06)
	sm.take_damage(2)
	_check(AudioManager.rock_last_hits_played - l0 == 1, "last-hit note on LARGE, none on SMALL")

	# 6. break chunks: rock bursts throw 3 / 4 / 5 outline pieces; other bursts none
	await get_tree().process_frame
	var found: Array = []
	for c in _host.get_children():
		if c is EnemyExplosion and not c.is_queued_for_deletion():
			found.append(c)
	var lb: EnemyExplosion = null
	for e in found:
		if e.chunk_count == 5:
			lb = e
	_check(lb != null and lb._chunk_polys.size() == 5, "LARGE rock break: 5 chunks cut from its outline")
	var smb: EnemyExplosion = null
	for e in found:
		if e.chunk_count == 3:
			smb = e
	_check(smb != null and smb._chunk_polys.size() == 3, "SMALL rock break: 3 chunks")
	var plain: EnemyExplosion = EnemyExplosion.new()
	plain.sound = &"none"
	_host.add_child(plain)
	_check(plain.chunk_count == 0 and plain._chunk_polys.is_empty(), "an enemy burst has no chunks")
	_check(_only_rocks_set_chunks(), "chunk_count is set only by Asteroid.gd (grep of scripts/)")

	# 7. co-op puppet: cracks follow the hull the server sends, no hull change here
	var pr := Asteroid.new()
	pr.size = Asteroid.Size.LARGE
	pr.net_puppet = true
	pr.net_id = 77
	_host.add_child(pr)
	var php: int = pr.hp
	pr.take_damage(5)
	_check(pr.hp == php and pr.crack_stage() == 0, "puppet hit: hull untouched, no crack yet")
	pr.hp = maxi(1, int(pr.max_hp * 0.45))     # what NetClient does on a snapshot
	b1 = Asteroid.stage_beats
	pr._process(0.016)
	_check(pr.crack_stage() == 2 and Asteroid.stage_beats - b1 == 1, "puppet: server hull 45 % -> stage 2, one beat")
	pr.free()

	# 8. seeded run: identical to HEAD (drops, scores, rock deaths)
	# a clean world first: coins left by the checks above would change coin merges
	_host.free()
	for n in get_tree().get_nodes_in_group(&"pickups"):
		n.free()
	await get_tree().process_frame
	var seq: Node = SeqScript.new()
	add_child(seq)
	var lines: PackedStringArray = await seq.record(seq)
	var head := FileAccess.get_file_as_string(SEQ_HEAD).strip_edges().split("\n")
	var first_diff: int = -1
	for i in maxi(lines.size(), head.size()):
		if i >= lines.size() or i >= head.size() or lines[i] != head[i]:
			first_diff = i
			break
	_check(head.size() > 100 and first_diff < 0, "seeded rock run equals HEAD: %d lines (first difference: %s)" % [
		lines.size(), "none" if first_diff < 0 else "line %d: %s | head: %s" % [first_diff + 1,
		lines[first_diff] if first_diff < lines.size() else "-", head[first_diff] if first_diff < head.size() else "-"]])
	var deaths: int = 0
	for l in lines:
		if l.contains(" death "):
			deaths += 1
	_check(deaths >= 40, "the seeded run breaks %d rocks" % deaths)

	SbKit.motion_override = -1.0
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _only_rocks_set_chunks() -> bool:
	var ok := true
	var dir := DirAccess.open("res://scripts")
	for f in _gd_files("res://scripts"):
		if f.ends_with("EnemyExplosion.gd") or f.ends_with("Asteroid.gd") or f.contains("/tools/"):
			continue
		if FileAccess.get_file_as_string(f).contains("chunk_count"):
			print("  chunk_count in ", f)
			ok = false
	return ok and dir != null


func _gd_files(path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(path)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(path + "/" + f)
	for sub in d.get_directories():
		out.append_array(_gd_files(path + "/" + sub))
	return out
