extends CanvasLayer
class_name Cutscene
## Story cutscene playback overlay.
##
## Spawned by Main.gd at cutscene trigger points (sector-complete intercepts
## in `_check_level_complete` + intro in `_ready`). Plays a list of still
## beats (or MP4 clips if available) with a Ken Burns zoom, bottom-gradient
## + caption, crossfade between beats, tap-to-advance, and a SKIP button
## in the top corner.
##
## Playback contract:
##   1. Cutscene is a CanvasLayer at layer 150 (above pause at 110, below
##      modal alerts if we ever add them).
##   2. Pauses the tree (`get_tree().paused = true`) so enemies, spawner,
##      and physics all freeze behind the overlay. The cutscene itself runs
##      via process_mode = ALWAYS.
##   3. On dismissal (final beat consumed OR skip pressed), emits the
##      `finished` signal. Main connects to this and continues the original
##      transition (warp → next sector, or StartScreen transition for the
##      ending). Cutscene queue_free()s itself after emitting.
##
## Video clips (9/11): if `res://assets/cutscenes/<image_file>.ogv` exists
## alongside the `.png`, the clip plays instead of the still and the beat
## lasts at least as long as the clip. Godot only plays Ogg Theora, so
## generated MP4s are converted with scripts/tools/clip_to_ogv.sh. The clip is
## scaled to COVER the screen (like the stills), plays once and holds its last
## frame. No clip = the still, with no code change.
##
## The Sky Race (28/11): every beat names its speaker (CutsceneData SPEAKERS);
## a name tag in that character's colour sits on the caption panel. A beat
## whose still is missing shows the start key art darkened instead of black,
## and a missing still, clip or voice never stops the cutscene.

signal finished

## Palette matches the rest of the HUD (kit token).
const COL_CYAN := SbTheme.SECONDARY
## Name tag colour per speaker (kit tokens only; the art bible's colours:
## Kai blue, Vex red, Pepper orange, Orbi yellow, Zibbo green). Unknown = TEXT.
const SPEAKER_COLORS: Dictionary = {
	"KAI": SbTheme.SECONDARY,
	"VEX": SbTheme.DANGER,
	"PEPPER": SbTheme.WARNING,
	"ORBI": SbTheme.PRIMARY,
	"ZIBBO": SbTheme.GOOD,
	"NULL ARCHON": SbTheme.MUTED,
	"SKYBREAKER": SbTheme.MEDAL_SILVER,
}
## Shown when a beat's still is missing: the start key art, darkened, so the
## screen is never black and the caption still reads on top of it.
const FALLBACK_BACKDROP: String = "res://assets/sprites/ui/keyart_start.png"
const FALLBACK_DARKEN: float = 0.55

const CUTSCENE_DIR: String = "res://assets/cutscenes/"
## Fade duration at the start of a cutscene (black→visible) and at the
## end (visible→black) so beats don't pop in/out jarringly.
const EDGE_FADE_SECONDS: float = 0.55
## Crossfade between beats. Short enough to not drag, long enough to read
## as intentional.
const BEAT_CROSSFADE_SECONDS: float = 0.7
## Ken Burns zoom range, 1.0 → 1.08 over each beat's duration.
const KB_SCALE_START: float = 1.0
const KB_SCALE_END: float = 1.08
## How far the image slides horizontally over a beat (in viewport pixels).
## Alternates sign each beat for organic variety.
const KB_PAN_PX: float = 40.0
## A beat with narration stays up at least this long after the voice ends.
const NARRATION_TAIL_SECONDS: float = 1.0
## Width / height of the generated clips, used until the first frame is decoded.
const VIDEO_FALLBACK_ASPECT: float = 720.0 / 1096.0

