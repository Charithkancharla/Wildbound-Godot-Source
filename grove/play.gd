extends Node3D
const A=preload("res://grove/atlas.gd")
const Kin=preload("res://grove/kin.gd")
const Shape=preload("res://grove/mushroom.gd")
const Checkpoint=preload("res://scripts/checkpoint.gd")
const Duel=preload("res://grove/duel.gd")
const UI=preload("res://grove/hud.gd")
const TRANSFER={0:"shroomble",1:"mosskit",2:"thistleskip",3:"lanternmoth",4:"cindlet",5:"ashwing",9:"brookwhisk",13:"crystmole",14:"stoneback",16:"rimehorn"}
const START=Vector3(0,0,10)
var wood:=preload("res://grove/wood.gd").new()
var fx:=preload("res://grove/sparks.gd").new()
var sounds:=preload("res://scripts/soundscape.gd").new()
var cam:=Camera3D.new()
var hero:=preload("res://grove/actor3.gd").new()
var animals:=preload("res://grove/wildlife.gd").new()
var ui:=UI.new()
var duel:=Duel.new()
var lead:Kin
var wild:Array[Kin]=[]
var starters:Array[Kin]=[]
var stands:Array[MeshInstance3D]=[]
var mode:="story"
var page:=0
var choice:=0
var clock:=0.0
var save_path:="user://first-bonds-v1.json"
var team:Array[int]=[]
var active:=-1
var wins:={}
var complete:=false
var near_id:=-1
var tracked:=0
var yaw:=0.0
var pitch:=.25
var focus:=Vector3.ZERO
var velocity:=Vector3.ZERO
var last_foot:=-1
var step_time:=0.0
var greet:=0.0
var message:=""
var timer:=0.0
var overlay:=""
var cursor:=0
var demo:=false
var drive:=Vector2.ZERO
var hurry:=false
var interval:=0.0
var visited:Array[int]=[0]
var backup:=false
var zone:=-1
var selected_slot:=0

func spawn(id:int,p:Vector3)->Kin:
 var k:=Kin.new()
 add_child(k)
 k.setup(id)
 k.position=wood.snap(p)
 k.pose(0.0)
 return k

func _ready():
 if OS.has_feature("web"):get_viewport().scaling_3d_scale=.82
 add_child(wood)
 wood.setup()
 for obj in [cam,fx,sounds,animals,hero]:add_child(obj)
 animals.setup(wood,sounds)
 hero.setup(false)
 hero.position=wood.snap(START)
 hero.hide()
 sounds.set_ambience("wind")
 for i in A.NAMES.size():
  var k:=spawn(i,A.point(A.DENS[i]))
  k.hide()
  wild.append(k)
 var layer:=CanvasLayer.new()
 add_child(layer)
 layer.add_child(ui)
 ui.g=self
 duel.g=self
 var data=Checkpoint.new(save_path).read_checkpoint()
 if data.has("team"):
  for id in data.team:
   if int(id)>=0 and int(id)<wild.size() and int(id) not in team:team.append(int(id))
 if not team.is_empty():
  active=int(data.get("active",team[0]))
  if active not in team:active=team[0]
  wins=data.get("wins",{})
  complete=data.get("complete",false)
  for i in data.get("visited",[]):
   if int(i) not in visited and int(i) in range(5):visited.append(int(i))
  tracked=clampi(int(data.get("tracked",0)),-1,19)
  yaw=float(data.get("yaw",0))
  enter(Vector3(data.get("x",0),0,data.get("z",10)))
  say("Welcome back, explorer.    M   Map     T   Team")
 else:
  for j in 4:
   var k:=spawn(A.STARTERS[j],START+Vector3((j-1.5)*1.52,0,0))
   starters.append(k)
   var r:=fx.ring(k.position+Vector3.UP*.045,.67,A.HUES[j],90000,.019)
   stands.append(r)
  scene_tick(.01)
 ui.queue_redraw()

func save():
 if team.is_empty() or mode in ["battle","result"]:return
 var data={"version":1,"team":team,"active":active,"wins":wins,"visited":visited,"complete":complete,"tracked":tracked,"x":hero.position.x,"z":hero.position.z,"yaw":yaw}
 if not Checkpoint.new(save_path).write_checkpoint(data):say("Save failed. Check storage.")
 interval=7

