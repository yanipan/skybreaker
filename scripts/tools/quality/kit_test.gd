extends Node
## UI kit test (scenes/tools/KitTest.tscn). Every interaction is a REAL event sent through
## Input.parse_input_event (InputEventScreenTouch with the engine's emulated mouse, InputEventMouseButton,
## InputEventKey, and the OS back notification); nothing calls pressed.emit() or a handler.
## Own prefs file (user://kit_test_prefs.cfg): never touches settings.cfg, the run save or ui_prefs.cfg.
## Output: one PASS / FAIL line per check, then "N passed, M failed"; exit code = failures.
## Run: godot --headless --path . res://scenes/tools/KitTest.tscn

const PREFS := "user://kit_test_prefs.cfg"
const GALLERY := "res://scenes/tools/quality/KitGallery.tscn"
## Canvas the UI really gets at 750x1334, 1290x2796 and 2048x2732 (816 wide, aspect expand).
const CANVASES := {"small": Vector2i(816, 1451), "tall": Vector2i(816, 1769), "tablet": Vector2i(1089, 1452)}
const LAYOUT_PAGES: Array[String] = ["buttons", "more", "parts", "popup", "coach"]

var passed := 0
var failed := 0
var host: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	SbPrefs.file_path = PREFS
	_wipe_prefs()
	SbPrefs.reread()
	SbKit.motion_override = 1.0
	SbKit.fake_insets = null
	host = Control.new()
	host.name = "Host"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(host)
	await _frames(2)
	for t in ["t_press_once", "t_disabled", "t_squash_and_click", "t_popup_blocks", "t_back_top_only",
			"t_counter", "t_fly", "t_reduce_motion", "t_coach", "t_prefs", "t_touch_targets", "t_no_clipping",
			"t_badge_corner", "t_badge_scroll", "t_popup_title", "t_counter_same", "t_text_field", "t_scroll_list",
			"t_coach_options", "t_popup_back_option", "t_popup_replace", "t_icons_medals_rank", "t_sounds_once",
			"t_two_fingers_once", "t_back_one_catcher", "t_coach_bubble_eats_tap", "t_veil_blocks_while_leaving",
			"t_scroll_drag_kit_button", "t_prefs_replace_never_deletes", "t_toast_before_tree", "t_wiggle_twice",
			"t_ceremony", "t_hold_lost"]:
		_clear_host()
		SbKit.motion_override = 1.0
		if SbPrefs.current_file() != PREFS:
			_check(false, "%s: kit static state lost (prefs file is %s)" % [t, SbPrefs.current_file()])
		var ok: Variant = await call(t)
		if ok != true:
			_check(false, "%s finished (runtime error?)" % t)
	get_tree().paused = false
	SbKit.motion_override = -1.0
	SbKit.fake_insets = null
	var lang := get_node_or_null("/root/Lang")
	if lang != null:
		lang.call("apply", "en")
	_wipe_prefs()
	SbPrefs.file_path = SbPrefs.DEFAULT_PATH
	SbPrefs.reread()
	print("KitTest: %d passed, %d failed" % [passed, failed])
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


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = _pt(at)
	e.global_position = e.position
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	_send(e)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		_send(e)
		await _frames(1)


func _tap(c: Control) -> void:
	await _tap_at(c.get_global_rect().get_center())


func _tap_at(p: Vector2) -> void:
	_touch(0, p, true)
	await _frames(2)
	_touch(0, p, false)
	await _frames(2)


func _click(c: Control) -> void:
	var p := c.get_global_rect().get_center()
	_mouse(p, true)
	await _frames(2)
	_mouse(p, false)
	await _frames(2)


## Second finger taps `c` while the first finger rests on an empty corner.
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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _clear_host() -> void:
	for c in host.get_children():
		host.remove_child(c)
		c.queue_free()
	SbCoach.reset_session()
	while SbKit.top_popup() != null:
		SbKit.top_popup().queue_free()
		SbKit._forget_popup(SbKit.top_popup())


func _counted(b: BaseButton) -> Array:
	var n := [0]
	b.pressed.connect(func() -> void: n[0] += 1)
	return n


func _place(c: Control, at: Vector2, w: float = 360.0) -> void:
	host.add_child(c)
	c.position = at
	c.size = Vector2(w, 104)


# ---------------------------------------------------------------- checks

func t_press_once() -> bool:
	var b := SbKit.button("PLAY", "primary")
	_place(b, Vector2(200, 300))
	var n := _counted(b)
	await _frames(2)
	await _tap(b)
	_check(n[0] == 1, "touch tap fires exactly once (touch + emulated mouse)", "fired %d" % n[0])
	await _secs(0.1)
	await _click(b)
	_check(n[0] == 2, "mouse click fires exactly once", "total %d" % n[0])
	await _secs(0.1)
	await _tap2(b)
	_check(n[0] == 3, "second-finger tap fires exactly once", "total %d" % n[0])
	var from := b.get_global_rect().get_center()
	var to := Vector2(4, 4)
	_touch(0, from, true)
	await _frames(2)
	for i in 6:		# the finger slides off (the engine turns the drag into mouse motion, as on a phone)
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = _pt(from.lerp(to, float(i + 1) / 6.0))
		e.relative = _pt(to - from) / 6.0
		_send(e)
		await _frames(1)
	_touch(0, to, false)
	await _frames(2)
	_check(n[0] == 3, "press, slide off and lift does not fire", "total %d" % n[0])
	return true


func t_disabled() -> bool:
	var b := SbKit.button("BUY", "secondary")
	_place(b, Vector2(200, 300))
	b.disabled = true
	var n := _counted(b)
	await _frames(2)
	await _tap(b)
	await _click(b)
	await _tap2(b)
	_check(n[0] == 0, "disabled button never fires (touch, mouse, second finger)", "fired %d" % n[0])
	return true


func t_squash_and_click() -> bool:
	var b := SbKit.button("GO", "danger")
	_place(b, Vector2(200, 300))
	await _frames(2)
	SbKit.click_stream = null
	SbKit._click_checked = true
	var before := SbKit.click_count
	_touch(0, b.get_global_rect().get_center(), true)
	await _secs(0.12)
	var squashed := b.scale.x
	_touch(0, b.get_global_rect().get_center(), false)
	await _secs(0.45)
	_check(squashed < 0.95, "press squashes the button", "scale %.3f" % squashed)
	_check(is_equal_approx(b.scale.x, 1.0), "button springs back to exactly 1.0", "scale %.4f" % b.scale.x)
	_check(SbKit.click_count == before, "no click sound while no UI click stream is set")
	SbKit.click_stream = AudioStreamWAV.new()
	await _tap(b)
	_check(SbKit.click_count == before + 1, "one click through AudioManager per press once a stream is set", "clicks %d" % (SbKit.click_count - before))
	SbKit.click_stream = null
	return true


func t_popup_blocks() -> bool:
	var behind := SbKit.button("BEHIND", "secondary")
	_place(behind, Vector2(30, 40), 300)		# a corner the popup panel never covers: only the veil can stop it
	var n := _counted(behind)
	await _frames(2)
	var p := SbKit.popup(host, "POPUP")
	await _secs(0.4)
	_check(not p.panel_box.get_global_rect().intersects(behind.get_global_rect()), "veil check: the button behind is outside the popup panel")
	await _tap(behind)
	await _click(behind)
	await _tap2(behind)
	_check(n[0] == 0, "popup veil blocks taps on what is behind it", "behind fired %d" % n[0])
	_check(p.color.a >= 1.0 - SbTheme.VEIL_SEE_THROUGH - 0.001, "popup veil hides what is behind", "alpha %.3f" % p.color.a)
	var how := [""]
	p.closed.connect(func(h: String) -> void: how[0] = h)
	await _tap(p.close_button)
	await _secs(0.3)
	_check(how[0] == "button" and SbKit.popup_count() == 0 and not is_instance_valid(p), "close button closes the popup and frees it", "how=%s open=%d" % [how[0], SbKit.popup_count()])
	await _tap(behind)
	_check(n[0] == 1, "after closing, the screen behind takes taps again", "fired %d" % n[0])
	return true


