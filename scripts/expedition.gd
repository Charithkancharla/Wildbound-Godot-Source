extends "res://sunmeadow.gd"

const Wild = preload("res://scripts/wilderness.gd")
const Sounds = preload("res://scripts/soundscape.gd")
const Signatures = preload("res://scripts/signatures.gd")
const TrailWorld = preload("res://scripts/trail_world.gd")
const AnimeArt = preload("res://scripts/anime_art.gd")
const VisualArt = preload("res://scripts/visual_art.gd")
const Story = preload("res://scripts/story.gd")
const StoryPanel = preload("res://scripts/story_panel.gd")
const FieldGuide = preload("res://scripts/field_guide.gd")
const HEAR_DEN_DISTANCE := 295.0
const FOLLOW_TRAIL_DISTANCE := 58.0
const EXIT_SAFE := Vector2(208, 543)
const COVER_SIZE := Vector2(72,40)

var in_arena := false
var in_haven := false
var revisit := -1
var atlas_panel: Panel
var atlas_routes: VBoxContainer
var wild_id := ""
var hidden_den := ""
var trail_log := {}
var bonds := {}
var spring_used := false
var rune_used := false
var exposed := 0.0
var target_effects := Signatures.TargetEffects.new()
var signature_wait := 0.0
var guard_time := 0.0
var cast_time := 0.0
var cast_move := {}
var cast_from := Vector2.ZERO
var cast_to := Vector2.ZERO
var aimed_pulse := Vector2.ZERO
var pulse_locked := false
var signature_label: Label
var partner_velocity := Vector2.ZERO
var footstep := 0.0
var herd := Node2D.new()
var enclosure: Panel
var herd_list := VBoxContainer.new()
var haven_readout: Label
var sounds := Sounds.new()
var wander_goal := Vector2.ZERO
var wander_clock := 0.0
var terrain := TrailWorld.new()
var trail_camera := Camera2D.new()
var wildlife := Node2D.new()
var trail_return := Vector2.ZERO
var footpath: Array[Vector2] = []
var narrative := StoryPanel.new()
var guide := FieldGuide.new()
var story_log := {}
var story_actor := Actor.new()
var story_site := Vector2.ZERO
var rowan_portrait: Texture2D
var transition: ColorRect
var transition_tween: Tween
var signature_banner: Label
var signature_flash: ColorRect

func _ready() -> void:
 show_campaign_exit = false
 get_window().title = "Wildbound | Cinematic Edition"
 add_child(terrain)
 terrain.attach_to(world)
 world.add_child(wildlife)
 wildlife.y_sort_enabled = true
 world.add_child(story_actor)
 story_actor.hide()
 trail_camera.enabled = false
 trail_camera.position_smoothing_enabled = true
 trail_camera.position_smoothing_speed = 7.0
 trail_camera.limit_left = 0
 trail_camera.limit_top = 0
 trail_camera.limit_right = int(TrailWorld.SIZE.x)
 trail_camera.limit_bottom = int(TrailWorld.SIZE.y)
 add_child(trail_camera)
 world.add_child(herd)
 herd.y_sort_enabled = true
 herd.hide()
 add_child(sounds)
 super._ready()
 explorer.set_directional(VisualArt.character("ranger", 4, 3), 100.0)
 explorer.stride_rate = 20.0
 var keeper_path := "res://art/anime/rowan_field.png"
 if ResourceLoader.exists(keeper_path):
  var keeper_texture := load(keeper_path) as Texture2D
  var bitmap := keeper_texture.get_image()
  var region := bitmap.get_used_rect()
  if region.has_area():
   var crop := AtlasTexture.new()
   crop.atlas = keeper_texture
   crop.region = region
   keeper_texture = crop
  story_actor.configure([keeper_texture], 107.0)
 else:
  story_actor.configure(_poses(["eclipse/explorer_idle"]), 105.0)
  story_actor.modulate = Color("#d8f2bf")
 story_actor.look(Vector2.DOWN)
 var portrait_path := "res://art/anime/rowan.png"
 if ResourceLoader.exists(portrait_path):
  rowan_portrait = load(portrait_path)
 else:
  rowan_portrait = story_actor.poses[0]

func _species(id: String) -> Dictionary:
 if not Wild.EXTRA.has(id):
  return super._species(id)
 var info: Dictionary = Wild.EXTRA[id].duplicate()
 info.sprites = ["creatures/" + id]
 return info

func _poses(paths: Array) -> Array[Texture2D]:
 var textures: Array[Texture2D] = []
 for path in paths:
  var id: String = str(path).get_file()
  var alternate := AnimeArt.alternate_pose(id)
  if alternate != null:
   textures.append(alternate)
  elif AnimeArt.ASCENSIONS.has(id):
   var base_id: String = Wild.EVOLUTION.find_key(id)
   textures.append(load("res://art/creatures/" + base_id + ".png"))
  else:
   textures.append(load("res://art/" + path + ".png"))
 return textures

func _region() -> Dictionary:
 if wild_id.is_empty():
  return super._region()
 var region: Dictionary = super._region().duplicate()
 region.merge(Wild.hunt(wild_id),true)
 region.title = "Wild Trail Hunt"
 return region

