extends Node2D
## Top-down terrain, collision, and independently animated scenery.

const Art = preload("res://scripts/anime_art.gd")
const VisualArt = preload("res://scripts/visual_art.gd")
const SoilShader = preload("res://shaders/terrain_material.gdshader")
const WaterShader = preload("res://shaders/river_material.gdshader")
const GradeShader = preload("res://shaders/world_grade.gdshader")
const SIZE := Vector2(2304, 1460)
const ROOM := Vector2(1152, 768)
const WALK_AREA := Rect2(84, 120, 2136, 1240)
const ENTRY := Vector2(310, 855)
const STARTER := Vector2(399, 846)
const CROSSING := Vector2(1280, 824)
const SECTIONS := [0, 1, 1, 2, 3, 4, 5, 5]
const TREE := [0, 1, 1, 1, 1, 1]
const ATMOSPHERE := [
	[Color("#dfd49a"), Color("#fff2d2"), 0.22, 0.20, Color("#e4f1da")],
	[Color("#84b6a3"), Color("#c2f2d5"), 0.24, 0.12, Color("#c2dace")],
	[Color("#d69266"), Color("#f6bd94"), 0.19, 0.08, Color("#f0c8a5")],
	[Color("#8dcfce"), Color("#c8f3ef"), 0.21, 0.14, Color("#c9e4e5")],
	[Color("#aecbdf"), Color("#d6ecff"), 0.22, 0.09, Color("#c4dcee")],
	[Color("#9ca6cc"), Color("#c9c8f8"), 0.19, 0.13, Color("#bbc3e2")],
]
const PALETTES := [
	["#426e49", "#617c48", "#b49a63", "#295f60", "#70cda9", "#f4eab2"],
	["#264e48", "#457557", "#859279", "#204a5e", "#66c5be", "#bce28d"],
	["#655142", "#94583e", "#cb9972", "#722d2b", "#ffa75a", "#ffd08a"],
	["#496c66", "#779878", "#c3b889", "#2c6c81", "#a6ebd7", "#e3f2dc"],
	["#759cb4", "#a4c0d2", "#c9dde0", "#426e9a", "#c7edff", "#e0fbff"],
	["#4a465e", "#6c647b", "#a28d9c", "#493e74", "#b295f5", "#d3bafc"],
]
const LOCATIONS := [
	[Vector2(668,708), Vector2(940,1095), Vector2(1660,503), Vector2(2050,805)],
	[Vector2(642,580), Vector2(923,1090), Vector2(1814,473), Vector2(2080,782)],
	[Vector2(598,990), Vector2(988,544), Vector2(1791,1115), Vector2(2060,794)],
	[Vector2(752,1000), Vector2(964,505), Vector2(1630,1140), Vector2(2150,885)],
	[Vector2(679,670), Vector2(1016,1150), Vector2(1780,485), Vector2(2100,855)],
	[Vector2(560,610), Vector2(900,1144), Vector2(1900,506), Vector2(2090,923)],
	[Vector2(736,660), Vector2(968,1083), Vector2(1710,448), Vector2(2152,805)],
	[Vector2(683,1105), Vector2(897,490), Vector2(1774,1152), Vector2(2120,865)],
]
const GROVES := [
	Vector2(155,634), Vector2(438,780), Vector2(488,989), Vector2(269,1086),
	Vector2(661,904), Vector2(804,936), Vector2(1042,694), Vector2(1015,1000),
	Vector2(1512,650), Vector2(1640,946), Vector2(1760,675), Vector2(1880,958),
	Vector2(2064,664), Vector2(2080,1116), Vector2(2240,778),
]

const Wind = preload("res://scripts/wind.gd")
var runner: Node2D
var companion: Node2D
var ground_fx := Wind.new()
var leaves := Wind.new()

func on_deck(at: Vector2) -> bool:
	return field_mode and absf(at.y-CROSSING.y) <= 58 and absf(at.x-CROSSING.x) < 143

func footfall(at: Vector2, heading: Vector2, wood: bool, stone: bool) -> void:
	ground_fx.marks.append({"at":at,"heading":heading,"wood":wood,"rock":stone,"life":1.0})

