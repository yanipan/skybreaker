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
static var _catchers: Array = []	# SbBackCatcher in the tree, oldest first
static var _back_frame := -1
static var _back_result := false
static var _toast: WeakRef = null
## Frame in which the kit last asked for an interface sound (open, close, back, toggle, error...). A button click
## from the same frame is skipped, so one tap that opens a popup is heard once (the open), never tap + open.
static var _ui_frame := -1
## Every kit sound request, oldest first: [name, played]. Tests read it; capped at 64 entries.
static var sound_log: Array = []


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
## icons: "close", "back", "gear", "pause", "play", "check", "plus", "coin", "heart", "star", "info", "shield",
## "flag", "clock", "minus".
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


## An interface sound by name through AudioManager.ui (tap, back, open, close, toggle_on, toggle_off, error,
## cannot_afford, maxed, count_tick, reward, new_badge). Use it instead of AudioManager.ui from a kit screen: a
## button click in the same frame is then skipped (one sound per tap). Returns whether it played.
## `answers_tap` false for sounds that are not the answer to a tap (a counter rolling): the click stays.
static func ui_sound(sound: StringName, answers_tap: bool = true) -> bool:
	if answers_tap:
		_ui_frame = Engine.get_process_frames()
	var am := SbTheme._autoload(&"AudioManager")
	var played := false
	if am != null and am.has_method("ui"):
		played = bool(am.call("ui", sound))
	sound_log.append([sound, played])
	if sound_log.size() > 64:
		sound_log.pop_front()
	return played


## A moment sound (AudioManager.event), logged like ui_sound.
static func event_sound(sound: StringName) -> bool:
	var am := SbTheme._autoload(&"AudioManager")
	var played := false
	if am != null and am.has_method("event"):
		played = bool(am.call("event", sound))
	sound_log.append([sound, played])
	if sound_log.size() > 64:
		sound_log.pop_front()
	return played


## A kit button was pressed: the click plays at the end of the frame unless the press already made its own
## interface sound (a popup opening, a toggle, an error).
static func _click_soon() -> void:
	_click_at_frame_end.call_deferred(Engine.get_process_frames())


static func _click_at_frame_end(frame: int) -> void:
	if _ui_frame == frame:
		return
	_play_click()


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


## true when `c` sits in an SbScroll whose finger is dragging (or just dragged): a release there is a scroll.
static func scroll_blocked(c: Node) -> bool:
	var n: Node = c.get_parent() if c != null else null
	while n != null:
		if n is SbScroll:
			return (n as SbScroll).blocked()
		n = n.get_parent()
	return false


