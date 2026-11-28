extends Node

var _test_state = preload("res://scripts/tools/BossTestState.gd").new()
## Headless (22/11): boss phase changes at 66% / 33% call escorts and show a
## banner; minis only show the banner; escorts by sector.
var _fails: int = 0

func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_fails += 1

var _spawned: Array = []

func _on_child(n: Node) -> void:
	if n is Enemy:
		_spawned.append(n)

## Every enemy that entered (escorts fly off and despawn, so count arrivals).
func _enemies() -> Array:
	return _spawned

func _ready() -> void:
	_test_state.capture()
	GameState.sector_deaths = 0
	child_entered_tree.connect(_on_child)
	_check(Boss.escort_types(4, 1) == [Enemy.Type.GRUNT, Enemy.Type.DODGER], "sector 4: grunt + dodger")
	_check(Boss.escort_types(12, 2).count(Enemy.Type.REAPER) == 1 and Boss.escort_types(12, 2).size() == 3, "sector 12 last third: 3 escorts, one kamikaze")
	_check(Boss.escort_types(19, 1) == [Enemy.Type.REAPER, Enemy.Type.REAPER], "sector 19: kamikazes")
	_check(Boss.escort_types(24, 2).has(Enemy.Type.SHADE), "sector 24 last third brings a cloaker")
	GameState.current_level = 16
	var b: Boss = load("res://scripts/Boss.gd").new()
	b.type = 3
	b.position = Vector2(400, 300)
	add_child(b)
	await get_tree().process_frame
	var hp0: int = b.max_hp
	b.hp = int(hp0 * 0.6)
	b._update_phase()
	await get_tree().process_frame
	_check(_enemies().size() == 0, "escorts do not appear in the same instant (warning ring first)")
	var kami: bool = false
	for c in b.get_children():
		if c is Label and c.text == "KAMIKAZES INCOMING!":
			kami = true
	_check(kami, "sector 16: banner says KAMIKAZES INCOMING!")
	await get_tree().create_timer(Boss.ESCORT_WARN_SECS + 0.2).timeout
	_check(_enemies().size() == 2, "66%%: two escorts after the warning (%d)" % _enemies().size())
	var near: bool = true
	var no_pace: bool = true
	for e in _enemies():
		near = near and is_instance_valid(e) and absf(e.position.y - b.position.y) < 260.0 and absf(e.position.x - b.position.x) > 60.0
		no_pace = no_pace and e.escort
	_check(near, "escorts appear beside the boss, not from the top edge")
	_check(no_pace, "escorts skip the pace/tough hull")
	b.hp = int(hp0 * 0.3)
	b._update_phase()
	await get_tree().create_timer(Boss.ESCORT_WARN_SECS + 0.2).timeout
	_check(_enemies().size() == 5, "33%%: three more (%d)" % _enemies().size())
	var banner_seen: bool = false
	for c in b.get_children():
		if c is Label and c.text == "ENRAGED!":
			banner_seen = true
	_check(banner_seen, "ENRAGED! banner shown")
	b.hp = int(hp0 * 0.5)
	b._update_phase()
	await get_tree().create_timer(Boss.ESCORT_WARN_SECS + 0.2).timeout
	_check(_enemies().size() == 5, "no escorts when the phase goes back down")
	var m: Boss = load("res://scripts/Boss.gd").new()
	m.type = 0
	m.mini = true
	m.position = Vector2(400, 300)
	add_child(m)
	await get_tree().process_frame
	m.hp = int(m.max_hp * 0.3)
	m._update_phase()
	await get_tree().create_timer(Boss.ESCORT_WARN_SECS + 0.2).timeout
	_check(_enemies().size() == 5, "mini-bosses call no escorts")
	_test_state.restore()
	print("BossPhaseTest done, fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