var scenery := Node2D.new()
var air := MotionLayer.new()
var props: Array[Texture2D] = []
var ground: Array[Texture2D] = []
var rng := RandomNumberGenerator.new()
var layout: Array[Vector2] = []
var trails: Array[PackedVector2Array] = []
var blockers: Array[Rect2] = []
var decorations: Array[Dictionary] = []
var field_mode := false
var haven := false
var biome := 0
var palette: PackedColorArray
var materials: Array[Texture2D] = []
var background: Texture2D
var soil := Polygon2D.new()
var water := Polygon2D.new()
var bridge := Sprite2D.new()
var ambient := CanvasModulate.new()
var soil_material := ShaderMaterial.new()
var water_material := ShaderMaterial.new()
var grade_material := ShaderMaterial.new()

func _ready() -> void:
	z_index = -4
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	soil_material.shader = SoilShader
	soil.material = soil_material
	soil.z_as_relative = false
	soil.z_index = -6
	add_child(soil)
	water_material.shader = WaterShader
	water.material = water_material
	water.z_as_relative = false
	water.z_index = -3
	add_child(water)
	bridge.z_as_relative = false
	bridge.z_index = -2
	add_child(bridge)
	add_child(ambient)
	var grade := CanvasLayer.new()
	grade.layer = 1
	add_child(grade)
	var full_view := ColorRect.new()
	full_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade_material.shader = GradeShader
	full_view.material = grade_material
	grade.add_child(full_view)
	full_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scenery.y_sort_enabled = true
	scenery.name = "Scenery"
	add_child(air)
	air.z_as_relative = false
	air.z_index = 2
	air.terrain = self
	leaves.canopy = true
	for fx in [ground_fx, leaves]:
		fx.z_as_relative = false
		fx.z_index = 3 if fx == leaves else -1
		fx.terrain = self
		add_child(fx)

func attach_to(depth_sort: Node2D) -> void:
	if scenery.get_parent() == null:
		depth_sort.add_child(scenery)

func _reset(chapter: int, is_field: bool, is_haven: bool = false) -> void:
	field_mode = is_field
	haven = is_haven
	biome = SECTIONS[chapter]
	palette = PackedColorArray()
	for swatch in PALETTES[biome]:
		palette.append(Color(swatch))
	rng.seed = chapter * 103 + (314 if is_field else 521)
	props = VisualArt.objects()
	ground = VisualArt.material_tiles("terrain", 3, 2)
	materials = VisualArt.material_tiles("surfaces", 2, 2)
	background = VisualArt.arena(biome, haven) if not field_mode else null
	_configure_materials()
	trails.clear()
	blockers.clear()
	decorations.clear()
	for child in scenery.get_children():
		scenery.remove_child(child)
		child.queue_free()
	ground_fx.marks.clear()
	air.clock = 0.0
	show()
	scenery.show()

func _configure_materials() -> void:
	var dims := SIZE if field_mode else ROOM
	soil.polygon = PackedVector2Array([Vector2.ZERO, Vector2(dims.x, 0.0), dims, Vector2(0.0, dims.y)])
	soil.visible = background == null and ground.size() > biome
	if soil.visible:
		soil_material.set_shader_parameter("ground_map", ground[biome])
		soil_material.set_shader_parameter("undertone", palette[0].lightened(0.22))
	var air_settings: Array = ATMOSPHERE[biome]
	ambient.color = air_settings[4]
	grade_material.set_shader_parameter("air", air_settings[0])
	grade_material.set_shader_parameter("warmth", air_settings[1])
	grade_material.set_shader_parameter("haze", air_settings[2])
	grade_material.set_shader_parameter("rays", air_settings[3])
	water.visible = field_mode and materials.size() > 2
	if water.visible:
		water.polygon = _channel_polygon(85.0)
		water_material.set_shader_parameter("streambed", materials[2])
		water_material.set_shader_parameter("deep_color", palette[3].darkened(0.31))
		water_material.set_shader_parameter("shallow_color", palette[4])
		water_material.set_shader_parameter("speed", 0.52 if biome == 2 else 1.0)
	bridge.texture = VisualArt.bridge_sprite()
	bridge.visible = field_mode and bridge.texture != null
	if bridge.visible:
		bridge.position = CROSSING + Vector2(0, -6)
		bridge.scale = Vector2(296, 128) / bridge.texture.get_size()

