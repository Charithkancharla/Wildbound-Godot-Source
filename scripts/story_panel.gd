extends Panel

const GOLD := Color("#f1c679")
const CREAM := Color("#f4eadb")
const SILVER := Color("#aac3c7")
var portrait: TextureRect
var chapter_label: Label
var speaker_label: Label
var paragraph: Label
var help: Label
var pages: Array[String] = []
var page := 0

func _ready() -> void:
	position = Vector2(118, 516)
	size = Vector2(916, 194)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color(0.04, 0.08, 0.13, 0.98)
	skin.border_color = Color("#a98b51")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", skin)
	portrait = TextureRect.new()
	portrait.position = Vector2(16, 25)
	portrait.size = Vector2(124, 154)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	chapter_label = _label(Vector2(157, 15), Vector2(728, 23), 14, SILVER)
	speaker_label = _label(Vector2(156, 41), Vector2(727, 32), 24, GOLD)
	paragraph = _label(Vector2(159, 81), Vector2(717, 70), 20, CREAM)
	paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help = _label(Vector2(159, 153), Vector2(717, 25), 14, SILVER)
	hide()

func present(chapter_title: String, speaker: String, content: Array, picture: Texture2D) -> void:
	pages.assign(content)
	if pages.is_empty():
		return
	chapter_label.text = chapter_title
	speaker_label.text = speaker
	portrait.texture = picture
	var x := 157.0 if picture != null else 28.0
	for line in [chapter_label, speaker_label, paragraph, help]:
		line.position.x = x
		line.size.x = 885.0 - x
	page = 0
	_display_page()
	show()

func advance() -> void:
	page += 1
	if page >= pages.size():
		hide()
		return
	_display_page()

func _display_page() -> void:
	paragraph.text = pages[page]
	help.text = "%d / %d   ·   E / Enter  %s   ·   Esc  Close" % [
		page + 1, pages.size(), "Finish" if page + 1 == pages.size() else "Continue"
	]

func _label(at: Vector2, dimensions: Vector2, font: int, tint: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.size = dimensions
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	return label