func t_back_top_only() -> bool:
	var a := SbKit.popup(host, "A")
	await _secs(0.3)
	var b := SbKit.popup(host, "B")
	await _secs(0.3)
	await _key(KEY_ESCAPE)
	await _frames(2)
	var b_gone := not is_instance_valid(b) or b.closing
	var a_open := is_instance_valid(a) and not a.closing
	_check(b_gone and a_open, "back (Escape) closes the top popup only", "b_gone=%s a_open=%s" % [b_gone, a_open])
	var catcher := SbKit.back_catcher()
	host.add_child(catcher)
	var unhandled := [0]
	catcher.back_unhandled.connect(func() -> void: unhandled[0] += 1)
	await _frames(2)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	var a_gone := not is_instance_valid(a) or a.closing
	_check(a_gone and unhandled[0] == 0, "Android back closes the next popup, once, and is used up", "a_gone=%s unhandled=%d" % [a_gone, unhandled[0]])
	await _secs(0.3)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(unhandled[0] == 1, "back with no popup open goes to the screen (back_unhandled once)", "unhandled=%d" % unhandled[0])
	return true


func t_counter() -> bool:
	var c := SbKit.counter(0, "money")
	host.add_child(c)
	c.position = Vector2(100, 200)
	await _frames(2)
	c.set_value(12345)
	await _secs(0.12)
	var mid := c.shown_value()
	await _secs(SbTheme.COUNT_MAX_SEC + 0.2)
	_check(mid > 0 and mid < 12345, "counter counts (in between after 0.12 s)", "shown %d" % mid)
	_check(c.shown_value() == 12345 and c.value_label.text == "12,345", "counter lands on the exact value counting up", c.value_label.text)
	c.set_value(7)
	await _secs(SbTheme.COUNT_MAX_SEC + 0.2)
	_check(c.value_label.text == "7", "counter lands on the exact value counting down", c.value_label.text)
	c.set_value(-1234567)
	await _secs(SbTheme.COUNT_MAX_SEC + 0.2)
	_check(c.value_label.text == "-1,234,567", "counter formats big negative numbers exactly", c.value_label.text)
	return true


func t_fly() -> bool:
	var c := SbKit.counter(100, "money")
	host.add_child(c)
	c.position = Vector2(500, 120)
	await _frames(2)
	var landed := [0]
	var secs := SbKit.fly_to(Vector2(300, 900), c, "coin", 5, func() -> void:
		landed[0] += 1
		c.set_value(150))
	_check(secs > 0.2 and landed[0] == 0, "fly: icons in the air, nothing landed yet", "secs %.2f landed %d" % [secs, landed[0]])
	await _secs(1.2)
	_check(landed[0] == 1, "fly: on_land runs exactly once", "ran %d" % landed[0])
	await _secs(0.6)
	_check(c.value_label.text == "150" and is_equal_approx(c.scale.x, 1.0), "fly: counter shows the new value and is back at rest", "%s scale %.3f" % [c.value_label.text, c.scale.x])
	return true


func t_reduce_motion() -> bool:
	SbKit.motion_override = -1.0
	SbPrefs.set_reduce_motion(true)
	_check(SbKit.motion_scale() == 0.0, "reduce-motion pref makes motion_scale() 0")
	var p := SbKit.popup(host, "RM")
	_check(p.color.a >= 1.0 - SbTheme.VEIL_SEE_THROUGH - 0.001 and p.panel_box.scale == Vector2.ONE, "reduce-motion: popup is there at once (no fade, no pop)", "alpha %.2f" % p.color.a)
	p.close("code")
	await _frames(2)
	_check(not is_instance_valid(p), "reduce-motion: popup leaves at once")
	var b := SbKit.button("X", "primary")
	_place(b, Vector2(200, 300))
	await _frames(2)
	_touch(0, b.get_global_rect().get_center(), true)
	await _secs(0.1)
	var s := b.scale.x
	_touch(0, b.get_global_rect().get_center(), false)
	await _frames(2)
	_check(s == 1.0, "reduce-motion: no press squash", "scale %.3f" % s)
	var c := SbKit.counter(0, "plain")
	host.add_child(c)
	c.set_value(999)
	_check(c.value_label.text == "999", "reduce-motion: counter jumps to the value at once", c.value_label.text)
	var landed := [0]
	var secs := SbKit.fly_to(Vector2(10, 10), c, "coin", 5, func() -> void: landed[0] += 1)
	_check(secs == 0.0 and landed[0] == 1, "reduce-motion: nothing flies, on_land runs at once")
	var lab := SbKit.label("HELLO")
	host.add_child(lab)
	SbKit.pop_in(lab)
	SbKit.wiggle(lab)
	var x0 := lab.position.x
	await _frames(3)
	_check(lab.modulate.a == 1.0 and lab.scale == Vector2.ONE and lab.position.x == x0, "reduce-motion: pop-in and wiggle are instant / none")
	var t := SbKit.toast(host, "TOAST")
	_check(t.modulate.a == 1.0, "reduce-motion: toast appears at once")
	SbPrefs.set_reduce_motion(false)
	_check(SbKit.motion_scale() == 1.0, "motion back on when the pref is off")
	return true


func t_coach() -> bool:
	SbPrefs.set_tips_on(true)
	SbPrefs.reset_seen()
	SbCoach.reset_session()
	var b1 := SbKit.button("ONE", "primary")
	_place(b1, Vector2(200, 600))
	var b2 := SbKit.button("TWO", "secondary")
	_place(b2, Vector2(200, 900))
	var b3 := SbKit.button("THREE", "quiet")
	_place(b3, Vector2(200, 1150))
	await _frames(2)
	_check(SbCoach.try_offer(host, "g1", "First guide", b1) == "shown", "coach: first guide shows")
	_check(SbCoach.try_offer(host, "g2", "Second guide", b2) == "busy", "coach: only one guide on screen at a time")
	await _secs(SbCoach.HOLD_SEC + 0.1)
	await _tap_at(Vector2(40, 60))		# empty spot: a tap anywhere dismisses
	await _frames(2)
	_check(not SbCoach.is_up() and SbPrefs.is_seen("g1"), "coach: a tap dismisses it and it is remembered")
	_check(SbCoach.try_offer(host, "g1", "First guide", b1) == "seen", "coach: a seen guide never comes back")
	var n2 := _counted(b2)
	_check(SbCoach.try_offer(host, "g2", "Second guide", b2, {"action": b2.pressed}) == "shown", "coach: second new guide shows")
	await _tap(b2)		# doing the thing (inside the hold time: the tap closes it as the action, not as a tap)
	await _frames(2)
	_check(not SbCoach.is_up() and SbPrefs.is_seen("g2") and n2[0] == 1, "coach: doing the thing dismisses it, the tap still reaches the button", "pressed %d" % n2[0])
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "budget", "coach: at most two new guides per session")
	SbCoach.reset_session()
	SbPrefs.reread()
	_check(SbPrefs.is_seen("g1") and SbPrefs.is_seen("g2"), "coach: seen guides survive a reload of ui_prefs.cfg")
	SbPrefs.set_tips_on(false)
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "off", "coach: Tips off turns every guide off")
	SbPrefs.set_tips_on(true)
	get_tree().paused = true
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "paused", "coach: never while paused")
	get_tree().paused = false
	var cut := Node.new()
	cut.add_to_group(SbCoach.CUTSCENE_GROUP)
	add_child(cut)
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "cutscene", "coach: never during a cutscene")
	cut.free()
	var p := SbKit.popup(host, "P")
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "modal", "coach: never over a popup")
	p.close("code")
	await _secs(0.3)
	_check(SbCoach.try_offer(host, "g3", "Third guide", b3) == "shown", "coach: shows once nothing is in the way")
	get_tree().paused = true
	await _frames(3)
	_check(not SbCoach.is_up() and not SbPrefs.is_seen("g3"), "coach: steps aside when a pause starts, not marked seen")
	get_tree().paused = false
	SbPrefs.reset_seen()
	_check(not SbPrefs.is_seen("g1"), "coach: reset_seen forgets every guide (tests, show tips again)")
	return true


