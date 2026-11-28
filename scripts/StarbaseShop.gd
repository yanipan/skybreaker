extends CanvasLayer
class_name StarbaseShop
## Modal shop overlay opened by Starbase.gd (solo) and scripts/net/CoopShop.gd (co-op). The player browses and
## buys several items in one visit, then LEAVE (or the X) closes the shop and emits `closed`. Each starbase is one
## shopping session.
##
## MONEY RULE: the money code is unchanged by the 27/11 view rebuild: PRICE_SCALE, _price_for, _base_price_for,
## _power_price_for_weapon, _weapon_level, _on_buy (checks, Player change, money, telemetry, net, sound, save) and
## _apply_purchase, plus the scroll guard (_input, _buy_blocked) that stops a swipe from buying. Everything else in
## this file is the VIEW around them and only reads GameState and the Player.
##
## VIEW (docs/UI_KIT.md): a fixed header (title, close X, the keeper with his speech bubble, the coin counter and a
## line saying coins are earned by flying), a scrolling grid of item cards (picture, name, one short line, level
## pips or "LEVEL 3", a BUY button with the coin icon and price), and a fixed footer with LEAVE well below the list.
## One card is suggested (hull damaged -> repair, else the cheapest affordable upgrade). A purchase is a small
## ceremony that never blocks a tap: coins fly from the counter to the card, the counter counts down, the pips
## fill with a pop and the keeper hops. Everything moves through SbKit, so reduce-motion turns it off.
## SHOP FEEL (27/11, ~/FleetDuel/docs/REEL_9_FOR_SKYBREAKER.md + REEL_PURCHASE_FEEL_FOR_SKYBREAKER.md): an UPGRADE
## gets an SbCeremony on its picture (charge while the coins fly, flash + bounce as they land, pips fill then, the
## gain chip "old > new" counts up from the real numbers in _stat_for). "big" buys (_is_big: a hire, the last
## level, a new weapon colour, CER_BIG_PRICE or more) charge longer, bounce higher, burst with light and dim the
## rest of the screen for a moment. Repairs and refills keep the plain quick answer. The picture's glow rings
## show the level (_aura_for). Zibbo's line fits the buy (_cer_line, existing lines only). All of it starts AFTER
## _on_buy has bought, charged and saved; nothing in it can delay or block a tap.
## Sound hooks (another agent): _feel_purchase, _feel_cannot_afford, _feel_maxed, _feel_shop_open,
## _feel_shop_leave do the visual part only; the purchase sound is still played by _on_buy.

signal closed

const TEX_REPAIR := preload("res://assets/sprites/shop/buyhullrepair.png")
const TEX_SHIELD := preload("res://assets/sprites/shop/buyshieldupgrade.png")
const TEX_MISSILE := preload("res://assets/sprites/shop/buymissiles.png")
const TEX_WARHEAD := preload("res://assets/sprites/shop/buytorpedowarhead.png")
const TEX_TORP := preload("res://assets/sprites/shop/buytorpedo.png")
const TEX_TORP_BAY := preload("res://assets/sprites/shop/buytorpedobay.png")
const TEX_SPEED := preload("res://assets/sprites/shop/upgradeshipspeed.png")
const TEX_PHASER := preload("res://assets/sprites/shop/buyphaserweaons.png")
const TEX_BEAM := preload("res://assets/sprites/shop/buybeamweapons.png")
const TEX_SIDEKICK := preload("res://assets/sprites/shop/buysidekick.png")
const TEX_ENERGY := preload("res://assets/sprites/shop/buyenergycell.png")

## The keeper. alien1 is the only existing portrait without banknotes or cash piles (alien2..4 throw money and
## were dropped: parent panel, QUALITY_AUDIT Q-068). keeper_<mood>.png (idle, happy, sorry) replace it when they
## exist; until then every mood uses alien1 and the mood shows through motion only.
const KEEPER_FALLBACK := preload("res://assets/sprites/shop/alien1.png")
const KEEPER_PATH := "res://assets/sprites/shop/keeper_%s.png"

## English title key of every item (also used by CoopShop for the partner line).
const ITEM_TITLES: Dictionary = {
	&"repair": "HULL REPAIR", &"shield": "STRONGER SHIELD", &"power_phaser": "PHASER POWER UP",
	&"power_beam": "BEAM POWER UP", &"power_missile": "MISSILE POWER UP", &"torp_refill": "TORPEDO REFILL",
	&"torp_bay": "TORPEDO BAY", &"torp_power": "TORPEDO WARHEAD", &"speed": "THRUSTER UPGRADE",
	&"charge": "ENERGY CELL", &"sidekick": "SIDEKICK",
}
## Items in their original order: [kind, one short line a child understands, picture].
const ITEMS: Array = [
	[&"repair", "Fixes all damage on your ship.", TEX_REPAIR],
	[&"shield", "Your shield blocks one more hit.", TEX_SHIELD],
	[&"power_phaser", "Your phaser hits harder.", TEX_PHASER],
	[&"power_beam", "Your beam hits harder.", TEX_BEAM],
	[&"power_missile", "Your missiles hit harder.", TEX_MISSILE],
	[&"torp_refill", "Fills your torpedoes back up.", TEX_TORP],
	[&"torp_bay", "Carry one more torpedo.", TEX_TORP_BAY],
	[&"torp_power", "Bigger torpedo blasts.", TEX_WARHEAD],
	[&"speed", "Your ship flies faster.", TEX_SPEED],
	[&"charge", "Your weapons fire for longer.", TEX_ENERGY],
	[&"sidekick", "Pepper flies with you, even if you say no.", TEX_SIDEKICK],
]
## Art round (28/11, art review finding 1): every card shows the cartoon icon set (ui/icons_q, the same
## Arcade Cel look as Zibbo, Kai and the HUD) instead of the dark painted pictures in ITEMS, which stay as
## the fallback. The shield and thruster cards no longer show the orange ship (that is Pepper, the sidekick);
## the sidekick card shows Pepper's orange ship on purpose. The three torpedo cards share one icon, so the
## bay gets a "+" badge and the warhead a blast behind it. Picture only: ITEMS, prices and buying are as before.
const CARD_ICON_PATH := "res://assets/sprites/ui/icons_q/%s.png"
const CARD_ICON: Dictionary = {
	&"repair": "repair", &"shield": "shield", &"power_phaser": "phaser", &"power_beam": "beam",
	&"power_missile": "missile", &"torp_refill": "torpedo", &"torp_bay": "torpedo", &"torp_power": "torpedo",
	&"speed": "speed", &"charge": "energy", &"sidekick": "sidekick",
}
const CARD_BADGE: Dictionary = {&"torp_bay": "plus", &"torp_power": "blast"}
## Space around a cel icon on its plate (the painted pictures filled the plate edge to edge).
const CARD_ICON_INSET := 16.0
## The GOOD PICK tag sits this far up, across the plate's top edge, so it no longer covers a cel icon.
const CARD_TAG_LIFT := 26.0
## Never the suggested item: they are not upgrades.
const NOT_SUGGESTED: Array[StringName] = [&"repair", &"torp_refill"]
const COACH_ID := "shop_buy"
const PIC_H := 150.0
const BUY_H := 96.0
const MIN_CARD_W := 320.0
const MOOD_SEC := 1.4

# Greetings shown when the shop opens. One picked at random.
const ALIEN_LINES_GREET: Array = [
	"My favorite customer is back!",
	"What would you like to buy today?",
	"Welcome, pilot! New parts just landed.",
	"Ahhh, a discerning pilot. I have just the thing.",
	"Good to see you, pilot! Want to upgrade?",
]

# Post-purchase lines, one array per keeper excitement stage (0..3): ship talk, never wallet or cash talk
# (parent panel, Q-067).
const ALIEN_LINES_BUY: Array = [
	[
		"Excellent choice. You won't regret it.",
		"Pleasure doing business.",
		"That one's a classic. Tested in three nebulas.",
		"Your ship looks stronger already!",
		"Great pick, pilot!",
	],
	[
		"Now THAT is a serious upgrade!",
		"Ohhh, you have good taste, pilot.",
		"Your ship is getting tough!",
		"Your hull thanks you!",
		"You and I, we are going to be great friends.",
	],
	[
		"YES! This is what I'm talking about!",
		"You're really going for it today, aren't you?",
		"Your ship is shining!",
		"The enemies will not know what hit them!",
	],
	[
		"BEST. CUSTOMER. EVER.",
		"I'm naming my next child after you!",
		"Stop, stop, you're making me cry happy tears!",
		"Forget the war, you and I should open a chain!",
		"This ship is ready for anything now!",
	],
]

