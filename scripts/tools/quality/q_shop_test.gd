extends Node
## Shop screens test (quality pass 27/11, agent "shop"): scenes/tools/QShopTest.tscn.
## Every button is pressed with REAL events through Input.parse_input_event (touch with the engine's emulated mouse,
## a second finger, the OS back notification, Escape); handlers are never called directly.
## Checks the same outcome the old buttons had (money, Player fields, save written, closed once), that nothing fires
## twice, that a swipe never buys, that back never leaves, the suggestion, the first-visit guide, reduce-motion, the
## co-op shop flow (LEAVE -> wait -> BACK TO SHOP -> close) and that no text is clipped in en / de / he / ja at
## 750x1334, 1290x2796 and 2048x2732 (canvas 816x1451, 816x1769, 1089x1452) with faked safe insets.
## Own prefs file; the run save is backed up and restored; telemetry is switched off in memory.
## Output: PASS / FAIL lines, then "N passed, M failed"; exit code = failures.
## Run: godot --headless --path . res://scenes/tools/QShopTest.tscn

const PREFS := "user://q_shop_test_prefs.cfg"
const SHOP := preload("res://scripts/StarbaseShop.gd")
const COOP := preload("res://scripts/net/CoopShop.gd")
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const UPGRADES: Array[StringName] = [&"shield", &"power_phaser", &"power_beam", &"power_missile", &"torp_bay",
	&"torp_power", &"speed", &"charge", &"sidekick"]

var passed := 0
var failed := 0
var player: Player = null
var _backups: Dictionary = {}


class FakeClient extends Node:
	signal shop_opened(base_id: int, docker: int)
	signal shop_state(peer: int, ready: bool)
	signal shop_bought(peer: int, item: String)
	signal shop_timer(seconds: float)
	signal shop_closed
	var puppets: Dictionary = {}


class FakePartner extends Node:
	var pilot_name := "VIPER"


