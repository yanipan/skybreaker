extends Node
## Headless: a failed challenge start must leave the solo run untouched.
var _fails: int = 0
var _passes: int = 0

func _check(ok: bool, label: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", label])
	if ok:
		_passes += 1
	else:
		_fails += 1

func _ready() -> void:
	Online.allow_debug = false
	_check(not Online.online_ok(), "debug build is offline (no server call)")
	if Online.online_ok():
		print("%d passed, %d failed" % [_passes, _fails])
		get_tree().quit(_fails)
		return
	var sentinel := '{"money":1234,"sentinel":"solo-run"}'
	var save_f := FileAccess.open("user://savegame.dat", FileAccess.WRITE)
	_check(save_f != null, "sentinel save opened")
	if save_f == null:
		print("%d passed, %d failed" % [_passes, _fails])
		get_tree().quit(_fails)
		return
	save_f.store_string(sentinel)
	save_f.close()
	var before_save := FileAccess.get_file_as_string("user://savegame.dat")
	GameState.money = 1234
	GameState.run_score = 5678
	GameState.current_level = 7
	GameState.run_seed = 42
	GameState.run_token = "solo-token"
	GameState.has_active_run = true
	GameState.run_deaths = 4
	GameState.run_secs = 91.5
	GameState.sector_deaths = 2
	GameState.beam_gift_given = true
	GameState.mission_score = 111
	GameState.mission_money = 222
	GameState.mission_kills = 33
	GameState.mission_damage_taken = 44
	GameState.run_sectors = [{"sector": 6, "score": 5678, "t": 12.0}]
	GameState.challenge_code = ""
	GameState.challenge_target = 0
	GameState.challenge_name = ""
	Dda.level = 2
	Dda._clean_streak = 1
	Dda._waves_in_window = 3
	Dda._hull_lost_in_window = 15
	Dda._shield_lost_in_window = 2
	Juice.combo = 7
	Juice.best_combo = 12
	Juice._combo_last_ms = 55555
	var screen := StartScreen.new()
	var msg := Label.new()
	add_child(msg)
	await screen.start_challenge("NOPE99", 5000, "Rival", msg)
	_check(GameState.money == 1234, "money stays 1234 (got %d)" % GameState.money)
	_check(GameState.run_score == 5678, "run_score stays 5678 (got %d)" % GameState.run_score)
	_check(GameState.current_level == 7, "current_level stays 7 (got %d)" % GameState.current_level)
	_check(GameState.run_seed == 42, "run_seed stays 42 (got %d)" % GameState.run_seed)
	_check(GameState.run_token == "solo-token", "run_token stays solo-token (got %s)" % GameState.run_token)
	_check(GameState.has_active_run, "has_active_run stays true")
	_check(GameState.run_deaths == 4, "run_deaths stays 4 (got %d)" % GameState.run_deaths)
	_check(is_equal_approx(GameState.run_secs, 91.5), "run_secs stays 91.5 (got %s)" % GameState.run_secs)
	_check(GameState.sector_deaths == 2, "sector_deaths stays 2 (got %d)" % GameState.sector_deaths)
	_check(GameState.beam_gift_given, "beam_gift_given stays true")
	_check(GameState.mission_score == 111, "mission_score stays 111 (got %d)" % GameState.mission_score)
	_check(GameState.mission_money == 222, "mission_money stays 222 (got %d)" % GameState.mission_money)
	_check(GameState.mission_kills == 33, "mission_kills stays 33 (got %d)" % GameState.mission_kills)
	_check(GameState.mission_damage_taken == 44, "mission_damage_taken stays 44 (got %d)" % GameState.mission_damage_taken)
	_check(GameState.run_sectors.size() == 1 and int(GameState.run_sectors[0]["sector"]) == 6 and int(GameState.run_sectors[0]["score"]) == 5678, "run_sectors kept")
	_check(GameState.challenge_code == "", "challenge_code stays empty (got %s)" % GameState.challenge_code)
	_check(GameState.challenge_target == 0, "challenge_target stays 0 (got %d)" % GameState.challenge_target)
	_check(GameState.challenge_name == "", "challenge_name stays empty (got %s)" % GameState.challenge_name)
	_check(Dda.level == 2, "Dda.level stays 2 (got %d)" % Dda.level)
	_check(Dda._clean_streak == 1, "Dda._clean_streak stays 1 (got %d)" % Dda._clean_streak)
	_check(Dda._waves_in_window == 3, "Dda._waves_in_window stays 3 (got %d)" % Dda._waves_in_window)
	_check(Dda._hull_lost_in_window == 15, "Dda._hull_lost_in_window stays 15 (got %d)" % Dda._hull_lost_in_window)
	_check(Dda._shield_lost_in_window == 2, "Dda._shield_lost_in_window stays 2 (got %d)" % Dda._shield_lost_in_window)
	_check(Juice.combo == 7, "Juice.combo stays 7 (got %d)" % Juice.combo)
	_check(Juice._combo_last_ms == 55555, "Juice._combo_last_ms stays 55555 (got %d)" % Juice._combo_last_ms)
	_check(Juice.best_combo == 12, "Juice.best_combo stays 12 (reset_combo does not clear it)")
	var after_save := FileAccess.get_file_as_string("user://savegame.dat")
	_check(after_save == before_save and after_save.find("1234") >= 0, "save file money unchanged (still 1234)")
	_check(msg.text == tr("Could not start the challenge. Check your connection."), "message shows the failure text (got %s)" % msg.text)
	await _bad_seed_case(screen, msg)
	print("%d passed, %d failed" % [_passes, _fails])
	get_tree().quit(_fails)


## The server says success but sends no usable seed. Online.start_run has already saved the wiped run
## (money 400, the challenge code): the menu must put the solo run back in memory AND in the save file.
## A tiny local HTTP server plays the server; no real network.
func _bad_seed_case(screen: StartScreen, msg: Label) -> void:
	var srv := FakeServer.new()
	srv.body = '{"success":true,"run_token":"tok-bad-seed","seed":0}'
	add_child(srv)
	if not srv.listening():
		_check(false, "bad seed: local test server listens")
		return
	var old_endpoint: String = Online.endpoint
	Online.endpoint = "http://127.0.0.1:%d/lb.php" % srv.port
	Online.allow_debug = true
	GameState.money = 1234
	GameState.run_seed = 42
	GameState.run_token = "solo-token"
	GameState.challenge_code = ""
	GameState.challenge_target = 0
	GameState.challenge_name = ""
	GameState.has_active_run = true
	GameState.save_run_state()
	screen._transitioning = false
	msg.text = ""
	await screen.start_challenge("BAD777", 5000, "Rival", msg)
	Online.allow_debug = false
	Online.endpoint = old_endpoint
	_check(srv.requests >= 1, "bad seed: the start request reached the local server (%d)" % srv.requests)
	_check(GameState.money == 1234 and GameState.challenge_code == "" and GameState.run_seed == 42, "bad seed: memory restored (money %d, code '%s', seed %d)" % [GameState.money, GameState.challenge_code, GameState.run_seed])
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://savegame.dat"))
	var ok_file: bool = data is Dictionary
	_check(ok_file, "bad seed: the save file reads")
	if ok_file:
		var d: Dictionary = data
		_check(int(d.get("money", -1)) == 1234, "bad seed: the save has the solo money back (got %s)" % str(d.get("money")))
		_check(str(d.get("challenge_code", "?")) == "" and int(d.get("challenge_target", -1)) == 0 and str(d.get("challenge_name", "?")) == "", "bad seed: the save has no challenge left in it (code '%s')" % str(d.get("challenge_code")))
		_check(int(d.get("run_seed", -1)) == 42 and str(d.get("run_token", "")) == "solo-token", "bad seed: the save has the solo seed and token back")
	_check(msg.text == tr("Could not start the challenge. Check your connection."), "bad seed: message shows the failure text")
	srv.queue_free()


## Answers every HTTP request with `body` (one request per connection).
class FakeServer extends Node:
	var body := "{}"
	var port := 0
	var requests := 0
	var _tcp := TCPServer.new()
	var _peers: Array = []

	func _init() -> void:
		for p in range(18731, 18760):
			if _tcp.listen(p, "127.0.0.1") == OK:
				port = p
				return

	func listening() -> bool:
		return _tcp.is_listening()

	func _process(_d: float) -> void:
		while _tcp.is_connection_available():
			_peers.append({"peer": _tcp.take_connection(), "buf": PackedByteArray()})
		for c in _peers.duplicate():
			var peer: StreamPeerTCP = c["peer"]
			peer.poll()
			var n := peer.get_available_bytes()
			if n > 0:
				var got: Array = peer.get_data(n)
				if got[0] == OK:
					c["buf"] = (c["buf"] as PackedByteArray) + (got[1] as PackedByteArray)
			var text := (c["buf"] as PackedByteArray).get_string_from_utf8()
			var head_end := text.find("\r\n\r\n")
			if head_end < 0:
				continue
			var need := 0
			for line in text.substr(0, head_end).split("\r\n"):
				if line.to_lower().begins_with("content-length:"):
					need = int(line.substr(15).strip_edges())
			if (c["buf"] as PackedByteArray).size() - (head_end + 4) < need:
				continue
			requests += 1
			var out := body.to_utf8_buffer()
			var resp := "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % out.size()
			peer.put_data(resp.to_utf8_buffer() + out)
			peer.disconnect_from_host()
			_peers.erase(c)

	func _exit_tree() -> void:
		_tcp.stop()
