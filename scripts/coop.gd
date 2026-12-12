extends Node2D

const Actor = preload("res://actor.gd")
const Soundscape = preload("res://scripts/soundscape.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Wilderness = preload("res://scripts/wilderness.gd")
const Checkpoint = preload("res://scripts/checkpoint.gd")
const PORT := 27640
const FOE := Vector2(858, 485)
const ALTAR := Vector2(559, 568)
const FENCE := Rect2(105, 372, 950, 260)
const GOLD := Color("#efc070")
const BLUE := Color("#8ed7e6")

var peers: Dictionary = {}
var avatars: Dictionary = {}
var companions: Dictionary = {}
var drawn_forms: Dictionary = {}
var active_partner := "cindlet"
var players := Node2D.new()
var monster := Actor.new()
var host_status := "Host or join a two-player hunt."
var address := LineEdit.new()
var status := Label.new()
var tip := Label.new()
var panel := Panel.new()
var enemy_hp := 250
var enemy_clock := 2.6
var ward := 0.0
var spark := 0.0
var tick := 0.0
var won := false
var ready_to_play := false
var sound := Soundscape.new()

func _ready() -> void:
 var saved := str(Checkpoint.new().read_checkpoint().get("partner","cindlet"))
 if not _companion_data(saved).is_empty():
  active_partner = saved
 add_child(sound)
 sound.set_ambience("wind")
 var map := Sprite2D.new()
 map.texture = preload("res://art/regions/hollow.jpg")
 map.centered = false
 map.scale = Vector2(1152,768) / map.texture.get_size()
 map.z_index = -4
 add_child(map)
 players.y_sort_enabled = true
 add_child(players)
 players.add_child(monster)
 monster.configure(_poses(["creatures/crystmole"]),104)
 monster.position = FOE
 monster.hide()
 var ui := CanvasLayer.new()
 add_child(ui)
 panel.position = Vector2(20,20)
 panel.size = Vector2(508,119)
 var skin := StyleBoxFlat.new()
 skin.bg_color = Color("#101a28")
 skin.border_color = Color("#b88e55")
 skin.set_border_width_all(1)
 skin.set_corner_radius_all(6)
 panel.add_theme_stylebox_override("panel",skin)
 ui.add_child(panel)
 status.position = Vector2(16,9)
 status.add_theme_font_size_override("font_size",18)
 panel.add_child(status)
 address.position = Vector2(16,47)
 address.size = Vector2(194,36)
 address.text = "127.0.0.1"
 address.placeholder_text = "Host IP address"
 panel.add_child(address)
 _button(panel,"Host",Vector2(222,47),func(): host_game())
 _button(panel,"Join",Vector2(309,47),func(): join_game(address.text.strip_edges()))
 _button(panel,"Back",Vector2(396,47),_exit_game)
 tip.position = Vector2(16,87)
 panel.add_child(tip)
 multiplayer.peer_connected.connect(_player_joined)
 multiplayer.peer_disconnected.connect(_player_left)
 multiplayer.connected_to_server.connect(_connected)
 multiplayer.connection_failed.connect(func(): _disconnect("Could not connect. Check the IP and UDP port."))
 multiplayer.server_disconnected.connect(func(): _disconnect("The host left the hunt."))
 _refresh()

func _connected() -> void:
 host_status = "Connected. Waiting for the hunt."
 select_companion.rpc_id(1,active_partner)

func _companion_data(id: String) -> Dictionary:
 var info: Dictionary = Campaign.SPECIES.get(id,{})
 if Wilderness.EXTRA.has(id):
  info = Wilderness.EXTRA[id].duplicate()
  info.sprites = ["creatures/" + id]
 return info if info.has("power") else {}

@rpc("any_peer","call_remote","reliable")
func select_companion(id: String) -> void:
 if not multiplayer.is_server() or _companion_data(id).is_empty():
  return
 var peer := multiplayer.get_remote_sender_id()
 if peers.has(peer):
  peers[peer].companion = id

func _button(root: Node, title: String, at: Vector2, callback: Callable) -> void:
 var b := Button.new()
 b.text = title
 b.position = at
 b.size = Vector2(77,36)
 b.focus_mode = Control.FOCUS_NONE
 b.pressed.connect(callback)
 root.add_child(b)

func _poses(paths: Array) -> Array[Texture2D]:
 var result: Array[Texture2D] = []
 for path in paths:
  result.append(load("res://art/" + path + ".png"))
 return result

func host_game(port: int = PORT) -> Error:
 if multiplayer.multiplayer_peer is ENetMultiplayerPeer: return ERR_ALREADY_IN_USE
 var socket := ENetMultiplayerPeer.new()
 var result := socket.create_server(port, 1)
 if result != OK:
  host_status = "Could not open the host port."
  return result
 multiplayer.multiplayer_peer = socket
 _player_joined(1)
 peers[1].companion = active_partner
 host_status = "Hosting · UDP %d · waiting for one explorer" % port
 return OK

func join_game(ip: String, port: int = PORT) -> Error:
 if ip.is_empty():
  host_status = "Enter the host's IP address."
  return ERR_INVALID_PARAMETER
 if multiplayer.multiplayer_peer is ENetMultiplayerPeer: return ERR_ALREADY_IN_USE
 var socket := ENetMultiplayerPeer.new()
 var result := socket.create_client(ip, port)
 if result != OK:
  host_status = "Could not start a connection."
  return result
 multiplayer.multiplayer_peer = socket
 host_status = "Connecting…"
 return OK

func _exit_game() -> void:
 _disconnect("")
 get_tree().change_scene_to_file("res://sunmeadow.tscn")

func _disconnect(message: String) -> void:
 if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
  multiplayer.multiplayer_peer.close()
 multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
 peers.clear()
 _sync_avatars({})
 ready_to_play = false
 monster.hide()
 host_status = message

func _player_joined(id: int) -> void:
 if not multiplayer.is_server():
  return
 var slot := peers.size()
 peers[id] = {"at":Vector2(228+slot*105,500),"face":1.0,"moving":false,"motion":Vector2.ZERO,"hp":100,"wait":0.0,"companion":"cindlet"}
 if peers.size() == 2:
  _round_reset()

func _player_left(id: int) -> void:
 if multiplayer.is_server():
  peers.erase(id)
  _sync_avatars(peers)
  ready_to_play = false
  host_status = "Partner disconnected. Waiting for another explorer."

func _round_reset() -> void:
 enemy_hp = 250
 enemy_clock = 2.6
 ward = 0.0
 won = false
 ready_to_play = true
 var slot := 0
 for id in peers:
  peers[id].hp = 100
  peers[id].at = Vector2(228 + slot * 105,500)
  peers[id].motion = Vector2.ZERO
  peers[id].wait = 0.0
  slot += 1

func _process(delta: float) -> void:
 spark = maxf(0.0,spark-delta)
 if not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
  _refresh()
  return
 tick += delta
 if ready_to_play:
  var movement := _motion()
  if multiplayer.is_server():
   _input_for(1,movement)
  elif tick >= .05:
   submit_input.rpc_id(1,movement)
 if multiplayer.is_server():
  _simulate(delta)
  if tick >= .05:
   snapshot.rpc(peers,enemy_hp,enemy_clock,ward,ready_to_play,won)
   _sync_avatars(peers)
 _move_avatars(delta)
 if tick >= .05:
  tick = 0
 _refresh()
 queue_redraw()

func _motion() -> Vector2:
 var x := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
 var y := int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
 return Vector2(x,y).normalized()

func _input_for(id: int, move: Vector2) -> void:
 if peers.has(id) and move.is_finite():
  peers[id].motion = move.limit_length(1.0)

@rpc("any_peer","call_remote","unreliable")
func submit_input(move: Vector2) -> void:
 if multiplayer.is_server():
  _input_for(multiplayer.get_remote_sender_id(),move)

func _unhandled_key_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo:
  return
 var command := ""
 match event.physical_keycode:
  KEY_SPACE: command = "strike"
  KEY_E: command = "ward"
  KEY_R: command = "replay"
 if command.is_empty() or not ready_to_play:
  return
 if multiplayer.is_server():
  _command(1,command)
 else:
  request_action.rpc_id(1,command)

@rpc("any_peer","call_remote","reliable")
func request_action(action: String) -> void:
 if multiplayer.is_server():
  _command(multiplayer.get_remote_sender_id(),action)

func _command(id: int, action: String) -> void:
 if not ready_to_play or not peers.has(id):
  return
 if action == "replay" and won and id == 1:
  _round_reset()
  return
 var player: Dictionary = peers[id]
 if won or player.hp <= 0 or player.wait > 0:
  return
 if action == "ward" and player.at.distance_to(ALTAR) < 72 and ward <= 0:
  player.wait = 0.5
  ward = 5.0
  _cue.rpc("ward")
  return
 if action != "strike" or player.at.distance_to(FOE) > 173:
  return
 player.wait = .7
 enemy_hp = maxi(0,enemy_hp-(33 if ward > 0 else 21))
 _hit.rpc(id)
 if enemy_hp == 0:
  won = true
  host_status = "Hunt complete. The host can press R to replay."

@rpc("authority","call_local","reliable")
func _hit(id: int) -> void:
 spark = .25
 sound.play("impact")
 monster.flash_time = .24
 if companions.has(id):
  companions[id].hit(FOE - companions[id].position)

@rpc("authority","call_local","reliable")
func _cue(event: String) -> void:
 sound.play(event)

func _simulate(delta: float) -> void:
 if not ready_to_play or won:
  return
 ward = maxf(0.0,ward-delta)
 enemy_clock -= delta
 var pulse := enemy_clock <= 0.0
 if pulse:
  enemy_clock = 2.35
  _cue.rpc("pulse")
 var survived := false
 for id in peers:
  var player: Dictionary = peers[id]
  player.wait = maxf(0,player.wait-delta)
  if player.hp > 0:
   var move: Vector2 = player.motion
   var at: Vector2 = player.at
   player.at = (at + move*219.0*delta).clamp(FENCE.position,FENCE.end)
   player.moving = move.length_squared() > .01
   if absf(move.x) > .03: player.face = signf(move.x)
   if pulse and player.at.distance_to(FOE) < 154 and ward <= 0:
    player.hp = maxi(0,player.hp-21)
  else:
   player.moving = false
  survived = survived or player.hp > 0
 if not survived:
  _round_reset()

@rpc("authority","call_remote","unreliable_ordered")
func snapshot(data: Dictionary, hp: int, timer: float, shield: float, active: bool, victory: bool) -> void:
 peers = data
 enemy_hp = hp
 enemy_clock = timer
 ward = shield
 ready_to_play = active
 won = victory
 _sync_avatars(data)

func _sync_avatars(data: Dictionary) -> void:
 for id in avatars.keys():
  if not data.has(id):
   avatars[id].queue_free()
   companions[id].queue_free()
   avatars.erase(id)
   companions.erase(id)
   drawn_forms.erase(id)
 for id in data:
  if not avatars.has(id):
   var explorer := Actor.new()
   players.add_child(explorer)
   explorer.configure(_poses(["eclipse/explorer_idle","eclipse/explorer_run_a","eclipse/explorer_run_b"]),97)
   if id != 1: explorer.modulate = Color("#b7d5ff")
   explorer.position = data[id].at
   avatars[id] = explorer
   var companion := Actor.new()
   players.add_child(companion)
   companion.position = explorer.position + Vector2(-37,12)
   companions[id] = companion
  var form: String = data[id].companion
  if drawn_forms.get(id) != form:
   var info := _companion_data(form)
   if info.is_empty(): info = _companion_data("cindlet")
   companions[id].configure(_poses(info.sprites),info.height)
   companions[id].hovering = form == "lanternmoth"
   drawn_forms[id] = form
 monster.visible = ready_to_play and not won

func _move_avatars(delta: float) -> void:
 for id in avatars:
  var explorer: Node2D = avatars[id]
  var companion: Node2D = companions[id]
  var data: Dictionary = peers[id]
  var target: Vector2 = data.at
  if explorer.position.distance_squared_to(target) > 180.0 * 180.0:
   explorer.position = target
   companion.position = target + Vector2(-data.face*37.0,12)
  else:
   explorer.position = explorer.position.lerp(target,1.0-exp(-25.0*delta))
  explorer.walking = data.moving and ready_to_play and not won
  explorer.direction = data.face
  explorer.modulate.a = 1.0 if data.hp > 0 else .38
  var follow := explorer.position + Vector2(-data.face*42.0,12)
  companion.walking = companion.position.distance_squared_to(follow)>70.0
  companion.position = companion.position.lerp(follow,1.0-exp(-9.0*delta))
  if companion.strike_time <= 0.0: companion.direction = data.face
  companion.modulate.a = explorer.modulate.a

func _refresh() -> void:
 var my_id := multiplayer.get_unique_id()
 address.visible = not ready_to_play
 var hp := int(peers.get(my_id,{}).get("hp",100))
 status.text = "Hunt complete" if won else "Crystmole %d / 250   ·   Your HP %d" % [enemy_hp,hp] if ready_to_play else host_status
 tip.text = "WASD · Move     Space · Strike     E · Ward     R · Host replay" if ready_to_play else "Direct IP connection · 2 players"

func _draw() -> void:
 if not ready_to_play or won:
  return
 draw_circle(ALTAR,21.0,Color(0.23,0.73,0.88,0.18),true,-1,true)
 draw_arc(ALTAR,24.0,0,TAU,38,BLUE if ward > 0 else GOLD,2,true)
 draw_colored_polygon(PackedVector2Array([ALTAR+Vector2(0,-23),ALTAR+Vector2(10,-8),ALTAR+Vector2(0,1),ALTAR+Vector2(-10,-8)]),BLUE)
 if enemy_clock < .65 or spark > 0:
  draw_set_transform(FOE,0,Vector2(1.0,.55))
  draw_arc(Vector2.ZERO,154,0,TAU,64,Color(0.82,0.43,1.0,.70) if spark <= 0 else GOLD,3,true)
  draw_set_transform(Vector2.ZERO)