func _restore() -> void:
 var saved: Dictionary = checkpoint.read_checkpoint()
 if saved.get("trail_log") is Dictionary: trail_log = saved.trail_log
 if saved.get("bonds") is Dictionary: bonds = saved.bonds
 if saved.get("story_log") is Dictionary: story_log = saved.story_log
 chapter = clampi(int(saved.get("chapter",0)),0,Campaign.CHAPTERS.size()-1)
 var stored_roster: Variant = saved.get("roster",[])
 var stored_seen: Variant = saved.get("seen",[])
 if stored_roster is Array:
  for id in stored_roster:
   if id is String and (Campaign.SPECIES.has(id) or Wild.EXTRA.has(id)) and _species(id).has("power") and not roster.has(id):
    roster.append(id)
 if stored_seen is Array:
  for id in stored_seen:
   if id is String and (Campaign.SPECIES.has(id) or Wild.EXTRA.has(id)) and not seen.has(id):
    seen.append(id)
 var saved_partner := str(saved.get("partner","cindlet"))
 partner_id = saved_partner if roster.has(saved_partner) else roster[0] if not roster.is_empty() else "cindlet"
 cleared = bool(saved.get("cleared",false)) and not roster.is_empty()
 ending = bool(saved.get("ending",false)) and not roster.is_empty()
 if roster.is_empty(): chapter = 0

func _save() -> void:
 if not checkpoint.write_checkpoint({"version":1,"chapter":chapter,"cleared":cleared,
  "ending":ending,"roster":roster,"seen":seen,"partner":partner_id,"trail_log":trail_log,"bonds":bonds,"story_log":story_log}):
  _announce("Save unavailable. Your progress is available this session.")

func _field_index() -> int:
 return chapter if revisit < 0 else revisit

func _trail_site(site: int) -> Vector2:
 return TrailWorld.LOCATIONS[_field_index()][site]

func _snap_trail_camera() -> void:
 footpath.clear()
 footpath.append(explorer.position)
 trail_camera.position = explorer.position
 trail_camera.reset_smoothing()
 trail_camera.force_update_scroll()

func _activate_room(index: int, sanctuary: bool = false) -> void:
 trail_camera.enabled = false
 get_viewport().canvas_transform = Transform2D.IDENTITY
 wildlife.hide()
 story_actor.hide()
 terrain.configure_room(index, sanctuary, Vector2.ZERO if sanctuary else Wild.COVER)
 _scene_fade()

func _load_scene() -> void:
 in_arena = false
 in_haven = false
 wild_id = ""
 narrative.hide()
 _reset_signatures()
 herd.hide()
 if is_instance_valid(enclosure):
  enclosure.hide()
 super._load_scene()
 painted_map.hide()
 terrain.configure_trail(_field_index())
 hidden_den = Wild.HABITATS[_field_index()][1] if randf() >= .25 else Wild.ALTERNATE_DEN[_field_index()]
 sounds.set_ambience("stream" if _field_index() < 4 else "wind")
 opponent.hide()
 explorer.position = TrailWorld.ENTRY
 explorer.look(Vector2.RIGHT)
 partner.position = TrailWorld.STARTER
 partner_velocity = Vector2.ZERO
 wander_goal = Vector2.ZERO
 _populate_wildlife()
 _place_story_site()
 trail_camera.enabled = true
 _snap_trail_camera()

func _enter_arena(id: String = "") -> void:
 if quest == Quest.MEET:
  return
 trail_return = explorer.position
 in_arena = true
 wild_id = id
 spring_used = false
 rune_used = false
 exposed = 0.0
 _activate_room(_field_index())
 sounds.play("gate")
 sounds.set_ambience("wind")
 var enemy := _species(_region().foe)
 opponent.configure(_poses(enemy.sprites),enemy.height)
 opponent.hovering = _region().foe == "lanternmoth"
 opponent.hop_height = 3.0 if enemy.element == "Stone" else 5.0
 opponent.position = Vector2(866,478)
 wander_goal = opponent.position
 explorer.position = Vector2(754,517)
 partner.position = Vector2(708,530)
 partner_velocity = Vector2.ZERO
 opponent.show()
 _start_encounter()

func _leave_arena() -> void:
 if pending_strike and pending_strike.is_valid(): pending_strike.kill()
 _restore_trail_position()

func _restore_trail_position() -> void:
 var previous := trail_return
 _load_scene()
 if terrain.can_walk(previous):
  explorer.position = previous
 else:
  explorer.position = terrain.return_approach(0)
 var companion_start := explorer.position + Vector2(-51, 13)
 partner.position = companion_start if terrain.can_walk(companion_start) else explorer.position
 _snap_trail_camera()
 _scene_fade()

func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo:
  return
 if narrative.visible:
  if event.physical_keycode in [KEY_E, KEY_ENTER]:
   narrative.advance()
  elif event.physical_keycode == KEY_ESCAPE:
   narrative.hide()
  return
 if event.physical_keycode == KEY_T and not in_arena and not atlas_panel.visible and not journal.visible:
  _open_story_journal()
  return
 if event.physical_keycode == KEY_M and not in_arena and quest != Quest.MEET:
  if atlas_panel.visible: atlas_panel.hide()
  else: _open_atlas()
  return
 if event.physical_keycode == KEY_ESCAPE and atlas_panel.visible:
  atlas_panel.hide()
  return
 if atlas_panel.visible: return
 if event.physical_keycode == KEY_C and not in_arena:
  if in_haven: _restore_trail_position()
  elif not roster.is_empty(): _open_haven()
  return
 if event.physical_keycode == KEY_N and not in_arena:
  get_tree().change_scene_to_file("res://coop.tscn")
  return
 if event.physical_keycode == KEY_F and in_arena and not journal.visible:
  _cast_signature()
  return
 if event.physical_keycode == KEY_V and in_arena:
  _leave_arena()
  return
 if event.physical_keycode == KEY_E and not journal.visible:
  _interact()
  return
 super._unhandled_key_input(event)

