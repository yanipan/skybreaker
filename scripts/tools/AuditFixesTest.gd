extends Node
## Headless (22/11): the fixes from the design audits (docs/audits/).
var _fails: int = 0

func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_fails += 1

func _boss(t: int, lvl: int) -> Boss:
	GameState.current_level = lvl
	var b: Boss = load("res://scripts/Boss.gd").new()
	b.type = t
	b.position = Vector2(400, 300)
	add_child(b)
	return b

func _ready() -> void:
	# Boss mercy
	GameState.sector_deaths = 0
	GameState.beam_gift_given = true
	var b0: Boss = _boss(1, 8)
	await get_tree().process_frame
	var full: int = b0.max_hp
	b0.free()
	GameState.sector_deaths = 2
	var b2: Boss = _boss(1, 8)
	await get_tree().process_frame
	_check(absf(float(b2.max_hp) / float(full) - 0.70) < 0.01, "two deaths: boss at 70%% (%d vs %d)" % [b2.max_hp, full])
	b2.free()
	GameState.sector_deaths = 9
	_check(is_equal_approx(Boss.mercy_cut(), Boss.MERCY_MAX), "mercy capped at 45%")
	GameState.sector_deaths = 0
	_check(is_equal_approx(Boss.sector_hp_mul(8), 2.5) and is_equal_approx(Boss.sector_hp_mul(12), 3.5), "sector 8 x2.5, sector 12 x3.5")
	# Beam gift at the first boss
	GameState.beam_gift_given = false
	var p: Node = load("res://scripts/Player.gd").new()
	p.position = Vector2(400, 1400)
	add_child(p)
	await get_tree().process_frame
	var beam0: int = int(p.weapon_levels[1])
	var b4: Boss = _boss(0, 4)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(p.weapon_levels[1]) == beam0 + 2 and GameState.beam_gift_given, "first boss gives Beam +2 (%d -> %d)" % [beam0, int(p.weapon_levels[1])])
	b4.free()
	var b4b: Boss = _boss(0, 4)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(int(p.weapon_levels[1]) == beam0 + 2, "only once per run")
	b4b.free()
	# Ram cap
	p.shield = 0.0
	p.hp = p.max_hp
	p._i_frame_timer = 0.0
	var e: Enemy = load("res://scripts/Enemy.gd").new()
	e.type = Enemy.Type.REAPER
	GameState.current_level = 24
	add_child(e)
	await get_tree().process_frame
	var wave_hp: int = e.max_hp
	e.contact_damage = 999
	p._on_area_entered(e)
	_check(p.hp >= p.max_hp - int(ceil(p.max_hp * Player.RAM_CAP)), "a ram takes at most 75%% of the hull (hp %d/%d)" % [p.hp, p.max_hp])
	# Escort hull skips pace
	var esc: Enemy = load("res://scripts/Enemy.gd").new()
	esc.type = Enemy.Type.REAPER
	esc.escort = true
	add_child(esc)
	await get_tree().process_frame
	_check(esc.max_hp < wave_hp and Levels.pace_for(24) > 1.0, "escort kamikaze hull %d < wave kamikaze %d" % [esc.max_hp, wave_hp])
	# DDA: shield pips spoil a clean window
	Dda.reset_run()
	p.hp = p.max_hp
	for w in 2:
		Dda.note_shield_loss(3)
		for i in Dda.WAVES_PER_WINDOW:
			Dda.on_wave_spawned()
	_check(Dda.level == 0, "losing shield pips is not clean (level %d)" % Dda.level)
	for w in 2:
		for i in Dda.WAVES_PER_WINDOW:
			Dda.on_wave_spawned()
	_check(Dda.level == 1, "truly clean windows still step up")
	Dda.level = Dda.LEVEL_MAX
	p.hp = int(p.max_hp * 0.3)
	_check(Dda.health_drop_mul() >= 1.0, "hurt ship: repairs at least x1.0 even at the hardest")
	p.hp = p.max_hp
	_check(Dda.health_drop_mul() < 0.5, "healthy ship at the hardest: fewer repairs")
	Dda.reset_run()
	# Power-ups roll only uncapped weapons
	var cap: int = Pickup.power_soft_cap(24)
	p.weapon_levels[0] = cap
	p.weapon_levels[2] = cap
	p.weapon_levels[1] = 1
	var all_beam: bool = true
	for i in 40:
		all_beam = all_beam and Pickup.roll_power_drop(get_tree()) == Pickup.power_type_for(1)
	_check(all_beam, "only the uncapped weapon is rolled")
	p.weapon_levels[1] = cap
	_check(Pickup.roll_power_drop(get_tree()) == -1, "all capped -> money")
	# Challenge start money
	GameState.money = 24000
	GameState.begin_run(123, "ABC123", 1000, "X")
	_check(GameState.money == GameState.CHALLENGE_START_MONEY and GameState.run_deaths == 0, "challenge starts on $%d" % GameState.CHALLENGE_START_MONEY)
	GameState.begin_run(5)
	print("AuditFixesTest done, fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
