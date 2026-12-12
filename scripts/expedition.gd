extends "res://sunmeadow.gd"

const Wild = preload("res://scripts/wilderness.gd")
const Sounds = preload("res://scripts/soundscape.gd")
const FIELD_ZONE := Rect2(104, 336, 943, 307)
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
var partner_velocity := Vector2.ZERO
var footstep := 0.0
var herd := Node2D.new()
var enclosure: Panel
var herd_list := VBoxContainer.new()
var haven_readout: Label
var sounds := Sounds.new()
var wander_goal := Vector2.ZERO
var wander_clock := 0.0

func _ready() -> void:
 show_campaign_exit = false
 world.add_child(herd)
 herd.y_sort_enabled = true
 herd.hide()
 add_child(sounds)
 super._ready()

func _species(id: String) -> Dictionary:
 if not Wild.EXTRA.has(id):
  return super._species(id)
 var info: Dictionary = Wild.EXTRA[id].duplicate()
 info.sprites = ["creatures/" + id]
 return info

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
  "ending":ending,"roster":roster,"seen":seen,"partner":partner_id,"trail_log":trail_log,"bonds":bonds}):
  _announce("Save unavailable. Your progress is available this session.")

func _field_index() -> int:
 return chapter if revisit < 0 else revisit

func _trail_site(site: int) -> Vector2:
 return Wild.TRAIL_SITES[_field_index()][site]

func _set_art(path: String) -> void:
 painted_map.texture = load("res://art/" + path + ".jpg")
 painted_map.scale = Vector2(1152,768) / painted_map.texture.get_size()
 painted_map.modulate = Color.WHITE

func _load_scene() -> void:
 in_arena = false
 in_haven = false
 wild_id = ""
 herd.hide()
 if is_instance_valid(enclosure):
  enclosure.hide()
 super._load_scene()
 _set_art(Wild.field_art(_field_index()))
 hidden_den = Wild.HABITATS[_field_index()][1] if randf() >= .25 else Wild.ALTERNATE_DEN[_field_index()]
 sounds.set_ambience("stream" if _field_index() < 4 else "wind")
 opponent.hide()
 explorer.position = Campaign.ENTRY
 partner.position = Campaign.PARTNER
 partner_velocity = Vector2.ZERO
 wander_goal = Vector2.ZERO

func _enter_arena(id: String = "") -> void:
 if quest == Quest.MEET:
  return
 in_arena = true
 wild_id = id
 spring_used = false
 rune_used = false
 exposed = 0.0
 if wild_id.is_empty():
  _set_art(super._region().art)
 else:
  _set_art("regions/hollow" if _field_index() < 3 else Campaign.CHAPTERS[_field_index()].art)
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
 _load_scene()
 explorer.position = Vector2(779,515)
 partner.position = explorer.position + Vector2(-52,13)

func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo:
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
  if in_haven: _load_scene()
  elif not roster.is_empty(): _open_haven()
  return
 if event.physical_keycode == KEY_N and not in_arena:
  get_tree().change_scene_to_file("res://coop.tscn")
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
  _load_scene()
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
 if quest == Quest.MEET:
  super._interact()
  if quest != Quest.MEET: sounds.play("recruit")
  return
 if _close_to(_trail_site(0)):
  trail_log[str(_field_index())] = true
  _announce("Tracks recorded. The eastern arena gate is open.")
  sounds.play("ward")
  _save()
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
  elif _tracks_found():
   _enter_arena()
  else:
   _announce("Follow the footprints to record this region's tracks.")

func _land_hit() -> void:
 if quest != Quest.COMBAT: return
 sounds.play("impact")
 if exposed > 0:
  foe_hp = maxi(RECRUIT_THRESHOLD if _region().recruit else 1,foe_hp-25)
  exposed = 0.0
 super._land_hit()

