extends Node3D
const ART="res://grove/assets/"
const CENTER=Vector3(0,0,-20)
var random:=RandomNumberGenerator.new()
var solids:Array[Vector3]=[]
var bushes:Array[ShaderMaterial]=[]
var clouds:Array[Node3D]=[]
var bark:=StandardMaterial3D.new()
var gems:Array[Node3D]=[]
var canopy:Array[Material]=[]
var grass:=ShaderMaterial.new()

func roll(a:float,b:float)->float:return random.randf_range(a,b)
const A=preload("res://grove/atlas.gd")
const Shape=preload("res://grove/mushroom.gd")
var grid:={}
var env:=Environment.new()
func lane(z:float)->float:
 return .94*sin((z-10)*.32)

func distance(p:Vector3)->float:
 var x:=absf(p.x)
 var z:=p.z
 var dx:=minf(absf(p.x-lane(z)),minf(absf(x-26),absf(x-48)))+maxf(0,x-48)*.4
 var dz:=minf(absf(z-12),minf(absf(z+36),absf(z)))
 var road:=minf(dx+maxf(0,-z-48)+maxf(0,z-(34 if x<11 else 24)),dz+maxf(0,x-48))
 var den_x:=0 if x<13 else 26 if x<37 else 48
 var den_z:=clampf(roundf(z/24)*24,-48,24)
 if den_x==0 and z> -12:den_z=34 if z>23 else 12 if z>4 else -3
 var d:=Vector2(x-den_x,z-den_z).length()-5.8
 return minf(road,minf(d,Vector2(x,z-10).length()-6.8))

func height(p:Vector3)->float:
 var x:=p.x
 var z:=p.z
 var margin:=smoothstep(1.4,8,distance(p))
 var hill:=sin(z*.4+x*.53)*.48+cos(z*.82-x*.23)*.17+.05*sin(x*3+z)
 var floor_y:=.09*cos(z*.42)+.031*sin(x*1.42+z*.53)+.05*sin(z*.85)
 var rise:=smoothstep(13,35,absf(x))*smoothstep(10,32,-z)*3.5
 var bank:=maxf(maxf(absf(x)-62,absf(z+14)-52),0)
 var pond:=1-smoothstep(6.4,9.6,Vector2(x-37,(z-23)*.84).length())
 return floor_y+rise+margin*(1.33+hill)+bank*.57-pond*2.6

func cell(p:Vector3)->Vector2i:
 return Vector2i(floori(p.x/10),floori(p.z/10))

func block(s:Vector3):
 solids.append(s)
 var center:=cell(s)
 for x in range(-1,2):
  for y in range(-1,2):
   var k:=center+Vector2i(x,y)
   if not grid.has(k):grid[k]=[]
   grid[k].append(s)

func snap(p:Vector3)->Vector3:
 return Vector3(p.x,height(p),p.z)

func constrain(p:Vector3,radius:float)->Vector3:
 p.x=clampf(p.x,-65,65)
 p.z=clampf(p.z,-65,40)
 p=coast(p)
 for s:Vector3 in grid.get(cell(p),[]):
  var delta:=Vector2(p.x-s.x,p.z-s.z)
  var limit:=s.y+radius
  if delta.length_squared()<limit*limit:
   var out:=delta.normalized()*limit
   p.x=s.x+out.x
   p.z=s.z+out.y
 return snap(p)

func coast(p:Vector3)->Vector3:
 if Vector2(p.x-37,(p.z-23)*.84).length()<8.87:
  var radial:=Vector2(p.x-37,(p.z-23)*.84).normalized()*8.87
  p.x=37+radial.x
  p.z=23+radial.y/.84
 return snap(p)

