class_name SbKit
extends RefCounted
## Skybreaker shared UI kit (27/11/2026). Builders for buttons, panels, popups, toasts, counters, flying rewards,
## badges, list arrival, safe area and text fit. Every look comes from SbTheme; every animation goes through
## motion_scale() (0 when reduce-motion is on: things appear at once, nothing shakes or flies).
## Modelled on ~/FleetDuel/scripts/ui/UiKit.gd, adapted to a portrait 816-wide canvas and 20 languages.
## RULE: display only. Nothing here reads or writes GameState, saves, money or random outcomes; screens pass
## numbers in and get pressed signals out. Usage and screen rules: docs/UI_KIT.md.


## Tests and the gallery can force motion on (1.0) or off (0.0); -1 = follow SbPrefs.reduce_motion().
static var motion_override := -1.0
## UI click. null = silent. Loaded from SbTheme.CLICK_SOUND_PATH on first use when the file exists.
static var click_stream: AudioStream = null
static var _click_checked := false
## How many clicks were played (tests read it).
static var click_count := 0
## Fake safe insets {top, bottom, left, right} in canvas px (gallery and tests); null = ask the device.
static var fake_insets: Variant = null

static var _popups: Array = []		# open SbPopup, oldest first
static var _back_frame := -1
static var _back_result := false
static var _toast: WeakRef = null


# ================================================================ motion

## 1.0 normally, 0.0 with reduce-motion. Multiply every duration, distance and scale offset by it; at 0 skip
## the tween entirely and write the end state.
static func motion_scale() -> float:
	if motion_override >= 0.0:
		return motion_override
	return 0.0 if SbPrefs.reduce_motion() else 1.0


static func animating() -> bool:
	return motion_scale() > 0.0


## A tween owned by `node`: killed the moment the node leaves the tree. null when there is nothing to animate
## (node not in the tree, or reduce-motion on): write the end state yourself then.
static func tween(node: Node) -> Tween:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree() or not animating():
		return null
	if not node.has_meta(&"_sb_tw"):
		node.tree_exiting.connect(_kill_tweens.bind(node))
		node.set_meta(&"_sb_tw", [])
	var tw := node.create_tween()
	tw.set_ignore_time_scale(true)		# hit-stop or death slow-mo never slows a menu
	(node.get_meta(&"_sb_tw") as Array).append(tw)
	return tw


static func _kill_tweens(node: Node) -> void:
	if not is_instance_valid(node) or not node.has_meta(&"_sb_tw"):
		return
	for t in node.get_meta(&"_sb_tw") as Array:
		if t != null and (t as Tween).is_valid():
			(t as Tween).kill()
	(node.get_meta(&"_sb_tw") as Array).clear()


static func _stop(node: Object, key: StringName) -> void:
	if node.has_meta(key):
		var old: Variant = node.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
		node.remove_meta(key)


# ================================================================ text

