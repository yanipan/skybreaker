extends CanvasLayer
## Start-screen overlays for the online features: leaderboard, pilot name,
## challenge code entry, report a name, and the end-of-run panel.
## View rebuilt on the UI kit (27/11/2026, docs/UI_KIT.md): every screen is one
## SbKit popup (opaque veil, safe area, pop-in, Android back), every control a
## kit control. What each button does, every Online.* call, the name rules and
## the report path are unchanged. One overlay at a time; every network wait
## shows a state and degrades to an offline message instead of blocking.

## Old colour names kept as aliases of the kit tokens (dev tools read them).
const COL_CYAN := SbTheme.SECONDARY
const COL_GOLD := SbTheme.PRIMARY
const COL_GREEN := SbTheme.GOOD
const COL_RED := SbTheme.WARNING
const COL_MUTED := SbTheme.MUTED

## A row reacts to a finger only when it moved less than this (canvas px)...
const TAP_SLOP := 14.0
## ...and lifted within this time (ms). A longer still hold is a long-press.
const TAP_MS := 400
const LONG_PRESS_MS := 600
## Wheel / arrow scroll step on desktop (canvas px).
const WHEEL_STEP := 96.0
const ROW_H := 96.0

var host: Node            ## StartScreen: provides start_challenge()
var _root: Control = null  ## the open SbPopup (null when nothing is open)
var _vw: float
var _vh: float
var _status: Label
var _list: VBoxContainer
var _board_kind: String = "all"
## What Android back / Escape does on the open screen (same as its BACK / CANCEL button).
var _back_action: Callable = Callable()
## One control per screen may give up height so the panel always fits the safe area.
var _flex: Control = null
var _flex_min: float = 0.0
var _flex_max: float = 0.0
var _flex_square: bool = false

# leaderboard parts
var _scroll: ScrollContainer = null
var _state_box: VBoxContainer = null
var _state_art: Control = null
var _retry_holder: Control = null
var _hint: Label = null
var _pin: VBoxContainer = null
var _my_row: Control = null
var _tabs: Dictionary = {}
## Finger tracking over the list: one gesture at a time.
var _g_active: bool = false
var _g_start: Vector2
var _g_ms: int = 0
var _g_scroll0: int = 0
var _g_moved: bool = false
var _g_row: Control = null
var _g_long_done: bool = false
## The last gesture over the list scrolled (a release at its end is not a tap).
var _gesture_scrolled: bool = false
## Counters the screen test reads.
var row_taps: int = 0
var report_opens: int = 0


func _ready() -> void:
	layer = 30
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_vw = vp.x
	_vh = vp.y
	get_viewport().size_changed.connect(_on_view_resized)


func _on_view_resized() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_vw = vp.x
	_vh = vp.y
	_fit_flex.call_deferred()


# --- shared building blocks ---

func is_open() -> bool:
	return _root != null


func close() -> void:
	_scroll = null
	_g_active = false
	if _root != null:
		var r: Control = _root
		_root = null
		if is_instance_valid(r) and r.has_method("close"):
			r.call("close", "code")
		elif is_instance_valid(r):
			r.queue_free()


## Opens a new screen as a kit popup and returns its body. `back` runs on Android
## back / Escape (default: close). Switching screens keeps the veil opaque, so the
## start menu never shows through between two screens.
func _open(title: String, back: Callable = Callable()) -> VBoxContainer:
	var had: bool = _root != null and is_instance_valid(_root)
	close()
	_flex = null
	_status = null
	var p := SbKit.popup(self, title, false)
	p.name = "OnlinePopup"
	var stars := _Stars.new()
	p.add_child(stars)
	p.move_child(stars, 0)
	_root = p
	_back_action = back if back.is_valid() else close
	p.closed.connect(_on_popup_closed.bind(p))
	if had:
		SbKit._kill_tweens(p)
		p.color.a = 1.0 - SbTheme.VEIL_SEE_THROUGH
	return p.body


func _on_popup_closed(how: String, p: Control) -> void:
	if p != _root or how == "code":
		return
	_root = null
	_scroll = null
	if _back_action.is_valid():
		# Deferred: Android back arrives as a propagated notification, and the tree
		# refuses add_child while it propagates.
		_back_action.call_deferred()


func _font() -> int:
	return SbTheme.BODY


func _label(text: String, size: float, col: Color, font: Font = null) -> Label:
	var l := SbKit.label(text, int(size), col, "center", "para")
	if font != null:
		l.add_theme_font_override(&"font", SbTheme.strong_font())
	return l


## kind: "primary" / "secondary" / "danger" / "quiet", or an old COL_* colour.
func _button(text: String, kind: Variant, cb: Callable) -> Button:
	var k: String = "secondary"
	if kind is String:
		k = kind
	elif kind is Color:
		if kind == COL_GREEN:
			k = "primary"
		elif kind == COL_RED or kind == SbTheme.DANGER:
			k = "danger"
	var b := SbKit.button(text, k)
	b.name = _node_name(text)
	b.pressed.connect(cb)
	return b


## A kit button from an English key: translated text, node name from the key
## ("PILOT NAME" -> PilotNameButton) so tests find it in every language.
func _kbutton(key: String, kind: Variant, cb: Callable) -> Button:
	var b := _button(tr(key), kind, cb)
	b.name = _node_name(key)
	return b


