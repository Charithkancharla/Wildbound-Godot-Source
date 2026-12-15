extends Node2D
## The sprite poses share a ground anchor so switching frames preserves planted feet.

const VisualArt = preload("res://scripts/visual_art.gd")

const Rig = preload("res://scripts/ranger_rig.gd")
var rig: Rig
var acknowledge := 0.0
var anticipation := 0.0
var left_facing := false
var poses: Array[Texture2D] = []
var directional: Array[Texture2D] = []
var gait: Array[Texture2D] = []
var attacks: Array[Texture2D] = []
var creature_directions: Array[Texture2D] = []
var heading := Vector2.DOWN
var traveled := 0.0
var last_position := Vector2.ZERO
var has_last_position := false
const WALK_SEQUENCE := [1, 2, 3, 2]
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
	strike_time = 0
	anticipation = 0
	acknowledge = 0
	walking = false
	left_facing = textures[0].resource_path.contains("/creatures/") or textures[0].resource_path.ends_with("shroomble.png")
	if textures[0] is AtlasTexture and textures[0].atlas.resource_path.ends_with("ascensions.png"):
		left_facing = textures[0].region.position.x > textures[0].atlas.get_width() / 2
	if rig != null:
		rig.hide()
	visual.show()
	directional.clear()
	gait.clear()
	attacks.clear()
	creature_directions.clear()
	traveled = 0.0
	has_last_position = false
	walk_length = height
	visual.texture = poses[0]
	visual.centered = false
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if visual.get_parent() == null:
		add_child(visual)
	_refresh()

func set_directional(frames: Array[Texture2D], height: float) -> void:
	if frames.size() != 12:
		return
	configure([frames[0]], height)
	directional.assign(frames)
	if rig == null:
		rig = Rig.new()
		rig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(rig)
	rig.show()
	visual.hide()
	rig.advance(0.0, Vector2.ZERO, heading, height)

func set_creature_cycle(frames: Array[Texture2D], height: float, vertical: Array[Texture2D] = []) -> void:
	if frames.size() != 8:
		return
	configure([frames[0]], height)
	attacks.assign(frames.slice(1, 4))
	gait.assign(frames.slice(4, 8))
	if vertical.size() == 8:
		creature_directions.assign(vertical)

func look(motion: Vector2) -> void:
	if motion.length_squared() <= 0.0025:
		return
	heading = motion.normalized()
	if absf(motion.x) > absf(motion.y) * 0.7:
		direction = signf(motion.x)

func _process(delta: float) -> void:
	phase += delta * (stride_rate * 0.52 if walking else breath_rate * 0.78)
	acknowledge = maxf(0, acknowledge - delta)
	var displacement := position - last_position if has_last_position and walking else Vector2.ZERO
	if rig and rig.visible:
		rig.advance(delta, displacement if displacement.length() < 48 else Vector2.ZERO, heading, walk_length)
	if has_last_position and walking:
		var step := position.distance_to(last_position)
		if step < 48.0:
			traveled = fposmod(traveled + step, 5760.0)
	last_position = position
	has_last_position = true
	strike_time = maxf(0.0, strike_time - delta)
	flash_time = maxf(0.0, flash_time - delta)
	_refresh()

func _refresh() -> void:
	if rig and rig.visible:
		queue_redraw()
		return
	if poses.is_empty():
		return
	var attack := sin(clampf(strike_time / 0.30, 0.0, 1.0) * PI)
	var frame := 0
	if strike_time > 0 and poses.size() > 1:
		frame = 1
	elif walking and poses.size() > 1:
		frame = int(phase / PI) % 2 if poses.size() == 2 else 1 + int(phase / PI) % (poses.size() - 1)
	var texture: Texture2D = poses[frame]
	var flip := (direction < 0.0) != left_facing
	if strike_time > 0.0 and not attacks.is_empty():
		texture = attacks[clampi(int((1.0 - strike_time / 0.3) * attacks.size()), 0, attacks.size() - 1)]
	elif not creature_directions.is_empty() and absf(heading.y) > absf(heading.x) * 1.16:
		var offset := 0 if heading.y > 0.0 else 4
		var stride: int = WALK_SEQUENCE[posmod(int(traveled / 15.0), 4)] if walking else 0
		texture = creature_directions[offset + stride]
		flip = false
	elif walking and not gait.is_empty():
		texture = gait[posmod(int(traveled / 15.0), gait.size())]
	visual.texture = texture
	var base_scale := walk_length / float(poses[0].get_height())
	var sheet_animated := not directional.is_empty() or not gait.is_empty()
	var greeting := sin(PI * acknowledge / 0.66)
	var breath := sin(phase) * (0.021 if not walking else 0.008) - anticipation * 0.15 + greeting * 0.059
	visual.flip_h = flip
	visual.scale = Vector2(base_scale * (1.0 - breath + attack * 0.08), base_scale * (1.0 + breath))
	var jump := (0.0 if sheet_animated else absf(sin(phase)) * hop_height if walking else 0.0) + attack * 7.0 + greeting * 6.0
	if hovering:
		jump += 10.0 + sin(phase * 1.7) * 6.0
	var anchor := float(texture.get_meta("ground_x", texture.get_width() * 0.5))
	if flip:
		anchor = texture.get_width() - anchor
	visual.offset = Vector2(-anchor, -texture.get_height())
	visual.position = Vector2(-direction * anticipation * 9.0, -jump)
	visual.position += strike_direction * attack * 27.0
	visual.rotation = attack * strike_direction.x * 0.10 - direction * anticipation * 0.13
	if not sheet_animated and walking:
		visual.rotation += 0.054 * cos(phase)
	elif not walking:
		visual.rotation += sin(phase * 0.55) * 0.018 - direction * greeting * 0.13
	visual.self_modulate = Color(1.0, 0.62, 0.53) if flash_time > 0 else Color.WHITE
	queue_redraw()

func hit(toward: Vector2) -> void:
	look(toward)
	strike_direction = toward.normalized()
	if absf(toward.x) > 0.03:
		direction = signf(toward.x)
	strike_time = 0.30

func _draw() -> void:
	if grounded:
		var shade := VisualArt.shadow_texture()
		var lift := 2.2 if hovering else 1.0
		var area := Vector2(walk_length * 0.83, walk_length * 0.28) * lift
		draw_texture_rect(shade, Rect2(-area * 0.5 + Vector2(8, 4), area), false, Color(0.034, 0.058, 0.089, 0.34 / lift))
		var contact := Vector2(walk_length * 0.49, walk_length * 0.15)
		if not hovering:
			draw_texture_rect(shade, Rect2(-contact * 0.5, contact), false, Color(0.023, 0.036, 0.045, 0.56))