func t_prefs() -> bool:
	var abs_path := ProjectSettings.globalize_path(PREFS)
	_wipe_prefs()
	SbPrefs.reread()
	_check(not SbPrefs.reduce_motion() and SbPrefs.tips_on() and SbPrefs.seen().is_empty(), "prefs: missing file reads as defaults")
	var f := FileAccess.open(PREFS, FileAccess.WRITE)
	f.store_string("[ui\nreduce_motion = tru§§ {{{\ngarbage")
	f.close()
	SbPrefs.reread()
	_check(not SbPrefs.reduce_motion() and SbPrefs.tips_on() and SbPrefs.was_corrupt(), "prefs: corrupt file reads as defaults")
	SbPrefs.set_tips_on(false)
	var cfg := ConfigFile.new()
	_check(cfg.load(PREFS) == OK and cfg.get_value("ui", "tips_on", true) == false, "prefs: a write after a corrupt file gives a good file")
	_check(FileAccess.file_exists(PREFS + ".corrupt"), "prefs: the corrupt file is kept aside as .corrupt")
	_check(not FileAccess.file_exists(PREFS + ".tmp"), "prefs: no temp file left behind (atomic write)")
	var keep := ConfigFile.new()
	keep.set_value("ui", "future_text_size", 3)
	keep.set_value("other", "note", "hello")
	keep.save(PREFS)
	SbPrefs.reread()
	SbPrefs.set_reduce_motion(true)
	SbPrefs.mark_seen("x")
	var back := ConfigFile.new()
	back.load(PREFS)
	_check(back.get_value("ui", "future_text_size", 0) == 3 and back.get_value("other", "note", "") == "hello", "prefs: unknown keys survive a write")
	_check(back.get_value("ui", "reduce_motion", false) == true and (back.get_value("ui", "seen_guides", PackedStringArray()) as PackedStringArray).has("x"), "prefs: values are on disk after a write")
	SbPrefs.set_reduce_motion(false)
	_check(abs_path.ends_with("kit_test_prefs.cfg") and SbPrefs.DEFAULT_PATH == "user://ui_prefs.cfg", "prefs: own file ui_prefs.cfg (test uses kit_test_prefs.cfg), never settings.cfg")
	return true


func t_touch_targets() -> bool:
	var g: Control = load(GALLERY).instantiate()
	host.add_child(g)
	var small := []
	var total := 0
	for pg in LAYOUT_PAGES:
		g.call("build", pg)
		await _frames(4)
		for b in g.find_children("*", "BaseButton", true, false):
			var c := b as Control
			if not c.is_visible_in_tree():
				continue
			total += 1
			if c.size.x < SbTheme.MIN_TOUCH.x or c.size.y < SbTheme.MIN_TOUCH.y:
				small.append("%s %s %s" % [pg, c.name, c.size])
	_check(total > 40 and small.is_empty(), "every kit button is at least %dx%d (%d buttons)" % [int(SbTheme.MIN_TOUCH.x), int(SbTheme.MIN_TOUCH.y), total], ", ".join(PackedStringArray(small.slice(0, 4))))
	g.queue_free()
	return true