# Shop feel: the keeper's answer fits the size of the buy (existing lines of ALIEN_LINES_BUY only, so every one is
# already translated). Repairs and refills get a plain thank-you.
const LINES_ROUTINE: Dictionary = {&"repair": "Your hull thanks you!", &"torp_refill": "Pleasure doing business."}
const LINES_SMALL: Array = [
	"Great pick, pilot!",
	"Your ship looks stronger already!",
	"Excellent choice. You won't regret it.",
	"Your ship is getting tough!",
	"That one's a classic. Tested in three nebulas.",
]
const LINES_BIG: Array = [
	"Now THAT is a serious upgrade!",
	"YES! This is what I'm talking about!",
	"Your ship is shining!",
	"The enemies will not know what hit them!",
	"This ship is ready for anything now!",
]
## Weapon cards: index into Player.WeaponType for the level and tier colour.
const WEAPON_SLOT: Dictionary = {&"power_phaser": 0, &"power_beam": 1, &"power_missile": 2}

# Not enough coins: say how to get more (Q-029).
const ALIEN_LINES_BROKE: Array = [
	"Fly one more sector to earn more coins!",
	"Collect coins out there, then come back!",
	"Window shopping is free, my friend.",
	"Not enough coins yet. Keep flying!",
]

# The item is already at its top level.
const ALIEN_LINES_MAXED: Array = [
	"You already have the best of that one!",
	"That slot is full, pilot. Try another.",
	"Even I cannot sell you what you already own!",
]

var player_ref: Node = null
## Co-op: room kept free at the top for CoopShop's partner strip. Set before the shop enters the tree.
var top_reserve: float = 0.0

var _root: Control
var _money: SbKit.SbCounter
var _items_root: GridContainer
var _leave_btn: Button
var _close_btn: Button
var _fade: Control
var _list_box: Control

# The keeper and his speech bubble.
var _alien_sprite: TextureRect = null
var _alien_stage: int = 0
var _bubble: PanelContainer = null
var _bubble_label: Label = null
var _keeper_cache: Dictionary = {}
var _mood_gen: int = 0

var _item_rows: Array = []   ## original item order; each a Dictionary of the card's nodes (see _add_item)
var _suggested: StringName = &""
var _pending_msg: String = ""
## Back presses answered with the LEAVE nudge (tests read it).
var back_nudges: int = 0
var _no_line: int = 0		## next keeper line for a full / too expensive tap (view only)
var _first_refresh: bool = true
var _line_next: String = ""		## shop feel: the keeper line for the purchase being answered (see _say_line)
var _cer_lines: int = 0			## rotates the size-fitted lines (no call on the game's random numbers)
var _hop_big: bool = false		## the next happy hop is the big one
## Shop feel: ceremonies started (tests read it), and the kind of the last one ("small" / "big" / "").
var ceremonies: int = 0
var last_ceremony: String = ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_order_cards()
	_refresh_all()
	_feel_shop_open()
	_offer_coach()


## Touch scroll (6/11). Most of the scroll area is buttons (icons + BUY), and a
## drag that began on a button never reached the ScrollContainer, so the first
## swipe often did nothing. The shop now scrolls itself from _input (before the
## GUI) wherever the finger lands; a drag past DRAG_START_PX becomes a scroll
## and blocks the BUY that the release would otherwise trigger.
const DRAG_START_PX: float = 14.0
var _scroll: ScrollContainer = null
var _drag_idx: int = -1
var _drag_start_y: float = 0.0
var _drag_last_y: float = 0.0
var _drag_scrolling: bool = false
var _fling_v: float = 0.0           ## px/s, decays after release
var _scroll_pos: float = 0.0        ## float shadow of scroll_vertical (int)
var _buy_blocked_until_ms: int = 0


func _input(event: InputEvent) -> void:
	if _scroll == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _drag_idx == -1 and _scroll.get_global_rect().has_point(event.position):
				_drag_idx = event.index
				_drag_start_y = event.position.y
				_drag_last_y = event.position.y
				_drag_scrolling = false
				_fling_v = 0.0
				_scroll_pos = float(_scroll.scroll_vertical)
		elif event.index == _drag_idx:
			if _drag_scrolling:
				_buy_blocked_until_ms = Time.get_ticks_msec() + 200
			_drag_idx = -1
			_drag_scrolling = false
	elif event is InputEventScreenDrag and event.index == _drag_idx:
		if not _drag_scrolling and absf(event.position.y - _drag_start_y) > DRAG_START_PX:
			_drag_scrolling = true
			_drag_last_y = event.position.y
		if _drag_scrolling:
			var dy: float = event.position.y - _drag_last_y
			_drag_last_y = event.position.y
			_scroll_by(-dy)
			if event.velocity != Vector2.ZERO:
				_fling_v = -event.velocity.y
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN) \
			and _scroll.get_global_rect().has_point(event.position):
		_scroll_pos = float(_scroll.scroll_vertical)
		_scroll_by(-80.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 80.0)
		get_viewport().set_input_as_handled()


func _scroll_by(px: float) -> void:
	var vbar: VScrollBar = _scroll.get_v_scroll_bar()
	var max_y: float = maxf(0.0, vbar.max_value - vbar.page)
	# Something else moved the list (scrollbar, focus): follow it.
	if absf(_scroll_pos - float(_scroll.scroll_vertical)) > 1.0:
		_scroll_pos = float(_scroll.scroll_vertical)
	_scroll_pos = clampf(_scroll_pos + px, 0.0, max_y)
	_scroll.scroll_vertical = int(round(_scroll_pos))


func _buy_blocked() -> bool:
	return _drag_scrolling or Time.get_ticks_msec() < _buy_blocked_until_ms


func _process(delta: float) -> void:
	# Fling: keep gliding after release, decaying quickly.
	if _scroll != null and _drag_idx == -1 and absf(_fling_v) > 20.0:
		_scroll_by(_fling_v * delta)
		_fling_v *= pow(0.04, delta)
	if _fade != null and _scroll != null:
		var vbar: VScrollBar = _scroll.get_v_scroll_bar()
		_fade.visible = vbar.max_value - vbar.page > float(_scroll.scroll_vertical) + 4.0


# ================================================================ view: build

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "ShopRoot"
	_root.theme = SbTheme.make_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_root)
	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.color = Color(SbTheme.BG, 1.0 - SbTheme.VEIL_SEE_THROUGH)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(veil)
	var frame := SbKit.safe_frame(SbTheme.SPACE_M)
	_root.add_child(frame)
	var col := VBoxContainer.new()
	col.name = "Column"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	frame.add_child(col)
	if top_reserve > 0.0:
		var keep := Control.new()
		keep.name = "PartnerStripRoom"
		keep.custom_minimum_size = Vector2(0, top_reserve)
		keep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(keep)
	col.add_child(_build_title_row())
	col.add_child(_build_keeper_row())
	col.add_child(_build_list())
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, SbTheme.SPACE_M)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var foot := HBoxContainer.new()
	foot.name = "Footer"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	_leave_btn = SbKit.button(tr("✕  LEAVE STARBASE").replace("✕", "").strip_edges(), "danger")
	_leave_btn.name = "LeaveButton"
	_leave_btn.custom_minimum_size.x = 440.0
	_leave_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	_leave_btn.pressed.connect(_on_leave)
	foot.add_child(_leave_btn)
	for it in ITEMS:
		_add_item(ITEM_TITLES[it[0]], it[1], it[0], it[2])
	var back := SbKit.back_catcher()
	back.back_unhandled.connect(_on_back)
	add_child(back)
	_list_box.resized.connect(_relayout)
	_relayout()
	# Greet the player with a random welcome line.
	_say_line(ALIEN_LINES_GREET[randi() % ALIEN_LINES_GREET.size()])


func _build_title_row() -> Control:
	var head := HBoxContainer.new()
	head.name = "TitleRow"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var pad := Control.new()		# keeps the title centred against the X
	pad.custom_minimum_size = SbTheme.ICON_BUTTON
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(pad)
	var title := SbKit.title(tr("★ STARBASE SHOP ★").replace("★", "").strip_edges(), SbTheme.TITLE)
	title.name = "ShopTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_close_btn = SbKit.icon_button("close", "CloseButton")
	_close_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	_close_btn.pressed.connect(_on_leave)
	head.add_child(_close_btn)
	return head