func _close_to(at: Vector2, radius: float = 69.0) -> bool:
 return explorer.position.distance_to(at) <= radius

func _tracks_found() -> bool:
 return trail_log.get(str(_field_index()),false)

func _interact() -> void:
 if in_haven:
  _restore_trail_position()
  return
 if in_arena:
  if quest != Quest.COMBAT:
   if quest == Quest.CLEAR or _close_to(EXIT_SAFE,90): _leave_arena()
   elif explorer.position.distance_to(opponent.position) < 145.0: _start_encounter()
   return
  if _can_recruit() and _close_to(opponent.position,160):
   _clear_encounter()
  elif _close_to(Wild.SPRING) and not spring_used:
   spring_used = true
   ally_hp = int(_species(partner_id).hp)
   sounds.play("ward")
   _burst(Wild.SPRING, MINT, 20)
   _announce("Your partner drank from the arena spring and recovered.")
  elif _close_to(Wild.RUNE) and not rune_used:
   rune_used = true
   exposed = 4.0
   enemy_wait += 1.6
   sounds.play("gate")
   _burst(Wild.RUNE, GOLD, 22)
   _announce("Rune active · next strike empowered.")
  return
 if _close_to(story_site, 78.0):
  _read_story("intro", _field_index())
  return
 if quest == Quest.MEET:
  super._interact()
  if quest != Quest.MEET: sounds.play("recruit")
  return
 if _close_to(_trail_site(0)):
  var first_read := not _tracks_found()
  trail_log[str(_field_index())] = true
  if first_read:
   _announce("Tracks recorded. The eastern arena gate is open.")
   sounds.play("ward")
  _read_story("clue", _field_index())
  return
 for den in range(2):
  if _close_to(_trail_site(den+1)):
   var hunt: String = Wild.HABITATS[_field_index()][0] if den == 0 else hidden_den
   _enter_arena(hunt)
   return
 if _close_to(_trail_site(3),85):
  if revisit>=0:
   revisit=-1
   _load_scene()
  elif cleared:
   explorer.position = Campaign.EXIT
   super._interact()
   _scene_fade()
  elif _tracks_found():
   _enter_arena()
  else:
   _announce("Follow the footprints to record this region's tracks.")

func _reset_signatures() -> void:
 target_effects.clear()
 signature_wait = 0.0
 guard_time = 0.0
 cast_time = 0.0
 pulse_locked = false

func _start_encounter() -> void:
 _reset_signatures()
 super._start_encounter()

func _land_hit() -> void:
 if quest != Quest.COMBAT or _can_recruit(): return
 sounds.play("impact")
 _strike_with_effects(_basic_power())

func _strike_with_effects(power: int) -> void:
 var source: String = _species(partner_id).element
 var target: String = _species(_region().foe).element
 var bonus := 25 if exposed > 0.0 else 0
 exposed = 0.0
 var previous_phase := phase
 _damage_foe(Signatures.damage(power, source, target) + bonus + target_effects.take_mark(), Signatures.tint(source))
 if phase != previous_phase or quest != Quest.COMBAT or _can_recruit():
  target_effects.clear()
  pulse_locked = false

func _cast_signature() -> void:
 if quest != Quest.COMBAT or _can_recruit() or signature_wait > 0.0 or attack_wait > 0.0: return
 var move: Dictionary = Signatures.MOVES[partner_id]
 var in_reach := _close_to(opponent.position, float(move.reach))
 if not in_reach and not Signatures.defensive(move):
  _announce("Move closer to use " + str(move.name) + ".")
  return
 if not in_reach and move.effect == Signatures.Effect.MEND and ally_hp >= int(_species(partner_id).hp):
  _announce("Your partner is already at full health.")
  return
 attack_wait = 0.5
 signature_wait = float(move.cooldown)
 cast_time = Signatures.CAST_DURATION
 cast_move = move
 cast_from = explorer.position if Signatures.defensive(move) else partner.position
 cast_to = opponent.position
 var source: String = _species(partner_id).element
 var tint := Signatures.tint(source)
 signature_banner.text = str(move.name).to_upper()
 signature_banner.modulate = tint
 signature_banner.show()
 sounds.play("gate", 1.23)
 if in_reach:
  partner.hit(opponent.position - partner.position)
 pending_strike = create_tween()
 pending_strike.tween_callback(_resolve_signature.bind(move, in_reach, source, phase)).set_delay(0.17)

func _resolve_signature(move: Dictionary, in_reach: bool, source: String, starting_phase: int) -> void:
 if quest != Quest.COMBAT or phase != starting_phase or _can_recruit(): return
 var tint := Signatures.tint(source)
 signature_flash.color = Color(tint, 0.14)
 _signature_impact(tint, in_reach)
 if in_reach:
  cast_to = opponent.position
  var previous_phase := phase
  _strike_with_effects(int(move.power) + mini(chapter, 5) * 2)
  if quest == Quest.COMBAT and phase == previous_phase and not _can_recruit():
   target_effects.apply(move)
   if move.effect == Signatures.Effect.STAGGER:
    enemy_wait += float(move.extra)
    pulse_locked = false
  if quest != Quest.COMBAT: return
 match move.effect:
  Signatures.Effect.GUARD: guard_time = float(move.extra)
  Signatures.Effect.MEND: ally_hp = mini(int(_species(partner_id).hp), ally_hp + int(move.extra))
 sounds.play("ward" if Signatures.defensive(move) else "dash", 0.91 if source == "Stone" else 1.15)
 _announce(_species(partner_id).name + " used " + str(move.name) + ".")

