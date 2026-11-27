extends Node
## Look capture of the shop screens (quality pass 27/11, agent "shop"): solo shop (top, after a purchase, list end,
## cannot afford, maxed, first-visit guide, damaged hull), co-op shop (partner strip, wait screen) and the starbase
## beacon in flight. Saves JPGs into docs/quality/after/shop/<size>[-<lang>]/.
## Run (needs a window; sizes are exact because the window is made borderless at runtime):
##   godot --path . res://scenes/tools/quality/QShopView.tscn -- --qv=small|tall|tablet [--lang=de] [--qv_out=/abs/dir]
## Shop feel (27/11): add --qv_feel to capture only the purchase ceremonies, motion ON, as frame strips of a small
## buy (STRONGER SHIELD 2 > 3) and a big buy (TORPEDO WARHEAD 170 > 230, 1,955 coins) into
## docs/quality/after/shopfeel/<size>/ (strip_<buy>_full.jpg, strip_<buy>_card.jpg; each frame names its ms).
## Never writes the run save it does not own: it backs up and restores savegame.dat / .bak.

const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
## Fake safe insets in canvas px (same numbers as the kit test).
const INSETS := {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}
const SHOP := preload("res://scripts/StarbaseShop.gd")
const COOP := preload("res://scripts/net/CoopShop.gd")

var size_name := "tall"
var lang_code := "en"
var out_dir := ""
var _player: Node = null
var _backups: Dictionary = {}
var feel := false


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
		get_tree().paused = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--qv="):
			size_name = a.trim_prefix("--qv=")
		elif a.begins_with("--lang="):
			lang_code = a.trim_prefix("--lang=")
		elif a.begins_with("--qv_out="):
			out_dir = a.trim_prefix("--qv_out=")
		elif a == "--qv_feel":
			feel = true
	if out_dir == "" and feel:
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/shopfeel/" + size_name + ("" if lang_code == "en" else "-" + lang_code))
	if out_dir == "":
		var sub := size_name + ("" if lang_code == "en" else "-" + lang_code)
		out_dir = ProjectSettings.globalize_path("res://docs/quality/after/shop/" + sub)
	DirAccess.make_dir_recursive_absolute(out_dir)
	AudioServer.set_bus_mute(0, true)
	var tel := get_node_or_null("/root/Telemetry")
	if tel != null:
		tel.set("enabled", false)		# a capture never reports purchases
	_run.call_deferred()


func _run() -> void:
	for f in ["user://savegame.dat", "user://savegame.bak"]:
		if FileAccess.file_exists(f):
			_backups[f] = FileAccess.get_file_as_bytes(f)
	SbPrefs.file_path = "user://q_shop_view_prefs.cfg"
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	SbPrefs.reread()
	await _setup_window()
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", lang_code)
	SbKit.fake_insets = INSETS.get(size_name, INSETS["tall"])
	SbKit.motion_override = 0.0
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.12)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bgl := CanvasLayer.new()
	bgl.layer = -10
	bgl.add_child(bg)
	add_child(bgl)
	_player = load("res://scripts/Player.gd").new()
	_player.position = Vector2(-500, -500)
	add_child(_player)
	await _frames(3)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	if feel:
		await _feel()
	else:
		await _beacon()
		await _solo()
		await _coop()
	for f in _backups:
		var w := FileAccess.open(f, FileAccess.WRITE)
		w.store_buffer(_backups[f])
		w.close()
	if FileAccess.file_exists(SbPrefs.file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SbPrefs.file_path))
	print("QSHOPVIEW done -> ", out_dir)
	get_tree().quit(0)


func _setup_window() -> void:
	var want: Vector2i = SIZES.get(size_name, SIZES["tall"])
	var win: Window = get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 3:
		win.size = want
		win.position = Vector2i(0, 0)
		await _frames(6)
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().get_size() == want:
			return
	push_warning("framebuffer never matched %s" % want)


