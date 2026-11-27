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
			"t_counter", "t_fly", "t_reduce_motion", "t_coach", "t_prefs", "t_touch_targets", "t_no_clipping"]:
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


func _wipe_prefs() -> void:
	for p in [PREFS, PREFS + ".tmp", PREFS + ".corrupt"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
