extends Node
## Headless: the co-op SCAN QR CODE screen (CoopLobbyUI._scan_screen) step by
## step against a fake camera (CoopLobbyUI.cam): permission asked / refused /
## never answered, no feed, a feed that is slow to appear, activation that
## fails and is retried, frames that never come, a frame with the 1.1.1 or the
## old invite QR, leaving the screen mid-wait, and iOS (no camera backend).
## No network: the lobby client is a fake. The real camera path needs a phone
## (on-device script in docs/coop_links, lane A report).
## Run: HOME=<private> godot --headless --path . res://scenes/tools/CoopScanTest.tscn

const LOBBY_UI := "res://scripts/net/CoopLobbyUI.gd"

var passed := 0
var failed := 0


class FakeApi extends LobbyApi:
	var bodies: Array = []
	func call_api(path: String, body: Dictionary) -> Dictionary:
		bodies.append([path, body])
		await get_tree().process_frame
		return {}


## Same method names as CoopLobbyUI.CamIO.
class FakeCam extends RefCounted:
	var backend: bool = true
	var perms: Array = ["granted"]   ## one per permission() call, the last one repeats
	var feed_after: int = 0          ## pick_feed() answers null this many times first
	var activate_fails: int = 0      ## activate() refuses this many times first
	var frames: Array = []           ## one per frame() call (null = no frame yet); then null
	var requests: int = 0
	var monitoring: int = 0
	var activations: int = 0
	var stops: int = 0
	var active: bool = false
	var feed := RefCounted.new()

	func has_backend() -> bool:
		return backend

	func request(_tree: SceneTree) -> void:
		requests += 1

	func permission() -> String:
		return str(perms.pop_front()) if perms.size() > 1 else str(perms[0])

	func start_monitoring() -> void:
		monitoring += 1

	func pick_feed() -> Object:
		if feed_after > 0:
			feed_after -= 1
			return null
		return feed

	func activate(_f: Object) -> bool:
		activations += 1
		if activate_fails > 0:
			activate_fails -= 1
			return false
		active = true
		return true

	func stop(_f: Object) -> void:
		stops += 1
		active = false

	func texture(_f: Object) -> Texture2D:
		return ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_L8))

	func y_in_red(_f: Object) -> bool:
		return true

	func frame(_f: Object, _t: Texture2D) -> Image:
		return frames.pop_front() if not frames.is_empty() else null

	func rotation(_f: Object) -> float:
		return PI * 0.5


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String, detail: String = "") -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what, ("  (" + detail + ")") if detail != "" else "")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _find(ui: Node, n: String) -> Control:
	var r: Variant = ui.get("_root")
	if r == null or not is_instance_valid(r):
		return null
	return (r as Node).find_child(n, true, false) as Control


func _status(ui: Node) -> String:
	var l: Variant = ui.get("_status")
	return (l as Label).text if l != null and is_instance_valid(l) else ""


## A Y plane (R8) with the QR for `text`, as a phone camera hands it over.
func _qr_frame(text: String) -> Image:
	var qr: Image = QRCode.to_image(QRCode.encode(text), 6, 4)
	qr.convert(Image.FORMAT_L8)
	var out := Image.create(480, 360, false, Image.FORMAT_L8)
	out.fill(Color(0.4, 0.4, 0.4))
	out.blit_rect(qr, Rect2i(Vector2i.ZERO, qr.get_size()), Vector2i(60, 20))
	return Image.create_from_data(out.get_width(), out.get_height(), false, Image.FORMAT_R8, out.get_data())


func _blank() -> Image:
	var b := Image.create(480, 360, false, Image.FORMAT_R8)
	b.fill(Color(0.5, 0, 0))
	return b