func t_no_clipping() -> bool:
	SbKit.motion_override = 0.0
	var lang := get_node_or_null("/root/Lang")
	var langs := ["en", "de", "he", "ja"]
	for size_name in CANVASES.keys():
		var vp := SubViewport.new()
		vp.size = CANVASES[size_name]
		vp.gui_disable_input = true
		add_child(vp)
		var ins: Dictionary = {"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
			"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
			"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0}}[size_name]
		SbKit.fake_insets = ins
		var g: Control = load(GALLERY).instantiate()
		vp.add_child(g)
		for code in langs:
			if lang != null:
				lang.call("apply", code)
			var bad: Array[String] = []
			var seen := 0
			for pg in LAYOUT_PAGES:
				g.call("build", pg)
				await _frames(5)
				var nodes := g.find_children("*", "Label", true, false)
				nodes.append_array(g.find_children("*", "Button", true, false))
				for n in nodes:
					var c := n as Control
					if not c.is_visible_in_tree():
						continue
					seen += 1
					var why := SbKit.overflow_reason(c)
					if why != "":
						bad.append("%s/%s '%s': %s" % [pg, c.name, (c.get("text") as String).left(24), why])
			_check(bad.is_empty() and seen > 60, "no text clipped or off screen: %s %s (%d texts)" % [size_name, code, seen], "; ".join(PackedStringArray(bad.slice(0, 3))))
		vp.queue_free()
		await _frames(1)
	SbKit.fake_insets = null
	return true


# ---------------------------------------------------------------- integration pass (27/11): kit requests

func _drag_path(from: Vector2, to: Vector2, steps: int = 8, idx: int = 0) -> void:
	for i in steps:
		var e := InputEventScreenDrag.new()
		e.index = idx
		e.position = _pt(from.lerp(to, float(i + 1) / float(steps)))
		e.relative = _pt(to - from) / float(steps)
		_send(e)
		await _frames(1)


## Where a button draws its text (centred in the content box), in global coordinates.
func _text_rect(b: Button) -> Rect2:
	var f := b.get_theme_font(&"font")
	var px := b.get_theme_font_size(&"font_size")
	var sz := f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var sb := b.get_theme_stylebox(&"normal")
	var top := sb.get_content_margin(SIDE_TOP)
	var bottom := sb.get_content_margin(SIDE_BOTTOM)
	var r := b.get_global_rect()
	var cy := r.position.y + top + (r.size.y - top - bottom) * 0.5
	var h := f.get_ascent(px) + f.get_descent(px)
	return Rect2(Vector2(r.get_center().x - sz.x * 0.5, cy - h * 0.5), Vector2(sz.x, h))


func t_badge_corner() -> bool:
	var b := SbKit.button("LEADERBOARD", "secondary")
	_place(b, Vector2(230, 400), 340)
	var n := _counted(b)
	var bd := SbKit.badge(b, "NEW!", SbTheme.GOOD)
	var card := SbKit.card("A CARD WITH A LONG TITLE")
	host.add_child(card)
	card.position = Vector2(60, 700)
	card.size = Vector2(600, 160)
	var bc := SbKit.badge(card, "3", SbTheme.SECONDARY)
	await _frames(3)
	var br := bd.get_global_rect()
	var tr_ := _text_rect(b)
	_check(not br.intersects(tr_), "badge: NEW! does not cover the button text", "badge %s text %s" % [br, tr_])
	_check(br.end.y <= b.get_global_rect().position.y + SbKit.SbBadge.OVERLAP + 1.0 and br.end.x <= b.get_global_rect().end.x + 1.0, "badge: sits on the top corner, mostly above the button", "badge %s button %s" % [br, b.get_global_rect()])
	var heading := SbKit.card_body(card).get_node("Heading") as Control
	var cr := Rect2(bc.global_position, bc.size)
	_check(not cr.intersects(heading.get_global_rect()) and bc.visible, "badge on a card (container host): above the corner, not over the heading", "badge %s heading %s" % [cr, heading.get_global_rect()])
	await _tap(b)
	_check(n[0] == 1, "badge: a tap on the button under it still fires once", "fired %d" % n[0])
	return true


func t_badge_scroll() -> bool:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var rows: Array = []
	for i in 10:
		var b := SbKit.button("ROW %d" % i, "quiet")
		b.name = "Row%d" % i
		col.add_child(b)
		rows.append(b)
	var card := SbKit.card("CARD")
	col.add_child(card)
	col.move_child(card, 2)
	var sc := SbKit.scroll_list(col, 420.0)
	host.add_child(sc)
	sc.position = Vector2(100, 400)
	sc.size = Vector2(520, 420)
	var b1 := SbKit.badge(rows[1] as Control, "NEW!", SbTheme.GOOD)
	var b2 := SbKit.badge(card, "!", SbTheme.DANGER)
	await _frames(3)
	_check(not b1.top_level and sc.is_ancestor_of(b1) and sc.clip_contents, "badge in a scroll list: a plain child of its row, so the list clips it")
	_check(b2.top_level and b2.visible, "badge on a card in the list: shown while the card is in view")
	var from := sc.get_global_rect().get_center() + Vector2(0, 150)
	_touch(0, from, true)
	await _frames(1)
	await _drag_path(from, from + Vector2(0, -330))
	_touch(0, from + Vector2(0, -330), false)
	await _frames(3)
	var vis_rect := sc.get_global_rect()
	_check(sc.scroll_vertical > 200, "badge test: the finger scrolled the list", "scroll %d" % sc.scroll_vertical)
	_check(not b2.visible, "badge on a card scrolled out of the list is hidden, never drawn outside it", "badge %s list %s" % [Rect2(b2.global_position, b2.size), vis_rect])
	return true


func t_popup_title() -> bool:
	var p := SbKit.popup(host, "SETTINGS")
	var q := SbKit.popup(host, "NO X HERE", false)
	await _secs(0.4)
	for pp in [p, q]:
		var hl: Label = (pp as SbKit.SbPopup).heading_label
		var panel: Control = (pp as SbKit.SbPopup).panel_box
		var dx := absf(hl.get_global_rect().get_center().x - panel.get_global_rect().get_center().x)
		_check(dx <= 2.0, "popup title is centred on the panel (%s)" % hl.text, "off by %.1f px" % dx)
		_check(hl.get_theme_font(&"font") == SbTheme.strong_font(), "popup title uses the heavy rounded face, not the thin square one (%s)" % hl.text)
	var t := SbKit.title("GAME OVER")
	host.add_child(t)
	var fonts := get_node_or_null("/root/Fonts")
	var thin: Variant = fonts.get("HEADLINE") if fonts != null else null
	_check(t.get_theme_font(&"font") == SbTheme.strong_font() and t.get_theme_font(&"font") != thin, "SbKit.title uses the title token = heavy rounded face")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	return true


func t_counter_same() -> bool:
	var c := SbKit.counter(5, "plain")
	host.add_child(c)
	c.position = Vector2(100, 200)
	await _frames(2)
	var n0 := get_tree().get_processed_tweens().size()
	c.set_value(5)
	c.set_value(5, false)
	var n1 := get_tree().get_processed_tweens().size()
	_check(n1 == n0 and c.value_label.text == "5", "counter: the same value again starts no tween (no empty-tween error)", "tweens %d -> %d" % [n0, n1])
	c.set_value(5000)
	await _secs(0.1)
	var mid := c.shown_value()
	var n2 := get_tree().get_processed_tweens().size()
	c.set_value(5000)
	var n3 := get_tree().get_processed_tweens().size()
	_check(mid > 5 and mid < 5000 and c.shown_value() == mid and n3 == n2, "counter: the same value while counting carries on (no restart)", "mid %d tweens %d -> %d" % [mid, n2, n3])
	await _secs(SbTheme.COUNT_MAX_SEC + 0.2)
	_check(c.value_label.text == "5,000", "counter: still lands exactly after a repeated set_value", c.value_label.text)
	return true


func t_text_field() -> bool:
	var e := SbKit.text_field("NAME", 6)
	host.add_child(e)
	e.position = Vector2(120, 400)
	e.size = Vector2(560, 104)
	await _frames(2)
	await _tap(e)
	_check(e.has_focus(), "text field: a tap focuses it")
	for ch in "ACE_12345":
		var k := InputEventKey.new()
		k.pressed = true
		k.unicode = ch.unicode_at(0)
		k.keycode = KEY_A if ch == "A" else KEY_NONE
		_send(k)
		var up := k.duplicate() as InputEventKey
		up.pressed = false
		_send(up)
		await _frames(1)
	_check(e.text == "ACE_12", "text field: typed letters land, max length holds", "text '%s'" % e.text)
	_check(e.get_theme_font_size(&"font_size") == SbTheme.HEADING and e.size.y >= SbTheme.MIN_TOUCH.y and e.get_theme_stylebox(&"focus") is StyleBoxFlat, "text field: HEADING text, touch height, kit focus look")
	_check(e.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED and e.virtual_keyboard_enabled, "text field: player text never translated, phone keyboard on")
	return true


func t_scroll_list() -> bool:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var fired := [0]
	var sc := SbKit.scroll_list(col, 400.0)
	for i in 12:
		var b := SbKit.button("ITEM %d" % i, "quiet")
		b.name = "Item%d" % i
		b.pressed.connect(func() -> void:
			if not sc.blocked():
				fired[0] += 1)
		col.add_child(b)
	host.add_child(sc)
	sc.position = Vector2(100, 300)
	sc.size = Vector2(520, 400)
	var taps := [0]
	var longs := [0]
	sc.tapped.connect(func(_p: Vector2) -> void: taps[0] += 1)
	sc.long_pressed.connect(func(_p: Vector2) -> void: longs[0] += 1)
	await _frames(3)
	_check(is_equal_approx(sc.custom_minimum_size.y, 400.0), "scroll list: capped at max_h", "h %.0f" % sc.custom_minimum_size.y)
	var b2 := col.get_node("Item2") as Control
	var from := b2.get_global_rect().get_center()
	_touch(0, from, true)
	await _frames(1)
	await _drag_path(from, from + Vector2(0, -220))
	_touch(0, from + Vector2(0, -220), false)
	await _frames(3)
	_check(sc.scroll_vertical >= 150 and fired[0] == 0 and taps[0] == 0, "scroll list: a drag that starts on a button scrolls and presses nothing", "scroll %d fired %d taps %d" % [sc.scroll_vertical, fired[0], taps[0]])
	await _secs(0.35)
	var vis: Control = null
	for c in col.get_children():
		if sc.get_global_rect().encloses((c as Control).get_global_rect()):
			vis = c
			break
	await _tap(vis)
	_check(fired[0] == 1 and taps[0] == 1, "scroll list: a still tap presses the button once (and reports one tap)", "fired %d taps %d" % [fired[0], taps[0]])
	sc.long_press_ms = 500
	var at := Vector2(sc.get_global_rect().end.x - 4, sc.get_global_rect().get_center().y)		# right edge, past the buttons' text
	_touch(0, at, true)
	await _secs(0.7)
	_touch(0, at, false)
	await _frames(3)
	_check(longs[0] == 1 and taps[0] == 1, "scroll list: a still hold is one long-press, its release is not a tap", "long %d taps %d" % [longs[0], taps[0]])
	# a list under a second popup is covered: a drag there does nothing
	var p := SbKit.popup(host, "LIST")
	var col2 := VBoxContainer.new()
	for i in 12:
		col2.add_child(SbKit.label("LINE %d" % i, SbTheme.BODY))
	var sc2 := SbKit.scroll_list(col2, 300.0)
	p.body.add_child(sc2)
	await _secs(0.4)
	var top := SbKit.popup(host, "ON TOP")
	await _secs(0.4)
	var f2 := sc2.get_global_rect().get_center()
	_touch(0, f2, true)
	await _frames(1)
	await _drag_path(f2, f2 + Vector2(0, -200))
	_touch(0, f2 + Vector2(0, -200), false)
	await _frames(3)
	_check(sc2.scroll_vertical == 0, "scroll list: a list in a popup under another popup does not move", "scroll %d" % sc2.scroll_vertical)
	top.close("code")
	p.close("code")
	await _secs(0.3)
	return true


func t_coach_options() -> bool:
	SbPrefs.set_tips_on(true)
	SbPrefs.reset_seen()
	SbCoach.reset_session()
	var b := SbKit.button("BUY", "primary")
	_place(b, Vector2(200, 800))
	await _frames(2)
	get_tree().paused = true
	_check(SbCoach.try_offer(host, "gp0", "Paused guide", b) == "paused", "coach option: without while_paused a paused tree still refuses")
	_check(SbCoach.try_offer(host, "gp", "Paused guide", b, {"while_paused": true}) == "shown", "coach option while_paused: shows while the tree is paused")
	await _secs(SbCoach.HOLD_SEC + 0.2)
	_check(SbCoach.is_up(), "coach option while_paused: stays up while paused")
	await _tap_at(Vector2(40, 60))
	await _frames(2)
	_check(not SbCoach.is_up() and SbPrefs.is_seen("gp"), "coach option while_paused: a tap still closes it and it is remembered")
	get_tree().paused = false
	SbCoach.reset_session()
	SbCoach.session_new = SbCoach.MAX_NEW_PER_SESSION
	_check(SbCoach.try_offer(host, "gb0", "Counted guide", b) == "budget", "coach: budget used up refuses a normal guide")
	_check(SbCoach.try_offer(host, "gb", "Needed guide", b, {"budget": false}) == "shown" and SbCoach.session_new == SbCoach.MAX_NEW_PER_SESSION, "coach option budget false: shows past the limit and does not count", "session_new %d" % SbCoach.session_new)
	SbCoach.reset_session()
	_check(SbCoach.try_offer(host, "gb2", "Needed guide", b, {"budget": false}) == "shown" and SbCoach.session_new == 0, "coach option budget false: never uses up the session's two", "session_new %d" % SbCoach.session_new)
	SbCoach.reset_session()
	SbPrefs.reset_seen()
	return true


func t_popup_back_option() -> bool:
	var p := SbKit.popup(host, "STAYS", false, {"back": false})
	var asked := [0]
	p.back_requested.connect(func() -> void: asked[0] += 1)
	var catcher := SbKit.back_catcher()
	host.add_child(catcher)
	var unhandled := [0]
	catcher.back_unhandled.connect(func() -> void: unhandled[0] += 1)
	await _secs(0.3)
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(is_instance_valid(p) and not p.closing and asked[0] == 1, "popup back=false: Escape does not close it, asks the screen once", "asked %d" % asked[0])
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(is_instance_valid(p) and not p.closing and asked[0] == 2 and unhandled[0] == 0, "popup back=false: Android back does not close it, is used up (screen back not fired)", "asked %d unhandled %d" % [asked[0], unhandled[0]])
	p.close("code")
	await _secs(0.3)
	return true


func t_popup_replace() -> bool:
	var a := SbKit.popup(host, "ONE", false)
	await _secs(0.4)
	var how := [""]
	a.closed.connect(func(h: String) -> void: how[0] = h)
	var full := 1.0 - SbTheme.VEIL_SEE_THROUGH
	var b := SbKit.popup_replace(a, host, "TWO")
	var lowest := b.color.a
	for i in 12:
		await _frames(1)
		lowest = minf(lowest, b.color.a)
		if is_instance_valid(a) and a.visible:
			lowest = -1.0
	_check(lowest >= full - 0.001, "popup_replace: the veil stays fully opaque every frame (no flicker)", "lowest alpha %.3f" % lowest)
	_check(not is_instance_valid(a) and how[0] == "replace" and SbKit.popup_count() == 1 and SbKit.top_popup() == b, "popup_replace: the old popup is gone (closed 'replace'), one popup open")
	await _secs(0.3)
	await _tap(b.close_button)
	await _secs(0.3)
	_check(SbKit.popup_count() == 0, "popup_replace: the new popup closes by its X (real tap)")
	return true


func t_icons_medals_rank() -> bool:
	for k in ["shield", "flag", "clock", "minus"]:
		_check(SbKit.GLYPHS.has(k), "icon %s is drawn by the kit" % k)
	# art pass 27/11: painted icons for coin, heart, star, shield, torpedo, repair; drawn below PAINTED_MIN_PX
	for k in SbKit.PAINTED:
		var t := SbKit.painted_tex(k)
		_check(SbKit.GLYPHS.has(k) and t != null and t.get_width() >= 128, "painted icon %s is loaded (%s)" % [k, str(t.get_size()) if t != null else "missing"])
	_check(SbKit.painted_for("coin", SbTheme.PAINTED_MIN_PX * 0.5) != null and SbKit.painted_for("coin", SbTheme.PAINTED_MIN_PX * 0.5 - 1.0) == null,
			"a coin at least PAINTED_MIN_PX across is painted, a smaller one is drawn")
	SbKit.painted_on = false
	_check(SbKit.painted_tex("coin") == null, "painted_on = false gives the drawn shapes")
	SbKit.painted_on = true
	_check(SbKit.painted_tex("close") == null, "glyphs without a painting stay drawn (close)")
	var g := SbKit.icon("heart", 40.0)
	_check(g.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "kit icons sample painted art with mipmaps (no shimmer when small)")
	g.free()
	var kp := SbKit.portrait("happy", SbTheme.PORTRAIT_CARD)
	_check(kp != null and str(kp.get_meta(&"mood")) == "happy" and kp.custom_minimum_size.y == SbTheme.PORTRAIT_CARD, "portrait builder: Kai happy at the card size")
	var kq := SbKit.portrait("no_such_mood", 60.0)
	_check(kq != null and (kq.find_child("Picture", true, false) as TextureRect).texture.resource_path.ends_with("kai_portrait_neutral.png"), "portrait builder: an unknown mood falls back to neutral")
	kp.free()
	kq.free()
	var ib := SbKit.icon_button("shield", "ShieldButton")
	_place(ib, Vector2(300, 300), 96)
	ib.size = SbTheme.ICON_BUTTON
	var n := _counted(ib)
	await _frames(2)
	await _tap(ib)
	_check(n[0] == 1, "shield icon button: a tap fires once")
	_check(SbKit.medal_color(1) == SbTheme.MEDAL_GOLD and SbKit.medal_color(2) == SbTheme.MEDAL_SILVER and SbKit.medal_color(3) == SbTheme.MEDAL_BRONZE, "medal colours come from the tokens")
	_check(SbTheme.MEDAL_GOLD != SbTheme.MEDAL_SILVER and SbTheme.MEDAL_SILVER != SbTheme.MEDAL_BRONZE, "gold, silver and bronze differ")
	_check(SbKit.fmt_rank(7) == "#7" and SbKit.fmt_rank(999) == "#999" and SbKit.fmt_rank(1000) == "999+" and SbKit.fmt_rank(123456) == "999+", "rank rule: #1 to #999, then 999+")
	var w := SbTheme.strong_font().get_string_size("999+", HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x
	_check(w <= 84.0 - 6.0, "999+ fits the leaderboard medal at SMALL", "%.0f px" % w)
	return true


func t_sounds_once() -> bool:
	SbKit.click_stream = AudioStreamWAV.new()
	var opener := SbKit.button("OPEN", "secondary")
	_place(opener, Vector2(200, 300))
	var holder := [null]
	opener.pressed.connect(func() -> void: holder[0] = SbKit.popup(host, "SOUND"))
	var plain := SbKit.button("PLAIN", "quiet")
	_place(plain, Vector2(200, 1200))
	await _frames(2)
	SbKit.sound_log.clear()
	var c0 := SbKit.click_count
	await _tap(opener)
	_check(holder[0] != null and SbKit.click_count == c0 and SbKit.sound_log.size() == 1 and SbKit.sound_log[0][0] == &"open", "sound: a tap that opens a popup plays the open sound once and no click", "clicks %d log %s" % [SbKit.click_count - c0, SbKit.sound_log])
	await _secs(0.4)
	SbKit.sound_log.clear()
	await _tap((holder[0] as SbKit.SbPopup).close_button)
	await _secs(0.3)
	_check(SbKit.click_count == c0 and SbKit.sound_log.size() == 1 and SbKit.sound_log[0][0] == &"close", "sound: the X plays close once and no click", "clicks %d log %s" % [SbKit.click_count - c0, SbKit.sound_log])
	SbKit.sound_log.clear()
	await _tap(plain)
	_check(SbKit.click_count == c0 + 1 and SbKit.sound_log.is_empty(), "sound: a plain kit button clicks once, nothing else", "clicks %d log %s" % [SbKit.click_count - c0, SbKit.sound_log])
	var sw := SbKit.button("TIPS: ON", "quiet")
	_place(sw, Vector2(200, 600))
	sw.pressed.connect(func() -> void: SbKit.ui_sound(&"toggle_off"))
	await _frames(2)
	SbKit.sound_log.clear()
	var c1 := SbKit.click_count
	await _tap(sw)
	_check(SbKit.click_count == c1 and SbKit.sound_log.size() == 1, "sound: a switch plays its toggle sound instead of the click", "clicks %d log %s" % [SbKit.click_count - c1, SbKit.sound_log])
	var p := SbKit.popup(host, "BACK ME")
	await _secs(0.4)
	SbKit.sound_log.clear()
	await _key(KEY_ESCAPE)
	await _secs(0.3)
	_check(SbKit.sound_log.size() == 1 and SbKit.sound_log[0][0] == &"back", "sound: back closes with the back sound once", str(SbKit.sound_log))
	SbKit.sound_log.clear()
	var quiet := SbKit.popup(host, "CARD", false, {"silent": true})
	await _secs(0.3)
	quiet.close("code")
	await _secs(0.3)
	_check(SbKit.sound_log.is_empty(), "sound: a silent popup (card with its own sting) makes no open / close sound", str(SbKit.sound_log))
	var c := SbKit.counter(0, "money")
	c.tick_sound = true
	host.add_child(c)
	await _frames(2)
	SbKit.sound_log.clear()
	c.set_value(5000)
	await _secs(SbTheme.COUNT_MAX_SEC + 0.2)
	var ticks := 0
	for e in SbKit.sound_log:
		if e[0] == &"count_tick":
			ticks += 1
	var cap := int(SbTheme.COUNT_MAX_SEC * 1000.0 / float(SbKit.SbCounter.TICK_MS)) + 1
	_check(ticks >= 3 and ticks <= cap and ticks == c.ticks, "sound: a rolling counter ticks per step, at most one per %d ms (%d ticks)" % [SbKit.SbCounter.TICK_MS, ticks])
	SbPrefs.set_tips_on(true)
	SbPrefs.reset_seen()
	SbCoach.reset_session()
	SbKit.sound_log.clear()
	SbCoach.try_offer(host, "gs", "Sound guide", plain)
	await _frames(2)
	var coach := 0
	for e in SbKit.sound_log:
		if e[0] == &"coach_show":
			coach += 1
	_check(coach == 1, "sound: a guide plays coach_show once when it appears", str(SbKit.sound_log))
	SbCoach.reset_session()
	SbPrefs.reset_seen()
	SbKit.click_stream = null
	return true


func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp", PREFS + ".corrupt", PREFS + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ---------------------------------------------------------------- review fixes (27/11)

## Two fingers on one kit button: whichever finger pressed first owns it; the other is ignored, press and
## release, so one gesture fires once and a second press needs its own full press and release.
func t_two_fingers_once() -> bool:
	var b := SbKit.button("BUY", "primary")
	_place(b, Vector2(200, 300))
	var n := _counted(b)
	await _frames(2)
	var c := b.get_global_rect().get_center()
	# finger 0 (emulated mouse) holds it, finger 1 taps it, then finger 0 lifts
	_touch(0, c, true)
	await _frames(1)
	_touch(1, c + Vector2(20, 0), true)
	await _frames(1)
	_touch(1, c + Vector2(20, 0), false)
	await _frames(1)
	_check(n[0] == 0, "two fingers: the second finger's tap does not fire while the first holds the button", "fired %d" % n[0])
	_touch(0, c, false)
	await _frames(2)
	_check(n[0] == 1, "two fingers: finger 0 then finger 1 on one button fires exactly once", "fired %d" % n[0])
	await _secs(0.1)
	# finger 0 holds it, finger 1 presses it, finger 0 lifts first, finger 1 lifts after
	_touch(0, c, true)
	await _frames(1)
	_touch(1, c, true)
	await _frames(1)
	_touch(0, c, false)
	await _frames(1)
	_touch(1, c, false)
	await _frames(2)
	_check(n[0] == 2, "two fingers: the finger still down after the first lifts does not fire again", "fired %d" % n[0])
	await _secs(0.1)
	# a non-mouse finger owns it (finger 0 rests elsewhere), then the mouse finger lands on it too
	var far := Vector2(4, get_viewport().get_visible_rect().size.y - 4)
	_touch(0, far, true)
	await _frames(1)
	_touch(1, c, true)
	await _frames(1)
	_touch(0, far, false)
	await _frames(1)
	_touch(0, c, true)		# a new first finger: the engine turns it into a mouse click on the same button
	await _frames(1)
	_touch(0, c, false)
	await _frames(1)
	_check(n[0] == 2, "two fingers: a mouse-finger tap on a button another finger holds does not fire", "fired %d" % n[0])
	_touch(1, c, false)
	await _frames(2)
	_check(n[0] == 3, "two fingers: the finger that pressed first fires once on release", "fired %d" % n[0])
	return true


## One OS back with two screens open (Main and the shop): only the top catcher acts. Same for Escape.
func t_back_one_catcher() -> bool:
	var under := SbKit.back_catcher()
	host.add_child(under)
	var top := SbKit.back_catcher()
	host.add_child(top)
	var nu := [0]
	var nt := [0]
	under.back_unhandled.connect(func() -> void: nu[0] += 1)
	top.back_unhandled.connect(func() -> void: nt[0] += 1)
	await _frames(2)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(nt[0] == 1 and nu[0] == 0, "back: one OS back runs only the top screen's catcher", "top %d under %d" % [nt[0], nu[0]])
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(nt[0] == 2 and nu[0] == 0, "back: Escape runs only the top screen's catcher", "top %d under %d" % [nt[0], nu[0]])
	top.queue_free()
	await _frames(2)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(nu[0] == 1 and nt[0] == 2, "back: once the top screen is gone the one under it gets back", "top %d under %d" % [nt[0], nu[0]])
	var p := SbKit.popup(host, "P")
	await _secs(0.3)
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(nu[0] == 1 and (not is_instance_valid(p) or p.closing), "back: an open popup still takes the back first")
	await _secs(0.3)
	return true


## A guide bubble eats a tap on itself (it looks like a panel); a "do this" guide lets taps elsewhere through;
## a pure info guide eats the tap that closes it; the mouse wheel never closes a guide.
func t_coach_bubble_eats_tap() -> bool:
	SbPrefs.set_tips_on(true)
	SbPrefs.reset_seen()
	SbCoach.reset_session()
	var target := SbKit.button("TARGET", "primary")
	_place(target, Vector2(200, 900))
	await _frames(2)
	_check(SbCoach.try_offer(host, "gb1", "A guide bubble with some words", target) == "shown", "coach bubble: guide shows")
	await _frames(2)
	var bub: Control = SbCoach.current()._bubble
	var under := SbKit.button("UNDER", "secondary")
	host.add_child(under)
	under.global_position = bub.get_global_rect().position
	under.size = bub.get_global_rect().size
	var nu := _counted(under)
	await _secs(SbCoach.HOLD_SEC + 0.1)
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.position = _pt(Vector2(40, 60))
	wheel.global_position = wheel.position
	wheel.pressed = true
	_send(wheel)
	await _frames(2)
	_check(SbCoach.is_up(), "coach bubble: a mouse wheel tick does not close the guide")
	await _tap_at(bub.get_global_rect().get_center())
	await _frames(2)
	_check(not SbCoach.is_up() and nu[0] == 0, "coach bubble: a tap on the bubble closes the guide and never presses what is under it", "under fired %d" % nu[0])
	under.queue_free()
	# "do this" guide: a tap on another button closes it and still presses that button
	var other := SbKit.button("OTHER", "quiet")
	_place(other, Vector2(200, 300))
	var no := _counted(other)
	await _frames(2)
	_check(SbCoach.try_offer(host, "gb2", "Do this", target, {"budget": false}) == "shown", "coach bubble: a do-this guide shows")
	await _secs(SbCoach.HOLD_SEC + 0.1)
	await _tap(other)
	await _frames(2)
	_check(not SbCoach.is_up() and no[0] == 1, "coach bubble: a do-this guide lets a tap elsewhere through (and closes)", "other fired %d" % no[0])
	# pure info guide: the closing tap is eaten
	_check(SbCoach.try_offer(host, "gb3", "Just so you know", target, {"budget": false, "info": true}) == "shown", "coach bubble: an info guide shows")
	await _secs(SbCoach.HOLD_SEC + 0.1)
	await _tap(other)
	await _frames(2)
	_check(not SbCoach.is_up() and no[0] == 1, "coach bubble: an info guide eats the tap that closes it", "other fired %d" % no[0])
	await _tap(other)
	_check(no[0] == 2, "coach bubble: after the info guide is gone taps work again", "other fired %d" % no[0])
	SbPrefs.reset_seen()
	return true


## A closing popup keeps its veil (and keeps guides away) until it is gone.
func t_veil_blocks_while_leaving() -> bool:
	var behind := SbKit.button("BEHIND", "secondary")
	_place(behind, Vector2(30, 40), 300)
	var n := _counted(behind)
	await _frames(2)
	var p := SbKit.popup(host, "LEAVING")
	await _secs(0.4)
	p.close("button")
	_touch(0, behind.get_global_rect().get_center(), true)
	await _frames(1)
	_touch(0, behind.get_global_rect().get_center(), false)
	await _frames(1)
	_check(is_instance_valid(p) and n[0] == 0, "veil: a tap during the leave fade does not reach the screen behind", "fired %d alive %s" % [n[0], is_instance_valid(p)])
	_check(is_instance_valid(p) and SbCoach.modal_up(get_tree()), "veil: a guide cannot show over a popup that is still fading out")
	await _secs(SbTheme.LEAVE_SEC + 0.2)
	_check(not is_instance_valid(p), "veil: the popup is gone after the leave")
	await _tap(behind)
	_check(n[0] == 1, "veil: once it is gone the screen behind takes taps", "fired %d" % n[0])
	SbKit.motion_override = 0.0
	var q := SbKit.popup(host, "INSTANT")
	await _frames(2)
	q.close("button")
	await _frames(2)
	await _tap(behind)
	_check(n[0] == 2, "veil: with reduce motion the popup goes at once and taps work right away", "fired %d" % n[0])
	SbKit.motion_override = 1.0
	return true


## A drag in an SbScroll that ends back inside a kit button never presses it, even when its handler does not
## check blocked().
func t_scroll_drag_kit_button() -> bool:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	var sc := SbKit.scroll_list(col, 400.0)
	var fired := [0]
	for i in 12:
		var b := SbKit.button("ROW %d" % i, "quiet")
		b.name = "Row%d" % i
		b.custom_minimum_size.y = 200
		b.pressed.connect(func() -> void: fired[0] += 1)		# no blocked() check here on purpose
		col.add_child(b)
	host.add_child(sc)
	sc.position = Vector2(100, 300)
	sc.size = Vector2(520, 400)
	await _frames(3)
	var b0 := col.get_node("Row0") as Control
	var from := b0.get_global_rect().get_center()
	_touch(0, from, true)
	await _frames(1)
	await _drag_path(from, from + Vector2(0, 40), 4)
	await _drag_path(from + Vector2(0, 40), from + Vector2(0, 2), 4)
	_touch(0, from + Vector2(0, 2), false)
	await _frames(3)
	_check(fired[0] == 0, "scroll drag: finger 0 drag that ends inside the button presses nothing", "fired %d" % fired[0])
	await _secs(0.35)
	var far := Vector2(4, get_viewport().get_visible_rect().size.y - 4)
	_touch(0, far, true)
	await _frames(1)
	from = b0.get_global_rect().get_center()
	_touch(1, from, true)
	await _frames(1)
	await _drag_path(from, from + Vector2(0, 40), 4, 1)
	await _drag_path(from + Vector2(0, 40), from + Vector2(0, 2), 4, 1)
	_touch(1, from + Vector2(0, 2), false)
	await _frames(1)
	_touch(0, far, false)
	await _frames(3)
	_check(fired[0] == 0, "scroll drag: a second-finger drag that ends inside the button presses nothing", "fired %d" % fired[0])
	await _secs(0.35)
	await _tap(b0)
	_check(fired[0] == 1, "scroll drag: a still tap still presses it once", "fired %d" % fired[0])
	await _frames(2)
	_check(not (b0 as BaseButton).is_pressed(), "scroll drag: a cancelled press does not leave the button looking held")
	return true


## Prefs replace: the live file is never deleted before the new one is in place.
func t_prefs_replace_never_deletes() -> bool:
	_wipe_prefs()
	SbPrefs.reread()
	SbPrefs.set_tips_on(false)		# a live file with tips_on = false
	var cfg := ConfigFile.new()
	_check(cfg.load(PREFS) == OK and cfg.get_value("ui", "tips_on", true) == false, "prefs replace: live file written")
	# the rename over the live file fails once: the fallback moves the live file aside, then the new one in
	SbPrefs.test_fail_moves = [true]
	SbPrefs.set_reduce_motion(true)
	cfg = ConfigFile.new()
	_check(cfg.load(PREFS) == OK and cfg.get_value("ui", "reduce_motion", false) == true and cfg.get_value("ui", "tips_on", true) == false, "prefs replace: rename over fails once, the fallback puts the new file in place")
	_check(not FileAccess.file_exists(PREFS + ".bak") and not FileAccess.file_exists(PREFS + ".tmp"), "prefs replace: no .bak or .tmp left after a good fallback")
	# both moves of the new file fail: the old file must still be there, unchanged
	SbPrefs.test_fail_moves = [true, false, true]
	SbPrefs.set_value("probe", 7)
	cfg = ConfigFile.new()
	_check(FileAccess.file_exists(PREFS) and cfg.load(PREFS) == OK and cfg.get_value("ui", "reduce_motion", false) == true and not cfg.has_section_key("ui", "probe"), "prefs replace: when the new file cannot move in, the last good file is still the live file")
	# a stop half way (live moved aside, nothing moved in) still reads the last good values
	SbPrefs.test_fail_moves = []
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PREFS), ProjectSettings.globalize_path(PREFS + ".bak"))
	SbPrefs.reread()
	_check(SbPrefs.reduce_motion() and not SbPrefs.tips_on(), "prefs replace: with only the .bak on disk the last good values are read")
	SbPrefs.test_fail_moves = []
	_wipe_prefs()
	SbPrefs.reread()
	return true


