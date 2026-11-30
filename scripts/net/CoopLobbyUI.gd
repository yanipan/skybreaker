extends "res://scripts/OnlineUI.gd"
## CO-OP lobby screens (docs/MULTIPLAYER_PLAN.md, "Finding a partner"), opened
## from the CO-OP button on the start screen. Same kit popups and helpers as the
## leaderboard screens (this script extends OnlineUI).
##
##   PLAY NOW            -> the lobby service looks for another pilot on the
##                          same game version for about 10 s
##   PLAY WITH A FRIEND  -> a room with a 6-character code and a QR to share
##   JOIN WITH CODE      -> type the friend's code
## In a room: both names, then STARTING IN 3-2-1, then the normal game scene.
## Leaving any of these screens leaves the room and puts the solo run back.
## View rebuilt on the UI kit (27/11/2026): waits show the ship flying, dots and
## rotating tips; errors show a picture, plain words and one action. Matching,
## bot fill, partner names, every LobbyApi / Net call and the _gen guards are
## unchanged.

## The invite page (1.1.1: on the lobby host, opens the game through a universal
## / app link, else the store). The code travels as ?c=ABC123. QR codes of
## 1.1.0 and older carry https://yanipan.github.io/skybreaker/join/?c=, which
## QRScan.room_code still reads.
const INVITE_URL: String = "https://playskybreaker.shimonster.com/join/?c="
const MAIN_SCENE: String = "res://scenes/main/Main.tscn"
const CONNECT_SECS: float = 8.0
const PARTNER_WAIT_SECS: float = 15.0   ## A matched room whose partner never shows up
const START_COUNT: int = 3
const COL_VIOLET := SbTheme.SECONDARY
## Short gameplay tips shown while waiting (one at a time).
const TIPS: Array[String] = [
	"Grab coins to buy upgrades at the starbase.",
	"Save torpedoes for big waves and bosses.",
	"Coins one pilot picks up go to both of you.",
	"Is your partner down? Fly to their pod to save them.",
	"The beam melts bosses fast.",
	"Keep moving to dodge enemy shots.",
]
const TIP_SECS: float = 3.2

var api: LobbyApi
## Bumped on every screen change: an await that comes back to an older number
## belongs to a screen the player already left, and stops.
var _gen: int = 0
var _code: String = ""
var _in_room: bool = false
var _starting: bool = false
var _matched_room: bool = false
var _names: Label = null
var _tip: Label = null
var _tip_i: int = 0
## (_status, the one-line status label, is inherited from OnlineUI.)
## DEV (debug builds): "friend" / "join" / "quick" run that flow by themselves;
## "friend" writes its code to user://coop_dev_code.txt and "join" reads it.
var dev_auto_action: String = ""


func _ready() -> void:
	super._ready()
	layer = 31
	api = LobbyApi.new()
	add_child(api)
	if OS.is_debug_build():
		CamIO.dev_fake_scans.clear()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--scan_fake="):
				CamIO.dev_fake_scans.append(a.trim_prefix("--scan_fake="))


func _exit_tree() -> void:
	_stop_camera()


## `back` = what Android back does on this screen (the screen's own BACK / CANCEL).
func _screen(title: String, back: Callable = Callable()) -> VBoxContainer:
	_gen += 1
	_stop_camera()
	_names = null
	_status = null
	_tip = null
	return _open(title, back if back.is_valid() else open_menu)


func _status_label(text: String, col: Color = SbTheme.GOOD) -> Label:
	var l := SbKit.label(text, SbTheme.HEADING, col, "center", "para")
	l.name = "Status"
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	return l


## The waiting picture: the player's ship flying through stars over a radar sweep.
func _wait_art(box: VBoxContainer, mode: String) -> WaitArt:
	var art := WaitArt.new()
	art.name = "WaitArt"
	art.mode = mode
	art.custom_minimum_size = Vector2(0, 300)
	box.add_child(art)
	_set_flex(art, 260.0, 520.0)   # a tall phone gets a bigger picture
	return art


## A tip line that changes every TIP_SECS while this screen is open.
func _tips(box: VBoxContainer) -> void:
	var card := SbKit.panel("inset")
	card.name = "TipCard"
	_tip = SbKit.label("", SbTheme.SMALL, SbTheme.SECONDARY, "center", "para")
	_tip.name = "Tip"
	card.add_child(_tip)
	box.add_child(card)
	_tip_i = (_tip_i + 1) % TIPS.size()
	SbKit.set_text(_tip, tr(TIPS[_tip_i]))
	var gen: int = _gen
	var t := Timer.new()
	t.wait_time = TIP_SECS
	t.autostart = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	card.add_child(t)
	t.timeout.connect(func() -> void:
		if gen != _gen or _tip == null or not is_instance_valid(_tip):
			return
		_tip_i = (_tip_i + 1) % TIPS.size()
		SbKit.set_text(_tip, tr(TIPS[_tip_i]))
		SbKit.pop_in(_tip, 0.0, 0.94))


# --- Menu ---