## A fresh lobby UI with the fake camera and the fake lobby client, short waits.
func _ui(cam: FakeCam) -> Node:
	var ui: Node = load(LOBBY_UI).new()
	add_child(ui)
	var fake := FakeApi.new()
	ui.remove_child(ui.get("api"))
	(ui.get("api") as Node).queue_free()
	ui.set("api", fake)
	ui.add_child(fake)
	ui.set("cam", cam)
	ui.set("scan_poll", 0.05)
	ui.set("scan_perm_secs", 0.6)
	ui.set("scan_wait_secs", 0.6)
	return ui


func _done(ui: Node) -> void:
	ui.call("close_lobby")
	ui.queue_free()
	await _frames(2)


func _run() -> void:
	await _frames(2)
	var lobby: GDScript = load(LOBBY_UI)
	var new_url: String = str(lobby.get("INVITE_URL")) + "K7Q2ZX"

	# 1. Happy path: feed slow to appear, first activation refused, frames start late.
	var cam := FakeCam.new()
	cam.feed_after = 3
	cam.activate_fails = 1
	cam.frames = [null, null, _blank(), _qr_frame(new_url)]
	var ui := _ui(cam)
	ui.call("_scan_screen")
	await _frames(1)
	_check(ui.get("scan_state") == "starting" and _status(ui) == tr("STARTING THE CAMERA..."), "scan opens on STARTING THE CAMERA", str(ui.get("scan_state")))
	await _secs(3.0)
	var fake: FakeApi = ui.get("api")
	_check(ui.get("scan_state") == "found", "slow feed + one refused activation + late frames: the code is found", str(ui.get("scan_state")))
	_check(cam.requests == 1 and cam.monitoring == 1 and cam.activations == 2, "permission asked once, monitoring on once, activation retried once", "%d %d %d" % [cam.requests, cam.monitoring, cam.activations])
	_check(fake.bodies.size() == 1 and fake.bodies[0][0] == "/v1/room/join" and fake.bodies[0][1].get("code") == "K7Q2ZX", "the scanned 1.1.1 QR joins room K7Q2ZX", str(fake.bodies))
	_check(cam.stops == 1 and not cam.active, "the camera is switched off when the join screen opens", str(cam.stops))
	await _done(ui)

	# 2. The old (1.1.0) QR still joins; the picture turns the sensor's way.
	cam = FakeCam.new()
	cam.frames = [_qr_frame("https://yanipan.github.io/skybreaker/join/?c=ZZ9PQ4")]
	cam.frames.push_front(_blank())
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(0.4)
	var pic := _find(ui, "ScanPicture")
	_check(pic != null and is_equal_approx(pic.rotation, PI * 0.5), "preview rotated by the feed transform", str(pic.rotation if pic else "none"))
	await _secs(0.6)
	fake = ui.get("api")
	_check(fake.bodies.size() == 1 and fake.bodies[0][1].get("code") == "ZZ9PQ4", "an old yanipan.github.io QR joins too", str(fake.bodies))
	await _done(ui)

	# 3. Permission prompt open, then allowed.
	cam = FakeCam.new()
	cam.perms = ["asking", "asking", "asking", "granted"]
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(0.08)
	_check(ui.get("scan_state") == "asking" and _status(ui) == tr("ALLOW THE CAMERA TO SCAN THE CODE..."), "while the prompt is open: ALLOW THE CAMERA", str(ui.get("scan_state")))
	await _secs(0.5)
	_check(ui.get("scan_state") == "looking" and _status(ui) == tr("LOOKING FOR A CODE..."), "allowed: the camera starts and looks for a code", str(ui.get("scan_state")))
	await _done(ui)

	# 4. Refused: Settings hint, TRY AGAIN + TYPE THE CODE INSTEAD; TRY AGAIN asks again.
	cam = FakeCam.new()
	cam.perms = ["asking", "denied"]
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(0.3)
	var again := _find(ui, "TryAgainButton")
	_check(ui.get("scan_state") == "denied" and _status(ui) == tr("The camera is off for Skybreaker. Turn it on in your phone's Settings, or type the code."), "refused: plain words about Settings", _status(ui))
	_check(again != null and again.visible and _find(ui, "TypeTheCodeInsteadButton") != null, "refused: TRY AGAIN shown, TYPE THE CODE INSTEAD kept")
	_check(cam.activations == 0 and cam.monitoring == 0, "refused: the camera is never touched")
	cam.perms = ["granted"]
	(again as BaseButton).pressed.emit()
	await _secs(0.3)
	_check(cam.requests == 2 and ui.get("scan_state") == "looking", "TRY AGAIN asks again and starts the camera", "%d %s" % [cam.requests, ui.get("scan_state")])
	await _done(ui)

	# 5. Prompt never answered: after scan_perm_secs it counts as refused.
	cam = FakeCam.new()
	cam.perms = ["asking"]
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(1.0)
	_check(ui.get("scan_state") == "denied", "no answer to the prompt: the Settings hint after the wait", str(ui.get("scan_state")))
	await _done(ui)

	# 6. No feed ever.
	cam = FakeCam.new()
	cam.feed_after = 1000
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(1.0)
	_check(ui.get("scan_state") == "no_camera" and _status(ui) == tr("NO CAMERA. TYPE THE CODE INSTEAD.") and not _find(ui, "TryAgainButton").visible, "no feed after the wait: NO CAMERA, no TRY AGAIN", str(ui.get("scan_state")))
	await _done(ui)

	# 7. Activation always refused.
	cam = FakeCam.new()
	cam.activate_fails = 1000
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(0.6)
	_check(ui.get("scan_state") == "failed" and cam.activations == 3 and _status(ui) == tr("THE CAMERA DID NOT START. TYPE THE CODE INSTEAD."), "activation refused 3 times: THE CAMERA DID NOT START", "%s %d" % [ui.get("scan_state"), cam.activations])
	await _done(ui)

	# 8. Switched on but no frame ever arrives.
	cam = FakeCam.new()
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(1.5)
	_check(ui.get("scan_state") == "failed" and cam.stops == 1 and _find(ui, "TryAgainButton").visible, "no frame within the wait: DID NOT START, camera off, TRY AGAIN", "%s stops %d" % [ui.get("scan_state"), cam.stops])
	await _done(ui)

	# 9. Leaving while the prompt is open stops the steps (no later status, no camera).
	cam = FakeCam.new()
	cam.perms = ["asking", "asking", "asking", "asking", "granted"]
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _secs(0.08)
	ui.call("_join_screen")
	await _secs(0.6)
	_check(ui.get("scan_state") == "asking" and cam.monitoring == 0 and cam.activations == 0 and _find(ui, "CodeEdit") != null, "left mid-prompt: the scan steps stop, join screen stays")
	await _done(ui)

	# 10. iOS (no camera backend in Godot 4.6.3): no prompt, the Camera app hint.
	cam = FakeCam.new()
	cam.backend = false
	ui = _ui(cam)
	ui.call("_scan_screen")
	await _frames(2)
	_check(ui.get("scan_state") == "no_backend" and cam.requests == 0 and _status(ui) == tr("Or point your phone's Camera app at your friend's QR code.") and not _find(ui, "TryAgainButton").visible, "no backend: Camera app hint, nothing asked")
	await _done(ui)

	# 11. Join screen: SCAN QR CODE only where an in-game scanner exists.
	ui = _ui(FakeCam.new())
	ui.call("_join_screen")
	await _frames(2)
	_check(_find(ui, "ScanQrCodeButton") == null, "desktop: no SCAN QR CODE button")
	lobby.set("scan_on_desktop", true)
	ui.call("_join_screen")
	await _frames(2)
	_check(_find(ui, "ScanQrCodeButton") != null, "--scan: SCAN QR CODE button offered")
	lobby.set("scan_on_desktop", false)
	await _done(ui)

	print("CoopScanTest: %d passed, %d failed" % [passed, failed])
	get_tree().quit(failed)