func _clear_encounter() -> void:
 bonds[partner_id] = int(bonds.get(partner_id,0)) + 1
 sounds.play("recruit")
 if wild_id.is_empty():
  super._clear_encounter()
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
 if enemy_wait <= delta and not _can_recruit():
  sounds.play("pulse")
 var behind_cover := _cover_blocks(explorer.position,opponent.position)
 var no_hit := dodge_time
 if behind_cover:
  dodge_time = maxf(dodge_time,.001)
 super._tick_battle(delta)
 if behind_cover: dodge_time = no_hit

func _cover_blocks(a: Vector2, b: Vector2) -> bool:
 if not in_arena: return false
 var center := Wild.COVER
 var nearest := Geometry2D.get_closest_point_to_segment(center,a,b)
 return nearest.distance_to(center) < 34.0 and a.distance_to(center) > 29 and b.distance_to(center) > 29

func _clamp_field(point: Vector2) -> Vector2:
 if not in_arena:
  return point.clamp(FIELD_ZONE.position, FIELD_ZONE.end)
 var at := super._clamp_field(point)
 var cover := Rect2(Wild.COVER-COVER_SIZE*.5,COVER_SIZE)
 if cover.has_point(at):
  var offset := at-Wild.COVER
  if absf(offset.x)/36.0 > absf(offset.y)/20.0: at.x = Wild.COVER.x + (36.0 if offset.x>=0 else -36.0)
  else: at.y = Wild.COVER.y + (20.0 if offset.y>=0 else -20.0)
 return at

func _motion() -> Vector2:
 return Vector2.ZERO if atlas_panel.visible else super._motion()

func _process(delta: float) -> void:
 exposed = maxf(0,exposed-delta)
 var previous := partner.position
 super._process(delta)
 if quest != Quest.MEET and partner.strike_time <= 0.0 and not in_haven:
  var goal := explorer.position + Vector2(-explorer.direction*57,12)
  var gap := goal-previous
  var wanted := gap.normalized()*minf(245.0,maxf(0.0,(gap.length()-7.0)*6.5))
  partner_velocity = partner_velocity.move_toward(wanted, delta*930.0)
  partner.position = _clamp_field(previous+partner_velocity*delta)
  partner.walking = partner_velocity.length()>10.0
  if absf(partner_velocity.x)>16: partner.direction=signf(partner_velocity.x)
 if explorer.walking:
  footstep -= delta
  if footstep <= 0.0:
   sounds.play("stone_step" if in_arena else "grass_step",randf_range(.87,1.12))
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
  opponent.position=opponent.position.move_toward(wander_goal,delta*(47+phase*14))
  if absf(d.x)>8: opponent.direction=signf(d.x)
 else:
  opponent.walking=false
 if in_haven:
  for actor in herd.get_children():
   var i := actor.get_index()
   actor.position += Vector2(cos(time*(.50+i*.04)+i)*8,sin(time*.49+i)*4)*delta
   actor.walking = true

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

func _open_haven() -> void:
 in_haven=true
 journal.hide()
 enclosure.show()
 _set_art("regions/haven")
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
  actor.configure(_poses(info.sprites),minf(85,info.height))
  actor.hovering = id == "lanternmoth"
  actor.position=Vector2(345+(slot%4)*104, 432+floori(slot/4.0)*66)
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
 partner.visible = not in_haven
 partner.hovering = partner_id == "lanternmoth"
 partner.hop_height = 2.5 if _species(partner_id).element == "Stone" else 6.0