var _beats: Array = []
var _current_index: int = -1
var _viewport_size: Vector2
## Two TextureRects are kept so we can crossfade, one holds the "current"
## beat, the other slides in on the next advance.
var _rect_a: TextureRect
var _rect_b: TextureRect
## Ditto for video, when a clip exists for that beat.
var _video_a: VideoStreamPlayer
var _video_b: VideoStreamPlayer
var _using_a: bool = true
var _gradient: ColorRect
var _caption: Label
var _caption_panel: PanelContainer
var _caption_style: StyleBoxFlat
## Speaker name tag on the caption panel (row keeps it at the start side, RTL aware).
var _tag_row: HBoxContainer
var _tag_panel: PanelContainer
var _tag_style: StyleBoxFlat
var _tag_label: Label
## Which beats fell back to the key art (tests read it).
var fallback_beats: Array[int] = []
var _edge_fade: ColorRect   ## Black curtain for intro/outro fade
var _skip_btn: Control
var _advance_timer: float = 0.0
var _beat_duration: float = 5.0
var _kb_tween: Tween
var _kb_tween_prev: Tween   ## Two slots alternate, so this one is on the slot being reused
var _fade_tween: Tween
var _dismissing: bool = false


func play(beats: Array) -> void:
	_beats = beats
	if _beats.is_empty():
		# Nothing to show, emit done on the next frame and self-destruct.
		call_deferred("_finish")
		return
	_viewport_size = get_viewport().get_visible_rect().size
	add_to_group(SbCoach.CUTSCENE_GROUP)
	layer = 150
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	# Freeze gameplay behind us while the cutscene plays.
	get_tree().paused = true
	# Story music: the bright race cue under the slides (28/11), narration per beat.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_cutscene_music"):
		am.play_cutscene_music()
	# Start with a black curtain fading out to reveal beat 1.
	_edge_fade.color = Color.BLACK
	_advance_to_beat(0, true)
	set_process(true)


# --- UI construction ---

