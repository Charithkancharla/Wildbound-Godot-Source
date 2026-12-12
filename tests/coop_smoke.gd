extends SceneTree

const HUNT=preload("res://coop.tscn")
var view: Node
var host: bool

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var args:=OS.get_cmdline_user_args()
 host=args[0]=="host"
 view=HUNT.instantiate()
 root.add_child(view)
 if not host: view.active_partner = "brookwhisk"
 var port:=int(args[1])
 var result: Error=view.host_game(port) if host else view.join_game("127.0.0.1",port)
 if result!=OK:
  push_error("Could not start ENet: %s" % error_string(result))
  quit(1)
  return
 var end:=Time.get_ticks_msec()+13500
 var sent:=false
 while Time.get_ticks_msec()<end:
  if view.ready_to_play and view.peers.size()==2:
   if host:
    var ids: Array=view.peers.keys()
    var client:=int(ids[1] if ids[0]==1 else ids[0])
    view.peers[client].at=Vector2(787,485)
    if view.enemy_hp<250 and view.peers[client].companion=="brookwhisk":
     print("Host saw a connected client's strike change boss HP to ",view.enemy_hp)
     var disconnect_deadline := Time.get_ticks_msec()+3600
     while Time.get_ticks_msec()<disconnect_deadline and view.peers.has(client):
      await create_timer(.05).timeout
     if view.peers.has(client) or view.avatars.has(client) or view.ready_to_play:
      push_error("Host did not clear the disconnected guest.")
      quit(1)
      return
     quit(0)
     return
   elif not sent and view.peers[view.multiplayer.get_unique_id()].at.x>735:
    view.request_action.rpc_id(1,"strike")
    sent=true
   elif sent and view.enemy_hp<250 and view.peers[view.multiplayer.get_unique_id()].companion=="brookwhisk":
    print("Client received host's updated boss HP: ",view.enemy_hp)
    view._disconnect("Test complete")
    quit(0)
    return
  await create_timer(.09).timeout
 push_error("Multiplayer did not reach a shared hit.")
 quit(1)