func open_menu() -> void:
	_leave_room()
	var box := _screen(tr("CO-OP"), close_lobby)
	box.add_child(SbKit.label(tr("Fly the whole run with a partner.\nYour solo run is kept as it is."), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var cards: Array = []
	for item in [
		["PLAY NOW", "primary", _play_now, tr("Team up with another pilot right now.")],
		["PLAY WITH A FRIEND", "secondary", _play_friend, tr("Get a code and send it to your friend.")],
		["JOIN WITH CODE", "secondary", _join_entry, tr("Your friend has a code? Type it in here.")],
	]:
		var card := SbKit.card("", "card")
		var cb := SbKit.card_body(card)
		cb.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
		cb.add_child(_kbutton(item[0], item[1], item[2]))
		cb.add_child(SbKit.label(item[3], SbTheme.SMALL, SbTheme.MUTED, "center", "para"))
		box.add_child(card)
		cards.append(card)
	var back := _kbutton("BACK", "quiet", close_lobby)
	box.add_child(back)
	cards.append(back)
	SbKit.arrive(cards)


func close_lobby() -> void:
	_gen += 1
	_leave_room()
	close()


func _leave_room() -> void:
	_starting = false
	_matched_room = false
	_code = ""
	if _in_room or Net.is_client():
		Net.leave_coop()   # also puts the solo run, money and lives back
	_in_room = false


func _error(text: String) -> void:
	_leave_room()
	var box := _screen(tr("CO-OP"))
	var art := StateArt.new()
	art.name = "ErrorArt"
	art.kind = "offline" if (text == _api_error({}) or text == tr("Could not reach the room.") or text == tr("Lost the connection to the room.")) else "error"
	art.custom_minimum_size = Vector2(0, 220)
	box.add_child(art)
	var msg := SbKit.label(text, SbTheme.HEADING, SbTheme.WARNING, "center", "para")
	msg.name = "ErrorText"
	box.add_child(msg)
	box.add_child(_spacer(SbTheme.SPACE_S))
	var back := _kbutton("BACK", "primary", open_menu)
	box.add_child(back)
	SbKit.arrive([art, msg, back])


static func _api_error(r: Dictionary) -> String:
	if r.is_empty():
		return TranslationServer.translate("Co-op needs the internet.\nTry again when you are online.")
	match str(r.get("error", "")):
		"not_found": return TranslationServer.translate("No room with that code.")
		"started": return TranslationServer.translate("That run has already started.")
		"version": return TranslationServer.translate("Update the game to play co-op\nwith this pilot.")
		"busy": return TranslationServer.translate("The co-op servers are full right now.\nTry again in a minute.")
		"rate_limited": return TranslationServer.translate("Too many tries. Wait a minute.")
	return TranslationServer.translate("Something went wrong. Try again.")


# --- Play with a friend ---

func _play_friend() -> void:
	_leave_room()
	var box := _screen(tr("PLAY WITH A FRIEND"))
	var gen: int = _gen
	_wait_art(box, "create")
	box.add_child(_status_label(tr("CREATING YOUR ROOM..."), SbTheme.TEXT))
	box.add_child(_kbutton("CANCEL", "quiet", open_menu))
	var r: Dictionary = await api.call_api("/v1/room/create", {})
	if gen != _gen:
		return
	if not r.get("ok", false):
		_error(_api_error(r))
		return
	_code = str(r.get("code", ""))
	_friend_screen()
	_connect(str(r.get("host", "")), int(r.get("port", 0)))


func _friend_screen() -> void:
	var code: String = _code
	var box := _screen(tr("PLAY WITH A FRIEND"))
	box.add_child(SbKit.label(tr("YOUR ROOM CODE"), SbTheme.BODY, SbTheme.MUTED, "center", "line"))
	var code_row := _code_tiles(code)
	box.add_child(code_row)
	var matrix: Array = QRCode.encode(INVITE_URL + code)
	var card: Control = null
	if not matrix.is_empty():
		var tex := TextureRect.new()
		tex.name = "InviteQR"
		tex.texture = ImageTexture.create_from_image(QRCode.to_image(matrix, 6, 4))
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		# Branded: the code itself stays plain black on white (it has to scan
		# from any phone), the frame and caption carry the game's look.
		var qr_card := PanelContainer.new()
		qr_card.name = "InviteCard"
		var sb := StyleBoxFlat.new()
		sb.bg_color = SbTheme.TEXT
		sb.border_color = SbTheme.PRIMARY
		sb.set_border_width_all(SbTheme.OUTLINE_W + 2)
		sb.set_corner_radius_all(SbTheme.RADIUS)
		sb.set_content_margin_all(SbTheme.SPACE_S)
		qr_card.add_theme_stylebox_override(&"panel", sb)
		qr_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override(&"separation", 0)
		inner.add_child(tex)
		var cap := SbKit.label(tr("SKYBREAKER CO-OP"), SbTheme.SMALL, SbTheme.OUTLINE, "center", "line")
		cap.add_theme_font_override(&"font", SbTheme.strong_font())
		inner.add_child(cap)
		qr_card.add_child(inner)
		box.add_child(qr_card)
		card = qr_card
		_set_flex(tex, 280.0, 380.0, true)
	box.add_child(SbKit.label(tr("Your friend scans this with the phone camera,\nor opens CO-OP > JOIN WITH CODE and types the code.").replace("\n", " "), SbTheme.SMALL, SbTheme.MUTED, "center", "para"))
	_names = SbKit.label("", SbTheme.BODY, SbTheme.SECONDARY, "center", "para")
	_names.name = "Names"
	box.add_child(_names)
	_status = _status_label(tr("WAITING FOR YOUR FRIEND..."))
	box.add_child(_status)
	var copy := _kbutton("COPY INVITE", "primary", func() -> void:
		DisplayServer.clipboard_set(tr("Join my Skybreaker co-op run! Room code: %s  %s%s") % [code, INVITE_URL, code])
		if _status != null and is_instance_valid(_status) and not _starting:
			SbKit.set_text(_status, tr("INVITE COPIED. SEND IT TO YOUR FRIEND!"))
			SbKit.bump(_status, 0.08))
	var cancel := _kbutton("CANCEL", "quiet", open_menu)
	box.add_child(_row([copy, cancel]))
	SbKit.arrive([code_row, card, copy, cancel] if card != null else [code_row, copy, cancel])
	if dev_auto_action == "friend":
		var f := FileAccess.open("user://coop_dev_code.txt", FileAccess.WRITE)
		if f != null:
			f.store_string(code)


## The room code as two groups of three big letter tiles, in the rounded face
## (7 / T and Q / O read apart).
func _code_tiles(code: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "RoomCode"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	row.set_meta(&"code", code)
	for i in code.length():
		if i == 3:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(SbTheme.SPACE_M, 0)
			row.add_child(gap)
		var tile := SbKit.panel("card")
		var ts := SbKit.panel_style("card")
		ts.border_color = SbTheme.PRIMARY
		ts.set_content_margin_all(SbTheme.SPACE_XS)
		tile.add_theme_stylebox_override(&"panel", ts)
		tile.custom_minimum_size = Vector2(92, 112)
		var l := SbKit.label(code[i], SbTheme.TITLE, SbTheme.PRIMARY, "center", "line")
		l.add_theme_font_override(&"font", SbTheme.strong_font())
		tile.add_child(l)
		row.add_child(tile)
	return row


# --- Join with a code ---

## Menu JOIN WITH CODE (owner, 30/11): when the camera is already allowed the
## scanner opens straight away (Android: the in-game scanner; iOS: the native
## window over this screen, its TYPE THE CODE / close land on the code entry).
## Asked-for-nothing-yet and refused: the code entry with a camera button.
func _join_entry() -> void:
	_join_screen()
	if camera_available() and cam_state == "granted":
		_camera_go()


## Camera permission as the join screen last read it (CamIO.status, never prompts):
## granted, undetermined, denied, none (no camera found), unknown.
var cam_state: String = ""
## How often the join screen re-reads it (back from Settings / the prompt).
var cam_watch_secs: float = 0.5


func _join_screen(keep_text: String = "") -> void:
	_leave_room()
	var box := _screen(tr("JOIN WITH CODE"))
	var gen: int = _gen
	box.add_child(_kb_may_hide(SbKit.label(tr("Type the 6-character code\nyour friend sees on their screen.").replace("\n", " "), SbTheme.BODY, SbTheme.TEXT, "center", "para")))
	var edit := _line_edit(tr("ROOM CODE"), 7)
	edit.name = "CodeEdit"
	edit.text = keep_text
	box.add_child(edit)
	var msg := _msg_label()
	box.add_child(msg)
	var go_join := func() -> void:
		var code: String = edit.text.to_upper().replace(" ", "").replace("-", "")
		if code.length() != 6:
			_say_error(msg, tr("The code has 6 characters."))
			SbKit.wiggle(edit)
			return
		_join(code)
	edit.text_submitted.connect(func(_t: String) -> void: go_join.call())
	box.add_child(_kbutton("JOIN", "primary", go_join))
	if camera_available():
		cam_state = str(cam.call("status"))
		if cam_state == "denied":
			# Refused before (iOS denied / restricted, Android "don't ask again"):
			# the button opens this app's page in the phone's Settings.
			var off := SbKit.label(tr("The camera is off for Skybreaker. Turn it on in your phone's Settings, or type the code."), SbTheme.SMALL, SbTheme.MUTED, "center", "para")
			off.name = "CameraOffHint"
			box.add_child(_kb_may_hide(off))
			var settings_btn := _kbutton("ALLOW CAMERA IN SETTINGS", "primary", func() -> void: pass)
			settings_btn.pressed.connect(func() -> void:
				if not bool(cam.call("open_settings")):
					SbKit.wiggle(off))
			box.add_child(settings_btn)
		else:
			# Not asked yet: a clear camera button that asks, then scans.
			box.add_child(_kbutton("SCAN QR CODE", "primary" if cam_state == "undetermined" else "secondary", _camera_go))
		_watch_camera(gen, edit)
	elif OS.has_feature("mobile"):
		# No in-game camera on this phone (iOS, see CamIO.backend): the phone's
		# own Camera app reads the invite QR and the link opens the game.
		var hint := SbKit.label(tr("Or point your phone's Camera app at your friend's QR code."), SbTheme.SMALL, SbTheme.MUTED, "center", "para")
		hint.name = "CameraAppHint"
		box.add_child(_kb_may_hide(hint))
	box.add_child(_kbutton("BACK", "quiet", open_menu))
	_text_screen(edit)		# buttons stay above the on-screen keyboard (OnlineUI)
	if not camera_available():
		edit.grab_focus.call_deferred()   # on a phone the keyboard would cover SCAN


## Opens the scanner: iOS = the plugin's native window (plugins/deeplink/ios, it
## asks for the camera first when needed); elsewhere the in-game scan screen.
func _camera_go() -> void:
	if bool(cam.call("has_native")):
		scan_state = "native"
		cam.call("native_scan", TranslationServer.get_locale())
	else:
		_scan_screen()


## While the join screen is up: the native window's TYPE THE CODE focuses the code
## entry; a changed camera permission (prompt answered, back from Settings)
## rebuilds the screen with the right button, typed text kept.
func _watch_camera(gen: int, edit: LineEdit) -> void:
	while true:
		await get_tree().create_timer(cam_watch_secs).timeout
		if gen != _gen or not is_instance_valid(edit):
			return
		var ev: String = str(cam.call("take_event"))
		if ev == "type":
			edit.grab_focus()
		if ev != "" and scan_state == "native":
			scan_state = "native_" + ev
		var st: String = str(cam.call("status"))
		if st != cam_state:
			_join_screen(edit.text)
			return


# --- Scan a friend's QR with this phone's camera ---
# 1.1.1 (30/11): rebuilt after the first phone test (iPhone, build 46: "the
# camera did not start"). What Godot 4.6.3 itself does, read in its source:
#  - iOS: modules/camera builds only for macOS, Windows, Linux and Android
#    (config.py can_build). On iOS CameraServer is the empty base class: no
#    feeds ever, no permission prompt, nothing GDScript can switch on. The
#    shipped libgodot.a has no AVCapture code at all. So on iOS the join
#    screen points to the phone's Camera app (the invite link opens the game).
#  - Android: feeds are listed at once when monitoring_feeds turns on;
#    activation needs CAMERA granted (it only asks, and fails, otherwise) and
#    a format chosen first. Frames are YUV: datatype stays FEED_NOIMAGE until
#    the first frame, then FEED_YCBCR_SEP with the Y plane as an R8 texture
#    (FEED_RGBA_IMAGE stays a placeholder). CameraTexture.get_image() on the
#    Y texture works on GL compatibility (read back, converted to R8). The
#    picture is the sensor's way up: feed.get_transform() holds the rotation.
#  - macOS (desktop dev): the OS asks on first use, feeds appear after that.
# Every OS / camera call goes through `cam` (CamIO) so the steps below run
# headless against a fake (scenes/tools/CoopScanTest.tscn).

const SCAN_EVERY: float = 0.25
## DEV: --scan on the command line offers the scanner on desktop too.
static var scan_on_desktop: bool = false
## Waits (instance vars so the test can shorten them).
var scan_poll: float = 0.5           ## status re-check while waiting
var scan_perm_secs: float = 30.0     ## for the player to answer the permission prompt
var scan_wait_secs: float = 15.0     ## for a feed to appear / to start / to send a frame
var scan_tries: int = 3              ## activation attempts
## The camera seam. Tests set an object with the same methods.
var cam: Object = CamIO.new()
## Where the scan screen is (read by the test): starting, asking, denied,
## no_camera, failed, looking, found, no_backend.
var scan_state: String = ""
var _cam_feed: Object = null


static func camera_available() -> bool:
	return scan_on_desktop or (OS.has_feature("mobile") and (CamIO.backend() or CamIO.native_scanner()))


func _stop_camera() -> void:
	if _cam_feed != null and cam != null:
		cam.call("stop", _cam_feed)
	_cam_feed = null


func _scan_set(state: String, text: String, col: Color) -> void:
	scan_state = state
	_say(_status, text, col)


## Waits one poll; false when the player has left the scan screen meanwhile.
func _scan_tick(gen: int) -> bool:
	await get_tree().create_timer(scan_poll).timeout
	return gen == _gen


func _scan_screen() -> void:
	_leave_room()
	var box := _screen(tr("SCAN QR CODE"))
	var gen: int = _gen
	box.add_child(SbKit.label(tr("Point the camera at the QR code\non your friend's screen.").replace("\n", " "), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var side: float = minf(_vw * 0.78, _vh * 0.42)
	# A plain holder in the VBox (containers reset a child's rotation) with the
	# picture inside it, turned the sensor's way.
	var view := Control.new()
	view.name = "ScanView"
	view.custom_minimum_size = Vector2(side, side)
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	view.clip_contents = true
	var pic := TextureRect.new()
	pic.name = "ScanPicture"
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The viewfinder is drawn from brightness only, tinted like the HUD: it
	# works for every camera format and is all the decoder needs anyway.
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nuniform bool y_only = false;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tfloat l = y_only ? c.r : dot(c.rgb, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(l * 0.55, l * 0.95, l, 1.0);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	pic.material = mat
	view.add_child(pic)
	var frame := ScanFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.add_child(frame)
	box.add_child(view)
	_set_flex(view, 240.0, side, true)
	_status = _status_label(tr("STARTING THE CAMERA..."), SbTheme.TEXT)
	box.add_child(_status)
	var again := _kbutton("TRY AGAIN", "secondary", _scan_screen)
	again.visible = false
	box.add_child(again)
	box.add_child(_kbutton("TYPE THE CODE INSTEAD", "secondary", _join_screen))
	box.add_child(_kbutton("BACK", "quiet", open_menu))
	scan_state = "starting"
	var fail := func(state: String, text: String) -> void:
		_scan_set(state, text, SbTheme.WARNING)
		again.visible = state != "no_backend" and state != "no_camera"
		_stop_camera()
	if not bool(cam.call("has_backend")):
		if bool(cam.call("has_native")):   # iOS with the plugin: its window, over the code entry
			_join_screen()
			_camera_go()
			return
		fail.call("no_backend", tr("Or point your phone's Camera app at your friend's QR code."))
		return
	# 1. Permission (Android asks here; desktop / macOS asks when the feed opens).
	var waited: float = 0.0
	cam.call("request", get_tree())
	while true:
		var p: String = str(cam.call("permission"))
		if p == "granted":
			break
		if p == "denied" or waited >= scan_perm_secs:
			fail.call("denied", tr("The camera is off for Skybreaker. Turn it on in your phone's Settings, or type the code."))
			return
		if scan_state != "asking":
			_scan_set("asking", tr("ALLOW THE CAMERA TO SCAN THE CODE..."), SbTheme.TEXT)
		if not await _scan_tick(gen):
			return
		waited += scan_poll
	_scan_set("starting", tr("STARTING THE CAMERA..."), SbTheme.TEXT)
	# 2. A feed (the back camera when there is one).
	cam.call("start_monitoring")
	var feed: Object = cam.call("pick_feed")
	waited = 0.0
	while feed == null:
		if waited >= scan_wait_secs:
			fail.call("no_camera", tr("NO CAMERA. TYPE THE CODE INSTEAD."))
			return
		if not await _scan_tick(gen):
			return
		waited += scan_poll
		feed = cam.call("pick_feed")
	# 3. Switch it on (retried: right after the prompt the OS can still refuse).
	var on: bool = false
	for i in scan_tries:
		on = bool(cam.call("activate", feed))
		if on:
			break
		if not await _scan_tick(gen):
			return
	if not on:
		fail.call("failed", tr("THE CAMERA DID NOT START. TYPE THE CODE INSTEAD."))
		return
	_cam_feed = feed
	pic.texture = cam.call("texture", feed)
	_scan_set("looking", tr("LOOKING FOR A CODE..."), SbTheme.GOOD)
	# 4. Frames -> decoder. No frame at all for scan_wait_secs = it never started.
	var since_frame: float = 0.0
	var had_frame: bool = false
	while gen == _gen:
		await get_tree().create_timer(SCAN_EVERY).timeout
		if gen != _gen:
			return
		var img: Image = cam.call("frame", feed, pic.texture)
		if img == null or img.is_empty():
			since_frame += SCAN_EVERY
			if not had_frame and since_frame >= scan_wait_secs:
				fail.call("failed", tr("THE CAMERA DID NOT START. TYPE THE CODE INSTEAD."))
				return
			continue
		had_frame = true
		since_frame = 0.0
		mat.set_shader_parameter("y_only", bool(cam.call("y_in_red", feed)))
		pic.pivot_offset = view.size * 0.5
		pic.rotation = float(cam.call("rotation", feed))
		var code: String = QRScan.room_code(QRScan.decode_image(img))
		if code != "":
			scan_state = "found"
			AudioManager.haptic_medium()
			_join(code)   # opens a new screen, which stops the camera
			return


## The real camera: OS permission + CameraServer. A fake for tests only needs
## the same method names (duck typed).
class CamIO extends RefCounted:
	const ANDROID_CAMERA: String = "android.permission.CAMERA"
	## Android: written on the first permission request, so "never asked" and
	## "don't ask again" (both: no rationale) can be told apart without a prompt.
	const ASKED_FILE: String = "user://camera_asked.txt"
	## iOS plugin channel (plugins/deeplink/ios/DeepLink.mm, header comment).
	const IOS_SCANNER_ENV: String = "SKYBREAKER_SCANNER"
	const IOS_STATUS_ENV: String = "SKYBREAKER_CAMSTATUS"
	const IOS_EVENT_ENV: String = "SKYBREAKER_SCAN_EVENT"
	var _denied: bool = false

	## iOS: the native scanner window (DeepLink plugin) is in this build.
	static func native_scanner() -> bool:
		return OS.get_name() == "iOS" and OS.get_environment(IOS_SCANNER_ENV) == "1"

	func has_native() -> bool:
		return native_scanner()

	## The camera permission WITHOUT asking: granted, undetermined (may ask),
	## denied (only Settings can change it), none (no camera), unknown.
	func status() -> String:
		match OS.get_name():
			"iOS":
				if not native_scanner():
					return "unknown"
				OS.shell_open("skybreaker://camstatus")   # the plugin refreshes the variable at once
				var s: String = OS.get_environment(IOS_STATUS_ENV)
				if s == "restricted":
					return "denied"
				return s if s != "" else "unknown"
			"Android":
				if ANDROID_CAMERA in OS.get_granted_permissions():
					return "granted"
				if not FileAccess.file_exists(ASKED_FILE):
					return "undetermined"
				return "undetermined" if _android_can_ask() else "denied"
		return "granted"

	## Android: false after "don't ask again" (or a second refusal on Android 11+).
	static func _android_can_ask() -> bool:
		if not Engine.has_singleton("AndroidRuntime"):
			return true
		var activity = Engine.get_singleton("AndroidRuntime").getActivity()
		if activity == null:
			return true
		return bool(activity.shouldShowRequestPermissionRationale(ANDROID_CAMERA))

	## DEV (debug builds, iOS Simulator slice of the plugin only): strings the
	## native window plays as scans (`-- --scan_fake=<url>`, repeatable).
	static var dev_fake_scans: PackedStringArray = []

	## iOS: shows the native scanner (asks for the camera first if needed).
	func native_scan(locale: String) -> void:
		var url := "skybreaker://scan?lang=" + locale.uri_encode()
		if OS.is_debug_build():
			for f in dev_fake_scans:
				url += "&fake=" + f.uri_encode()
		OS.shell_open(url)

	## iOS: what the native window last did (closed, type, found, denied), once.
	func take_event() -> String:
		if OS.get_name() != "iOS":
			return ""
		var e: String = OS.get_environment(IOS_EVENT_ENV)
		if e != "":
			OS.unset_environment(IOS_EVENT_ENV)
		return e

	## Opens this app's page in the phone's Settings. False when it could not.
	func open_settings() -> bool:
		if OS.get_name() == "iOS":
			return native_scanner() and OS.shell_open("skybreaker://settings") == OK
		if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
			return false
		var activity = Engine.get_singleton("AndroidRuntime").getActivity()
		if activity == null:
			return false
		var intent_class = JavaClassWrapper.wrap("android.content.Intent")
		var uri_class = JavaClassWrapper.wrap("android.net.Uri")
		var uri = uri_class.parse("package:" + str(activity.getPackageName()))
		var intent = intent_class.Intent("android.settings.APPLICATION_DETAILS_SETTINGS", uri)
		if intent == null or JavaClassWrapper.get_exception() != null:
			return false
		activity.startActivity(intent)
		return JavaClassWrapper.get_exception() == null

	## Does this engine build have a camera backend on this OS? Godot 4.6.3:
	## modules/camera has none for iOS (see the notes above _scan_screen).
	static func backend() -> bool:
		return OS.get_name() != "iOS"

	func has_backend() -> bool:
		return backend()

	## "granted", "asking" or "denied".
	func permission() -> String:
		if OS.get_name() != "Android":
			return "granted"
		if ANDROID_CAMERA in OS.get_granted_permissions():
			return "granted"
		return "denied" if _denied else "asking"

	func request(tree: SceneTree) -> void:
		if OS.get_name() != "Android" or permission() == "granted":
			return
		_denied = false
		if not FileAccess.file_exists(ASKED_FILE):
			var f := FileAccess.open(ASKED_FILE, FileAccess.WRITE)
			if f != null:
				f.store_string("1")
		if not tree.on_request_permissions_result.is_connected(_on_result):
			tree.on_request_permissions_result.connect(_on_result)
		OS.request_permission(ANDROID_CAMERA)

	func _on_result(perm: String, granted: bool) -> void:
		if perm.ends_with("CAMERA") and not granted:
			_denied = true

	func start_monitoring() -> void:
		if not CameraServer.monitoring_feeds:
			CameraServer.monitoring_feeds = true

	func pick_feed() -> Object:
		if not CameraServer.monitoring_feeds:
			return null
		var feed: CameraFeed = null
		for f in CameraServer.feeds():
			if feed == null or (f as CameraFeed).get_position() == CameraFeed.FEED_BACK:
				feed = f
		return feed

	func activate(feed: Object) -> bool:
		var f := feed as CameraFeed
		if f.feed_is_active:
			return true
		# Android lists formats and needs one chosen; nearest 640x480, YUV first.
		var formats: Array = f.get_formats()
		var pick: int = -1
		var best: float = INF
		for i in formats.size():
			var fm: Dictionary = formats[i]
			var d: float = absf(float(fm.get("width", 0)) - 640.0) + absf(float(fm.get("height", 0)) - 480.0)
			if not str(fm.get("format", "")).begins_with("YUV"):
				d += 1.0   # tie-break only
			if d < best:
				best = d
				pick = i
		if pick >= 0:
			f.set_format(pick, {})
		f.feed_is_active = true
		return f.feed_is_active

	func stop(feed: Object) -> void:
		var f := feed as CameraFeed
		if f != null and f.feed_is_active:
			f.feed_is_active = false

	func texture(feed: Object) -> Texture2D:
		var tex := CameraTexture.new()
		tex.camera_feed_id = (feed as CameraFeed).get_id()
		return tex

	## Brightness sits in the red channel (Y plane, or interleaved YCbCr).
	func y_in_red(feed: Object) -> bool:
		var dt: int = (feed as CameraFeed).get_datatype()
		return dt == CameraFeed.FEED_YCBCR_SEP or dt == CameraFeed.FEED_YCBCR

	## The newest frame, or null before the first one. The datatype is only
	## known once a frame has arrived, so the texture is pointed at the right
	## plane here, every time.
	func frame(feed: Object, tex: Texture2D) -> Image:
		var ct := tex as CameraTexture
		var dt: int = (feed as CameraFeed).get_datatype()
		if dt == CameraFeed.FEED_YCBCR_SEP:
			ct.which_feed = CameraServer.FEED_Y_IMAGE
		elif dt == CameraFeed.FEED_RGB or dt == CameraFeed.FEED_YCBCR:
			ct.which_feed = CameraServer.FEED_RGBA_IMAGE
		else:
			return null   # FEED_NOIMAGE (no frame yet) or FEED_EXTERNAL
		var img: Image = ct.get_image()
		if img == null or img.is_empty() or img.get_width() < 64:
			return null   # still the 4x4 placeholder
		if dt == CameraFeed.FEED_YCBCR and img.get_format() != Image.FORMAT_R8:
			img.convert(Image.FORMAT_R8)   # keep Y, drop Cb Cr
		return img

	func rotation(feed: Object) -> float:
		return (feed as CameraFeed).get_transform().get_rotation()


## Corner brackets and the game's name over the viewfinder.
class ScanFrame extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var col := SbTheme.PRIMARY
		var m: float = size.x * 0.12
		var l: float = size.x * 0.16
		var w: float = maxf(6.0, size.x * 0.02)
		for c in [Vector2(m, m), Vector2(size.x - m, m), Vector2(m, size.y - m), Vector2(size.x - m, size.y - m)]:
			var dx: float = l if c.x < size.x * 0.5 else -l
			var dy: float = l if c.y < size.y * 0.5 else -l
			draw_line(c, c + Vector2(dx, 0), col, w)
			draw_line(c, c + Vector2(0, dy), col, w)
		var f: Font = SbTheme.title_font(tr("SKYBREAKER CO-OP"))
		draw_string(f, Vector2(0, size.y - m * 0.35), tr("SKYBREAKER CO-OP"), HORIZONTAL_ALIGNMENT_CENTER, size.x, SbTheme.SMALL, col)


func _join(code: String) -> void:
	_room_screen(tr("JOINING ROOM"), tr("FINDING ROOM %s...") % code)
	var gen: int = _gen
	var r: Dictionary = await api.call_api("/v1/room/join", {"code": code})
	if gen != _gen:
		return
	if not r.get("ok", false):
		_error(_api_error(r))
		return
	_code = code
	_connect(str(r.get("host", "")), int(r.get("port", 0)))


# --- Play now ---

func _play_now() -> void:
	_leave_room()
	var box := _screen(tr("PLAY NOW"), _cancel_quick)
	var gen: int = _gen
	_wait_art(box, "search")
	_status = _status_label(tr("SEARCHING FOR A PILOT"))
	box.add_child(_status)
	_tips(box)
	box.add_child(_kbutton("CANCEL", "quiet", _cancel_quick))
	var dots: int = 0
	while true:
		var r: Dictionary = await api.call_api("/v1/quick", {})
		if gen != _gen:
			return
		if r.is_empty() or not r.get("ok", false):
			_error(_api_error(r))
			return
		if r.get("matched", false):
			_matched_room = true
			_room_screen(tr("PILOT FOUND"), tr("JOINING..."))
			_connect(str(r.get("host", "")), int(r.get("port", 0)))
			return
		if float(r.get("waited_ms", 0)) >= float(r.get("give_up_ms", 10000)):
			api.call_api("/v1/quick/cancel", {})
			_not_found_screen()
			return
		dots = (dots + 1) % 4
		if _status != null and is_instance_valid(_status):
			_status.text = tr("SEARCHING FOR A PILOT") + ".".repeat(dots)
		await get_tree().create_timer(1.0).timeout
		if gen != _gen:
			return


func _cancel_quick() -> void:
	api.call_api("/v1/quick/cancel", {})
	open_menu()


func _not_found_screen() -> void:
	_leave_room()
	var box := _screen(tr("PLAY NOW"))
	var art := _wait_art(box, "empty")
	var head := SbKit.label(tr("NO PILOT FOUND RIGHT NOW"), SbTheme.HEADING, SbTheme.PRIMARY, "center", "para")
	head.add_theme_font_override(&"font", SbTheme.strong_font())
	box.add_child(head)
	box.add_child(SbKit.label(tr("Nobody else is looking for a partner at the moment."), SbTheme.BODY, SbTheme.TEXT, "center", "para"))
	var b1 := _kbutton("KEEP SEARCHING", "primary", _play_now)
	var b2 := _kbutton("PLAY WITH A FRIEND", "secondary", _play_friend)
	var b3 := _kbutton("BACK", "quiet", open_menu)
	for b in [b1, b2, b3]:
		box.add_child(b)
	SbKit.arrive([art, head, b1, b2, b3])


# --- In a room ---

func _room_screen(title: String, status: String) -> void:
	var box := _screen(title)
	var art := _wait_art(box, "room")
	_names = SbKit.label("", SbTheme.BODY, SbTheme.SECONDARY, "center", "para")
	_names.name = "Names"
	box.add_child(_names)
	art.names = _names
	_status = _status_label(status)
	box.add_child(_status)
	_tips(box)
	box.add_child(_kbutton("CANCEL", "quiet", open_menu))


## Join the room server (ENet). The names and the start come from the room.
func _connect(host_addr: String, port: int) -> void:
	var gen: int = _gen
	if host_addr == "" or port <= 0 or Net.start_coop(host_addr, port, CoopSession.pilot_name()) != OK:
		_error(tr("Could not reach the room."))
		return
	_in_room = true
	var c: Node = Net.client
	c.lobby_changed.connect(_on_lobby)
	c.go.connect(_on_go)
	c.refused.connect(_on_refused)
	if not Net.disconnected.is_connected(_on_room_lost):
		Net.disconnected.connect(_on_room_lost)
	var waited: float = 0.0
	while Net.my_peer == 0:
		await get_tree().process_frame
		if gen != _gen:
			return
		waited += get_process_delta_time()
		if waited > CONNECT_SECS:
			_error(tr("Could not reach the room."))
			return
	if _matched_room:
		# The other pilot must turn up; otherwise back to "not found".
		await get_tree().create_timer(PARTNER_WAIT_SECS).timeout
		if gen == _gen and _in_room and not _starting:
			_not_found_screen()


func _on_lobby(players: Array, needed: int) -> void:
	if not _in_room or _starting:
		return
	var lines: Array = []
	for p in players:
		var n: String = str(p[2]) if (p as Array).size() > 2 and str(p[2]) != "" else tr("PILOT")
		lines.append(tr("%s  (YOU)") % n if int(p[0]) == Net.my_peer else n)
	while lines.size() < needed:
		lines.append("...")
	if _names != null and is_instance_valid(_names):
		_names.text = "\n".join(lines)
	if _status != null and is_instance_valid(_status):
		_status.text = tr("YOUR PARTNER IS HERE") if players.size() >= needed else (tr("WAITING FOR YOUR FRIEND...") if _code != "" and not _matched_room else tr("WAITING FOR YOUR PARTNER..."))


func _on_go(sector: int, _seed: int) -> void:
	if not _in_room or _starting:
		return
	_starting = true
	var gen: int = _gen
	for n in range(START_COUNT, 0, -1):
		if _status != null and is_instance_valid(_status):
			_status.text = tr("STARTING IN %d") % n
		await get_tree().create_timer(1.0).timeout
		if gen != _gen or not _in_room:
			return
	# From here the game scene owns the session.
	_in_room = false
	if Net.disconnected.is_connected(_on_room_lost):
		Net.disconnected.disconnect(_on_room_lost)
	CoopSession.begin_run(sector)
	# pk = partner kind (0 human, 1 labelled AI, 2 disguised AI): the bot experiment.
	Telemetry.track("coop_start", {"pk": int(Net.client.partner_kind) if Net.client != null else 0, "via": "quick" if _matched_room else "friend"})
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_refused(reason: String) -> void:
	_error(_api_error({"error": reason}))


func _on_room_lost() -> void:
	if _in_room:
		_error(tr("Lost the connection to the room."))


# --- DEV ---

func dev_auto(action: String) -> void:
	dev_auto_action = action
	match action:
		"menu":
			open_menu()
		"friend":
			_play_friend()
		"quick":
			_play_now()
		"scan":
			_scan_screen()
		"joinscreen":
			_join_screen()
		"joinentry":   # the menu's JOIN WITH CODE (scanner at once when the camera is allowed)
			_join_entry()
		"nativescan":   # iOS: ask the plugin for its window whatever the permission (alert check)
			_join_screen()
			await get_tree().create_timer(1.5).timeout
			cam.call("native_scan", TranslationServer.get_locale())
		"camerabutton":   # JOIN WITH CODE, then its camera button pressed (iOS simulator check)
			_join_screen()
			await get_tree().create_timer(1.5).timeout
			var b: Node = _root.find_child("ScanQrCodeButton", true, false) if _root != null else null
			if b == null and _root != null:
				b = _root.find_child("AllowCameraInSettingsButton", true, false)
			if b != null:
				(b as BaseButton).pressed.emit()
		"join":
			_screen(tr("JOIN WITH CODE"))
			var gen: int = _gen
			for i in 60:   # wait for the other window to write a fresh code
				if FileAccess.file_exists("user://coop_dev_code.txt") and Time.get_unix_time_from_system() - float(FileAccess.get_modified_time("user://coop_dev_code.txt")) < 30.0:
					break
				await get_tree().create_timer(0.5).timeout
				if gen != _gen:
					return
			_join(FileAccess.get_file_as_string("user://coop_dev_code.txt").strip_edges())


# --- drawn parts (display only) ---

## The wait picture. mode "search" (radar sweep, your ship), "create" (ship
## launching a room beacon), "room" (your ship and your partner's; the partner
## is a ghost until a second name arrives), "empty" (empty radar).
class WaitArt extends Control:
	const SHIP := "res://assets/sprites/playership.png"
	const PARTNER := "res://assets/sprites/sidekickship.png"
	var mode: String = "search"
	var names: Label = null
	var _t: float = 0.0
	var _ship: Texture2D = null
	var _partner: Texture2D = null
	var _stars: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(SHIP):
			_ship = load(SHIP) as Texture2D
		if ResourceLoader.exists(PARTNER):
			_partner = load(PARTNER) as Texture2D
		var rng := RandomNumberGenerator.new()   # own seed: never the game's random numbers
		rng.seed = 11
		for i in 26:
			_stars.append([rng.randf(), rng.randf(), rng.randf_range(0.6, 1.6)])

	func _process(delta: float) -> void:
		if SbKit.animating():
			_t += delta
			queue_redraw()

	func _partner_here() -> bool:
		if names == null or not is_instance_valid(names):
			return false
		var t := names.text
		return t.contains("\n") and not t.contains("...")

	func _draw() -> void:
		var c := size * 0.5
		var r: float = minf(size.x, size.y) * 0.45
		# streaking stars
		for s in _stars:
			var y: float = fposmod(float(s[1]) * size.y + _t * 220.0 * float(s[2]), size.y)
			var x: float = (0.5 + (float(s[0]) - 0.5) * 0.9) * size.x
			draw_line(Vector2(x, y), Vector2(x, y - 10.0 * float(s[2])), Color(SbTheme.TEXT, 0.35 * float(s[2])), 2.0)
		# radar rings
		for i in 3:
			var k: float = fposmod(_t * 0.45 + float(i) / 3.0, 1.0)
			draw_arc(c, r * (0.35 + 0.65 * k), 0.0, TAU, 64, Color(SbTheme.SECONDARY, 0.55 * (1.0 - k)), 4.0, true)
		draw_arc(c, r, 0.0, TAU, 64, Color(SbTheme.SECONDARY, 0.25), 3.0, true)
		if mode == "search" or mode == "empty":
			var a: float = _t * 1.6
			var sweep := PackedVector2Array([c])
			for j in 9:
				sweep.append(c + Vector2.from_angle(a - float(j) * 0.08) * r)
			draw_colored_polygon(sweep, Color(SbTheme.SECONDARY, 0.18))
			draw_line(c, c + Vector2.from_angle(a) * r, Color(SbTheme.SECONDARY, 0.8), 3.0, true)
		if mode == "empty":
			return
		var bob: float = sin(_t * 2.4) * 8.0
		var ship_h: float = r * 1.25
		if mode == "room":
			_draw_ship(_ship, c + Vector2(-r * 0.42, bob), ship_h * 0.8, 1.0)
			var here := _partner_here()
			_draw_ship(_partner if _partner != null else _ship, c + Vector2(r * 0.42, -bob), ship_h * 0.8, 1.0 if here else 0.3 + 0.15 * sin(_t * 4.0))
			if not here:
				_dots(c + Vector2(r * 0.42, ship_h * 0.55))
		else:
			_draw_ship(_ship, c + Vector2(sin(_t * 1.1) * r * 0.25, bob), ship_h, 1.0)
			_dots(c + Vector2(0, ship_h * 0.62))
			if mode == "create":
				var k2: float = fposmod(_t * 0.8, 1.0)
				draw_circle(c + Vector2(0, -ship_h * 0.6 - k2 * r * 0.4), 8.0, Color(SbTheme.PRIMARY, 1.0 - k2))

	func _draw_ship(tex: Texture2D, at: Vector2, h: float, alpha: float) -> void:
		# engine flame first, then the ship
		var flick: float = 0.75 + 0.25 * sin(_t * 23.0)
		draw_circle(at + Vector2(0, h * 0.5), h * 0.12 * flick, Color(SbTheme.MONEY, 0.8 * alpha))
		draw_circle(at + Vector2(0, h * 0.5), h * 0.06 * flick, Color(SbTheme.TEXT, 0.9 * alpha))
		if tex == null:
			draw_circle(at, h * 0.3, Color(SbTheme.SECONDARY, alpha))
			return
		var w: float = h * float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		draw_texture_rect(tex, Rect2(at - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color(SbTheme.TEXT, alpha))

	func _dots(at: Vector2) -> void:
		for i in 3:
			var up: float = maxf(0.0, sin(_t * 6.0 - float(i) * 0.9)) * 10.0
			draw_circle(at + Vector2((float(i) - 1.0) * 26.0, -up), 8.0, SbTheme.PRIMARY)
