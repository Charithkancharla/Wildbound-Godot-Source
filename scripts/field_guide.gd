extends Control

signal deploy_requested(id: String)
signal closed

const WIDTH := 1018
const HEIGHT := 602
const INK := Color("#111d2a")
const CARD := Color("#162637")
const CREAM := Color("#f4ebd9")
const MUTED := Color("#aac0ca")
const GOLD := Color("#efc77a")
const FILTERS := ["All", "Seen", "Bonded"]

var entries: Array[Dictionary] = []
var roster: Array[String] = []
var seen: Array[String] = []
var active_form := ""
var chosen := ""
var filter := "All"
var allow_deploy := true
var rows: VBoxContainer
var filter_buttons: Array[Button] = []
var count: Label
var portrait: TextureRect
var nameplate: Label
var element: Label
var habitat: Label
var lore: Label
var move_name: Label
var move_description: Label
var move_timing: Label
var family: Label
var deploy: Button
var portrait_panel: Panel
var pulse := 0.0

func _ready() -> void:
	size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label(self, "Wildkin Field Guide", Vector2(28, 15), Vector2(420, 52), 32, GOLD)
	var close := _button(self, "Close [J]", Vector2(874, 24), Vector2(110, 35))
	close.pressed.connect(func(): closed.emit())
	for i in FILTERS.size():
		var category: String = FILTERS[i]
		var button := _button(self, category, Vector2(28 + i * 98, 86), Vector2(90, 34))
		button.pressed.connect(_set_filter.bind(category))
		filter_buttons.append(button)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(28, 134)
	scroll.size = Vector2(306, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	count = _label(self, "", Vector2(30, 550), Vector2(301, 31), 14, MUTED)

	var detail := _panel(self, Vector2(356, 86), Vector2(631, 496), CARD, Color("#36505d"))
	portrait_panel = _panel(detail, Vector2(20, 22), Vector2(216, 226), INK, Color("#496572"))
	portrait = TextureRect.new()
	portrait.position = Vector2(18, 20)
	portrait.size = Vector2(180, 178)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_panel.add_child(portrait)
	nameplate = _label(detail, "", Vector2(254, 18), Vector2(353, 41), 30, CREAM)
	element = _label(detail, "", Vector2(256, 63), Vector2(351, 42), 16, GOLD, true)
	habitat = _label(detail, "", Vector2(256, 112), Vector2(350, 42), 15, MUTED, true)
	lore = _label(detail, "", Vector2(256, 166), Vector2(350, 77), 16, CREAM, true)
	var power_card := _panel(detail, Vector2(20, 263), Vector2(588, 128), INK, Color("#435661"))
	move_name = _label(power_card, "", Vector2(15, 8), Vector2(557, 28), 20, GOLD)
	move_description = _label(power_card, "", Vector2(15, 43), Vector2(556, 47), 17, CREAM, true)
	move_timing = _label(power_card, "", Vector2(15, 92), Vector2(556, 22), 14, MUTED)
	family = _label(detail, "", Vector2(21, 402), Vector2(589, 42), 15, MUTED, true)
	deploy = _button(detail, "Deploy companion", Vector2(415, 449), Vector2(193, 32))
	deploy.pressed.connect(func(): deploy_requested.emit(chosen))

func set_catalog(catalog: Array[Dictionary]) -> void:
	entries = catalog

func refresh(discovered: Array[String], owned: Array[String], active: String, can_deploy: bool) -> void:
	seen = discovered.duplicate()
	roster = owned.duplicate()
	active_form = active
	allow_deploy = can_deploy
	if chosen.is_empty():
		chosen = active if roster.has(active) else str(entries[0].id)
	_render()

func _set_filter(category: String) -> void:
	filter = category
	_render()

func _known(id: String) -> bool:
	return seen.has(id) or roster.has(id)

func _visible_entries() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for entry in entries:
		var id: String = entry.id
		if (filter == "Seen" and not _known(id)) or (filter == "Bonded" and not roster.has(id)):
			continue
		items.append(entry)
	return items

func _render() -> void:
	var results := _visible_entries()
	if not results.any(func(entry: Dictionary) -> bool: return entry.id == chosen):
		chosen = str(results[0].id) if not results.is_empty() else ""
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for i in filter_buttons.size():
		filter_buttons[i].disabled = FILTERS[i] == filter
	for entry in results:
		var id: String = entry.id
		var discovered := _known(id)
		var title := str(entry.name) if discovered else "Unknown Wildkin"
		var tag := "   ·   Active" if id == active_form and roster.has(id) else ""
		var button := _button(rows, "%02d   %s%s" % [entry.number, title, tag], Vector2.ZERO, Vector2(0, 42))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = id == chosen
		button.pressed.connect(_select.bind(id))
	var known_count := 0
	for entry in entries:
		if _known(entry.id):
			known_count += 1
	count.text = "%d / %d discovered    ·    %d bonded" % [known_count, entries.size(), roster.size()]
	if chosen.is_empty():
		_render_empty()
		return
	for entry in results:
		if entry.id == chosen:
			_render_entry(entry)
			return

func _select(id: String) -> void:
	chosen = id
	_render()

func _render_empty() -> void:
	portrait.texture = null
	nameplate.text = "No records yet"
	element.text = ""
	habitat.text = ""
	lore.text = "Follow tracks and meet Wildkin to open new records."
	move_name.text = ""
	move_description.text = ""
	move_timing.text = ""
	family.text = ""
	deploy.hide()

func _render_entry(entry: Dictionary) -> void:
	var known := _known(entry.id)
	portrait.texture = entry.texture
	portrait.modulate = Color.WHITE if known else Color("#263949")
	nameplate.text = entry.name if known else "Unknown Wildkin"
	if not known:
		element.text = "Undiscovered"
		habitat.text = "Habitat unrecorded"
		lore.text = "Spot this Wildkin in its habitat or meet it in battle to reveal its page."
		move_name.text = "Signature move unknown"
		move_description.text = ""
		move_timing.text = ""
		family.text = ""
		deploy.hide()
		return
	element.text = str(entry.element) + "   ·   " + (str(entry.stats) if roster.has(entry.id) or not str(entry.stats).is_empty() else "Wildkin")
	element.modulate = entry.tint
	habitat.text = entry.habitat
	lore.text = entry.lore
	move_name.text = entry.move
	move_name.modulate = entry.tint
	move_description.text = entry.description
	move_timing.text = entry.timing
	family.text = entry.family
	deploy.visible = roster.has(entry.id) and allow_deploy
	deploy.disabled = entry.id == active_form
	deploy.text = "Active companion" if deploy.disabled else "Deploy companion"

func _process(delta: float) -> void:
	if is_visible_in_tree():
		pulse += delta
		portrait.position.y = 20.0 + sin(pulse * 2.2) * 4.0

func _panel(parent: Node, at: Vector2, dimensions: Vector2, bg: Color, border: Color) -> Panel:
	var panel := Panel.new()
	panel.position = at
	panel.size = dimensions
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _skin(bg, border))
	parent.add_child(panel)
	return panel

func _skin(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 13
	style.content_margin_right = 10
	return style

func _label(parent: Node, title: String, at: Vector2, dimensions: Vector2, font_size: int, tint: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.position = at
	label.size = dimensions
	label.text = title
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(parent: Node, title: String, at: Vector2, dimensions: Vector2) -> Button:
	var button := Button.new()
	button.text = title
	button.position = at
	button.custom_minimum_size = dimensions
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_disabled_color", GOLD)
	button.add_theme_stylebox_override("normal", _skin(CARD, Color("#36505d")))
	button.add_theme_stylebox_override("hover", _skin(Color("#294052"), GOLD))
	button.add_theme_stylebox_override("pressed", _skin(Color("#304b59"), GOLD))
	button.add_theme_stylebox_override("disabled", _skin(Color("#253948"), Color("#896c48")))
	parent.add_child(button)
	return button
