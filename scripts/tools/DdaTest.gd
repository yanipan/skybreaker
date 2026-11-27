extends Node
## Headless check of the adaptive difficulty (20/11) and the shop price scale.
## Touches no save file and starts no gameplay scene.
## Run: godot --headless --path . res://scenes/tools/DdaTest.tscn

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	GameState.challenge_code = ""
	Dda.reset_run()
	_check(Dda.enabled(), "on in a solo run")
	_check(Dda.level == 0 and is_equal_approx(Dda.damage_mul(), 1.0), "starts level, x1.0")
	_check(is_equal_approx(Dda.fire_interval_mul(), 1.0) and is_equal_approx(Dda.health_drop_mul(), 1.0), "all multipliers 1.0 at level 0")

	# 1. the verdict on one window (hull 20)
	_check(Dda.judge(0, 20, 20) == 1, "untouched and healthy = clean")
	_check(Dda.judge(0, 14, 20) == 1, "untouched at 70% = clean")
	_check(Dda.judge(0, 13, 20) == 0, "untouched but below 70% = neither")
	_check(Dda.judge(3, 17, 20) == 0, "a scratch = neither")
	_check(Dda.judge(8, 12, 20) == -1, "lost 40% of the hull = struggling")
	_check(Dda.judge(2, 5, 20) == -1, "hit and down to 25% = struggling")
	_check(Dda.judge(0, 4, 20) == 0, "low but untouched this window = neither (no slide to the floor)")
	_check(Dda.judge(0, 0, 0) != -1, "max_hp 0 does not crash or punish")

	# 2. easier at once, harder only after two clean windows in a row
	Dda.reset_run()
	_check(Dda.apply_verdict(1) == 0, "one clean window changes nothing")
	_check(Dda.apply_verdict(1) == 1, "two clean windows: one step harder")
	_check(Dda.apply_verdict(1) == 1, "the streak starts over after a step")
	_check(Dda.apply_verdict(0) == 1, "a so-so window breaks the streak")
	_check(Dda.apply_verdict(1) == 1 and Dda.apply_verdict(1) == 2, "two more clean windows: another step")
	_check(Dda.apply_verdict(-1) == 1, "one bad window: one step easier, at once")

	# 3. it stops at the limits, and the limits are mild
	Dda.reset_run()
	for i in 40:
		Dda.apply_verdict(1)
	_check(Dda.level == Dda.LEVEL_MAX, "tops out at %d" % Dda.LEVEL_MAX)
	_check(is_equal_approx(Dda.damage_mul(), 1.20), "hardest damage x%.2f (+5 since 22/11)" % Dda.damage_mul())
	_check(is_equal_approx(Dda.fire_interval_mul(), 0.85), "hardest fire interval x%.2f" % Dda.fire_interval_mul())
	_check(is_equal_approx(Dda.health_drop_mul(), 0.2), "hardest repair drops floored at x0.2")
	_check(Dda.health_drop_mul() > 0.0, "repairs still drop at the hardest level")
	for i in 40:
		Dda.apply_verdict(-1)
	_check(Dda.level == Dda.LEVEL_MIN, "bottoms out at %d" % Dda.LEVEL_MIN)
	_check(Dda.damage_mul() >= 0.8799 and Dda.damage_mul() < 1.0, "easiest damage x%.2f" % Dda.damage_mul())
	_check(Dda.fire_interval_mul() <= 1.0901, "easiest fire interval x%.2f" % Dda.fire_interval_mul())

	# 4. it reaches the game through GameState, and heavy hits stay heavy
	Dda.reset_run()
	GameState.current_level = 1
	var base_mul: float = GameState.enemy_damage_mul()
	_check(GameState.scale_enemy_damage(10) == 10, "level 0 leaves damage alone")
	Dda.level = Dda.LEVEL_MIN
	_check(is_equal_approx(GameState.enemy_damage_mul(), base_mul * 0.88), "easiest reaches enemy_damage_mul")
	_check(GameState.scale_enemy_damage(10) == 9 and GameState.scale_enemy_damage(6) == 5, "10 -> 9 and 6 -> 5 at the easiest")
	_check(GameState.is_heavy_hit(GameState.scale_enemy_damage(9)), "a Lancer hit is still heavy at the easiest")
	_check(not GameState.is_heavy_hit(GameState.scale_enemy_damage(6)), "a tank hit is still not heavy at the easiest")
	Dda.level = Dda.LEVEL_MAX
	_check(GameState.scale_enemy_damage(10) == 12, "10 -> 12 at the hardest")
	_check(GameState.is_heavy_hit(GameState.scale_enemy_damage(8)), "a Beamer hit is still heavy at the hardest")
	_check(not GameState.is_heavy_hit(GameState.scale_enemy_damage(6)), "a tank hit is still not heavy at the hardest")

	# 5. off in friend challenges: both players must get the same game
	GameState.challenge_code = "ABC123"
	_check(not Dda.enabled() and Dda.effective_level() == 0, "off in a challenge")
	_check(is_equal_approx(Dda.damage_mul(), 1.0) and is_equal_approx(Dda.fire_interval_mul(), 1.0), "x1.0 in a challenge even with a stored level")
	GameState.challenge_code = ""

	# 6. windows: nothing moves before WAVES_PER_WINDOW waves; a death steps down at once
	Dda.reset_run()
	var ship := Node2D.new()
	ship.set_script(load("res://scripts/tools/DdaTestShip.gd"))
	ship.add_to_group(&"player")
	add_child(ship)
	for w in Dda.WAVES_PER_WINDOW * 2 - 1:
		Dda.on_wave_spawned()
	_check(Dda.level == 0, "one clean window and a bit: still level 0")
	Dda.on_wave_spawned()
	_check(Dda.level == 1, "second clean window closes: level 1")
	Dda.note_hull_damage(9)
	ship.hp = 11
	for w in Dda.WAVES_PER_WINDOW:
		Dda.on_wave_spawned()
	_check(Dda.level == 0, "a window with 45% hull lost: back to 0")
	EventBus.player_died.emit()
	_check(Dda.level == -1, "a death: one step easier at once")
	GameState.begin_run(12345)
	_check(Dda.level == 0, "a new run starts level")
	ship.queue_free()

	# 7. enemies read the nudge when they spawn
	Dda.level = Dda.LEVEL_MAX
	var hard: Enemy = load("res://scripts/Enemy.gd").new()
	hard.type = Enemy.Type.GRUNT
	add_child(hard)
	Dda.level = 0
	var normal: Enemy = load("res://scripts/Enemy.gd").new()
	normal.type = Enemy.Type.GRUNT
	add_child(normal)
	_check(is_equal_approx(hard.fire_interval, normal.fire_interval * 0.85), "a grunt spawned at the hardest fires 15%% more often (%.3f vs %.3f)" % [hard.fire_interval, normal.fire_interval])
	_check(hard.health_drop_chance < normal.health_drop_chance, "and drops fewer repairs")
	_check(is_equal_approx(hard.hp, normal.hp) and hard.reward == normal.reward, "same hull, same points")
	hard.queue_free()
	normal.queue_free()
	Dda.reset_run()

	# 8. shop prices: +15% rounded to 5, survival items untouched
	var shop: Node = load("res://scripts/StarbaseShop.gd").new()   # not added to the tree: no UI is built
	_check(shop._base_price_for(&"shield") == 220 and shop._price_for(&"shield") == 255, "shield 220 -> 255, got %d" % shop._price_for(&"shield"))
	_check(shop._price_for(&"power_phaser") == 205, "first power level 180 -> 205, got %d" % shop._price_for(&"power_phaser"))
	_check(shop._price_for(&"charge") == 345, "first energy cell 300 -> 345, got %d" % shop._price_for(&"charge"))
	_check(shop._price_for(&"repair") == 80, "repair stays 80")
	_check(shop._price_for(&"torp_refill") == 140, "torpedo refill stays 140")
	for kind in [&"shield", &"power_phaser", &"power_beam", &"power_missile", &"torp_bay", &"torp_power", &"speed", &"charge"]:
		var base: int = shop._base_price_for(kind)
		var now: int = shop._price_for(kind)
		_check(now % 5 == 0 and now > base and float(now) / float(base) < 1.18, "%s: %d -> %d" % [kind, base, now])
	_check(shop._price_for(&"no_such_item") == -1, "unknown item is not for sale")
	shop.free()

	print("DdaTest: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
