extends Area2D
class_name Starbase
## Friendly drifting shop. Cannot be hit by player or enemy bullets: touching it
## once opens the StarbaseShop overlay where the player spends money on upgrades.
## After the player closes the shop, the Starbase fades out and despawns. Each Starbase grants exactly one shopping session.
##
## Spawned by EnemySpawner on a random chance every few stages.

const TEX_STARBASE: Texture2D = preload("res://assets/sprites/starbase.png")
const StarbaseShopScript := preload("res://scripts/StarbaseShop.gd")

@export var drift_speed: float = 60.0
@export var visual_size: float = 220.0   ## Footprint width on screen

var _viewport_size: Vector2
var _used: bool = false             ## True once the player has opened the shop
## CO-OP: on a phone the starbase is a server puppet. Touching it only asks
## the server to DOCK; the server freezes the world and opens the shop on
## BOTH phones (scripts/net/CoopShop.gd).
var net_puppet: bool = false
var net_id: int = 0
var _dock_cd: float = 0.0
var _shop_open: bool = false        ## Pause drift while the menu is up
var _sprite: Sprite2D = null
var _time: float = 0.0
## The beacon over the station ("SHOP: TOUCH TO ENTER"); kept under its old name, _open_shop frees it.
var _label: Control = null
var _beacon_base_y: float = 0.0


func _ready() -> void:
	_viewport_size = get_viewport_rect().size
	add_to_group(&"starbases")
	# Friendly group: Player checks this in _on_area_entered to open the shop
	# without taking damage. Bullets and enemies do NOT touch this group, so the
	# Starbase is effectively invulnerable.
	z_index = 4
	_build_sprite()
	_build_collision()
	_build_floating_label()
	area_entered.connect(_on_area_entered)


func _build_sprite() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEX_STARBASE
	var s: float = visual_size / float(TEX_STARBASE.get_width())
	_sprite.scale = Vector2(s, s)
	add_child(_sprite)


func _build_collision() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(visual_size * 0.85, visual_size * 0.75)
	shape.shape = rect
	add_child(shape)


## Beacon over the station: a friendly green-edged sign with a star, "SHOP: TOUCH TO ENTER", and an arrow down to
## the station, so the first starbase reads as a good thing to fly into (quality pass 27/11, kit tokens). It
## stays inside the screen when the station drifts near an edge. Display only.
func _build_floating_label() -> void:
	var sign := Control.new()
	sign.name = "Beacon"
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := SbKit.panel("panel")
	panel.name = "BeaconPanel"
	var st := SbKit.panel_style("panel")
	st.border_color = SbTheme.GOOD
	st.set_content_margin_all(SbTheme.SPACE_S)
	st.content_margin_left = SbTheme.SPACE_M
	st.content_margin_right = SbTheme.SPACE_M
	panel.add_theme_stylebox_override(&"panel", st)
	sign.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", SbTheme.SPACE_XS)
	panel.add_child(row)
	row.add_child(SbKit.icon("star", 40.0))
	var text := tr("★ SHOP — TOUCH TO ENTER ★").replace("★", "").replace(" — ", ": ").strip_edges()
	var l := SbKit.label(text, SbTheme.BODY, SbTheme.TEXT, "center", "para")
	l.name = "BeaconText"
	l.add_theme_font_override(&"font", SbTheme.strong_font())
	var one_line: float = SbTheme.strong_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SbTheme.BODY).x + SbTheme.TEXT_OUTLINE + 4.0
	var room: float = minf(_viewport_size.x, 816.0) - 2.0 * SbTheme.SPACE_M - 2.0 * SbTheme.SPACE_M - 48.0
	l.custom_minimum_size.x = minf(one_line, room)
	row.add_child(l)
	var arrow := _BeaconArrow.new()
	arrow.name = "BeaconArrow"
	sign.add_child(arrow)
	add_child(sign)
	_label = sign
	panel.size = panel.get_combined_minimum_size()
	panel.position = Vector2(-panel.size.x * 0.5, 0.0)
	arrow.size = Vector2(56, 40)
	arrow.position = Vector2(-28.0, panel.size.y + 2.0)
	_beacon_base_y = -visual_size * 0.5 - panel.size.y - 52.0
	sign.position = Vector2(0.0, _beacon_base_y)
	SbKit.pop_in(panel, 0.15, 0.6, SbTheme.POP_SEC)