func configure_trail(chapter: int) -> void:
	_reset(chapter, true)
	layout.assign(LOCATIONS[chapter])
	var junction := Vector2(1024, 822)
	var eastern := Vector2(1545, 827)
	trails.append(_path([ENTRY - Vector2(210, 20), ENTRY, Vector2(470, 825), layout[0], junction, CROSSING, eastern, Vector2(1812, 819), layout[3], Vector2(2250, 817)]))
	trails.append(_path([junction, Vector2(1009, layout[1].y), layout[1], layout[1] + Vector2(-180, 52)]))
	trails.append(_path([eastern, Vector2(1580, layout[2].y), layout[2], layout[2] + Vector2(190, -14)]))
	for point in GROVES:
		var at: Vector2 = point + Vector2(rng.randf_range(-23, 23), rng.randf_range(-28, 28))
		_place_landmark(at, _tree_kind(), rng.randf_range(159, 234))
	for band in [Vector2(90, 448), Vector2(1192, 1400)]:
		for i in range(31):
			var at := Vector2(rng.randf_range(90, SIZE.x - 76), rng.randf_range(band.x, band.y))
			_place_landmark(at, _tree_kind(), rng.randf_range(115, 207))
	for i in range(32):
		var at := Vector2(rng.randf_range(110, SIZE.x - 108), rng.randf_range(360, 1220))
		_place_landmark(at, 5 if biome in [2, 4, 5] else 3, rng.randf_range(47, 98))
	_add_prop(layout[3] + Vector2(56, -38), 4, 104, true)
	_add_prop(CROSSING + Vector2(-121, 59), 4, 82, true)
	_add_prop(CROSSING + Vector2(122, -58), 4, 91, true)
	_seed_ground(320, SIZE)
	_place_undergrowth()
	for path in trails:
		for i in range(2,path.size()-1,3):
			var side := path[i].direction_to(path[i+1]).orthogonal()
			var at := path[i] + side * rng.randf_range(32,70) * (1 if rng.randf()>0.5 else -1)
			if not _in_channel(at,54) and biome in [0,1,3,4]:
				_add_prop(at, 9 if biome in [0,3] else 6, rng.randf_range(24,50),false)
	if bridge.visible:
		var rail := Sprite2D.new()
		rail.texture = bridge.texture
		rail.region_enabled = true
		var size := bridge.texture.get_size()
		rail.region_rect = Rect2(0,size.y*0.81,size.x,size.y*0.19)
		rail.scale = bridge.scale
		rail.position = bridge.position + Vector2(0, 128*0.405)
		rail.z_index = 1
		scenery.add_child(rail)
	queue_redraw()

func configure_room(chapter: int, sanctuary: bool = false, cover := Vector2.ZERO) -> void:
	_reset(chapter, false, sanctuary)
	if background != null:
		for at in [Vector2(144, 428), Vector2(988, 398), Vector2(255, 647), Vector2(956, 645)]:
			_add_prop(at, 4 if biome in [0, 1, 3, 5] else 5, 66, false)
		if cover != Vector2.ZERO:
			_add_prop(cover + Vector2(0, 13), 3 if biome < 4 else 5, 58, false)
		queue_redraw()
		return
	_seed_ground(175, ROOM)
	var scenery_points: Array[Vector2] = []
	if sanctuary:
		scenery_points.assign([Vector2(63,305), Vector2(157,265), Vector2(231,314), Vector2(329,243), Vector2(390,277), Vector2(758,275), Vector2(826,251), Vector2(941,299), Vector2(1060,269), Vector2(1127,320)])
	elif biome == 4:
		scenery_points.assign([Vector2(54,290), Vector2(184,242), Vector2(292,322), Vector2(499,234), Vector2(631,223), Vector2(820,285), Vector2(972,268), Vector2(1082,332)])
	elif biome == 5:
		scenery_points.assign([Vector2(75,263), Vector2(138,360), Vector2(305,244), Vector2(366,315), Vector2(524,248), Vector2(664,278), Vector2(799,255), Vector2(897,361), Vector2(1025,257), Vector2(1105,302)])
	else:
		for i in range(11):
			scenery_points.append(Vector2(32.0 + i * 105.0, 247.0 + 56.0 * sin(i * 1.46 + biome)))
	for i in scenery_points.size():
		var kind := 5 if (biome == 4 or biome == 5) and i % 3 != 0 else _tree_kind()
		_add_prop(scenery_points[i], kind, rng.randf_range(114, 189), false)
	var sides := [Vector2(89, 421), Vector2(1104, 399), Vector2(103, 584), Vector2(1074, 631)]
	if biome == 5 and not sanctuary:
		sides = [Vector2(124, 476), Vector2(1011, 425), Vector2(86, 676), Vector2(904, 649)]
	for at in sides:
		_add_prop(at, 5 if biome in [2, 4, 5] else 3, 82, false)
	for at in [Vector2(170, 460), Vector2(995, 428), Vector2(259, 648), Vector2(934, 635)]:
		if biome != 5 or sanctuary: _add_prop(at, 4, 70, false)
	if cover != Vector2.ZERO:
		_add_prop(cover + Vector2(0, 16), 3, 67, false)
	queue_redraw()