class SbButton extends Button:
	var kind := "primary"
	var icon_kind := ""
	var preview_pressed := false
	## Who holds this button: -1 nobody, a touch index (a finger the engine does not turn into a mouse click),
	## or MOUSE_OWNER (the mouse, real or emulated from the first finger). Only that pointer can press it:
	## every other finger or click is ignored until it lets go, so one gesture fires `pressed` at most once and
	## a second press needs its own full press and release.
	const MOUSE_OWNER := -100
	var _finger := -1
	var _emu_frame := -1		# frame an emulated mouse press arrived: the touch behind it comes right after
	var _emu_index := -1		# touch index whose emulated mouse click holds the button
	var _no_ms := -100000

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
		button_down.connect(_down)
		button_up.connect(_up)
		pressed.connect(SbKit._click_soon)
		set_process(false)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS		# painted icon glyphs
		resized.connect(func() -> void: pivot_offset = Vector2(size.x * 0.5, size.y * 0.62))

	func _exit_tree() -> void:
		SbKit._stop(self, &"_sb_press")
		scale = Vector2.ONE
		_finger = -1
		_emu_index = -1

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_finger = -1
			_emu_index = -1
		elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_PAUSED:
			_drop_hold()		# the release may never arrive: nobody holds the button any more

	## Forgets whoever holds the button, without `pressed`. A new press needs a fresh touch down.
	func _drop_hold() -> void:
		if _finger == -1:
			return
		var mouse := _finger == MOUSE_OWNER
		_finger = -1
		_emu_index = -1
		set_process(false)
		if mouse:
			_cancel_press()
		else:
			_up()

	## Runs only while a finger (not the mouse) holds the button: a button disabled mid-press loses the press,
	## so enabling it again before the finger lifts cannot fire a stale tap.
	func _process(_delta: float) -> void:
		if _finger < 0:
			set_process(false)
		elif disabled:
			_drop_hold()

	## A finger that lifts where this button never hears it (outside it, or over another control) would hold
	## it for ever: after the frame's own handling, anything still held by that finger is let go.
	func _input(event: InputEvent) -> void:
		if _finger >= 0 and event is InputEventScreenTouch and not event.pressed and event.index == _finger:
			_release_check.call_deferred(event.index)

	func _release_check(index: int) -> void:
		if _finger == index:
			_drop_hold()

	## The first finger arrives as the engine's emulated mouse click (sent just before its touch) and the Button
	## does it; any other finger is handled here. Whoever pressed first owns the button until it lets go.
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				if disabled:
					_no()
					return
				if _finger == MOUSE_OWNER:
					_finger = -1		# its release was lost: there is only one mouse
				if _finger != -1:
					accept_event()		# another finger holds it
					return
				_finger = MOUSE_OWNER
				_emu_frame = Engine.get_process_frames() if mb.device == InputEvent.DEVICE_ID_EMULATION else -1
				_emu_index = -1
			else:
				if _finger != MOUSE_OWNER:
					accept_event()		# not the pointer that pressed it
					return
				_finger = -1
				if SbKit.scroll_blocked(self):
					accept_event()		# the press became a list scroll: never a tap
					_cancel_press()
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.pressed:
				if _finger == MOUSE_OWNER and _emu_index == -1 and _emu_frame == Engine.get_process_frames():
					_emu_index = t.index		# the finger behind the emulated click: the mouse path does it
					return
				accept_event()
				if _finger == t.index:
					_finger = -1		# its release was lost: one finger cannot be down twice
				if disabled:
					_no()
				elif _finger == -1:
					_finger = t.index
					set_process(true)
					_down()
				return
			if t.index == _emu_index:
				_emu_index = -1
				return
			accept_event()
			if t.index != _finger:
				return
			_finger = -1
			_up()
			if not disabled and not SbKit.scroll_blocked(self) and Rect2(Vector2.ZERO, size).has_point(t.position):
				if toggle_mode:
					button_pressed = not button_pressed
				pressed.emit()

	## Ends a mouse press without `pressed` (BaseButton forgets the press when it is disabled for a moment).
	func _cancel_press() -> void:
		var was := disabled
		disabled = true
		disabled = was
		_up()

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
## paused. Content goes into popup.body. The title sits centred on the panel (the X does not push it aside).
## Sounds: ui "open" when it arrives, "close" / "back" when it goes (a click from the same tap is skipped).
## opts: "back" false = Android back / Escape cannot close it: the press is used up and `back_requested` fires
## (the screen decides); "silent" true = no open / close sound (a card that has its own sting).
static func popup(host: Node, heading: String, with_close: bool = true, opts: Dictionary = {}) -> SbPopup:
	var p := SbPopup.new()
	p.back_closes = bool(opts.get("back", true))
	p.silent = bool(opts.get("silent", false))
	p.build(heading, with_close)
	host.add_child(p)
	_popups.append(p)
	p.arrive()
	if not p.silent:
		ui_sound(&"open")
	return p


## Swaps `old` (an open popup, or null) for a new one in a single frame: the veil stays fully opaque the whole
## time (no fade out and in, so nothing behind flickers through), only the new panel pops in. `old` emits
## closed("replace") and is freed at the end of this frame. Same opts as popup().
static func popup_replace(old: Variant, host: Node, heading: String, with_close: bool = true, opts: Dictionary = {}) -> SbPopup:
	var had := old is SbPopup and is_instance_valid(old) and not (old as SbPopup).closing
	if had:
		(old as SbPopup).close_now("replace")
	elif old is Node and is_instance_valid(old):
		(old as Node).queue_free()
	var o := opts.duplicate()
	if had:
		o["silent"] = true		# set below: the arrival sound still plays once, the old one makes none
	var p := popup(host, heading, with_close, o)
	p.silent = bool(opts.get("silent", false))
	if had:
		p.color.a = p._alpha		# the veil is already there
		_kill_veil_fade(p)
		if not p.silent:
			ui_sound(&"open")
	return p


static func _kill_veil_fade(p: SbPopup) -> void:
	# arrive() started one tween on the popup itself (the veil fade); the panel pop has its own node.
	_kill_tweens(p)
	p.color.a = p._alpha