func sight(focus:Vector3,desired:Vector3)->Vector3:
 var end:=desired
 for s:Vector3 in grid.get(cell(focus),[]):
  if s.y<0.24:continue
  var a:=Vector3(s.x,0,s.z)-Vector3(focus.x,0,focus.z)
  var line:=(end-focus)*Vector3(1,0,1)
  var projection:=a.dot(line.normalized())
  if projection<0.3 or projection>line.length()+.35:continue
  var closest:=a-line.normalized()*projection
  if closest.length()<s.y+.27:
   end=focus.lerp(end,clampf((projection-s.y-.35)/maxf(.01,line.length()),.2,1))
 end.y=maxf(end.y,height(end)+.5)
 return end

func mesh_child(parent:Node,mesh:Mesh,mat:Material)->MeshInstance3D:
 var obj:=MeshInstance3D.new()
 parent.add_child(obj)
 obj.mesh=mesh
 obj.material_override=mat
 return obj

func vertex(st:SurfaceTool,v:Vector3,uv:Vector2,c:Color=Color.WHITE):
 st.set_color(c)
 st.set_uv(uv)
 st.add_vertex(v)

func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,uv0:Vector2=Vector2.ZERO,uv1:Vector2=Vector2.ONE):
 for i in [0,1,2,0,2,3]:
  vertex(st,[a,b,c,d][i],[uv0,Vector2(uv1.x,uv0.y),uv1,Vector2(uv0.x,uv1.y)][i])

func landscape():
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 185:
  for j in 207:
   var p:=Vector3((j-103)*.79,0,58-i*.79)
   var col:=Color(1-smoothstep(.55,2.1,distance(p)),0,0)
   vertex(st,snap(p),Vector2(p.x,-p.z),col)
   if i==0 or j==0:continue
   var k:=i*207+j
   for index in [k-208,k-207,k,k-208,k,k-1]:st.add_index(index)
 st.generate_normals()
 st.generate_tangents()
 var m:=ShaderMaterial.new()
 m.shader=preload("res://grove/floor.gdshader")
 m.set_shader_parameter("dirt",load(ART+"forest_ground_04_diff_1k.jpg"))
 m.set_shader_parameter("path_tex",load(ART+"grass_path_2_diff_1k.jpg"))
 m.set_shader_parameter("moss",load(ART+"mossy_rock_diff_1k.jpg"))
 m.set_shader_parameter("relief",load(ART+"forest_ground_04_nor_gl_1k.jpg"))
 mesh_child(self,st.commit(),m)

func plant_material(name:String,mask:String,high:bool=false,needle:bool=false)->ShaderMaterial:
 var sh:=ShaderMaterial.new()
 sh.shader=preload("res://grove/fronds.gdshader")
 sh.set_shader_parameter("leaf",load(ART+name))
 sh.set_shader_parameter("cut",load(ART+mask))
 sh.set_shader_parameter("canopy",high)
 sh.set_shader_parameter("needles",needle)
 return sh

func batch(mesh:Mesh,mat:Material,places:Array,shadows:bool=true):
 if places.is_empty():return
 var cells:={}
 for tr in places:
  var cell=Vector2i(floori(tr.origin.x/9),floori(tr.origin.z/9))
  if not cells.has(cell):cells[cell]=[]
  cells[cell].append(tr)
 for key in cells:
  _cell(mesh,mat,cells[key],shadows)
 
func _cell(mesh:Mesh,mat:Material,places:Array,shadows:bool):
 var node:=MultiMeshInstance3D.new()
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=places.size()
 for i in places.size():mm.set_instance_transform(i,places[i])
 node.multimesh=mm
 node.material_override=mat
 node.visibility_range_end=30 if OS.has_feature("web") else 40
 if not shadows:
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.visibility_range_end=20 if mat in canopy else 13
 elif mat!=bark and mat not in canopy:
  node.visibility_range_end=24
 add_child(node)