func add_story_relay(at: Vector2) -> void:
	_add_prop(at, 5, 87.0, false)

func _tree_kind() -> int:
	if biome == 0:
		return 2 if rng.randf() < 0.23 else 0
	if biome == 2:
		return 2 if rng.randf() < 0.43 else _available_kind(8, 3)
	if biome == 4:
		return _available_kind(10, 1) if rng.randf() < 0.73 else 5
	if biome == 5:
		return _available_kind(11, 5) if rng.randf() < 0.60 else 5
	return TREE[biome]

func _available_kind(detail: int, fallback: int) -> int:
	return detail if props.size() > detail else fallback

func _place_undergrowth() -> void:
	if props.size() < 12:
		return
	for i in range(63):
		var at := Vector2(rng.randf_range(92.0, SIZE.x - 92.0), rng.randf_range(169.0, SIZE.y - 74.0))
		if _in_channel(at, 33.0):
			continue
		var route_distance := 150.0
		for path in trails:
			for segment in range(1, path.size(), 2):
				var closest := Geometry2D.get_closest_point_to_segment(at, path[segment - 1], path[segment])
				route_distance = minf(route_distance, closest.distance_to(at))
		if route_distance < 58.0:
			continue
		var kind: int = [6, 6, 8, 9, 9, 7][biome]
		_add_prop(at, kind, rng.randf_range(22.0, 61.0), false)

func _place_landmark(at: Vector2, kind: int, height: float) -> void:
	if _in_channel(at, 18) or at.distance_to(ENTRY) < 113:
		return
	for path in trails:
		for i in range(1, path.size()):
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, path[i - 1], path[i])) < 97.0:
				return
	for area in blockers:
		if area.grow(28.0).has_point(at):
			return
	_add_prop(at, kind, height, true)

func _add_prop(at: Vector2, kind: int, height: float, solid: bool) -> void:
	if solid:
		var radius := Vector2(height * (0.13 if kind < 3 else 0.34), height * 0.105)
		blockers.append(Rect2(at - radius - Vector2(8, 8), radius * 2.0 + Vector2(16, 16)))
	var prop := MovingProp.new()
	prop.terrain = self
	prop.position = at
	prop.height = height
	prop.kind = kind
	prop.night = biome != 0
	prop.color = palette[4] if kind == 5 else palette[0].darkened(0.34)
	prop.wave = rng.randf() * TAU
	prop.picture = props[kind] if props.size() > kind else null
	scenery.add_child(prop)

func _seed_ground(count: int, dimensions: Vector2) -> void:
	for i in range(count):
		var at := Vector2(rng.randf_range(16.0, dimensions.x - 16.0), rng.randf_range(125, dimensions.y - 15.0))
		if field_mode and _in_channel(at, 0.0):
			continue
		decorations.append({"at":at, "size":rng.randf_range(2.0, 5.5), "color":palette[1].lightened(rng.randf_range(0.04, 0.29)), "flower":i % 12 == 0})