## A toast asked for before its host is on screen: no error, placed and timed once the host arrives.
func t_toast_before_tree() -> bool:
	var off := Control.new()
	off.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	off.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := SbKit.toast(off, "HELLO", "good")
	_check(t != null and not t.is_inside_tree(), "toast: made for a host not in the tree, no error")
	host.add_child(off)
	await _frames(3)
	_check(is_instance_valid(t) and t.is_inside_tree() and t.custom_minimum_size.x > 100.0, "toast: placed once the host is on screen", "w %.0f" % t.custom_minimum_size.x)
	await _secs(SbTheme.TOAST_SEC + 0.8)
	_check(not is_instance_valid(t), "toast: still goes away on its own")
	SbKit.motion_override = 0.0
	var off2 := Control.new()
	var t2 := SbKit.toast(off2, "HI")
	host.add_child(off2)
	await _frames(3)
	_check(is_instance_valid(t2) and t2.is_inside_tree(), "toast: reduce motion, made before the tree, shows")
	await _secs(SbTheme.TOAST_SEC + 0.3)
	_check(not is_instance_valid(t2), "toast: reduce motion, still goes away on its own")
	SbKit.motion_override = 1.0
	return true


## Two quick "no" wiggles: the control ends exactly where it started.
func t_wiggle_twice() -> bool:
	var b := SbKit.button("NO", "quiet")
	_place(b, Vector2(200, 300))
	await _frames(2)
	var home := b.position.x
	SbKit.wiggle(b)
	await _secs(0.06)
	SbKit.wiggle(b)
	await _secs(0.03)
	SbKit.wiggle(b)
	await _secs(0.4)
	_check(is_equal_approx(b.position.x, home), "wiggle: two quick shakes leave the control at home", "dx %.2f" % (b.position.x - home))
	return true



