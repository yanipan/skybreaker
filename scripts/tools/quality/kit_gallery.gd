extends Control
## UI kit gallery: every SbKit component in every state, page by page. Also used by KitTest (layout checks at
## three canvas sizes and four languages) and by the capture (kit_capture.sh).
## Open by hand:   godot --path . res://scenes/tools/quality/KitGallery.tscn -- [--kitpage=buttons] [--lang=de]
## Capture:        godot --path . res://scenes/tools/quality/KitGallery.tscn -- --kitcap=tall --kitcap_out=/abs/dir
## (never an arg starting with --shots=: it wakes ShotDirector). Display only: touches no game state.

const PAGES: Array[String] = ["buttons", "more", "parts", "popup", "coach"]
const LANGS: Array[String] = ["en", "de", "he", "ja"]
const SIZES := {"small": Vector2i(750, 1334), "tall": Vector2i(1290, 2796), "tablet": Vector2i(2048, 2732)}
## Device insets in canvas px for each capture size (status bar / Dynamic Island / home indicator).
const INSETS := {
	"small": {"top": 43.0, "bottom": 0.0, "left": 0.0, "right": 0.0},
	"tall": {"top": 122.0, "bottom": 70.0, "left": 0.0, "right": 0.0},
	"tablet": {"top": 25.0, "bottom": 21.0, "left": 0.0, "right": 0.0},
}

var page := "buttons"
## Nodes the KitTest wants to find again.
var found: Dictionary = {}
var _content: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cap := ""
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kitpage="):
			page = a.trim_prefix("--kitpage=")
		elif a.begins_with("--kitcap="):
			cap = a.trim_prefix("--kitcap=")
		elif a.begins_with("--kitcap_out="):
			out = a.trim_prefix("--kitcap_out=")
	if cap != "":
		_capture.call_deferred(cap, out)
	elif get_parent() == get_tree().root:
		build(page)


## Builds one page from scratch (current language, current SbKit.fake_insets).
func build(which: String) -> void:
	page = which
	found.clear()
	SbCoach.reset_session()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = SbTheme.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(_InsetBands.new())
	var frame := SbKit.safe_frame(SbTheme.SPACE_M)
	add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(col)
	_content = col
	match which:
		"buttons":
			_page_buttons(col)
		"more":
			_page_more(col)
		"parts":
			_page_parts(col)
		"popup":
			_page_buttons(col)
			var p := SbKit.popup(self, tr("PAUSED"))
			found["popup"] = p
			var resume := SbKit.button(tr("RESUME"), "primary")
			var menu := SbKit.button(tr("MAIN MENU"), "secondary")
			var quit := SbKit.button(tr("QUIT"), "danger")
			for b in [resume, menu, quit]:
				p.body.add_child(b)
			found["popup_resume"] = resume
		"coach":
			_page_coach(col)


func _dev(text: String) -> Label:
	# gallery captions (English, developer facing)
	return SbKit.label(text, SbTheme.SMALL, SbTheme.MUTED, "start", "line")


func _page_buttons(col: VBoxContainer) -> void:
	col.add_child(SbKit.title(tr("SETTINGS")))
	var rows := [["primary", "NEW GAME"], ["secondary", "CONTINUE"], ["danger", "QUIT"], ["quiet", "BACK"]]
	col.add_child(_dev("per kind: normal, pressed / disabled, focus"))
	for r in rows:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override(&"h_separation", SbTheme.SPACE_S)
		grid.add_theme_constant_override(&"v_separation", SbTheme.SPACE_S)
		col.add_child(grid)
		for state in ["normal", "pressed", "disabled", "focus"]:
			var b := SbKit.button(tr(str(r[1])), str(r[0]))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(b)
			SbKit.preview_state(b, state)
			found["%s_%s" % [r[0], state]] = b

func _page_more(col: VBoxContainer) -> void:
	col.add_child(SbKit.title(tr("BACK")))
	col.add_child(_dev("text fit: long text shrinks, then wraps"))
	var long_b := SbKit.button(tr("PARTNER LEFT THE RUN"), "secondary")
	col.add_child(long_b)
	found["long_button"] = long_b
	var long2 := SbKit.button(tr("PLAY STATS: ON"), "quiet")
	col.add_child(long2)
	col.add_child(_dev("icon: normal x7, pressed, disabled"))
	var icons := HFlowContainer.new()
	icons.add_theme_constant_override(&"h_separation", SbTheme.SPACE_S)
	icons.add_theme_constant_override(&"v_separation", SbTheme.SPACE_S)
	col.add_child(icons)
	for k in ["close", "back", "gear", "pause", "play", "check", "info"]:
		icons.add_child(SbKit.icon_button(k))
	var ip := SbKit.icon_button("plus")
	icons.add_child(ip)
	SbKit.preview_state(ip, "pressed")
	var idis := SbKit.icon_button("heart")
	icons.add_child(idis)
	SbKit.preview_state(idis, "disabled")


