extends RefCounted
## One command resolves a pair of animated turns. All health belongs to creatures.
const A=preload("res://grove/atlas.gd")
const Shape=preload("res://grove/mushroom.gd")
var g:Node
var enemy:int
var health:={}
var max_wild:=0
var hp:=0
var phase:="ready"
var elapsed:=0.0
var round_no:=0
var cooldown:={}
var ward:=[0,0]
var marks:=[0,0]
var evade:=[false,false]
var sleep_turn:=[false,false]
var burn:=[0,0]
var outcome:=""
var detail:=""
var order_name:=""
var landed:=false
var center:=Vector3.ZERO
var homes:=[Vector3.ZERO,Vector3.ZERO]
var orbs:Array[MeshInstance3D]=[]
var jolt:=0.0
var markers:Array[MeshInstance3D]=[]
var actor:=0
var foe:Node3D
var result_id:=-1
var last_damage:=0
var original_lead:=-1

func start(id:int):
 enemy=id
 original_lead=g.active
 foe=g.wild[id]
 center=g.wood.snap(A.point(A.DENS[id]))
 homes[0]=g.wood.snap(center+Vector3(-1.93,0,.32))
 homes[1]=g.wood.snap(center+Vector3(1.93,0,-.32))
 for k in g.wild:k.visible=k==foe
 g.hero.position=g.wood.snap(center+Vector3(-3.29,0,-1.48))
 g.hero.face(center-g.hero.position,1)
 g.hero.stride(0,.01)
 g.lead.position=homes[0]
 foe.position=homes[1]
 foe.scale=Vector3.ONE*1.19
 g.lead.rotation.y=1.23
 foe.rotation.y=-1.23
 g.timer=0
 max_wild=A.HP[enemy]
 hp=max_wild
 health.clear()
 cooldown.clear()
 for i in g.team:health[i]=g.maxhp(i)
 ward=[0,0]
 marks=[0,0]
 evade=[false,false]
 sleep_turn=[false,false]
 burn=[0,0]
 round_no=0
 outcome=""
 phase="ready"
 elapsed=0
 detail="Bring %s to 30%% HP, then offer a bond."%A.NAMES[id] if id not in g.team else "Practice with %s to gain a level."%A.NAMES[id]
 g.sounds.play("gate",.88)
 frame(.01)

func ready_to_catch()->bool:return hp*10<=max_wild*3 and enemy not in g.team
func switched():
 g.lead.position=homes[0]
 g.lead.rotation.y=1.23
 g.fx.burst(homes[0]+Vector3.UP*.64,A.HUES[g.active>>2],22,1.7)
 ward[0]=0
 marks[0]=0
 burn[0]=0
 sleep_turn[0]=false
 evade[0]=false
 detail="%s takes the lead."%A.NAMES[g.active]

func retreat():
 outcome="retreat"
 foe.scale=Vector3.ONE
 g.finish()

func order(action:String):
 if phase!="ready":return
 if action=="catch" and not ready_to_catch():
  detail="Already on your team. Win this practice for a level." if enemy in g.team else "Weaken %s to %d HP or less."%[A.NAMES[enemy],floori(max_wild*.3)]
  return
 if action=="skill" and cooldown.get(g.active,0)>0:
  detail="Use a different command while this move recharges."
  return
 round_no+=1
 g.hero.play("Interact",1.2,.09,true)
 cooldown[g.active]=1 if action=="skill" else 0
 if sleep_turn[0] and action!="catch":
  sleep_turn[0]=false
  action="sleep"
 begin(0,action)