func sync_campaign():
 if demo:return
 var cp:=Checkpoint.new()
 var data:=cp.read_checkpoint()
 if data.is_empty():
  data={"version":1,"chapter":0,"ending":false,"partner":"","roster":[],"seen":[],"story_log":{},"trail_log":{},"bonds":{}}
 for id in team:
  if not TRANSFER.has(id):continue
  var species:String=TRANSFER[id]
  for key in ["roster","seen"]:
   if not data.has(key):data[key]=[]
   if species not in data[key]:data[key].append(species)
 if data.roster.is_empty():return
 if int(data.get("chapter",0))==0:
  data.partner=TRANSFER.get(active,data.roster[0])
  if 0 in team:
   data.cleared=true
   if not data.has("trail_log"):data.trail_log={}
   if not data.has("story_log"):data.story_log={}
   data.trail_log["0"]=true
   data.story_log["victory:0"]=true
 if not cp.write_checkpoint(data):say("Campaign transfer failed")

func level(id:int)->int:return 1+mini(19,int(wins.get(str(id),0)))
func maxhp(id:int)->int:return A.HP[id]+(level(id)-1)*3
func collected()->int:
 var filled:={}
 for id in team:filled[id>>2]=true
 return filled.size()

func say(s:String,t:=3.0):
 message=s
 timer=t

func enter(point:Vector3):
 for k in starters:k.queue_free()
 for r in stands:r.queue_free()
 starters.clear()
 stands.clear()
 mode="world"
 hero.visible=true
 hero.position=wood.constrain(point,.33)
 hero.rotation.y=yaw
 hero.stride(0,.01)
 focus=hero.position+Vector3.UP*1.12
 deploy(active)
 camera(1.0)
 if OS.has_feature("web") and not page:
  pointer(false)
 else:pointer(true)

func deploy(id:int):
 if lead:lead.queue_free()
 active=id
 lead=spawn(id,hero.position+Vector3(1.03,0,-.85).rotated(Vector3.UP,yaw))
 lead.rotation.y=yaw+PI
 if mode=="battle":duel.switched()
 else:save()

func pointer(on:bool):
 if demo or DisplayServer.get_name()=="headless":return
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _input(event:InputEvent):
 if demo:return
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  if mode=="world" and overlay=="":pointer(true)
  else:ui.press(event.position)
 elif event is InputEventMouseMotion and mode=="world" and overlay=="" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  yaw-=event.relative.x*.0034
  pitch=clampf(pitch+event.relative.y*.0028,.04,.92)
 elif event is InputEventKey and event.pressed and not event.echo:
  command(event.physical_keycode)

func toggle(which:String):
 overlay=which if overlay!=which else ""
 cursor=team.find(active) if overlay=="team" else maxi(0,tracked)
 pointer(mode=="world" and overlay=="")

func choose(index:int):
 choice=index
 sounds.play("ward",.86+choice*.12)

