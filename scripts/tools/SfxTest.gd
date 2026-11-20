extends Node
## Headless check of the arcade sounds (20/11): every file named in AudioManager
## loads, variants do not repeat back to back, the coin streak climbs and resets,
## explosion size picks the right set, and a chain kill is capped.
## Run: godot --headless --path . res://scenes/tools/SfxTest.tscn
## Touches no save file and starts no gameplay scene.

var _fails: int = 0
var _checks: int = 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL: ", what)


func _ready() -> void:
	# 1. every file in both tables exists and is an audio stream of sane length
	for table in [AudioManager.PICKUP_SFX, AudioManager.EXPLOSION_SFX]:
		for kind in table:
			var files: Array = table[kind][0]
			_check(files.size() >= 1, "%s has no files" % kind)
			for f in files:
				var s: AudioStream = load(AudioManager.ARCADE_DIR + f + ".wav") as AudioStream
				_check(s != null, "%s.wav does not load" % f)
				if s != null:
					var secs: float = s.get_length()
					_check(secs > 0.1 and secs < 3.0, "%s.wav length %.2f s" % [f, secs])

	# 2. the brief asked for several explosion sounds: at least 3 per common size
	for kind in [&"small", &"medium", &"large", &"rock"]:
		_check((AudioManager.EXPLOSION_SFX[kind][0] as Array).size() >= 3, "%s has fewer than 3 variants" % kind)

	# 3. variants never repeat twice in a row, and all of them come up
	for kind in [&"small", &"medium", &"large", &"rock"]:
		var count: int = (AudioManager.EXPLOSION_SFX[kind][0] as Array).size()
		var seen: Dictionary = {}
		var last: int = -1
		var repeats: int = 0
		for i in 400:
			var v: int = AudioManager.pick_variant(kind, count)
			if v == last:
				repeats += 1
			seen[v] = true
			last = v
		_check(repeats == 0, "%s repeated a variant %d times" % [kind, repeats])
		_check(seen.size() == count, "%s used %d of %d variants" % [kind, seen.size(), count])
	_check(AudioManager.pick_variant(&"single", 1) == 0, "single variant index")

	# 4. size -> kind, at the real enemy sizes (burst radius = size * 0.65)
	_check(AudioManager.explosion_kind_for_radius(55.0 * 0.65) == &"small", "grunt is small")
	_check(AudioManager.explosion_kind_for_radius(78.0 * 0.65) == &"small", "big grunt is small")
	_check(AudioManager.explosion_kind_for_radius(95.0 * 0.65) == &"medium", "mid enemy is medium")
	_check(AudioManager.explosion_kind_for_radius(140.0 * 0.65) == &"large", "tank is large")

	# 5. coin streak: climbs one step per quick coin, caps, resets after a gap
	var gap: int = AudioManager.COIN_STREAK_GAP_MS
	var t: int = 1000000
	var first: float = AudioManager.next_coin_pitch(t)
	_check(is_equal_approx(first, 1.0), "first coin at base pitch, got %.3f" % first)
	var prev: float = first
	var climbed: bool = true
	for i in 5:
		t += gap - 50
		var p: float = AudioManager.next_coin_pitch(t)
		if p <= prev:
			climbed = false
		prev = p
	_check(climbed, "pitch climbs on quick coins")
	for i in 20:
		t += 100
		prev = AudioManager.next_coin_pitch(t)
	_check(is_equal_approx(prev, AudioManager.coin_pitch_for_streak(AudioManager.COIN_STREAK_MAX)), "streak caps")
	_check(prev < 1.6, "capped pitch stays musical, got %.3f" % prev)
	t += gap + 1
	_check(is_equal_approx(AudioManager.next_coin_pitch(t), 1.0), "streak resets after a gap")

	# 6. chain kills: only the first few explosions in one window make a sound
	var w: int = 5000000
	var allowed: int = 0
	for i in 12:
		if AudioManager.explosion_allowed(w + i):
			allowed += 1
	_check(allowed == AudioManager.EXPLOSION_MAX_PER_WINDOW, "window allows %d" % allowed)
	_check(AudioManager.explosion_allowed(w + AudioManager.EXPLOSION_WINDOW_MS + 20), "next window opens")

	# 7. the public calls: known kinds play, typos say so, a big coin switches sound
	for kind in AudioManager.PICKUP_SFX:
		_check(AudioManager.play_pickup(kind), "play_pickup(%s)" % kind)
	_check(not AudioManager.play_pickup(&"no_such_pickup"), "unknown pickup returns false")
	_check(AudioManager.play_pickup(&"coin", AudioManager.COIN_BIG_VALUE), "big coin plays")
	_check(AudioManager.play_explosion(&"boss"), "boss boom plays")
	_check(AudioManager.play_explosion(&"part"), "part break plays")
	_check(not AudioManager.play_explosion(&"no_such_kind"), "unknown explosion returns false")

	# 8. an EnemyExplosion makes its sound by itself, and &"none" keeps quiet
	await get_tree().create_timer(0.2).timeout   # let the windows above close
	var before: int = AudioManager._sfx_index
	var burst: Node2D = load("res://scripts/EnemyExplosion.gd").new()
	burst.burst_radius = 40.0
	add_child(burst)
	_check(AudioManager._sfx_index != before, "a burst plays an explosion sound")
	await get_tree().create_timer(0.2).timeout
	before = AudioManager._sfx_index
	var quiet: Node2D = load("res://scripts/EnemyExplosion.gd").new()
	quiet.sound = &"none"
	add_child(quiet)
	_check(AudioManager._sfx_index == before, "sound = none plays nothing")

	print("SfxTest: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
