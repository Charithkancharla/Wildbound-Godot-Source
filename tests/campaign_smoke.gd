extends SceneTree

const START=preload("res://sunmeadow.tscn")
const CAMPAIGN=preload("res://scripts/campaign.gd")
const WILD=preload("res://scripts/wilderness.gd")
var profile: String

func _initialize() -> void:
 call_deferred("_run")

func require_ok(ok: bool, why: String) -> bool:
 if not ok:
  push_error(why)
  quit(1)
 return ok

func new_game() -> Node:
 var game=START.instantiate()
 game.save_path=profile
 root.add_child(game)
 return game

func fire_interact(game: Node, at: Vector2) -> void:
 game.explorer.position=at
 game._interact()

func finish_fight(game: Node) -> void:
 for _hit in range(30):
  if game.quest!=game.Quest.COMBAT or game._can_recruit(): break
  game._land_hit()
 if game._can_recruit():
  fire_interact(game,game.opponent.position)

func _run() -> void:
 var args:=OS.get_cmdline_user_args()
 profile=args[0] if not args.is_empty() else "user://wildbound-smoke-" + str(Time.get_ticks_usec()) + ".json"
 if not require_ok(not FileAccess.file_exists(profile),"Use a new test save path."): return
 var game=new_game()
 game._interact()
 if not require_ok(game.roster==["cindlet"],"Starter did not join."): return
 fire_interact(game,game._trail_site(3))
 if not require_ok(not game.in_arena,"Gate opened before finding tracks."): return
 fire_interact(game,game._trail_site(1))
 if not require_ok(game.in_arena and game.wild_id=="thistleskip","Den encounter did not open."): return
 finish_fight(game)
 if not require_ok(game.roster.has("thistleskip") and not game.cleared,"Optional recruit changed the chapter."): return
 game._interact()
 if not require_ok(not game.in_arena,"Returning did not restore traversal."): return
 for chapter in CAMPAIGN.CHAPTERS.size():
  fire_interact(game,game._trail_site(0))
  fire_interact(game,game._trail_site(3))
  if not require_ok(game.quest==game.Quest.COMBAT,"Chapter arena did not open."): return
  if chapter==0:
   if not require_ok(game._cover_blocks(WILD.COVER-Vector2(90,0),WILD.COVER+Vector2(80,0)),"Cover did not block line of sight."): return
   game.ally_hp=28
   fire_interact(game,WILD.SPRING)
   if not require_ok(game.ally_hp==100 and game.spring_used,"Spring did not heal."): return
   fire_interact(game,WILD.RUNE)
   if not require_ok(game.exposed>0 and game.rune_used,"Rune did not activate."): return
   game._dodge()
   if not require_ok(game.dodge_time>0.0,"Dodge did not activate."): return
   game.dodge_time=0
  game.explorer.position=game.opponent.position+Vector2(-64,14)
  var hp: int=game.foe_hp
  game._attack()
  await create_timer(.39).timeout
  if not require_ok(game.foe_hp<hp,"Attack did not land."): return
  finish_fight(game)
  if not require_ok(game.cleared and game.phase==CAMPAIGN.CHAPTERS[chapter].phases.size()-1,"Phase or chapter did not clear."): return
  game._interact()
  if chapter==1:
   game._open_haven()
   game._evolve("cindlet")
   if not require_ok(game.roster.has("solcinder") and game.partner_id=="solcinder","Evolution did not unlock."): return
   game._deploy(1)
   if not require_ok(game.partner_id=="thistleskip","Sanctuary deployment failed."): return
   if args.size()>1 and DisplayServer.get_name()!="headless":
    for i in range(3): await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg(args[1],.94)
  root.remove_child(game)
  game.free()
  game=new_game()
  if not require_ok(game.cleared and game.chapter==chapter and game._tracks_found(),"Checkpoint did not retain tracks and progress."): return
  if chapter==3 and args.size()>2 and DisplayServer.get_name()!="headless":
   game.explorer.position=game._trail_site(1)+Vector2(-105,40)
   game.partner.position=game.explorer.position+Vector2(-54,13)
   for i in range(3): await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(args[2],.94)
  if chapter==1 and not require_ok(game.roster.has("solcinder") and game.partner_id=="thistleskip","Roster did not persist."): return
  if chapter==1:
   game._revisit(0)
   if not require_ok(game.chapter==1 and game.revisit==0 and game._tracks_found(),"Atlas did not preserve the campaign and discovery."): return
   fire_interact(game,game._trail_site(3))
   if not require_ok(game.chapter==1 and game.revisit==-1,"Atlas exit did not return to the expedition."): return
  if chapter+1<CAMPAIGN.CHAPTERS.size(): fire_interact(game,game._trail_site(3))
  print("Passed chapter %d" % (chapter+1))
 if not require_ok(game.ending and game.cleared,"Finale or Crown Trial did not persist."): return
 root.remove_child(game)
 game.free()
 await process_frame
 print("Exploration, sanctuary, evolution, hazards, Atlas revisits, checkpoints and eight chapters passed.")
 quit(0)
