extends Node
## Autoload `DeepLink` (1.1.1, 30/11/2026): a co-op invite opened from OUTSIDE the
## game (the phone's camera on the invite QR, a tapped link) lands here as a room
## code. Contract (docs/coop_links/LANES.md): `room_code(code)` fires for every code
## that arrives; `take_pending()` returns and clears the last one. The start screen
## joins it (StartScreen._deeplink_take); anywhere else it waits for the start screen.
##
## Accepted links (CODE = 6 letters / digits, upper-cased):
##   https://playskybreaker.shimonster.com/join/?c=CODE   (invite QR from 1.1.1)
##   https://yanipan.github.io/skybreaker/join/?c=CODE    (QR shown by 1.1.0 and older)
##   skybreaker://join?c=CODE                             (custom scheme)
##
## Native side (Godot 4.6.3 has no deep link API):
##   iOS: plugins/deeplink/ios/DeepLink.mm (ios/plugins/deeplink/DeepLink.gdip) puts the
##        URL in the environment variable SKYBREAKER_DEEPLINK; read and cleared here.
##   Android: the intent filters come from addons/deeplink (export plugin); the URL is
##        the activity's intent (GodotActivity.onNewIntent calls setIntent), read through
##        the built-in AndroidRuntime singleton, then marked used (action changed).
## Polled at start, on resume / focus and every POLL_SECS on a phone.
## DEV (desktop): `-- --deeplink=<url>` feeds the same path.

signal room_code(code: String)

const ENV_KEY: String = "SKYBREAKER_DEEPLINK"
const HOST: String = "playskybreaker.shimonster.com"
const OLD_HOST: String = "yanipan.github.io"
const SCHEME: String = "skybreaker"
const CODE_LEN: int = 6
const POLL_SECS: float = 0.5
const ANDROID_VIEW: String = "android.intent.action.VIEW"
const ANDROID_USED: String = "com.origami.skybreaker.DEEPLINK_USED"

var _pending: String = ""
## Last code received (kept after take_pending; tests and logs read it).
var last_code: String = ""
var _poll: Timer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--deeplink="):
			handle_url(a.trim_prefix("--deeplink="))
	if OS.get_name() == "iOS" or OS.get_name() == "Android":
		_poll = Timer.new()
		_poll.wait_time = POLL_SECS
		_poll.process_mode = Node.PROCESS_MODE_ALWAYS
		_poll.timeout.connect(poll_native)
		add_child(_poll)
		_poll.start()
		poll_native.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		poll_native.call_deferred()


## Returns the waiting room code and clears it ("" when none).
func take_pending() -> String:
	var c := _pending
	_pending = ""
	return c


func has_pending() -> bool:
	return _pending != ""


## Feeds one URL in (native side, dev arg, tests). Returns the code, or "" when the
## URL is not an invite (then nothing is stored or emitted).
func handle_url(url: String) -> String:
	var code := parse_code(url)
	if code == "":
		if url.strip_edges() != "":
			print("DeepLink: ignored ", url.left(120))
		return ""
	print("DeepLink: room code ", code)
	_pending = code
	last_code = code
	room_code.emit(code)
	return code


## The room code in an invite URL, or "". Never throws on junk.
static func parse_code(url: String) -> String:
	var u := url.strip_edges()
	if u.is_empty() or u.length() > 1024:
		return ""
	var lower := u.to_lower()
	var rest: String = ""
	if lower.begins_with(SCHEME + "://"):
		rest = u.substr(SCHEME.length() + 3)
		if not rest.to_lower().begins_with("join"):
			return ""
		rest = rest.substr(4)
	elif lower.begins_with("https://") or lower.begins_with("http://"):
		rest = u.substr(u.find("://") + 3)
		var slash := rest.find("/")
		if slash < 0:
			return ""
		var host := rest.left(slash).to_lower()
		var path := rest.substr(slash)
		var qmark := path.find("?")
		var path_only := (path.left(qmark) if qmark >= 0 else path).to_lower()
		if host == HOST or host == "www." + HOST:
			if not (path_only == "/join" or path_only == "/join/"):
				return ""
		elif host == OLD_HOST:
			if not (path_only == "/skybreaker/join" or path_only == "/skybreaker/join/"):
				return ""
		else:
			return ""
		rest = path.substr(qmark) if qmark >= 0 else ""
	else:
		return ""
	# rest is now "", "/", "?c=..." or "/?c=..." (fragment allowed after the query)
	if rest.begins_with("/"):
		rest = rest.substr(1)
	if not rest.begins_with("?"):
		return ""
	var query := rest.substr(1)
	var hash_at := query.find("#")
	if hash_at >= 0:
		query = query.left(hash_at)
	for pair in query.split("&", false):
		var eq := pair.find("=")
		if eq < 0 or pair.left(eq).to_lower() != "c":
			continue
		return _clean_code(pair.substr(eq + 1).uri_decode())
	return ""


static func _clean_code(raw: String) -> String:
	var c := raw.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if c.length() != CODE_LEN:
		return ""
	for ch in c:
		if not ((ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9")):
			return ""
	return c


## Reads (and clears) a URL the phone handed to the app.
func poll_native() -> void:
	match OS.get_name():
		"iOS":
			poll_env()
		"Android":
			_poll_android()


## iOS channel (also driven by DeepLinkTest on the desktop).
func poll_env() -> void:
	var url := OS.get_environment(ENV_KEY)
	if url != "":
		OS.unset_environment(ENV_KEY)
		handle_url(url)


func _poll_android() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var rt = Engine.get_singleton("AndroidRuntime")
	var activity = rt.getActivity()
	if activity == null:
		return
	var intent = activity.getIntent()
	if intent == null:
		return
	if str(intent.getAction()) != ANDROID_VIEW:
		return
	var data = intent.getDataString()
	intent.setAction(ANDROID_USED)   # read once: a later resume with the same intent is not a new link
	if data != null:
		handle_url(str(data))