func begin(side:int,action:String):
 elapsed=0
 landed=false
 phase="act"
 actor=side
 order_name=action
 var id:int=g.active if side==0 else enemy
 var title:String={"skill":A.MOVES[id],"strike":"Pounce","catch":"Heartcall","rest":"Shelter","sleep":"Asleep"}[action]
 detail=A.NAMES[id]+"    /    "+title
 g.sounds.play("ward" if action in ["rest","catch"] else "pulse",1.24 if actor==0 else .89)
 if action=="skill" or action=="catch":
  var elem:=id>>2
  var shade:String=A.HUES[elem] if action=="skill" else "#ffd06e"
  for k in (9 if action=="catch" else 6):
   var orb:=Shape.oval(g.fx,homes[side]+Vector3.UP*.68,Vector3.ONE*(.226 if k==0 else .139),A.HUES[id>>2] if action=="skill" else "#ffda74",2.6)
   if action=="skill":
    match elem:
     0:orb.scale=Vector3(.117,.091,.47)
     1:orb.scale=Vector3(.43,.182,.17)
     2:
      var bubble:=Shape.finish("#6fecff",.82)
      bubble.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
      bubble.albedo_color.a=.56
      orb.material_override=bubble
      orb.scale*=1.79
      Shape.oval(orb,Vector3(-.24,.212,.282),Vector3.ONE*.23,"#eeffff",2)
     3,4:
      var prism:=CylinderMesh.new()
      prism.radial_segments=5
      prism.top_radius=.015
      prism.bottom_radius=.56
      prism.height=1
      orb.mesh=prism
      orb.material_override=Shape.finish("#e09242" if elem==3 else "#82eaff",.75)
      orb.scale=Vector3(.318,.76,.32)
   orbs.append(orb)
  for j in 3:
   var arc=g.fx.ring(homes[side],1.,shade,.98,.014)
   if action=="catch":arc.rotation.x=j*.81
   markers.append(arc)

func impact():
 landed=true
 var target:=1-actor
 var id:int=g.active if actor==0 else enemy
 var victim:int=enemy if actor==0 else g.active
 var color:String=A.HUES[id>>2]
 var where:Vector3=homes[target]+Vector3.UP*.71
 var cause:String=A.EFFECTS[id] if order_name=="skill" else ""
 if order_name=="sleep":return
 if order_name=="catch":
  g.fx.ring(homes[1]+Vector3.UP*.14,1.34,"#ffd068",.69)
  g.fx.burst(where,"#ffc455",42,3.8)
  g.sounds.play("recruit")
  detail=A.NAMES[enemy]+" answered your call!"
  return
 if order_name=="rest":
  ward[actor]=1
  health[g.active]=mini(g.maxhp(id),health[id]+26)
  g.fx.ring(homes[actor]+Vector3.UP*.38,.97,"#70fff7",.85)
  detail="Recovered health and raised a shield."
  return
 if evade[target] or ward[target]>0:
  detail=A.NAMES[victim]+(" evaded!" if evade[target] else " blocked!")
  if evade[target]:evade[target]=false
  else:ward[target]-=1
  g.fx.ring(where,.72,"#8cffff",.42)
  g.sounds.play("ward")
  return
 var base:int=A.POWER[id]+(g.level(id)-1 if actor==0 else -4)
 var ratio:=A.factor(id,victim)
 var amount:=roundi(base*ratio*(1.36 if cause!="" else 1.0))+int(marks[target])
 marks[target]=0
 match cause:
  "mark":marks[target]=18
  "mend":
   if actor==0:health[id]=mini(g.maxhp(id),health[id]+24)
   else:hp=mini(max_wild,hp+15)
  "burn":burn[target]=2
  "shield":ward[actor]=2
  "sleep":sleep_turn[target]=true
  "dodge":evade[actor]=true
 if burn[target]>0:
  amount+=6
  burn[target]-=1
 if target==1:
  var minimum:=0 if enemy in g.team else 1
  hp=maxi(minimum,hp-amount)
  foe.hurt=1
 else:
  health[victim]=maxi(0,health[victim]-amount)
  g.lead.hurt=1
 detail+="    −%d"%amount
 if ratio>1:detail+="    Strong!"
 elif ratio<1:detail+="    Resisted"
 g.fx.burst(where,color,26,2.8)
 g.fx.ring(where,.7,color,.2)
 g.sounds.play("impact",.91 if actor==1 else 1.16)
 jolt=.13

func resolve():
 if order_name=="catch":
  g.team.append(enemy)
  end("caught")
  return
 if hp==0:
  end("won")
  return
 if actor==0:
  if ready_to_catch():
   phase="ready"
   detail="The wild %s is calm. Press E to form a bond."%A.NAMES[enemy]
   return
  if sleep_turn[1]:
   sleep_turn[1]=false
   begin(1,"sleep")
  else:begin(1,"skill" if round_no%3==2 else "strike")
  return
 if health[g.active]<=0:
  for id in g.team:
   if health[id]>0:
    g.deploy(id)
    phase="ready"
    return
  end("lost")
  return
 phase="ready"
 if sleep_turn[0]:detail="Drowsy! Switch partners or spend a turn waking up."
 elif cooldown.get(g.active,0)==1:detail+="    /    Signature recharging"

