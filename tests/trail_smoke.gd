extends SceneTree

const GAME = preload("res://sunmeadow.tscn")
const Trail = preload("res://scripts/trail_world.gd")

func _initialize() -> void:
	call_deferred("_run")

func _require(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := GAME.instantiate()
	game.save_path = args[0] if not args.is_empty() else "user://wildbound-trail-test-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	if not _require(game.trail_camera.is_current(), "The trail camera did not activate."): return
	if not _require(game.explorer.directional.size() == 12 and game.partner.gait.size() == 4, "The original ranger and Cindlet frames did not load."): return
	game._interact()
	var terrain: Node2D = game.terrain
	for chapter in Trail.LOCATIONS.size():
		terrain.configure_trail(chapter)
		if not _require(terrain.blockers.size() > 15 and terrain.can_walk(Trail.ENTRY), "Chapter %d has no solid scenery or entry." % chapter): return
		for site in Trail.LOCATIONS[chapter]:
			if not _require(terrain.can_walk(site), "Chapter %d has a blocked interaction." % chapter): return
		var y := 620.0
		var center: float = terrain.river_center(y)
		var entered: Vector2 = terrain.resolve_motion(Vector2(center - 115, y), Vector2(center + 130, y))
		var bridge: Vector2 = terrain.resolve_motion(Trail.CROSSING - Vector2(131, 0), Trail.CROSSING + Vector2(131, 0))
		if not _require(entered.x < center - 79 and bridge.x > Trail.CROSSING.x + 99, "The flow barrier or traversable bridge did not work."): return
		var hit := false
		for area in terrain.blockers:
			var start: Vector2 = Vector2(area.position.x - 17, area.get_center().y)
			if not terrain.can_walk(start): continue
			var end: Vector2 = terrain.resolve_motion(start, Vector2(area.end.x + 12, start.y))
			if end.x < area.position.x:
				hit = true
				break
		if not _require(hit, "The player could walk through a solid prop."): return
	game._load_scene()
	game.explorer.position = Vector2(1100, Trail.CROSSING.y)
	game.partner.position = game.explorer.position + Vector2(-48, 3)
	game._snap_trail_camera()
	await process_frame
	var camera_before: Vector2 = game.trail_camera.get_screen_center_position()
	var wave_before: float = terrain.air.clock
	_key(KEY_D, true)
	await create_timer(0.95).timeout
	_key(KEY_D, false)
	await process_frame
	if not _require(game.explorer.position.x > 1295, "The ranger did not cross the bridge with the normal movement key."): return
	if not _require(game.trail_camera.get_screen_center_position().x > camera_before.x + 130 and terrain.air.clock > wave_before + 0.8, "The camera or world motion stopped."): return
	if args.size() > 1 and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(args[1], 0.94)
	var return_position: Vector2 = game.explorer.position
	game._open_haven()
	if not _require(not game.trail_camera.enabled, "Sanctuary kept the trail camera."): return
	game._interact()
	if not _require(game.trail_camera.is_current() and game.explorer.position.is_equal_approx(return_position), "Leaving the sanctuary did not restore the trail location."): return
	game.explorer.position = game._trail_site(1) + Vector2(-130, 0)
	game._animate_wildlife()
	var creature: Node2D = game.wildlife.get_child(0)
	if not _require(creature.visible, "The nearby wild creature was not visible."): return
	var previous: Vector2 = creature.position
	await create_timer(0.26).timeout
	if not _require(creature.position.distance_to(previous) > 2.0, "The wild creature did not roam."): return
	game._enter_arena("thistleskip")
	if not _require(not game.trail_camera.enabled and game.terrain.scenery.y_sort_enabled, "The arena did not switch back to a depth-sorted room."): return
	print("Verified all chapter routes, terrain collision, the bridge, keyboard movement, camera tracking, animated scenery, and roaming Wildkin.")
	quit(0)
