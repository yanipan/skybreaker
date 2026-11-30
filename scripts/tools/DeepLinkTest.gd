extends Node
## Headless: DeepLink autoload (co-op invite links, 1.1.1).
## URL parsing (new, old and custom-scheme links, junk), pending / take_pending,
## the iOS environment channel, the dev `--deeplink=` arg, and the StartScreen hook
## (a fake co-op UI records which code the join flow was opened for).
## Run: godot --headless --path . res://scenes/tools/DeepLinkTest.tscn
##      [-- --deeplink=skybreaker://join?c=DEV234]

var _pass: int = 0
var _fail: int = 0
var _signalled: Array = []


class FakeCoop extends Node:
	var joined: Array = []
	var screens: int = 0
	func _join_screen() -> void:
		screens += 1
	func _join(code: String) -> void:
		joined.append(code)
	func open_menu() -> void:
		pass


func _ready() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


func _run() -> void:
	_dev_arg()
	_parsing()
	_pending()
	_ios_env()
	await _start_screen()
	print("DeepLinkTest: %d passed, %d failed" % [_pass, _fail])
	get_tree().quit(1 if _fail > 0 else 0)


func _dev_arg() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deeplink="):
			var want: String = DeepLink.parse_code(a.trim_prefix("--deeplink="))
			_check(want != "" and DeepLink.last_code == want, "--deeplink arg reached DeepLink (%s, last %s)" % [want, DeepLink.last_code])
			_check(DeepLink.take_pending() == want, "--deeplink code is pending")


func _parsing() -> void:
	var good := {
		"https://playskybreaker.shimonster.com/join/?c=ABC234": "ABC234",
		"https://playskybreaker.shimonster.com/join?c=ABC234": "ABC234",
		"https://PlaySkybreaker.Shimonster.com/JOIN/?c=abc234": "ABC234",
		"https://playskybreaker.shimonster.com/join/?utm=qr&c=XYZ789#top": "XYZ789",
		"https://www.playskybreaker.shimonster.com/join/?c=XYZ789": "XYZ789",
		"  https://playskybreaker.shimonster.com/join/?c=ABC234\n": "ABC234",
		"https://playskybreaker.shimonster.com/join/?c=ABC-234": "ABC234",
		"https://playskybreaker.shimonster.com/join/?c=ABC%20234": "ABC234",
		"https://yanipan.github.io/skybreaker/join/?c=QWE456": "QWE456",
		"https://yanipan.github.io/skybreaker/join?c=QWE456": "QWE456",
		"skybreaker://join?c=RTY567": "RTY567",
		"skybreaker://join/?c=RTY567": "RTY567",
		"SKYBREAKER://JOIN?C=rty567": "RTY567",
	}
	for url in good:
		var got: String = DeepLink.parse_code(url)
		_check(got == good[url], "parse %s -> %s (got '%s')" % [url.strip_edges(), good[url], got])
	var bad: Array = [
		"", "   ", "hello", "c=ABC234", "ABC234",
		"https://playskybreaker.shimonster.com/join/", "https://playskybreaker.shimonster.com/join/?x=ABC234",
		"https://playskybreaker.shimonster.com/join/?c=", "https://playskybreaker.shimonster.com/join/?c=ABC23",
		"https://playskybreaker.shimonster.com/join/?c=ABC2345", "https://playskybreaker.shimonster.com/join/?c=AB<23>",
		"https://playskybreaker.shimonster.com/join/?c=ÄBC234", "https://playskybreaker.shimonster.com/?c=ABC234",
		"https://playskybreaker.shimonster.com/joinx/?c=ABC234", "https://playskybreaker.shimonster.com/v1/room/join?c=ABC234",
		"https://playskybreaker.shimonster.com.evil.example/join/?c=ABC234", "https://evil.example/join/?c=ABC234",
		"https://yanipan.github.io/join/?c=ABC234", "https://playskybreaker.shimonster.com",
		"skybreaker://", "skybreaker://joinx?c=ABC234", "skybreaker://shop?c=ABC234", "skybreaker://join",
		"otherapp://join?c=ABC234", "javascript:alert(1)", "https://playskybreaker.shimonster.com/join/?c=" + "A".repeat(2000),
	]
	for url in bad:
		_check(DeepLink.parse_code(url) == "", "reject '%s'" % url.left(80))


