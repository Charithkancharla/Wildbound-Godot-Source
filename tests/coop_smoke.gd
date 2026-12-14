extends SceneTree

const HUNT = preload("res://coop.tscn")
var view: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var host := args[0] == "host"
	view = HUNT.instantiate()
	root.add_child(view)
	if not host:
		view.active_partner = "brookwhisk"
	var port := int(args[1])
	var result: Error = view.host_game(port) if host else view.join_game("127.0.0.1", port)
	if result != OK:
		push_error("Could not start ENet: %s" % error_string(result))
		quit(1)
		return
	var deadline := Time.get_ticks_msec() + 13500
	var sent_strike := false
	var sent_signature := false
	var injured := false
	while Time.get_ticks_msec() < deadline:
		if not view.ready_to_play or view.peers.size() != 2:
			await create_timer(0.05).timeout
			continue
		if host:
			var ids: Array = view.peers.keys()
			var client := int(ids[1] if ids[0] == 1 else ids[0])
			var guest: Dictionary = view.peers[client]
			guest.at = Vector2(787, 485)
			if view.enemy_hp == 232 and not injured:
				guest.hp = 55
				injured = true
			if view.enemy_hp == 215 and guest.hp == 77 and guest.signature_wait > 0.0:
				print("Host verified Brookwhisk's basic strike and Springwater Surge, including its heal and cooldown.")
				var disconnect_deadline := Time.get_ticks_msec() + 3600
				while Time.get_ticks_msec() < disconnect_deadline and view.peers.has(client):
					await create_timer(0.05).timeout
				if view.peers.has(client) or view.avatars.has(client) or view.ready_to_play:
					push_error("Host did not clear the disconnected guest.")
					quit(1)
					return
				quit(0)
				return
		else:
			var id: int = view.multiplayer.get_unique_id()
			var player: Dictionary = view.peers[id]
			if not sent_strike and player.at.x > 735 and player.companion == "brookwhisk":
				view.request_action.rpc_id(1, "strike")
				sent_strike = true
			elif sent_strike and not sent_signature and view.enemy_hp == 232 and player.hp == 55 and player.wait <= 0.0:
				view.request_action.rpc_id(1, "signature")
				view.request_action.rpc_id(1, "signature")
				sent_signature = true
			elif sent_signature and view.enemy_hp == 215 and player.hp == 77 and view.casts.has(id):
				print("Guest received Springwater Surge's cast animation, boss damage, and restored HP.")
				view._disconnect("Test complete")
				quit(0)
				return
		await create_timer(0.05).timeout
	push_error("Multiplayer did not synchronize the normal strike and signature.")
	quit(1)