func command(key:int):
 var ok:=key in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_KP_ENTER]
 var number:=key-KEY_1
 if mode=="story":
  if ok or key==KEY_ESCAPE:
   page+=1
   if page>=2 or key==KEY_ESCAPE:mode="choose"
   sounds.play("gate",1.4)
  return
 if mode=="choose":
  if number in range(4):choose(number)
  elif key in [KEY_LEFT,KEY_A]:choose(posmod(choice-1,4))
  elif key in [KEY_RIGHT,KEY_D]:choose((choice+1)%4)
  elif ok:
   active=A.STARTERS[choice]
   team.append(active)
   page=2
   enter(START)
   sounds.play("recruit")
   say("Find Shroomble ahead.    E   Challenge when close",4.2)
  return
 if mode=="ending":
  if ok:
   mode="world"
   pointer(true)
  return
 if mode=="result":
  if ok:finish()
  return
 if mode=="battle" and duel.phase!="ready":return
 if overlay!="":
  if key in [KEY_ESCAPE,KEY_M,KEY_T,KEY_TAB]:
   toggle(overlay)
   return
  if overlay=="map" and number in range(5):
   travel(number)
   return
  var count:=team.size() if overlay=="team" else 20
  var stride:=5 if overlay=="team" else 4
  if key==KEY_LEFT:cursor=posmod(cursor-1,count)
  if key==KEY_RIGHT:cursor=(cursor+1)%count
  if key==KEY_UP:cursor=posmod(cursor-stride,count)
  if key==KEY_DOWN:cursor=(cursor+stride)%count
  if ok:pick(cursor)
  return
 if key in [KEY_T,KEY_TAB]:
  toggle("team")
  return
 if mode=="battle":
  if key==KEY_R:duel.retreat()
  if key in [KEY_1,KEY_SPACE]:duel.order("strike")
  if key in [KEY_2,KEY_F]:duel.order("skill")
  if key in [KEY_3,KEY_Q]:duel.order("rest")
  if key in [KEY_4,KEY_E]:duel.order("catch")
  return
 if key==KEY_M:toggle("map")
 if key==KEY_ESCAPE:pointer(false)
 if key==KEY_F2:
  save()
  sync_campaign()
  pointer(false)
  get_tree().change_scene_to_file("res://sunmeadow.tscn")
 if key==KEY_H:
  greet=1.25
  hero.face(lead.position-hero.position,1)
  hero.play("PickUp",1.2,.12,true)
  sounds.play("ward")
 if ok:
  if near_id>=0:
   save()
   mode="battle"
   pointer(false)
   duel.start(near_id)
  else:say("Approach a Wildkin to challenge it.    M   Open map")

func pick(index:int):
 if overlay=="map":
  tracked=index
  toggle("map")
  orient()
  save()
  return
 if index>=team.size():return
 var id:=team[index]
 if mode=="battle" and duel.health.get(id,1)<=0:return
 toggle("team")
 if active!=id:
  sounds.play("gate")
  deploy(id)

func orient():
 var goal:=A.point(A.DENS[tracked])-hero.position
 yaw=atan2(-goal.x,-goal.z)
 pitch=.24
 camera(1)

func travel(index:int):
 var goal:=A.point(A.CAMPS[index])
 if index not in visited:
  tracked=index*4
  toggle("map")
  orient()
  say("Walk there once to unlock fast travel")
  return
 if tracked<0 or tracked>>2!=index:tracked=index*4
 hero.position=wood.snap(goal)
 velocity=Vector3.ZERO
 toggle("map")
 orient()
 hero.face(Vector3.FORWARD.rotated(Vector3.UP,yaw),1)
 lead.position=wood.coast(hero.position+Vector3(1,0,-1).rotated(Vector3.UP,yaw))
 sounds.play("gate")
 save()

func finish():
 var id:=duel.enemy
 var origin:=A.point(A.DENS[id])
 mode="world"
 hero.position=wood.snap(origin+Vector3(0,0,4.5))
 velocity=Vector3.ZERO
 yaw=0
 pitch=.26
 if duel.outcome=="lost":hero.position=wood.snap(START)
 if duel.outcome=="caught" and id==tracked:
  tracked=-1
  for i in 20:
   if i not in team:
    tracked=i
    break
 near_id=-1
 deploy(active)
 focus=hero.position+Vector3.UP*1.12
 camera(1)
 pointer(true)
 if not complete and collected()==5:
  complete=true
  save()
  mode="ending"
  pointer(false)
  sounds.play("evolve")
 else:save()

func _process(dt:float):
 tick(minf(dt,.075))

func tick(dt:float):
 clock+=dt
 timer-=dt
 if mode in ["story","choose"]:scene_tick(dt)
 elif mode in ["world","ending"]:
  if overlay=="" and mode=="world":roam(dt)
  else:
   hero.stride(0,dt)
   lead.pose(dt)
 else:duel.tick(dt)
 fx.tick(dt,cam.position)
 animals.tick(dt,hero.position,mode!="world")
 wood.disturb(hero.position,lead.position if lead else START)
 ui.queue_redraw()