func log_segment(st:SurfaceTool,a:Vector3,b:Vector3,r:float,r2:float,n:int):
 var frame:=Basis.looking_at((b-a).normalized(),Vector3.RIGHT if absf(a.x-b.x)<.8*a.distance_to(b) else Vector3.UP)
 for j in n:
  var v:=frame*Vector3(cos(TAU*j/n),sin(TAU*j/n),0)
  var w:=frame*Vector3(cos(TAU*(j+1)/n),sin(TAU*(j+1)/n),0)
  quad(st,a+v*r,a+w*r,b+w*r2,b+v*r2,Vector2(float(j)/n,0),Vector2(float(j+1)/n,a.distance_to(b)/(TAU*r)))

func tree_type(kind:int)->Array:
 var trunk:=SurfaceTool.new()
 var crown:=SurfaceTool.new()
 trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
 crown.begin(Mesh.PRIMITIVE_TRIANGLES)
 var conifer:=kind%2==1
 var shift:=Vector3(roll(-.58,.58),0,roll(-.6,.6))
 log_segment(trunk,Vector3.DOWN*.44,Vector3.UP*.6,.57,.37,11)
 log_segment(trunk,Vector3.UP*.6,shift+Vector3.UP*6,.37,.25,11)
 log_segment(trunk,shift+Vector3.UP*6,shift*1.8+Vector3.UP*13,.26,.045,9)
 for i in 6:
  var root:=Vector3.RIGHT.rotated(Vector3.UP,i*1.05)
  log_segment(trunk,root*.21+Vector3.UP*.22,root*roll(.94,1.65)-Vector3.UP*.17,.21,.046,6)
 for j in 16:
  var y:=4.0+j*.55+roll(-.3,.3)
  var axis:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
  var out:=axis*roll(1.6,3.6)*(1.12-y*.049 if conifer else 1.0)
  var from:=shift*minf(y/6,1.8)+Vector3.UP*y
  var to:=from+out+Vector3.UP*roll(.26,1.44)
  log_segment(trunk,from,to,.11,.024,5)
  for k in 7:
   var branch:=out.normalized().rotated(Vector3.UP,roll(-1.4,1.4))
   var near:=from.lerp(to,.23+k*.122)
   var tip:=near+branch*roll(1.1,2.35)+Vector3.UP*roll(-.76,.85)
   var side:=branch.cross(Vector3.UP)*roll(.52,.94)+Vector3.UP*roll(-.74,.74)
   quad(crown,near-side*.47,near+side*.47,tip+side,tip-side)
 trunk.generate_normals()
 crown.generate_normals()
 return [trunk.commit(),crown.commit()]

func trees():
 bark.albedo_texture=load(ART+"bark_brown_02_diff_1k.jpg")
 bark.albedo_color=Color("#b6ae9f")
 bark.cull_mode=BaseMaterial3D.CULL_DISABLED
 bark.roughness=.97
 canopy.append(plant_material("tree_small_02_leaves_diff.png","tree_small_02_leaves_alpha.png",true))
 canopy.append(plant_material("twig.jpg","twigmask.png",true,true))
 for kind in 4:
  var tree:=tree_type(kind)
  var places:=[]
  for i in 397:
   var p:=Vector3(roll(-75,75),0,roll(-76,51))
   if distance(p)<roll(2.18,3.75) or height(p)<-.44:continue
   if A.zone(p) in [1,3] and roll(0,1)<.6:continue
   var scale_factor:=roll(.66,1.54)
   var room:=true
   for s:Vector3 in grid.get(cell(p),[]):
    if Vector2(p.x-s.x,p.z-s.z).length_squared()<3.35:room=false;break
   if not room:continue
   block(Vector3(p.x,.38*scale_factor,p.z))
   places.append(Transform3D(Basis(Vector3.UP,roll(0,TAU)).scaled(Vector3.ONE*scale_factor),snap(p)))
  batch(tree[0],bark,places)
  batch(tree[1],canopy[kind%2],places,kind%2==0)