func _path(points: Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	for i in points.size():
		var from: Vector2 = points[maxi(0, i - 1)]
		var to: Vector2 = points[mini(i + 1, points.size() - 1)]
		var handle := (to - from) * 0.13
		curve.add_point(points[i], -handle, handle)
	curve.bake_interval = 16
	return curve.get_baked_points()

func river_center(y: float) -> float:
	return 1280.0 + 31.0 * sin((y - CROSSING.y) * 0.006) + 11.0 * sin((y - CROSSING.y) * 0.016)

func _in_channel(at: Vector2, padding: float = 8.0) -> bool:
	return absf(at.x - river_center(at.y)) < 86.0 + padding

func can_walk(at: Vector2) -> bool:
	if not WALK_AREA.has_point(at):
		return false
	if absf(at.y - CROSSING.y) > 57.0 and _in_channel(at):
		return false
	for area in blockers:
		if area.has_point(at):
			return false
	return true

func resolve_motion(from: Vector2, to: Vector2) -> Vector2:
	var remaining := to - from
	var steps := maxi(1, ceili(remaining.length() / 12.0))
	var stride := remaining / steps
	var at := from
	for i in range(steps):
		var next := at + stride
		if can_walk(next):
			at = next
			continue
		var along_x := Vector2(at.x + stride.x, at.y)
		if can_walk(along_x):
			at = along_x
		var along_y := Vector2(at.x, at.y + stride.y)
		if can_walk(along_y):
			at = along_y
	return at

func return_approach(site: int) -> Vector2:
	var marker: Vector2 = layout[site]
	for offset in [Vector2(-96, 16), Vector2(0, 95), Vector2(96, 0), Vector2(0, -95)]:
		if can_walk(marker + offset):
			return marker + offset
	return marker

func _channel_polygon(half_width: float) -> PackedVector2Array:
	var edge := PackedVector2Array()
	for y in range(0, 1481, 20):
		edge.append(Vector2(river_center(y) - half_width, y))
	for y in range(1480, -1, -20):
		edge.append(Vector2(river_center(y) + half_width, y))
	return edge

func _draw() -> void:
	if palette.is_empty():
		return
	var dimensions := SIZE if field_mode else ROOM
	if background != null:
		draw_texture_rect(background, Rect2(Vector2.ZERO, ROOM), false)
		return
	if not soil.visible:
		draw_rect(Rect2(Vector2.ZERO, dimensions), palette[0])
	for spot in decorations:
		var at: Vector2 = spot.at
		var size: float = spot.size
		if spot.flower:
			for offset in [Vector2(-5, 0), Vector2(2, -4), Vector2(6, 2)]:
				draw_circle(at + offset, size * 0.49, Color(palette[5], 0.71), true, -1, true)
		else:
			draw_line(at, at + Vector2(-2.0, -size), Color(spot.color, 0.55), 1.5, true)
	if not field_mode:
		_draw_court()
		return
	if materials.size() >= 2:
		var slate := biome in [1, 4, 5]
		var blended := Color("#fdfeff") if slate else palette[2].lightened(0.28)
		_draw_material_trails(materials[1 if slate else 0], blended)
	else:
		_draw_trail_width(84.0, palette[2])
	for path in trails:
		for i in range(0, path.size(), 3):
			var at := path[i] + Vector2(7 * cos(i), sin(i * 2.0) * 23)
			draw_set_transform(at, float(i) * 3.45, Vector2(1.0, 0.58))
			draw_circle(Vector2(1, 2), 1.8 + i % 3, Color(0.05, 0.09, 0.09, 0.45), true, -1, true)
			draw_circle(Vector2.ZERO, 1.6 + i % 3, Color(palette[2].darkened(0.17), 0.58), true, -1, true)
			draw_set_transform(Vector2.ZERO)
	_draw_shore()
	if not water.visible:
		draw_colored_polygon(_channel_polygon(80), palette[3])
	if not bridge.visible:
		_draw_bridge()
	for i in [1, 2]:
		_draw_den(layout[i])

func _draw_material_trails(tile: Texture2D, tint: Color) -> void:
	for path in trails:
		var edges: Array[PackedVector2Array] = []
		for i in path.size():
			var endcap := minf(float(i), float(path.size() - i - 1))
			var width := (56.0 + 5.0 * sin(i * 1.77) + 7.0 * sin(i * 0.58)) * lerpf(0.23, 1.0, clampf(endcap / 3.1, 0.0, 1.0))
			var delta := path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]
			edges.append(PackedVector2Array([-1.0, -0.62, 0.62, 1.0].map(
				func(offset: float) -> Vector2: return path[i] + delta.normalized().orthogonal() * offset * width)))
		for i in range(1, edges.size()):
			for band in range(3):
				var quad := PackedVector2Array([edges[i - 1][band], edges[i - 1][band + 1], edges[i][band + 1], edges[i][band]])
				var a := Color(tint, 0.0 if band == 0 else 0.96)
				var b := Color(tint, 0.0 if band == 2 else 0.96)
				_draw_textured_polygon(quad, PackedColorArray([a, b, b, a]), tile, 282.0)

