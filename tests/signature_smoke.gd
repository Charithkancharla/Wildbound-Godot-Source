extends SceneTree

const GAME = preload("res://sunmeadow.tscn")
const Campaign = preload("res://scripts/campaign.gd")
const Wild = preload("res://scripts/wilderness.gd")
const Signatures = preload("res://scripts/signatures.gd")

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, reason: String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func _reset_arena(game: Node, form: String, foe: String = "stoneback") -> void:
	game.partner_id = form
	game._apply_partner()
	game._enter_arena(foe)
	game.opponent.position = Vector2(840, 520)
	game.explorer.position = Vector2(752, 520)

func _run() -> void:
	var names := {}
	for catalog in [Campaign.SPECIES, Wild.EXTRA]:
		for id in catalog:
			var movelist := Signatures.MOVES if catalog[id].has("power") else Signatures.BOSS_MOVES
			if not _check(movelist.has(id), "Missing move for " + id): return
			var move: Dictionary = movelist[id]
			if not _check(not names.has(move.name), "Duplicate move name: " + str(move.name)): return
			names[move.name] = true
	var args := OS.get_cmdline_user_args()
	if not _check(not args.is_empty() and not FileAccess.file_exists(args[0]), "Pass a new test save path."): return
	var game := GAME.instantiate()
	game.save_path = args[0]
	root.add_child(game)
	game._interact()

	_reset_arena(game, "cindlet")
	game.explorer.position = Vector2(200, 520)
	game._cast_signature()
	if not _check(game.signature_wait == 0.0, "Out-of-range Embertrail consumed its cooldown."): return
	game.explorer.position = Vector2(752, 520)
	var command := InputEventKey.new()
	command.physical_keycode = KEY_F
	command.pressed = true
	game._unhandled_key_input(command)
	await create_timer(0.29).timeout
	if not _check(game.cast_move.name == "Embertrail" and game.signature_wait > 0.0 and game.target_effects.burn_hits == 3, "F did not cast Embertrail."): return
	var hp: int = game.foe_hp
	game.attack_wait = 0.0
	game._cast_signature()
	if not _check(hp == game.foe_hp, "Signature cooldown did not block recast."): return
	game._tick_battle(1.7)
	if not _check(game.foe_hp == hp - 15, "Embertrail did not deliver its three burn ticks."): return

	_reset_arena(game, "shroomble")
	game._cast_signature()
	await create_timer(0.29).timeout
	var clock: float = game.enemy_wait
	game._tick_battle(0.5)
	if not _check(game.target_effects.snare > 0.0 and is_equal_approx(clock - game.enemy_wait, 0.26), "Drowsy Spores did not slow the next pulse."): return

	_reset_arena(game, "stoneback")
	game.explorer.position = Vector2(200, 520)
	game._cast_signature()
	await create_timer(0.29).timeout
	if not _check(game.guard_time > 0.0 and game.foe_hp == 100, "Granite Shell should guard from outside attack range."): return
	game.explorer.position = Vector2(752, 520)
	hp = game.ally_hp
	game.enemy_wait = 0.01
	game._tick_battle(0.02)
	if not _check(game.ally_hp == hp and game.guard_time == 0.0, "Granite Shell did not absorb exactly one pulse."): return
	game.enemy_wait = 0.01
	game._tick_battle(0.02)
	if not _check(game.ally_hp < hp, "Granite Shell incorrectly blocked the following pulse."): return

	_reset_arena(game, "brookwhisk")
	game.ally_hp = 51
	game._cast_signature()
	await create_timer(0.29).timeout
	if not _check(game.ally_hp == 73, "Springwater Surge did not restore 22 HP."): return

	_reset_arena(game, "crystmole")
	game._cast_signature()
	await create_timer(0.29).timeout
	hp = game.foe_hp
	game._land_hit()
	if not _check(game.foe_hp == hp - game._basic_power() - 16 and game.target_effects.mark == 0.0, "Faultline Drill's mark did not add damage to the next strike."): return

	_reset_arena(game, "thistleskip")
	clock = game.enemy_wait
	game._cast_signature()
	await create_timer(0.29).timeout
	if not _check(game.enemy_wait > clock + 0.75 and game.enemy_wait < clock + 1.10, "Hare's Feint did not delay the next pulse."): return

	_reset_arena(game, "solcinder", "shroomble")
	game.foe_hp = 36
	game._cast_signature()
	await create_timer(0.29).timeout
	if not _check(game.cast_move.name == "Sunblade Wake" and game._can_recruit() and game.foe_hp > 0, "Evolved move did not preserve the recruitment threshold."): return
	game._leave_arena()
	if not _check(game.signature_wait == 0.0 and game.target_effects.burn_hits == 0, "Effects survived leaving an arena."): return

	game.chapter = Campaign.FINALE
	_reset_arena(game, "cindlet", "")
	game.enemy_wait = 0.65
	var lock_at: Vector2 = game.explorer.position
	game._tick_battle(0.02)
	game.explorer.position = lock_at + Vector2(130, 0)
	hp = game.ally_hp
	if not _check(game.pulse_locked and game._pulse_center() == lock_at, "Fault Lock followed a moving explorer."): return
	game._tick_battle(1.0)
	if not _check(game.ally_hp == hp, "Explorer still took damage after exiting Fault Lock's telegraph."): return
	if not _check(Signatures.damage(20, "Ember", "Grove") == 25 and Signatures.damage(20, "Grove", "Ember") == 16, "Element strengths and resistance are inconsistent."): return

	print("Verified all named moves, six companion effects, element strengths, recruitment, and an aimed boss attack.")
	quit(0)