func _build_hud() -> void:
 super._build_hud()
 var guide_scroll := ScrollContainer.new()
 guide_scroll.position=Vector2(32,94)
 guide_scroll.size=Vector2(535,345)
 guide_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 journal.add_child(guide_scroll)
 journal_text.reparent(guide_scroll,false)
 journal_text.position=Vector2.ZERO
 journal_text.custom_minimum_size=Vector2(510,0)
 journal_text.add_theme_font_size_override("font_size",16)
 var layer := CanvasLayer.new()
 add_child(layer)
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
 if in_haven:
  region_label.text="MOONWELL SANCTUARY"
  objective_label.text="Choose a partner for your next battle."
  hint.text="C / E  ·  Return to the trail"
  battle.hide()
 elif not in_arena and quest != Quest.MEET:
  if revisit >= 0: region_label.text = Campaign.CHAPTERS[revisit].region.to_upper() + "  /  WILDERNESS"
  if revisit>=0:
   objective_label.text="Explore the dens or return through the east gate."
  elif cleared and chapter == Campaign.CHAPTERS.size()-1:
   objective_label.text="Crown earned. Expedition complete."
  else:
   objective_label.text="Trace the Wildkin tracks." if not _tracks_found() and not cleared else "The east gate is open."
  hint.text="WASD · Move   M · Atlas   C · Sanctuary   N · Co-op"
  if _close_to(_trail_site(0)): hint.text="E · Examine tracks"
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
   else: hint.text="Space · Attack   Shift · Dodge   Q · Heal   V · Leave"
 if journal.visible:
  var entries := PackedStringArray()
  for id in roster:
   var info := _species(id)
   entries.append("%s  ·  %s  ·  Bond %d%s" % [info.name,info.element,int(bonds.get(id,0)),"  [Active]" if id==partner_id else ""])
   entries.append(info.lore)
  entries.append("")
  entries.append("Field discoveries")
  for id in seen:
   if not roster.has(id):
    var record := _species(id)
    entries.append("%s · %s · Seen in the wild" % [record.name,record.element])
    entries.append(record.lore)
  entries.append("")
  entries.append("%d / %d discovered. Open the sanctuary [C] to deploy or evolve." % [seen.size(), Campaign.SPECIES.size()+Wild.EXTRA.size()])
  journal_text.text = "\n".join(entries)

func _marker(at: Vector2, tint: Color, title: String) -> void:
 draw_circle(at,18,Color(tint,.13),true,-1,true)
 draw_arc(at,20,0,TAU,32,tint,2,true)
 var top := at+Vector2(0,-17+sin(time*3)*4)
 draw_colored_polygon(PackedVector2Array([top+Vector2(0,-10),top+Vector2(7,0),top+Vector2(0,9),top+Vector2(-7,0)]),tint)
 draw_string(ThemeDB.fallback_font,at+Vector2(-46,32),title,HORIZONTAL_ALIGNMENT_CENTER,92,13,CREAM)

func _draw() -> void:
 super._draw()
 if not is_node_ready() or quest == Quest.MEET or in_haven:
  return
 if not in_arena:
  var tracks := _trail_site(0)
  if not _tracks_found():
   for i in range(1, 7):
    var print_at := tracks + Vector2(i * -19, i * 7 + (7 if i % 2 == 0 else -7))
    draw_circle(print_at,3.5,Color(MINT,.36),true,-1,true)
    draw_circle(print_at+Vector2(3,-3),1.4,Color(MINT,.54),true,-1,true)
  _marker(tracks,MINT if not _tracks_found() else Color("#a9baaa"),"Tracks")
  if _close_to(_trail_site(1),235): _marker(_trail_site(1),Color("#b4e0a1"),"Rustling den")
  if _close_to(_trail_site(2),235): _marker(_trail_site(2),Color("#b4e0a1"),"Rustling den")
  if revisit>=0 or chapter<Campaign.CHAPTERS.size()-1 or not cleared:
   _marker(_trail_site(3),GOLD if revisit >= 0 or cleared or _tracks_found() else Color("#677784"),"East gate")
 elif quest == Quest.COMBAT:
  var p := Wild.COVER
  draw_colored_polygon(PackedVector2Array([p+Vector2(-35,-13),p+Vector2(-17,-37),p+Vector2(23,-42),p+Vector2(37,-12),p+Vector2(33,12),p+Vector2(-30,15)]),Color("#344554"))
  draw_line(p+Vector2(-30,-13),p+Vector2(25,-22),Color("#708897"),4,true)
  _marker(Wild.SPRING,Color("#86def0") if not spring_used else Color("#566670"),"Spring")
  _marker(Wild.RUNE,GOLD if not rune_used else Color("#566670"),"Rune")
