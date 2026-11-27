extends Node
class_name CoopShop
## CO-OP shared shop, phone side (docs/MULTIPLAYER_PLAN.md, "Co-op shop").
## Rule (Yaniv 11/11): when one enters both enter; the one who leaves first
## waits for the other. The server freezes the world for the whole visit.
##
## SHOP_OPEN  -> pause, open the normal StarbaseShop for this phone's ship
## LEAVE      -> tell the server READY, show "WAITING FOR <partner>" with a
##               BACK TO SHOP button (changing your mind is allowed)
## SHOP_CLOSE -> everything shut, Main's GET READY 3-2-1, the world runs
## A strip on top shows the partner: shopping / ready, what they bought, and
## the countdown when a matched game puts the slower player on the clock.

const StarbaseShopScript := preload("res://scripts/StarbaseShop.gd")
const ITEM_NAMES: Dictionary = {}   ## kind -> nicer text; empty: the shop's own translated titles are used (_item_title)
## Height of the partner strip; the shop keeps this much free under its safe top (StarbaseShop.top_reserve).
const STRIP_H: float = 120.0

var main: Node = null
var client: Node = null
var open: bool = false            ## Between SHOP_OPEN and SHOP_CLOSE
var ready_sent: bool = false      ## This phone has left the shop
var partner_ready: bool = false
var _shop: CanvasLayer = null
var _wait: CanvasLayer = null
var _strip: CanvasLayer = null
var _strip_label: Label = null
var _strip_buy_label: Label = null
var _wait_label: Label = null
var _last_buy: String = ""
var _timer_left: float = -1.0
var _base_id: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(m: Node, c: Node) -> void:
	main = m
	client = c
	c.shop_opened.connect(_on_opened)
	c.shop_state.connect(_on_state)
	c.shop_bought.connect(_on_bought)
	c.shop_timer.connect(_on_timer)
	c.shop_closed.connect(_on_closed)


func _exit_tree() -> void:
	# Main is reloading (respawn, sector jump): take the overlays with it.
	for n in [_shop, _wait, _strip]:
		if n != null and is_instance_valid(n):
			n.queue_free()


func _process(delta: float) -> void:
	if open and _timer_left >= 0.0:
		_timer_left = maxf(0.0, _timer_left - delta)
		_refresh_text()


func _partner_name() -> String:
	if main != null and "_partners" in main:
		for p in main._partners.values():
			if is_instance_valid(p) and str(p.pilot_name) != "":
				return str(p.pilot_name)
	return tr("PARTNER")


## The bought item's name in the player's language (the shop's own title keys), QUALITY_AUDIT Q-110.
func _item_title(item: String) -> String:
	if ITEM_NAMES.has(item):
		return str(ITEM_NAMES[item])
	var titles: Dictionary = StarbaseShopScript.ITEM_TITLES
	var key := StringName(item)
	if titles.has(key):
		return tr(str(titles[key]))
	return item.to_upper().replace("_", " ")


func _player() -> Node:
	return get_tree().get_first_node_in_group(&"player")


# --- Server events ---

func _on_opened(base_id: int, docker: int) -> void:
	if open:
		return
	open = true
	ready_sent = false
	partner_ready = false
	_last_buy = ""
	_timer_left = -1.0
	_base_id = base_id
	get_tree().paused = true
	var sb = client.puppets.get(base_id)
	if sb != null and is_instance_valid(sb) and sb.has_method("net_shop_opened"):
		sb.net_shop_opened()
	_build_strip()
	if docker != Net.my_peer:
		_last_buy = tr("%s docked at the starbase") % _partner_name()
	if _player() == null:
		# No ship to shop for (down): nothing to buy, do not hold the partner up.
		_leave()
		return
	_open_shop()
	_refresh_text()


func _on_state(peer: int, ready: bool) -> void:
	if peer == Net.my_peer:
		return
	partner_ready = ready
	_refresh_text()


func _on_bought(peer: int, item: String) -> void:
	if peer == Net.my_peer:
		return
	_last_buy = tr("%s bought %s") % [_partner_name(), _item_title(item)]
	_refresh_text()


func _on_timer(seconds: float) -> void:
	_timer_left = seconds
	_refresh_text()


func _on_closed() -> void:
	if not open:
		return
	open = false
	if _shop != null and is_instance_valid(_shop):
		if _shop.closed.is_connected(_leave):
			_shop.closed.disconnect(_leave)
		_shop.queue_free()
	_shop = null
	for n in [_wait, _strip]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_wait = null
	_strip = null
	var sb = client.puppets.get(_base_id)
	if sb != null and is_instance_valid(sb) and sb.has_method("_farewell"):
		sb._farewell()
	# The same GET READY 3-2-1 as single-player; Main unpauses when it ends.
	if main != null and is_instance_valid(main) and main.has_method("begin_resume_countdown"):
		main.begin_resume_countdown()
	else:
		get_tree().paused = false


# --- This phone ---

func _open_shop() -> void:
	if _wait != null and is_instance_valid(_wait):
		_wait.queue_free()
	_wait = null
	_shop = StarbaseShopScript.new()
	_shop.player_ref = _player()
	_shop.top_reserve = _strip_room()
	_shop.process_mode = Node.PROCESS_MODE_ALWAYS
	_shop.closed.connect(_leave)
	get_tree().root.add_child(_shop)


