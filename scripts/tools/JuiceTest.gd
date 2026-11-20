extends Node
## Headless check of the game-feel layer (20/11): combo counting and callouts,
## coin splitting (the total must never change), time scale safety, and that
## the reactions spawn without errors. Touches no save file.
## Run: godot --headless --path . res://scenes/tools/JuiceTest.tscn

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	# 1. combo: quick kills count up, a pause starts over
	Juice.reset_combo()
	var t: int = 1000000
	_check(Juice.register_kill(t) == 1, "first kill is combo 1")
	for i in 4:
		t += Juice.COMBO_WINDOW_MS - 10
		Juice.register_kill(t)
	_check(Juice.combo == 5, "five quick kills = combo 5, got %d" % Juice.combo)
	t += Juice.COMBO_WINDOW_MS + 1
	_check(Juice.register_kill(t) == 1, "combo resets after the window")
	_check(Juice.best_combo >= 5, "best combo remembered")

	# 2. milestones and tiers
	for c in [3, 5, 8, 12, 16, 20, 30, 40]:
		_check(Juice.is_milestone(c), "%d is a milestone" % c)
	for c in [1, 2, 4, 6, 19, 21, 35]:
		_check(not Juice.is_milestone(c), "%d is not a milestone" % c)
	_check(Juice.combo_tier(3) == 0 and Juice.combo_tier(5) == 1 and Juice.combo_tier(12) == 2 and Juice.combo_tier(20) == 3, "tiers")
	var texts: Dictionary = {}
	for i in 60:
		var s: String = Juice.combo_text(5)
		_check(s.begins_with("x5 "), "combo text starts with the count: %s" % s)
		texts[s] = true
	_check(texts.size() >= 2, "combo words vary (%d different)" % texts.size())

	# 3. coin splitting: the money total is sacred
	for value in [1, 5, 9, 10, 12, 15, 24, 25, 35, 49, 50, 60, 150, 200]:
		for roll in [0.0, 0.5, 1.0]:
			for rep in 40:
				var parts: Array[int] = Juice.split_coins(value, roll)
				var sum: int = 0
				var lowest: int = 999999
				for p in parts:
					sum += p
					lowest = mini(lowest, p)
				if sum != value or lowest < 1:
					_check(false, "split_coins(%d) -> %s" % [value, parts])
		_checks += 1
	_check(Juice.split_coins(9, 0.0).size() == 1, "small drops stay one coin")
	_check(Juice.split_coins(15, 1.0).size() == 2, "15 splits in two")
	_check(Juice.split_coins(60, 1.0).size() == 4, "60 splits in four")
	_check(Juice.split_coins(60, 0.0).size() == 6, "jackpot adds two coins")
	_check(Juice.coins_may_scatter(), "solo run may scatter coins")

	# 4. time scale: nothing in a headless run may leave it changed
	Engine.time_scale = 1.0
	Juice.hit_stop(0.05)
	_check(is_equal_approx(Engine.time_scale, 1.0), "hit stop does nothing headless")
	Engine.time_scale = 0.4
	Juice.hit_stop(0.05)
	_check(is_equal_approx(Engine.time_scale, 0.4), "hit stop leaves someone else's slow motion alone")
	Engine.time_scale = 1.0

	# 5. the reactions run and clean up after themselves
	var world := Node2D.new()
	add_child(world)
	Juice.reset_combo()
	for i in 6:
		Juice.kill_feedback(Vector2(200, 300), 120.0, world, true)
	_check(Juice.combo == 6, "kill_feedback counts kills")
	var popups: int = 0
	for c in world.get_children():
		if c is ScorePopup:
			popups += 1
	_check(popups == 2, "callouts at 3 and 5, got %d" % popups)
	Juice.kill_feedback(Vector2(200, 300), 60.0, world, false)
	_check(Juice.combo == 6, "a partner's kill does not count")
	Juice.sparkle(world, Vector2(100, 100), Color(1, 1, 0))
	Juice.popup(world, Vector2(100, 100), "TEST", Color(1, 1, 1))
	Juice.boss_death(Vector2(300, 300), 200.0, Color(1, 0.4, 0.2), world)
	Juice.flash(Color(1, 1, 1))
	var bursts_now: int = 0
	for c in world.get_children():
		if c is EnemyExplosion:
			bursts_now += 1
	_check(bursts_now == 0, "boss blasts are delayed, not all at once")
	await get_tree().create_timer(1.3).timeout
	var bursts_later: int = 0
	for c in world.get_children():
		if c is EnemyExplosion:
			bursts_later += 1
	_check(bursts_later >= 1, "delayed boss blasts arrived (%d still alive)" % bursts_later)
	_check(is_equal_approx(Engine.time_scale, 1.0), "time scale is 1 after everything")

	# 6. delayed blasts must survive their parent being freed in the meantime
	var doomed := Node2D.new()
	add_child(doomed)
	Juice.boss_death(Vector2.ZERO, 150.0, Color(1, 1, 1), doomed)
	doomed.queue_free()
	await get_tree().create_timer(1.3).timeout
	_check(true, "no crash after the parent was freed")

	# 7. pickups: every type gives feedback without errors
	var ship := Node2D.new()
	world.add_child(ship)
	for pt in Pickup.Type.values():
		Juice.pickup_feedback(ship, pt, 40, Color(0.5, 1, 0.5))
	_check(true, "pickup feedback for every type")

	# 8. effects_scale = 0 turns shake, flash and freeze off
	Juice.effects_scale = 0.0
	var got: Array = [false]
	var cb := func(_i: float, _d: float) -> void: got[0] = true
	EventBus.screen_shake_requested.connect(cb)
	Juice.shake(10.0, 0.2)
	EventBus.screen_shake_requested.disconnect(cb)
	_check(not got[0], "no shake when effects are off")
	_check(not Juice.coins_may_scatter(), "no coin scatter when effects are off")
	Juice.effects_scale = 1.0

	print("JuiceTest: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
