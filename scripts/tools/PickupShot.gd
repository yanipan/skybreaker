extends Node2D
## Look check (windowed): every pickup type at eight moments of its turn, saved as one PNG.
## Run: godot --path . res://scenes/tools/PickupShot.tscn -- --out=/tmp/pickups.png
## Moving version (a clip to send someone): add --anim=3 and run with
##   godot --path . --write-movie /tmp/pickups.avi --fixed-fps 60 res://scenes/tools/PickupShot.tscn -- --anim=3
## Pickups here do not fall or get collected; nothing is saved.

const TYPES: Array[int] = [
	Pickup.Type.MONEY, Pickup.Type.MONEY, Pickup.Type.MONEY,
	Pickup.Type.POWER_PHASER, Pickup.Type.POWER_BEAM, Pickup.Type.POWER_MISSILE,
	Pickup.Type.HEALTH_SMALL, Pickup.Type.HEALTH_FULL, Pickup.Type.TORPEDO,
	Pickup.Type.LIFE, Pickup.Type.SIDEKICK,
]
const MONEY: Array[int] = [5, 20, 60]


func _ready() -> void:
	var out: String = "user://pickups.png"
	var anim_secs: float = 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--anim="):
			anim_secs = float(a.substr(7))
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.09)
	bg.size = Vector2(900, 1100)
	bg.z_index = -10
	add_child(bg)
	for row in TYPES.size():
		for col in 8:
			var p: Pickup = load("res://scripts/Pickup.gd").new()
			p.type = TYPES[row]
			if row < 3:
				p.money_value = MONEY[row]
			p.fall_speed = 0.0
			p.magnet_radius = 0.0
			p.position = Vector2(70 + col * 105, 60 + row * 95)
			add_child(p)
			if anim_secs > 0.0:
				continue          # let them turn freely, each with its own speed and phase
			p.set_process(false)
			p._spin_phase = 0.0
			p._spin_speed = 1.0
			p._time = float(col) * 0.19
			p.queue_redraw()
	if anim_secs > 0.0:
		await get_tree().create_timer(anim_secs).timeout
		get_tree().quit()
		return
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out)
	print("PickupShot saved ", out, " ", img.get_width(), "x", img.get_height())
	get_tree().quit()