func _on_code(code: String) -> void:
	_signalled.append(code)


func _pending() -> void:
	DeepLink.take_pending()
	DeepLink.room_code.connect(_on_code)
	_check(DeepLink.handle_url("https://playskybreaker.shimonster.com/join/?c=PEN234") == "PEN234", "handle_url returns the code")
	_check(_signalled == ["PEN234"], "room_code emitted once (%s)" % [_signalled])
	_check(DeepLink.has_pending(), "code is pending")
	_check(DeepLink.handle_url("https://evil.example/join/?c=BAD234") == "", "bad link returns ''")
	_check(_signalled.size() == 1, "bad link emits nothing")
	_check(DeepLink.take_pending() == "PEN234", "bad link keeps the earlier pending code")
	_check(DeepLink.take_pending() == "", "take_pending clears")
	DeepLink.handle_url("skybreaker://join?c=ONE234")
	DeepLink.handle_url("skybreaker://join?c=TWO234")
	_check(DeepLink.take_pending() == "TWO234", "the newest link wins")
	DeepLink.room_code.disconnect(_on_code)


func _ios_env() -> void:
	OS.set_environment(DeepLink.ENV_KEY, "skybreaker://join?c=ENV234")
	DeepLink.poll_env()
	_check(OS.get_environment(DeepLink.ENV_KEY) == "", "env channel is cleared after reading")
	_check(DeepLink.take_pending() == "ENV234", "env channel delivers the code")
	DeepLink.poll_env()
	_check(not DeepLink.has_pending(), "empty env delivers nothing")
	OS.set_environment(DeepLink.ENV_KEY, "not a link")
	DeepLink.poll_env()
	_check(OS.get_environment(DeepLink.ENV_KEY) == "" and not DeepLink.has_pending(), "junk in env is cleared and ignored")


func _start_screen() -> void:
	DeepLink.take_pending()
	# 1. A code that arrived before the start screen (cold start / during a run).
	DeepLink.handle_url("https://playskybreaker.shimonster.com/join/?c=COLD23")
	var screen: Node = load("res://scenes/main/StartScreen.tscn").instantiate()
	add_child(screen)
	var fake := FakeCoop.new()
	add_child(fake)
	screen._coop_ui = fake   # before the deferred take runs
	for i in 3:
		await get_tree().process_frame
	_check(fake.joined == ["COLD23"], "pending code joined when the start screen opens (%s)" % [fake.joined])
	_check(fake.screens == 1, "join screen opened first")
	_check(not DeepLink.has_pending(), "pending code consumed")
	# 2. A link while the start screen is up.
	DeepLink.handle_url("skybreaker://join?c=LIVE23")
	for i in 2:
		await get_tree().process_frame
	_check(fake.joined == ["COLD23", "LIVE23"], "live link joined at once (%s)" % [fake.joined])
	# 3. Start screen busy starting a run: the code waits.
	screen._transitioning = true
	DeepLink.handle_url("skybreaker://join?c=WAIT23")
	for i in 2:
		await get_tree().process_frame
	_check(fake.joined.size() == 2 and DeepLink.has_pending(), "no join while the run is starting; code stays pending")
	screen._transitioning = false
	# 4. No start screen (a run is on): the code waits for the next one.
	screen.queue_free()
	await get_tree().process_frame
	DeepLink.handle_url("skybreaker://join?c=RUN234")
	await get_tree().process_frame
	_check(DeepLink.take_pending() == "RUN234", "without a start screen the newest code stays pending")
	fake.queue_free()
