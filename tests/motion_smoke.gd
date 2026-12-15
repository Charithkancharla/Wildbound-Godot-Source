extends SceneTree

const GAME = preload("res://sunmeadow.tscn")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> void:
	if not ok:
		push_error(reason)
		failures += 1

func _run() -> void:
	var game := GAME.instantiate()
	game.save_path = "user://motion-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	game._interact()
	var rig = game.explorer.rig
	game._visit(0.5)
	check(rig.gesture_time > 0 and game.partner.acknowledge > 0, "Greeting did not trigger both poses")
	game.friend_time = 0.0
	for speed in [105.0,225.0]:
		for i in 45:
			rig.advance(1.0/60, Vector2.RIGHT * speed / 60,Vector2.RIGHT,100)
		check(is_equal_approx(rig.sprint,0.0 if speed == 105 else 1.0), "Walk and run did not separate")
		var diff: float = (rig._foot(0.05,1,true).x-rig._foot(0.25,1,true).x)*rig.unit
		check(absf(diff-0.20*rig.stride)<0.1, "Stance foot slid")
	check(game.terrain.ground_fx.marks.size() >= 4, "Missing contacts")
	check(game.terrain.on_deck(Vector2(1280,824)), "Wood material missing")
	for id in ["ashwing","brookwhisk"]:
		game._enter_arena(id)
		game.enemy_wait = 0.66
		game._tick_battle(0.02)
		var hp: int = game.ally_hp
		var end: Vector2 = game.lane_end
		check(game.lane_ready and end.x < game.opponent.position.x, "Wrong charge direction")
		if id == "ashwing": game.explorer.position.y = 625
		for i in 44:
			game._tick_battle(1.0/60)
		check(game.opponent.position.distance_to(end) < 1, "Charge changed target")
		check((game.ally_hp == hp) == (id == "ashwing"), "Sidestep or hit failed")
		game._leave_arena()
	print("Motion, greeting, foot placement, surface and charge tests finished with %d failures." % failures)
	quit(1 if failures else 0)