func _build_ui() -> void:
	# Fullscreen background so no gameplay leaks through where textures
	# don't cover (wrong aspect, letterbox, etc.)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = _viewport_size
	bg.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(bg)

	# Two image slots for crossfading. Stretch_mode covers the viewport
	# keeping aspect, same behavior as the mockup generator uses.
	_rect_a = _make_image_rect()
	_rect_b = _make_image_rect()
	_rect_b.modulate.a = 0.0
	add_child(_rect_a)
	add_child(_rect_b)

	_video_a = _make_video_player()
	_video_b = _make_video_player()
	_video_b.modulate.a = 0.0
	add_child(_video_a)
	add_child(_video_b)

	# Bottom-third gradient for caption legibility. Same as the mockup.
	_gradient = ColorRect.new()
	_gradient.color = Color(SbTheme.OUTLINE, 0.0)
	_gradient.size = Vector2(_viewport_size.x, _viewport_size.y * 0.40)
	_gradient.position = Vector2(0, _viewport_size.y * 0.60)
	_gradient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_gradient)
	# A soft fade (no hard edge across the picture) under the caption.
	var fade := Gradient.new()
	fade.set_color(0, Color(SbTheme.OUTLINE, 0.0))
	fade.set_color(1, Color(SbTheme.OUTLINE, 0.7))
	var fade_tex := GradientTexture2D.new()
	fade_tex.gradient = fade
	fade_tex.fill_from = Vector2(0, 0)
	fade_tex.fill_to = Vector2(0, 1)
	fade_tex.width = 4
	fade_tex.height = 128
	var fade_rect := TextureRect.new()
	fade_rect.texture = fade_tex
	fade_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade_rect.stretch_mode = TextureRect.STRETCH_SCALE
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gradient.add_child(fade_rect)

	# Caption (27/11 kit pass): rounded body face at HEADING (never below SMALL),
	# on a dark rounded backing, anchored to the safe bottom so a long line
	# grows upward and never runs off the screen.
	var cap_frame := SbKit.safe_frame(SbTheme.SPACE_M)
	cap_frame.name = "CaptionFrame"
	cap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cap_frame)
	var cap_col := VBoxContainer.new()
	cap_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_col.alignment = BoxContainer.ALIGNMENT_END
	cap_frame.add_child(cap_col)
	_caption_panel = PanelContainer.new()
	_caption_panel.name = "CaptionPanel"
	var cs := SbKit.panel_style("inset")
	cs.bg_color = Color(SbTheme.BG, 0.82)
	cs.border_color = Color(SbTheme.SECONDARY, 0.5)
	cs.content_margin_left = SbTheme.SPACE_M
	cs.content_margin_right = SbTheme.SPACE_M
	cs.content_margin_top = SbTheme.SPACE_S
	cs.content_margin_bottom = SbTheme.SPACE_S
	_caption_style = cs
	_caption_panel.add_theme_stylebox_override(&"panel", cs)
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_panel.size_flags_horizontal = Control.SIZE_FILL
	cap_col.add_child(_caption_panel)
	var cap_box := VBoxContainer.new()
	cap_box.name = "CaptionBox"
	cap_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_box.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	_caption_panel.add_child(cap_box)
	# Name tag: a small pill in the speaker's colour at the start of the line
	# (left, or right in he / ar). The row is laid out left to right on purpose
	# and the side is picked here, so the result is the same in every locale.
	_tag_row = HBoxContainer.new()
	_tag_row.name = "SpeakerRow"
	_tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_tag_row.alignment = BoxContainer.ALIGNMENT_END if SbTheme.is_rtl() else BoxContainer.ALIGNMENT_BEGIN
	cap_box.add_child(_tag_row)
	_tag_panel = PanelContainer.new()
	_tag_panel.name = "SpeakerTag"
	_tag_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_style = SbKit.panel_style("inset")
	_tag_style.set_corner_radius_all(SbTheme.RADIUS)
	_tag_style.content_margin_left = SbTheme.SPACE_S
	_tag_style.content_margin_right = SbTheme.SPACE_S
	_tag_style.content_margin_top = 0
	_tag_style.content_margin_bottom = 0
	_tag_panel.add_theme_stylebox_override(&"panel", _tag_style)
	_tag_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tag_row.add_child(_tag_panel)
	_tag_label = SbKit.label("", SbTheme.SMALL, SbTheme.OUTLINE, "center", "line")
	_tag_label.name = "SpeakerName"
	_tag_label.add_theme_font_override(&"font", SbTheme.strong_font())
	_tag_label.autowrap_mode = TextServer.AUTOWRAP_OFF		# the pill hugs the name (see _fit_tag)
	_tag_panel.add_child(_tag_label)
	# Fit per sentence (28/11 clarity pass): the biggest size from HEADING down to
	# SMALL at which each sentence stays on one row, so a caption is two lines in
	# every language where it can be (ja / de / ru ran to 3 or 4 lines at HEADING).
	_caption = SbKit.label("", SbTheme.HEADING, SbTheme.TEXT, "center", "line")
	_caption.name = "Caption"
	_caption.add_theme_font_override(&"font", SbTheme.strong_font())
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_box.add_child(_caption)

	# Fullscreen transparent overlay catches taps anywhere else on screen
	# to trigger _advance. Sits above images + gradient + caption but
	# below the SKIP button so SKIP stays hittable.
	var tap_catcher := Control.new()
	tap_catcher.size = _viewport_size
	tap_catcher.position = Vector2.ZERO
	tap_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	tap_catcher.gui_input.connect(_on_tap_catcher_input)
	add_child(tap_catcher)

	# Edge fade curtain, driven by opacity tweens at start / end.
	_edge_fade = ColorRect.new()
	_edge_fade.color = Color.BLACK
	_edge_fade.size = _viewport_size
	_edge_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_edge_fade)

	# SKIP: a kit button in the top-right of the safe area, above the tap
	# catcher (its own gui_input wins) and above the curtain, so it can be seen
	# and used from the first frame.
	var skip_frame := SbKit.safe_frame(SbTheme.SPACE_M)
	skip_frame.name = "SkipFrame"
	skip_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skip_frame)
	var skip_row := HBoxContainer.new()
	skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_row.alignment = BoxContainer.ALIGNMENT_END
	skip_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	skip_frame.add_child(skip_row)
	_skip_btn = _make_skip_button()
	skip_row.add_child(_skip_btn)