## Closes the top popup. true when one was closed (the back press is used up), false when none is open: the
## screen then does its own back action (pause in play, "exit?" on the start screen).
static func handle_back() -> bool:
	var top := top_popup()
	if top == null:
		return false
	if not top.back_closes:
		if top.back_requested.get_connections().size() > 0:
			ui_sound(&"back")
		top.back_requested.emit()
		return true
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


## The catcher that gets a back press no popup used: the one that entered the tree last (the screen on top,
## such as the shop over the game). Only it emits `back_unhandled`; every other catcher stays quiet.
static func top_catcher() -> SbBackCatcher:
	for i in range(_catchers.size() - 1, -1, -1):
		var c: Variant = _catchers[i]
		if is_instance_valid(c) and (c as Node).is_inside_tree():
			return c as SbBackCatcher
	return null


class SbBackCatcher extends Node:
	signal back_unhandled

	func _init() -> void:
		name = "SbBackCatcher"
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _enter_tree() -> void:
		SbKit._catchers.erase(self)
		SbKit._catchers.append(self)

	func _exit_tree() -> void:
		SbKit._catchers.erase(self)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			# The notification reaches every node: the popup check runs once per frame (os_back), and only
			# the top catcher does the screen's own back.
			if not SbKit.os_back() and SbKit.top_catcher() == self:
				back_unhandled.emit()
		elif what == NOTIFICATION_PREDELETE:
			SbKit._catchers.erase(self)

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
			if SbKit.top_popup() == null and SbKit.top_catcher() != self:
				return		# not the top screen: leave the key for the top catcher
			get_viewport().set_input_as_handled()
			if not SbKit.os_back():
				back_unhandled.emit()


