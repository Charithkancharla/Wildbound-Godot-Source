extends Node2D
## The sprite poses share a ground anchor so switching frames preserves planted feet.

var poses: Array[Texture2D] = []
var visual := Sprite2D.new()
var grounded := true
var hovering := false
var phase := 0.0
var walk_length := 92.0
var walking := false
var direction := 1.0
var strike_time := 0.0
var strike_direction := Vector2.RIGHT
var flash_time := 0.0
var breath_rate := 4.0
var stride_rate := 18.0
var hop_height := 4.0

func configure(textures: Array[Texture2D], height: float) -> void:
	poses = textures
	walk_length = height
	visual.texture = poses[0]
	visual.centered = false
	if visual.get_parent() == null:
		add_child(visual)
	_refresh()

func _process(delta: float) -> void:
	phase += delta * (stride_rate if walking else breath_rate)
	strike_time = maxf(0.0, strike_time - delta)
	flash_time = maxf(0.0, flash_time - delta)
	_refresh()

func _refresh() -> void:
	if poses.is_empty():
		return
	var attack := sin(clampf(strike_time / 0.30, 0.0, 1.0) * PI)
	var frame := 0
	if strike_time > 0 and poses.size() > 1:
		frame = 1
	elif walking and poses.size() > 1:
		frame = int(phase / PI) % 2 if poses.size() == 2 else 1 + int(phase / PI) % (poses.size() - 1)
	var texture: Texture2D = poses[frame]
	visual.texture = texture
	var base_scale := walk_length / float(poses[0].get_height())
	var breath := sin(phase) * (0.024 if walking else 0.019)
	visual.flip_h = direction < 0
	visual.scale = Vector2(base_scale * (1.0 - breath + attack * 0.13), base_scale * (1.0 + breath))
	var jump := (absf(sin(phase)) * hop_height if walking else sin(phase) * 1.4) + attack * 9.0
	if hovering: jump += 10.0 + sin(phase*1.7)*6.0
	visual.position = Vector2(-texture.get_width() * visual.scale.x * 0.5, -texture.get_height() * visual.scale.y - jump)
	visual.position += strike_direction * attack * 31.0
	visual.rotation = direction * (sin(phase) * 0.026 if walking else 0.0) + attack * strike_direction.x * 0.13
	visual.self_modulate = Color(1.0, 0.62, 0.53) if flash_time > 0 else Color.WHITE
	queue_redraw()

func hit(toward: Vector2) -> void:
	strike_direction = toward.normalized()
	if absf(toward.x) > 0.03:
		direction = signf(toward.x)
	strike_time = 0.30

func _draw() -> void:
	if grounded:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.31))
		draw_circle(Vector2.ZERO, walk_length * 0.30, Color(0.07, 0.12, 0.11, 0.34), true, -1.0, true)