func _make_image_rect() -> TextureRect:
	var r := TextureRect.new()
	r.size = _viewport_size
	r.position = Vector2.ZERO
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.pivot_offset = _viewport_size * 0.5
	return r


## Scale a clip so it covers the whole screen without distortion (centre
## crop), the same way the stills are shown. The texture size is only known
## once the first frame is decoded, so this runs again a moment later.
func _fit_video(v: VideoStreamPlayer, retry: bool = true) -> void:
	var aspect: float = VIDEO_FALLBACK_ASPECT
	var tex: Texture2D = v.get_video_texture()
	if tex != null and tex.get_height() > 0 and tex.get_width() > 8:
		aspect = float(tex.get_width()) / float(tex.get_height())
	var w: float = max(_viewport_size.x, _viewport_size.y * aspect)
	var h: float = w / aspect
	v.size = Vector2(w, h)
	v.position = (_viewport_size - v.size) * 0.5
	if retry:
		get_tree().create_timer(0.15, true).timeout.connect(func() -> void:
			if is_instance_valid(v) and v.visible:
				_fit_video(v, false))


func _make_video_player() -> VideoStreamPlayer:
	var v := VideoStreamPlayer.new()
	v.size = _viewport_size
	v.position = Vector2.ZERO
	v.expand = true
	v.loop = false   # play once, hold the last frame until the beat ends
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.visible = false
	return v


## Display round 2 (28/11): SKIP is a solid blue button (the kit's "secondary": the colour kids already tap on
## every menu), bigger than the floor touch size, so a 7 year old finds it at once. Same place (top right of
## the safe area), same handler.
const SKIP_SIZE := Vector2(260, 104)

func _make_skip_button() -> Control:
	var btn := SbKit.button(tr("SKIP  >>"), "secondary")
	btn.name = "SkipButton"
	btn.custom_minimum_size = SKIP_SIZE
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.gui_input.connect(_on_skip_input)
	return btn


## Display only: new caption text and speaker tag, refit, and a short kit arrival.
func _show_caption(text: String, speaker: String = "") -> void:
	SbKit.set_text(_caption, text)
	var col: Color = speaker_color(speaker)
	_tag_row.visible = speaker != ""
	if speaker != "":
		_fit_tag(tr(speaker))
		_tag_style.bg_color = col
		_tag_style.border_color = SbTheme.OUTLINE
	_caption_style.border_color = Color(col if speaker != "" else SbTheme.SECONDARY, 0.5)
	_caption_panel.visible = text != ""
	if text != "":
		SbKit.pop_in(_caption_panel, 0.0, 0.96, SbTheme.POP_SEC)


## Name tag text: one line hugging the name at SMALL; a name too long for the
## caption panel (a long translation) takes the full width and wraps instead.
func _fit_tag(name_text: String) -> void:
	var font: Font = _tag_label.get_theme_font(&"font")
	var need: float = font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.SMALL).x \
			+ float(_tag_label.get_theme_constant(&"outline_size")) \
			+ _tag_style.content_margin_left + _tag_style.content_margin_right + 2.0 * SbTheme.OUTLINE_W
	var room: float = _caption.size.x
	if room <= 4.0:
		var ins: Dictionary = SbKit.safe_insets(get_viewport())
		room = _viewport_size.x - float(ins.left) - float(ins.right) - 2.0 * SbTheme.SPACE_M \
				- _caption_style.content_margin_left - _caption_style.content_margin_right
	var wide: bool = need > room
	_tag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wide else TextServer.AUTOWRAP_OFF
	_tag_panel.size_flags_horizontal = Control.SIZE_FILL | Control.SIZE_EXPAND if wide else Control.SIZE_SHRINK_BEGIN
	SbKit.set_text(_tag_label, name_text)