func _build_keeper_row() -> Control:
	var row := HBoxContainer.new()
	row.name = "KeeperRow"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	_alien_sprite = TextureRect.new()
	_alien_sprite.name = "Keeper"
	_alien_sprite.texture = _keeper_tex("idle")
	_alien_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_alien_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_alien_sprite.custom_minimum_size = Vector2(220, 220)
	_alien_sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_alien_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 1024 px portrait drawn at about 190: trilinear (the .import makes mipmaps) so it does not alias.
	_alien_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(_alien_sprite)
	var info := VBoxContainer.new()
	info.name = "Info"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_constant_override(&"separation", 0)
	row.add_child(info)
	var money_row := HBoxContainer.new()
	money_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_row.alignment = BoxContainer.ALIGNMENT_END if SbTheme.is_rtl() else BoxContainer.ALIGNMENT_BEGIN
	info.add_child(money_row)
	_money = SbKit.counter(GameState.money, "money", SbTheme.HEADING)
	_money.name = "Coins"
	_money.tick_sound = true		# count_tick while the coins roll
	money_row.add_child(_money)
	var note := SbKit.label(tr("Earn coins by flying. Never real money."), SbTheme.SMALL, SbTheme.MUTED, "start", "para")
	note.name = "CoinsNote"
	info.add_child(note)
	_bubble = PanelContainer.new()
	_bubble.name = "Speech"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bs := SbKit.panel_style("inset")
	bs.border_color = SbTheme.SECONDARY
	bs.set_content_margin_all(SbTheme.SPACE_XS)
	bs.content_margin_left = SbTheme.SPACE_S
	bs.content_margin_right = SbTheme.SPACE_S
	_bubble.add_theme_stylebox_override(&"panel", bs)
	_bubble_label = SbKit.label("", SbTheme.SMALL, SbTheme.TEXT, "center", "para")
	_bubble_label.name = "SpeechText"
	_bubble.add_child(_bubble_label)
	info.add_child(_bubble)
	return row


func _build_list() -> Control:
	# The list sits in a plain box so a fade can lie over its bottom edge ("there is more below").
	_list_box = Control.new()
	_list_box.name = "ListBox"
	_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.name = "ShopList"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	scroll.process_mode = Node.PROCESS_MODE_ALWAYS
	# Scrolling is done by _input; the container's own drag (emulated mouse)
	# would double it, so it ignores pointer events. Children still get them.
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_scrollbar(scroll.get_v_scroll_bar())
	_list_box.add_child(scroll)
	_scroll = scroll
	var pad := MarginContainer.new()		# room for card outlines and the press squash
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		pad.add_theme_constant_override(side, SbTheme.SPACE_XS)
	scroll.add_child(pad)
	_items_root = GridContainer.new()
	_items_root.name = "Cards"
	_items_root.columns = 2
	_items_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items_root.add_theme_constant_override(&"h_separation", SbTheme.SPACE_S)
	_items_root.add_theme_constant_override(&"v_separation", SbTheme.SPACE_M)
	pad.add_child(_items_root)
	var fade := TextureRect.new()
	fade.name = "MoreBelow"
	var grad := Gradient.new()
	grad.set_color(0, Color(SbTheme.BG, 0.0))
	grad.set_color(1, Color(SbTheme.BG, 1.0 - SbTheme.VEIL_SEE_THROUGH))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	fade.texture = gt
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.anchor_left = 0.0
	fade.anchor_right = 1.0
	fade.anchor_top = 1.0
	fade.anchor_bottom = 1.0
	fade.offset_top = -float(SbTheme.SPACE_XL)
	fade.offset_right = -16.0		# keep the scrollbar clear
	_list_box.add_child(fade)
	_fade = fade
	return _list_box


func _style_scrollbar(vb: VScrollBar) -> void:
	vb.custom_minimum_size.x = 12.0
	var track := StyleBoxFlat.new()
	track.bg_color = Color(SbTheme.PANEL, 0.6)
	track.set_corner_radius_all(6)
	var grab := StyleBoxFlat.new()
	grab.bg_color = SbTheme.MUTED
	grab.set_corner_radius_all(6)
	vb.add_theme_stylebox_override(&"scroll", track)
	for st in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		vb.add_theme_stylebox_override(st, grab)


## Two cards a row on phones, three when the list is wide enough (tablets).
func _relayout() -> void:
	if _items_root == null or _list_box == null:
		return
	var w: float = _list_box.size.x
	var cols: int = 3 if w >= 3.0 * MIN_CARD_W + 2.0 * SbTheme.SPACE_S + 40.0 else 2
	if _items_root.columns != cols:
		_items_root.columns = cols


func _add_item(item_name: String, item_desc: String, kind: StringName, icon: Texture2D) -> void:
	var card := SbKit.panel("card")
	card.name = "ShopCard_%s" % kind
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.process_mode = Node.PROCESS_MODE_ALWAYS
	var card_style := card.get_theme_stylebox(&"panel") as StyleBoxFlat
	card_style.set_content_margin_all(SbTheme.SPACE_S)
	_items_root.add_child(card)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	card.add_child(box)

	# Picture on a flat plate. Tapping it still buys, exactly like before (QUALITY_AUDIT Q-058 is an owner
	# decision); it squashes while pressed so the tap reads as a button press.
	var pic := Control.new()
	pic.name = "Picture"
	pic.custom_minimum_size = Vector2(0, PIC_H)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	var plate := SbKit.panel("inset")
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.add_child(plate)
	var aura := SbCeremony.Aura.new()		# glow rings for the level, behind the picture
	pic.add_child(aura)
	var icon_btn: TextureButton = null
	if icon != null:
		var art: Texture2D = card_art(kind, icon)
		var cel: bool = art != icon
		icon_btn = TextureButton.new()
		icon_btn.name = "ShopPic_%s" % kind
		icon_btn.texture_normal = art
		icon_btn.ignore_texture_size = true
		icon_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		icon_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var inset: float = CARD_ICON_INSET if cel else SbTheme.SPACE_XS
		for side in [SIDE_LEFT, SIDE_TOP]:
			icon_btn.set_offset(side, inset)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]:
			icon_btn.set_offset(side, -inset)
		if cel and CARD_BADGE.has(kind):
			icon_btn.add_child(_CardBadge.new(String(CARD_BADGE[kind])))
		icon_btn.process_mode = Node.PROCESS_MODE_ALWAYS
		icon_btn.focus_mode = Control.FOCUS_NONE
		icon_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon_btn.pressed.connect(_on_card_pressed.bind(kind))
		icon_btn.button_down.connect(_pic_squash.bind(icon_btn, true))
		icon_btn.button_up.connect(_pic_squash.bind(icon_btn, false))
		pic.add_child(icon_btn)
	var tag := _make_tag(tr("GOOD PICK"))
	tag.name = "GoodPick"
	tag.visible = false
	if icon != null and card_art(kind, icon) != icon:
		tag.position.y = -CARD_TAG_LIFT		# art round: on the plate's top edge, off the cel icon
	pic.add_child(tag)

	var name_label := SbKit.label(tr(item_name), SbTheme.BODY, SbTheme.TEXT, "center", "line")
	name_label.name = "Name"
	name_label.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(name_label)
	var desc_label := SbKit.label(tr(item_desc), SbTheme.SMALL, SbTheme.MUTED, "center", "para")
	desc_label.name = "Line"
	box.add_child(desc_label)

	# Clarity pass 27/11: the level row sits in its own slot, and the purchase's gain chip ("170 > 230 +60")
	# shows IN that slot in place of the level for its two seconds, so it covers no words (it sat on the
	# description before, kid panel B frame 73). The slot is as tall as the chip.
	var level_slot := Control.new()
	level_slot.name = "LevelSlot"
	level_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_slot.custom_minimum_size.y = GAIN_SLOT_H
	box.add_child(level_slot)
	var level_row := HBoxContainer.new()
	level_row.name = "LevelRow"
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_slot.add_child(level_row)
	level_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_slot.child_entered_tree.connect(_on_gain_slot_child.bind(level_row, true))
	level_slot.child_exiting_tree.connect(_on_gain_slot_child.bind(level_row, false))
	var pips := _Pips.new()
	pips.name = "Pips"
	pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_child(pips)
	var level_label := SbKit.label("", SbTheme.SMALL, SbTheme.PRIMARY, "center", "line")
	level_label.name = "Level"
	level_label.add_theme_font_override(&"font", SbTheme.strong_font())
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_child(level_label)

	var push := Control.new()		# BUY sits on the bottom edge of every card in a row
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(push)

	var button: SbKit.SbButton = SbKit.button("", "secondary")
	button.name = "ShopBuy_%s" % kind
	button.custom_minimum_size = Vector2(SbTheme.MIN_TOUCH.x, BUY_H)
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.pressed.connect(_on_card_pressed.bind(kind))
	box.add_child(button)
	var inner := VBoxContainer.new()
	inner.name = "Face"
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override(&"separation", 0)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = SbTheme.SPACE_S
	inner.offset_right = -SbTheme.SPACE_S
	inner.offset_top = SbTheme.SPACE_XS
	inner.offset_bottom = -(SbTheme.SPACE_XS + 6)
	button.add_child(inner)
	# "NEED 120 MORE" sits on its own line above the price; BUY sits in the price line ("BUY (coin) 255").
	var word := SbKit.label("", SbTheme.SMALL, SbTheme.WARNING, "center", "line")
	word.name = "Word"
	word.add_theme_font_override(&"font", SbTheme.strong_font())
	inner.add_child(word)
	var price_row := HBoxContainer.new()
	price_row.name = "Price"
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	inner.add_child(price_row)
	var buy_word := Label.new()
	buy_word.name = "BuyWord"
	buy_word.text = tr("BUY")
	buy_word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	buy_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buy_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	buy_word.add_theme_font_override(&"font", SbTheme.strong_font())
	buy_word.add_theme_font_size_override(&"font_size", SbTheme.BUTTON)
	price_row.add_child(buy_word)
	var coin_box := HBoxContainer.new()
	coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_box.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	price_row.add_child(coin_box)
	coin_box.add_child(SbKit.icon("coin", 34.0))
	var price_label := Label.new()
	price_label.name = "Amount"
	price_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.add_theme_font_override(&"font", SbTheme.strong_font())
	price_label.add_theme_font_size_override(&"font_size", SbTheme.BODY)
	coin_box.add_child(price_label)
	inner.minimum_size_changed.connect(_fit_button.bind(button, inner))
	button.resized.connect(_on_buy_resized.bind(kind))

	# MAX / FULL / HIRED: a flat status, not a button.
	var chip := PanelContainer.new()
	chip.name = "ShopState_%s" % kind
	chip.custom_minimum_size = Vector2(0, SbTheme.MIN_TOUCH.y)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := SbKit.panel_style("inset")
	cs.border_color = SbTheme.GOOD
	cs.set_content_margin_all(SbTheme.SPACE_XS)
	chip.add_theme_stylebox_override(&"panel", cs)
	var chip_row := HBoxContainer.new()
	chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	chip.add_child(chip_row)
	chip_row.add_child(SbKit.icon("check", 40.0, SbTheme.GOOD))
	var chip_label := SbKit.label("", SbTheme.BUTTON, SbTheme.GOOD, "center", "line")
	chip_label.name = "StateWord"
	chip_label.add_theme_font_override(&"font", SbTheme.strong_font())
	chip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_row.add_child(chip_label)
	chip.visible = false
	box.add_child(chip)

	_item_rows.append({
		"kind": kind,
		"card": card,
		"card_style": card_style,
		"pic": pic,
		"tag": tag,
		"name_label": name_label,
		"base_name": tr(item_name),
		"desc_label": desc_label,
		"level_slot": level_slot,
		"pips": pips,
		"level_label": level_label,
		"button": button,
		"word": word,
		"buy_word": buy_word,
		"price_label": price_label,
		"chip": chip,
		"chip_label": chip_label,
		"icon_btn": icon_btn,
		"look": "",
		"shown": -1,
		"aura": aura,
		"price": -1,		## the price on the button now (what the next tap pays)
		"stat": {},			## _stat_for at the last refresh (the "old" side of the gain)
		"cer": null,		## the running SbCeremony
		"cer_hold": -1,		## while a ceremony charges: the pips draw this many until its pop
	})


