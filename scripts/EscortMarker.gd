extends Node2D
class_name EscortMarker
## 22/11: warning ring where a boss escort is about to appear. After `secs`
## it spawns the enemy (escort = true: no 1.0.1 pace/tough hull) and frees
## itself. Pauses with the tree like everything else in a fight.

var secs: float = 1.0
var enemy_type: int = 0
var _t: float = 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t >= secs:
		var e: Enemy = load("res://scripts/Enemy.gd").new()
		e.type = enemy_type
		e.escort = true
		e.position = position
		get_parent().add_child(e)
		queue_free()


func _draw() -> void:
	var k: float = clampf(_t / maxf(0.01, secs), 0.0, 1.0)
	var r: float = lerpf(64.0, 18.0, k)
	var a: float = 0.35 + 0.5 * absf(sin(_t * 18.0))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(1.0, 0.35, 0.25, a), 4.0)
	draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 24, Color(1.0, 0.8, 0.3, a * 0.8), 2.0)