## The name tag colour of a speaker (TEXT for an unknown one).
static func speaker_color(speaker: String) -> Color:
	return SPEAKER_COLORS.get(speaker, SbTheme.TEXT)


# --- Beat advance / crossfade / Ken Burns ---

## The beat's still, or the darkened key art when the still is missing (never
## the previous beat's picture left in the slot, never black).
func _set_still(rect: TextureRect, png_path: String, idx: int) -> void:
	var tex: Texture2D = null
	if ResourceLoader.exists(png_path):
		tex = load(png_path) as Texture2D
	if tex != null:
		rect.texture = tex
		rect.self_modulate = SbTheme.TEXT
		return
	if not fallback_beats.has(idx):
		fallback_beats.append(idx)
	rect.texture = load(FALLBACK_BACKDROP) as Texture2D if ResourceLoader.exists(FALLBACK_BACKDROP) else null
	rect.self_modulate = SbTheme.TEXT.darkened(FALLBACK_DARKEN)


func _advance_to_beat(idx: int, is_first: bool) -> void:
	if idx < 0 or idx >= _beats.size():
		_dismiss()
		return
	var beat: Dictionary = _beats[idx]
	_current_index = idx
	_beat_duration = float(beat.get("duration", 5.0))
	_advance_timer = 0.0
	_show_caption(tr(String(beat.get("caption", ""))), String(beat.get("speaker", "")))

	var image_file: String = String(beat.get("image_file", ""))
	# Narration: the slide holds until the line has been spoken (plus a tail),
	# never shorter than its scripted duration. A tap still skips ahead.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("narration_for"):
		var line: AudioStream = am.narration_for(image_file)
		if line != null:
			var spoken: float = float(am.play_voice(line))
			_beat_duration = max(_beat_duration, spoken + NARRATION_TAIL_SECONDS)
		elif am.has_method("stop_voice"):
			am.stop_voice()
	var mp4_path: String = CUTSCENE_DIR + image_file + ".ogv"
	var png_path: String = CUTSCENE_DIR + image_file + ".png"

	# Pick target slot (the one that's currently invisible).
	var target_rect: TextureRect = _rect_b if _using_a else _rect_a
	var target_video: VideoStreamPlayer = _video_b if _using_a else _video_a
	var outgoing_rect: TextureRect = _rect_a if _using_a else _rect_b
	var outgoing_video: VideoStreamPlayer = _video_a if _using_a else _video_b
	_using_a = not _using_a

	# Reset Ken Burns transform on the incoming slot
	target_rect.scale = Vector2(KB_SCALE_START, KB_SCALE_START)
	target_rect.position = Vector2.ZERO
	target_rect.pivot_offset = _viewport_size * 0.5

	# Load video if available, otherwise still image. A clip that exists but
	# does not load counts as missing (the still, or the fallback, shows).
	var stream: VideoStream = null
	if ResourceLoader.exists(mp4_path):
		stream = load(mp4_path) as VideoStream
	var use_video: bool = stream != null
	if use_video:
		target_video.stream = stream
		target_video.visible = true
		target_video.modulate.a = 0.0
		target_video.play()
		_fit_video(target_video)
		# The beat stays up for the whole clip (narration may already have
		# stretched it further).
		var clip_len: float = target_video.get_stream_length()
		if clip_len > 0.0:
			_beat_duration = max(_beat_duration, clip_len)
		target_rect.visible = false
	else:
		target_video.visible = false
		target_video.stop()
		_set_still(target_rect, png_path, idx)
		target_rect.visible = true
		target_rect.modulate.a = 0.0

	# Kick off Ken Burns on the still. Pan direction alternates per beat.
	if _kb_tween_prev != null and _kb_tween_prev.is_valid():
		_kb_tween_prev.kill()
	_kb_tween_prev = _kb_tween
	_kb_tween = create_tween()
	_kb_tween.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	var pan_dir: float = 1.0 if (idx % 2 == 0) else -1.0
	_kb_tween.parallel().tween_property(target_rect, "scale",
		Vector2(KB_SCALE_END, KB_SCALE_END), _beat_duration)
	_kb_tween.parallel().tween_property(target_rect, "position",
		Vector2(KB_PAN_PX * pan_dir * -0.5, 0), _beat_duration)
	# Start off-center opposite direction so the pan spans the full width.
	target_rect.position = Vector2(KB_PAN_PX * pan_dir * 0.5, 0)

	# Crossfade or hard-fade from black on the first beat.
	var fade_dur: float = EDGE_FADE_SECONDS if is_first else BEAT_CROSSFADE_SECONDS
	# A tap mid-crossfade: stop the old fade so it can't fight the new one.
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var fade_tw := create_tween()
	_fade_tween = fade_tw
	fade_tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	if is_first:
		# Black curtain fades out to reveal the image already at full opacity.
		target_rect.modulate.a = 1.0
		if use_video:
			target_video.modulate.a = 1.0
		fade_tw.tween_property(_edge_fade, "color",
			Color(0, 0, 0, 0), fade_dur)
	else:
		# Crossfade between outgoing and incoming.
		if use_video:
			fade_tw.parallel().tween_property(target_video, "modulate:a", 1.0, fade_dur)
		else:
			fade_tw.parallel().tween_property(target_rect, "modulate:a", 1.0, fade_dur)
		fade_tw.parallel().tween_property(outgoing_rect, "modulate:a", 0.0, fade_dur)
		fade_tw.parallel().tween_property(outgoing_video, "modulate:a", 0.0, fade_dur)
		fade_tw.tween_callback(func() -> void:
			outgoing_video.stop()
			outgoing_video.visible = false
		)