## Height of the level slot: the gain chip (HEADING number on an inset) fits inside it.
const GAIN_SLOT_H: float = 64.0


## The gain chip came into (or leaves) a card's level slot: the level row steps aside while it shows.
func _on_gain_slot_child(child: Node, level_row: Control, entering: bool) -> void:
	if child == level_row or not is_instance_valid(level_row):
		return
	level_row.modulate.a = 0.0 if entering else 1.0


## A small rounded "GOOD PICK" tag in the picture's corner (inside the list, so it scrolls and clips with it).
func _make_tag(text: String) -> PanelContainer:
	var tag := PanelContainer.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = SbTheme.GOOD
	s.set_corner_radius_all(SbTheme.RADIUS)
	s.set_border_width_all(SbTheme.OUTLINE_W)
	s.border_color = SbTheme.OUTLINE
	s.content_margin_left = SbTheme.SPACE_S
	s.content_margin_right = SbTheme.SPACE_S
	s.content_margin_top = 2
	s.content_margin_bottom = 4
	tag.add_theme_stylebox_override(&"panel", s)
	var l := SbKit.label(text, SbTheme.SMALL, SbTheme.OUTLINE, "center", "line")
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.add_child(l)
	tag.position = Vector2(SbTheme.SPACE_XS, SbTheme.SPACE_XS)
	tag.resized.connect(func() -> void: tag.size = tag.get_combined_minimum_size())
	return tag


func _on_buy_resized(kind: StringName) -> void:
	# A resize can arrive while the shop leaves the tree or after the ship is gone: pricing then needs
	# get_tree() and a live Player, so it waits for the next refresh instead.
	if not is_inside_tree() or _player() == null:
		return
	var row: Dictionary = _row(kind)
	if not row.is_empty() and row["look"] != "need" and row["look"] != "max" and row["look"] != "":
		_fit_buy_row(row, _price_for(kind))


func _fit_button(button: Button, inner: Control) -> void:
	if not is_instance_valid(button) or not is_instance_valid(inner):
		return
	button.custom_minimum_size.y = maxf(BUY_H, inner.get_combined_minimum_size().y + SbTheme.SPACE_XS * 2.0 + 6.0)


## Order once when the shop opens (never after, so nothing moves under a finger): the suggested card, then what
## the player can buy, then what costs too much, then what is already full. Nothing is hidden.
func _order_cards() -> void:
	_suggested = _suggest_kind()
	var order: Array = []
	for i in _item_rows.size():
		var row: Dictionary = _item_rows[i]
		var price: int = _price_for(row["kind"])
		var group: int = 1
		if row["kind"] == _suggested:
			group = 0
		elif price < 0:
			group = 3
		elif GameState.money < price:
			group = 2
		order.append([group, i, row["card"]])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for j in order.size():
		_items_root.move_child(order[j][2] as Node, j)


## Safe Player read (a freed ship would make a typed assignment fail).
func _player() -> Player:
	if player_ref == null or not is_instance_valid(player_ref):
		return null
	return player_ref as Player


## One suggested item from simple facts: hull damaged -> repair (when affordable); else the cheapest affordable
## upgrade. &"" when nothing can be bought.
func _suggest_kind() -> StringName:
	var p: Player = _player()
	if p != null and p.hp < p.max_hp:
		var rp: int = _price_for(&"repair")
		if rp >= 0 and GameState.money >= rp:
			return &"repair"
	var best: StringName = &""
	var best_price: int = 1 << 30
	for row in _item_rows:
		var kind: StringName = row["kind"]
		if NOT_SUGGESTED.has(kind):
			continue
		var price: int = _price_for(kind)
		if price >= 0 and GameState.money >= price and price < best_price:
			best = kind
			best_price = price
	return best


## What the level row shows for `kind`: {mode: "pips" | "level" | "bar" | "none", have, cap}.
func _level_info(kind: StringName) -> Dictionary:
	var p: Player = _player()
	if p == null:
		return {"mode": "none", "have": 0, "cap": 0}
	match kind:
		&"repair":
			return {"mode": "bar", "have": p.hp, "cap": maxi(1, p.max_hp)}
		&"shield":
			return {"mode": "pips", "have": p.max_shield, "cap": 6}
		&"power_phaser":
			return {"mode": "level", "have": _weapon_level(p, 0), "cap": p.max_power_level}
		&"power_beam":
			return {"mode": "level", "have": _weapon_level(p, 1), "cap": p.max_power_level}
		&"power_missile":
			return {"mode": "level", "have": _weapon_level(p, 2), "cap": p.max_power_level}
		&"torp_refill":
			return {"mode": "pips", "have": p.torpedo_count, "cap": p.max_torpedoes}
		&"torp_bay":
			return {"mode": "pips", "have": p.max_torpedoes, "cap": Player.TORPEDO_CAP}
		&"torp_power":
			return {"mode": "pips", "have": p.torpedo_tier, "cap": Player.TORPEDO_TIER_MAX}
		&"speed":
			return {"mode": "pips", "have": p.speed_tier, "cap": 3}
		&"charge":
			return {"mode": "pips", "have": p.energy_cells_bought, "cap": Player.ENERGY_CELL_MAX}
	return {"mode": "none", "have": 0, "cap": 0}


# ================================================================ pricing (unchanged money code)

## 20/11: every upgrade costs 15% more (rounded to 5). Yaniv's playtest: buying
## felt too easy, and recorded runs end sectors 16 to 20 with 14,000 to 38,000
## unspent. Repairs and torpedo refills are NOT raised: they are what a player
## in trouble buys, and making survival dearer would punish the wrong people.
## The ladders below are the BASE prices; change this one number to retune.
const PRICE_SCALE: float = 1.15
const PRICE_SCALE_EXEMPT: Array[StringName] = [&"repair", &"torp_refill"]


## What the shop charges for `kind` right now, or -1 when it is not for sale.
func _price_for(kind: StringName) -> int:
	var base: int = _base_price_for(kind)
	if base < 0 or PRICE_SCALE_EXEMPT.has(kind):
		return base
	return int(round(float(base) * PRICE_SCALE / 5.0)) * 5


