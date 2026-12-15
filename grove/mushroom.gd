extends Node3D
## Original articulated Shroomble. The belly, cap, hands and roots lag behind each other.
var belly:=Node3D.new()
var hat:=Node3D.new()
var arms:Array[Node3D]=[]
var feet:Array[Node3D]=[]
var eyes:Array[Node3D]=[]
var clock:=0.0
var glow:=OmniLight3D.new()
var flash:=0.0
var bounce:=0.0
var toe_cycle:=0.0
var flinch:=0.0

static func finish(hex:String,emission:float=0.0)->StandardMaterial3D:
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(hex)
 mat.roughness=.63
 if emission>0:
  mat.emission_enabled=true
  mat.emission=Color(hex)
  mat.emission_energy_multiplier=emission
 return mat

static func oval(root:Node3D,pos:Vector3,size:Vector3,color:String,emit:float=0.0)->MeshInstance3D:
 var obj:=MeshInstance3D.new()
 var ball:=SphereMesh.new()
 ball.radial_segments=18
 ball.rings=10
 obj.mesh=ball
 obj.material_override=finish(color,emit)
 root.add_child(obj)
 obj.position=pos
 obj.scale=size
 return obj

func _ready():
 add_child(belly)
 belly.add_child(hat)
 oval(belly,Vector3(0,.14,0),Vector3(1.29,1.54,1.12),"#f3c776")
 oval(belly,Vector3(0,-.08,.42),Vector3(.76,.65,.27),"#ffe8bb")
 oval(hat,Vector3(0,-.059,0),Vector3(2.38,.30,2.24),"#f69991",.22)
 for i in 30:
  var ray=oval(hat,Vector3(.81,0,0).rotated(Vector3.UP,i*TAU/30)+Vector3.DOWN*.09,Vector3(.69,.15,.06),"#ffbc72",.48)
  ray.rotation.y=i*TAU/30
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var layers:=[Vector2(1.13,-.06),Vector2(1.32,.01),Vector2(1.28,.13),Vector2(1.1,.30),Vector2(.76,.67),Vector2(.49,.81),Vector2(.25,.89),Vector2(.001,.91)]
 for row in layers.size()-1:
  for i in 48:
   for k in [0,2,1,1,2,3]:
    var j:int=row+(k>>1)
    var a:float=TAU*(i+k%2)/48
    var r:float=layers[j].x
    var y:float=layers[j].y
    var point:=Vector3(cos(a)*r+y*y*.17,y+.055*r*sin(5*a),sin(a)*r*.94)
    surface.set_color(Color("#44134d").lerp(Color("#a84cb5"),y*.82+.14*cos(a*8)))
    surface.add_vertex(point)
 surface.index()
 surface.generate_normals()
 var cap:=MeshInstance3D.new()
 cap.mesh=surface.commit()
 var violet:=finish("#ffffff")
 violet.vertex_color_use_as_albedo=true
 violet.cull_mode=BaseMaterial3D.CULL_DISABLED
 cap.material_override=violet
 hat.add_child(cap)
 for i in 11:
  var a:=i*TAU/11
  var h:=.28+.15*sin(i*3.6)
  var r:=1.11-(h-.28)
  var dot_size:=.20+.095*cos(i*2.79)
  var spot:=oval(hat,Vector3(cos(a)*r,h+.055*r*sin(5*a),sin(a)*r*.94),Vector3(.135,dot_size,dot_size*1.35),"#ffd78f",.84)
  spot.rotation=Vector3(0,-a,.78)
 for s in [-1,1]:
  var eye:=oval(belly,Vector3(s*.243,.28,.517),Vector3(.162,.238,.09),"#2b142c")
  eyes.append(eye)
  oval(eye,Vector3(.09,.15,.4),Vector3(.33,.25,.42),"#ffcc64",2.0)
  oval(belly,Vector3(s*.344,.129,.474),Vector3(.18,.071,.05),"#e88170")
  var arm:=Node3D.new()
  arms.append(arm)
  belly.add_child(arm)
  arm.position=Vector3(s*.52,.25,0)
  oval(arm,Vector3(0,-.32,0),Vector3(.3,.77,.31),"#b46b50")
  oval(arm,Vector3(0,-.67,0),Vector3(.51,.48,.51),"#79404b")
  for k in 3:
   oval(arm,Vector3(.16*(k-1),-.84,.07),Vector3(.15,.31,.18),"#ffb474")
  var leg:=Node3D.new()
  add_child(leg)
  feet.append(leg)
  oval(leg,Vector3(0,.17,0),Vector3(.42,.49,.47),"#824443")
  oval(leg,Vector3(0,.11,.12),Vector3(.51,.25,.59),"#643344")
 hat.add_child(glow)
 glow.position.y=-.33
 glow.light_color=Color("#ff7797")
 glow.omni_range=2.65
 pose(0,0,0,0,0,0,0)

func pose(dt:float,speed:float,load_up:float,jump:float,sweep:float,cast:float,tired:float):
 clock+=dt
 toe_cycle+=dt*speed*4.9
 flash=maxf(0,flash-dt*5)
 flinch=maxf(0,flinch-dt*4)
 var gait:=minf(1.0,speed*.68)
 var breath:=sin(clock*3.2)
 var drop:=load_up*.38+.29*tired
 var height:=.73+.041*breath+.076*gait*absf(sin(toe_cycle))-drop+jump
 belly.position.y=height
 belly.rotation=Vector3(-flinch*.59+.33*tired+.23*load_up-.26*cast,sweep,.1*sin(toe_cycle)*gait+flash*.25)
 hat.position.y=.716+.035*cos(clock*3.2)-drop*.44
 hat.rotation=Vector3(.06*breath+.17*load_up-.16*cast,.12*cos(clock*2),.095*cos(clock*2.4)+.13*flinch)
 glow.light_energy=.48+load_up*2.6+cast*3.1+flash*4
 for i in 2:
  var s:=i*2-1
  arms[i].rotation.z=s*(.43+.08*breath+.42*load_up+1.63*cast+1.02*minf(1,absf(sweep))+.54*jump-.38*tired)
  arms[i].rotation.x=.44*gait*cos(toe_cycle)*s-.3-cast*.62
  feet[i].position=Vector3(s*.31,jump*.94+gait*maxf(0,sin(toe_cycle)*s)*.19,.28*gait*cos(toe_cycle)*s)
  eyes[i].scale.y=.238*(.10 if fmod(clock,3.6)<.12 or tired>0 else 1.0)
