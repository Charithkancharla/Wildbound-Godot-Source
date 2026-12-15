extends Node3D
const A=preload("res://grove/atlas.gd")
const Shape=preload("res://grove/mushroom.gd")
var birds:Array[Node3D]=[]
var flights:Array[float]=[]
var origins:Array[Vector3]=[]
var age:=0.0
var call_in:=.9
var audio:Node

func setup(wood:Node3D,sound:Node):
 audio=sound
 var rng:=RandomNumberGenerator.new()
 rng.seed=3982
 for j in range(13):
  var z:float=8-j*1.65
  var flank:=1 if j%2==0 else -1
  var p:Vector3=wood.snap(Vector3(wood.lane(z)+flank*rng.randf_range(1.06,1.74),0,z))
  for i in range(3):
   var at:Vector3=wood.snap(p+Vector3(rng.randf_range(-.27,.27),0,rng.randf_range(-.24,.24)))
   var size:=rng.randf_range(.09,.28)
   Shape.oval(self,at+Vector3.UP*size*.48,Vector3(.27,1,.27)*size,"#e8b785")
   Shape.oval(self,at+Vector3.UP*size,Vector3(1.32,.81,1.32)*size,"#9e49ca",.42)
   Shape.oval(self,at+Vector3.UP*size*.88,Vector3(1.31,.28,1.31)*size,"#ffbd61",1.0)
 for i in 18:
  var bird:=Node3D.new()
  add_child(bird)
  var z:=3.1-i*.39 if i<3 else -8.4-i*.32
  var start:Vector3=wood.snap(Vector3(wood.lane(z)+sin(i*7.51)*1.2,0,z))
  if i>=6:
   var spot:Vector2=A.CAMPS[1+floori((i-6)/3.0)]
   start=wood.snap(A.point(spot)+Vector3(sin(i*3.3)*1.34,0,-.91-.55*(i%3)))
  bird.position=start
  bird.rotation.y=rng.randf_range(-.93,.93)
  var col:="#314860" if i%2==0 else "#9a4722"
  if i>=6:col=A.HUES[A.zone(start)]
  Shape.oval(bird,Vector3(0,.105,0),Vector3(.149,.181,.27),col)
  Shape.oval(bird,Vector3(0,.192,-.105),Vector3.ONE*.151,col)
  Shape.oval(bird,Vector3(0,.188,-.19),Vector3(.051,.05,.09),"#ffb047")
  for side in [-1,1]:
   var joint:=Node3D.new()
   bird.add_child(joint)
   joint.position=Vector3(.046*side,.134,0)
   Shape.oval(joint,Vector3(.143*side,0,.031),Vector3(.34,.042,.16),col)
  birds.append(bird)
  origins.append(start)
  flights.append(-1.0)

func tick(dt:float,hero:Vector3,in_battle:bool):
 age+=dt
 call_in-=dt
 if call_in<=0 and not in_battle:
  audio.play("grove_call",.87+.23*sin(age))
  call_in=7.5+sin(age)*2.0
 for i in birds.size():
  var bird:=birds[i]
  var s:=1 if i%2==0 else -1
  var span:=hero.distance_to(origins[i])
  if flights[i]<0 and span<4.54:
   flights[i]=0.0
   if i%3==0:audio.play("grove_wings",1.0)
  if flights[i]>=0:
   flights[i]+=dt
   var t:=flights[i]
   bird.position=origins[i]+Vector3(s*(.5+1.7*t)*t,t*2.05+.13*sin(16*t),-t*3.28)
   bird.rotation.y=-s*.64
   bird.visible=t<3.45
   if span>15 and t>6.0:
    bird.visible=true
    flights[i]=-1
    bird.position=origins[i]
  else:
   bird.rotation.x=absf(sin(age*3.1+i))*.58
  var flap:=sin(age*31+i)*1.06 if flights[i]>=0 else -1.14
  for j in 2:bird.get_child(3+j).rotation.z=(2*j-1)*flap
