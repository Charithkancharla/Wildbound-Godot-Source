extends RefCounted
## Crops the original game atlases once and shares the textures between scenes.

static var sheets: Dictionary = {}
const CINEMATIC := ["landmarks_real", "landmarks_detail", "bridge_real", "ranger_real", "cindlet_real", "cindlet_vertical_real"]
const ASCENSIONS := ["bramblejack", "cairnback", "moonveil", "glacihart"]

static func alternate_pose(id: String) -> Texture2D:
	if not ASCENSIONS.has(id):
		return null
	var textures := frames("ascensions", 2, 2)
	return textures[ASCENSIONS.find(id)] if not textures.is_empty() else null

static func frames(name: String, columns: int, rows: int, crop: bool = true) -> Array[Texture2D]:
	if sheets.has(name):
		return sheets[name]
	var textures: Array[Texture2D] = []
	var folder := "cinematic" if CINEMATIC.has(name) else "anime"
	var path := "res://art/" + folder + "/" + name + ".png"
	if not ResourceLoader.exists(path):
		return textures
	var atlas := load(path) as Texture2D
	var bitmap := atlas.get_image()
	var cell := Vector2i(bitmap.get_width() / columns, bitmap.get_height() / rows)
	for row in range(rows):
		for column in range(columns):
			var region := Rect2i(Vector2i(column, row) * cell, cell)
			var cell_center := region.get_center().x
			if crop:
				if name.begins_with("ranger"):
					region = region.grow(-3)
				var used := bitmap.get_region(region).get_used_rect()
				if used.has_area():
					region = Rect2i(region.position + used.position, used.size)
			else:
				var inset := Vector2i(8, 8)
				region = Rect2i(region.position + inset, region.size - inset * 2)
			var picture := AtlasTexture.new()
			picture.atlas = atlas
			picture.region = region
			picture.filter_clip = true
			if name.begins_with("ranger") or name.begins_with("cindlet"):
				picture.set_meta("ground_x", clampf(float(cell_center - region.position.x), 0.0, float(region.size.x)))
			textures.append(picture)
	sheets[name] = textures
	return textures