class SbPopup extends ColorRect:
	signal closed(how: String)
	## Android back / Escape on a popup made with {"back": false} (it stays open; the screen decides).
	signal back_requested
	var panel_box: PanelContainer
	var body: VBoxContainer
	var heading_label: Label
	var close_button: SbButton
	var closing := false
	var back_closes := true
	var silent := false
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
		head.name = "Head"
		head.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
		col.add_child(head)
		if with_close:
			# an empty twin of the X on the other side keeps the title centred on the panel
			var twin := Control.new()
			twin.name = "HeadBalance"
			twin.custom_minimum_size = SbTheme.ICON_BUTTON
			twin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(twin)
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

	## Closes this popup (how: "button", "back", "code"). The veil keeps swallowing taps (and keeps guides
	## away) while the leave plays; taps reach the screen below once the popup is gone.
	func close(how: String = "code") -> void:
		if closing:
			return
		if not silent and how != "replace":
			SbKit.ui_sound(&"back" if how == "back" else &"close")
		closing = true
		panel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for b in find_children("*", "BaseButton", true, false):
			(b as BaseButton).disabled = true
			(b as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		SbKit._forget_popup(self)
		closed.emit(how)
		var tw := SbKit.tween(self)
		if tw == null:
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			remove_from_group(&"sb_modal")
			queue_free()
			return
		panel_box.pivot_offset = panel_box.size * 0.5
		tw.tween_property(self, "color:a", 0.0, SbTheme.LEAVE_SEC)
		tw.parallel().tween_property(panel_box, "scale", Vector2(0.92, 0.92), SbTheme.LEAVE_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(panel_box, "modulate:a", 0.0, SbTheme.LEAVE_SEC)
		tw.tween_callback(queue_free)

	## Gone at once (no leave), for popup_replace: the next popup is already in place under the same veil.
	func close_now(how: String = "replace") -> void:
		if closing:
			return
		closing = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		remove_from_group(&"sb_modal")
		SbKit._forget_popup(self)
		closed.emit(how)
		visible = false
		queue_free()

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
	if not t.is_inside_tree():
		# the host is not on screen yet: place and time the toast once it is
		t.tree_entered.connect(_toast_show.bind(t), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		return t
	_toast_show(t)
	return t


static func _toast_show(t: PanelContainer) -> void:
	if not is_instance_valid(t) or not t.is_inside_tree():
		return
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
		return
	t.modulate.a = 0.0
	t.offset_top = top - 30.0
	tw.tween_property(t, "offset_top", top, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(t, "modulate:a", 1.0, 0.12)
	tw.tween_interval(SbTheme.TOAST_SEC)
	tw.tween_property(t, "modulate:a", 0.0, 0.2)
	tw.tween_callback(t.queue_free)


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
	## true: ui "count_tick" while it rolls (at most one per TICK_MS; AudioManager climbs the scale per tick).
	var tick_sound := false
	const TICK_MS := 70
	var ticks := 0		## ticks asked for (tests)
	var _shown := 0.0
	var _tick_ms := -100000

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
	## The same value again is a no-op (no tween is made; a running count to it carries on).
	func set_value(v: int, animate: bool = true) -> void:
		var counting := has_meta(&"_sb_count") and (get_meta(&"_sb_count") as Tween).is_valid()
		if v == value and (counting or is_equal_approx(_shown, float(v))):
			if not animate and counting:
				SbKit._stop(self, &"_sb_count")
				_shown = float(v)
				_write(v)
			return
		value = v
		SbKit._stop(self, &"_sb_count")
		_reserve(v)
		if not animate or is_equal_approx(_shown, float(v)) or not SbKit.animating() or not is_inside_tree():
			_shown = float(v)
			_write(v)
			return
		var tw := SbKit.tween(self)
		if tw == null:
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
		var before := int(round(_shown))
		_shown = f
		var n := int(round(f))
		_write(n)
		if tick_sound and n != before:
			var now := Time.get_ticks_msec()
			if now - _tick_ms >= TICK_MS:
				_tick_ms = now
				ticks += 1
				SbKit.ui_sound(&"count_tick", false)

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
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
	# a shake cut short leaves its offset: put the control home before the next one starts
	var left := float(node.get_meta(&"_sb_dx", 0.0))
	if left != 0.0:
		node.position.x -= left
	node.set_meta(&"_sb_dx", 0.0)
	var tw := tween(node)
	if tw == null:
		return
	node.set_meta(&"_sb_wiggle", tw)
	var from := 0.0
	for dx in [12.0, -10.0, 6.0, 0.0]:
		tw.tween_method(func(v: float) -> void:
			if is_instance_valid(node):
				node.position.x += v - float(node.get_meta(&"_sb_dx", 0.0))
				node.set_meta(&"_sb_dx", v), from, dx, 0.045)
		from = dx


# ================================================================ badges

## A round "!" (or a short word such as "NEW!") on the top-right corner of `host`, sitting ABOVE the corner so
## it never covers the host's text. Free it to remove it. Inside a scroll list it is clipped by the list like the
## row it belongs to.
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


## On a plain control (a button) the badge is an ordinary child placed just outside the top edge, so a scroll
## list clips it with the row. On a Container host (a PanelContainer card would stretch a child over its
## content) it is top-level and follows the corner; then it hides whenever any part of it would leave the
## clipping rect of the list it is in (a top-level node is not clipped by its parents).
class SbBadge extends Control:
	var text := "!"
	var color := SbTheme.DANGER
	## How far the badge reaches down onto the host (canvas px). Button text never starts this close to the top.
	const OVERLAP := 10.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = get_parent() is Container
		z_index = 5
		var r := 26.0 if text != "" else 15.0
		var w := r * 2.0
		if text.length() > 1:
			w = maxf(w, SbTheme.strong_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x + 24.0)
		size = Vector2(w, r * 2.0)
		_follow()

	func _process(_d: float) -> void:
		_follow()

	## The badge rect in the host's own coordinates.
	func corner_rect() -> Rect2:
		var host := get_parent() as Control
		if host == null:
			return Rect2(Vector2.ZERO, size)
		return Rect2(Vector2(host.size.x - size.x - SbTheme.SPACE_XS, OVERLAP - size.y), size)

	func _follow() -> void:
		var host := get_parent() as Control
		if host == null:
			return
		var local := corner_rect()
		if not top_level:
			if position != local.position:
				position = local.position
			return
		var p := host.get_global_transform() * local.position
		if global_position != p:
			global_position = p
		var show := host.is_visible_in_tree()
		var clip := _clip_rect(host)
		if show and clip.size.x > 0.0:
			show = clip.grow(1.0).encloses(Rect2(p, size))
		visible = show

	## Global rect of the nearest ancestor that clips its children (a scroll list); size 0 when none.
	func _clip_rect(host: Control) -> Rect2:
		var n: Node = host.get_parent()
		while n != null:
			if n is Control and (n as Control).clip_contents:
				return (n as Control).get_global_rect()
			n = n.get_parent()
		return Rect2()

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


## Rank text for lists and medals: "#1" .. "#999", then "999+" (SbTheme.RANK_MAX_SHOWN). The exact rank of
## thousands of players means nothing to a child and does not fit a medal at SMALL.
static func fmt_rank(rank: int) -> String:
	if rank > SbTheme.RANK_MAX_SHOWN:
		return "%d+" % SbTheme.RANK_MAX_SHOWN
	return "#%d" % maxi(rank, 0)


## Medal colour for ranks 1-3 (gold, silver, bronze); TEXT for any other rank.
static func medal_color(rank: int) -> Color:
	match rank:
		1:
			return SbTheme.MEDAL_GOLD
		2:
			return SbTheme.MEDAL_SILVER
		3:
			return SbTheme.MEDAL_BRONZE
	return SbTheme.TEXT


# ================================================================ text field and scroll list

## A big text field in kit colours: inset well, blue rim, yellow rim and caret when focused, HEADING text,
## dim placeholder. Text typed is the player's own: never translated. `max_len` 0 = no limit.
static func text_field(placeholder: String = "", max_len: int = 0) -> LineEdit:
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
		var s := panel_style("inset")
		s.border_color = SbTheme.PRIMARY if st == "focus" else SbTheme.SECONDARY
		s.set_border_width_all(SbTheme.OUTLINE_W + (2 if st == "focus" else 0))
		s.content_margin_left = SbTheme.SPACE_M
		s.content_margin_right = SbTheme.SPACE_M
		s.content_margin_top = SbTheme.SPACE_XS
		s.content_margin_bottom = SbTheme.SPACE_XS
		e.add_theme_stylebox_override(StringName(st), s)
	return e


## A vertical list that scrolls by a finger (or mouse) drag that starts anywhere on it, rows and buttons
## included. A finger that moves more than SbScroll.DRAG_PX is a scroll, never a tap: a button whose release
## ends a drag checks `list.blocked()` and does nothing. With `content` the list is as tall as the content,
## never taller than `max_h` (0 = no cap). Signals for rows that are not buttons: `tapped(at)` (still and
## shorter than tap_ms), `long_pressed(at)` (still for long_press_ms; set it > 0 to turn it on).
static func scroll_list(content: Control = null, max_h: float = 0.0) -> SbScroll:
	var sc := SbScroll.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if content != null:
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(content)
		if max_h > 0.0:
			var fit := func() -> void:
				if is_instance_valid(sc) and is_instance_valid(content):
					sc.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, max_h)
			content.minimum_size_changed.connect(fit)
			fit.call()
	return sc


class SbScroll extends ScrollContainer:
	signal tapped(at: Vector2)
	signal long_pressed(at: Vector2)
	const DRAG_PX := 14.0
	## After a drag ends, buttons stay deaf this long (their release would otherwise count as a tap).
	const AFTER_DRAG_MS := 250
	var tap_ms := 400
	var long_press_ms := 0
	## Mouse wheel step for a list whose rows let the wheel through (0 = the ScrollContainer's own wheel).
	var wheel_step := 0.0
	var _idx := -1
	var _start := Vector2.ZERO
	var _last := 0.0
	var _pos := 0.0
	var _dragging := false
	var _down_ms := 0
	var _long_done := false
	var _blocked_until := 0

	func _init() -> void:
		name = "SbScroll"
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		follow_focus = true
		mouse_filter = Control.MOUSE_FILTER_PASS

	## true while a finger drags the list, and for a moment after: a button pressed then does nothing.
	func blocked() -> bool:
		return _dragging or Time.get_ticks_msec() < _blocked_until

	## A finger is down on the list and has not moved yet.
	func holding() -> bool:
		return _idx != -1 and not _dragging

	## Only the list of the TOP popup reacts (a list under another popup is covered by its veil).
	func _active() -> bool:
		if not is_visible_in_tree():
			return false
		var n: Node = get_parent()
		while n != null:
			if n is SbKit.SbPopup:
				return SbKit.top_popup() == n
			n = n.get_parent()
		return true

	func _process(_d: float) -> void:
		if long_press_ms <= 0 or _idx == -1 or _dragging or _long_done:
			return
		if Time.get_ticks_msec() - _down_ms >= long_press_ms:
			_long_done = true
			long_pressed.emit(_start)

	func _input(event: InputEvent) -> void:
		if not _active():
			if _idx != -1:
				_idx = -1
				_dragging = false
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.pressed:
				if _idx == -1 and get_global_rect().has_point(t.position):
					_begin(t.index, t.position)
			elif t.index == _idx:
				_end(t.position)
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			if d.index == _idx and _move(d.position):
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if _idx == -1 and get_global_rect().has_point(mb.position):
						_begin(100, mb.position)
				elif _idx == 100:
					_end(mb.position)
			elif wheel_step > 0.0 and mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_UP):
				if get_global_rect().has_point(mb.position):
					scroll_vertical += int(wheel_step * (1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0))
		elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _idx == 100:
			if _move((event as InputEventMouseMotion).position):
				get_viewport().set_input_as_handled()

	func _begin(idx: int, p: Vector2) -> void:
		_blocked_until = 0		# a new touch: the last drag's guard is over
		_idx = idx
		_start = p
		_last = p.y
		_pos = float(scroll_vertical)
		_dragging = false
		_long_done = false
		_down_ms = Time.get_ticks_msec()

	func _end(p: Vector2) -> void:
		var was_drag := _dragging
		var still := not _dragging and not _long_done and Time.get_ticks_msec() - _down_ms < tap_ms
		if was_drag:
			_blocked_until = Time.get_ticks_msec() + AFTER_DRAG_MS
		_idx = -1
		_dragging = false
		if still:
			tapped.emit(p)

	func _move(p: Vector2) -> bool:
		if not _dragging and absf(p.y - _start.y) > DRAG_PX:
			_dragging = true
			_last = p.y
		if not _dragging:
			return false
		var bar := get_v_scroll_bar()
		var max_y: float = maxf(0.0, bar.max_value - bar.page)
		_pos = clampf(_pos - (p.y - _last), 0.0, max_y)
		_last = p.y
		scroll_vertical = int(round(_pos))
		return true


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

## Every icon draw_glyph knows (anything else draws a plain dot).
const GLYPHS: Array[String] = ["close", "back", "pause", "play", "check", "plus", "minus", "gear", "coin", "heart",
	"star", "info", "shield", "flag", "clock", "torpedo", "repair"]
## Glyphs that have a painted icon (SbTheme.ICON_DIR/<kind>.png). One look for each everywhere: the HUD, the
## shop and the cards all draw through draw_glyph.
const PAINTED: Array[String] = ["coin", "heart", "star", "shield", "torpedo", "repair"]
## false = always the drawn shapes (tests, look checks).
static var painted_on := true
static var _painted: Dictionary = {}


## The painted texture of `kind`, or null (no painted icon, the file is missing, or painted_on is false).
static func painted_tex(kind: String) -> Texture2D:
	if not painted_on or not PAINTED.has(kind):
		return null
	if not _painted.has(kind):
		var path := SbTheme.ICON_DIR + kind + ".png"
		_painted[kind] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _painted[kind]


## The painted texture draw_glyph uses for `kind` at radius `r`, or null (drawn shape).
static func painted_for(kind: String, r: float) -> Texture2D:
	return painted_tex(kind) if r * 2.0 >= SbTheme.PAINTED_MIN_PX else null


## Kai's bust portrait in a round frame (mood: neutral, happy, sad, surprised; a missing file falls back to
## neutral, then to nothing: returns null). Display only. It pops in with the kit (none with reduce-motion).
static func portrait(mood: String, px: float = SbTheme.PORTRAIT_CARD) -> Control:
	var path := SbTheme.KAI_PORTRAIT_PATH % mood
	if not ResourceLoader.exists(path):
		path = SbTheme.KAI_PORTRAIT_PATH % "neutral"
		if not ResourceLoader.exists(path):
			return null
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var holder := Control.new()
	holder.name = "KaiPortrait"
	holder.set_meta(&"mood", mood)
	holder.custom_minimum_size = Vector2(px, px)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := Panel.new()
	disc.name = "Disc"
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = SbTheme.PORTRAIT_BG
	bg.set_corner_radius_all(int(px * 0.5))
	bg.anti_aliasing = true
	disc.add_theme_stylebox_override(&"panel", bg)
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	holder.add_child(disc)
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.add_child(pic)
	var ring := Panel.new()
	ring.name = "Ring"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.border_color = SbTheme.SECONDARY
	rs.set_border_width_all(SbTheme.OUTLINE_W)
	rs.set_corner_radius_all(int(px * 0.5))
	rs.anti_aliasing = true
	ring.add_theme_stylebox_override(&"panel", rs)
	holder.add_child(ring)
	pop_in(holder, 0.08)
	return holder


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

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS		# painted icons shrink cleanly

	func _draw() -> void:
		SbKit.draw_glyph(self, kind, size * 0.5, minf(size.x, size.y) * 0.42, tint)


## Draws icon `kind` centred at `c` with radius `r` on any CanvasItem.
static func draw_glyph(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var tex := painted_for(kind, r)
	if tex != null:
		# the drawn shapes reach r + 3 (outline); the painted art fills about 93% of its square
		var s := (r + 3.0) * 2.0 / 0.93
		var dim := Color(1, 1, 1, 0.55) if col == SbTheme.MUTED else Color.WHITE
		ci.draw_texture_rect(tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, dim)
		return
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
		"minus":
			ci.draw_line(c - Vector2(r * 0.7, 0), c + Vector2(r * 0.7, 0), SbTheme.OUTLINE, ow, true)
			ci.draw_line(c - Vector2(r * 0.7, 0), c + Vector2(r * 0.7, 0), col, w, true)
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
		"shield":
			var sh := PackedVector2Array([c + Vector2(0, -r * 0.92), c + Vector2(r * 0.8, -r * 0.6), c + Vector2(r * 0.72, r * 0.1),
				c + Vector2(r * 0.38, r * 0.62), c + Vector2(0, r * 0.92), c + Vector2(-r * 0.38, r * 0.62),
				c + Vector2(-r * 0.72, r * 0.1), c + Vector2(-r * 0.8, -r * 0.6)])
			_outlined(ci, sh, SbTheme.SECONDARY)
			var shine := PackedVector2Array([c + Vector2(0, -r * 0.62), c + Vector2(r * 0.5, -r * 0.42), c + Vector2(r * 0.45, r * 0.05), c + Vector2(0, r * 0.55)])
			ci.draw_colored_polygon(shine, SbTheme.SECONDARY.lightened(0.35))
		"flag":
			var pole := Rect2(c + Vector2(-r * 0.62, -r * 0.85), Vector2(maxf(4.0, r * 0.16), r * 1.7))
			ci.draw_rect(pole.grow(2.0), SbTheme.OUTLINE)
			ci.draw_rect(pole, col)
			var cloth := PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.85), c + Vector2(r * 0.75, -r * 0.5), c + Vector2(-r * 0.5, -r * 0.12)])
			_outlined(ci, cloth, SbTheme.WARNING)
		"torpedo":
			var ax := Vector2(1, -1).normalized()
			var nx := Vector2(ax.y, -ax.x)
			var body := PackedVector2Array([c + ax * r * 0.9, c + ax * r * 0.55 + nx * r * 0.3, c - ax * r * 0.55 + nx * r * 0.3,
				c - ax * r * 0.55 - nx * r * 0.3, c + ax * r * 0.55 - nx * r * 0.3])
			var flame := PackedVector2Array([c - ax * r * 0.55 + nx * r * 0.22, c - ax * r * 0.95, c - ax * r * 0.55 - nx * r * 0.22])
			_outlined(ci, flame, SbTheme.WARNING)
			_outlined(ci, body, SbTheme.DANGER)
		"repair":
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - d * r * 0.75, c + d * r * 0.75, SbTheme.OUTLINE, r * 0.5 + 6.0, true)
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - d * r * 0.75, c + d * r * 0.75, SbTheme.GOOD, r * 0.5, true)
		"clock":
			ci.draw_circle(c, r + 3.0, SbTheme.OUTLINE)
			ci.draw_circle(c, r, col)
			ci.draw_circle(c, r * 0.78, SbTheme.PANEL)
			ci.draw_line(c, c + Vector2(0, -r * 0.55), col, w, true)
			ci.draw_line(c, c + Vector2(r * 0.4, 0), col, w, true)
			ci.draw_circle(c, w * 0.7, col)
		_:
			ci.draw_circle(c, r, col)


static func _outlined(ci: CanvasItem, pts: PackedVector2Array, fill: Color) -> void:
	ci.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	ci.draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)