## LEAVE pressed (the shop frees itself): this phone is ready, now it waits.
func _leave() -> void:
	_shop = null
	if not open:
		return
	ready_sent = true
	Net.send(0, [Net.M.SHOP_READY, true])
	_build_wait()
	_refresh_text()


func _back_to_shop() -> void:
	if not open or _player() == null:
		return
	ready_sent = false
	Net.send(0, [Net.M.SHOP_READY, false])
	_open_shop()
	_refresh_text()


# --- Overlays (kit view, 27/11) ---

## Partner strip at the top of the safe area, above the shop (layer 110): "<name>: SHOPPING / READY" with the
## clock, and the last thing the partner bought. Never takes taps.
func _build_strip() -> void:
	_strip = CanvasLayer.new()
	_strip.layer = 110   # above the shop (100)
	_strip.process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "StripRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(root)
	var frame := SbKit.safe_frame(SbTheme.SPACE_XS)
	root.add_child(frame)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(col)
	var panel := SbKit.panel("panel")
	panel.name = "PartnerStrip"
	var st := SbKit.panel_style("panel")
	st.border_color = SbTheme.SECONDARY
	st.set_content_margin_all(SbTheme.SPACE_XS)
	st.content_margin_left = SbTheme.SPACE_M
	st.content_margin_right = SbTheme.SPACE_M
	panel.add_theme_stylebox_override(&"panel", st)
	panel.custom_minimum_size.y = STRIP_H - SbTheme.SPACE_XS
	col.add_child(panel)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", 0)
	panel.add_child(lines)
	_strip_label = SbKit.label("", SbTheme.SMALL, SbTheme.SECONDARY.lightened(0.35), "center", "line")
	_strip_label.name = "PartnerState"
	_strip_label.add_theme_font_override(&"font", SbTheme.strong_font())
	lines.add_child(_strip_label)
	_strip_buy_label = SbKit.label("", SbTheme.SMALL, SbTheme.TEXT, "center", "line")
	_strip_buy_label.name = "PartnerBought"
	lines.add_child(_strip_buy_label)
	get_tree().root.add_child(_strip)


## Height the shop keeps free for the strip: its real height (a long name or language can make it taller).
func _strip_room() -> float:
	var room: float = STRIP_H
	if _strip != null and is_instance_valid(_strip):
		var panel := _strip.find_child("PartnerStrip", true, false) as Control
		if panel != null:
			room = maxf(room, panel.get_combined_minimum_size().y + SbTheme.SPACE_XS)
	return room


## After LEAVE: "WAITING FOR <name>..." (or GET READY...) with BACK TO SHOP. Android back does nothing here
## (leaving the wait would be the same as going back to the shop, which needs a real tap).
func _build_wait() -> void:
	if _wait != null and is_instance_valid(_wait):
		return
	_wait = CanvasLayer.new()
	_wait.layer = 105
	_wait.process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "WaitRoot"
	root.theme = SbTheme.make_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_wait.add_child(root)
	var veil := ColorRect.new()
	veil.color = Color(SbTheme.BG, 0.88)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(veil)
	var frame := SbKit.safe_frame(SbTheme.SPACE_M)
	root.add_child(frame)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	var panel := SbKit.panel("panel")
	panel.name = "WaitPanel"
	panel.custom_minimum_size.x = minf(680.0, get_viewport().get_visible_rect().size.x - 2.0 * SbTheme.SPACE_L)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_L)
	panel.add_child(col)
	_wait_label = SbKit.label("", SbTheme.HEADING, SbTheme.TEXT, "center", "para")
	_wait_label.name = "WaitText"
	_wait_label.add_theme_font_override(&"font", SbTheme.strong_font())
	col.add_child(_wait_label)
	var to_shop: Control = null
	if _player() != null:
		var b := SbKit.button(tr("BACK TO SHOP"), "secondary")
		b.name = "BackToShop"
		b.pressed.connect(_back_to_shop)
		col.add_child(b)
		to_shop = b
	# Android back changes nothing here (it is the top screen, so the game under it stays quiet too); it only
	# nudges BACK TO SHOP when there is one.
	var back := SbKit.back_catcher()
	back.back_unhandled.connect(func() -> void:
		if to_shop != null and is_instance_valid(to_shop):
			SbKit.bump(to_shop, 0.12))
	_wait.add_child(back)
	get_tree().root.add_child(_wait)
	SbKit.pop_in(panel)


func _refresh_text() -> void:
	var who: String = _partner_name()
	var clock: String = "   %d" % int(ceil(_timer_left)) if _timer_left >= 0.0 else ""
	if _strip_label != null and is_instance_valid(_strip_label):
		var state: String = tr("%s: READY") % who if partner_ready else tr("%s: SHOPPING") % who
		SbKit.set_text(_strip_label, state + clock)
		_strip_label.add_theme_color_override(&"font_color", SbTheme.GOOD if partner_ready else SbTheme.SECONDARY.lightened(0.35))
	if _strip_buy_label != null and is_instance_valid(_strip_buy_label):
		SbKit.set_text(_strip_buy_label, _last_buy)
		_strip_buy_label.visible = _last_buy != ""
	if _wait_label != null and is_instance_valid(_wait_label):
		SbKit.set_text(_wait_label, (tr("GET READY...") if partner_ready else tr("WAITING FOR %s...") % who) + clock)