func _signature_impact(tint: Color, hit_target: bool) -> void:
 _burst(opponent.position - Vector2(0, 23) if hit_target else explorer.position, tint, 28)
 if hit_target:
  sounds.play("impact", 0.85)

func _clear_encounter() -> void:
 bonds[partner_id] = int(bonds.get(partner_id,0)) + 1
 sounds.play("recruit")
 if wild_id.is_empty():
  super._clear_encounter()
  _read_story("victory", chapter)
  return
 if not roster.has(wild_id):
  roster.append(wild_id)
  if not seen.has(wild_id): seen.append(wild_id)
  _announce(_species(wild_id).name + " joined your sanctuary.")
 else:
  _announce("Hunt complete. Your partner gained bond.")
 quest = Quest.CLEAR
 opponent.hide()
 _burst(opponent.position - Vector2(0,27), GOLD, 27)
 _save()

func _recover() -> void:
 if recover_wait <= 0: sounds.play("ward")
 super._recover()

func _attack() -> void:
 var before := attack_wait
 super._attack()
 if attack_wait > before: sounds.play("dash")

func _dodge() -> void:
 var before := dodge_wait
 super._dodge()
 if dodge_wait > before: sounds.play("dash")

func _tick_battle(delta: float) -> void:
 signature_wait = maxf(0.0, signature_wait - delta)
 guard_time = maxf(0.0, guard_time - delta)
 var previous_phase := phase
 var burned := target_effects.tick(delta)
 if burned > 0 and not _can_recruit():
  _damage_foe(burned, Signatures.tint("Ember"))
  if phase != previous_phase or quest != Quest.COMBAT or _can_recruit():
   target_effects.clear()
   pulse_locked = false
   return
 if _can_recruit(): return
 var clock_step := delta * (0.52 if target_effects.snare > 0.0 else 1.0)
 if enemy_wait - clock_step < 0.66 and _boss_move().get("aimed", false) and not pulse_locked:
  aimed_pulse = explorer.position
  pulse_locked = true
 var pulsed := enemy_wait <= clock_step
 if pulsed: sounds.play("pulse")
 super._tick_battle(clock_step)
 if pulsed: pulse_locked = false

func _boss_move() -> Dictionary:
 return Signatures.BOSS_MOVES.get(_region().foe, {})

func _pulse_center() -> Vector2:
 return aimed_pulse if pulse_locked else super._pulse_center()

func _pulse_radius() -> float:
 return float(_boss_move().get("radius", PULSE_RADIUS))

func _pulse_inner() -> float:
 return float(_boss_move().get("inner", 0.0))

func _pulse_tint() -> Color:
 return Signatures.tint(_species(_region().foe).element)

func _block_pulse() -> bool:
 if not pulse_locked and _cover_blocks(explorer.position, opponent.position):
  _announce("Stone cover blocked the pulse.")
  return true
 if guard_time <= 0.0: return false
 guard_time = 0.0
 sounds.play("ward")
 _burst(explorer.position, Signatures.tint(_species(partner_id).element), 18)
 _announce("Your Wildkin's guard blocked the pulse.")
 return true

func _cover_blocks(a: Vector2, b: Vector2) -> bool:
 if not in_arena: return false
 var center := Wild.COVER
 var nearest := Geometry2D.get_closest_point_to_segment(center,a,b)
 return nearest.distance_to(center) < 34.0 and a.distance_to(center) > 29 and b.distance_to(center) > 29

func _advance_actor(from: Vector2, to: Vector2) -> Vector2:
 if not in_arena and not in_haven:
  return terrain.resolve_motion(from, to)
 return super._advance_actor(from, to)

func _clamp_field(point: Vector2) -> Vector2:
 if in_haven:
  return point.clamp(Vector2(116, 374), Vector2(1100, 682))
 var at := super._clamp_field(point)
 var cover := Rect2(Wild.COVER-COVER_SIZE*.5,COVER_SIZE)
 if cover.has_point(at):
  var offset := at-Wild.COVER
  if absf(offset.x)/36.0 > absf(offset.y)/20.0: at.x = Wild.COVER.x + (36.0 if offset.x>=0 else -36.0)
  else: at.y = Wild.COVER.y + (20.0 if offset.y>=0 else -20.0)
 return at

func _motion() -> Vector2:
 return Vector2.ZERO if atlas_panel.visible or narrative.visible else super._motion()