func _snap(state: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg(out_dir.path_join(state + ".jpg"), 0.88)
	print("QSHOTVIEW_SNAP ", state, " ", img.get_size())


func _setup_player(hp_frac: float) -> void:
	var p: Player = _player as Player
	p.max_shield = 2
	p.weapon_levels = {0: 3, 1: 2, 2: 1}
	p.max_torpedoes = 3
	p.torpedo_count = 1
	p.torpedo_tier = 0
	p.speed_tier = 1
	p.energy_cells_bought = 0
	p.hp = int(round(float(p.max_hp) * hp_frac))


func _open_shop() -> Node:
	var shop: CanvasLayer = SHOP.new()
	shop.player_ref = _player
	add_child(shop)
	await _frames(4)
	return shop


func _beacon() -> void:
	var w := Node2D.new()
	add_child(w)
	var vs := get_viewport().get_visible_rect().size
	var sb: Node = load("res://scripts/Starbase.gd").new()
	sb.position = Vector2(vs.x * 0.5, vs.y * 0.35)
	w.add_child(sb)
	var sb2: Node = load("res://scripts/Starbase.gd").new()
	sb2.position = Vector2(150, vs.y * 0.75)
	w.add_child(sb2)
	await _frames(2)
	sb.set_process(false)
	sb2.set_process(false)
	sb._place_beacon()
	sb2._place_beacon()
	await _snap("01_starbase_beacon")
	w.queue_free()
	await _frames(1)


func _solo() -> void:
	get_tree().paused = true
	GameState.money = 18450
	_setup_player(0.6)
	var shop: Node = await _open_shop()
	await _snap("02_shop_top_damaged")
	shop._try_coach()
	await _frames(2)
	await _snap("03_shop_first_visit_guide")
	SbCoach.dismiss_all()
	var sug: StringName = shop._suggested
	var row: Dictionary = shop._row(sug)
	shop._on_card_pressed(sug)
	SbKit.motion_override = 1.0
	await _frames(2)
	SbKit.motion_override = 0.0
	await _snap("04_shop_just_bought")
	shop._scroll.scroll_vertical = 100000
	await _frames(2)
	await _snap("05_shop_list_end")
	shop._scroll.scroll_vertical = 0
	shop.queue_free()
	await _frames(2)
	GameState.money = 35
	_setup_player(1.0)
	shop = await _open_shop()
	shop._on_card_pressed(&"shield")
	await _snap("06_shop_cannot_afford")
	shop.queue_free()
	await _frames(2)
	var p: Player = _player as Player
	p.max_shield = 6
	p.speed_tier = 3
	p.torpedo_tier = 3
	p.max_torpedoes = Player.TORPEDO_CAP
	p.torpedo_count = Player.TORPEDO_CAP
	GameState.money = 18450
	shop = await _open_shop()
	await _snap("07_shop_maxed_items")
	shop._scroll.scroll_vertical = 100000
	await _frames(2)
	await _snap("08_shop_maxed_list_end")
	shop.queue_free()
	await _frames(2)
	get_tree().paused = false


func _coop() -> void:
	GameState.money = 2400
	_setup_player(1.0)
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
	client.shop_bought.emit(2, "power_beam")
	client.shop_timer.emit(24.0)
	await _frames(2)
	await _snap("09_coop_shop")
	cs._shop._on_leave()
	await _frames(3)
	await _snap("10_coop_waiting")
	client.shop_state.emit(2, true)
	await _frames(2)
	await _snap("11_coop_partner_ready")
	client.shop_closed.emit()
	await _frames(2)
	main.queue_free()
	client.queue_free()
	get_tree().paused = false


## Frame times (ms after the tap) for the strips: before, charge, pop, gain counting, chip held, gone.
const FEEL_MS: Array = [0, 200, 380, 470, 560, 640, 760, 1000, 1500, 2700]


func _feel() -> void:
	get_tree().paused = true
	SbKit.motion_override = 1.0
	SbPrefs.set_tips_on(false)		# no first-visit guide over the cards
	var p: Player = _player as Player
	for buy in ["small", "big"]:
		GameState.money = 18450
		_setup_player(1.0)
		var kind: StringName = &"shield"
		if buy == "big":
			kind = &"torp_power"
			p.torpedo_tier = 1
		var shop: Node = await _open_shop()
		await _secs(0.6)		# the shop's own arrive is over
		var card: Control = shop._row(kind)["card"]
		var list: Rect2 = shop._scroll.get_global_rect()
		for i in 40:
			var r := card.get_global_rect()
			if list.encloses(r):
				break
			shop._scroll.scroll_vertical += int(r.position.y - list.position.y - 20.0)
			shop._scroll_pos = float(shop._scroll.scroll_vertical)
			await _frames(1)
		await _frames(3)
		var shots: Array = []
		var t0 := Time.get_ticks_msec()
		shop._on_card_pressed(kind)
		print("QSHOPVIEW feel ", buy, " ceremony=", shop.last_ceremony)
		for ms in FEEL_MS:
			while Time.get_ticks_msec() - t0 < int(ms):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var at := Time.get_ticks_msec() - t0
			shots.append([at, get_viewport().get_texture().get_image()])
		var scale := float(get_viewport().get_texture().get_image().get_size().x) / get_viewport().get_visible_rect().size.x
		var cr := card.get_global_rect().grow(40.0)
		var crop := Rect2i(Vector2i(cr.position * scale), Vector2i(cr.size * scale))
		_strip(shots, "strip_%s_full" % buy, Rect2i(), 360)
		_strip(shots, "strip_%s_card" % buy, crop, 0)
		shop.queue_free()
		await _frames(3)
	SbKit.motion_override = 0.0
	get_tree().paused = false


## Frames side by side, each with its ms written under it as white bars (no font in an Image: a tick count).
func _strip(shots: Array, file: String, crop: Rect2i, width: int) -> void:
	var tiles: Array = []
	for s in shots:
		var img: Image = (s[1] as Image).duplicate()
		img.convert(Image.FORMAT_RGB8)
		if crop.size.x > 0:
			crop = crop.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img = img.get_region(crop)
		if width > 0:
			img.resize(width, int(float(img.get_height()) * float(width) / float(img.get_width())), Image.INTERPOLATE_LANCZOS)
		tiles.append(img)
	var w: int = 0
	var h: int = 0
	for t in tiles:
		w += (t as Image).get_width() + 8
		h = maxi(h, (t as Image).get_height())
	var out := Image.create(w, h, false, Image.FORMAT_RGB8)
	out.fill(Color(0.2, 0.2, 0.2))
	var x := 0
	for t in tiles:
		out.blit_rect(t, Rect2i(Vector2i.ZERO, (t as Image).get_size()), Vector2i(x, 0))
		x += (t as Image).get_width() + 8
	out.save_jpg(out_dir.path_join(file + ".jpg"), 0.9)
	var ms: Array = []
	for s in shots:
		ms.append(str(s[0]))
	print("QSHOPVIEW_STRIP ", file, " ms=", ",".join(PackedStringArray(ms)), " size=", out.get_size())


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
