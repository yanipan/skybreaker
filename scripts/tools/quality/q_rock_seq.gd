extends Node
## Seeded rock run recorder (27/11, rock feel pass). Plays sector 7's first meteor
## shower plus a stray rock of every size every 0.75 s, with the global RNG and
## GameRng seeded, hits the lowest rock on screen on a fixed rhythm, and writes one
## line per rock death, drop, coin merge and score change. Used by QRockTest to prove
## that the look-only rock changes leave a seeded run exactly as it was: the same
## file recorded from a git worktree of HEAD must match line for line.
## Run alone: godot --headless --path . res://scenes/tools/QRockSeq.tscn -- --rock_seq_out=<file>
## Nothing here may use a new API: it must also run on the old code.

const STEPS: int = 300
const DT: float = 0.05
const HITS_PER_STEP: int = 4
const DAMAGE: int = 1


func _ready() -> void:
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rock_seq_out="):
			out = a.trim_prefix("--rock_seq_out=")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rock_bench="):
			var parts: PackedStringArray = a.trim_prefix("--rock_bench=").split(",")
			call_deferred("_bench", int(parts[0]), int(parts[1]) if parts.size() > 1 else 900)
			return
	if out == "":
		return   # used as a library by QRockTest
	call_deferred("_main", out)


## Frame cost of a busy rock field: 30 rocks drifting, `hits_per_frame` hits on the
## lowest one every frame (2 = about the real auto-fire rate, 30 = every rock every
## frame), broken rocks replaced. Prints the median and mean frame ms. Old API only.
func _bench(hits_per_frame: int, frames: int) -> void:
	seed(99)
	Engine.max_fps = 0   # the frame time is the cost of a frame
	GameState.current_level = 13
	var host := Node2D.new()
	add_child(host)
	var times: Array = []
	var last: int = Time.get_ticks_usec()
	var spawned: int = 0
	for f in frames + 60:
		var rocks: Array = []
		for c in host.get_children():
			if c is Asteroid and not c.is_queued_for_deletion():
				if c.position.y > 1500.0:
					c.position.y = -60.0
				rocks.append(c)
		while rocks.size() < 30:
			var r: Asteroid = Asteroid.new()
			r.size = [0, 0, 1, 1, 2][spawned % 5]
			r.position = Vector2(60.0 + float((spawned * 97) % 700), -60.0 + float((spawned * 53) % 900))
			r.drift = Vector2(0, 120)
			spawned += 1
			host.add_child(r)
			rocks.append(r)
		rocks.sort_custom(func(x, y): return x.position.y > y.position.y)
		for h in hits_per_frame:
			var t = rocks[h % rocks.size()]
			if is_instance_valid(t) and not t.is_queued_for_deletion():
				t.take_damage(1)
		for c in host.get_children():
			if c is Pickup or c is ScorePopup:
				c.queue_free()
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		if f >= 60:
			times.append(float(now - last) / 1000.0)
		last = now
	times.sort()
	var total: float = 0.0
	for x in times:
		total += float(x)
	print("ROCKBENCH hits %d: median %.3f ms, mean %.3f ms, p90 %.3f ms over %d frames (rocks spawned %d)" % [
		hits_per_frame, float(times[times.size() / 2]), total / times.size(), float(times[int(times.size() * 0.9)]), times.size(), spawned])
	get_tree().quit(0)


func _main(out: String) -> void:
	var lines: PackedStringArray = await record(self)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("QRockSeq: %d lines -> %s" % [lines.size(), out])
	get_tree().quit(0)


func record(owner_node: Node) -> PackedStringArray:
	var lines := PackedStringArray()
	var tree: SceneTree = owner_node.get_tree()
	# Same start as a fresh process: the explosion variant memory changes how many
	# random draws the first rock sound takes.
	AudioManager._last_variant.clear()
	seed(424242)
	GameState.begin_run(777)
	GameState.current_level = 7
	GameState.total_score = 0
	GameRng.seed_sector(777, 7)
	var host := Node2D.new()
	host.name = "RockSeqHost"
	# Nothing in the host runs by itself: every rock is stepped by hand below.
	host.process_mode = Node.PROCESS_MODE_DISABLED
	owner_node.add_child(host)
	var sp: EnemySpawner = EnemySpawner.new()
	host.add_child(sp)
	sp.set_process(false)
	sp._mission_time = float(sp._shower_times[0]) - 0.2
	var seen: Dictionary = {}       # pickup instance id -> true
	var rock_idx: Dictionary = {}   # rock instance id -> index in spawn order
	var next_idx: int = 0
	var last_money: int = -1
	var last_score: int = -1
	var stray_size: int = 0
	for step in STEPS:
		# Explosion sound window by the step, not the wall clock: the sound's
		# random pitch is drawn only when the window lets it play.
		AudioManager._explosion_window_start_ms = -100000
		sp._mission_time += DT
		sp._process(DT)
		if step % 15 == 0:
			var r: Asteroid = Asteroid.new()
			r.size = stray_size % 3
			stray_size += 1
			r.position = Vector2(140.0 + float((step * 37) % 540), -60.0)
			r.drift = Vector2(0, 160)
			host.add_child(r)
		var rocks: Array = []
		for c in host.get_children():
			if c is Asteroid and not c.is_queued_for_deletion():
				if not rock_idx.has(c.get_instance_id()):
					rock_idx[c.get_instance_id()] = next_idx
					lines.append("%d spawn %d size %d shower %d hp %d" % [step, next_idx, c.size, int(c.shower), c.max_hp])
					next_idx += 1
				rocks.append(c)
		for r in rocks:
			r._process(DT)
		# Hit the lowest rock on screen, HITS_PER_STEP times.
		for h in HITS_PER_STEP:
			var target: Asteroid = null
			for r in rocks:
				if is_instance_valid(r) and not r.is_queued_for_deletion() and r.position.y > 0.0 and r.position.y < 1700.0:
					if target == null or r.position.y > target.position.y:
						target = r
			if target == null:
				break
			target.take_damage(DAMAGE)
			if target.is_queued_for_deletion():
				lines.append("%d death %d at %d,%d score %d" % [step, rock_idx[target.get_instance_id()],
					int(target.position.x), int(target.position.y), GameState.total_score])
		await tree.process_frame   # deferred pickups join the host
		var money: int = 0
		for c in host.get_children():
			if c is Pickup:
				if not seen.has(c.get_instance_id()):
					seen[c.get_instance_id()] = true
					lines.append("%d drop type %d value %d at %d,%d" % [step, c.type, c.money_value, int(c.position.x), int(c.position.y)])
				if c.type == Pickup.Type.MONEY:
					money += c.money_value
		if money != last_money:
			lines.append("%d money on field %d" % [step, money])
			last_money = money
		if GameState.total_score != last_score:
			lines.append("%d score %d" % [step, GameState.total_score])
			last_score = GameState.total_score
	lines.append("end rocks %d randf %d" % [next_idx, int(randf() * 1000000.0)])
	lines.append("end gamerng %d" % int(GameRng.randf() * 1000000.0))
	host.free()
	return lines
