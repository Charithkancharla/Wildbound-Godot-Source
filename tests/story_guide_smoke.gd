extends SceneTree

const Game = preload("res://sunmeadow.tscn")
const Art = preload("res://scripts/anime_art.gd")
const Story = preload("res://scripts/story.gd")
const Wild = preload("res://scripts/wilderness.gd")
const Signs = preload("res://scripts/signatures.gd")

func _initialize() -> void:
	call_deferred("_run")

func _require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _key(game: Node, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._unhandled_key_input(event)

func _capture(args: PackedStringArray, slot: int) -> void:
	if args.size() > slot and DisplayServer.get_name() != "headless":
		for i in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(args[slot], 0.94)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game := Game.instantiate()
	game.save_path = args[0] if not args.is_empty() else "user://wildbound-story-test-%d.json" % Time.get_ticks_usec()
	root.add_child(game)
	await process_frame
	if not _require(Story.CHAPTERS.size() == 8 and game.guide.entries.size() == 24 and Wild.EVOLUTION.size() == 10, "Story or Field Guide catalogue is incomplete."): return
	if not _require(game.partner.creature_directions.size() == 8, "Cindlet's front and rear poses were not loaded."): return
	game.partner.look(Vector2(-0.1, -1.0))
	game.partner._refresh()
	if not _require(game.partner.visual.texture == game.partner.creature_directions[4], "Cindlet flipped sideways instead of facing north."): return
	for id in Art.ASCENSIONS:
		if not _require(Art.alternate_pose(id) != null, "The evolved sprite is missing for " + id): return
	game.explorer.position = game.story_site + Vector2(-57, 20)
	_key(game, KEY_E)
	if not _require(game.narrative.visible and game.narrative.speaker_label.text == "Keeper Rowan" and game.narrative.pages.size() >= 3, "Cannot speak to Rowan through the normal interaction."): return
	await _capture(args, 1)
	_key(game, KEY_ENTER)
	if not _require(game.narrative.page == 1, "Dialogue did not advance."): return
	_key(game, KEY_ESCAPE)
	game.explorer.position = game.partner.position + Vector2(40, 0)
	_key(game, KEY_E)
	if not _require(game.roster.has("cindlet"), "Opening dialogue prevented the Cindlet bond."): return
	_key(game, KEY_J)
	if not _require(game.journal.visible and game.guide.move_name.text == "Embertrail" and "Solcinder" in game.guide.family.text, "The starter's move and evolution are missing from the Field Guide."): return
	await _capture(args, 2)
	game.guide._select("bramblejack")
	if not _require(game.guide.nameplate.text == "Unknown Wildkin" and not game.guide.deploy.visible, "An unseen creature exposed its profile."): return
	_key(game, KEY_J)
	game.explorer.position = game._trail_site(0)
	_key(game, KEY_E)
	if not _require(game.narrative.visible and game._tracks_found() and game.story_log.has("clue:0"), "Tracks did not advance the story and open the gate."): return
	_key(game, KEY_ESCAPE)
	game.explorer.position = game._trail_site(3)
	_key(game, KEY_E)
	if not _require(game.in_arena and game.transition.color.a > 0.6, "Arena entry skipped its transition."): return
	await create_timer(0.41).timeout
	game.opponent.position = Vector2(865, 511)
	game.explorer.position = Vector2(747, 511)
	_key(game, KEY_F)
	if not _require(game.signature_banner.visible and game.target_effects.burn_hits == 0, "Embertrail skipped its wind-up."): return
	await create_timer(0.22).timeout
	if not _require(game.target_effects.burn_hits == 3 and game.signature_flash.color.a > 0.0, "Embertrail did not land after the wind-up."): return
	await _capture(args, 3)
	game._leave_arena()
	game.roster.append("thistleskip")
	game.bonds["thistleskip"] = 3
	game._open_haven()
	game._evolve("thistleskip")
	if not _require(game.roster.has("bramblejack") and game.partner_id == "bramblejack" and Signs.MOVES.bramblejack.name == "Thornstep", "The new evolution did not unlock its own signature."): return
	if not _require(game.checkpoint.read_checkpoint().story_log.has("intro:0"), "The first story dialogue did not persist."): return
	print("Verified Rowan dialogue, story persistence, exploration clues, the 24-record Field Guide, ten evolutions, Cindlet's directional art, and signature timing.")
	quit(0)