func _draw_textured_polygon(points: PackedVector2Array, colors: PackedColorArray, tile: Texture2D, scale: float) -> void:
	for index in [1, 2]:
		var triangle := PackedVector2Array([points[0], points[index], points[index + 1]])
		var signed_area := (triangle[1] - triangle[0]).cross(triangle[2] - triangle[0])
		if absf(signed_area) < 0.07:
			continue
		var uvs := PackedVector2Array()
		for at in triangle:
			uvs.append(at / scale)
		var tones := PackedColorArray([colors[0], colors[index], colors[index + 1]])
		draw_primitive(triangle, tones, uvs, tile)

func _draw_shore() -> void:
	draw_colored_polygon(_channel_polygon(85.0), palette[3].darkened(0.35))
	var shade := VisualArt.shadow_texture()
	for y in range(18, int(SIZE.y), 39):
		if absf(y - CROSSING.y) < 73.0:
			continue
		for side in [-1, 1]:
			var x: float = river_center(y) + float(side) * (91.0 + sin(y * 1.1) * 5.0)
			var at := Vector2(x, y)
			draw_texture_rect(shade, Rect2(at - Vector2(27, 13), Vector2(54, 26)), false, Color(0.08, 0.10, 0.11, 0.40))

func _draw_trail_width(width: float, color: Color) -> void:
	for path in trails:
		draw_polyline(path, color, width, true)
		draw_circle(path[0], width * 0.5, color, true, -1, true)
		draw_circle(path[path.size() - 1], width * 0.5, color, true, -1, true)

func _draw_bridge() -> void:
	var deck := Rect2(CROSSING - Vector2(136, 53), Vector2(272, 106))
	var plank := Color("#c68a55") if biome < 3 else Color("#a98579")
	draw_rect(Rect2(deck.position + Vector2(0, 13), deck.size), Color(0.05, 0.12, 0.17, 0.6))
	draw_rect(deck, Color("#553e3b"))
	for i in range(16):
		var at := deck.position + Vector2(i * 17 + 1, 3)
		draw_rect(Rect2(at, Vector2(15.5, 100)), plank.lightened((i % 4 - 2) * 0.04))
		draw_line(at + Vector2(3, 12), at + Vector2(3, 88), Color("#845940"), 1.5, true)
	for side in [-1, 1]:
		var beam := CROSSING + Vector2(-134, side * 53)
		draw_line(beam, beam + Vector2(268, 0), Color("#503d36"), 7, true)
		for x in range(0, 269, 67):
			draw_line(beam + Vector2(x, 2), beam + Vector2(x, -13), Color("#e4ae63"), 5, true)

func _draw_den(at: Vector2) -> void:
	draw_set_transform(at + Vector2(0, -6), 0.0, Vector2(1.0, 0.56))
	draw_texture_rect(VisualArt.shadow_texture(), Rect2(Vector2(-43, -39), Vector2(86, 78)), false, Color(0.08, 0.11, 0.11, 0.74))
	for i in range(9):
		var shift := Vector2.from_angle(i * 0.71 + 0.63) * (28 + i % 4 * 3)
		draw_circle(shift, 2.0 + i % 3, palette[1].darkened(0.28), true, -1, true)
	draw_set_transform(Vector2.ZERO)