func _process(delta: float) -> void:
 exposed = maxf(0,exposed-delta)
 cast_time = maxf(0.0, cast_time - delta)
 signature_banner.visible = cast_time > 0.25 and in_arena
 signature_banner.modulate.a = clampf((cast_time - 0.25) * 5.0, 0.0, 1.0)
 signature_flash.color.a = move_toward(signature_flash.color.a, 0.0, delta * 1.4)
 var previous := partner.position
 super._process(delta)
 if quest != Quest.MEET and partner.strike_time <= 0.0 and not in_haven:
  var goal := explorer.position + Vector2(-explorer.direction * 57, 12) if in_arena else _trail_follow_target()
  var gap := goal - previous
  var wanted := gap.normalized() * minf(268.0, maxf(0.0, (gap.length() - 10.0) * 7.0))
  partner_velocity = partner_velocity.move_toward(wanted, delta * 1120.0)
  partner.position = _advance_actor(previous, previous + partner_velocity * delta)
  partner.walking = partner.position.distance_squared_to(previous) > 0.025
  if partner.walking:
   partner.look(partner.position - previous)
 if trail_camera.enabled:
  trail_camera.position = explorer.position
  _animate_wildlife(delta)
 if explorer.walking:
  footstep -= delta
  if footstep <= 0.0:
   var on_bridge := not in_arena and not in_haven and absf(explorer.position.y - TrailWorld.CROSSING.y) < 56.0 and absf(explorer.position.x - TrailWorld.CROSSING.x) < 132.0
   sounds.play("stone_step" if in_arena or on_bridge else "grass_step", randf_range(.87, 1.12))
   footstep=.32
 else:
  footstep=.08
 if in_arena and quest == Quest.COMBAT and not journal.visible and not _can_recruit() and enemy_wait > .72:
  wander_clock -= delta
  if wander_clock <= 0.0:
   wander_clock=randf_range(.85,1.6)
   var p := explorer.position
   var away := (opponent.position-p).normalized()
   if away == Vector2.ZERO: away=Vector2.RIGHT
   wander_goal=_clamp_field(p+away*randf_range(106.0,147.0)+Vector2(randf_range(-39,39),randf_range(-29,29)))
  var d := wander_goal-opponent.position
  opponent.walking=d.length()>7
  var stride := (47.0 + phase * 14.0) * (0.52 if target_effects.snare > 0.0 else 1.0)
  opponent.position = opponent.position.move_toward(wander_goal, delta * stride)
  if absf(d.x)>8: opponent.direction=signf(d.x)
 else:
  opponent.walking=false
 if in_haven:
  for actor in herd.get_children():
   var origin: Vector2 = actor.get_meta("pen_point")
   var i := actor.get_index()
   var beat := time * (0.34 + (i % 4) * 0.06) + i * 1.91
   var destination := origin + Vector2(sin(beat) * 24.0, cos(beat * 1.36) * 14.0)
   var before: Vector2 = actor.position
   actor.position = before.move_toward(destination, delta * 35.0)
   actor.walking = actor.position.distance_to(before) > delta * 4.0
   if actor.walking: actor.look(actor.position - before)

func _trail_follow_target() -> Vector2:
 if footpath.is_empty() or explorer.position.distance_to(footpath.back()) > 11.0:
  footpath.append(explorer.position)
 while footpath.size() > 22:
  footpath.pop_front()
 var remaining := FOLLOW_TRAIL_DISTANCE
 var newer := explorer.position
 for i in range(footpath.size() - 1, -1, -1):
  var older := footpath[i]
  var span := newer.distance_to(older)
  if span >= remaining:
   var rest := newer.lerp(older, remaining / maxf(0.1, span))
   if rest.distance_to(explorer.position) > 39.0:
    return rest
   break
  remaining -= span
  newer = older
 var rest := explorer.position - explorer.heading * FOLLOW_TRAIL_DISTANCE
 if terrain.can_walk(rest): return rest
 var flank := explorer.heading.orthogonal() * 49.0
 if terrain.can_walk(explorer.position + flank): return explorer.position + flank
 if terrain.can_walk(explorer.position - flank): return explorer.position - flank
 return partner.position

func _populate_wildlife() -> void:
 for actor in wildlife.get_children():
  wildlife.remove_child(actor)
  actor.queue_free()
 if quest == Quest.MEET:
  return
 wildlife.show()
 for index in range(2):
  var id: String = Wild.HABITATS[_field_index()][0] if index == 0 else hidden_den
  var info := _species(id)
  var actor := Actor.new()
  wildlife.add_child(actor)
  actor.configure(_poses(info.sprites), info.height)
  actor.hovering = id in ["lanternmoth", "moonveil"]
  actor.set_meta("species_id", id)
  actor.modulate.a = 0.0
  actor.hide()

func _animate_wildlife(delta: float = 0.016) -> void:
 if wildlife.get_child_count() == 0 and quest != Quest.MEET:
  _populate_wildlife()
 for actor in wildlife.get_children():
  var slot := actor.get_index()
  var den := _trail_site(slot + 1)
  var distance := explorer.position.distance_to(den)
  var target_alpha := smoothstep(HEAR_DEN_DISTANCE + 90.0, HEAR_DEN_DISTANCE - 70.0, distance)
  actor.modulate.a = move_toward(float(actor.modulate.a), target_alpha, delta * 2.6)
  actor.visible = actor.modulate.a > 0.01
  var turn := time * (0.72 + slot * 0.10) + slot
  var at := den + Vector2(cos(turn) * 49.0, sin(turn * 1.1) * 27.0)
  var before: Vector2 = actor.position
  actor.position = at if terrain.can_walk(at) else den
  var locomotion: Vector2 = actor.position - before
  if locomotion.length_squared() > 0.025: actor.look(locomotion)
  actor.walking = actor.visible and locomotion.length_squared() > 0.025
  var species_id := str(actor.get_meta("species_id"))
  if distance < 125.0 and not seen.has(species_id):
   seen.append(species_id)
   _announce("Field Guide updated · " + str(_species(species_id).name))
   _save()

func _place_story_site() -> void:
 var index := _field_index()
 var chapter_story := Story.record(index)
 var first := Vector2(448, 756) if index == 0 else _trail_site(0) + Vector2(-145, 72)
 story_site = first if terrain.can_walk(first) else terrain.return_approach(0)
 story_actor.position = story_site + Vector2(0, -16)
 story_actor.visible = str(chapter_story.speaker) == "Keeper Rowan"
 if story_actor.visible:
  terrain.blockers.append(Rect2(story_actor.position - Vector2(17, 12), Vector2(34, 26)))
 else:
  terrain.add_story_relay(story_site + Vector2(0, -12))