func field():
 grass.shader=preload("res://grove/meadow.gdshader")
 bushes.append(grass)
 var clump:=SurfaceTool.new()
 clump.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 27:
  var a:=Vector3(roll(-.47,.47),-.02,roll(-.47,.47))
  var w:=Vector3.RIGHT.rotated(Vector3.UP,roll(0,TAU))*roll(.008,.031)
  var col:=Color("#46823c").lerp(Color("#d1bf4a"),roll(0,.7))
  var tip:=a+Vector3(roll(-.15,.15),roll(.13,.42),roll(-.15,.15))
  vertex(clump,a-w,Vector2.ZERO,col)
  vertex(clump,a+w,Vector2.RIGHT,col)
  vertex(clump,tip,Vector2.ONE,col)
 clump.generate_normals()
 var places:=[]
 for i in 29600:
  var p:=Vector3(roll(-67,67),0,roll(-69,43))
  var h:=maxf(.34*smoothstep(.88,1.85,absf(p.x-lane(p.z))),smoothstep(.77,2.17,distance(p)+sin(p.z*2.3+p.x*3)*.39))
  if Vector2(p.x,p.z-10).length()<4.5:h=0
  if h<.1 or height(p)<-.43:continue
  places.append(Transform3D(Basis(Vector3.UP,roll(0,TAU)).scaled(Vector3(1,h*roll(.53,1.45),1)),snap(p)))
 batch(clump.commit(),grass,places,false)
 var fern:=plant_material("fern_02/textures/fern_02_diff_1k.jpg","fern_02_alpha.png")
 bushes.append(fern)
 for rocks in [false,true]:
  var file:="rock_moss_set_01" if rocks else "fern_02"
  var library=load(ART+file+"/"+file+".gltf").instantiate()
  for model in library.find_children("*","MeshInstance3D",true,false):
   places=[]
   for i in (54 if rocks else 315):
    var p:=Vector3(roll(-66,66),0,roll(-68,42))
    var size:=roll(.38,1.65) if rocks else roll(.62,2.1)
    if distance(p)<roll(2.4,4.4) if rocks else distance(p)<1.32:continue
    if rocks:block(Vector3(p.x,size*.91,p.z))
    places.append(Transform3D(Basis(Vector3.UP,roll(0,TAU)).scaled(Vector3.ONE*size),snap(p)-Vector3.UP*(.17*size if rocks else .0)))
   batch(model.mesh,null if rocks else fern,places,rocks)
  library.free()

func setup():
 random.seed=88105
 landscape()
 trees()
 field()
 landmarks()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#e9f3d8")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#afceda")
 env.ambient_light_energy=.51
 env.fog_enabled=true
 env.fog_light_color=Color("#83b7ae")
 env.fog_density=.025
 env.fog_sun_scatter=.20
 env.fog_sky_affect=.3
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.92
 var ambience:=WorldEnvironment.new()
 ambience.environment=env
 add_child(ambience)
 var sun:=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-42,148,0)
 sun.light_color=Color("#ffdfa1")
 sun.light_energy=1.26
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=16 if OS.has_feature("web") else 21
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.shadow_bias=.025
 sun.shadow_normal_bias=.65
 add_child(sun)
 var fill:=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-33,-42,0)
 fill.light_color=Color("#ffe7be")
 fill.light_energy=.34
 add_child(fill)

func disturb(player:Vector3,companion:Vector3):
 var z:=A.zone(player)
 var tint:=Color(["#83b7ae","#cc7048","#70b6cb","#9a83ab","#abc7ed"][z])
 env.fog_light_color=env.fog_light_color.lerp(tint,.065)
 env.background_color=env.fog_light_color.lerp(Color("#ffffdf"),.64)
 for mat in bushes:
  mat.set_shader_parameter("hero",player)
  mat.set_shader_parameter("pet",companion)