class FakeMain extends Node:
	var _partners: Dictionary = {}
	var countdowns := 0

	func begin_resume_countdown() -> void:
		countdowns += 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = 1.0
	SbKit.fake_insets = null
	player = load("res://scripts/Player.gd").new() as Player
	player.position = Vector2(-600, -600)
	add_child(player)
	await _frames(3)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().paused = true		# as in the game: the starbase pauses the world
	for t in ["t_buy_suggested", "t_buy_picture", "t_second_finger", "t_cannot_afford", "t_full_and_maxed",
			"t_swipe_never_buys", "t_back_never_leaves", "t_close_and_leave", "t_suggestion", "t_coach",
			"t_reduce_motion", "t_coop_flow", "t_beacon", "t_layout", "t_two_fingers_buy", "t_two_fingers_leave",
			"t_no_buy_path_when_full_or_short", "t_cannot_afford_twice", "t_back_nudges_leave", "t_resize_guard",
			"t_feel_three_fast", "t_feel_leave_mid", "t_feel_gain_is_real", "t_feel_routine_plain",
			"t_feel_reduce_motion", "t_feel_two_fingers", "t_feel_big_never_blocks"]:
		SbKit.motion_override = 1.0
		SbCoach.reset_session()
		SbPrefs.set_tips_on(false)		# the guide only in t_coach
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
		for c in get_children():
			if c is StarbaseShop:
				c.queue_free()
		await _frames(2)
	get_tree().paused = false
	SbKit.motion_override = -1.0
	SbKit.fake_insets = null
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", "en")
	_wipe_prefs()
	SbPrefs.file_path = SbPrefs.DEFAULT_PATH
	SbPrefs.reread()
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	print("QShopTest: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


# ---------------------------------------------------------------- real input

func _pt(canvas: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * canvas


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _touch(idx: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = _pt(at)
	e.pressed = down
	_send(e)


func _drag(idx: int, at: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = _pt(at)
	e.relative = get_viewport().get_final_transform().basis_xform(rel)
	_send(e)


func _tap(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
	await _frames(2)


func _tap2(c: Control) -> void:
	var far := Vector2(4, get_viewport().get_visible_rect().size.y - 4)
	_touch(0, far, true)
	await _frames(1)
	_touch(1, c.get_global_rect().get_center(), true)
	await _frames(2)
	_touch(1, c.get_global_rect().get_center(), false)
	await _frames(1)
	_touch(0, far, false)
	await _frames(2)


func _escape() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = down
		_send(e)
		await _frames(1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp", PREFS + ".corrupt"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ---------------------------------------------------------------- setup helpers

func _setup(money: int, hp_frac: float) -> void:
	GameState.money = money
	player.max_shield = 2
	player.shield = 2.0
	player.weapon_levels = {0: 3, 1: 2, 2: 1}
	player.max_torpedoes = 3
	player.torpedo_count = 1
	player.torpedo_tier = 0
	player.speed_tier = 1
	player.energy_cells_bought = 0
	player.hp = int(round(float(player.max_hp) * hp_frac))


func _open(host: Node = self) -> StarbaseShop:
	var shop: StarbaseShop = SHOP.new()
	shop.player_ref = player
	host.add_child(shop)
	await _frames(4)
	await _secs(0.25)		# past any buy-block window and the arrive pops
	return shop


func _n(shop: Node, node_name: String) -> Control:
	return shop.find_child(node_name, true, false) as Control


## Brings a card's control into the visible part of the list (test setup, not a tap).
func _reveal(shop: StarbaseShop, c: Control) -> void:
	var list := shop._scroll.get_global_rect()
	for i in 40:
		var r := c.get_global_rect()
		if list.encloses(r):
			return
		shop._scroll.scroll_vertical += int(r.position.y - list.position.y - 20.0)
		shop._scroll_pos = float(shop._scroll.scroll_vertical)
		await _frames(1)


func _closed_counter(shop: StarbaseShop) -> Array:
	var n := [0]
	shop.closed.connect(func() -> void: n[0] += 1)
	return n


func _save_bytes() -> PackedByteArray:
	if FileAccess.file_exists("user://savegame.dat"):
		return FileAccess.get_file_as_bytes("user://savegame.dat")
	return PackedByteArray()


# ---------------------------------------------------------------- checks

func t_buy_suggested() -> bool:
	_setup(18450, 0.5)
	var shop := await _open()
	_check(shop._suggested == &"repair", "hull damaged: HULL REPAIR is the suggested card", str(shop._suggested))
	_check(shop._alien_sprite.texture.resource_path.ends_with("keeper_idle.png"), "art pass: Zibbo is idle when the shop opens", shop._alien_sprite.texture.resource_path)
	var first := shop._items_root.get_child(0) as Control
	_check(first.name == "ShopCard_repair", "the suggested card comes first in the list", first.name)
	var buy := _n(shop, "ShopBuy_repair")
	var price: int = shop._price_for(&"repair")
	var money0 := GameState.money
	var save0 := _save_bytes()
	var closed := _closed_counter(shop)
	await _reveal(shop, buy)
	await _tap(buy)
	_check(GameState.money == money0 - price and price == 80, "one tap on BUY charges the old price once (%d)" % price, "money %d -> %d" % [money0, GameState.money])
	_check(player.hp == player.max_hp, "HULL REPAIR restores the hull, as before")
	_check(_save_bytes() != save0 and _save_bytes().size() > 0, "the purchase was saved")
	_check(closed[0] == 0 and is_instance_valid(shop) and shop.is_inside_tree(), "buying does not close the shop")
	_check(shop._alien_sprite.texture == shop._keeper_tex("happy") and shop._keeper_tex("happy").resource_path.ends_with("keeper_happy.png"),
			"art pass: Zibbo is happy right after a purchase", shop._alien_sprite.texture.resource_path)
	var counter: SbKit.SbCounter = shop._money
	_check(counter.shown_value() != GameState.money, "the coin counter counts down (not there at once)", "shown %d" % counter.shown_value())
	await _secs(0.8)
	_check(counter.shown_value() == GameState.money, "the counter lands exactly on the new money", "%d vs %d" % [counter.shown_value(), GameState.money])
	await _secs(StarbaseShop.MOOD_SEC)
	_check(shop._alien_sprite.texture == shop._keeper_tex("idle") and shop._keeper_tex("idle").resource_path.ends_with("keeper_idle.png"),
			"art pass: Zibbo goes back to idle about a second later", shop._alien_sprite.texture.resource_path)
	_check(_n(shop, "ShopState_repair").visible and not buy.visible, "after the repair the card reads FULL, not a button")
	shop.queue_free()
	return true


func t_buy_picture() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var pic := _n(shop, "ShopPic_shield")
	await _reveal(shop, pic)
	var price: int = shop._price_for(&"shield")
	var money0 := GameState.money
	await _tap(pic)
	_check(GameState.money == money0 - price and player.max_shield == 3, "tapping the picture buys once, as before (shield 2 -> 3)", "money %d -> %d, shield %d" % [money0, GameState.money, player.max_shield])
	var pips: Variant = shop._row(&"shield")["pips"]
	_check(int(pips.get("have")) == 3 and int(pips.get("cap")) == 6, "the shield pips show 3 of 6")
	shop.queue_free()
	return true


func t_second_finger() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_power_beam")
	await _reveal(shop, buy)
	var price: int = shop._price_for(&"power_beam")
	var money0 := GameState.money
	await _tap2(buy)
	_check(GameState.money == money0 - price and int(player.weapon_levels[1]) == 3, "a second-finger tap on BUY buys exactly once", "money %d -> %d" % [money0, GameState.money])
	var lvl := _n(shop._row(&"power_beam")["card"], "Level") as Label
	_check(lvl.text == tr("LEVEL %d") % 3, "weapon level reads LEVEL 3 (no fraction)", lvl.text)
	shop.queue_free()
	return true


func t_cannot_afford() -> bool:
	_setup(35, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	var price: int = shop._price_for(&"shield")
	var word := _n(buy, "Word") as Label
	_check(buy.visible and word.visible and word.text == tr("NEED %s MORE") % SbKit.fmt_int(price - 35), "not affordable: the button stays and says how many coins are missing", word.text)
	var amount := _n(buy, "Amount") as Label
	_check(amount.text == SbKit.fmt_int(price) and not amount.text.contains("$"), "the price shows with the coin icon, never $", amount.text)
	await _tap(buy)
	_check(GameState.money == 35 and player.max_shield == 2, "tapping it buys nothing")
	var said: String = shop._bubble_label.text
	var broke: Array = []
	for l in StarbaseShop.ALIEN_LINES_BROKE:
		broke.append(tr(l))
	_check(broke.has(said), "the keeper says how to get more coins", said)
	_check(shop._alien_sprite.texture.resource_path.ends_with("keeper_sorry.png"), "art pass: Zibbo looks sorry on a need-more tap", shop._alien_sprite.texture.resource_path)
	shop.queue_free()
	return true


func t_full_and_maxed() -> bool:
	_setup(18450, 1.0)
	player.speed_tier = 3
	var shop := await _open()
	var chip := _n(shop, "ShopState_repair")
	_check(chip.visible and not _n(shop, "ShopBuy_repair").visible and (_n(chip, "StateWord") as Label).text == tr("FULL"), "full hull reads FULL with a tick, not a button")
	var speed := _n(shop, "ShopState_speed")
	_check(speed.visible and (_n(speed, "StateWord") as Label).text == tr("MAXED"), "a maxed upgrade reads MAXED")
	var last := shop._items_root.get_child(shop._items_root.get_child_count() - 1) as Control
	_check(last.name == "ShopCard_repair" or last.name == "ShopCard_speed", "full and maxed cards are listed last", last.name)
	var pic := _n(shop, "ShopPic_speed")
	await _reveal(shop, pic)
	var money0 := GameState.money
	await _tap(pic)
	_check(GameState.money == money0 and player.speed_tier == 3, "tapping a maxed picture buys nothing")
	_check(shop._alien_sprite.texture.resource_path.ends_with("keeper_sorry.png"), "art pass: Zibbo looks sorry on a maxed tap", shop._alien_sprite.texture.resource_path)
	shop.queue_free()
	return true


func t_swipe_never_buys() -> bool:
	_setup(50000, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	shop._scroll.scroll_vertical = 0
	shop._scroll_pos = 0.0
	await _frames(2)
	buy = shop._row(shop._items_root.get_child(0).name.trim_prefix("ShopCard_"))["button"]
	var start := buy.get_global_rect().get_center()
	var money0 := GameState.money
	_touch(0, start, true)
	await _frames(1)
	var p := start
	for i in 16:
		p += Vector2(0, -20)
		_drag(0, p, Vector2(0, -20))
		await _frames(1)
	_touch(0, p, false)
	await _frames(3)
	_check(shop._scroll.scroll_vertical > 150, "a finger-0 swipe that starts on BUY scrolls the list", str(shop._scroll.scroll_vertical))
	_check(GameState.money == money0, "the swipe bought nothing", "%d -> %d" % [money0, GameState.money])
	shop.queue_free()
	return true


func t_back_never_leaves() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var closed := _closed_counter(shop)
	var money0 := GameState.money
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	_check(closed[0] == 0 and is_instance_valid(shop) and shop.is_inside_tree() and GameState.money == money0, "Android back does not leave the shop or buy")
	await _escape()
	await _frames(2)
	_check(closed[0] == 0 and is_instance_valid(shop) and shop.is_inside_tree(), "Escape does not leave the shop")
	shop.queue_free()
	return true


func t_close_and_leave() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var closed := _closed_counter(shop)
	var x := _n(shop, "CloseButton")
	_check(x.size.x >= SbTheme.ICON_BUTTON.x and x.size.y >= SbTheme.ICON_BUTTON.y, "close X is at least 96x96", str(x.size))
	await _tap(x)
	await _frames(2)
	_check(closed[0] == 1 and not is_instance_valid(shop), "the X closes the shop and emits closed once", "closed=%d" % closed[0])
	shop = await _open()
	closed = _closed_counter(shop)
	var leave := _n(shop, "LeaveButton")
	await _tap(leave)
	await _frames(2)
	_check(closed[0] == 1 and not is_instance_valid(shop), "LEAVE closes the shop and emits closed once", "closed=%d" % closed[0])
	return true


func t_suggestion() -> bool:
	_setup(1000, 1.0)
	var shop := await _open()
	var best: StringName = &""
	var bp := 1 << 30
	for k in UPGRADES:
		var pr: int = shop._price_for(k)
		if pr >= 0 and pr <= 1000 and pr < bp:
			bp = pr
			best = k
	_check(shop._suggested == best, "full hull: the cheapest affordable upgrade is suggested (%s)" % best, str(shop._suggested))
	var tags := 0
	for row in shop._item_rows:
		if (row["tag"] as Control).visible:
			tags += 1
	_check(tags == 1 and (shop._row(best)["tag"] as Control).visible, "exactly one GOOD PICK tag, on that card")
	_check((shop._row(best)["button"] as SbKit.SbButton).kind == "primary", "its BUY is the one yellow button")
	_check(shop._item_rows.size() == 11 and shop._items_root.get_child_count() == 11, "all 11 items are shown")
	shop.queue_free()
	return true


func t_coach() -> bool:
	_wipe_prefs()
	SbPrefs.reread()
	SbPrefs.set_tips_on(true)
	_setup(18450, 0.5)
	var shop := await _open()
	await _secs(1.0)
	var c := SbCoach.current()
	_check(c != null and c.text() == tr("TAP BUY TO UPGRADE YOUR SHIP") and c.target == _n(shop, "ShopBuy_repair"), "first shop: the guide points at the suggested BUY", "up=%s" % (c != null))
	var money0 := GameState.money
	if c != null:
		await _tap(c.target)
	await _frames(2)
	_check(not SbCoach.is_up() and SbPrefs.is_seen(StarbaseShop.COACH_ID), "tapping BUY closes the guide and it is remembered")
	_check(GameState.money == money0 - 80, "the tap under the guide still bought once", "%d -> %d" % [money0, GameState.money])
	shop.queue_free()
	await _frames(2)
	SbCoach.reset_session()
	_setup(18450, 0.5)
	shop = await _open()
	await _secs(1.0)
	_check(not SbCoach.is_up(), "second shop: no guide")
	shop.queue_free()
	return true


func t_reduce_motion() -> bool:
	SbKit.motion_override = 0.0
	_setup(18450, 0.5)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_repair")
	await _reveal(shop, buy)
	await _tap(buy)
	_check(shop._money.shown_value() == GameState.money, "reduce motion: the counter shows the new money at once")
	_check(shop._alien_sprite.scale == Vector2.ONE and shop._alien_sprite.rotation == 0.0, "reduce motion: the keeper does not move")
	shop.queue_free()
	return true


func t_coop_flow() -> bool:
	_setup(2400, 1.0)
	player.add_to_group(&"player")
	var main := FakeMain.new()
	add_child(main)
	var partner := FakePartner.new()
	main.add_child(partner)
	main._partners = {2: partner}
	var client := FakeClient.new()
	add_child(client)
	var cs: Node = COOP.new()
	main.add_child(cs)
	cs.setup(main, client)
	client.shop_opened.emit(7, 2)
	await _frames(4)
	await _secs(0.25)
	var shop: StarbaseShop = cs._shop
	_check(shop != null and is_instance_valid(shop) and shop.top_reserve >= COOP.STRIP_H, "co-op: the same shop opens, with room for the partner strip")
	var strip: Control = cs._strip.find_child("PartnerStrip", true, false)
	var title: Control = shop.find_child("ShopTitle", true, false)
	_check(strip.get_global_rect().end.y <= title.get_global_rect().position.y, "co-op: the partner strip does not cover the shop title")
	client.shop_bought.emit(2, "power_beam")
	await _frames(2)
	_check(cs._strip_buy_label.text == tr("%s bought %s") % ["VIPER", tr("BEAM POWER UP")], "partner line uses the translated item name", cs._strip_buy_label.text)
	await _tap(_n(shop, "LeaveButton"))
	await _frames(3)
	_check(cs.ready_sent and cs._wait != null and is_instance_valid(cs._wait), "co-op LEAVE: ready sent and the wait screen is up")
	var back := cs._wait.find_child("BackToShop", true, false) as Control
	_check(back != null and back.size.y >= SbTheme.MIN_TOUCH.y, "BACK TO SHOP is a kit button at least 88 tall")
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(cs.ready_sent and is_instance_valid(cs._wait), "Android back on the wait screen changes nothing")
	await _tap(back)
	await _frames(3)
	_check(not cs.ready_sent and cs._shop != null and is_instance_valid(cs._shop), "BACK TO SHOP reopens the shop")
	client.shop_closed.emit()
	await _frames(3)
	_check(not cs.open and main.countdowns == 1 and cs._strip == null, "shop close: overlays gone, the countdown starts once")
	get_tree().paused = true
	main.queue_free()
	client.queue_free()
	player.remove_from_group(&"player")
	await _frames(2)
	return true


func t_beacon() -> bool:
	var vs := get_viewport().get_visible_rect().size
	var w := Node2D.new()
	add_child(w)
	var sb: Node = load("res://scripts/Starbase.gd").new()
	sb.position = Vector2(60, vs.y * 0.5)
	w.add_child(sb)
	await _frames(2)
	sb._place_beacon()
	var panel := sb.find_child("BeaconPanel", true, false) as Control
	var text := sb.find_child("BeaconText", true, false) as Label
	var r := panel.get_global_rect()
	_check(r.position.x >= 0.0 and r.end.x <= vs.x, "the beacon stays on screen when the station is near the edge", str(r))
	_check(text.text == tr("★ SHOP — TOUCH TO ENTER ★").replace("★", "").replace(" — ", ": ").strip_edges() and text.get_theme_font_size(&"font_size") >= SbTheme.SMALL, "beacon reads SHOP: TOUCH TO ENTER at a readable size", text.text)
	w.queue_free()
	return true


## Every text on the shop, co-op strip and wait screen fits, at the three canvases and four languages.
func t_layout() -> bool:
	SbKit.motion_override = 0.0
	var lang := get_node_or_null("/root/Lang")
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		SbKit.fake_insets = INSETS[size_name]
		var ins: Dictionary = INSETS[size_name]
		for code in ["en", "de", "he", "ja"]:
			if lang != null:
				lang.call("apply", code)
			var bad: Array[String] = []
			var seen := 0
			for money in [18450, 35]:
				_setup(money, 0.5 if money > 100 else 1.0)
				if money < 100:
					player.speed_tier = 3
				var shop: StarbaseShop = SHOP.new()
				shop.player_ref = player
				vp.add_child(shop)
				await _frames(4)
				var list_rect: Rect2 = shop._scroll.get_global_rect()
				# header and footer
				for n in ["ShopTitle", "CloseButton", "Coins", "CoinsNote", "SpeechText", "LeaveButton"]:
					var c := _n(shop, n)
					seen += 1
					var why := SbKit.overflow_reason(c) if (c is Label or c is Button) else ""
					if c.get_global_rect().position.y < float(ins.top) or c.get_global_rect().end.y > float(vp.size.y) - float(ins.bottom):
						why = "outside the safe area"
					if why != "":
						bad.append("%s %s: %s" % [money, n, why])
				var leave := _n(shop, "LeaveButton")
				if leave.get_global_rect().position.y - list_rect.end.y < SbTheme.SPACE_M:
					bad.append("LEAVE too close to the list")
				# every card, scrolled into view one after the other
				for row in shop._item_rows:
					var card: Control = row["card"]
					shop._scroll.scroll_vertical = int(card.position.y)
					await _frames(2)
					list_rect = shop._scroll.get_global_rect()
					for c in card.find_children("*", "Control", true, false):
						var cc := c as Control
						if not cc.is_visible_in_tree() or not (cc is Label or cc is Button):
							continue
						seen += 1
						var why2 := ""
						if list_rect.grow(2.0).encloses(cc.get_global_rect()):		# else: past the list edge at this scroll
							why2 = SbKit.overflow_reason(cc)
						if cc is Label and (cc as Label).get_theme_font_size(&"font_size") < SbTheme.SMALL:
							why2 = "font %d below SMALL" % (cc as Label).get_theme_font_size(&"font_size")
						if cc is Button and (cc.size.x < SbTheme.MIN_TOUCH.x or cc.size.y < SbTheme.MIN_TOUCH.y):
							why2 = "button smaller than 96x88 %s" % cc.size
						if why2 != "":
							bad.append("%s %s/%s '%s': %s" % [money, card.name, cc.name, str(cc.get("text")).left(20), why2])
					# the BUY line (BUY + coin + price) fits inside its button
					var b: Control = row["button"]
					if b.visible:
						var face := _n(b, "Face")
						if face.get_combined_minimum_size().x > b.size.x + 1.0:
							bad.append("%s %s: BUY line wider than the button" % [money, card.name])
				shop.queue_free()
				await _frames(2)
			# co-op strip and wait screen in this canvas
			_setup(2400, 1.0)
			player.add_to_group(&"player")
			var main := FakeMain.new()
			vp.add_child(main)
			var partner := FakePartner.new()
			partner.pilot_name = "MAXIMILIAN_1234"
			main.add_child(partner)
			main._partners = {2: partner}
			var client := FakeClient.new()
			vp.add_child(client)
			var cs: Node = COOP.new()
			main.add_child(cs)
			cs.setup(main, client)
			client.shop_opened.emit(7, 2)
			await _frames(2)
			for layer in [cs._strip, cs._shop]:
				layer.get_parent().remove_child(layer)
				vp.add_child(layer)
			client.shop_bought.emit(2, "torp_power")
			client.shop_timer.emit(24.0)
			await _frames(4)
			for n in ["PartnerState", "PartnerBought"]:
				var c := cs._strip.find_child(n, true, false) as Control
				seen += 1
				var why := SbKit.overflow_reason(c)
				if c.get_global_rect().position.y < float(ins.top):
					why = "under the status bar"
				if why != "":
					bad.append("strip %s '%s': %s" % [n, str(c.get("text")).left(24), why])
			var strip_end: float = (cs._strip.find_child("PartnerStrip", true, false) as Control).get_global_rect().end.y
			if strip_end > _n(cs._shop, "ShopTitle").get_global_rect().position.y:
				bad.append("strip covers the shop title (strip end %.0f, title %s)" % [strip_end, _n(cs._shop, "ShopTitle").get_global_rect()])
			var cshop: Node = cs._shop
			cshop.closed.emit()		# what LEAVE emits, so the wait screen is built here
			cshop.queue_free()
			await _frames(2)
			cs._wait.get_parent().remove_child(cs._wait)
			vp.add_child(cs._wait)
			await _frames(3)
			for n in ["WaitText", "BackToShop"]:
				var c := cs._wait.find_child(n, true, false) as Control
				seen += 1
				var why := SbKit.overflow_reason(c)
				if why != "":
					bad.append("wait %s: %s" % [n, why])
			client.shop_closed.emit()
			await _frames(2)
			main.queue_free()
			client.queue_free()
			player.remove_from_group(&"player")
			await _frames(2)
			_check(bad.is_empty() and seen > 120, "nothing clipped, under SMALL or outside the safe area: %s %s (%d texts)" % [size_name, code, seen], "; ".join(PackedStringArray(bad.slice(0, 4))))
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	if lang != null:
		lang.call("apply", "en")
	return true


# ---------------------------------------------------------------- review fixes (27/11)

## Two fingers down on BUY together (both real touches; finger 0 is also the engine's emulated mouse):
## exactly one purchase per gesture, coins down by one price only, whichever finger lifts first.
func t_two_fingers_buy() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_power_beam")
	await _reveal(shop, buy)
	var c := buy.get_global_rect().get_center()
	var price: int = shop._price_for(&"power_beam")
	var money0 := GameState.money
	var lvl0 := int(player.weapon_levels[1])
	_touch(0, c, true)
	_touch(1, c + Vector2(30, 0), true)
	await _frames(2)
	_touch(1, c + Vector2(30, 0), false)
	await _frames(1)
	_touch(0, c, false)
	await _frames(3)
	_check(GameState.money == money0 - price and int(player.weapon_levels[1]) == lvl0 + 1, "two fingers on BUY at once (second lifts first): exactly one purchase, coins down by one price", "money %d -> %d (price %d), level %d -> %d" % [money0, GameState.money, price, lvl0, int(player.weapon_levels[1])])
	await _secs(0.3)
	var price2: int = shop._price_for(&"power_beam")
	var money1 := GameState.money
	_touch(0, c, true)
	_touch(1, c + Vector2(-30, 0), true)
	await _frames(2)
	_touch(0, c, false)
	await _frames(1)
	_touch(1, c + Vector2(-30, 0), false)
	await _frames(3)
	_check(GameState.money == money1 - price2 and int(player.weapon_levels[1]) == lvl0 + 2, "two fingers on BUY at once (first lifts first): exactly one more purchase", "money %d -> %d (price %d)" % [money1, GameState.money, price2])
	shop.queue_free()
	return true


## Two fingers on LEAVE and on the X: the shop closes once.
func t_two_fingers_leave() -> bool:
	for btn_name in ["LeaveButton", "CloseButton"]:
		_setup(18450, 1.0)
		var shop := await _open()
		var closed := _closed_counter(shop)
		var b := _n(shop, btn_name)
		var c := b.get_global_rect().get_center()
		_touch(0, c, true)
		_touch(1, c + Vector2(6, 0), true)
		await _frames(2)
		_touch(1, c + Vector2(6, 0), false)
		_touch(0, c, false)
		await _frames(3)
		_check(closed[0] == 1, "two fingers on %s: closed emitted exactly once" % btn_name, "closed=%d" % closed[0])
		if is_instance_valid(shop):
			shop.queue_free()
		await _frames(2)
	return true


## A full item's picture and a BUY the player cannot afford give only their answer: the purchase path is not
## run (seen from outside: the game's random numbers are not touched, money and the save do not change).
func t_no_buy_path_when_full_or_short() -> bool:
	_setup(18450, 1.0)
	player.speed_tier = 3
	var shop := await _open()
	var pic := _n(shop, "ShopPic_speed")
	await _reveal(shop, pic)
	var money0 := GameState.money
	var save0 := _save_bytes()
	seed(4242)
	var expect := randi()
	seed(4242)
	await _tap(pic)
	var got := randi()
	_check(got == expect, "maxed picture: the tap does not run the purchase path (no random draw)")
	_check(GameState.money == money0 and _save_bytes() == save0, "maxed picture: no money change, no save")
	var maxed: Array = []
	for l in StarbaseShop.ALIEN_LINES_MAXED:
		maxed.append(tr(l))
	_check(maxed.has(shop._bubble_label.text), "maxed picture: the keeper says it is full", shop._bubble_label.text)
	shop.queue_free()
	await _frames(2)
	_setup(35, 1.0)
	shop = await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	save0 = _save_bytes()
	seed(777)
	expect = randi()
	seed(777)
	await _tap(buy)
	got = randi()
	_check(got == expect, "cannot afford: the BUY tap does not run the purchase path (no random draw)")
	_check(GameState.money == 35 and _save_bytes() == save0 and (_n(buy, "Word") as Label).visible, "cannot afford: no money change, no save, NEED MORE still shown")
	shop.queue_free()
	return true


## Two quick "cannot afford" taps: BUY ends where it started.
func t_cannot_afford_twice() -> bool:
	_setup(35, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	await _frames(2)
	var home := buy.position.x
	var c := buy.get_global_rect().get_center()
	_touch(0, c, true)
	await _frames(1)
	_touch(0, c, false)
	await _secs(0.07)
	_touch(0, c, true)
	await _frames(1)
	_touch(0, c, false)
	await _secs(0.6)
	_check(is_equal_approx(buy.position.x, home), "two quick cannot-afford taps leave BUY where it was", "dx %.2f" % (buy.position.x - home))
	shop.queue_free()
	return true


## Android back and Escape in the shop: still never leave, but nudge LEAVE (sound, colour flash, bump),
## with and without reduce motion. On the co-op wait screen back nudges BACK TO SHOP.
func t_back_nudges_leave() -> bool:
	for motion in [1.0, 0.0]:
		SbKit.motion_override = motion
		_setup(18450, 1.0)
		var shop := await _open()
		var closed := _closed_counter(shop)
		var leave := _n(shop, "LeaveButton")
		SbKit.sound_log.clear()
		get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		await _frames(1)
		var flashed := leave.modulate != Color.WHITE
		_check(shop.back_nudges == 1 and flashed and closed[0] == 0, "back (motion %.0f): LEAVE flashes, the shop stays" % motion, "nudges %d flashed %s" % [shop.back_nudges, flashed])
		var said: bool = not SbKit.sound_log.is_empty() and SbKit.sound_log.back()[0] == &"back"
		_check(said, "back (motion %.0f): the back sound answers the press" % motion)
		await _escape()
		await _frames(1)
		_check(shop.back_nudges == 2 and closed[0] == 0, "Escape (motion %.0f): nudges LEAVE once, the shop stays" % motion, "nudges %d" % shop.back_nudges)
		await _secs(0.5)
		_check(leave.modulate == Color.WHITE, "back (motion %.0f): the flash ends" % motion)
		shop.queue_free()
		await _frames(2)
	SbKit.motion_override = 1.0
	return true


## A card resize after the ship is gone, or while the shop is out of the tree, prices nothing and does not fail.
func t_resize_guard() -> bool:
	_setup(18450, 1.0)
	var temp: Player = load("res://scripts/Player.gd").new() as Player
	temp.position = Vector2(-600, -600)
	add_child(temp)
	await _frames(2)
	temp.process_mode = Node.PROCESS_MODE_DISABLED
	var shop: StarbaseShop = SHOP.new()
	shop.player_ref = temp
	add_child(shop)
	await _frames(4)
	temp.free()
	var errs := ErrCount.new()
	OS.add_logger(errs)
	for k in [&"sidekick", &"shield", &"power_beam"]:
		shop._on_buy_resized(k)
	var e1 := errs.n
	_check(e1 == 0, "resize with the ship freed: no script or engine error", "%d errors" % e1)
	remove_child(shop)
	shop.player_ref = player
	for k in [&"sidekick", &"shield"]:
		shop._on_buy_resized(k)
	_check(errs.n == e1, "resize with the shop out of the tree: no script or engine error", "%d errors" % (errs.n - e1))
	OS.remove_logger(errs)
	shop.free()
	return true


# ---------------------------------------------------------------- shop feel (27/11): purchase ceremonies

func _cers(shop: Node) -> Array:
	var out: Array = []
	var stack: Array = [shop]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is SbCeremony and not (n as SbCeremony).ended:
			out.append(n)
		for c in n.get_children(true):
			stack.append(c)
	return out


func _gain(shop: StarbaseShop, kind: StringName) -> Control:
	# clarity pass 27/11: the chip now shows in the card's level slot (only how it is found changed)
	return (shop._row(kind)["level_slot"] as Control).get_node_or_null("Gain") as Control


## Three BUY taps in a row as fast as real touches go (4 frames each), while the first ceremonies still run:
## exactly three purchases, coins down by the three prices, saved, one display showing 2 > 5.
func t_feel_three_fast() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	var money0 := GameState.money
	var paid := 0
	var c0: int = shop.ceremonies
	var save0 := _save_bytes()
	var overlap := 0
	for i in 3:
		paid += shop._price_for(&"shield")
		await _tap(buy)
		overlap = maxi(overlap, _cers(shop).size())
	var bay := _n(shop, "ShopBuy_torp_bay")
	await _reveal(shop, bay)
	paid += shop._price_for(&"torp_bay")
	await _tap(bay)
	var live := _cers(shop).size()
	_check(GameState.money == money0 - paid and player.max_shield == 5 and player.max_torpedoes == 4,
		"three fast BUY taps + one more card: exactly four purchases, coins down by their four prices",
		"money %d -> %d (paid %d), shield %d, bay %d" % [money0, GameState.money, paid, player.max_shield, player.max_torpedoes])
	_check(shop.ceremonies == c0 + 4 and live == 2, "every purchase started a ceremony; two cards celebrate at once", "ceremonies %d, live %d" % [shop.ceremonies - c0, live])
	_check(_save_bytes() != save0, "the purchases were saved while the ceremonies ran")
	await _secs(0.9)
	var g := _gain(shop, &"shield")
	var old_l := g.find_child("Old", true, false) as Label if g != null else null
	var nw := g.find_child("New", true, false) as SbKit.SbCounter if g != null else null
	_check(old_l != null and nw != null and old_l.text == "2" and nw.value == 5 and nw.shown_value() == 5,
		"fast repeats share one gain display, nothing dropped: shield 2 > 5", "%s > %s" % [old_l.text if old_l else "-", str(nw.shown_value()) if nw else "-"])
	var pips: Control = shop._row(&"shield")["pips"]
	_check(int(pips.get("hold")) == -1 and int(pips.get("have")) == 5, "after the pop the pips show all 5")
	await _secs(2.2)
	_check(_cers(shop).is_empty() and _gain(shop, &"shield") == null, "the ceremonies tidy themselves away")
	var pic: Control = shop._row(&"shield")["icon_btn"]
	_check(pic.scale == Vector2.ONE and pic.rotation == 0.0, "the picture ends exactly at rest", "%s %s" % [pic.scale, pic.rotation])
	shop.queue_free()
	return true


## LEAVE pressed while the ceremony is mid-charge: the shop leaves that frame, closed fires once, the purchase
## (money and ship) is already in the save.
func t_feel_leave_mid() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var closed := _closed_counter(shop)
	var buy := _n(shop, "ShopBuy_torp_power")
	await _reveal(shop, buy)
	var save0 := _save_bytes()
	await _tap(buy)
	var mid := _cers(shop).size() == 1 and not (_cers(shop)[0] as SbCeremony).popped
	var save1 := _save_bytes()
	var money1 := GameState.money
	var leave := _n(shop, "LeaveButton")
	var p := leave.get_global_rect().get_center()
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
	await _frames(1)
	_check(mid, "LEAVE is tapped while the ceremony still charges")
	_check(closed[0] == 1 and not is_instance_valid(shop), "LEAVE during a ceremony leaves at once (closed once, shop gone)", "closed=%d" % closed[0])
	_check(save1 != save0 and save1.size() > 0 and player.torpedo_tier == 1 and GameState.money == money1, "the purchase was saved before LEAVE, and stays")
	var txt := save1.get_string_from_utf8()
	_check(txt.contains(str(money1)), "the save holds the money after the purchase", str(money1))
	return true


## The chip shows exactly the change the purchase made on the ship, read from the ship itself before and after.
func t_feel_gain_is_real() -> bool:
	var reads: Dictionary = {
		&"shield": func() -> int: return player.max_shield,
		&"torp_bay": func() -> int: return player.max_torpedoes,
		&"torp_power": func() -> int: return int(Torpedo.TIER_DAMAGE[player.torpedo_tier]),
		&"charge": func() -> int: return int(round(player.max_charge)),
		&"power_phaser": func() -> int: return int(player.weapon_levels[0]),
		&"speed": func() -> int: return player.speed_tier,
	}
	for kind in reads:
		_setup(18450, 1.0)
		player.call("_apply_energy_cells")
		var shop := await _open()
		var buy := _n(shop, "ShopBuy_%s" % kind)
		await _reveal(shop, buy)
		var before: int = (reads[kind] as Callable).call()
		await _tap(buy)
		var after: int = (reads[kind] as Callable).call()
		await _secs(1.1)
		var g := _gain(shop, kind)
		var old_l := g.find_child("Old", true, false) as Label if g != null else null
		var nw := g.find_child("New", true, false) as SbKit.SbCounter if g != null else null
		var plus := g.find_child("Plus", true, false) as Label if g != null else null
		var ok := old_l != null and nw != null and after > before and old_l.text == SbKit.fmt_int(before) and nw.shown_value() == after
		if plus != null:
			ok = ok and plus.text == "+" + SbKit.fmt_int(after - before)
		_check(ok, "%s: the gain chip shows the real change %d > %d" % [kind, before, after],
			"chip %s > %s %s" % [old_l.text if old_l else "-", str(nw.shown_value()) if nw else "-", plus.text if plus else ""])
		shop.queue_free()
		await _frames(2)
	return true


## Repairs and refills keep the plain quick answer: no ceremony, PURCHASED! on the picture, a plain thank-you.
func t_feel_routine_plain() -> bool:
	_setup(18450, 0.5)
	var shop := await _open()
	var c0: int = shop.ceremonies
	for kind in [&"repair", &"torp_refill"]:
		var buy := _n(shop, "ShopBuy_%s" % kind)
		await _reveal(shop, buy)
		await _tap(buy)
		_check(shop.ceremonies == c0 and _cers(shop).is_empty() and shop.last_ceremony == "", "%s: no ceremony" % kind)
		var word := (shop._row(kind)["pic"] as Control).get_node_or_null("Bought")
		_check(word != null, "%s: PURCHASED! shows on the picture" % kind)
		_check(shop._bubble_label.text == tr(StarbaseShop.LINES_ROUTINE[kind]), "%s: the keeper gives the plain thank-you" % kind, shop._bubble_label.text)
	shop.queue_free()
	return true


## Reduce motion: the ceremony is an instant state change (new pips, final number, nothing moving, no dim).
func t_feel_reduce_motion() -> bool:
	_setup(18450, 1.0)
	SbKit.motion_override = 0.0
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	await _tap(buy)
	var pips: Control = shop._row(&"shield")["pips"]
	var g := _gain(shop, &"shield")
	var nw := g.find_child("New", true, false) as SbKit.SbCounter if g != null else null
	var pic: Control = shop._row(&"shield")["icon_btn"]
	_check(int(pips.get("hold")) == -1 and int(pips.get("have")) == 3, "reduce motion: the new pip is filled at once")
	_check(nw != null and nw.shown_value() == 3 and g.scale == Vector2.ONE, "reduce motion: the gain chip shows 3 at once, no pop")
	_check(pic.scale == Vector2.ONE and pic.rotation == 0.0, "reduce motion: the picture does not move")
	var aura: Control = shop._row(&"shield")["aura"]
	_check(int(aura.get("rings")) == 2, "reduce motion: the glow rings step up at once (3 of 6 = 2 rings)", str(aura.get("rings")))
	var sb := _n(shop, "ShopBuy_sidekick")
	await _reveal(shop, sb)
	await _tap(sb)
	var dark := false
	for c in shop._root.get_children(true):
		if c.name == "SbDim" and float(c.get("alpha")) > 0.0:
			dark = true
	_check(shop.last_ceremony == "big" and not dark, "reduce motion: a big buy does not dim the screen")
	await _free_sidekicks()
	SbKit.motion_override = 1.0
	shop.queue_free()
	return true


## Two fingers on BUY at once: one purchase, one ceremony.
func t_feel_two_fingers() -> bool:
	_setup(18450, 1.0)
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_speed")
	await _reveal(shop, buy)
	var c := buy.get_global_rect().get_center()
	var money0 := GameState.money
	var price: int = shop._price_for(&"speed")
	var c0: int = shop.ceremonies
	_touch(0, c, true)
	_touch(1, c + Vector2(30, 0), true)
	await _frames(2)
	_touch(1, c + Vector2(30, 0), false)
	await _frames(1)
	_touch(0, c, false)
	await _frames(3)
	_check(GameState.money == money0 - price and player.speed_tier == 2 and shop.ceremonies == c0 + 1, "two fingers on BUY: one purchase, one ceremony",
		"money %d -> %d, tier %d, ceremonies +%d" % [money0, GameState.money, player.speed_tier, shop.ceremonies - c0])
	shop.queue_free()
	return true


## Size: a cheap shield is small; a hire, a new shot colour and the last level are big. A big ceremony dims the
## screen but a tap on another card still buys at once (nothing takes taps), and Zibbo answers in kind.
func t_feel_big_never_blocks() -> bool:
	await _free_sidekicks()
	_setup(18450, 1.0)
	player.weapon_levels = {0: 5, 1: 2, 2: 1}
	var shop := await _open()
	var buy := _n(shop, "ShopBuy_shield")
	await _reveal(shop, buy)
	await _tap(buy)
	_check(shop.last_ceremony == "small" and StarbaseShop.LINES_SMALL.has(_untr(shop._bubble_label.text)), "shield 2 > 3 (552 coins) is a small buy with a friendly line", shop._bubble_label.text)
	var ph := _n(shop, "ShopBuy_power_phaser")
	await _reveal(shop, ph)
	await _tap(ph)
	_check(shop.last_ceremony == "big", "phaser 5 > 6 (shots turn from cyan to green) is a big buy")
	var sk := _n(shop, "ShopBuy_sidekick")
	await _reveal(shop, sk)
	await _tap(sk)
	await _frames(6)
	var dark := 0.0
	for c in shop._root.get_children(true):
		if c.name == "SbDim":
			dark = float(c.get("alpha"))
	_check(shop.last_ceremony == "big" and dark > 0.2, "the hire is big and dims the screen", "alpha %.2f" % dark)
	var big_line := StarbaseShop.LINES_BIG.has(_untr(shop._bubble_label.text))
	for pool in StarbaseShop.ALIEN_LINES_BUY:
		big_line = big_line or (pool as Array).has(_untr(shop._bubble_label.text))
	_check(big_line and not StarbaseShop.LINES_SMALL.has(_untr(shop._bubble_label.text)), "Zibbo gets excited for the big one", shop._bubble_label.text)
	var bay := _n(shop, "ShopBuy_torp_bay")
	await _reveal(shop, bay)
	var money0 := GameState.money
	var price: int = shop._price_for(&"torp_bay")
	await _tap(bay)
	_check(GameState.money == money0 - price and player.max_torpedoes == 4 and dark > 0.0, "a tap during the dim still buys at once", "money %d -> %d" % [money0, GameState.money])
	await _free_sidekicks()
	shop.queue_free()
	return true


func _free_sidekicks() -> void:
	for n in get_tree().get_nodes_in_group(&"sidekick"):
		n.remove_from_group(&"sidekick")
		n.queue_free()
	await _frames(1)


func _untr(shown: String) -> String:
	for pool in [StarbaseShop.LINES_SMALL, StarbaseShop.LINES_BIG] + StarbaseShop.ALIEN_LINES_BUY:
		for l in pool:
			if tr(l) == shown:
				return l
	return shown


## Counts errors the engine reports (script errors included) while it is added.
class ErrCount extends Logger:
	var n := 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		n += 1