static func _node_name(text: String) -> String:
	var s: String = ""
	for w in text.to_lower().split(" ", false):
		s += w.capitalize().replace(" ", "")
	var ok: String = ""
	for i in s.length():
		var c: String = s[i]
		if (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9"):
			ok += c
	return (ok if ok != "" else "Button") + "Button"


func _row(buttons: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	for b in buttons:
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		(b as Control).size_flags_stretch_ratio = 1.0
		h.add_child(b)
	return h


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Big kit-styled text field.
func _line_edit(placeholder: String, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.name = "TextField"
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 104)
	e.virtual_keyboard_enabled = true
	e.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	e.add_theme_font_override(&"font", SbTheme.strong_font())
	e.add_theme_font_size_override(&"font_size", SbTheme.HEADING)
	e.add_theme_color_override(&"font_color", SbTheme.TEXT)
	e.add_theme_color_override(&"font_placeholder_color", Color(SbTheme.MUTED, 0.4))
	e.add_theme_color_override(&"caret_color", SbTheme.PRIMARY)
	e.add_theme_color_override(&"selection_color", Color(SbTheme.SECONDARY, 0.45))
	e.add_theme_constant_override(&"caret_width", 4)
	for st in ["normal", "focus", "read_only"]:
		var s := SbKit.panel_style("inset")
		s.border_color = SbTheme.PRIMARY if st == "focus" else SbTheme.SECONDARY
		s.set_border_width_all(SbTheme.OUTLINE_W + (2 if st == "focus" else 0))
		s.content_margin_left = SbTheme.SPACE_M
		s.content_margin_right = SbTheme.SPACE_M
		s.content_margin_top = SbTheme.SPACE_XS
		s.content_margin_bottom = SbTheme.SPACE_XS
		e.add_theme_stylebox_override(StringName(st), s)
	return e


## The message line under a field: warning colour for problems, good for success.
func _msg_label(col: Color = SbTheme.WARNING) -> Label:
	var l := SbKit.label("", SbTheme.BODY, col, "center", "para")
	l.name = "Message"
	return l


static func _tint(l: Label, col: Color) -> void:
	if l != null and is_instance_valid(l):
		l.add_theme_color_override(&"font_color", col)


static func _say(l: Label, text: String, col: Color) -> void:
	if l == null or not is_instance_valid(l):
		return
	_tint(l, col)
	SbKit.set_text(l, text)
	if text != "":
		SbKit.bump(l, 0.08)


static func fmt(n: int) -> String:
	return SbKit.fmt_int(n)


## Shrinks the screen's flexible part (list or QR) so the panel fits the safe area.
func _fit_flex() -> void:
	if _root == null or not is_instance_valid(_root) or _flex == null or not is_instance_valid(_flex):
		return
	var panel: Control = _root.get("panel_box")
	if panel == null:
		return
	var avail: float = SbKit.safe_rect(get_viewport()).size.y - 2.0 * SbTheme.SPACE_M - SbTheme.SPACE_XS
	# One frame after a change both minimum sizes are current (parents update deferred).
	var other: float = panel.get_combined_minimum_size().y - _flex.get_combined_minimum_size().y
	var h: float = clampf(avail - other, _flex_min, _flex_max)
	_flex.custom_minimum_size = Vector2(h, h) if _flex_square else Vector2(_flex.custom_minimum_size.x, h)


func _set_flex(c: Control, lo: float, hi: float, square: bool = false) -> void:
	_flex = c
	_flex_min = lo
	_flex_max = hi
	_flex_square = square
	var start: float = lerpf(lo, hi, 0.5)
	c.custom_minimum_size = Vector2(start, start) if square else Vector2(c.custom_minimum_size.x, start)
	_fit_flex_later()


func _fit_flex_later() -> void:
	for i in 4:
		await get_tree().process_frame
		_fit_flex()


# --- Leaderboard ---

func open_leaderboard() -> void:
	var box := _open(tr("LEADERBOARD"), close)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	box.add_child(tabs)
	_tabs = {}
	for kind in ["all", "week"]:
		var b := SbKit.button(tr("ALL TIME") if kind == "all" else tr("THIS WEEK"), "quiet")
		b.name = "TabAll" if kind == "all" else "TabWeek"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _load_board(kind))
		tabs.add_child(b)
		_tabs[kind] = b
	_hint = SbKit.label(tr("Hold a name or tap the flag to report it."), SbTheme.SMALL, SbTheme.MUTED, "center", "para")
	_hint.name = "ReportHint"
	box.add_child(_hint)
	var well := SbKit.panel("inset")
	well.name = "ListWell"
	var ws := SbKit.panel_style("inset")
	ws.set_content_margin_all(SbTheme.SPACE_XS * 0.5)
	well.add_theme_stylebox_override(&"panel", ws)
	box.add_child(well)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(stack)
	# Loading / empty / offline: a picture, one line, one action.
	_state_box = VBoxContainer.new()
	_state_box.name = "BoardState"
	_state_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_state_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_state_box.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	stack.add_child(_state_box)
	_state_art = StateArt.new()
	_state_art.custom_minimum_size = Vector2(0, 170)
	_state_box.add_child(_state_art)
	_status = SbKit.label("", SbTheme.BODY, SbTheme.TEXT, "center", "para")
	_status.name = "BoardStatus"
	_state_box.add_child(_status)
	_retry_holder = VBoxContainer.new()
	_state_box.add_child(_retry_holder)
	# The list scrolls only from _input (a drag never counts as a tap).
	_scroll = ScrollContainer.new()
	_scroll.name = "BoardScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "BoardList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	_scroll.add_child(_list)
	# Own row pinned over the bottom of the list while it is scrolled out of view.
	var pin_layer := VBoxContainer.new()
	pin_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin_layer.alignment = BoxContainer.ALIGNMENT_END
	well.add_child(pin_layer)
	_pin = VBoxContainer.new()
	_pin.name = "PinnedRow"
	_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin.visible = false
	pin_layer.add_child(_pin)
	box.add_child(_kbutton("ENTER CHALLENGE CODE", "secondary", open_code_entry))
	box.add_child(_row([
		_kbutton("PILOT NAME", "quiet", func() -> void: open_name_prompt(open_leaderboard)),
		_kbutton("BACK", "quiet", close),
	]))
	_set_flex(well, 300.0, 1100.0)
	_load_board(_board_kind)


func _set_tabs(kind: String) -> void:
	for k in _tabs.keys():
		var b: Variant = _tabs[k]
		if b == null or not is_instance_valid(b):
			continue
		var on: bool = k == kind
		(b as SbKit.SbButton).kind = "secondary" if on else "quiet"
		for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			(b as Button).add_theme_stylebox_override(StringName(st), SbKit.button_style("secondary" if on else "quiet", st))
		for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			(b as Button).add_theme_color_override(c, SbTheme.OUTLINE if on else SbTheme.MUTED)
		(b as Button).add_theme_constant_override(&"outline_size", 0 if on else SbTheme.TEXT_OUTLINE)
		(b as Button).set_meta(&"tab_on", on)
		(b as Control).queue_redraw()


func _load_board(kind: String) -> void:
	_board_kind = kind
	_set_tabs(kind)
	if _status == null or not is_instance_valid(_status):
		return
	_board_state("loading", tr("Loading this week...") if kind == "week" else tr("Loading all time..."))
	var r: Dictionary = await Online.board(kind)
	if _status == null or not is_instance_valid(_status) or _board_kind != kind:
		return
	_board_result(kind, r)


## Shows one of: "loading", "offline", "empty" (picture + line + action), or the rows.
func _board_state(state: String, text: String) -> void:
	if _state_box == null or not is_instance_valid(_state_box):
		return
	for holder in [_list, _pin, _retry_holder]:
		for c in (holder as Node).get_children():
			(holder as Node).remove_child(c)
			c.queue_free()
	_my_row = null
	_pin.visible = false
	_scroll.visible = false
	_hint.visible = false
	_state_box.visible = true
	_state_art.set("kind", state)
	_tint(_status, SbTheme.WARNING if state == "offline" else SbTheme.TEXT)
	SbKit.set_text(_status, text)
	if state == "offline":
		var retry := _kbutton("TRY AGAIN", "primary", func() -> void: _load_board.call_deferred(_board_kind))
		retry.name = "RetryButton"
		_retry_holder.add_child(retry)
	SbKit.pop_in(_state_art, 0.0, 0.8)
	_fit_flex_later()


## Draws a board answer (Online.board's dictionary). Dev tools call it with fake data.
func _board_result(kind: String, r: Dictionary) -> void:
	_board_kind = kind
	if _status == null or not is_instance_valid(_status):
		return
	if not r.get("success", false):
		_board_state("offline", tr("Leaderboard unavailable right now. Check your connection."))
		return
	var rows: Array = r.get("rows", [])
	var me: Variant = r.get("me")
	if rows.is_empty():
		_board_state("empty", tr("No scores yet. Finish a run to take #1!"))
	else:
		_board_state("rows", "")
		_state_box.visible = false
		_scroll.visible = true
		_scroll.scroll_vertical = 0
		var arrive: Array = []
		for row in rows:
			var c := _board_row(row)
			_list.add_child(c)
			if arrive.size() < 10:
				arrive.append(c)
			if row.get("me", false):
				_my_row = c
		_hint.visible = true
		SbKit.arrive(arrive)
		if me is Dictionary:
			var room := Control.new()   # lets the last rows scroll clear of the pinned row
			room.name = "PinRoom"
			room.custom_minimum_size = Vector2(0, ROW_H + SbTheme.SPACE_XS)
			room.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list.add_child(room)
	if me is Dictionary:
		var sector: int = 0
		for row in rows:
			if row.get("me", false):
				sector = int(row.get("sector", 0))
		var pinned := _board_row({"rank": me["rank"], "name": me["name"], "score": me["score"], "sector": sector, "me": true})
		pinned.name = "MyPinnedRow"
		(pinned as BoardRow).solid = true
		_pin.add_child(pinned)
		_update_pin()
	_fit_flex_later()


func _update_pin() -> void:
	if _pin == null or not is_instance_valid(_pin) or _pin.get_child_count() == 0:
		return
	var show: bool = true
	if _my_row != null and is_instance_valid(_my_row) and _scroll.is_visible_in_tree():
		var sr: Rect2 = _scroll.get_global_rect().grow(1.0)
		show = not sr.encloses(_my_row.get_global_rect())
	if _pin.visible != show:
		_pin.visible = show
		if show:
			SbKit.pop_in(_pin, 0.0, 0.94)


## One leaderboard row: medal or rank, name, score over "SECTOR n", report flag.
## Child 1 is the name Label (dev tools look it up there).
func _board_row(row: Dictionary) -> Control:
	var mine: bool = row.get("me", false)
	var who: String = str(row["name"])
	var reportable: bool = not mine and not who.begins_with("Pilot-")
	var h := BoardRow.new()
	h.mine = mine
	h.who = who
	h.reportable = reportable
	h.name = "Row%d" % int(row["rank"])
	h.custom_minimum_size = Vector2(0, ROW_H)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	var medal := Medal.new()
	medal.rank = int(row["rank"])
	medal.custom_minimum_size = Vector2(72, 80)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(medal)
	var nm := SbKit.label(tr("%s  (YOU)") % who if mine else who, SbTheme.BODY, SbTheme.PRIMARY if mine else SbTheme.TEXT, "start", "line")
	nm.name = "Name"
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nm)
	var right := VBoxContainer.new()
	right.name = "ScoreCol"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override(&"separation", -6)
	right.custom_minimum_size = Vector2(176, 0)
	h.add_child(right)
	var sc := SbKit.label(fmt(int(row["score"])), SbTheme.BODY, SbTheme.PRIMARY if mine else SbTheme.TEXT, "end", "line")
	sc.name = "Score"
	sc.add_theme_font_override(&"font", SbTheme.strong_font())
	right.add_child(sc)
	if int(row.get("sector", 0)) > 0:
		var sec := SbKit.label(tr("SECTOR %d") % int(row["sector"]), SbTheme.SMALL, SbTheme.MUTED, "end", "line")
		sec.name = "Sector"
		right.add_child(sec)
	if reportable:
		var flag := SbKit.icon_button("", "ReportFlag")
		flag.custom_minimum_size = SbTheme.MIN_TOUCH
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		flag.tooltip_text = tr("REPORT NAME")
		var g := FlagGlyph.new()
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		flag.add_child(g)
		flag.pressed.connect(func() -> void:
			# The emulated mouse release reaches the button before _input sees the
			# touch release, so check the gesture still in progress too.
			if _gesture_scrolled or (_g_active and _g_moved):
				return
			_confirm_report(who))
		h.add_child(flag)
	else:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(SbTheme.MIN_TOUCH.x, 0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(gap)
	return h


func _process(_delta: float) -> void:
	if _scroll == null or not is_instance_valid(_scroll):
		return
	_update_pin()
	if _g_active and not _g_moved and not _g_long_done and Time.get_ticks_msec() - _g_ms >= LONG_PRESS_MS:
		_g_long_done = true
		if _g_row != null and is_instance_valid(_g_row) and bool(_g_row.get("reportable")):
			_g_active = false
			_confirm_report(str(_g_row.get("who")))


## Finger / mouse over the list: scroll on a drag, tap only when the finger stayed still.
func _input(event: InputEvent) -> void:
	if _scroll == null or not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
		return
	if _root == null or SbKit.top_popup() != _root:
		return
	# Events reach _input already in canvas coordinates (the stretch transform is undone).
	var area: Rect2 = _scroll.get_global_rect()
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := event as InputEventMouseButton
		var p: Vector2 = mb.position
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_UP):
			if area.has_point(p):
				_scroll.scroll_vertical += int(WHEEL_STEP * (1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0))
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_finger(mb.pressed, p, area)
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).index == 0:
		_finger((event as InputEventScreenTouch).pressed, (event as InputEventScreenTouch).position, area)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == 0:
		_drag((event as InputEventScreenDrag).position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_drag((event as InputEventMouseMotion).position)


func _finger(down: bool, p: Vector2, area: Rect2) -> void:
	if down:
		_gesture_scrolled = false
		if not area.has_point(p):
			_g_active = false
			return
		_g_active = true
		_g_start = p
		_g_ms = Time.get_ticks_msec()
		_g_scroll0 = _scroll.scroll_vertical
		_g_moved = false
		_g_long_done = false
		_g_row = _row_at(p)
		return
	if not _g_active:
		return
	_g_active = false
	_gesture_scrolled = _g_moved
	if not _g_moved and not _g_long_done and Time.get_ticks_msec() - _g_ms < TAP_MS and _g_row != null and is_instance_valid(_g_row):
		row_taps += 1
		SbKit.bump(_g_row, 0.04)


func _drag(p: Vector2) -> void:
	if not _g_active:
		return
	if not _g_moved and p.distance_to(_g_start) > TAP_SLOP:
		_g_moved = true
	if _g_moved:
		_scroll.scroll_vertical = maxi(0, _g_scroll0 - int(p.y - _g_start.y))


func _row_at(p: Vector2) -> Control:
	for c in _list.get_children():
		if c is BoardRow and (c as Control).get_global_rect().has_point(p):
			return c as Control
	return null


func _confirm_report(who: String) -> void:
	report_opens += 1
	var box := _open(tr("REPORT NAME"), open_leaderboard)
	var name_card := SbKit.panel("inset")
	var nl := SbKit.label(who, SbTheme.HEADING, SbTheme.TEXT, "center", "line")
	nl.add_theme_font_override(&"font", SbTheme.strong_font())
	name_card.add_child(nl)
	box.add_child(name_card)
	box.add_child(SbKit.label(tr("Report the pilot name \"%s\" as offensive or inappropriate?") % who, SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	box.add_child(SbKit.label(tr("We review every report. Names reported by several players are removed automatically."), SbTheme.SMALL, SbTheme.MUTED, "center", "para"))
	var msg := _msg_label(SbTheme.MUTED)
	box.add_child(msg)
	var holder := VBoxContainer.new()
	box.add_child(holder)
	holder.add_child(_row([
		_kbutton("REPORT", "danger", func() -> void:
			_say(msg, tr("Sending..."), SbTheme.MUTED)
			var ok: bool = await Online.report_name(who)
			if not is_instance_valid(msg):
				return
			_say(msg, tr("Thanks, we'll review it.") if ok else tr("No connection. Try again later."), SbTheme.GOOD if ok else SbTheme.WARNING)
			if ok:
				for c in holder.get_children():
					c.queue_free()
				holder.add_child(_kbutton("BACK", "secondary", open_leaderboard))),
		_kbutton("CANCEL", "quiet", open_leaderboard),
	]))


# --- Pilot name ---

## `first_time` = the welcome variant shown once on first launch: different
## copy, a LATER button instead of CANCEL, and the ask is recorded so it
## never pops again on its own.
func open_name_prompt(after: Callable = Callable(), first_time: bool = false) -> void:
	if first_time:
		Online.mark_name_asked()
	var back := func() -> void:
		if after.is_valid():
			after.call()
		else:
			close()
	var box := _open(tr("WELCOME, PILOT") if first_time else tr("PILOT NAME"), back)
	if first_time:
		box.add_child(SbKit.label(tr("What should we call you? This is your name on the\nleaderboard. 3-16 letters, numbers or _").replace("\n", " "), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	else:
		box.add_child(SbKit.label(tr("Your name on the leaderboard. 3-16 letters, numbers or _"), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var edit := _line_edit(Online.pilot_name if Online.has_custom_name() else tr("Your pilot name"), 16)
	edit.name = "NameEdit"
	box.add_child(edit)
	var safety := SbKit.label(tr("Everyone can see this name. Use a nickname, not your real name."), SbTheme.SMALL, SbTheme.SECONDARY, "center", "para")
	safety.name = "NicknameAdvice"
	box.add_child(safety)
	var msg := _msg_label()
	box.add_child(msg)
	var save := func() -> void:
		var n: String = edit.text.strip_edges()
		var local: String = name_problem_local(n)
		if local != "":
			_say(msg, local, SbTheme.WARNING)
			SbKit.wiggle(edit)
			return
		_say(msg, tr("Saving..."), SbTheme.MUTED)
		var r: Dictionary = await Online.set_pilot_name(n)
		if not is_instance_valid(msg):
			return
		if r.get("ok", false):
			back.call()
			SbKit.toast(self, tr("Name saved!"), "good")
		elif r.is_empty():
			_say(msg, tr("No connection. Your name is not saved yet."), SbTheme.WARNING)
		else:
			_say(msg, reason_text(str(r.get("reason", ""))), SbTheme.WARNING)
	edit.text_submitted.connect(func(_t: String) -> void: save.call())
	box.add_child(_row([_kbutton("SAVE", "primary", save), _kbutton("LATER" if first_time else "CANCEL", "quiet", back)]))
	edit.call_deferred("grab_focus")


static func name_problem_local(n: String) -> String:
	if n.length() < 3 or n.length() > 16:
		return TranslationServer.translate("Use 3 to 16 characters.")
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9_]+$")
	if re.search(n) == null:
		return TranslationServer.translate("Letters, numbers and _ only.")
	return ""


static func reason_text(reason: String) -> String:
	match reason:
		"length": return TranslationServer.translate("Use 3 to 16 characters.")
		"chars": return TranslationServer.translate("Letters, numbers and _ only.")
		"taken": return TranslationServer.translate("That name is taken. Try another.")
		"reserved": return TranslationServer.translate("That name is reserved. Try another.")
		"blocked": return TranslationServer.translate("Please pick a different name.")
	return TranslationServer.translate("Could not save the name. Try again.")


# --- Challenge code ---

func open_code_entry() -> void:
	var box := _open(tr("CHALLENGE CODE"), open_leaderboard)
	box.add_child(SbKit.label(tr("Got a code from a friend? Same waves, beat their score."), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var edit := _line_edit("ABC123", 6)
	edit.name = "CodeEdit"
	box.add_child(edit)
	var msg := _msg_label()
	box.add_child(msg)
	var start_holder := VBoxContainer.new()
	start_holder.name = "FoundHolder"
	start_holder.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	box.add_child(start_holder)
	var find_btn: Button = null
	var find := func() -> void:
		var code: String = edit.text.strip_edges().to_upper()
		if code.length() != 6:
			_say(msg, tr("Codes have 6 characters."), SbTheme.WARNING)
			SbKit.wiggle(edit)
			return
		_say(msg, tr("Looking up %s...") % code, SbTheme.MUTED)
		for c in start_holder.get_children():
			c.queue_free()
		var r: Dictionary = await Online.get_challenge(code)
		if not is_instance_valid(msg):
			return
		if r.is_empty():
			_say(msg, tr("No connection. Try again later."), SbTheme.WARNING)
			return
		if not r.get("success", false):
			_say(msg, tr("No challenge with that code."), SbTheme.WARNING)
			return
		_say(msg, "", SbTheme.MUTED)
		_challenge_found(start_holder, msg, code, r, find_btn)
	edit.text_submitted.connect(func(_t: String) -> void: find.call())
	edit.text_changed.connect(func(t: String) -> void:
		var up: String = t.to_upper()
		if up != t:
			var caret: int = edit.caret_column
			edit.text = up
			edit.caret_column = caret)
	find_btn = _kbutton("FIND", "primary", find)
	box.add_child(_row([find_btn, _kbutton("BACK", "quiet", open_leaderboard)]))
	edit.call_deferred("grab_focus")


## The found-challenge card and START CHALLENGE (same host call as before).
func _challenge_found(holder: VBoxContainer, msg: Label, code: String, r: Dictionary, find_btn: Button) -> void:
	var card := SbKit.card("", "card")
	card.name = "ChallengeCard"
	var cb := SbKit.card_body(card)
	var line := SbKit.label(tr("%s scored %s (reached sector %d).\nSame waves. Can you beat it?") % [r["name"], fmt(int(r["score"])), int(r["sector"])], SbTheme.BODY, SbTheme.GOOD, "center", "para")
	line.name = "FoundText"
	cb.add_child(line)
	holder.add_child(card)
	if find_btn != null and is_instance_valid(find_btn):
		if find_btn is SbKit.SbButton:
			(find_btn as SbKit.SbButton).kind = "quiet"
		for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			find_btn.add_theme_stylebox_override(StringName(st), SbKit.button_style("quiet", st))
		for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
			find_btn.add_theme_color_override(c, SbTheme.TEXT)
	var start := _kbutton("START CHALLENGE", "primary", func() -> void:
		_say(msg, tr("Starting..."), SbTheme.MUTED)
		await host.start_challenge(code, int(r["score"]), str(r["name"]), msg)
		if is_instance_valid(msg) and msg.text != tr("Starting..."):
			_say(msg, msg.text, SbTheme.WARNING))
	holder.add_child(start)
	SbKit.arrive([card, start])


# --- End of run ---

func open_last_run() -> void:
	var lr: Dictionary = GameState.last_run
	if lr.is_empty():
		return
	var leave := func() -> void:
		GameState.last_run = {}
		close()
	var box := _open(tr("VICTORY!") if lr.get("won", false) else tr("RUN OVER"), leave)
	var score_l := SbKit.label(tr("SCORE  %s") % fmt(int(lr["score"])), SbTheme.TITLE, SbTheme.PRIMARY, "center", "line")
	score_l.name = "RunScore"
	score_l.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(score_l)
	var final_score: int = int(lr["score"])
	var tw := SbKit.tween(score_l)
	if tw != null:
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(score_l):
				score_l.text = tr("SCORE  %s") % fmt(int(round(v))), 0.0, float(final_score), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			if is_instance_valid(score_l):
				score_l.text = tr("SCORE  %s") % fmt(final_score)
				SbKit.bump(score_l, 0.12))
	box.add_child(SbKit.label(tr("Reached sector %d") % int(lr["sector"]), SbTheme.BODY, SbTheme.MUTED, "center", "para"))
	var rank := SbKit.label("", SbTheme.BODY, SbTheme.TEXT, "center", "para")
	rank.name = "RankLine"
	box.add_child(rank)
	var ch := SbKit.label("", SbTheme.BODY, SbTheme.GOOD, "center", "para")
	ch.name = "ChallengeLine"
	ch.visible = false
	box.add_child(ch)
	var code_lbl := SbKit.label("", SbTheme.DISPLAY, SbTheme.GOOD, "center", "line")
	code_lbl.name = "ChallengeCode"
	code_lbl.visible = false
	code_lbl.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(code_lbl)
	var actions := VBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	box.add_child(actions)
	var refresh := func() -> void:
		if not is_instance_valid(rank):
			return
		var r: Dictionary = GameState.last_run
		var rank_text: String
		if str(r.get("token", "")) == "":
			rank_text = tr("Your score is saved on this phone. Play online to get on the board.")
		elif r.get("ranked", false):
			rank_text = tr("Rank #%d all time  ·  #%d this week") % [int(r.get("rank_all", 0)), int(r.get("rank_week", 0))]
		elif r.get("queued", false):
			rank_text = tr("Offline: score saved, it will be sent when you're back online.")
		elif r.get("refused", false) or r.has("rank_all") or r.has("challenge_beat"):
			rank_text = tr("Not ranked.")
		else:
			rank_text = tr("Sending your score...")
		SbKit.set_text(rank, rank_text)
		if str(r.get("challenge_name", "")) != "":
			var target: int = int(r.get("challenge_target", 0))
			var diff: int = int(r["score"]) - target
			SbKit.set_text(ch, (tr("You beat %s by %s!") % [r["challenge_name"], fmt(diff)]) if diff > 0 else (tr("%s short of %s's %s.") % [fmt(-diff), r["challenge_name"], fmt(target)]))
			_tint(ch, SbTheme.GOOD if diff > 0 else SbTheme.WARNING)
			ch.visible = true
		for c in actions.get_children():
			c.queue_free()
		var made: Array = []
		if r.get("ranked", false):
			made.append(_kbutton("CHALLENGE A FRIEND", "primary", func() -> void:
				code_lbl.visible = true
				SbKit.set_text(code_lbl, "...")
				var code: String = await Online.create_challenge(str(GameState.last_run.get("token", "")))
				if not is_instance_valid(code_lbl):
					return
				if code == "":
					SbKit.set_text(code_lbl, "")
					_say(rank, tr("Could not create a code. Try again."), SbTheme.WARNING)
					return
				DisplayServer.clipboard_set(tr("Beat my Skybreaker score of %s! Challenge code: %s") % [fmt(int(GameState.last_run["score"])), code])
				SbKit.set_text(code_lbl, code.left(3) + " " + code.substr(3) if code.length() == 6 else code)
				SbKit.pop_in(code_lbl, 0.0, 0.6)
				_say(rank, tr("Code copied. Send it to a friend!"), SbTheme.GOOD)))
			if not Online.has_custom_name():
				made.append(_kbutton("PICK PILOT NAME", "secondary", func() -> void: open_name_prompt(open_last_run)))
		made.append(_kbutton("LEADERBOARD", "secondary", func() -> void:
			GameState.last_run = {}
			open_leaderboard()))
		made.append(_kbutton("CLOSE", "quiet", func() -> void:
			GameState.last_run = {}
			close()))
		for b in made:
			actions.add_child(b)
		SbKit.arrive(made)
	refresh.call()
	if not Online.run_finished.is_connected(_on_run_finished):
		Online.run_finished.connect(_on_run_finished)
	_root.set_meta("refresh", refresh)


func _on_run_finished(_r: Dictionary) -> void:
	if _root != null and is_instance_valid(_root) and _root.has_meta("refresh"):
		(_root.get_meta("refresh") as Callable).call()


# --- drawn parts (display only) ---

## Slow drifting stars behind every online screen (still with reduce-motion).
class _Stars extends Control:
	var _pts: Array = []
	var _t: float = 0.0

	func _ready() -> void:
		name = "Stars"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()   # its own seed: never the game's random numbers
		rng.seed = 7
		for i in 70:
			_pts.append([rng.randf(), rng.randf(), rng.randf_range(1.2, 3.2), rng.randf_range(0.2, 0.75)])

	func _process(delta: float) -> void:
		if SbKit.animating():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		for p in _pts:
			var y: float = fposmod(float(p[1]) * size.y + _t * 14.0 * float(p[2]), size.y)
			draw_circle(Vector2(float(p[0]) * size.x, y), float(p[2]), Color(SbTheme.TEXT, float(p[3]) * 0.6))


## Picture for a waiting / empty / offline / error state.
class StateArt extends Control:
	var kind: String = "loading":
		set(v):
			kind = v
			queue_redraw()
	var _t: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if SbKit.animating():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.36
		match kind:
			"loading":
				draw_arc(c, r, 0.0, TAU, 48, Color(SbTheme.SECONDARY, 0.35), 6.0, true)
				for i in 3:
					var a: float = _t * 3.0 + float(i) * 0.5
					draw_circle(c + Vector2.from_angle(a) * r, 12.0 - float(i) * 3.0, SbTheme.PRIMARY)
				draw_circle(c, r * 0.34, SbTheme.SECONDARY)
				draw_circle(c, r * 0.34, SbTheme.OUTLINE, false, 4.0, true)
			"error":
				var bob2: float = sin(_t * 2.0) * 4.0
				var tri := PackedVector2Array([c + Vector2(0, -r + bob2), c + Vector2(r * 0.95, r * 0.75 + bob2), c + Vector2(-r * 0.95, r * 0.75 + bob2)])
				draw_colored_polygon(tri, SbTheme.WARNING)
				var tring := tri.duplicate()
				tring.append(tri[0])
				draw_polyline(tring, SbTheme.OUTLINE, 6.0, true)
				draw_rect(Rect2(c + Vector2(-7, -r * 0.4 + bob2), Vector2(14, r * 0.62)), SbTheme.OUTLINE)
				draw_circle(c + Vector2(0, r * 0.45 + bob2), 9.0, SbTheme.OUTLINE)
			"offline":
				var col: Color = SbTheme.WARNING
				# satellite dish with broken waves
				var bob: float = sin(_t * 2.0) * 4.0
				var d := c + Vector2(-r * 0.3, r * 0.25 + bob)
				draw_line(d, d + Vector2(0, r * 0.7), SbTheme.MUTED, 8.0, true)
				draw_arc(d, r * 0.55, PI * 0.95, PI * 1.95, 24, SbTheme.MUTED, 10.0, true)
				for i in 3:
					var rr: float = r * (0.45 + 0.28 * float(i))
					draw_arc(d + Vector2(r * 0.35, -r * 0.35), rr, -PI * 0.45, -PI * 0.05, 16, Color(col, 0.9 - 0.25 * float(i)), 7.0, true)
				var x := c + Vector2(r * 0.75, -r * 0.55)
				draw_circle(x, r * 0.3, SbTheme.OUTLINE)
				draw_circle(x, r * 0.26, col)
				var s: float = r * 0.12
				draw_line(x - Vector2(s, s), x + Vector2(s, s), SbTheme.OUTLINE, 7.0, true)
				draw_line(x - Vector2(s, -s), x + Vector2(s, -s), SbTheme.OUTLINE, 7.0, true)
			"empty":
				# trophy cup with a star
				var cup := PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.7), c + Vector2(r * 0.6, -r * 0.7), c + Vector2(r * 0.4, r * 0.1), c + Vector2(-r * 0.4, r * 0.1)])
				draw_arc(c + Vector2(-r * 0.6, -r * 0.4), r * 0.28, PI * 0.5, PI * 1.5, 16, SbTheme.PRIMARY, 8.0, true)
				draw_arc(c + Vector2(r * 0.6, -r * 0.4), r * 0.28, -PI * 0.5, PI * 0.5, 16, SbTheme.PRIMARY, 8.0, true)
				draw_colored_polygon(cup, SbTheme.PRIMARY)
				var ring := cup.duplicate()
				ring.append(cup[0])
				draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)
				draw_rect(Rect2(c + Vector2(-r * 0.1, r * 0.1), Vector2(r * 0.2, r * 0.4)), SbTheme.MONEY)
				draw_rect(Rect2(c + Vector2(-r * 0.4, r * 0.5), Vector2(r * 0.8, r * 0.2)), SbTheme.MONEY)
				var tw: float = 1.0 + 0.12 * sin(_t * 3.0)
				SbKit.draw_glyph(self, "star", c + Vector2(0, -r * 0.33), r * 0.26 * tw, SbTheme.PRIMARY)
			_:
				pass


## Rank: a medal for 1 to 3, "#n" after that.
class Medal extends Control:
	var rank: int = 1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Vector2(size.x * 0.5 + 2.0, size.y * 0.5)
		var f: Font = SbTheme.strong_font()
		if rank >= 1 and rank <= 3:
			var col: Color = [SbTheme.PRIMARY, SbTheme.MUTED.lightened(0.35), SbTheme.WARNING.darkened(0.2)][rank - 1]
			var r: float = minf(size.x, size.y) * 0.4
			for side in [-1.0, 1.0]:
				var tail := PackedVector2Array([c + Vector2(side * r * 0.2, 0), c + Vector2(side * r * 0.75, r * 1.15), c + Vector2(side * r * 0.35, r * 0.95), c + Vector2(side * r * 0.05, r * 1.25)])
				draw_colored_polygon(tail, SbTheme.SECONDARY if rank == 1 else SbTheme.DANGER.darkened(0.15))
			draw_circle(c, r + 4.0, SbTheme.OUTLINE)
			draw_circle(c, r, col)
			draw_circle(c, r * 0.72, col.lightened(0.25))
			var t := str(rank)
			var px: int = SbTheme.BODY
			var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
			draw_string(f, c + Vector2(-sz.x * 0.5, f.get_ascent(px) * 0.5 - 4.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SbTheme.OUTLINE)
		else:
			var t2 := "#" + str(rank)
			var px2: int = SbTheme.BODY
			while px2 > 18 and f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, px2).x > size.x - 6.0:
				px2 -= 2   # only ranks of 1000 and more go below SMALL
			var sz2 := f.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, px2)
			var pos := Vector2(c.x - sz2.x * 0.5, c.y + f.get_ascent(px2) * 0.5 - 4.0)
			draw_string_outline(f, pos, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, px2, 6, SbTheme.OUTLINE)
			draw_string(f, pos, t2, HORIZONTAL_ALIGNMENT_LEFT, -1, px2, SbTheme.MUTED)


## A leaderboard row (the card look is drawn here so child 1 stays the name Label).
class BoardRow extends HBoxContainer:
	var mine: bool = false
	var who: String = ""
	var reportable: bool = false
	var solid: bool = false   ## the pinned copy sits over the list: paint the panel colour under it

	func _draw() -> void:
		if solid:
			var u := StyleBoxFlat.new()
			u.set_corner_radius_all(int(SbTheme.RADIUS * 0.7))
			u.bg_color = SbTheme.PANEL
			draw_style_box(u, Rect2(Vector2.ZERO, size))
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(int(SbTheme.RADIUS * 0.7))
		s.bg_color = Color(SbTheme.PRIMARY, 0.18) if mine else SbTheme.PANEL.lightened(0.06)
		s.set_border_width_all(SbTheme.OUTLINE_W if mine else 0)
		s.border_color = SbTheme.PRIMARY
		draw_style_box(s, Rect2(Vector2.ZERO, size))


## Small flag drawn on the report button.
class FlagGlyph extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5 + Vector2(0, -3)
		var h: float = minf(size.x, size.y) * 0.5
		var pole := Rect2(c + Vector2(-h * 0.42, -h * 0.5), Vector2(6, h))
		draw_rect(pole.grow(2.0), SbTheme.OUTLINE)
		draw_rect(pole, SbTheme.MUTED)
		var cloth := PackedVector2Array([c + Vector2(-h * 0.36, -h * 0.5), c + Vector2(h * 0.45, -h * 0.32), c + Vector2(-h * 0.36, -h * 0.08)])
		draw_colored_polygon(cloth, SbTheme.WARNING)
		var ring := cloth.duplicate()
		ring.append(cloth[0])
		draw_polyline(ring, SbTheme.OUTLINE, 3.0, true)