func _process(delta: float) -> void:
	if _dismissing:
		return
	_advance_timer += delta
	if _advance_timer >= _beat_duration:
		_on_advance_requested()


# --- Input handlers ---

## One physical tap: touch on mobile, left-click on desktop. A touch also
## arrives as an emulated mouse click, which must not count a second time or
## one tap skips a whole image.
func _is_tap(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed
	return event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION


func _on_tap_catcher_input(event: InputEvent) -> void:
	if _dismissing:
		return
	var pressed: bool = _is_tap(event)
	if pressed:
		_on_advance_requested()
		get_viewport().set_input_as_handled()


func _on_skip_input(event: InputEvent) -> void:
	if _dismissing:
		return
	var pressed: bool = _is_tap(event)
	if pressed:
		var am: Node = get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("haptic_light"):
			am.haptic_light()
		_dismiss()
		get_viewport().set_input_as_handled()


func _on_advance_requested() -> void:
	var next: int = _current_index + 1
	if next >= _beats.size():
		_dismiss()
	else:
		_advance_to_beat(next, false)


# --- Dismiss / finish ---

## Fade to black then emit `finished`. Caller (Main) handles what happens
## next, usually a warp transition or a StartScreen switch.
func _dismiss() -> void:
	if _dismissing:
		return
	_dismissing = true
	set_process(false)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("end_cutscene_music"):
		am.end_cutscene_music()
	if _skip_btn != null and is_instance_valid(_skip_btn):
		_skip_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stw := SbKit.tween(_skip_btn)
		if stw != null:
			stw.tween_property(_skip_btn, "modulate:a", 0.0, SbTheme.LEAVE_SEC)
		else:
			_skip_btn.visible = false
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.tween_property(_edge_fade, "color", Color(0, 0, 0, 1), EDGE_FADE_SECONDS)
	tw.tween_callback(_finish)


func _finish() -> void:
	get_tree().paused = false
	finished.emit()
	queue_free()