func _draw_court() -> void:
	var center := Vector2(575, 503)
	var panels := [11, 8, 4, 6, 7, 6]
	var side_count: int = panels[biome]
	var slab := PackedVector2Array()
	for i in side_count:
		var angle := (float(i) + 0.5) * TAU / side_count
		var edge := Vector2(cos(angle) * 473, sin(angle) * 223)
		slab.append(center + edge)
	draw_colored_polygon(slab, Color(palette[2].darkened(0.24), 0.78))
	var rim := slab.duplicate()
	rim.append(slab[0])
	draw_polyline(rim, Color(palette[5], 0.78), 3, true)
	_draw_court_details(center)
	if haven:
		var fountain := Vector2(579, 320)
		draw_set_transform(fountain, 0, Vector2(1.0, 0.46))
		draw_circle(Vector2.ZERO, 86, palette[2].lightened(0.22), true, -1, true)
		draw_circle(Vector2.ZERO, 71, palette[3].lightened(0.2), true, -1, true)
		draw_arc(Vector2.ZERO, 72, 0, TAU, 48, palette[5], 2, true)
		draw_set_transform(Vector2.ZERO)

func _draw_court_details(center: Vector2) -> void:
	if haven:
		for edge in [Vector2(340, 540), Vector2(803, 505)]:
			draw_line(Vector2(579, 329), edge, Color(palette[5], 0.66), 26, true)
		return
	if biome == 4:
		for i in range(11):
			var at := Vector2(176 + i * 77, 445 + sin(i * 3.4) * 113.0)
			var crack := PackedVector2Array([at, at + Vector2(29, -13), at + Vector2(39, -30), at + Vector2(70, -38)])
			draw_polyline(crack, Color(palette[5], 0.68), 2, true)
		return
	if biome == 5:
		for i in range(6):
			var angle := i * TAU / 6
			var ray := Vector2.from_angle(angle)
			var tip := center + Vector2(ray.x * 347.0, ray.y * 157.0)
			draw_line(center + (tip - center) * 0.63, tip, Color(palette[4], 0.68), 6, true)
			draw_set_transform(tip, angle, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -7), Vector2(9, 0), Vector2(-7, 7), Vector2(-13, 0)]), Color(palette[5], 0.8))
			draw_set_transform(Vector2.ZERO)
		return
	for y in range(354, 655, 42):
		for x in range(257, 920, 64):
			var at := Vector2(x + (y % 3) * 9, y)
			var tint := palette[5] if biome == 2 else palette[2]
			if (at - center).length() < 345:
				draw_line(at, at + Vector2(38, 0), Color(tint, 0.26), 2, true)

class MovingProp extends Node2D:
	var terrain
	var bend := 0.0
	var height := 100.0
	var kind := 0
	var wave := 0.0
	var color := Color.SEA_GREEN
	var picture: Texture2D
	var night := false
	var sprite := Sprite2D.new()
	var lantern: PointLight2D

	func _ready() -> void:
		if picture != null:
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sprite.texture = picture
			sprite.centered = false
			sprite.scale = Vector2.ONE * (height / picture.get_height())
			sprite.offset = Vector2(-picture.get_width() * 0.5, -picture.get_height())
			add_child(sprite)
		if kind == 4:
			lantern = PointLight2D.new()
			lantern.texture = VisualArt.light_texture()
			lantern.texture_scale = 1.55 if night else 1.20
			lantern.position = Vector2(height * 0.21, -height * 0.52)
			lantern.color = Color("#ffbc78")
			add_child(lantern)

	func _process(delta: float) -> void:
		wave += delta
		if kind < 3 or kind in [6, 9, 10]:
			var force := 0.0
			var t: float = terrain.air.clock
			var breeze := 0.65 * sin(t*2.3-position.x*0.014-position.y*0.006) + sin(wave*3.1)*0.35
			if terrain.runner and height < 95:
				for actor in [terrain.runner,terrain.companion]:
					if not actor or not actor.visible: continue
					var gap: Vector2 = position - actor.position
					force += signf(gap.x) * (1 - smoothstep(2,44,gap.length())) * 0.84
			bend = lerpf(bend,force,1-exp(-delta*13))
			sprite.rotation = breeze * (0.038 if height > 95 else 0.19) + bend
			sprite.scale.y = height / picture.get_height() * (1-0.28*absf(bend)) if picture else 1.0
		if height > 90 and terrain.runner:
			var offset: Vector2 = terrain.runner.position - position
			var obstructs := offset.y < 0 and offset.y > -height and absf(offset.x)<height*0.39
			modulate.a = move_toward(modulate.a,0.38 if obstructs else 1.0,delta*4.3)
		if lantern != null:
			lantern.energy = (0.82 if night else 0.46) + sin(wave * 5.1) * 0.07 + sin(wave * 10.3) * 0.045
			queue_redraw()

	func _draw() -> void:
		var texture := VisualArt.shadow_texture()
		var length := height * (0.87 if kind < 3 or kind == 10 else 0.52)
		draw_set_transform(Vector2(height * 0.23, height * 0.14), 0.33)
		draw_texture_rect(texture, Rect2(Vector2(-length * 0.5, -height * 0.15), Vector2(length, height * 0.30)), false, Color(0.035, 0.07, 0.095, 0.49))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(texture, Rect2(Vector2(-height * 0.27, -height * 0.09), Vector2(height * 0.54, height * 0.18)), false, Color(0.021, 0.042, 0.051, 0.59))
		if picture == null:
			draw_line(Vector2.ZERO, Vector2(0, -height * 0.68), color.darkened(0.39), height * 0.13, true)
			draw_circle(Vector2(sin(wave) * 3, -height * 0.66), height * 0.32, color, true, -1, true)
		if lantern != null:
			var at := lantern.position
			draw_texture_rect(VisualArt.light_texture(), Rect2(at - Vector2(38, 35), Vector2(76, 70)), false,
				Color(1.0, 0.57, 0.23, 0.23 + sin(wave * 5.0) * 0.05))

