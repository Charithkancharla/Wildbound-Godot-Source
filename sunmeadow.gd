extends Node2D

const Actor = preload("res://actor.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Checkpoint = preload("res://scripts/checkpoint.gd")
const FIELD := Rect2(76, 362, 996, 274)
const CREAM := Color("#eee7d6")
const MINT := Color("#9abfc0")
const GOLD := Color("#edc577")
const INK := Color("#101723")
const RECRUIT_THRESHOLD := 30
const PULSE_RADIUS := 145.0
const PULSE_HEIGHT_RATIO := 0.52

enum Quest { MEET, EXPLORE, COMBAT, CLEAR }

var save_path := "user://wildbound-campaign-v1.json"
var checkpoint: RefCounted
var chapter := 0
var cleared := false
var ending := false
var roster: Array[String] = []
var seen: Array[String] = []
var partner_id := "cindlet"
var phase := 0
var quest: Quest = Quest.MEET
var foe_hp := 100
var ally_hp := 100
var time := 0.0
var attack_wait := 0.0
var enemy_wait := 0.0
var dodge_wait := 0.0
var dodge_time := 0.0
var recover_wait := 0.0
var travel_velocity := Vector2.ZERO
var dodge_direction := Vector2.RIGHT
var particles: Array[Dictionary] = []
var notice_time := 0.0
var next_ember := 0.0
var impact_time := 0.0
var impact_at := Vector2.ZERO
var impact_tint := GOLD
var show_campaign_exit := true
var pending_strike: Tween
var painted_map := Sprite2D.new()
var world := Node2D.new()
var explorer := Actor.new()
var partner := Actor.new()
var opponent := Actor.new()

var region_label: Label
var objective_label: Label
var hint: Label
var toast: Label
var battle: Panel
var foe_meter: ProgressBar
var ally_meter: ProgressBar
var foe_label: Label
var ally_label: Label
var encounter_label: Label
var journal: Panel
var journal_text: Label
var quest_panel: Panel
var guide_button: Button
var instructions_panel: Panel
var heading_font := SystemFont.new()

func _ready() -> void:
	heading_font.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	checkpoint = Checkpoint.new(save_path)
	_restore()
	painted_map.centered = false
	painted_map.z_index = -5
	add_child(painted_map)
	world.y_sort_enabled = true
	add_child(world)
	for actor in [explorer, partner, opponent]:
		world.add_child(actor)
	explorer.configure(_poses(["eclipse/explorer_idle", "eclipse/explorer_run_a", "eclipse/explorer_run_b"]), 100)
	partner.stride_rate = 24.0
	partner.hop_height = 6.0
	opponent.breath_rate = 6.0
	_build_hud()
	_load_scene()

func _region() -> Dictionary:
	return Campaign.CHAPTERS[chapter]

func _species(id: String) -> Dictionary:
	return Campaign.SPECIES[id]

func _poses(paths: Array) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for path in paths:
		result.append(load("res://art/" + path + ".png"))
	return result

func _restore() -> void:
	var save: Dictionary = checkpoint.read_checkpoint()
	chapter = clampi(int(save.get("chapter", 0)), 0, Campaign.CHAPTERS.size() - 1)
	for id in save.get("roster", []):
		if id is String and Campaign.SPECIES.has(id) and _species(id).has("power") and not roster.has(id):
			roster.append(id)
	for id in save.get("seen", []):
		if id is String and Campaign.SPECIES.has(id) and not seen.has(id):
			seen.append(id)
	partner_id = str(save.get("partner", "cindlet"))
	if not roster.has(partner_id):
		partner_id = roster[0] if not roster.is_empty() else "cindlet"
	cleared = bool(save.get("cleared", false)) and not roster.is_empty()
	ending = bool(save.get("ending", false))
	if roster.is_empty():
		chapter = 0
		ending = false

func _save() -> void:
	if not checkpoint.write_checkpoint({"version":1, "chapter":chapter, "cleared":cleared,
			"ending":ending, "roster":roster, "seen":seen, "partner":partner_id}):
		_announce("Save unavailable. You can continue this session.")

func _load_scene() -> void:
	var region := _region()
	painted_map.texture = load("res://art/" + region.art + ".jpg")
	painted_map.scale = Vector2(1152.0, 768.0) / painted_map.texture.get_size()
	painted_map.modulate = Color("#fee1c6") if chapter == Campaign.CHAPTERS.size() - 1 else Color.WHITE
	explorer.position = Campaign.ENTRY
	partner.position = Campaign.PARTNER
	opponent.position = Campaign.FOE
	_apply_partner()
	var enemy := _species(region.foe)
	opponent.configure(_poses(enemy.sprites), enemy.height)
	opponent.direction = 1
	opponent.visible = not cleared
	phase = 0
	attack_wait = 0
	dodge_wait = 0
	dodge_time = 0
	recover_wait = 0
	particles.clear()
	impact_time = 0
	quest = Quest.CLEAR if cleared else Quest.MEET if roster.is_empty() else Quest.EXPLORE
	if chapter > 0 and not cleared:
		_announce(region.intro)
	_update_hud()

func _apply_partner() -> void:
	var info := _species(partner_id)
	partner.configure(_poses(info.sprites), info.height)
	ally_hp = info.hp

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_E:
			if not journal.visible:
				_interact()
		KEY_J, KEY_ESCAPE:
			journal.visible = not journal.visible if event.physical_keycode == KEY_J else false
			_update_hud()
		KEY_SPACE:
			if quest == Quest.COMBAT and not journal.visible:
				_attack()
		KEY_SHIFT:
			if quest == Quest.COMBAT and not journal.visible:
				_dodge()
		KEY_Q:
			if quest == Quest.COMBAT and not journal.visible:
				_recover()
		KEY_1, KEY_2, KEY_3, KEY_4:
			if journal.visible:
				_deploy(event.physical_keycode - KEY_1)

func _deploy(slot: int) -> void:
	if quest == Quest.COMBAT or slot >= roster.size():
		return
	partner_id = roster[slot]
	_apply_partner()
	_save()
	_update_hud()

var strike_start := Vector2.ZERO

func _movement_blocked() -> bool:
	return false

func _motion() -> Vector2:
	var dx := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
	dx -= float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var dy := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
	dy -= float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	return Vector2(dx, dy).normalized()

func _process(delta: float) -> void:
	time += delta
	impact_time = maxf(0.0, impact_time - delta)
	attack_wait = maxf(0.0, attack_wait - delta)
	dodge_wait = maxf(0.0, dodge_wait - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	recover_wait = maxf(0.0, recover_wait - delta)
	notice_time = maxf(0.0, notice_time - delta)
	if notice_time == 0.0:
		toast.text = ""
	var motion := Vector2.ZERO if journal.visible else _motion()
	if dodge_time > 0.0:
		motion = dodge_direction
	var origin := explorer.position
	var pace := 105.0 if Input.is_physical_key_pressed(KEY_CTRL) else 225.0
	var accel := 2900.0 if motion == Vector2.ZERO or motion.dot(travel_velocity) < 0 else 2120.0
	travel_velocity = travel_velocity.move_toward(motion * pace, delta * accel)
	if journal.visible or _movement_blocked():
		travel_velocity = Vector2.ZERO
	elif dodge_time > 0:
		travel_velocity = motion * 465.0
	explorer.position = _advance_actor(origin, origin + travel_velocity * delta)
	explorer.look(explorer.position - origin if explorer.position != origin else motion)
	explorer.walking = explorer.position.distance_squared_to(origin) > 0.0225
	if quest != Quest.MEET and partner.strike_time > 0:
		var goal := opponent.position - partner.strike_direction * 47
		var approach := 1.0 - smoothstep(0.14, 0.26, partner.strike_time)
		partner.position = strike_start.lerp(goal, approach)
		partner.walking = false
	if partner_id == "cindlet" and partner.visible:
		next_ember -= delta
		if next_ember <= 0.0:
			next_ember = 0.12 if partner.walking else 0.24
			particles.append({"position":partner.position + Vector2(-30.0 * partner.direction, -37.0),
				"velocity":Vector2(randf_range(-14.0, 14.0), -20.0), "life":0.26, "tint":GOLD, "radius":2.2})
	if quest == Quest.COMBAT and not journal.visible:
		_tick_battle(delta)
	for i in range(particles.size() - 1, -1, -1):
		var particle := particles[i]
		particle.life -= delta
		if particle.life <= 0.0:
			particles.remove_at(i)
		else:
			particle.position += particle.velocity * delta
			particle.velocity.y += 180.0 * delta
	_update_hud()
	queue_redraw()

func _advance_actor(_from: Vector2, to: Vector2) -> Vector2:
	return _clamp_field(to)

func _clamp_field(point: Vector2) -> Vector2:
	var result := point.clamp(FIELD.position, FIELD.end)
	if result.x < 380.0 or result.x > 1010.0:
		result.y = maxf(result.y, 397.0)
	return result

func _interact() -> void:
	match quest:
		Quest.MEET:
			if explorer.position.distance_to(partner.position) <= 112.0:
				roster.append("cindlet")
				seen.append("cindlet")
				quest = Quest.EXPLORE
				_announce("Cindlet joined your team.")
				_save()
		Quest.EXPLORE:
			if explorer.position.distance_to(opponent.position) <= 116.0:
				_start_encounter()
		Quest.COMBAT:
			if _can_recruit() and explorer.position.distance_to(opponent.position) <= 160.0:
				_clear_encounter()
		Quest.CLEAR:
			if chapter < Campaign.CHAPTERS.size() - 1 and explorer.position.distance_to(Campaign.EXIT) <= 99.0:
				if chapter == Campaign.FINALE:
					ending = true
				chapter += 1
				cleared = false
				_load_scene()
				_save()
				if ending and chapter == Campaign.FINALE + 1:
					_announce("The Wildheart is restored. The Crown Trial is now open.")
	_update_hud()

func _start_encounter() -> void:
	var region := _region()
	if not seen.has(region.foe):
		seen.append(region.foe)
	quest = Quest.COMBAT
	phase = 0
	foe_hp = region.phases[0]
	ally_hp = _species(partner_id).hp
	attack_wait = 0
	recover_wait = 0
	enemy_wait = 2.4
	_announce(_species(region.foe).name + " challenges you.")

func _can_recruit() -> bool:
	return _region().recruit and foe_hp <= RECRUIT_THRESHOLD

func _attack() -> void:
	if quest != Quest.COMBAT or attack_wait > 0.0 or _can_recruit() or explorer.position.distance_to(opponent.position) > 182.0:
		return
	attack_wait = 0.64
	strike_start = partner.position
	partner.hit(opponent.position - partner.position)
	pending_strike = create_tween()
	pending_strike.tween_callback(_land_hit).set_delay(0.16)

func _land_hit() -> void:
	if quest != Quest.COMBAT:
		return
	_damage_foe(_basic_power(), GOLD)

func _basic_power() -> int:
	return int(_species(partner_id).power) + mini(chapter, 5) * 2

func _damage_foe(power: int, tint: Color) -> void:
	var region := _region()
	var min_hp := RECRUIT_THRESHOLD - 2 if region.recruit else 0
	foe_hp = maxi(min_hp, foe_hp - power)
	opponent.flash_time = 0.22
	impact_at = opponent.position
	impact_tint = tint
	impact_time = 0.34
	_burst(opponent.position - Vector2(0, 33), tint, 17)
	if foe_hp > 0:
		return
	if phase + 1 == region.phases.size():
		_clear_encounter()
		return
	phase += 1
	foe_hp = region.phases[phase]
	ally_hp = mini(int(_species(partner_id).hp), ally_hp + 30)
	enemy_wait = 2.2
	_announce("Phase %d of %d. Your partner recovered 30 HP." % [phase + 1, region.phases.size()])

func _clear_encounter() -> void:
	var region := _region()
	var reward: String = region.get("reward", "")
	if not reward.is_empty() and not roster.has(reward):
		roster.append(reward)
	quest = Quest.CLEAR
	cleared = true
	opponent.hide()
	_burst(opponent.position - Vector2(0, 30), GOLD, 26)
	_announce(region.clear)
	_save()

func _recover() -> void:
	if recover_wait > 0.0:
		return
	recover_wait = 6.0
	ally_hp = mini(int(_species(partner_id).hp), ally_hp + 36)
	_burst(partner.position - Vector2(0, 26), MINT, 13)
	_announce("Your partner recovered HP.")

func _dodge() -> void:
	if dodge_wait > 0.0:
		return
	dodge_direction = _motion()
	if dodge_direction == Vector2.ZERO:
		dodge_direction = Vector2(explorer.direction, 0.0)
	dodge_wait = 0.82
	dodge_time = 0.22
	_burst(explorer.position, MINT, 7)

func _tick_battle(delta: float) -> void:
	enemy_wait -= delta
	if enemy_wait > 0.0 or _can_recruit():
		return
	var region := _region()
	enemy_wait = maxf(1.20, float(region.seconds) - float(phase) * 0.12)
	opponent.hit(explorer.position - opponent.position)
	opponent.anticipation = 0.0
	_burst(_pulse_center(), _pulse_tint(), 21)
	var from_center := explorer.position - _pulse_center()
	var pulse_distance := Vector2(from_center.x, from_center.y / PULSE_HEIGHT_RATIO).length()
	if pulse_distance > _pulse_radius() or pulse_distance < _pulse_inner() or dodge_time > 0.0:
		_announce("Avoided the pulse.")
		return
	if _block_pulse():
		return
	_take_hit(int(region.pulse) + phase * 2)

func _take_hit(damage: int) -> void:
	ally_hp -= damage
	partner.flash_time = 0.25
	if ally_hp > 0:
		return
	if pending_strike and pending_strike.is_valid():
		pending_strike.kill()
	quest = Quest.EXPLORE
	explorer.position = Vector2(620, 500)
	_announce("Your partner needs a breath. Approach again to retry.")

func _show_ring() -> bool:
	return true

func _pulse_center() -> Vector2:
	return opponent.position

func _pulse_radius() -> float:
	return PULSE_RADIUS

func _pulse_inner() -> float:
	return 0.0

func _pulse_tint() -> Color:
	return Color("#b783ff")

func _block_pulse() -> bool:
	return false

func _burst(at: Vector2, tint: Color, count: int) -> void:
	for i in count:
		var angle := TAU * float(i) / float(count) + randf_range(-0.11, 0.11)
		particles.append({"position":at, "velocity":Vector2.from_angle(angle) * randf_range(28.0, 142.0),
			"life":randf_range(0.23, 0.55), "tint":tint, "radius":randf_range(1.8, 5.3)})

func _draw() -> void:
	if not is_node_ready():
		return
	# Slow motes make the painted clearing feel alive while the camera rests.
	for i in 20:
		var x := fmod(151.0 + i * 69.7 + time * (7.0 + i % 3), 1130.0)
		var y := 239.0 + fmod(i * 57.3, 433.0) + sin(time * 1.1 + i) * 16.0
		var opacity := (sin(time * 2.2 + i * 1.9) + 1.0) * 0.31
		draw_circle(Vector2(x, y), 2.0 if i % 4 == 0 else 1.15, Color(1.0, 0.87, 0.55, opacity), true, -1.0, true)
	if _show_ring() and quest == Quest.COMBAT and enemy_wait > 0.0 and enemy_wait < 0.66 and not _can_recruit():
		var warning := Color(_pulse_tint(), 0.48 + (0.66 - enemy_wait) * 0.6)
		draw_set_transform(_pulse_center(), 0, Vector2(1.0, PULSE_HEIGHT_RATIO))
		draw_arc(Vector2.ZERO, _pulse_radius(), 0.0, TAU, 48, warning, 3.0, true)
		if _pulse_inner() > 0.0:
			draw_arc(Vector2.ZERO, _pulse_inner(), 0.0, TAU, 36, warning, 3.0, true)
		draw_set_transform(Vector2.ZERO)
	if impact_time > 0.0:
		var progress := 1.0 - impact_time / 0.34
		draw_set_transform(impact_at, 0, Vector2(1.0, 0.46))
		draw_arc(Vector2.ZERO, 24.0 + progress * 115.0, 0, TAU, 44, Color(impact_tint, impact_time * 2.5), 3.0, true)
		draw_arc(Vector2.ZERO, 12.0 + progress * 65.0, 0, TAU, 33, Color(impact_tint.lightened(0.35), impact_time * 1.8), 1.5, true)
		draw_set_transform(Vector2.ZERO)
	if partner.strike_time > 0.0:
		var energy := sin(partner.strike_time / 0.30 * PI)
		var tail := partner.position - partner.strike_direction * 68.0 - Vector2(0, 31)
		var front := partner.position + partner.strike_direction * 20.0 - Vector2(0, 31)
		draw_line(tail, front, Color(1.0, 0.43, 0.13, energy * 0.42), 10.0, true)
		draw_line(tail.lerp(front, 0.28), front, Color(1.0, 0.76, 0.34, energy * 0.73), 3.0, true)
	if show_campaign_exit and quest == Quest.CLEAR and chapter < Campaign.CHAPTERS.size() - 1:
		var route := Campaign.EXIT + Vector2(0, -31 + sin(time * 4.0) * 4.0)
		draw_colored_polygon(PackedVector2Array([route + Vector2(0,-12), route + Vector2(9,0), route + Vector2(0,12), route + Vector2(-9,0)]), GOLD)
		draw_arc(Campaign.EXIT, 24, 0, TAU, 32, Color(0.93,0.73,0.39,0.5), 2.0, true)
	for particle in particles:
		var tint: Color = particle.tint
		tint.a = minf(1.0, particle.life * 5.0)
		draw_circle(particle.position, particle.radius, tint, true, -1.0, true)

func _announce(message: String) -> void:
	toast.text = message
	notice_time = 3.8

func _panel_style(base: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = base
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _panel(parent: Node, at: Vector2, dimensions: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = at
	panel.size = dimensions
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.040, 0.066, 0.099, 0.96), Color("#957647"), 6))
	parent.add_child(panel)
	return panel

func _label(parent: Node, message: String, at: Vector2, dimensions: Vector2, font_size: int, tint: Color, display := false) -> Label:
	var label := Label.new()
	label.text = message
	label.position = at
	label.size = dimensions
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	if display:
		label.add_theme_font_override("font", heading_font)
	parent.add_child(label)
	return label

func _meter(parent: Node, at: Vector2, tint: Color) -> ProgressBar:
	var meter := ProgressBar.new()
	meter.position = at
	meter.show_percentage = false
	meter.add_theme_stylebox_override("background", _panel_style(Color("#1c2633"), Color("#405161"), 4))
	meter.add_theme_stylebox_override("fill", _panel_style(tint, tint, 4))
	parent.add_child(meter)
	meter.size = Vector2(238, 9)
	return meter

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 3
	add_child(hud)
	quest_panel = _panel(hud, Vector2(24, 22), Vector2(438, 107))
	var rail := ColorRect.new()
	rail.color = GOLD
	rail.position = Vector2(18, 0)
	rail.size = Vector2(99, 2)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_panel.add_child(rail)
	_label(quest_panel, "WILDBOUND", Vector2(20, 10), Vector2(314, 29), 26, GOLD, true)
	region_label = _label(quest_panel, "", Vector2(21, 45), Vector2(325, 23), 12, MINT)
	objective_label = _label(quest_panel, "", Vector2(21, 70), Vector2(399, 31), 17, CREAM)
	guide_button = Button.new()
	guide_button.text = "Field Guide   [J]"
	guide_button.position = Vector2(966, 25)
	guide_button.size = Vector2(162, 44)
	guide_button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var color := Color("#233e4e") if state == "hover" else INK
		guide_button.add_theme_stylebox_override(state, _panel_style(color, Color("#9c7a47"), 5))
	guide_button.add_theme_color_override("font_color", CREAM)
	guide_button.pressed.connect(func(): journal.visible = not journal.visible)
	hud.add_child(guide_button)
	instructions_panel = _panel(hud, Vector2(274, 697), Vector2(604, 43))
	hint = _label(instructions_panel, "", Vector2(12, 0), Vector2(580, 42), 15, CREAM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast = _label(hud, "", Vector2(155, 653), Vector2(842, 32), 17, CREAM)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_color_override("font_outline_color", INK)
	toast.add_theme_constant_override("outline_size", 9)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle = _panel(hud, Vector2(842, 499), Vector2(286, 142))
	encounter_label = _label(battle, "", Vector2(20, 9), Vector2(245, 25), 18, GOLD, true)
	foe_label = _label(battle, "", Vector2(20, 38), Vector2(245, 19), 13, CREAM)
	foe_meter = _meter(battle, Vector2(20, 62), Color("#ad77e7"))
	ally_label = _label(battle, "", Vector2(20, 86), Vector2(245, 19), 13, CREAM)
	ally_meter = _meter(battle, Vector2(20, 111), Color("#e5ae64"))
	battle.hide()
	journal = _panel(hud, Vector2(277, 126), Vector2(598, 503))
	_label(journal, "Wildkin Field Guide", Vector2(30, 22), Vector2(480, 52), 36, GOLD, true)
	journal_text = _label(journal, "", Vector2(32, 94), Vector2(535, 357), 19, CREAM)
	journal_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(journal, "1–4  ·  Deploy partner     J / Esc  ·  Close", Vector2(32, 457), Vector2(470, 32), 14, MINT)
	journal.hide()


func _update_hud() -> void:
	var data := _region()
	var foe := _species(data.foe)
	region_label.text = ("%s  /  %s" % [data.region, data.title]).to_upper()
	battle.visible = quest == Quest.COMBAT and not journal.visible
	foe_label.text = foe.name
	ally_label.text = _species(partner_id).name
	foe_meter.max_value = data.phases[phase]
	foe_meter.value = foe_hp
	ally_meter.max_value = _species(partner_id).hp
	ally_meter.value = ally_hp
	encounter_label.text = "Ready to recruit" if _can_recruit() else "Phase %d / %d" % [phase + 1, data.phases.size()] if data.phases.size() > 1 else "Encounter"
	var help := "WASD / arrows  ·  Move"
	match quest:
		Quest.MEET:
			objective_label.text = "Bond with Cindlet."
			if explorer.position.distance_to(partner.position) <= 112.0:
				help = "E  ·  Bond with Cindlet"
		Quest.EXPLORE:
			objective_label.text = ("Find " if data.recruit else "Challenge ") + foe.name + "."
			if explorer.position.distance_to(opponent.position) <= 116.0:
				help = "E  ·  Approach " + foe.name
		Quest.COMBAT:
			objective_label.text = "Weaken " + foe.name + "." if data.recruit else "Defeat " + foe.name + "."
			var healed := "Q · Heal" if recover_wait <= 0.0 else "Heal %ds" % ceili(recover_wait)
			help = "E  ·  Recruit " + foe.name if _can_recruit() else "Space · Attack     Shift · Dodge     " + healed
		Quest.CLEAR:
			var last := chapter == Campaign.CHAPTERS.size() - 1
			objective_label.text = "Crown earned. Expedition complete." if last else "Follow the gold trail marker."
			if not last and explorer.position.distance_to(Campaign.EXIT) <= 99.0:
				help = "E  ·  Restore the Wildheart" if chapter == Campaign.FINALE else "E  ·  Continue the expedition"
	hint.text = help
	if journal.visible and journal_text.visible:
		var lines := PackedStringArray()
		for id in Campaign.SPECIES:
			var info := _species(id)
			var slot := roster.find(id)
			if slot >= 0:
				lines.append("%d  %s  ·  %s%s" % [slot + 1, info.name, info.element, "  [Active]" if id == partner_id else ""])
			elif seen.has(id):
				lines.append(info.name + "  ·  " + info.element + "  [Seen]")
			else:
				lines.append("Undiscovered Wildkin")
		lines.append("")
		lines.append(_species(partner_id).lore)
		journal_text.text = "\n".join(lines)