## Keeps the beacon inside the screen (the station itself may sit near an edge).
func _place_beacon() -> void:
	if _label == null or not is_instance_valid(_label):
		return
	var panel := _label.get_node_or_null(^"BeaconPanel") as Control
	if panel == null:
		return
	var half: float = panel.size.x * 0.5
	var lo: float = SbTheme.SPACE_S + half
	var hi: float = _viewport_size.x - SbTheme.SPACE_S - half
	var gx: float = global_position.x
	var want: float = clampf(gx, lo, maxf(lo, hi))
	panel.position.x = want - gx - half
	var bob: float = sin(_time * 3.0) * 6.0 * SbKit.motion_scale()
	_label.position.y = _beacon_base_y + bob
	# Clarity pass 27/11: while the station comes in from the top, the sign waits under the HUD (coins,
	# hearts, score) instead of sliding over it.
	var min_y: float = ScorePopup.hud_bottom + SbTheme.SPACE_S - global_position.y
	if _label.position.y < min_y:
		_label.position.y = min_y


## The little arrow from the beacon down to the station.
class _BeaconArrow extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var tri := PackedVector2Array([Vector2(w * 0.2, 0), Vector2(w * 0.8, 0), Vector2(w * 0.5, h)])
		draw_colored_polygon(tri, SbTheme.GOOD)
		var ring := tri.duplicate()
		ring.append(tri[0])
		draw_polyline(ring, SbTheme.OUTLINE, 4.0, true)


func _process(delta: float) -> void:
	_time += delta
	# Drift downward unless the shop is open (then it hovers in place)
	_dock_cd = maxf(0.0, _dock_cd - delta)
	if not _shop_open and not net_puppet:
		position.y += drift_speed * delta
	# Gentle horizontal sway; the beacon bobs (no motion with reduce-motion) and stays on screen
	if _sprite != null:
		_sprite.position.x = sin(_time * 1.2) * 6.0 * SbKit.motion_scale()
	if _label != null and not _used:
		_place_beacon()
	# Despawn after fully scrolling off
	if position.y > _viewport_size.y + visual_size and not net_puppet:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _used:
		return
	if not area.is_in_group(&"player"):
		return
	if net_id > 0 and Net.is_client():
		if _dock_cd <= 0.0:
			_dock_cd = 1.5   # ask again if the server did not take it
			Net.send(0, [Net.M.DOCK, net_id])
		return
	_used = true
	_open_shop(area)


func _open_shop(player: Node) -> void:
	_shop_open = true
	if _label != null:
		_label.queue_free()
		_label = null
	# Pause the world while the shop is up — feels like a true menu beat.
	get_tree().paused = true
	var shop: CanvasLayer = StarbaseShopScript.new()
	shop.player_ref = player
	shop.process_mode = Node.PROCESS_MODE_ALWAYS
	shop.closed.connect(_on_shop_closed)
	get_tree().root.add_child(shop)


func _on_shop_closed() -> void:
	# Playtest 9/11: leaving the shop dropped the player straight back into
	# the fight. The game now stays frozen behind the same GET READY 3-2-1
	# countdown CONTINUE uses, and Main unpauses when it ends. Without a
	# Main scene (tool scenes) it just resumes.
	var main: Node = get_tree().current_scene
	if main != null and main.has_method("begin_resume_countdown"):
		main.begin_resume_countdown()
	else:
		get_tree().paused = false
	_farewell()


## CO-OP: the server opened the shop at this station.
func net_shop_opened() -> void:
	_used = true
	_shop_open = true
	if _label != null:
		_label.queue_free()
		_label = null


## "SAFE TRAVELS", then the used station shrinks, fades and frees itself.
func _farewell() -> void:
	_shop_open = false
	# A friendly "thanks for shopping" word that fades with the station
	var bye := SbKit.label(tr("SAFE TRAVELS"), SbTheme.BODY, SbTheme.GOOD, "center", "line")
	bye.name = "Farewell"
	bye.add_theme_font_override(&"font", SbTheme.strong_font())
	bye.autowrap_mode = TextServer.AUTOWRAP_OFF
	bye.size = bye.get_combined_minimum_size()
	bye.position = Vector2(-bye.size.x * 0.5, -visual_size * 0.5 - bye.size.y - SbTheme.SPACE_S)
	add_child(bye)
	# 6/11: the used station no longer lingers on screen. It shrinks and
	# fades out (warping away) right after the shop closes, then frees.
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.9).set_delay(0.5)
	if _sprite != null:
		tw.tween_property(_sprite, "scale", _sprite.scale * 0.35, 0.9).set_delay(0.5) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