func _base_price_for(kind: StringName) -> int:
	var p: Player = player_ref as Player
	match kind:
		&"repair":
			# Hide the option entirely when the player is already at full HP —
			# nothing to repair, so we mark it as 100% in the UI.
			if p != null and p.hp >= p.max_hp:
				return -1
			return 80
		&"shield":
			# Caps at 6
			var lvl: int = (p.max_shield - 1) if p != null else 0
			var ladder: Array = [220, 420, 700, 1000, 1400]   # cap 6 (9/11: +1)
			if lvl >= ladder.size():
				return -1
			return int(ladder[lvl])
		&"power_phaser":
			return _power_price_for_weapon(p, 0)
		&"power_beam":
			return _power_price_for_weapon(p, 1)
		&"power_missile":
			return _power_price_for_weapon(p, 2)
		&"torp_refill":
			return 140
		&"torp_bay":
			# Cap at Player.TORPEDO_CAP (base 2 + 6 bays)
			var t_cap: int = (p.max_torpedoes - 2) if p != null else 0
			var t_ladder: Array = [320, 520, 780, 1050, 1400, 1800, 2300, 2900]   # cap 10 (9/11: +2)
			if t_cap >= t_ladder.size():
				return -1
			return int(t_ladder[t_cap])
		&"torp_power":
			# Three warhead levels (Player.TORPEDO_TIER_MAX)
			var tt: int = p.torpedo_tier if p != null else 0
			var w_ladder: Array = [900, 1700, 2800]
			if tt >= w_ladder.size():
				return -1
			return int(w_ladder[tt])
		&"speed":
			# Capped at tier 3
			var st: int = p.speed_tier if p != null else 0
			var s_ladder: Array = [380, 580, 860]
			if st >= s_ladder.size():
				return -1
			return int(s_ladder[st])
		&"charge":
			# Cap at Player.ENERGY_CELL_MAX cells; price ramps so each cell
			# is meaningfully more expensive than the last.
			var cells: int = p.energy_cells_bought if p != null else 0
			var c_ladder: Array = [300, 520, 800, 1200, 1650, 2200, 2800, 3500]   # cap 8 (9/11: +2)
			if cells >= c_ladder.size():
				return -1
			return int(c_ladder[cells])
		&"sidekick":
			# Premium one-time hire. If a sidekick is already on the field,
			# the slot is full — return -1 so the row reads as MAXED.
			if get_tree().get_first_node_in_group(&"sidekick") != null:
				return -1
			return 1500
	return -1


## Read a single weapon's slot level safely (handles missing dict, missing
## key, missing player). Used by both pricing and label refresh.
func _weapon_level(p: Player, weapon: int) -> int:
	if p == null:
		return 1
	if "weapon_levels" in p and p.weapon_levels is Dictionary and p.weapon_levels.has(weapon):
		return int(p.weapon_levels[weapon])
	return int(p.power_level)


## Per-weapon power-up price. Reads the slot level out of player.weapon_levels
## (falls back to the legacy single power_level for safety) and indexes into
## the same fixed ladder the old generic "power" button used. Returns -1 once
## that specific weapon hits the max — its row reads as MAXED while the other
## two stay buyable.
func _power_price_for_weapon(p: Player, weapon: int) -> int:
	if p == null:
		return 180
	var pl: int = 1
	if "weapon_levels" in p and p.weapon_levels is Dictionary and p.weapon_levels.has(weapon):
		pl = int(p.weapon_levels[weapon])
	else:
		pl = int(p.power_level)
	if pl >= p.max_power_level:
		return -1
	# Ladder bumped +15% from [180, 300, 460, 660, 900] to balance the more
	# common drops + the fact that there are now three independent slots to
	# pour money into.
	var fixed: Array = [210, 345, 530, 760, 1035]
	if pl - 1 < fixed.size():
		return int(fixed[pl - 1])
	return 1035 + (pl - 5) * 415



# ================================================================ view: refresh

## Brings every card, the coin counter and the suggestion up to date. Called on open and after every purchase.
func _refresh_all() -> void:
	if _money != null:
		_money.set_value(GameState.money, not _first_refresh)
	_suggested = _suggest_kind()
	for row in _item_rows:
		var kind: StringName = row["kind"]
		var price: int = _price_for(kind)
		var look: String = "buy"
		if price < 0:
			look = "max"
		elif GameState.money < price:
			look = "need"
		elif kind == _suggested:
			look = "suggest"
		_set_look(row, look, price)
		_set_level(row)
		row["price"] = price
		row["stat"] = _stat_for(kind)
		if int(row["cer_hold"]) < 0:
			_update_aura(row)
		var picked: bool = kind == _suggested
		(row["tag"] as Control).visible = picked
		var cs: StyleBoxFlat = row["card_style"]
		cs.border_color = SbTheme.PRIMARY if picked else SbTheme.OUTLINE
		var icon_btn: TextureButton = row.get("icon_btn")
		if icon_btn != null:
			icon_btn.modulate = Color(1, 1, 1, 0.75) if look == "max" else Color.WHITE
			icon_btn.set_meta(&"sb_max", look == "max")
	_first_refresh = false


## The BUY button (or the status chip) of one card. look: "suggest" (the one yellow BUY), "buy", "need"
## (stays readable and says how many coins are missing), "max" (FULL / HIRED / MAXED status, not a button).
func _set_look(row: Dictionary, look: String, price: int) -> void:
	var btn: SbKit.SbButton = row["button"]
	var chip: Control = row["chip"]
	row["look"] = look
	btn.visible = look != "max"
	chip.visible = look == "max"
	if look == "max":
		var kind: StringName = row["kind"]
		var word: String = tr("MAXED")
		if kind == &"repair":
			word = tr("FULL")
		elif kind == &"sidekick":
			word = tr("HIRED")
		SbKit.set_text(row["chip_label"], word)
		return
	var bkind: String = "secondary"
	if look == "suggest":
		bkind = "primary"
	elif look == "need":
		bkind = "quiet"
	if btn.kind != bkind:
		btn.kind = bkind
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			btn.add_theme_stylebox_override(StringName(state), SbKit.button_style(bkind, state))
		btn.queue_redraw()
	var fg: Color = SbTheme.OUTLINE if bkind == "primary" else SbTheme.TEXT
	var word_label: Label = row["word"]
	var buy_word: Label = row["buy_word"]
	var price_label: Label = row["price_label"]
	word_label.visible = look == "need"
	buy_word.visible = look != "need"
	# Clarity pass 27/11: one number on a card the player cannot afford yet: "NEED 360 MORE" alone. The price
	# under it ("395") made two numbers on one button (kid panel B, frames 76 / 127); it comes back with BUY.
	# The price line keeps its place (fully transparent), so the button keeps the same shape in every state.
	(buy_word.get_parent() as Control).modulate.a = 0.0 if look == "need" else 1.0
	if look == "need":
		SbKit.set_text(word_label, tr("NEED %s MORE") % SbKit.fmt_int(price - GameState.money))
		_color(price_label, SbTheme.MONEY, true)
	else:
		_color(buy_word, fg, bkind != "primary")
		_color(price_label, fg, bkind != "primary")
		_fit_buy_row(row, price)
	price_label.text = SbKit.fmt_int(price)


