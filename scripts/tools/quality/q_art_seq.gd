extends Node
## Recorders for the art consistency round (28/11/2026), used by QArtTest. OLD API ONLY: the same file runs on
## a copy of HEAD to make the reference files in docs/quality/after/artround/.
##   godot --headless --path . res://scenes/tools/quality/QArtSeq.tscn -- --art_dump=<file> | --art_seq_out=<file>

const ENEMY_STEPS := 420
const DT := 0.05


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--art_dump="):
			_write(a.trim_prefix("--art_dump="), await dump_shapes())
			get_tree().quit(0)
		elif a.begins_with("--art_seq_out="):
			_write(a.trim_prefix("--art_seq_out="), await record_enemy_seq(self))
			get_tree().quit(0)


func _write(path: String, lines: PackedStringArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("QArtSeq: %d lines -> %s" % [lines.size(), path])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# ---------------------------------------------------------------- 1. shapes (old API only)

func _shape_line(n: Node, i: int) -> String:
	var cs := n as CollisionShape2D
	var s: Shape2D = cs.shape
	var desc := "none"
	if s is CircleShape2D:
		desc = "circle r %.3f" % (s as CircleShape2D).radius
	elif s is RectangleShape2D:
		desc = "rect %s" % str((s as RectangleShape2D).size)
	elif s is CapsuleShape2D:
		desc = "capsule r %.3f h %.3f" % [(s as CapsuleShape2D).radius, (s as CapsuleShape2D).height]
	elif s is ConvexPolygonShape2D:
		desc = "convex %s" % str((s as ConvexPolygonShape2D).points)
	elif s != null:
		desc = s.get_class()
	return "  shape %d %s at %s rot %.3f scale %s disabled %s" % [i, desc, str(cs.position), cs.rotation, str(cs.scale), str(cs.disabled)]


func _describe(label: String, n: Node, extra: Array) -> PackedStringArray:
	var out := PackedStringArray()
	out.append(label)
	for k in extra:
		if k in n:
			var v = n.get(k)
			if v is Sprite2D:
				var sp := v as Sprite2D
				out.append("  %s scale %s rot %.3f tex %s offset %s" % [k, str(sp.scale), sp.rotation, sp.texture.resource_path if sp.texture != null else "-", str(sp.offset)])
			elif v is float:
				out.append("  %s %.4f" % [k, v])
			else:
				out.append("  %s %s" % [k, str(v)])
	var i := 0
	for c in n.find_children("*", "CollisionShape2D", true, false):
		out.append(_shape_line(c, i))
		i += 1
	if n is CollisionObject2D:
		out.append("  layer %d mask %d" % [(n as CollisionObject2D).collision_layer, (n as CollisionObject2D).collision_mask])
	return out


func dump_shapes() -> PackedStringArray:
	var out := PackedStringArray()
	var host := Node2D.new()
	host.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(host)
	GameState.current_level = 12
	for t in Enemy.Type.values():
		seed(100 + int(t))
		var e: Enemy = Enemy.new()
		e.type = t
		e.position = Vector2(400, 300)
		host.add_child(e)
		out.append_array(_describe("enemy %s" % Enemy.Type.keys()[t], e, ["enemy_size", "max_hp", "speed", "_sprite"]))
	for sz in 3:
		seed(200 + sz)
		var r: Asteroid = Asteroid.new()
		r.size = sz
		host.add_child(r)
		out.append_array(_describe("rock %d" % sz, r, ["radius", "max_hp", "drift"]))
	seed(210)
	var mega: MegaAsteroid = MegaAsteroid.new()
	host.add_child(mega)
	out.append_array(_describe("mega", mega, ["radius", "max_hp", "hit_half", "beam_half_w"]))
	for t in Boss.Type.values():
		seed(300 + int(t))
		var b: Boss = Boss.new()
		b.type = t
		b.position = Vector2(400, 300)
		host.add_child(b)
		out.append_array(_describe("boss %s" % Boss.Type.keys()[t], b, ["boss_size", "max_hp", "hit_half", "_sprite", "_sprite_base_scale"]))
		var pi := 0
		for p in b.find_children("*", "BossPart", true, false):
			out.append_array(_describe("  part %d" % pi, p, ["hit_half", "max_hp", "position"]))
			pi += 1
	for t in Pickup.Type.values():
		seed(400 + int(t))
		var pk: Pickup = Pickup.new()
		pk.type = t
		pk.money_value = 30
		host.add_child(pk)
		out.append_array(_describe("pickup %s" % Pickup.Type.keys()[t], pk, ["_radius", "pickup_size", "magnet_radius"]))
	var ps: PartnerShip = PartnerShip.new()
	host.add_child(ps)
	out.append_array(_describe("partner", ps, ["_sprite"]))
	out.append("  partner sprite modulate %s" % str(ps._sprite.modulate))
	await _frames(1)
	host.free()
	return out


# ---------------------------------------------------------------- 2. enemy seeded run (old API only)

## Every enemy type comes in turn, is stepped by hand (the host never runs by itself) and shot on a fixed
## rhythm; one line per spawn, kill, drop and score change, plus the end state of both random generators.
func record_enemy_seq(owner_node: Node) -> PackedStringArray:
	var lines := PackedStringArray()
	AudioManager._last_variant.clear()
	seed(515253)
	GameState.begin_run(777)
	GameState.current_level = 12
	GameState.total_score = 0
	GameRng.seed_sector(777, 12)
	var host := Node2D.new()
	host.name = "ArtSeqHost"
	host.process_mode = Node.PROCESS_MODE_DISABLED
	owner_node.add_child(host)
	var types: Array = Enemy.Type.values()
	var idx: Dictionary = {}
	var next_idx := 0
	var seen: Dictionary = {}
	var last_score := -1
	for step in ENEMY_STEPS:
		AudioManager._explosion_window_start_ms = -100000
		if step % 12 == 0:
			var e: Enemy = Enemy.new()
			e.type = types[(step / 12) % types.size()]
			e.position = Vector2(120.0 + float((step * 53) % 560), 160.0)
			host.add_child(e)
		var enemies: Array = []
		for c in host.get_children():
			if c is Enemy and not c.is_queued_for_deletion():
				if not idx.has(c.get_instance_id()):
					idx[c.get_instance_id()] = next_idx
					lines.append("%d spawn %d type %d hp %d" % [step, next_idx, int(c.type), int(c.max_hp)])
					next_idx += 1
				enemies.append(c)
		for e in enemies:
			e._process(DT)
		for c in host.get_children():
			if c is EnemyExplosion and not c.is_queued_for_deletion():
				c._process(DT)
			elif c.is_in_group(&"enemy_bullets") or c is ScorePopup:
				c.queue_free()
		for h in 2:
			var target: Enemy = null
			for e in enemies:
				if is_instance_valid(e) and not e.is_queued_for_deletion():
					if target == null or e.position.y > target.position.y:
						target = e
			if target == null:
				break
			target.take_damage(3)
			if target.is_queued_for_deletion():
				lines.append("%d kill %d at %d,%d" % [step, int(idx.get(target.get_instance_id(), -1)), int(target.position.x), int(target.position.y)])
		await owner_node.get_tree().process_frame
		for c in host.get_children():
			if c is Pickup and not seen.has(c.get_instance_id()):
				seen[c.get_instance_id()] = true
				lines.append("%d drop type %d value %d at %d,%d" % [step, int(c.type), int(c.money_value), int(c.position.x), int(c.position.y)])
		if GameState.total_score != last_score:
			last_score = GameState.total_score
			lines.append("%d score %d" % [step, last_score])
	lines.append("end spawned %d randf %d" % [next_idx, int(randf() * 1000000.0)])
	lines.append("end gamerng %d" % int(GameRng.randf() * 1000000.0))
	host.free()
	return lines