func _page_parts(col: VBoxContainer) -> void:
	var room := Control.new()		# the toast sits here
	room.custom_minimum_size.y = 130
	col.add_child(room)
	col.add_child(SbKit.title(tr("★ STARBASE SHOP ★"), SbTheme.TITLE))
	var counters := HBoxContainer.new()
	counters.add_theme_constant_override(&"separation", SbTheme.SPACE_L)
	counters.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(counters)
	var money := SbKit.counter(12345, "money")
	counters.add_child(money)
	found["money"] = money
	var score := SbKit.counter(98760, "score")
	counters.add_child(score)
	var card := SbKit.card(tr("STRONGER SHIELD"))
	col.add_child(card)
	var body := SbKit.card_body(card)
	body.add_child(SbKit.label(tr("We review every report. Names reported by several players are removed automatically."), SbTheme.BODY, SbTheme.TEXT, "start", "para"))
	var buy_row := HBoxContainer.new()
	buy_row.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	body.add_child(buy_row)
	var price := SbKit.counter(450, "money", SbTheme.BUTTON)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_row.add_child(price)
	var buy := SbKit.button(tr("BUY"), "primary")
	buy.custom_minimum_size.x = 240
	buy_row.add_child(buy)
	SbKit.badge(buy, "!")
	found["buy"] = buy
	col.add_child(_dev("panel kinds: panel / card / inset; badges"))
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override(&"separation", SbTheme.SPACE_S)
	col.add_child(kinds)
	for k in ["panel", "card", "inset"]:
		var p := SbKit.panel(k)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size.y = 120
		var l := SbKit.label(tr("MAXED"), SbTheme.BODY, SbTheme.TEXT, "center", "line")
		p.add_child(l)
		kinds.add_child(p)
		if k == "card":
			SbKit.badge(p, "3", SbTheme.SECONDARY)
		elif k == "inset":
			SbKit.new_dot(p)
	col.add_child(_dev("label align start (right in Hebrew / Arabic)"))
	col.add_child(SbKit.label(tr("HULL REPAIR"), SbTheme.BODY, SbTheme.GOOD, "start", "line"))
	col.add_child(SbKit.label(tr("PURCHASED!"), SbTheme.HEADING, SbTheme.MONEY, "center", "line"))
	var t := SbKit.toast(self, tr("Offline: score saved, it will be sent when you're back online."), "warning")
	found["toast"] = t


func _page_coach(col: VBoxContainer) -> void:
	col.add_child(SbKit.title(tr("GAME OVER")))
	var money := SbKit.counter(2125, "money")
	col.add_child(money)
	found["money"] = money
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 260
	col.add_child(spacer)
	var again := SbKit.button(tr("PLAY AGAIN"), "primary")
	col.add_child(again)
	found["again"] = again
	col.add_child(SbKit.button(tr("MAIN MENU"), "secondary"))
	SbKit.arrive([money, again])
	_coach_soon.call_deferred(again)


func _coach_soon(at: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(at):
		found["coach"] = SbCoach.try_offer(self, "gallery_demo_%d" % Time.get_ticks_usec(), tr("Tap a name to report it."), at, {"timeout": 999.0})


## Fly a few coins at the money counter (capture: mid-flight picture).
func fly_demo() -> void:
	var m: Control = found.get("money")
	if m != null:
		SbKit.fly_to(get_viewport_rect().size * Vector2(0.75, 0.62), m, "coin", 6, func() -> void:
			(m as SbKit.SbCounter).set_value(2125 + 300))


# ---------------------------------------------------------------- capture

func _capture(size_name: String, out: String) -> void:
	var want: Vector2i = SIZES.get(size_name, SIZES["small"])
	SbKit.motion_override = 1.0
	SbPrefs.file_path = "user://kit_gallery_prefs.cfg"
	SbPrefs.reread()
	SbPrefs.set_tips_on(true)
	SbPrefs.reset_seen()
	var win := get_window()
	win.borderless = true
	win.mode = Window.MODE_WINDOWED
	for attempt in 4:
		win.size = want
		win.position = Vector2i(0, 0)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var got := get_viewport().get_texture().get_image().get_size()
		print("KITCAP window attempt %d want %s got %s visible %s" % [attempt, want, got, get_viewport().get_visible_rect().size])
		if got == want:
			break
	SbKit.fake_insets = INSETS.get(size_name, INSETS["small"])
	DirAccess.make_dir_recursive_absolute(out)
	var lang := get_tree().root.get_node_or_null("Lang")
	for code in LANGS:
		if lang != null:
			lang.call("apply", code)
		for pg in PAGES:
			build(pg)
			await _wait(0.75)
			await _snap(out, "%s_%s_%s" % [size_name, code, pg], want)
			if pg == "coach":
				fly_demo()
				await _wait(0.22)
				await _snap(out, "%s_%s_fly" % [size_name, code], want)
				await _wait(0.8)
	if lang != null:
		lang.call("apply", "en")
	print("KITCAP DONE")
	get_tree().quit(0)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _snap(out: String, base: String, want: Vector2i) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := out.path_join(base + ".jpg")
	img.save_jpg(path, 0.86)
	print("KITCAP %s %s%s" % [path, img.get_size(), "" if img.get_size() == want else " WRONG SIZE"])


## Faint red bands over the unsafe areas (gallery only), so the safe frame can be judged in the pictures.
class _InsetBands extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var i := SbKit.safe_insets(get_viewport())
		var v := size
		var c := Color(SbTheme.DANGER, 0.22)
		draw_rect(Rect2(0, 0, v.x, float(i.top)), c)
		draw_rect(Rect2(0, v.y - float(i.bottom), v.x, float(i.bottom)), c)