## A label. `size` from the SbTheme scale; `align` "start" (right in Hebrew / Arabic), "center" or "end".
## `fit` "line": shrink within the scale to stay on one line, then wrap; "para": wrap at `size`, shrink only when
## one word is wider than the label. Never clips.
static func label(text: String, size: int = SbTheme.BODY, color: Color = SbTheme.TEXT, align: String = "start", fit: String = "para") -> Label:
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED		# text arrives translated (tr at the call site)
	l.text_direction = Control.TEXT_DIRECTION_AUTO
	l.horizontal_alignment = _align(align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_type(l, SbTheme.body_font(), SbTheme.snap_size(size), color, color != SbTheme.OUTLINE)
	fit_text(l, size, fit)
	return l


## A big title (DISPLAY or TITLE size). Orbitron only for Latin text without digits (see SbTheme.title_font).
static func title(text: String, size: int = SbTheme.DISPLAY, color: Color = SbTheme.PRIMARY) -> Label:
	var l := label(text, size, color, "center", "line")
	l.add_theme_font_override(&"font", SbTheme.title_font(text))
	return l


## Change a kit label's or button's text and refit it.
static func set_text(c: Control, text: String) -> void:
	if c is Label:
		(c as Label).text = text
	elif c is Button:
		(c as Button).text = text
	_fit_now(c)


## Text fit for any Label or Button: biggest SbTheme size <= `max_px` that fits, then wrap at SMALL. Re-runs on
## every resize. Works for RTL (measurement is shaped) and for CJK / Thai (no spaces: wraps by the line breaker).
static func fit_text(c: Control, max_px: int, mode: String = "line") -> void:
	c.set_meta(&"sb_fit_max", SbTheme.snap_size(max_px))
	c.set_meta(&"sb_fit_mode", mode)
	if c is Label:
		(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART		# min width 1: the parent decides the width
		(c as Label).clip_text = false
		(c as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	elif c is Button:
		(c as Button).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(c as Button).clip_text = false
		(c as Button).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	if not c.resized.is_connected(_fit_now.bind(c)):
		c.resized.connect(_fit_now.bind(c))
	_fit_now(c)


static func _fit_now(c: Control) -> void:
	if not is_instance_valid(c) or not c.has_meta(&"sb_fit_max"):
		return
	var text := ""
	if c is Label:
		text = (c as Label).text
	elif c is Button:
		text = (c as Button).text
	var room := _text_room(c)
	var key := "%s|%d|%s" % [text, int(room), SbTheme.lang()]
	if c.get_meta(&"_sb_fit_key", "") == key:
		return
	c.set_meta(&"_sb_fit_key", key)
	var font := c.get_theme_font(&"font")
	var max_px := int(c.get_meta(&"sb_fit_max"))
	if room <= 4.0 or font == null or text == "":
		c.add_theme_font_size_override(&"font_size", max_px)
		return
	var mode := str(c.get_meta(&"sb_fit_mode", "line"))
	var outline := float(c.get_theme_constant(&"outline_size"))
	var px := max_px
	while px > 0:
		var need := 0.0
		if mode == "para":
			need = _widest_word(font, text, px)
		else:
			need = _widest_line(font, text, px)
		if need + outline <= room:
			break
		var nxt := SbTheme.smaller(px)
		if nxt < 0:
			break
		px = nxt
	c.add_theme_font_size_override(&"font_size", px)


## Width a Label or Button gives its text.
static func _text_room(c: Control) -> float:
	var w := c.size.x
	if c is Button:
		var sb := c.get_theme_stylebox(&"normal")
		if sb != null:
			w -= sb.get_content_margin(SIDE_LEFT) + sb.get_content_margin(SIDE_RIGHT)
		if (c as Button).icon != null:
			w -= float((c as Button).icon.get_width() + c.get_theme_constant(&"h_separation"))
	return w


static func _widest_line(font: Font, text: String, px: int) -> float:
	var w := 0.0
	for line in text.split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return w


static func _widest_word(font: Font, text: String, px: int) -> float:
	var w := 0.0
	for line in text.split("\n"):
		for word in line.split(" ", false):
			if _no_space_script(word):
				continue		# CJK / Thai: the line breaker wraps between letters
			w = maxf(w, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return w


static func _no_space_script(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if (c >= 0x0E00 and c <= 0x0E7F) or (c >= 0x3000 and c <= 0x9FFF) or (c >= 0xAC00 and c <= 0xD7AF) or (c >= 0xFF00 and c <= 0xFFEF):
			return true
	return false


## "" when `c` shows all its text inside its rect, the screen and its panel; else why not. Tests use it.
static func overflow_reason(c: Control) -> String:
	if not c.is_visible_in_tree():
		return ""
	var r := c.get_global_rect()
	var view := c.get_viewport().get_visible_rect()
	if not view.grow(1.0).encloses(r):
		return "off screen %s in %s" % [r, view.size]
	var p := c.get_parent()
	while p != null:
		if p is PanelContainer and (p as Control).is_visible_in_tree():
			if not (p as Control).get_global_rect().grow(1.0).encloses(r):
				return "outside its panel"
			break
		p = p.get_parent()
	var text := ""
	var font := c.get_theme_font(&"font")
	var px := c.get_theme_font_size(&"font_size")
	if c is Label:
		text = (c as Label).text
	elif c is Button:
		text = (c as Button).text
	else:
		return ""
	if text == "" or font == null:
		return ""
	var room := _text_room(c)
	var wraps := (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF) or (c is Button and (c as Button).autowrap_mode != TextServer.AUTOWRAP_OFF)
	if not wraps:
		if _widest_line(font, text, px) > room + 1.0:
			return "too wide"
	else:
		if _widest_word(font, text, px) > room + 1.0:
			return "a word is wider than the box (it breaks inside the word)"
	if c.get_combined_minimum_size().y > c.size.y + 1.0:
		return "text taller than its box"
	if px < SbTheme.SMALL:
		return "text below SMALL (%d)" % px
	return ""


static func _align(a: String) -> HorizontalAlignment:
	var rtl := SbTheme.is_rtl()
	match a:
		"center":
			return HORIZONTAL_ALIGNMENT_CENTER
		"end":
			return HORIZONTAL_ALIGNMENT_LEFT if rtl else HORIZONTAL_ALIGNMENT_RIGHT
		_:
			return HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT


static func _type(c: Control, font: Font, px: int, color: Color, outlined: bool) -> void:
	c.add_theme_font_override(&"font", font)
	c.add_theme_font_size_override(&"font_size", px)
	for k in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		c.add_theme_color_override(k, color)
	c.add_theme_color_override(&"font_outline_color", SbTheme.OUTLINE)
	c.add_theme_constant_override(&"outline_size", SbTheme.TEXT_OUTLINE if outlined else 0)
	if c is Label:
		c.add_theme_constant_override(&"line_spacing", SbTheme.LINE_SPACING)


# ================================================================ buttons

## kind: "primary" (one per screen), "secondary", "danger", "quiet". Each has normal, hover, pressed, disabled
## and focus looks, a press squash with spring back, and the UI click (when a stream exists). Haptics come from
## AudioManager (every BaseButton is wired on node_added): never add a per-button call.
static func button(text: String, kind: String = "primary") -> SbButton:
	var b := SbButton.new()
	b.kind = kind
	b.text = text
	b.name = "SbButton"
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(SbTheme.MIN_TOUCH.x, 104.0 if kind == "primary" else SbTheme.MIN_TOUCH.y)
	var big := kind == "primary"
	var fg := SbTheme.OUTLINE if kind == "primary" else SbTheme.TEXT
	_type(b, SbTheme.strong_font() if big else SbTheme.body_font(), SbTheme.HEADING if big else SbTheme.BUTTON, fg, not big)
	b.add_theme_color_override(&"font_disabled_color", Color(SbTheme.MUTED, 0.55))
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(StringName(state), button_style(kind, state))
	fit_text(b, SbTheme.HEADING if big else SbTheme.BUTTON, "line")
	return b


## Square icon button (close, back, settings, pause, sound...). `what` names it for tests and screen readers.
## icons: "close", "back", "gear", "pause", "play", "check", "plus", "coin", "heart", "star", "info".
static func icon_button(icon_kind: String, what: String = "") -> SbButton:
	var b := SbButton.new()
	b.kind = "icon"
	b.icon_kind = icon_kind
	b.name = what if what != "" else "Icon_" + icon_kind
	b.tooltip_text = what
	b.custom_minimum_size = SbTheme.ICON_BUTTON
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(StringName(state), button_style("icon", state))
	return b


## The StyleBox of one button kind in one state (also for screens that keep their own Button subclass).
static func button_style(kind: String, state: String) -> StyleBox:
	if state == "focus":
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.set_border_width_all(SbTheme.OUTLINE_W)
		f.border_color = SbTheme.TEXT
		f.set_corner_radius_all(SbTheme.RADIUS + 6)
		f.set_expand_margin_all(7.0)
		return f
	var bg := SbTheme.PRIMARY
	match kind:
		"secondary":
			bg = SbTheme.SECONDARY
		"danger":
			bg = SbTheme.DANGER
		"quiet", "icon":
			bg = SbTheme.PANEL
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(SbTheme.RADIUS)
	s.set_border_width_all(SbTheme.OUTLINE_W)
	s.border_color = SbTheme.OUTLINE
	s.content_margin_left = SbTheme.SPACE_M
	s.content_margin_right = SbTheme.SPACE_M
	s.content_margin_top = SbTheme.SPACE_XS
	s.content_margin_bottom = SbTheme.SPACE_XS + 6
	s.border_width_bottom = SbTheme.OUTLINE_W + 6		# the chunky cel lip; it goes away when pressed
	s.bg_color = bg
	if kind == "quiet":
		s.border_color = SbTheme.MUTED
	match state:
		"hover":
			s.bg_color = bg.lightened(0.08)
		"pressed", "hover_pressed":
			s.bg_color = bg.darkened(0.18)
			s.border_width_bottom = SbTheme.OUTLINE_W
			s.content_margin_top = SbTheme.SPACE_XS + 6		# the text sinks with the face
			s.content_margin_bottom = SbTheme.SPACE_XS
		"disabled":
			# clearly "not now", and never mistaken for a quiet button: no lip, no light border, sunk into the BG
			s.bg_color = SbTheme.BG.lerp(SbTheme.PANEL, 0.3)
			s.border_color = SbTheme.OUTLINE
			s.border_width_bottom = SbTheme.OUTLINE_W
	return s


## Gallery only: make a button look like `state` without pressing it ("normal", "pressed", "disabled", "focus").
static func preview_state(b: Button, state: String) -> void:
	if state == "disabled":
		b.disabled = true
	elif state == "pressed" and b is SbButton:
		b.add_theme_stylebox_override(&"normal", button_style((b as SbButton).kind, "pressed"))
		(b as SbButton).preview_pressed = true
	elif state == "focus":
		b.set_meta(&"sb_preview_focus", true)
		b.queue_redraw()


static func _play_click() -> void:
	if click_stream == null and not _click_checked:
		_click_checked = true
		if ResourceLoader.exists(SbTheme.CLICK_SOUND_PATH):
			click_stream = load(SbTheme.CLICK_SOUND_PATH) as AudioStream
	if click_stream == null:
		return
	var am := SbTheme._autoload(&"AudioManager")
	if am != null and am.has_method("play_sfx"):
		click_count += 1
		am.call("play_sfx", click_stream, SbTheme.CLICK_DB)


class SbButton extends Button:
	var kind := "primary"
	var icon_kind := ""
	var preview_pressed := false
	var _finger := -1
	var _no_ms := -100000

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		button_down.connect(_down)
		button_up.connect(_up)
		pressed.connect(SbKit._play_click)
		resized.connect(func() -> void: pivot_offset = Vector2(size.x * 0.5, size.y * 0.62))

	func _exit_tree() -> void:
		SbKit._stop(self, &"_sb_press")
		scale = Vector2.ONE
		_finger = -1

	## A second finger (the first one is on the stick or the wheel) is not turned into a mouse click by the
	## engine, so it is handled here; the first finger arrives as the emulated mouse click and the Button does it.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.index == 0 and Input.emulate_mouse_from_touch:
				return
			if t.pressed:
				if disabled:
					_no()
				elif _finger < 0:
					_finger = t.index
					_down()
			elif t.index == _finger:
				_finger = -1
				_up()
				if not disabled and Rect2(Vector2.ZERO, size).has_point(t.position):
					if toggle_mode:
						button_pressed = not button_pressed
					pressed.emit()
			accept_event()
		elif disabled and event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_no()

	func _down() -> void:
		if disabled:
			return
		SbKit._stop(self, &"_sb_press")
		var tw := SbKit.tween(self)
		if tw == null:
			return
		set_meta(&"_sb_press", tw)
		var k := SbTheme.PRESS_SQUASH
		tw.tween_property(self, "scale", Vector2(k, k), SbTheme.PRESS_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _up() -> void:
		SbKit._stop(self, &"_sb_press")
		var tw := SbKit.tween(self)
		if tw == null:
			scale = Vector2.ONE
			return
		set_meta(&"_sb_press", tw)
		tw.tween_property(self, "scale", Vector2.ONE, SbTheme.RELEASE_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	## A tap on a disabled button: a small "not now" wiggle (none with reduce-motion).
	func _no() -> void:
		var now := Time.get_ticks_msec()
		if now - _no_ms < 300:
			return
		_no_ms = now
		SbKit.wiggle(self)

	func _draw() -> void:
		var pressed_look := preview_pressed or (is_pressed() and not toggle_mode) or get_draw_mode() == DRAW_PRESSED
		if not disabled and not pressed_look and kind != "quiet" and size.x > 40.0:
			# soft cel highlight along the top of the face
			var hl := StyleBoxFlat.new()
			hl.bg_color = Color(1, 1, 1, 0.22)
			hl.set_corner_radius_all(int(SbTheme.RADIUS * 0.6))
			draw_style_box(hl, Rect2(Vector2(SbTheme.OUTLINE_W + 8, SbTheme.OUTLINE_W + 5), Vector2(size.x - 2 * (SbTheme.OUTLINE_W + 8), maxf(6.0, size.y * 0.16))))
		if icon_kind != "":
			var sink := 4.0 if pressed_look else 0.0
			var col := SbTheme.MUTED if disabled else SbTheme.TEXT
			SbKit.draw_glyph(self, icon_kind, Vector2(size.x * 0.5, size.y * 0.5 - 3.0 + sink), minf(size.x, size.y) * 0.3, col)
		if has_meta(&"sb_preview_focus"):
			draw_style_box(SbKit.button_style(kind, "focus"), Rect2(Vector2.ZERO, size))


# ================================================================ panels

## kind "panel" (raised, outlined), "card" (lighter, for list items), "inset" (darker well).
static func panel(kind: String = "panel") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", panel_style(kind))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func panel_style(kind: String = "panel") -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = SbTheme.PANEL
	if kind == "card":
		s.bg_color = SbTheme.PANEL.lightened(0.1)
	elif kind == "inset":
		s.bg_color = SbTheme.BG.lerp(SbTheme.PANEL, 0.35)
	s.set_corner_radius_all(SbTheme.RADIUS)
	s.set_border_width_all(SbTheme.OUTLINE_W)
	s.border_color = SbTheme.OUTLINE
	if kind != "inset":
		s.border_width_bottom = SbTheme.OUTLINE_W + 4
	s.set_content_margin_all(SbTheme.SPACE_M)
	s.shadow_color = Color(SbTheme.OUTLINE, 0.45 if kind == "panel" else 0.0)
	s.shadow_size = 10 if kind == "panel" else 0
	s.shadow_offset = Vector2(0, 6)
	return s


## A card: panel with an optional title row and a body VBox. Add content to `card_body(card)`.
static func card(heading: String = "", kind: String = "card") -> PanelContainer:
	var p := panel(kind)
	var box := VBoxContainer.new()
	box.name = "Body"
	box.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	p.add_child(box)
	if heading != "":
		var h := label(heading, SbTheme.BUTTON, SbTheme.PRIMARY, "start", "line")
		h.name = "Heading"
		h.add_theme_font_override(&"font", SbTheme.strong_font())
		box.add_child(h)
	return p


static func card_body(c: PanelContainer) -> VBoxContainer:
	return c.get_node_or_null(^"Body") as VBoxContainer


# ================================================================ popups and back

## A popup over `host` (a CanvasLayer or a non-container Control that covers the screen). The veil hides what is
## behind (SbTheme.VEIL_SEE_THROUGH) and swallows every tap; the panel pops in. Close with the X, Android back
## or Escape (both through handle_back(): only the TOP popup closes), or popup.close(). Works while the tree is
## paused. Content goes into popup.body.
static func popup(host: Node, heading: String, with_close: bool = true) -> SbPopup:
	var p := SbPopup.new()
	p.build(heading, with_close)
	host.add_child(p)
	_popups.append(p)
	p.arrive()
	return p


## Closes the top popup. true when one was closed (the back press is used up), false when none is open: the
## screen then does its own back action (pause in play, "exit?" on the start screen).
static func handle_back() -> bool:
	var top := top_popup()
	if top == null:
		return false
	top.close("back")
	return true


static func top_popup() -> SbPopup:
	for i in range(_popups.size() - 1, -1, -1):
		var p: Variant = _popups[i]
		if is_instance_valid(p) and not (p as SbPopup).closing and (p as SbPopup).is_inside_tree():
			return p as SbPopup
	return null


static func popup_count() -> int:
	var n := 0
	for p in _popups:
		if is_instance_valid(p) and not (p as SbPopup).closing:
			n += 1
	return n


## One OS back press reaches every node (it is a propagated notification): this makes sure it is used once.
static func os_back() -> bool:
	var f := Engine.get_process_frames()
	if f == _back_frame:
		return _back_result
	_back_frame = f
	_back_result = handle_back()
	return _back_result


static func _forget_popup(p: SbPopup) -> void:
	_popups.erase(p)
	var keep: Array = []
	for q in _popups:
		if is_instance_valid(q):
			keep.append(q)
	_popups = keep


## A node a screen adds once: Android back / Escape close the top popup, and when no popup is open it emits
## `back_unhandled` for the screen's own back action. Needs application/config/quit_on_go_back=false
## (project.godot) or Android quits before the game sees the press.
static func back_catcher() -> SbBackCatcher:
	return SbBackCatcher.new()


class SbBackCatcher extends Node:
	signal back_unhandled

	func _init() -> void:
		name = "SbBackCatcher"
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			if not SbKit.os_back():
				back_unhandled.emit()

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			get_viewport().set_input_as_handled()
			if not SbKit.os_back():
				back_unhandled.emit()


class SbPopup extends ColorRect:
	signal closed(how: String)
	var panel_box: PanelContainer
	var body: VBoxContainer
	var heading_label: Label
	var close_button: SbButton
	var closing := false
	var _alpha := 1.0 - SbTheme.VEIL_SEE_THROUGH

	func _init() -> void:
		name = "SbPopup"
		color = Color(SbTheme.BG, _alpha)
		mouse_filter = Control.MOUSE_FILTER_STOP
		process_mode = Node.PROCESS_MODE_ALWAYS
		add_to_group(&"sb_modal")
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func build(heading: String, with_close: bool) -> void:
		var frame := SbKit.safe_frame(SbTheme.SPACE_M)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(frame)
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(center)
		panel_box = SbKit.panel("panel")
		panel_box.name = "PopupPanel"
		panel_box.mouse_filter = Control.MOUSE_FILTER_STOP
		center.add_child(panel_box)
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", SbTheme.SPACE_M)
		panel_box.add_child(col)
		var head := HBoxContainer.new()
		head.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
		col.add_child(head)
		heading_label = SbKit.title(heading, SbTheme.TITLE)
		heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(heading_label)
		if with_close:
			close_button = SbKit.icon_button("close", "CloseButton")
			close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			close_button.pressed.connect(close.bind("button"))
			head.add_child(close_button)
		body = VBoxContainer.new()
		body.name = "Body"
		body.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
		col.add_child(body)
		resized.connect(_size_panel)

	func _ready() -> void:
		_size_panel()

	func _size_panel() -> void:
		if panel_box == null:
			return
		var view := get_viewport_rect().size
		panel_box.custom_minimum_size.x = minf(720.0, view.x - 2.0 * SbTheme.SPACE_M - _side_insets())

	func _side_insets() -> float:
		var ins := SbKit.safe_insets(get_viewport())
		return float(ins.left) + float(ins.right)

	func arrive() -> void:
		var tw := SbKit.tween(self)
		if tw == null:
			color.a = _alpha
			return
		color.a = 0.0
		tw.tween_property(self, "color:a", _alpha, SbTheme.POP_SEC * 0.6)
		SbKit.pop_in(panel_box, 0.0, 0.86)

	## Closes this popup (how: "button", "back", "code"). Taps go through to the screen below at once.
	func close(how: String = "code") -> void:
		if closing:
			return
		closing = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for b in find_children("*", "BaseButton", true, false):
			(b as BaseButton).disabled = true
			(b as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		remove_from_group(&"sb_modal")
		SbKit._forget_popup(self)
		closed.emit(how)
		var tw := SbKit.tween(self)
		if tw == null:
			queue_free()
			return
		panel_box.pivot_offset = panel_box.size * 0.5
		tw.tween_property(self, "color:a", 0.0, SbTheme.LEAVE_SEC)
		tw.parallel().tween_property(panel_box, "scale", Vector2(0.92, 0.92), SbTheme.LEAVE_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(panel_box, "modulate:a", 0.0, SbTheme.LEAVE_SEC)
		tw.tween_callback(queue_free)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			SbKit.os_back()
		elif what == NOTIFICATION_PREDELETE:
			SbKit._popups.erase(self)

	func _unhandled_input(event: InputEvent) -> void:
		if not closing and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			get_viewport().set_input_as_handled()
			SbKit.os_back()


# ================================================================ toast

## A short message at the top of the safe area for TOAST_SEC; a new toast replaces the old one. Never takes taps.
## kind: "info", "good", "warning", "danger". `host`: CanvasLayer or full-screen Control.
static func toast(host: Node, text: String, kind: String = "info") -> PanelContainer:
	if _toast != null:
		var old: Variant = _toast.get_ref()
		if is_instance_valid(old):
			(old as Node).queue_free()
	var t := PanelContainer.new()
	t.name = "SbToast"
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	var s := panel_style("panel")
	s.border_color = {"good": SbTheme.GOOD, "warning": SbTheme.WARNING, "danger": SbTheme.DANGER}.get(kind, SbTheme.OUTLINE)
	s.set_content_margin_all(SbTheme.SPACE_S)
	s.content_margin_left = SbTheme.SPACE_M
	s.content_margin_right = SbTheme.SPACE_M
	t.add_theme_stylebox_override(&"panel", s)
	var l := label(text, SbTheme.BODY, SbTheme.TEXT, "center", "para")
	l.name = "ToastText"
	t.add_child(l)
	t.set_anchors_preset(Control.PRESET_CENTER_TOP)
	t.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.add_child(t)
	_toast = weakref(t)
	var view := t.get_viewport_rect().size
	var ins := safe_insets(t.get_viewport())
	var w := minf(680.0, view.x - 2.0 * SbTheme.SPACE_M - float(ins.left) - float(ins.right))
	t.custom_minimum_size.x = w
	t.offset_left = -w * 0.5
	t.offset_right = w * 0.5
	var top := float(ins.top) + SbTheme.SPACE_M
	t.offset_top = top
	var tw := tween(t)
	if tw == null:
		# bound to the toast itself: the connection goes away if the screen frees it first
		t.get_tree().create_timer(SbTheme.TOAST_SEC, true, false, true).timeout.connect(t.queue_free)
		return t
	t.modulate.a = 0.0
	t.offset_top = top - 30.0
	tw.tween_property(t, "offset_top", top, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(t, "modulate:a", 1.0, 0.12)
	tw.tween_interval(SbTheme.TOAST_SEC)
	tw.tween_property(t, "modulate:a", 0.0, 0.2)
	tw.tween_callback(t.queue_free)
	return t


# ================================================================ counters and rewards

## Whole number with thousands grouping ("12,345"). The one number formatter for every screen.
static func fmt_int(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out


## A number that counts up or down to each new value (exact at the end). kind "money" (coin icon, $ prefix,
## MONEY colour), "score" (no icon) or "plain". set_value(v) to change it.
static func counter(value: int = 0, kind: String = "plain", px: int = SbTheme.HEADING) -> SbCounter:
	var c := SbCounter.new()
	c.kind = kind
	c.build(value, px)
	return c


class SbCounter extends HBoxContainer:
	var kind := "plain"
	var value := 0
	var value_label: Label
	var glyph: Control
	var _shown := 0.0

	func build(v: int, px: int) -> void:
		name = "SbCounter"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
		alignment = BoxContainer.ALIGNMENT_CENTER
		if kind == "money":
			glyph = SbKit.icon("coin", px * 1.1)
			add_child(glyph)
		value = v
		_shown = float(v)
		value_label = Label.new()
		value_label.name = "Value"
		value_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		SbKit._type(value_label, SbTheme.strong_font(), SbTheme.snap_size(px), SbTheme.MONEY if kind == "money" else SbTheme.TEXT, true)
		add_child(value_label)
		_write(v)

	## Counts from what is shown to `v`; `animate` false (or reduce-motion) writes it at once. Ends exactly on v.
	func set_value(v: int, animate: bool = true) -> void:
		value = v
		SbKit._stop(self, &"_sb_count")
		_reserve(v)
		var tw := SbKit.tween(self) if animate else null
		if tw == null or is_equal_approx(_shown, float(v)):
			_shown = float(v)
			_write(v)
			return
		set_meta(&"_sb_count", tw)
		var sec := clampf(SbTheme.COUNT_MIN_SEC + 0.0015 * absf(float(v) - _shown), SbTheme.COUNT_MIN_SEC, SbTheme.COUNT_MAX_SEC)
		tw.tween_method(_step, _shown, float(v), sec).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_land)

	## The whole number on screen right now.
	func shown_value() -> int:
		return int(round(_shown))

	func _step(f: float) -> void:
		_shown = f
		_write(int(round(f)))

	func _land() -> void:
		_shown = float(value)
		_write(value)
		SbKit.bump(self, 0.12)

	func _write(n: int) -> void:
		value_label.text = SbKit.fmt_int(n)

	## Width for the widest number on the way, so the row does not jump while counting.
	func _reserve(v: int) -> void:
		var widest := SbKit.fmt_int(maxi(absi(v), absi(int(_shown)))).replace("1", "0").replace("2", "0").replace("3", "0").replace("4", "0").replace("5", "0").replace("6", "0").replace("7", "0").replace("8", "0").replace("9", "0")
		var f := value_label.get_theme_font(&"font")
		if f != null:
			value_label.custom_minimum_size.x = f.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, value_label.get_theme_font_size(&"font_size")).x + float(SbTheme.TEXT_OUTLINE)


## Small icons fly on arcs from `from_global` to `target` (a counter or any control); the target bumps as each
## lands and `on_land` runs once, at the first landing (write the new number there). With reduce-motion nothing
## flies: on_land runs at once. Returns the seconds until the first landing.
static func fly_to(from_global: Vector2, target: Control, kind: String = "coin", count: int = 5, on_land: Callable = Callable()) -> float:
	var layer := _fx_layer(target)
	if layer == null or not animating() or count <= 0:
		if on_land.is_valid():
			on_land.call()
		return 0.0
	return layer.fly(from_global, target, kind, mini(count, 10), on_land)


static func _fx_layer(anchor: Control) -> SbFx:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_inside_tree():
		return null
	var top := anchor
	while top.get_parent() is Control:
		top = top.get_parent() as Control
	if top.has_meta(&"_sb_fx") and is_instance_valid(top.get_meta(&"_sb_fx")):
		return top.get_meta(&"_sb_fx") as SbFx
	var fx := SbFx.new()
	top.add_child(fx, false, Node.INTERNAL_MODE_FRONT)
	top.set_meta(&"_sb_fx", fx)
	return fx


## Draws every flying icon of one screen; processes only while something is in the air.
class SbFx extends Control:
	var _items: Array = []		# [from, ctrl, to, t (neg = waiting), rate, kind, batch]
	var _lands: Array = []		# [WeakRef target, Callable, landed count]

	func _init() -> void:
		name = "SbFx"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 100
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_process(false)

	func in_air() -> int:
		return _items.size()

	func fly(from_g: Vector2, target: Control, kind: String, count: int, on_land: Callable) -> float:
		var inv := get_global_transform().affine_inverse()
		var from := inv * from_g
		var to := inv * target.get_global_rect().get_center()
		_lands.append([weakref(target), on_land, 0])
		var first := 99.0
		for i in count:
			var sec := SbTheme.FLY_SEC * (0.85 + 0.06 * float(i))
			var wait := 0.04 * float(i)
			first = minf(first, sec + wait)
			var side := Vector2(-(to - from).y, (to - from).x).normalized() * (60.0 + 25.0 * float(i % 3)) * (1.0 if i % 2 == 0 else -1.0)
			var mid := from.lerp(to, 0.4) + side + Vector2(0, -80)
			_items.append([from + Vector2(float(i % 3 - 1) * 14.0, float(i % 2) * 10.0), mid, to, -wait / sec, 1.0 / sec, kind, _lands.size() - 1])
		set_process(true)
		return first

	func _process(delta: float) -> void:
		var keep: Array = []
		for it in _items:
			it[3] = float(it[3]) + delta * float(it[4])
			if float(it[3]) >= 1.0:
				_landed(int(it[6]))
			else:
				keep.append(it)
		_items = keep
		if _items.is_empty():
			_lands.clear()
			set_process(false)
		queue_redraw()

	func _landed(batch: int) -> void:
		var land: Array = _lands[batch]
		var target := (land[0] as WeakRef).get_ref() as Control
		if target != null and is_instance_valid(target):
			SbKit.bump(target, 0.14)
		land[2] = int(land[2]) + 1
		if int(land[2]) == 1 and (land[1] as Callable).is_valid():
			(land[1] as Callable).call()

	func _draw() -> void:
		for it in _items:
			var t := float(it[3])
			if t < 0.0:
				continue
			var e := t * t * (3.0 - 2.0 * t)
			var u := 1.0 - e
			var p: Vector2 = (it[0] as Vector2) * (u * u) + (it[1] as Vector2) * (2.0 * u * e) + (it[2] as Vector2) * (e * e)
			SbKit.draw_glyph(self, str(it[5]), p, 18.0 * (1.0 - 0.25 * e), SbTheme.MONEY)


## A quick scale punch on a control that just changed. Nothing with reduce-motion.
static func bump(node: Control, amount: float = 0.15) -> void:
	if node == null or not is_instance_valid(node):
		return
	_stop(node, &"_sb_bump")
	var tw := tween(node)
	if tw == null:
		node.scale = Vector2.ONE
		return
	node.set_meta(&"_sb_bump", tw)
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * (1.0 + amount)
	tw.tween_property(node, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A short side-to-side "no" (cannot afford, disabled tap). Moves by differences so a container cannot strand it.
static func wiggle(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	_stop(node, &"_sb_wiggle")
	var tw := tween(node)
	if tw == null:
		return
	node.set_meta(&"_sb_wiggle", tw)
	node.set_meta(&"_sb_dx", 0.0)
	var from := 0.0
	for dx in [12.0, -10.0, 6.0, 0.0]:
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(node):
				node.position.x += v - float(node.get_meta(&"_sb_dx", 0.0))
				node.set_meta(&"_sb_dx", v), from, dx, 0.045)
		from = dx


# ================================================================ badges

## A round "!" (or a short number) on the top corner of `host`. Free it to remove it.
static func badge(host: Control, text: String = "!", color: Color = SbTheme.DANGER) -> Control:
	var b := SbBadge.new()
	b.text = text
	b.color = color
	b.name = "SbBadge"
	host.add_child(b)
	return b


## A small NEW dot (no text) on the top corner of `host`.
static func new_dot(host: Control) -> Control:
	var b := SbBadge.new()
	b.text = ""
	b.color = SbTheme.GOOD
	b.name = "SbNewDot"
	host.add_child(b)
	return b


## Top-level so a Container host (a PanelContainer card) cannot stretch it over its content; it follows the
## host's top-right corner every frame it is visible.
class SbBadge extends Control:
	var text := "!"
	var color := SbTheme.DANGER

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = true
		z_index = 5
		var r := 26.0 if text != "" else 15.0
		var w := r * 2.0
		if text.length() > 1:
			w = maxf(w, SbTheme.strong_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x + 24.0)
		size = Vector2(w, r * 2.0)
		_follow()

	func _process(_d: float) -> void:
		_follow()

	func _follow() -> void:
		var host := get_parent() as Control
		if host == null:
			return
		var r := host.get_global_rect()
		var p := Vector2(r.end.x - size.x + 10.0, r.position.y - 12.0)
		if global_position != p:
			global_position = p
		visible = host.is_visible_in_tree()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(int(size.y * 0.5))
		box.set_border_width_all(SbTheme.OUTLINE_W)
		box.border_color = SbTheme.OUTLINE
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		if text != "":
			var f := SbTheme.strong_font()
			var px := SbTheme.SMALL
			var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
			var pos := Vector2((size.x - sz.x) * 0.5, (size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5)
			draw_string_outline(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, SbTheme.OUTLINE)
			draw_string(f, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SbTheme.TEXT)


# ================================================================ arrival

## A control pops in (scale `from` -> 1 with back ease, fade in). Instant with reduce-motion.
static func pop_in(node: Control, delay: float = 0.0, from: float = 0.86, sec: float = SbTheme.POP_SEC) -> void:
	if node == null:
		return
	if not node.is_inside_tree():
		node.tree_entered.connect(pop_in.bind(node, delay, from, sec), CONNECT_ONE_SHOT)
		return
	_stop(node, &"_sb_pop")
	var tw := tween(node)
	if tw == null:
		node.scale = Vector2.ONE
		node.modulate.a = 1.0
		return
	node.set_meta(&"_sb_pop", tw)
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(from, from)
	node.modulate.a = 0.0
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		if is_instance_valid(node): node.pivot_offset = node.size * 0.5)
	tw.tween_property(node, "scale", Vector2.ONE, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(node, "modulate:a", 1.0, minf(0.12, sec))


## Controls of a list arrive one after the other; the whole list is in within ARRIVE_MAX_SEC. Never blocks input.
static func arrive(nodes: Array, stagger: float = SbTheme.STAGGER_SEC) -> void:
	var step := minf(stagger, SbTheme.ARRIVE_MAX_SEC / maxf(1.0, float(nodes.size())))
	for i in nodes.size():
		var c := nodes[i] as Control
		if c != null:
			pop_in(c, step * float(i), 0.9, 0.16)


# ================================================================ safe area

## Insets of the notch / island / home indicator / rounded corners in CANVAS units: {top, bottom, left, right}.
## Same conversion as MobileControls.safe_rect_canvas (pixels scaled by visible_rect / window size). Zero on
## desktop unless `fake_insets` is set.
static func safe_insets(viewport: Viewport) -> Dictionary:
	if fake_insets is Dictionary:
		return fake_insets as Dictionary
	var none := {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	if viewport == null or not OS.has_feature("mobile"):
		return none
	var vp := viewport.get_visible_rect()
	var sr: Rect2i = DisplayServer.get_display_safe_area()
	if sr.size.x <= 0 or sr.size.y <= 0:
		sr = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var win := DisplayServer.window_get_size()
	if sr.size.x <= 0 or sr.size.y <= 0 or win.x <= 0 or win.y <= 0:
		return none
	var sx := vp.size.x / float(win.x)
	var sy := vp.size.y / float(win.y)
	var safe := Rect2(Vector2(sr.position.x * sx, sr.position.y * sy), Vector2(sr.size.x * sx, sr.size.y * sy))
	safe = safe.intersection(vp) if safe.intersects(vp) else vp
	return {"top": maxf(0.0, safe.position.y - vp.position.y), "bottom": maxf(0.0, vp.end.y - safe.end.y),
		"left": maxf(0.0, safe.position.x - vp.position.x), "right": maxf(0.0, vp.end.x - safe.end.x)}


## The safe rect itself, in canvas units.
static func safe_rect(viewport: Viewport) -> Rect2:
	var vp := viewport.get_visible_rect()
	var i := safe_insets(viewport)
	return Rect2(vp.position + Vector2(float(i.left), float(i.top)), vp.size - Vector2(float(i.left) + float(i.right), float(i.top) + float(i.bottom)))


## Full-screen MarginContainer whose margins are the safe insets plus `extra`. Re-applies on every resize and
## on refresh_safe(). Put a screen's content inside it.
static func safe_frame(extra: float = SbTheme.SPACE_M) -> MarginContainer:
	var m := SbSafe.new()
	m.extra = extra
	return m


## Re-apply every safe frame (after fake_insets changes).
static func refresh_safe(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group(&"sb_safe"):
		(n as SbSafe).apply()


class SbSafe extends MarginContainer:
	var extra := float(SbTheme.SPACE_M)

	func _init() -> void:
		name = "SbSafe"
		add_to_group(&"sb_safe")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		get_viewport().size_changed.connect(apply)
		apply()

	func apply() -> void:
		if not is_inside_tree():
			return
		var i := SbKit.safe_insets(get_viewport())
		add_theme_constant_override(&"margin_top", int(round(float(i.top) + extra)))
		add_theme_constant_override(&"margin_bottom", int(round(float(i.bottom) + extra)))
		add_theme_constant_override(&"margin_left", int(round(float(i.left) + extra)))
		add_theme_constant_override(&"margin_right", int(round(float(i.right) + extra)))


# ================================================================ icons

## A drawn icon (no font glyph needed: "✕" is in none of the bundled fonts).
static func icon(kind: String, px: float = 56.0, tint: Color = SbTheme.TEXT) -> Control:
	var g := SbGlyph.new()
	g.kind = kind
	g.tint = tint
	g.custom_minimum_size = Vector2(px, px)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return g


class SbGlyph extends Control:
	var kind := "coin"
	var tint := SbTheme.TEXT

	func _draw() -> void:
		SbKit.draw_glyph(self, kind, size * 0.5, minf(size.x, size.y) * 0.42, tint)


## Draws icon `kind` centred at `c` with radius `r` on any CanvasItem.
static func draw_glyph(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(4.0, r * 0.28)
	var ow := w + 6.0
	match kind:
		"close":
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				ci.draw_line(c - d * r * 0.7, c + d * r * 0.7, SbTheme.OUTLINE, ow, true)
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				ci.draw_line(c - d * r * 0.7, c + d * r * 0.7, col, w, true)
		"back":
			var pts := PackedVector2Array([c + Vector2(r * 0.25, -r * 0.75), c + Vector2(-r * 0.5, 0), c + Vector2(r * 0.25, r * 0.75)])
			ci.draw_polyline(pts, SbTheme.OUTLINE, ow, true)
			ci.draw_polyline(pts, col, w, true)
		"pause":
			for x in [-0.35, 0.35]:
				var rr := Rect2(c + Vector2(r * x - w * 0.6, -r * 0.7), Vector2(w * 1.2, r * 1.4))
				ci.draw_rect(rr.grow(3.0), SbTheme.OUTLINE)
				ci.draw_rect(rr, col)
		"play":
			var tri := PackedVector2Array([c + Vector2(-r * 0.45, -r * 0.7), c + Vector2(r * 0.7, 0), c + Vector2(-r * 0.45, r * 0.7)])
			_outlined(ci, tri, col)
		"check":
			var pts2 := PackedVector2Array([c + Vector2(-r * 0.6, 0), c + Vector2(-r * 0.15, r * 0.5), c + Vector2(r * 0.65, -r * 0.5)])
			ci.draw_polyline(pts2, SbTheme.OUTLINE, ow, true)
			ci.draw_polyline(pts2, col, w, true)
		"plus":
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - d * r * 0.7, c + d * r * 0.7, SbTheme.OUTLINE, ow, true)
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - d * r * 0.7, c + d * r * 0.7, col, w, true)
		"gear":
			var teeth := PackedVector2Array()
			for i in 16:
				var a := TAU * float(i) / 16.0
				teeth.append(c + Vector2.from_angle(a) * (r * (0.95 if i % 2 == 0 else 0.72)))
			_outlined(ci, teeth, col)
			ci.draw_circle(c, r * 0.3, SbTheme.OUTLINE)
		"coin":
			ci.draw_circle(c, r + 3.0, SbTheme.OUTLINE)
			ci.draw_circle(c, r, SbTheme.MONEY)
			ci.draw_circle(c, r * 0.62, SbTheme.MONEY.lightened(0.3))
			ci.draw_circle(c, r * 0.4, SbTheme.MONEY)
		"heart":
			var hp := PackedVector2Array()
			for i in 24:
				var t := TAU * float(i) / 24.0
				hp.append(c + Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))) * (r / 17.0))
			_outlined(ci, hp, SbTheme.DANGER)
		"star":
			var sp := PackedVector2Array()
			for i in 10:
				sp.append(c + Vector2.from_angle(-PI * 0.5 + PI * float(i) / 5.0) * (r if i % 2 == 0 else r * 0.45))
			_outlined(ci, sp, SbTheme.PRIMARY)
		"info":
			ci.draw_circle(c, r + 3.0, SbTheme.OUTLINE)
			ci.draw_circle(c, r, SbTheme.SECONDARY)
			ci.draw_rect(Rect2(c + Vector2(-w * 0.5, -r * 0.1), Vector2(w, r * 0.65)), SbTheme.TEXT)
			ci.draw_circle(c + Vector2(0, -r * 0.42), w * 0.6, SbTheme.TEXT)
		_:
			ci.draw_circle(c, r, col)


static func _outlined(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	ci.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ci.draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)