func _read_story(kind: String, at_chapter: int) -> void:
 var record := Story.record(at_chapter)
 var speaker: String = record.speaker if kind == "intro" else "Trail notes" if kind == "clue" else "Expedition journal"
 var portrait: Texture2D = rowan_portrait if kind == "intro" and speaker == "Keeper Rowan" else null
 journal.hide()
 atlas_panel.hide()
 narrative.present(record.title, speaker, record[kind], portrait)
 story_log["%s:%d" % [kind, at_chapter]] = true
 _save()

func _open_story_journal() -> void:
 var pages: Array[String] = []
 for index in range(chapter + 1):
  var record := Story.record(index)
  for beat in ["intro", "clue", "victory"]:
   var key := "%s:%d" % [beat, index]
   var available: bool = story_log.has(key) or index < chapter or (beat == "clue" and trail_log.has(str(index))) or (beat == "victory" and cleared)
   if available:
    for line in record[beat]:
     pages.append("%s\n%s" % [record.title, line])
 if pages.is_empty():
  pages.append("Find %s to start a record of the expedition." % Story.record(_field_index()).site)
 narrative.present("The Wildheart Expedition", "Expedition journal", pages, null)

func _scene_fade() -> void:
 if transition_tween and transition_tween.is_valid():
  transition_tween.kill()
 transition.color.a = 0.93
 transition_tween = create_tween()
 transition_tween.tween_property(transition, "color:a", 0.0, 0.36).set_trans(Tween.TRANS_SINE)

func _catalog() -> Array[Dictionary]:
 var records: Array[Dictionary] = []
 var order: Array = Campaign.SPECIES.keys() + Wild.EXTRA.keys()
 for id in order:
  var info := _species(id)
  var base_id := str(Wild.EVOLUTION.find_key(id)) if Wild.EVOLUTION.values().has(id) else str(id)
  var family := ""
  if Wild.EVOLUTION.has(id):
   var next := _species(Wild.EVOLUTION[id])
   family = "%s → %s   ·   Evolve at Moonwell after %d bond victories." % [info.name, next.name, Wild.EVOLVE_BOND]
  elif base_id != id:
   family = "%s → %s   ·   Evolved form" % [_species(base_id).name, info.name]
  var is_companion := Signatures.MOVES.has(id)
  var move: Dictionary = Signatures.MOVES[id] if is_companion else Signatures.BOSS_MOVES[id]
  var picture: Texture2D = _poses(info.sprites)[0]
  if id == "cindlet":
   var frames := VisualArt.character("cindlet", 4, 2)
   if not frames.is_empty(): picture = frames[0]
  records.append({
   "id":id, "number":records.size() + 1, "name":info.name, "texture":picture,
   "element":info.element, "tint":Signatures.tint(info.element), "lore":info.lore,
   "habitat":("Habitat · " + str(Story.HABITAT.get(base_id, "Unmapped"))),
   "stats":("%d HP   ·   %d Attack" % [info.hp, info.power]) if is_companion else "Guardian",
   "move":move.name, "description":Signatures.description(move) if is_companion else move.detail,
   "timing":("%.1fs cooldown   ·   %d range" % [move.cooldown, move.reach]) if is_companion else "Boss attack",
   "family":family
  })
 return records

func _refresh_guide() -> void:
 if journal.visible:
  guide.refresh(seen, roster, partner_id, not in_arena)

func _deploy_from_guide(id: String) -> void:
 var slot := roster.find(id)
 if not in_arena and slot >= 0:
  _deploy(slot)
  if in_haven: _populate_haven()

func _deploy(slot: int) -> void:
 super._deploy(slot)
 _refresh_guide()

func _open_atlas() -> void:
 journal.hide()
 atlas_panel.show()
 for child in atlas_routes.get_children():
  atlas_routes.remove_child(child)
  child.queue_free()
 var regions := {}
 for index in range(chapter+1):
  var label_text: String=Campaign.CHAPTERS[index].region
  if regions.has(label_text):
   continue
  regions[label_text]=true
  var b:=Button.new()
  b.text=label_text + ("   ·   Current expedition" if label_text==Campaign.CHAPTERS[chapter].region else "")
  b.focus_mode=Control.FOCUS_NONE
  b.custom_minimum_size=Vector2(0,35)
  b.pressed.connect(_revisit.bind(index))
  atlas_routes.add_child(b)

func _revisit(index: int) -> void:
 revisit=-1 if Campaign.CHAPTERS[index].region==Campaign.CHAPTERS[chapter].region else index
 atlas_panel.hide()
 _load_scene()
 _scene_fade()

func _open_haven() -> void:
 trail_return = explorer.position
 in_haven=true
 journal.hide()
 enclosure.show()
 _activate_room(0, true)
 sounds.set_ambience("stream")
 opponent.hide()
 partner.hide()
 explorer.position = Vector2(209,535)
 _populate_haven()