func pillar(parent:Node3D,p:Vector3,r:float,h:float,top:float,c:String,glow:=0.0,n:=8):
 var m:=CylinderMesh.new()
 m.height=h
 m.bottom_radius=r
 m.top_radius=top
 m.radial_segments=n
 var obj:=mesh_child(parent,m,Shape.finish(c,glow))
 obj.position=p+Vector3.UP*h*.5
 return obj

func lodge(p:Vector3):
 var hut:=Node3D.new()
 add_child(hut)
 hut.position=snap(p)-Vector3.UP*.36
 hut.rotation.y=-signf(p.x)*1.14
 block(Vector3(p.x,2.42,p.z))
 pillar(hut,Vector3.ZERO,2.34,2.9,2.1,"#d69d53")
 for i in 8:
  var a:=TAU*i/8
  var foot:=Vector3(2.18*sin(a),0,2.18*cos(a))
  pillar(hut,foot,.149,3,.11,"#5c2e28")
  var win:=mesh_child(hut,BoxMesh.new(),Shape.finish("#ffb739",1.21))
  win.position=Vector3(0,1.66,2.035).rotated(Vector3.UP,a+.39)
  win.scale=Vector3(.86,.97,.1)
  win.rotation.y=a+.39
 for i in 3:
  pillar(hut,Vector3.UP*(2.62+i*.54),3.18-i*.64,1.51,1.13-i*.55,"#275053" if i%2==0 else "#32766a")
  pillar(hut,Vector3.UP*(2.61+i*.54),3.23-i*.64,.1,3.16-i*.64,"#efac47",.15)
 pillar(hut,Vector3.UP*5.16,.15,.98,.05,"#ffbf48",.61)

func landmarks():
 for x in [-10,10]:lodge(Vector3(x,0,9))
 for z in range(5):
  var camp:=snap(A.point(A.CAMPS[z])+Vector3(5.8,0,3.4))
  pillar(self,camp,.36,1.03,.22,"#664049")
  Shape.oval(self,camp+Vector3.UP*1.24,Vector3(.36,.64,.36),A.HUES[z],1.51)
  block(Vector3(camp.x,.32,camp.z))
  var spires:=[]
  var crystal:=CylinderMesh.new()
  crystal.radial_segments=5
  crystal.top_radius=.01
  crystal.bottom_radius=.49
  crystal.height=2
  for j in 46:
   var p:=Vector3(roll(15,66)*(-1 if z in [1,3] else 1),0,roll(-66,-13) if z>=3 else roll(-10,38))
   if z==0:p.x=roll(-14,14)
   if distance(p)<2.4 or height(p)<-.42:continue
   var h:=roll(.41,1.87) if z!=0 else .28
   for k in 4:
    var base:=snap(p)+Vector3(.35*sin(k*1.8),-.28,.35*cos(k*1.8))
    var axis:=Basis(Vector3.UP,k*1.8)*Basis(Vector3.RIGHT,k*.21)
    var size:=h*(1-k*.163)
    spires.append(Transform3D(axis.scaled(Vector3.ONE*size),base+axis.y*size))
   if h>.7:block(Vector3(p.x,.44*h,p.z))
  batch(crystal,Shape.finish(["#d492ff","#fc6128","#54d8df","#b38cdb","#9ae2ff"][z],.34),spires)
 var pool:=PlaneMesh.new()
 pool.size=Vector2(19,22)
 var water:=ShaderMaterial.new()
 water.shader=preload("res://grove/pond.gdshader")
 mesh_child(self,pool,water).position=Vector3(37,-.32,23)
 for j in 96:
  var angle:=TAU*j/96
  var p:=Vector3(78*sin(angle),-4,71*cos(angle)-13)
  var h:=roll(13,31)
  pillar(self,p,roll(8,17),h,.72,"#57576d",0,6)
  if p.z< -14:pillar(self,p+Vector3.UP*h*.71,4.1,h*.31,.1,"#bbdeec",.19,6)