class MotionLayer extends Node2D:
	var terrain: Node2D
	var clock := 0.0

	func _process(delta: float) -> void:
		clock += delta
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(terrain) or terrain.palette.is_empty():
			return
		var dimensions := SIZE if terrain.field_mode else ROOM
		var tint: Color = terrain.palette[4]
		if terrain.field_mode and not terrain.water.visible:
			for i in range(23):
				var y := fposmod(i * 51.7 + clock * (39 if terrain.biome == 2 else 65), SIZE.y)
				if absf(y - CROSSING.y) < 63:
					continue
				var x: float = terrain.river_center(y) + sin(float(i) * 19.6) * 57
				var weight := 0.14 + (sin(clock * 2.6 + i) + 1) * 0.17
				draw_line(Vector2(x - 10, y - 4), Vector2(x + 11, y + 3), Color(tint, weight), 1.8, true)
		elif terrain.haven and terrain.background == null:
			for i in range(3):
				var p := fmod(clock * 0.64 + 0.32 * i, 1.0)
				draw_set_transform(Vector2(579, 320), 0, Vector2(1.0, 0.46))
				draw_arc(Vector2.ZERO, 12 + p * 50, 0, TAU, 34, Color(tint, 0.8 * (1.0 - p)), 2, true)
			draw_set_transform(Vector2.ZERO)
		for i in range(38 if terrain.field_mode else 18):
			var at := Vector2(fposmod(83 + i * 123.3 + clock * (18 + i % 3 * 13), dimensions.x),
				fposmod(38 + i * 101.9 + clock * (12 if terrain.biome == 4 else 5), dimensions.y) + sin(clock * 2.0 + i) * 12)
			var alpha := 0.18 + 0.15 * sin(float(i) + clock * 2.2)
			var radius := 0.8 + (i % 3) * 0.42
			draw_circle(at, radius, Color(terrain.palette[5], alpha), true, -1, true)
			if terrain.biome == 2:
				draw_line(at, at + Vector2(-6, 3), Color(terrain.palette[4], alpha * 0.7), 1.2, true)
		if terrain.field_mode and terrain.biome in [0, 1, 3]:
			for i in range(3):
				var t := clock * (0.8 + i * 0.19) + i * 17.0
				var center := Vector2(355 + 382 * i + sin(t) * 97, 741 - i * 103 + cos(t * 1.7) * 53)
				var flap := sin(t * 19.0) * 6.0
				draw_polyline(PackedVector2Array([center + Vector2(-11, flap), center,
					center + Vector2(10, flap - 3)]), Color(terrain.palette[5], 0.78), 2.3, true)