func end(result:String):
 outcome=result
 g.mode="result"
 phase="done"
 foe.scale=Vector3.ONE
 result_id=g.active
 if result!="lost":
  g.wins[str(g.active)]=mini(19,g.level(g.active))
  if result=="won":g.sounds.play("recruit")
  g.mode="world"
  g.save()
  g.mode="result"
  g.sync_campaign()

func frame(dt:float):
 var push:=sin(PI*minf(1,elapsed/1.46)) if phase=="act" else 0.0
 var eye:=center+Vector3(.47*sin(g.clock*.58),1.88+.24*push,6.25-.34*push)
 if g.mode=="result" and outcome=="caught":eye=center+Vector3(1.47,1.33,3.36)
 g.cam.position=eye
 var focus:=center+Vector3(jolt*sin(g.clock*94),.77+jolt*.36,.0)
 if g.mode=="result" and outcome=="caught":focus=homes[1]+Vector3.UP*.67
 g.cam.look_at(focus)
 g.cam.fov=46.0-push*2.18
 jolt=move_toward(jolt,0,dt*.85)

func tick(dt:float):
 elapsed+=dt
 var t:=clampf(elapsed/1.48,0,1)
 var windup:=sin(PI*clampf(t/.285,0,1))
 var power:=sin(PI*clampf((t-.23)/.68,0,1))
 for i in 2:
  var n=g.lead if i==0 else foe
  var origin:Vector3=homes[i]
  var dir:Vector3=(homes[1-i]-origin).normalized()
  var strength:=0.0
  var lift:=0.0
  var twist:=0.0
  var speed:=0.0
  if phase=="act" and actor==i:
   strength=windup
   origin-=dir*windup*.31
   if order_name=="strike":
    origin+=dir*power*2.93
    lift=power*.64
    speed=power*4
    twist=TAU*smoothstep(.26,.58,t)
   elif order_name=="skill":
    var region:int=n.id>>2
    lift=power*(.94 if region in [1,2] else .46)
    twist=TAU*smoothstep(.17,.6,t) if region in [2,4] else 0.
    origin+=dir*power*(1.52 if region==1 else .63)
   elif order_name=="sleep":strength=.9
   elif order_name=="catch":lift=.27*power
  if phase=="act" and actor!=i and evade[i]:
   lift=power*.74
   twist=TAU*smoothstep(.24,.63,t)
  n.position=origin
  n.face(Vector3(1 if i==0 else -1,0,.46) if g.mode!="result" else g.cam.position-origin,dt)
  n.pose(dt,speed,strength,lift,twist)
 frame(dt)
 if phase!="act":return
 for j in markers.size():
  var circle=markers[j]
  if is_instance_valid(circle):
   var u:=clampf(t*1.6,0,1)
   if order_name=="catch":
    circle.position=homes[1]+Vector3.UP*.73
    circle.rotation.y=u*4+j
    circle.scale=Vector3.ONE*(1.45-.85*u)
   else:
    circle.position=homes[actor]+Vector3.UP*(.12+u*(.32+.46*j))
    circle.scale=Vector3.ONE*maxf(.01,1.26-u)
 for j in orbs.size():
  var u:=smoothstep(.155+j*.019,.566+j*.018,t)
  var angle:=j*TAU/5+t*6.3
  var p:Vector3=homes[actor].lerp(homes[1-actor],u)+Vector3.UP*.74
  var elem:int=(g.active if actor==0 else enemy)>>2
  var arc:=sin(u*PI)
  if elem==3:p.y-=.5
  p+=Vector3(0,cos(angle)*arc*.69+arc*(.91 if elem==2 else .32),sin(angle)*arc*.89)
  if order_name=="catch":
   var a:=TAU*j/9+t*8
   p=homes[1]+Vector3(cos(a)*(1.62-u),.77+.91*sin(a*2.)*(1-u),sin(a)*(1.62-u))
  else:
   if elem==3:p.y+=maxf(0,sin(t*18-j))*.51
   orbs[j].rotation=Vector3(t*7+j,angle,t*6) if elem<3 else Vector3(.1,angle,-.19 if elem==3 else 1.57-actor*PI)
  orbs[j].position=p
  orbs[j].visible=t<.66
  if j==0 and t>.18 and t<.61:g.fx.burst(p,A.HUES[elem],2,1.2)
 if not landed and t>=.561:impact()
 if t>=1:
  for orb in orbs:orb.queue_free()
  orbs.clear()
  markers.clear()
  resolve()
