extends Node
## Seeded boss sector recorder (27/11, boss feel pass). Loads the real Main scene
## on a boss sector with the global RNG and GameRng seeded, keeps the ship out of
## harm (monitoring off, full hull, no input, so it never fires), hits the boss on
## a fixed frame rhythm once it is on screen, and writes one line per boss spawn,
## boss state every 30 frames (hp, phase, position, fire timer), boss shots fired,
## first volley, kill, drops and score, plus the end state of both random
## generators (global one marked "~", see below). The boss feel pass is display only: the same file recorded from a
## git worktree of HEAD must match line for line.
## Run (fixed frame time, so the run does not depend on the machine):
##   godot --headless --fixed-fps 60 --path . res://scenes/tools/quality/QBossSeq.tscn -- --boss_seq_out=<file> [--boss_seq_sector=4]
## Nothing here may use a new API: it must also run on the old code.

const MAX_FRAMES: int = 9000
const HIT_EVERY: int = 4
const DAMAGE: int = 6
const AFTER_KILL_FRAMES: int = 150

var out_path: String = ""
var sector: int = 4
var runner: bool = false

var _lines := PackedStringArray()
var _frame: int = 0
var _boss_shots: int = 0
var _all_shots: int = 0
var _first_volley_frame: int = -1


func _ready() -> void:
	if runner:
		call_deferred("_run")
		return
	var out: String = ""
	var sec: int = 4
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--boss_seq_out="):
			out = a.trim_prefix("--boss_seq_out=")
		elif a.begins_with("--boss_seq_sector="):
			sec = int(a.trim_prefix("--boss_seq_sector="))
	if out == "":
		return
	var r := Node.new()
	r.set_script(load("res://scripts/tools/quality/q_boss_seq.gd"))
	r.runner = true
	r.out_path = out
	r.sector = sec
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(r)


func _on_node_added(n: Node) -> void:
	if n is EnemyBullet:
		_all_shots += 1
		if bool(n.get("from_boss")):
			_boss_shots += 1
			if _first_volley_frame < 0:
				_first_volley_frame = _frame
				_lines.append("%d first boss volley" % _frame)


func _run() -> void:
	var backups: Dictionary = {}
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			backups[f] = FileAccess.get_file_as_bytes(f)
	Engine.max_fps = 60   # real-time pacing: HEAD itself has wall-clock checks (HitCheck, shake cap)
	AudioManager._last_variant.clear()
	seed(515151)
	GameState.begin_run(777)
	GameState.money = 0   # begin_run keeps the money of whatever ran before in this HOME
	GameState.current_level = sector
	GameState.lives = 5
	GameState.intro_seen = true
	GameState.has_active_run = true
	GameState.pending_warp_entry = false
	GameState.pending_story_key = &""
	GameState.resume_pending = false
	get_tree().paused = false
	get_tree().node_added.connect(_on_node_added)
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
	await get_tree().process_frame
	await get_tree().process_frame
	# Starfield calls randomize() on load: seed the global RNG again from here.
	seed(616161)
	var boss_seen: Dictionary = {}
	var pickups_seen: Dictionary = {}
	var kill_frame: int = -1
	var last_score: int = -1
	var main: Node = get_tree().current_scene
	while _frame < MAX_FRAMES:
		# Explosion sounds draw a random pitch only when their 70 ms window lets
		# them play; key the window to the frame, not the wall clock.
		AudioManager._explosion_window_start_ms = -100000
		await get_tree().process_frame
		_frame += 1
		if get_tree().current_scene != main:
			_lines.append("%d scene changed" % _frame)
			break
		var player := get_tree().get_first_node_in_group(&"player")
		if is_instance_valid(player):
			if player.monitoring:
				player.set_deferred("monitoring", false)
			player.hp = player.max_hp
		var sp: Node = main.get("_spawner") if main != null else null
		for b in get_tree().get_nodes_in_group(&"bosses"):
			if not is_instance_valid(b) or b.is_queued_for_deletion():
				continue
			var id: int = b.get_instance_id()
			if not boss_seen.has(id):
				boss_seen[id] = true
				var mt: float = sp.get_mission_time() if sp != null else -1.0
				_lines.append("%d boss spawn type %d hp %d/%d at %.2f,%.2f mission %.3f" % [_frame, int(b.type), int(b.hp), int(b.max_hp), b.position.x, b.position.y, mt])
			if _frame % 30 == 0:
				_lines.append("%d boss hp %d phase %d pos %.2f,%.2f fire %.4f entry %d" % [_frame, int(b.hp), int(b._phase), b.position.x, b.position.y, float(b._fire_timer), int(b._entry_done)])
			if b.position.y > 60.0 and _frame % HIT_EVERY == 0:
				b.take_damage(DAMAGE)
				if b.is_queued_for_deletion() and kill_frame < 0:
					kill_frame = _frame
					_lines.append("%d boss killed at %.2f,%.2f mission %.3f" % [_frame, b.position.x, b.position.y, sp.get_mission_time() if sp != null else -1.0])
		for c in main.get_children():
			if c is Pickup and not pickups_seen.has(c.get_instance_id()):
				pickups_seen[c.get_instance_id()] = true
				_lines.append("%d drop type %d value %d at %.1f,%.1f" % [_frame, int(c.type), int(c.money_value), c.position.x, c.position.y])
		if GameState.run_score != last_score:
			last_score = GameState.run_score
			if kill_frame >= 0 or _frame % 60 == 0:
				_lines.append("%d score %d money %d" % [_frame, GameState.run_score, GameState.money])
		if _frame % 120 == 0:
			_lines.append("%d shots boss %d enemies %d" % [_frame, _boss_shots, get_tree().get_nodes_in_group(&"enemies").size()])
			# "~" lines differ between two runs of the SAME code (fodder fire jitter
			# reads wall-clock checks such as HitCheck's stuck-shot timer); compare the rest.
			_lines.append("~ %d all enemy shots %d" % [_frame, _all_shots])
		if kill_frame >= 0 and _frame - kill_frame >= AFTER_KILL_FRAMES:
			break
	_lines.append("end frame %d shots boss %d first volley %d kill %d" % [_frame, _boss_shots, _first_volley_frame, kill_frame])
	_lines.append("~ end all enemy shots %d" % _all_shots)
	_lines.append("end score %d money %d" % [GameState.run_score, GameState.money])
	_lines.append("~ end randf %d" % int(randf() * 1000000.0))
	_lines.append("end gamerng %d" % int(GameRng.randf() * 1000000.0))
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	print("QBossSeq: %d lines -> %s" % [_lines.size(), out_path])
	for k in backups:
		var w := FileAccess.open(k, FileAccess.WRITE)
		w.store_buffer(backups[k])
		w.close()
	get_tree().quit(0)