## SbCeremony (shop feel 27/11): charge, pop once, gain chip ends on the exact number, picture back at rest, a tap
## on a button under it still lands, cancel leaves nothing behind, reduce-motion = the end state at once.
func t_ceremony() -> bool:
	var pic := Control.new()
	_place(pic, Vector2(200, 300), 320)
	pic.size = Vector2(320, 150)
	var face := Control.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.add_child(face)
	var b := SbKit.button("UNDER", "secondary")
	_place(b, Vector2(200, 330))
	var n := _counted(b)
	await _frames(2)
	var pops := [0]
	var c := SbCeremony.start(pic, face, {"big": true, "spot": pic, "gain": {"from": 120, "to": 170, "icon": "torpedo"},
		"on_pop": func() -> void: pops[0] += 1})
	await _secs(SbTheme.CER_POP_BIG_SEC * 0.8)
	_check(not c.popped and c.charge() > 0.3 and face.rotation != 0.0, "ceremony: charges (glow, shake) before the pop", "charge %.2f" % c.charge())
	await _tap(b)
	_check(n[0] == 1, "ceremony: a tap on a button under it still presses it (never takes taps)")
	await _secs(0.5)
	_check(c.popped and pops[0] == 1 and c.chip != null, "ceremony: pops once and shows the gain chip")
	await _secs(SbTheme.COUNT_MAX_SEC + 0.1)
	_check(is_instance_valid(c) and c.chip_counter != null and c.chip_counter.shown_value() == 170, "ceremony: the gain counts up to exactly 170")
	await _secs(SbTheme.CER_SETTLE_SEC + SbTheme.CER_HOLD_BIG_SEC + SbTheme.CER_FADE_SEC)
	_check(not is_instance_valid(c) and face.scale == Vector2.ONE and face.rotation == 0.0 and pops[0] == 1,
		"ceremony: tidies itself away, picture exactly at rest")
	var c2 := SbCeremony.start(pic, face, {"gain": {"from": 1, "to": 2}, "on_pop": func() -> void: pops[0] += 1})
	await _secs(0.2)
	c2.cancel()
	await _frames(2)
	_check(not is_instance_valid(c2) and pops[0] == 1 and pic.get_node_or_null("Gain") == null and face.scale == Vector2.ONE,
		"ceremony: cancel ends it at once, no pop, no chip, at rest")
	SbKit.motion_override = 0.0
	var c3 := SbCeremony.start(pic, face, {"big": true, "spot": pic, "gain": {"from": 3, "to": 4}, "on_pop": func() -> void: pops[0] += 1})
	_check(c3.popped and pops[0] == 2 and c3.chip_counter.shown_value() == 4 and face.scale == Vector2.ONE,
		"ceremony, reduce motion: the end state at once (popped, 4 shown, nothing moved)")
	SbKit.motion_override = 1.0
	return true


