extends Node3D
const PLAYER=preload("res://grove/assets/Rogue.glb")
const FOX=preload("res://grove/assets/Fox.glb")
var model:Node3D
var animator:AnimationPlayer
var skeleton:Skeleton3D
var clip:=""
var pet:=false
var forward:=Vector3.FORWARD
var tail:Node3D
var cloak:MeshInstance3D
var phase:=0.0
var active:=false
var hand:Node3D
var shadow:MeshInstance3D

func setup(fox:bool):
 pet=fox
 model=(FOX if pet else PLAYER).instantiate()
 add_child(model)
 animator=model.find_children("*","AnimationPlayer",true,false)[0]
 skeleton=model.find_children("*","Skeleton3D",true,false)[0]
 for part in model.find_children("*","MeshInstance3D",true,false):
  if not pet and not part.name.begins_with("Rogue"):part.hide()
  if part.name=="Rogue_Cape":cloak=part
 model.scale=Vector3.ONE*.0096 if pet else Vector3(.74,.96,.83)
 model.rotation.y=PI
 if not pet:
  skeleton.set_bone_pose_scale(skeleton.find_bone("head"),Vector3.ONE*.59)
  for side in ["l","r"]:
   skeleton.set_bone_pose_scale(skeleton.find_bone("upperleg."+side),Vector3(1.07,1.87,1.07))
  model.position.y=.312
  hand=attachment("hand.r")
  clothing()
 else:
  tail=attachment("b_Tail03_014")
  var flame:=OmniLight3D.new()
  tail.add_child(flame)
  flame.light_color=Color("#ff741f")
  flame.light_energy=1.3
  flame.omni_range=1.25
 for name in ["Idle","Walking_A","Running_A","Survey","Walk","Run","Unarmed_Idle","Walking_Backwards","Running_Strafe_Left","Running_Strafe_Right"]:
  if animator.has_animation(name):
   animator.get_animation(name).loop_mode=Animation.LOOP_LINEAR
 play("Survey" if pet else "Idle",1,0)
 animator.advance(0)
 shadow=MeshInstance3D.new()
 var plane:=PlaneMesh.new()
 plane.size=Vector2(.79,1.39) if pet else Vector2(1.18,.91)
 shadow.mesh=plane
 var m:=StandardMaterial3D.new()
 var tex:=GradientTexture2D.new()
 tex.gradient=Gradient.new()
 tex.gradient.colors=PackedColorArray([Color(0.01,.018,.01,.81),Color(.01,.012,.01,0)])
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1,.5)
 m.albedo_texture=tex
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shadow.material_override=m
 shadow.position.y=.035
 add_child(shadow)

func attachment(bone:String)->BoneAttachment3D:
 var socket:=BoneAttachment3D.new()
 skeleton.add_child(socket)
 socket.bone_name=bone
 return socket

func play(name:String,rate:float=1.0,blend:float=.14,again:bool=false):
 if name!=clip or again:
  if name==clip:animator.stop(true)
  clip=name
  animator.play(name,blend)
 animator.speed_scale=rate

func face(dir:Vector3,dt:float,agility:float=12.0):
 if dir.length_squared()>.001:
  var target:=atan2(-dir.x,-dir.z)
  rotation.y=lerp_angle(rotation.y,target,1.0-exp(-dt*agility))
  forward=-basis.z

func stride(speed:float,dt:float,combat:=false,side:=0.0):
 phase+=dt*(4+speed)
 if pet:
  if speed<.16:play("Survey",.82)
  elif speed<2.3:play("Walk",clampf(speed/1.03,.58,2.0))
  else:play("Run",clampf(speed/3.3,.83,1.7))
 else:
  if speed<.13:play("Unarmed_Idle" if combat else "Idle",.85)
  elif absf(side)>.63:play("Running_Strafe_Left" if side<0 else "Running_Strafe_Right",speed/3.1)
  elif speed<2.48:play("Walking_A",clampf(speed/1.65,.45,1.7))
  else:play("Running_A",clampf(speed/4.5,.7,1.48))
  if cloak:
   cloak.material_override.set_shader_parameter("speed",speed/5.)
   scarf.set_shader_parameter("speed",speed/5.)

var scarf:ShaderMaterial
func clothing():
 scarf=ShaderMaterial.new()
 scarf.shader=preload("res://grove/scarf.gdshader")
 var neck:=attachment("head")
 var loop:=MeshInstance3D.new()
 neck.add_child(loop)
 var collar:=TorusMesh.new()
 collar.inner_radius=.41
 collar.outer_radius=.635
 collar.rings=24
 collar.ring_segments=9
 loop.mesh=collar
 loop.position=Vector3(0,.031,0)
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color("#b94416")
 loop.material_override=mat
 var ribbon:=MeshInstance3D.new()
 neck.add_child(ribbon)
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 15:
  for index in [0,1,2,1,3,2]:
   var t:float=(i+floori(index*.5))/15.0
   var edge:int=index%2
   st.set_uv(Vector2(edge,t))
   st.add_vertex(Vector3(.13+t*1.48+edge*.25,-.67*t-.12*edge,-.31-.99*t+edge*.046))
 st.generate_normals()
 ribbon.mesh=st.commit()
 ribbon.material_override=scarf
 if cloak:
  var m:=ShaderMaterial.new()
  m.shader=preload("res://grove/cloak.gdshader")
  cloak.material_override=m