func _populate_haven() -> void:
 for child in herd.get_children(): herd.remove_child(child); child.queue_free()
 for row in herd_list.get_children(): herd_list.remove_child(row); row.queue_free()
 for id in roster:
  var info := _species(id)
  var slot := roster.find(id)
  var actor := Actor.new()
  herd.add_child(actor)
  actor.configure(_poses(info.sprites), minf(85, info.height))
  if id == "cindlet":
   actor.set_creature_cycle(VisualArt.character("cindlet", 4, 2), minf(85, info.height), VisualArt.character("cindlet_vertical", 4, 2))
  actor.hovering = id in ["lanternmoth", "moonveil"]
  actor.position = Vector2(299 + (slot % 5) * 109, 406 + floori(slot / 5.0) * 68)
  actor.set_meta("pen_point", actor.position)
  actor.direction=1 if slot%2==0 else -1
  var row := HBoxContainer.new()
  herd_list.add_child(row)
  var deploy := Button.new()
  deploy.text = "%s  %s" % [info.name,"• Active" if id==partner_id else "• Deploy"]
  deploy.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  deploy.focus_mode=Control.FOCUS_NONE
  deploy.disabled=id==partner_id
  deploy.pressed.connect(func(): _deploy(slot); _populate_haven())
  row.add_child(deploy)
  if Wild.EVOLUTION.has(id):
   var evolve := Button.new()
   var bond := int(bonds.get(id,0))
   evolve.text = "Evolve" if bond>=Wild.EVOLVE_BOND else "%d/%d bond" % [bond,Wild.EVOLVE_BOND]
   evolve.disabled=bond<Wild.EVOLVE_BOND or roster.has(Wild.EVOLUTION[id])
   if roster.has(Wild.EVOLUTION[id]): evolve.text="Form unlocked"
   evolve.focus_mode=Control.FOCUS_NONE
   evolve.pressed.connect(func(): _evolve(id))
   row.add_child(evolve)
 haven_readout.text = "%d companions in your sanctuary" % roster.size()
 herd.show()

func _evolve(id: String) -> void:
 if not in_haven or not roster.has(id) or not Wild.EVOLUTION.has(id) or int(bonds.get(id,0))<Wild.EVOLVE_BOND:
  return
 var form: String = Wild.EVOLUTION[id]
 if roster.has(form): return
 roster.append(form)
 seen.append(form)
 partner_id=form
 _apply_partner()
 _save()
 sounds.play("evolve")
 _populate_haven()
 _announce(_species(id).name + " unlocked " + _species(form).name + ".")

func _apply_partner() -> void:
 super._apply_partner()
 if partner_id == "cindlet":
  partner.set_creature_cycle(VisualArt.character("cindlet", 4, 2), float(_species(partner_id).height), VisualArt.character("cindlet_vertical", 4, 2))
 partner.visible = not in_haven
 partner.hovering = partner_id in ["lanternmoth", "moonveil"]
 partner.hop_height = 2.5 if _species(partner_id).element == "Stone" else 6.0

func _build_hud() -> void:
 super._build_hud()
 battle.position.y = 86
 battle.size.y += 25
 signature_label = _label(battle, "", Vector2(20,128), Vector2(245,25), 14, MINT)
 journal.position = Vector2(67, 76)
 journal.size = Vector2(FieldGuide.WIDTH, FieldGuide.HEIGHT)
 for child in journal.get_children(): child.hide()
 journal.add_child(guide)
 guide.set_catalog(_catalog())
 guide.deploy_requested.connect(_deploy_from_guide)
 guide.closed.connect(journal.hide)
 journal.visibility_changed.connect(_refresh_guide)
 var layer := CanvasLayer.new()
 layer.layer = 4
 add_child(layer)
 var overlays := CanvasLayer.new()
 overlays.layer = 6
 add_child(overlays)
 transition = ColorRect.new()
 transition.color = Color(0.03, 0.06, 0.09, 0.0)
 transition.size = Vector2(1152, 768)
 transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
 overlays.add_child(transition)
 signature_flash = ColorRect.new()
 signature_flash.size = Vector2(1152, 768)
 signature_flash.color = Color.TRANSPARENT
 signature_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
 overlays.add_child(signature_flash)
 signature_banner = _label(overlays, "", Vector2(282, 158), Vector2(588, 60), 36, GOLD, true)
 signature_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 signature_banner.add_theme_color_override("font_outline_color", INK)
 signature_banner.add_theme_constant_override("outline_size", 10)
 signature_banner.hide()
 overlays.add_child(narrative)
 enclosure = _panel(layer,Vector2(796,145),Vector2(328,412))
 _label(enclosure,"Moonwell Sanctuary",Vector2(16,10),Vector2(295,34),24,GOLD,true)
 haven_readout=_label(enclosure,"",Vector2(16,48),Vector2(295,25),14,MINT)
 var scroll := ScrollContainer.new()
 scroll.position=Vector2(16,82)
 scroll.size=Vector2(298,305)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 enclosure.add_child(scroll)
 herd_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 scroll.add_child(herd_list)
 enclosure.hide()
 atlas_panel=_panel(layer,Vector2(340,150),Vector2(472,397))
 _label(atlas_panel,"Wayfarer Atlas",Vector2(18,10),Vector2(432,36),25,GOLD,true)
 _label(atlas_panel,"Revisit unlocked regions to scout their dens.",Vector2(18,47),Vector2(430,27),15,MINT)
 atlas_routes=VBoxContainer.new()
 atlas_routes.position=Vector2(18,87)
 atlas_routes.size=Vector2(434,260)
 atlas_panel.add_child(atlas_routes)
 _label(atlas_panel,"M / Esc  ·  Close",Vector2(18,353),Vector2(430,28),15,MINT)
 atlas_panel.hide()