## "BUY (coin) 1,035" on one line: the words shrink together down to SMALL if a language makes them too wide.
func _fit_buy_row(row: Dictionary, price: int) -> void:
	var btn: Control = row["button"]
	var buy_word: Label = row["buy_word"]
	var price_label: Label = row["price_label"]
	var room: float = btn.size.x - 2.0 * SbTheme.SPACE_S - 34.0 - SbTheme.SPACE_S - SbTheme.SPACE_XS - 2.0 * SbTheme.TEXT_OUTLINE
	var f: Font = SbTheme.strong_font()
	var px: int = SbTheme.BUTTON
	while px > SbTheme.SMALL and room > 0.0 and f.get_string_size(buy_word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
			+ f.get_string_size(SbKit.fmt_int(price), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px = SbTheme.smaller(px)
	buy_word.add_theme_font_size_override(&"font_size", px)
	price_label.add_theme_font_size_override(&"font_size", px)


func _color(l: Label, c: Color, outlined: bool) -> void:
	l.add_theme_color_override(&"font_color", c)
	l.add_theme_constant_override(&"outline_size", SbTheme.TEXT_OUTLINE if outlined else 0)


func _set_level(row: Dictionary) -> void:
	var info: Dictionary = _level_info(row["kind"])
	var pips: _Pips = row["pips"]
	var level_label: Label = row["level_label"]
	var mode: String = info["mode"]
	var have: int = int(info["have"])
	pips.visible = mode == "pips" or mode == "bar"
	level_label.visible = mode == "level"
	if pips.visible:
		pips.set_state(mode, have, int(info["cap"]))
		pips.hold = int(row["cer_hold"])		# a charging ceremony fills the new pip at its pop
	if level_label.visible:
		SbKit.set_text(level_label, tr("LEVEL %d") % have)
	var before: int = int(row["shown"])
	row["shown"] = have
	if int(row["cer_hold"]) >= 0:
		return		# the ceremony pops the pip / level at its pop (_cer_pop)
	if before >= 0 and have > before and not _first_refresh:
		if mode == "pips":
			pips.pop_at(have - 1)
		elif mode == "level":
			SbKit.bump(level_label, 0.35)
		elif mode == "bar":
			SbKit.bump(pips, 0.1)


# ================================================================ purchase handling (unchanged money code)

## BUY and the picture both come here. The money path is _on_buy, untouched. A full item or one the player
## cannot afford never reaches it (at 8796069 those controls were disabled): it only gets the "maxed" or
## "need more" answer, with a keeper line picked in turn (no call on the game's random numbers).
func _on_card_pressed(kind: StringName) -> void:
	if _buy_blocked():
		return
	var price: int = _price_for(kind)
	if price < 0:
		_say_line(ALIEN_LINES_MAXED[_no_line % ALIEN_LINES_MAXED.size()])
		_no_line += 1
		_feel_maxed(kind)
		return
	if GameState.money < price:
		_say_line(ALIEN_LINES_BROKE[_no_line % ALIEN_LINES_BROKE.size()])
		_no_line += 1
		_feel_cannot_afford(kind)
		return
	_on_buy(kind)


func _on_buy(kind: StringName) -> void:
	# A swipe that started on a card is a scroll, not a purchase.
	if _buy_blocked():
		return
	var price: int = _price_for(kind)
	# Maxed-out item — trader has nothing left to sell on this slot
	if price < 0:
		_say_line(ALIEN_LINES_MAXED[randi() % ALIEN_LINES_MAXED.size()])
		return
	# Player can't afford it — broke jab
	if GameState.money < price:
		_say_line(ALIEN_LINES_BROKE[randi() % ALIEN_LINES_BROKE.size()])
		return
	if not _apply_purchase(kind):
		return
	# Deduct money manually (GameState.add_money is for gains)
	GameState.money -= price
	EventBus.money_changed.emit(GameState.money)
	Telemetry.track("shop_purchase", {"item": String(kind), "price": price})
	if Net.is_client():
		Net.send(0, [Net.M.SHOP_BUY, String(kind)])
	AudioManager.play_pickup(&"shop_buy")
	_show_message(tr("PURCHASED!"), Color(0.55, 1.0, 0.65))
	_bounce_icon(kind)
	_advance_alien()
	# Persist immediately so a shop-then-quit sequence never loses the
	# purchase. _apply_purchase only mutates the live Player (the carry slot
	# was consumed on spawn), so snapshot it into carry_* before saving.
	if player_ref != null and is_instance_valid(player_ref):
		GameState.snapshot_player(player_ref)
	GameState.save_run_state()
	# Trader thank-you line, scaling with the (now-advanced) excitement stage
	var stage_lines: Array = ALIEN_LINES_BUY[clamp(_alien_stage, 0, ALIEN_LINES_BUY.size() - 1)]
	_say_line(stage_lines[randi() % stage_lines.size()])
	_refresh_all()


## The keeper's speech bubble. An empty line hides it.
func _say_line(line: String) -> void:
	if _bubble == null or _bubble_label == null:
		return
	if _line_next != "":
		# shop feel: _on_buy's thank-you (picked by excitement stage) is swapped for one that fits the buy
		line = _line_next
		_line_next = ""
	if line == "":
		_bubble.visible = false
		return
	_bubble.visible = true
	SbKit.set_text(_bubble_label, tr(line))
	SbKit.pop_in(_bubble, 0.0, 0.92, 0.18)


## One step more excited per purchase (the line pool in _on_buy), and the keeper hops.
func _advance_alien() -> void:
	_alien_stage = mini(ALIEN_LINES_BUY.size() - 1, _alien_stage + 1)
	_set_keeper_mood("happy")


## Called by _on_buy right after a purchase: the visual ceremony.
func _bounce_icon(kind: StringName) -> void:
	_feel_purchase(kind)


func _apply_purchase(kind: StringName) -> bool:
	var p: Player = player_ref as Player
	if p == null:
		return false
	match kind:
		&"repair":
			p.hp = p.max_hp
		&"shield":
			p.max_shield += 1
			p.shield = float(p.max_shield)
		&"power_phaser":
			if p.has_method("add_power_to_weapon"):
				p.add_power_to_weapon(0)
			else:
				return false
		&"power_beam":
			if p.has_method("add_power_to_weapon"):
				p.add_power_to_weapon(1)
			else:
				return false
		&"power_missile":
			if p.has_method("add_power_to_weapon"):
				p.add_power_to_weapon(2)
			else:
				return false
		&"torp_refill":
			p.torpedo_count = p.max_torpedoes
		&"torp_bay":
			if p.max_torpedoes >= Player.TORPEDO_CAP:
				return false
			p.max_torpedoes += 1
			p.torpedo_count = p.max_torpedoes
		&"torp_power":
			if p.torpedo_tier >= Player.TORPEDO_TIER_MAX:
				return false
			p.torpedo_tier += 1
		&"speed":
			p.speed_tier = min(Player.SPEED_TIER_MAX, p.speed_tier + 1)
		&"charge":
			if p.has_method("buy_energy_cell"):
				if not p.buy_energy_cell():
					return false
			else:
				return false
		&"sidekick":
			if p.has_method("_grant_sidekick"):
				p._grant_sidekick()
			else:
				return false
		_:
			return false
	return true


## _on_buy announces the purchase here; the word is shown on the bought card by _feel_purchase.
func _show_message(text: String, _color_unused: Color) -> void:
	_pending_msg = text


func _on_leave() -> void:
	_feel_shop_leave()
	closed.emit()
	queue_free()


## Android back / Escape: never leaves (leaving starts the countdown). It closes the guide if one is up,
## else nudges LEAVE: the back sound, a colour flash (kept with reduce-motion) and a bump.
func _on_back() -> void:
	if SbCoach.is_up():
		SbCoach.dismiss_all()
		return
	if _leave_btn == null or not is_instance_valid(_leave_btn):
		return
	SbKit.ui_sound(&"back")
	_tint(_leave_btn, SbTheme.PRIMARY)
	SbKit.bump(_leave_btn, 0.12)
	back_nudges += 1


# ================================================================ feel (visual part; sound hooks for the audio pass)

func _feel_shop_open() -> void:
	SbKit.ui_sound(&"open")
	var first: Array = [_alien_sprite, _bubble]
	for i in mini(6, _items_root.get_child_count()):
		first.append(_items_root.get_child(i))
	SbKit.arrive(first)


## The shop frees itself in the same frame, so there is nothing left to animate: hook for the leave sound.
func _feel_shop_leave() -> void:
	SbKit.ui_sound(&"close")


func _feel_purchase(kind: StringName) -> void:
	var row: Dictionary = _row(kind)
	if row.is_empty():
		return
	var pic: Control = row["pic"]
	if NOT_SUGGESTED.has(kind):
		# repairs and refills: the plain quick answer, as before (coins, card bump, PURCHASED!)
		_line_next = LINES_ROUTINE.get(kind, "")
		last_ceremony = ""
		if _money != null and is_instance_valid(_money):
			SbKit.fly_to(_money.get_global_rect().get_center(), pic, "coin", SbTheme.CER_COINS_SMALL)
		SbKit.bump(row["card"], 0.05)
		_pop_word(row, _pending_msg if _pending_msg != "" else tr("PURCHASED!"))
		_pending_msg = ""
		return
	_pending_msg = ""
	# old side = what the card showed before this tap (cached by _refresh_all); new side = the live ship now
	var info: Dictionary = _level_info(kind)
	var old_level: int = int(row["shown"])
	var new_level: int = int(info["have"])
	var old_stat: Dictionary = row["stat"]
	var new_stat: Dictionary = _stat_for(kind)
	var big: bool = _is_big(kind, old_level, new_level, int(row["price"]))
	var gain: Variant = null
	if not new_stat.is_empty() and not old_stat.is_empty():
		gain = {"from": int(old_stat["value"]), "to": int(new_stat["value"]), "icon": str(new_stat["icon"])}
	var hold: int = old_level
	var prev: Variant = row.get("cer")
	if prev != null and is_instance_valid(prev) and not (prev as SbCeremony).ended:
		# a second buy of the same item while the first still shows: one display for both (from the first old
		# value to the newest), never a dropped one
		var pc := prev as SbCeremony
		if pc.has_gain and gain != null:
			gain["from"] = pc.gain_from
		if not pc.popped:
			hold = int(row["cer_hold"])
		big = big or pc.big
		pc.cancel()
	row["cer_hold"] = hold		# pips, level bump and glow rings wait for the pop
	if _money != null and is_instance_valid(_money):
		SbKit.fly_to(_money.get_global_rect().get_center(), pic, "coin", SbTheme.CER_COINS_BIG if big else SbTheme.CER_COINS_SMALL)
	SbKit.bump(row["card"], 0.05)
	ceremonies += 1
	last_ceremony = "big" if big else "small"
	_hop_big = big
	_line_next = _cer_line(big)
	var target: Control = row["icon_btn"] if row["icon_btn"] != null else pic
	# the gain chip shows in the card's level slot (clarity pass 27/11), so it covers neither picture nor words
	var opts: Dictionary = {"big": big, "color": _aura_for(kind)[1], "spot": row["card"], "chip_at": row["level_slot"],
		"on_pop": _cer_pop.bind(kind)}
	if gain != null:
		opts["gain"] = gain
	row["cer"] = SbCeremony.start(pic, target, opts)


## The pop of an upgrade's ceremony (or at once with reduce-motion): the held pip fills with its pop, the level
## bumps, the glow rings step up, a hire says PURCHASED!.
func _cer_pop(kind: StringName) -> void:
	var row: Dictionary = _row(kind)
	if row.is_empty():
		return
	row["cer_hold"] = -1
	var pips: _Pips = row["pips"]
	pips.hold = -1
	var info: Dictionary = _level_info(kind)
	if info["mode"] == "pips" and int(info["have"]) > 0:
		pips.pop_at(int(info["have"]) - 1)
	elif info["mode"] == "level":
		SbKit.bump(row["level_label"], 0.35)
	_update_aura(row)
	if kind == &"sidekick":
		_pop_word(row, tr("PURCHASED!"))


## The keeper's line for this buy: big buys get the excited lines, small ones the friendly ones, in turn.
func _cer_line(big: bool) -> String:
	var pool: Array = LINES_BIG if big else LINES_SMALL
	if big and _alien_stage >= ALIEN_LINES_BUY.size() - 2:
		pool = ALIEN_LINES_BUY[ALIEN_LINES_BUY.size() - 1]		# the fourth buy of a visit and on: the giddy ones
	var line: String = pool[_cer_lines % pool.size()]
	_cer_lines += 1
	return line


## A milestone buy: a hire, the item's last level, a weapon level that changes the shot colour in flight, or an
## expensive one. Everything else is a small upgrade.
func _is_big(kind: StringName, old_level: int, new_level: int, price: int) -> bool:
	if kind == &"sidekick" or price >= SbTheme.CER_BIG_PRICE:
		return true
	var info: Dictionary = _level_info(kind)
	if info["mode"] != "none" and new_level >= int(info["cap"]) and new_level > old_level:
		return true
	if WEAPON_SLOT.has(kind) and old_level >= 1:
		var p: Player = _player()
		if p != null and p._bullet_tier_for_level(old_level)["color"] != p._bullet_tier_for_level(new_level)["color"]:
			return true
	return false


## The real number an upgrade changes, read from the game's own fields and tables (never computed here):
## {value, icon}, or {} when there is none to show. Weapons and thrusters have no single number the game keeps,
## so their gain is the level (star icon).
func _stat_for(kind: StringName) -> Dictionary:
	var p: Player = _player()
	if p == null:
		return {}
	match kind:
		&"shield":
			return {"value": p.max_shield, "icon": "shield"}
		&"torp_bay":
			return {"value": p.max_torpedoes, "icon": "torpedo"}
		&"torp_power":
			return {"value": int(Torpedo.TIER_DAMAGE[clampi(p.torpedo_tier, 0, Torpedo.TIER_DAMAGE.size() - 1)]), "icon": ""}
		&"charge":
			return {"value": int(round(p.max_charge)), "icon": ""}
		&"power_phaser", &"power_beam", &"power_missile":
			return {"value": _weapon_level(p, WEAPON_SLOT[kind]), "icon": "star"}
		&"speed":
			return {"value": p.speed_tier, "icon": "star"}
	return {}


## The picture's glow at its level: [rings 0-3, colour, top level]. Weapons glow in the colour their shots have
## in flight at that level (Player._bullet_tier_for_level); the rest step through the kit colours.
func _aura_for(kind: StringName) -> Array:
	var p: Player = _player()
	if p == null or NOT_SUGGESTED.has(kind):
		return [0, SbTheme.SECONDARY, false]
	if kind == &"sidekick":
		var hired: bool = _price_for(kind) < 0
		return [3 if hired else 0, SbTheme.PRIMARY, hired]
	var info: Dictionary = _level_info(kind)
	var have: int = int(info["have"])
	var cap: int = maxi(1, int(info["cap"]))
	if WEAPON_SLOT.has(kind):
		var col: Color = p._bullet_tier_for_level(have)["color"]
		var shades: int = 0
		var last := Color(0, 0, 0, 0)
		for l in range(1, have + 1):
			var c: Color = p._bullet_tier_for_level(l)["color"]
			if c != last:
				shades += 1
				last = c
		return [clampi(1 + (shades - 1) / 2, 1, 3), col, have >= cap]
	if have <= 0:
		return [0, SbTheme.SECONDARY, false]
	var n: int = clampi(int(ceil(3.0 * float(have) / float(cap))), 1, 3)
	var cols: Array = [SbTheme.SECONDARY, SbTheme.GOOD, SbTheme.PRIMARY]
	return [n, cols[n - 1], have >= cap]


func _update_aura(row: Dictionary) -> void:
	var aura: SbCeremony.Aura = row.get("aura")
	if aura == null:
		return
	var a: Array = _aura_for(row["kind"])
	aura.set_look(int(a[0]), a[1], bool(a[2]))


func _feel_cannot_afford(kind: StringName = &"") -> void:
	SbKit.ui_sound(&"cannot_afford")
	var row: Dictionary = _row(kind)
	if not row.is_empty():
		SbKit.wiggle(row["button"])
	if _money != null:
		SbKit.wiggle(_money)
		_tint(_money, SbTheme.WARNING)
	_set_keeper_mood("sorry")


func _feel_maxed(kind: StringName = &"") -> void:
	SbKit.ui_sound(&"maxed")
	var row: Dictionary = _row(kind)
	if not row.is_empty():
		SbKit.bump(row["chip"], 0.08)
	_set_keeper_mood("sorry")


func _row(kind: StringName) -> Dictionary:
	for row in _item_rows:
		if row["kind"] == kind:
			return row
	return {}


## "PURCHASED!" pops up on the bought card's picture and fades. Never takes taps.
func _pop_word(row: Dictionary, text: String) -> void:
	var pic: Control = row["pic"]
	if pic.has_meta(&"_word"):
		var old: Variant = pic.get_meta(&"_word")
		if is_instance_valid(old):
			(old as Node).queue_free()
	# A green ribbon with dark text across the picture: readable on any icon art.
	var l := PanelContainer.new()
	l.name = "Bought"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = SbTheme.GOOD
	st.set_corner_radius_all(SbTheme.RADIUS)
	st.set_border_width_all(SbTheme.OUTLINE_W)
	st.border_color = SbTheme.OUTLINE
	st.set_content_margin_all(SbTheme.SPACE_XS)
	l.add_theme_stylebox_override(&"panel", st)
	var word := SbKit.label(text, SbTheme.BUTTON, SbTheme.OUTLINE, "center", "line")
	word.add_theme_font_override(&"font", SbTheme.strong_font())
	l.add_child(word)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = 0.5
	l.anchor_bottom = 0.5
	l.offset_left = SbTheme.SPACE_XS
	l.offset_right = -SbTheme.SPACE_XS
	l.offset_top = -32.0
	l.offset_bottom = 32.0
	pic.add_child(l)
	pic.set_meta(&"_word", l)
	SbKit.pop_in(l, 0.0, 0.5, SbTheme.POP_SEC)
	var tw := SbKit.tween(l)
	if tw == null:
		get_tree().create_timer(SbTheme.TOAST_SEC * 0.6, true, false, true).timeout.connect(l.queue_free)
		return
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


## A short colour flash on a control (not motion: kept with reduce-motion, ends by timer).
func _tint(c: CanvasItem, col: Color) -> void:
	c.modulate = col.lightened(0.3)
	var tw := SbKit.tween(c)
	if tw == null:
		get_tree().create_timer(0.35, true, false, true).timeout.connect(_untint.bind(weakref(c)))
		return
	tw.tween_property(c, "modulate", Color.WHITE, 0.35)


func _untint(ref: WeakRef) -> void:
	var c: Variant = ref.get_ref()
	if c != null and is_instance_valid(c):
		(c as CanvasItem).modulate = Color.WHITE


func _pic_squash(b: Control, down: bool) -> void:
	if not is_instance_valid(b):
		return
	if down and bool(b.get_meta(&"sb_max", false)):
		return		# a full item's picture is not a button any more: only the "maxed" answer on release
	SbKit._stop(b, &"_sb_press")
	b.pivot_offset = b.size * 0.5
	var tw := SbKit.tween(b)
	if tw == null:
		b.scale = Vector2.ONE
		return
	b.set_meta(&"_sb_press", tw)
	if down:
		tw.tween_property(b, "scale", Vector2.ONE * SbTheme.PRESS_SQUASH, SbTheme.PRESS_SEC)
	else:
		tw.tween_property(b, "scale", Vector2.ONE, SbTheme.RELEASE_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ================================================================ the keeper

func _keeper_tex(mood: String) -> Texture2D:
	if _keeper_cache.has(mood):
		return _keeper_cache[mood]
	var tex: Texture2D = KEEPER_FALLBACK
	var path: String = KEEPER_PATH % mood
	if ResourceLoader.exists(path):
		var t: Variant = load(path)
		if t is Texture2D:
			tex = t
	_keeper_cache[mood] = tex
	return tex


func _mood_over(gen: int) -> void:
	if gen == _mood_gen and _alien_sprite != null and is_instance_valid(_alien_sprite):
		_alien_sprite.texture = _keeper_tex("idle")


## idle, happy (a hop) or sorry (a head shake). happy and sorry fall back to idle after MOOD_SEC.
func _set_keeper_mood(mood: String) -> void:
	if _alien_sprite == null or not is_instance_valid(_alien_sprite):
		return
	_alien_sprite.texture = _keeper_tex(mood)
	_mood_gen += 1
	var gen: int = _mood_gen
	if mood != "idle" and is_inside_tree():
		get_tree().create_timer(MOOD_SEC, true, false, true).timeout.connect(_mood_over.bind(gen))
	var m: float = 2.0 if (_hop_big and mood == "happy") else 1.0		# a big buy: deeper squat, higher jump
	_hop_big = false
	var k := _alien_sprite
	SbKit._stop(k, &"_mood")
	k.scale = Vector2.ONE
	k.rotation = 0.0
	var tw := SbKit.tween(k)
	if tw == null:
		return
	k.set_meta(&"_mood", tw)
	k.pivot_offset = Vector2(k.size.x * 0.5, k.size.y)
	if mood == "happy":
		tw.tween_property(k, "scale", Vector2(1.0 + 0.1 * m, 1.0 - 0.1 * m), 0.07)
		tw.tween_property(k, "scale", Vector2(1.0 - 0.06 * m, 1.0 + 0.12 * m), 0.1 * m)
		tw.tween_property(k, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif mood == "sorry":
		for r in [-0.07, 0.06, -0.035, 0.0]:
			tw.tween_property(k, "rotation", r, 0.07)


# ================================================================ first-visit guide

func _offer_coach() -> void:
	if not is_inside_tree():
		return
	get_tree().create_timer(0.9, true, false, true).timeout.connect(_try_coach)


## "TAP BUY TO UPGRADE YOUR SHIP" once, on the BUY of the suggested card. The shop always pauses the tree, so the
## guide is offered with the kit's "while_paused" option (same bubble, same rules otherwise: Tips switch, seen
## once, one at a time, the session budget).
func _try_coach() -> void:
	if not is_inside_tree() or _root == null:
		return
	if not SbPrefs.tips_on() or SbPrefs.is_seen(COACH_ID) or SbCoach.is_up():
		return
	if SbCoach.session_new >= SbCoach.MAX_NEW_PER_SESSION or SbCoach.modal_up(get_tree()):
		return
	var target: Control = null
	var list_rect: Rect2 = _scroll.get_global_rect()
	for row in _item_rows:
		var b: Control = row["button"]
		var look: String = row["look"]
		if (look == "suggest" or (target == null and look == "buy")) and b.is_visible_in_tree() \
				and list_rect.encloses(b.get_global_rect()):
			target = b
			if look == "suggest":
				break
	if target == null or not SbCoach._target_ok(target):
		return
	SbCoach.try_offer(_root, COACH_ID, tr("TAP BUY TO UPGRADE YOUR SHIP"), target,
			{"action": (target as BaseButton).pressed, "while_paused": true})


# ================================================================ level pips

## Filled / empty dots for a level out of a small cap (pips), or a hull bar (bar). Fills from the start side
## (right in Hebrew / Arabic). pop_at(i) makes one dot pop when it fills.
## The picture a card shows: the cel icon for its kind, or the painted picture when the icon is missing.
static func card_art(kind: StringName, painted: Texture2D) -> Texture2D:
	var path: String = CARD_ICON_PATH % String(CARD_ICON.get(kind, ""))
	if CARD_ICON.has(kind) and ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			return t
	return painted


## Art round: what sets the torpedo bay and warhead cards apart from the refill card. "plus": a green "+"
## disc on the icon's top-right corner. "blast": an orange cel starburst behind the torpedo. Never takes a tap.
class _CardBadge extends Control:
	var kind := "plus"

	func _init(k: String) -> void:
		kind = k
		name = "CardBadge"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		show_behind_parent = k == "blast"

	func _draw() -> void:
		var side := minf(size.x, size.y)
		var c := size * 0.5
		if kind == "blast":
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 20:
				var a := TAU * float(i) / 20.0 - PI * 0.5
				var ro := side * (0.5 if i % 2 == 0 else 0.34)
				outer.append(c + Vector2(cos(a), sin(a)) * ro)
				inner.append(c + Vector2(cos(a), sin(a)) * ro * 0.66)
			var ring := outer.duplicate()
			ring.append(outer[0])
			draw_colored_polygon(outer, Color(1.0, 0.541, 0.122))
			draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)
			draw_colored_polygon(inner, Color(1.0, 0.824, 0.247))
			return
		var r := side * 0.17
		var at := c + Vector2(side * 0.36, -side * 0.30)
		draw_circle(at, r + 4.0, SbTheme.OUTLINE)
		draw_circle(at, r, SbTheme.GOOD)
		SbKit.draw_glyph(self, "plus", at, r * 0.62, Color.WHITE)


class _Pips extends Control:
	var mode := "pips"
	var have := 0
	var cap := 0
	var _pop_i := -1
	var _pop := 0.0
	## >= 0: draw only this many filled while a purchase ceremony charges (the real `have` is already set)
	var hold := -1:
		set(v):
			if v != hold:
				hold = v
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 40)

	func set_state(m: String, h: int, c: int) -> void:
		mode = m
		have = h
		cap = maxi(1, c)
		queue_redraw()

	func pop_at(i: int) -> void:
		_pop_i = i
		var tw := SbKit.tween(self)
		if tw == null:
			_pop = 0.0
			return
		tw.tween_method(_set_pop, 1.0, 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _set_pop(v: float) -> void:
		_pop = v
		queue_redraw()

	func _draw() -> void:
		var rtl := SbTheme.is_rtl()
		if mode == "bar":
			var w := minf(size.x, 260.0)
			var r := Rect2(Vector2((size.x - w) * 0.5, size.y * 0.5 - 11.0), Vector2(w, 22.0))
			var back := StyleBoxFlat.new()
			back.bg_color = SbTheme.BG
			back.set_corner_radius_all(11)
			back.set_border_width_all(3)
			back.border_color = SbTheme.OUTLINE
			draw_style_box(back, r)
			var f := clampf(float(have) / float(cap), 0.0, 1.0)
			if f > 0.0:
				var fill := StyleBoxFlat.new()
				fill.bg_color = SbTheme.GOOD if f >= 0.5 else (SbTheme.WARNING if f >= 0.25 else SbTheme.DANGER)
				fill.set_corner_radius_all(8)
				var fw := (w - 6.0) * f
				var fx := r.position.x + 3.0 + ((w - 6.0 - fw) if rtl else 0.0)
				draw_style_box(fill, Rect2(Vector2(fx, r.position.y + 3.0), Vector2(fw, 16.0)))
			return
		var gap := 8.0
		var d := minf(26.0, (size.x - gap * float(cap - 1)) / float(cap))
		var total := d * float(cap) + gap * float(cap - 1)
		var x0 := (size.x - total) * 0.5 + d * 0.5
		for i in cap:
			var slot := (cap - 1 - i) if rtl else i
			var c := Vector2(x0 + float(slot) * (d + gap), size.y * 0.5)
			var rad := d * 0.5
			if i == _pop_i and _pop > 0.0:
				rad *= 1.0 + 0.6 * _pop
			draw_circle(c, rad + 2.0, SbTheme.OUTLINE)
			if i < (have if hold < 0 else mini(hold, have)):
				draw_circle(c, rad - 1.0, SbTheme.GOOD)
				draw_circle(c + Vector2(-rad * 0.25, -rad * 0.3), rad * 0.28, SbTheme.GOOD.lightened(0.45))
			else:
				draw_circle(c, rad - 1.0, SbTheme.BG.lerp(SbTheme.PANEL, 0.5))
