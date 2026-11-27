extends Node
## Headless (22/11): coin denominations and the on-screen coin cap.
## One drop = one coin; over Pickup.MAX_COINS_ON_SCREEN a drop joins the nearest
## coin (same total money); metals silver / gold / gem by value; hull damage is
## counted in GameState.mission_damage_taken.
var _fails: int = 0

func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_fails += 1

func _coin(v: int, pos: Vector2) -> Pickup:
	var c: Pickup = Pickup.new()
	c.type = Pickup.Type.MONEY
	c.money_value = v
	c.position = pos
	c.fall_speed = 0.0
	add_child(c)
	return c

func _coins() -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group(&"pickups"):
		if n is Pickup and n.type == Pickup.Type.MONEY:
			out.append(n)
	return out

func _total() -> int:
	var t: int = 0
	for c in _coins():
		t += c.money_value
	return t

func _ready() -> void:
	_check(Pickup.coin_metal(5) == 0, "5 is silver")
	_check(Pickup.coin_metal(15) == 1, "15 is gold")
	_check(Pickup.coin_metal(59) == 1, "59 is gold")
	_check(Pickup.coin_metal(60) == 2, "60 is a gem")
	# Coin luck keeps the average (stratified rolls, base 40).
	var tot: float = 0.0
	var n: int = 0
	var lo: int = 9999
	var hi: int = 0
	for a in 100:
		for b in 100:
			var v: int = Pickup.roll_coin_value(40, (a + 0.5) / 100.0, (b + 0.5) / 100.0)
			tot += v; n += 1; lo = mini(lo, v); hi = maxi(hi, v)
	_check(absf(tot / n - 40.0) < 0.6, "coin luck keeps the average (%.2f vs 40)" % (tot / n))
	_check(lo < 30 and hi > 90, "values vary and jackpots happen (%d..%d)" % [lo, hi])
	# Under the cap nothing merges.
	for i in Pickup.MAX_COINS_ON_SCREEN - 1:
		_coin(5, Vector2(60 + i * 60, 300))
	await get_tree().process_frame
	_check(not Pickup.merge_into_existing(get_tree(), Vector2(100, 300), 5), "under the cap a drop is not merged")
	_coin(5, Vector2(700, 900))
	await get_tree().process_frame
	var before: int = _total()
	var n_before: int = _coins().size()
	_check(n_before == Pickup.MAX_COINS_ON_SCREEN, "cap reached (%d coins)" % n_before)
	var merged: bool = Pickup.merge_into_existing(get_tree(), Vector2(705, 905), 40)
	_check(merged, "at the cap a drop is merged")
	_check(_coins().size() == n_before, "no new coin was added")
	_check(_total() == before + 40, "money total kept (%d -> %d)" % [before, _total()])
	var near: Pickup = null
	for c in _coins():
		if c.position == Vector2(700, 900):
			near = c
	_check(near != null and near.money_value == 45, "the nearest coin took the value")
	_check(near != null and near._metal == 1, "a merged coin turns gold")
	near.add_money_value(20)
	_check(near._metal == 2, "and a gem past 60")
	# Damage counter
	var p: Node = load("res://scripts/Player.gd").new()
	p.position = Vector2(400, 1500)
	add_child(p)
	await get_tree().process_frame
	GameState.mission_damage_taken = 0
	p.shield = 0.0
	p.hp = p.max_hp
	p._i_frame_timer = 0.0
	p._take_damage(3)
	_check(GameState.mission_damage_taken == 3, "hull damage is counted (%d)" % GameState.mission_damage_taken)
	_check(Telemetry.app_version_string().begins_with(str(ProjectSettings.get_setting("application/config/version"))), "app version string starts with the version")
	print("CoinMergeTest done, fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
