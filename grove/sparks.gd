extends Node3D
const Shape=preload("res://grove/mushroom.gd")
var effects:Array[Dictionary]=[]
var wind:Array[Node3D]=[]
var age:=0.0
var climate:=-1
func weather(zone:int):
 if zone==climate:return
 climate=zone
 var leaf_colors:=["#d48d2e","#ff6122","#d3fb8a","#c590f8","#e4fdff"]
 var spark_colors:=["#ffdf80","#ffbd44","#b2eaff","#edbcff","#e0f1ff"]
 for i in wind.size():
  var leaf:=i%3==0
  wind[i].material_override=Shape.finish(leaf_colors[zone] if leaf else spark_colors[zone],.29 if leaf and zone==0 else 1.4)
  if zone in [1,4]:
   wind[i].scale=Vector3.ONE*(.041 if leaf else .027)
  else:wind[i].scale=Vector3(.106,.014,.052) if leaf else Vector3.ONE*.022

var rng:=RandomNumberGenerator.new()
func _ready():
 rng.seed=975
 for i in 105:
  var leaf:=i%3==0
  var p:=Shape.oval(self,Vector3.ZERO,Vector3(.106,.014,.052) if leaf else Vector3.ONE*.022,"#d48d2e" if leaf else "#ffdf80",.29 if leaf else 2.4)
  p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wind.append(p)

func burst(at:Vector3,color:String,count:int,energy:float):
 for i in count:
  var dir:=Vector3(rng.randf_range(-1,1),rng.randf_range(.23,1.54),rng.randf_range(-1,1))
  var p:=Shape.oval(self,at,Vector3(.05,.05,.17)*rng.randf_range(.43,1.46),color,1.8)
  p.look_at(at+dir)
  p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  effects.append({"n":p,"v":dir*energy,"life":.38,"start":p.scale})

func ring(at:Vector3,radius:float,color:String,life:float,width:float=.038)->MeshInstance3D:
 var n:=MeshInstance3D.new()
 add_child(n)
 var torus:=TorusMesh.new()
 torus.inner_radius=radius-width
 torus.outer_radius=radius+width
 torus.rings=68
 torus.ring_segments=6
 n.mesh=torus
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 n.material_override=Shape.finish(color,1.38)
 n.position=at
 var tween:=n.create_tween()
 tween.tween_interval(life)
 tween.tween_callback(n.queue_free)
 return n

func tick(dt:float,center:Vector3):
 age+=dt
 for i in wind.size():
  var a:=age*(.48+(i%4)*.26)
  var node:=wind[i]
  var x:=i*3.51+a*1.5+sin(a+i)
  var z:=i*7.351+a*.71
  var y:=fposmod(i*5.63-a*.56,6)+sin(i+2.4*a)*.29
  if climate==1:y=fposmod(i*5.63+a*1.2,6)
  if climate>=3:y=3.2+fposmod(i*5.63-a*1.7,6)
  node.position=Vector3(center.x+fposmod(x-center.x,22)-11,y,center.z+fposmod(z-center.z,26)-13)
  node.rotation=Vector3(a*2.73,i+a*1.8,sin(i+a*3.7))
 for i in range(effects.size()-1,-1,-1):
  var e=effects[i]
  e.life-=dt
  e.v.y-=dt*6.7
  e.n.position+=dt*e.v
  e.n.scale=e.start*maxf(.01,e.life/.38)
  if e.life<=0:
   e.n.queue_free()
   effects.remove_at(i)
