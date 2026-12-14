extends RefCounted
## Bitmap assets and lighting textures shared by all regions.

const ROOT := "res://art/cinematic/"
const ArenaPaths := [
	"res://art/cinematic/sunmeadow_arena.jpg",
	"res://art/regions/hollow.jpg",
	"res://art/regions/ember.jpg",
	"res://art/regions/tidal.jpg",
	"res://art/cinematic/frostveil_arena.jpg",
	"res://art/cinematic/nexus_arena.jpg",
]
const Art = preload("res://scripts/anime_art.gd")
static var images: Dictionary = {}
static var layers: Dictionary = {}
static var shadow: GradientTexture2D
static var light: GradientTexture2D

static func asset(path: String) -> Texture2D:
	if images.has(path):
		return images[path]
	if not ResourceLoader.exists(path):
		return null
	var texture := load(path) as Texture2D
	images[path] = texture
	return texture

static func material_tiles(name: String, columns: int, rows: int) -> Array[Texture2D]:
	if layers.has(name):
		return layers[name]
	var result: Array[Texture2D] = []
	var texture := asset(ROOT + name + ".png")
	if texture == null:
		return result
	var image := texture.get_image()
	var tile := Vector2i(image.get_width() / columns, image.get_height() / rows)
	for row in rows:
		for column in columns:
			# Remove the atlas gutter and provide a separate, repeatable texture.
			var region := Rect2i(Vector2i(column, row) * tile + Vector2i(7, 7), tile - Vector2i(14, 14))
			var patch := image.get_region(region)
			patch.generate_mipmaps()
			result.append(ImageTexture.create_from_image(patch))
	layers[name] = result
	return result

static func character(name: String, columns: int, rows: int) -> Array[Texture2D]:
	var textures := Art.frames(name + "_real", columns, rows)
	return Art.frames(name, columns, rows) if textures.is_empty() else textures

static func objects() -> Array[Texture2D]:
	var result := Art.frames("landmarks_real", 3, 2).duplicate()
	if result.is_empty():
		return Art.frames("landmarks", 3, 2)
	result.append_array(Art.frames("landmarks_detail", 3, 2))
	return result

static func bridge_sprite() -> Texture2D:
	var pictures := Art.frames("bridge_real", 1, 1)
	return pictures[0] if not pictures.is_empty() else null

static func arena(biome: int, sanctuary: bool) -> Texture2D:
	var path: String = ROOT + "haven_arena.jpg" if sanctuary else ArenaPaths[biome]
	var texture := asset(path)
	return asset("res://art/regions/haven.jpg") if sanctuary and texture == null else texture

static func shadow_texture() -> GradientTexture2D:
	if shadow == null:
		shadow = _gradient(
			PackedFloat32Array([0.0, 0.36, 0.72, 1.0]),
			PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.77), Color(1, 1, 1, 0.26), Color(1, 1, 1, 0)])
		)
	return shadow

static func light_texture() -> GradientTexture2D:
	if light == null:
		light = _gradient(
			PackedFloat32Array([0.0, 0.21, 0.52, 1.0]),
			PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.68), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
		)
	return light

static func _gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.width = 144
	texture.height = 144
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = gradient
	return texture