## Codex review 27/11: a held button must lose its press when it is disabled, when the app loses focus, and
## when the finger lifts somewhere the button never hears about.
func t_hold_lost() -> bool:
	var b := SbKit.button("BUY", "primary")
	_place(b, Vector2(200, 300))
	var n := _counted(b)
	await _frames(2)
	var c := b.get_global_rect().get_center()
	var far := Vector2(4, get_viewport().get_visible_rect().size.y - 4)
	_touch(0, far, true)		# finger 0 rests elsewhere so finger 1 is a real second finger
	await _frames(1)
	# disabled and enabled again while finger 1 holds it
	_touch(1, c, true)
	await _frames(1)
	b.disabled = true
	await _frames(2)
	b.disabled = false
	await _frames(1)
	_touch(1, c, false)
	await _frames(2)
	_check(n[0] == 0, "hold lost: disabled then enabled mid-press does not fire on release", "fired %d" % n[0])
	_touch(1, c, true)
	await _frames(1)
	_touch(1, c, false)
	await _frames(2)
	_check(n[0] == 1, "hold lost: a fresh tap after that fires once", "fired %d" % n[0])
	await _secs(0.1)
	# focus goes away while finger 1 holds it; its release never arrives; finger 2 then taps
	_touch(1, c, true)
	await _frames(1)
	b.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _frames(1)
	_touch(2, c, true)
	await _frames(1)
	_touch(2, c, false)
	await _frames(2)
	_check(n[0] == 2, "hold lost: after focus loss another finger can press the button", "fired %d" % n[0])
	_touch(1, c, false)
	await _frames(2)
	_check(n[0] == 2, "hold lost: the late release of the old finger does not fire", "fired %d" % n[0])
	await _secs(0.1)
	# finger 1 presses, slides off and lifts outside; finger 2 then taps
	_touch(1, c, true)
	await _frames(1)
	_touch(1, far + Vector2(60, -60), false)
	await _frames(2)
	_check(n[0] == 2, "hold lost: a release outside the button does not fire", "fired %d" % n[0])
	_touch(2, c, true)
	await _frames(1)
	_touch(2, c, false)
	await _frames(2)
	_check(n[0] == 3, "hold lost: after a release outside, another finger can press the button", "fired %d" % n[0])
	_touch(0, far, false)
	await _frames(2)
	return true
