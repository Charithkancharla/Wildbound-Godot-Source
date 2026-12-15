extends SceneTree
const A=preload("res://grove/atlas.gd")
const Grove=preload("res://grove/scene.tscn")
var g
var failed:=false
var path:="user://grove-%d-%d.json"%[Time.get_unix_time_from_system(),Time.get_ticks_usec()]

func _initialize():call_deferred("run")
func check(ok:bool,text:String):
 if ok:return
 failed=true
 push_error(text)

func fresh():
 g=Grove.instantiate()
 g.demo=true
 g.save_path=path
 root.add_child(g)
 g.set_process(false)

func frames(n:int):
 for i in n:g.tick(1./24)

func resolve(key:int):
 g.command(key)
 for i in 85:
  if g.duel.phase!="act":break
  g.tick(1./24)
 check(g.duel.phase!="act","Turn did not finish")

func challenge(id:int):
 g.hero.position=g.wood.snap(A.point(A.DENS[id])+Vector3(0,0,2.4))
 g.velocity=Vector3.ZERO
 g.drive=Vector2.ZERO
 g.tick(.04)
 check(g.near_id==id,"Unreachable den "+str(id))
 g.command(KEY_E)
 check(g.mode=="battle","Encounter missing")

func run():
 fresh()
 check(g.mode=="story","First-run story")
 g.command(KEY_E)
 g.command(KEY_E)
 for i in 4:
  g.command(KEY_1+i)
  check(g.starters[g.choice].id==A.STARTERS[i],"Wrong starter")
 g.command(KEY_3)
 g.command(KEY_E)
 check(g.team==[8],"Selection grants only one companion")
 g.drive=Vector2.UP
 g.hurry=true
 frames(42)
 check(g.near_id==0 and g.animals.flights[0]>0,"Walk from Havenwood")
 g.command(KEY_E)
 check(g.mode=="battle","Opening battle")
 g.command(KEY_E)
 check(g.team.size()==1 and g.duel.phase=="ready","Catch rejected at full HP")
 resolve(KEY_F)
 check(g.duel.hp<g.duel.max_wild and g.duel.health[8]==g.maxhp(8),"Bubble Slip")
 g.command(KEY_F)
 check(g.duel.phase=="ready","Cooldown not enforced")
 resolve(KEY_Q)
 check(g.duel.health[8]==g.maxhp(8),"Shelter failed")
 for i in 8:
  if g.duel.ready_to_catch():break
  resolve(KEY_SPACE)
 resolve(KEY_E)
 check(g.team.has(0) and g.mode=="result","First capture")
 g.command(KEY_E)
 g.command(KEY_T)
 g.command(KEY_RIGHT)
 g.command(KEY_E)
 check(g.active==0 and g.lead.id==0,"Deploy captured companion")
 challenge(6)
 g.command(KEY_T)
 g.command(KEY_LEFT)
 g.command(KEY_E)
 check(g.active==8 and g.duel.phase=="ready","Switch mid-battle")
 g.command(KEY_R)
 for id in 20:
  if id in g.team:continue
  challenge(id)
  for turn in 15:
   if g.mode!="battle" or g.duel.ready_to_catch():break
   resolve(KEY_2 if not g.duel.cooldown.get(g.active,0) else KEY_1)
  if g.mode=="battle":resolve(KEY_E)
  check(id in g.team,"Catch failed at "+str(id))
  if g.mode=="result":g.command(KEY_E)
  if g.mode=="ending":g.command(KEY_E)
  if g.mode=="battle":g.command(KEY_R)
  await process_frame
 check(g.team.size()==20 and g.complete,"All habitats and ending")
 for id in g.team:
  g.deploy(id)
  challenge((id+1)%20)
  resolve(KEY_2)
  check(g.duel.hp<g.duel.max_wild,"Signature failed "+str(id))
  g.command(KEY_R)
  await process_frame
 g.command(KEY_M)
 g.command(KEY_1)
 check(g.hero.position.distance_to(g.START)<1,"Return to camp")
 g.save()
 var last:int=g.active
 g.queue_free()
 await process_frame
 fresh()
 check(g.team.size()==20 and g.active==last and g.complete,"Save and resume")
 g.queue_free()
 await process_frame
 print("First Bonds / starter, movement, 20 catches, 20 signatures, switching, map and save: ","FAILED" if failed else "PASSED")
 quit(1 if failed else 0)
