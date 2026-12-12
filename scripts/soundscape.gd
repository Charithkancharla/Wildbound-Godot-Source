extends Node

var tracks := {}
var ambience := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var voice := 0
var current := ""

func _ready() -> void:
 add_child(ambience)
 ambience.volume_db=-14
 if DisplayServer.get_name() == "headless": return
 for i in range(8):
  var player := AudioStreamPlayer.new()
  player.volume_db=-8
  add_child(player)
  voices.append(player)

func _asset(id: String) -> AudioStream:
 if not tracks.has(id):
  tracks[id] = load("res://art/sound/" + id + ".wav")
 return tracks[id]

func play(id: String, pitch: float = 1.0) -> void:
 if voices.is_empty(): return
 var player := voices[voice]
 voice=(voice+1)%voices.size()
 player.stream=_asset(id)
 player.pitch_scale=pitch
 player.volume_db=-15 if id.ends_with("_step") else -8
 player.play()

func set_ambience(id: String) -> void:
 if id == current or voices.is_empty(): return
 current=id
 var source := _asset(id) as AudioStreamWAV
 if not source: return
 var loop := source.duplicate() as AudioStreamWAV
 loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
 loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
 ambience.stop()
 ambience.stream=loop
 ambience.play()

func _exit_tree() -> void:
 ambience.stop()
 for player in voices:
  player.stop()