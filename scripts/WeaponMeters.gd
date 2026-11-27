extends Node2D
class_name WeaponMeters
## HUD weapon chips (27/11 screen pass, Q-001): one chip per gun, in a row, in
## the HUD's left column. Each chip shows the SAME drawn weapon picture and the
## SAME colour as its wedge on the fire wheel, the gun's power level as a
## number (digits read the same in all 20 languages) and a fill bar toward the
## top level. The gun the ship is using now has a bright frame.
## Polls the player each frame and only draws: never changes state.

# Mirrors Player.WeaponType — kept locally so we don't drag a Player.gd
# preload through the HUD. Order MUST match Player.WeaponType.
const PHASER: int = 0
const BEAM: int = 1
const MISSILE: int = 2

const CHIP_W: float = 76.0
const CHIP_H: float = 64.0
const CHIP_GAP: float = 8.0
const ICON_R: float = 15.0
const BAR_H: float = 8.0

var _player: Node = null
var _levels: Array = [-1, -1, -1]
var _active: int = -1
var _max: int = 0


## Size of the whole row (the HUD reserves it).
static func block_size() -> Vector2:
	return Vector2(CHIP_W * 3.0 + CHIP_GAP * 2.0, CHIP_H)


## One chip box, reused for all three chips (each draw copies it at once).
var _sb: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	set_process(true)


func _process(_delta: float) -> void:
	# Resolve the player lazily — Main spawns it during _ready, but we may
	# be added before that finishes.
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
	if _player == null or not "weapon_levels" in _player:
		return
	var lv: Dictionary = _player.weapon_levels
	var now: Array = [int(lv.get(PHASER, 1)), int(lv.get(BEAM, 1)), int(lv.get(MISSILE, 1))]
	var act: int = int(_player.weapon_type) if "weapon_type" in _player else 0
	var mx: int = int(_player.max_power_level) if "max_power_level" in _player else 20
	if now != _levels or act != _active or mx != _max:
		_levels = now
		_active = act
		_max = mx
		queue_redraw()


func _draw() -> void:
	if _levels[0] < 0:
		return
	var font: Font = SbTheme.strong_font()
	for i in 3:
		var x: float = float(i) * (CHIP_W + CHIP_GAP)
		var col: Color = MobileFireWheel.COLORS[i]
		var active: bool = i == _active
		var r := Rect2(x, 0.0, CHIP_W, CHIP_H)
		var sb := _sb
		sb.bg_color = Color(SbTheme.PANEL, 0.82) if active else Color(SbTheme.BG, 0.70)
		sb.set_corner_radius_all(14)
		sb.set_border_width_all(SbTheme.OUTLINE_W if active else 2)
		sb.border_color = col if active else Color(col, 0.55)
		draw_style_box(sb, r)
		# Weapon picture (same as the wheel wedge) on the left, level on the right.
		MobileFireWheel.draw_weapon_icon(self, i, Vector2(x + 22.0, CHIP_H * 0.42), ICON_R, col)
		var txt: String = str(_levels[i])
		var px: int = SbTheme.SMALL
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var tp := Vector2(x + CHIP_W - 10.0 - tw, CHIP_H * 0.42 + font.get_ascent(px) * 0.5 - 2.0)
		draw_string_outline(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, SbTheme.OUTLINE)
		draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SbTheme.TEXT if active else Color(SbTheme.TEXT, 0.85))
		# Fill toward the top level along the bottom.
		var bar := Rect2(x + 8.0, CHIP_H - BAR_H - 7.0, CHIP_W - 16.0, BAR_H)
		draw_rect(bar, Color(SbTheme.OUTLINE, 0.9))
		var pct: float = clampf(float(_levels[i]) / float(maxi(1, _max)), 0.0, 1.0)
		if pct > 0.0:
			draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2.0) * pct, bar.size.y - 2.0)), col)