func scene_tick(dt:float):
 var intro:=mode=="story"
 var gap:=5.98+(maxf(0,3-clock)*1.36 if intro else 0.)
 cam.fov=42
 cam.position=START+Vector3(.39*sin(clock*.54),1.81+(gap-5.98)*.59,gap)
 cam.look_at(START+Vector3.UP*(.77 if intro else .65))
 for j in 4:
  var select:=j==choice and not intro
  stands[j].visible=select
  var k:=starters[j]
  k.face(cam.position-k.position,dt)
  k.pose(dt,0,0,.129*absf(sin(clock*3)) if select else 0)

func roam(dt:float):
 interval-=dt
 if interval<=0:save()
 if not demo:
  if Input.is_physical_key_pressed(KEY_LEFT):yaw+=dt*2.2
  if Input.is_physical_key_pressed(KEY_RIGHT):yaw-=dt*2.2
  drive=Input.get_vector("ui_left","ui_right","ui_up","ui_down")*Vector2(0,1)
  drive+=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
  hurry=Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_physical_key_pressed(KEY_CTRL)
 var dir:=Vector3(drive.x,0,drive.y).limit_length(1).rotated(Vector3.UP,yaw)
 var old:=hero.position
 velocity=velocity.move_toward(dir*(6.0 if hurry else 2.37),dt*18)
 hero.position=wood.constrain(old+velocity*dt,.33)
 var actual:=(hero.position-old)/maxf(dt,.001)
 actual.y=0
 greet=maxf(0,greet-dt)
 if actual.length()>.1:greet=0
 if greet<=0:
  hero.face(actual,dt)
  hero.stride(actual.length(),dt)
 step_time+=dt
 var phase:=hero.animator.current_animation_position/maxf(.001,hero.animator.current_animation_length)
 var foot:=floori(fposmod(phase-.06,1)*2)
 if actual.length()>.24 and last_foot!=foot and step_time>.115:
  last_foot=foot
  step_time=0
  sounds.play("stone_step" if zone==3 else "grass_step",randf_range(.91,1.12))
  var boot:Vector3=hero.skeleton.global_transform*hero.skeleton.get_bone_global_pose(hero.skeleton.find_bone("foot.l" if foot==0 else "foot.r")).origin
  fx.burst(wood.snap(boot),"#d5b376",3,.49)
 var follow:=wood.coast(hero.position+Vector3(1.23,0,-1.07).rotated(Vector3.UP,yaw))
 var change:=(follow-lead.position).limit_length(dt*maxf(7,follow.distance_to(lead.position)*6))
 if change.length()>.02:
  lead.position=wood.coast(lead.position+change)
  lead.face(change,dt)
 else:lead.face(hero.position-lead.position if greet>0 else hero.forward,dt)
 lead.pose(dt,change.length()/maxf(.001,dt),0,.32*sin(greet*PI/1.25))
 var region:=A.zone(hero.position)
 if region!=zone:
  zone=region
  fx.weather(zone)
  sounds.set_ambience("stream" if zone==2 else "wind")
 if region not in visited and A.flat(hero.position).distance_to(A.CAMPS[region])<23:
  visited.append(region)
  say(A.REGIONS[zone]+"   /   Fast travel unlocked")
  save()
 near_id=-1
 for i in wild.size():
  var k:=wild[i]
  var point:=A.point(A.DENS[i])
  var distance:=A.flat(hero.position).distance_to(A.DENS[i])
  k.visible=distance<29
  if not k.visible:continue
  var path:=Vector3(sin(clock*.72+i)*1.81,0,cos(clock*.46+i)*1.1)
  var p:=k.position
  k.position=k.position.lerp(wood.snap(point+path),minf(1,dt*4)) if distance>=6 else k.position
  k.face(hero.position-k.position if distance<6 else k.position-p,dt)
  k.pose(dt,0 if distance<6 else 1.15)
  if hero.position.distance_to(k.position)<5.7:near_id=i
 camera(dt)

func camera(dt:float):
 var forward:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
 var target:=hero.position+Vector3.UP*1.14+forward.cross(Vector3.UP)*.39+velocity*.065
 focus=focus.lerp(target,1-exp(-dt*10))
 var desired:=focus+(-forward*cos(pitch)+Vector3.UP*sin(pitch))*4.65
 cam.position=wood.sight(focus,desired)
 cam.look_at(focus)
 cam.fov=lerpf(cam.fov,55+velocity.length()*1.1,1-exp(-dt*5.3))