func _update_hud() -> void:
 super._update_hud()
 quest_panel.visible = not journal.visible
 guide_button.visible = not journal.visible and not narrative.visible
 instructions_panel.visible = not journal.visible and not narrative.visible
 toast.visible = not journal.visible and not narrative.visible
 if wild_id.is_empty() and not in_haven:
  region_label.text = ("%s  /  %s" % [Campaign.CHAPTERS[_field_index()].region, Story.record(_field_index()).title]).to_upper()
 if in_haven:
  region_label.text="MOONWELL SANCTUARY"
  objective_label.text="Choose a partner for your next battle."
  hint.text="C / E  ·  Return to the trail"
  battle.hide()
 elif quest == Quest.MEET:
  objective_label.text = "Find Keeper Rowan or bond with Cindlet."
  if _close_to(story_site, 78.0): hint.text = "E · Speak to Keeper Rowan"
 elif not in_arena:
  if revisit >= 0: region_label.text = Campaign.CHAPTERS[revisit].region.to_upper() + "  /  WILDERNESS"
  if revisit>=0:
   objective_label.text="Explore the dens or return through the east gate."
  elif cleared and chapter == Campaign.CHAPTERS.size()-1:
   objective_label.text="The Wildheart’s Trial is complete."
  else:
   objective_label.text="Follow the Wildkin tracks." if not _tracks_found() and not cleared else "The east gate is open."
  if revisit < 0: region_label.text = ("%s  /  %s" % [Campaign.CHAPTERS[chapter].region, Story.record(chapter).title]).to_upper()
  hint.text="WASD · Move   T · Story   M · Atlas   C · Sanctuary   N · Co-op"
  if _close_to(story_site, 78.0): hint.text = "E · " + str(Story.record(_field_index()).site)
  elif _close_to(_trail_site(0)): hint.text="E · Examine tracks"
  elif _close_to(_trail_site(1)) or _close_to(_trail_site(2)): hint.text="E · Investigate the rustling den"
  elif _close_to(_trail_site(3),85) and (revisit>=0 or chapter<Campaign.CHAPTERS.size()-1 or not cleared): hint.text="E · Return to your expedition" if revisit >= 0 else "E · Continue" if cleared else "E · Enter arena" if _tracks_found() else "Find the tracks to unlock this arena"
 elif in_arena:
  if quest == Quest.CLEAR:
   objective_label.text="Wildkin recruited." if not wild_id.is_empty() else "Arena cleared."
   hint.text="E · Return to the trail"
  elif quest == Quest.EXPLORE:
   objective_label.text="Approach the Wildkin to retry."
   hint.text="V · Leave arena"
  elif not _can_recruit():
   if _close_to(Wild.SPRING) and not spring_used: hint.text="E · Drink from the spring   Space · Attack"
   elif _close_to(Wild.RUNE) and not rune_used: hint.text="E · Activate arena rune   Space · Attack"
   else: hint.text="Space · Attack   F · Signature   Shift · Dodge   Q · Heal   V · Leave"
  if quest == Quest.COMBAT:
   var move: Dictionary = Signatures.MOVES[partner_id]
   var readiness := "  %ds" % ceili(signature_wait) if signature_wait > 0.0 else "  [F]"
   signature_label.text = str(move.name) + readiness
   signature_label.modulate = Signatures.tint(_species(partner_id).element)
   var boss := _boss_move()
   if enemy_wait < 0.66 and not boss.is_empty() and not _can_recruit():
    encounter_label.text = str(boss.name)
 if narrative.visible: battle.hide()

func _marker(at: Vector2, tint: Color, title: String, opacity: float = 1.0) -> void:
 var color := Color(tint, opacity)
 draw_circle(at, 18, Color(tint, 0.13 * opacity), true, -1, true)
 draw_arc(at, 20, 0, TAU, 32, color, 2, true)
 var top := at + Vector2(0, -17 + sin(time * 3) * 4)
 draw_colored_polygon(PackedVector2Array([top+Vector2(0,-10),top+Vector2(7,0),top+Vector2(0,9),top+Vector2(-7,0)]), color)
 draw_string(ThemeDB.fallback_font, at+Vector2(-86,34), title, HORIZONTAL_ALIGNMENT_CENTER, 172, 13, Color(CREAM, opacity))

func _draw() -> void:
 super._draw()
 if not is_node_ready() or in_haven:
  return
 if not in_arena:
  _marker(story_site, GOLD, str(Story.record(_field_index()).site))
  if quest == Quest.MEET: return
  var tracks := _trail_site(0)
  if not _tracks_found():
   for i in range(1, 7):
    var print_at := tracks + Vector2(i * -19, i * 7 + (7 if i % 2 == 0 else -7))
    draw_circle(print_at,3.5,Color(MINT,.36),true,-1,true)
    draw_circle(print_at+Vector2(3,-3),1.4,Color(MINT,.54),true,-1,true)
  _marker(tracks,MINT if not _tracks_found() else Color("#a9baaa"),"Tracks")
  for slot in wildlife.get_child_count():
   var scout: Node2D = wildlife.get_child(slot)
   if scout.visible:
    _marker(_trail_site(slot + 1), Color("#b4e0a1"), "Rustling den", scout.modulate.a)
  if revisit>=0 or chapter<Campaign.CHAPTERS.size()-1 or not cleared:
   _marker(_trail_site(3),GOLD if revisit >= 0 or cleared or _tracks_found() else Color("#677784"),"East gate")
 elif quest == Quest.COMBAT:
  if cast_time > 0.0:
   Signatures.draw_cast(self, cast_move.effect, cast_from, cast_to, Signatures.tint(_species(partner_id).element), cast_time)
  if guard_time > 0.0:
   draw_arc(explorer.position, 27.0, 0, TAU, 36, Color(Signatures.tint(_species(partner_id).element), 0.64), 2, true)
  if target_effects.snare > 0.0 or target_effects.mark > 0.0:
   var tint := Color("#b7f484") if target_effects.snare > 0.0 else GOLD
   draw_arc(opponent.position, 23.0, 0, TAU, 32, Color(tint, 0.78), 2, true)
  _marker(Wild.COVER, Color("#9baea8"), "Cover")
  _marker(Wild.SPRING,Color("#86def0") if not spring_used else Color("#566670"),"Spring")
  _marker(Wild.RUNE,GOLD if not rune_used else Color("#566670"),"Rune")
