extends SceneTree

const START = preload("res://sunmeadow.tscn")
const CAMPAIGN = preload("res://scripts/campaign.gd")
var profile: String

func _initialize() -> void:
	call_deferred("_run")

func _require(condition: bool, description: String) -> bool:
	if not condition:
		push_error(description)
		quit(1)
	return condition

func _new_game() -> Node:
	var game = START.instantiate()
	game.save_path = profile
	root.add_child(game)
	return game

func _run() -> void:
	profile = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://wildbound-smoke-" + str(Time.get_ticks_usec()) + ".json"
	if not _require(not FileAccess.file_exists(profile), "Use an unused test save path."): return
	var game = _new_game()
	if not _require(game.quest == game.Quest.MEET, "Fresh game should start before bonding."): return
	game._interact()
	if not _require(game.roster == ["cindlet"], "Cindlet bond did not complete."): return
	for index in CAMPAIGN.CHAPTERS.size():
		if not _require(game.chapter == index, "Unexpected chapter."): return
		game.explorer.position = CAMPAIGN.FOE + Vector2(-68, 18)
		game._interact()
		if not _require(game.quest == game.Quest.COMBAT, "Encounter did not open."): return
		if index == 0:
			game._dodge()
			if not _require(game.dodge_time > 0, "Dodge did not start."): return
			game.dodge_time = 0.0
			game.ally_hp -= 45
			game._recover()
			if not _require(game.ally_hp == 91, "Recover did not restore HP."): return
		var hp: int = game.foe_hp
		game._attack()
		await create_timer(.36).timeout
		if not _require(game.foe_hp < hp, "Animated attack did not hit in chapter %d (before %d, after %d, cooldown %.2f)." % [index+1, hp, game.foe_hp, game.attack_wait]): return
		if index == 6 and OS.get_cmdline_user_args().size() > 1 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[1], .94)
		for hit in range(30):
			if game.quest != game.Quest.COMBAT or game._can_recruit():
				break
			game._land_hit()
		if CAMPAIGN.CHAPTERS[index].recruit:
			game._interact()
		if not _require(game.cleared and game.quest == game.Quest.CLEAR, "Encounter did not clear."): return
		if not _require(game.phase == CAMPAIGN.CHAPTERS[index].phases.size() - 1, "Boss skipped a phase."): return
		if index == 2:
			game._deploy(1)
			if not _require(game.partner_id == "shroomble", "Roster selection failed."): return
		root.remove_child(game)
		game.free()
		game = _new_game()
		if not _require(game.chapter == index and game.cleared, "Reload lost the cleared chapter."): return
		if index + 1 < CAMPAIGN.CHAPTERS.size():
			game.explorer.position = CAMPAIGN.EXIT
			game._interact()
		print("Passed chapter %d: %s" % [index + 1, CAMPAIGN.CHAPTERS[index].title])
	if not _require(game.ending and game.cleared and game.roster.size() == 4, "Finale or roster was not saved."): return
	if not _require(game.seen.size() == CAMPAIGN.SPECIES.size(), "Field Guide is missing encountered species."): return
	print("Campaign, Crown Trial, roster, and checkpoints passed.")
	quit(0)