extends Node3D
## All rigs face local +Z. Limb pivots are separate from the root motion and hit pose.
const A=preload("res://grove/atlas.gd")
const Shape=preload("res://grove/mushroom.gd")
var id:int
var kind:String
var coat:String
var trim:String
var core:=Node3D.new()
var head:=Node3D.new()
var tail:=Node3D.new()
var eyes:Array[Node3D]=[]
var legs:Array[Node3D]=[]
var wings:Array[Node3D]=[]
var mushroom:Shape
var flap:=false
var age:=0.0
var gait:=0.0
var hurt:=0.0
var rest:=0.0
var ground:=.52
var ink:="#211932"
var cream:="#ffedc3"
var shades:={}
func orb(root:Node,pos:Vector3,dims:Vector3,c:String,shine:=0.0)->MeshInstance3D:
 var o:=Shape.oval(root,pos,dims,c,shine)
 var key:=c+str(shine)
 if not shades.has(key):shades[key]=o.material_override
 o.material_override=shades[key]
 return o

func horn(root:Node,pos:Vector3,r:float,h:float,c:String,tilt:=0.0,bend:=0.0,glow:=.05):
 var m:=MeshInstance3D.new()
 var tip:=CylinderMesh.new()
 tip.top_radius=.012
 tip.bottom_radius=r
 tip.height=h
 tip.radial_segments=7
 m.mesh=tip
 root.add_child(m)
 m.position=pos
 m.rotation=Vector3(bend,0,tilt)
 m.material_override=Shape.finish(c,glow)
 return m

func setup(index:int):
 id=index
 kind=A.FORMS[id]
 coat="#"+A.COATS[id]
 trim="#"+A.TRIM[id]
 age=id*1.37
 add_child(core)
 if kind=="fungus":
  head.free()
  tail.free()
  mushroom=Shape.new()
  core.add_child(mushroom)
  mushroom.scale=Vector3.ONE*.57
  return
 flap=kind in ["drake","moth","owl","ray"]
 var longbody:=kind in ["fox","kit","stag","tortoise","otter","drake","mole"]
 var stout:=kind in ["cub","tortoise","mole"]
 var width:=.94 if stout else .65
 ground=.62 if kind=="stag" else .49 if longbody else .55
 core.add_child(head)
 core.add_child(tail)
 var depth:=1.12 if longbody else .72
 var size:=.75 if longbody else .9
 if kind=="ray":width=1.08
 orb(core,Vector3.ZERO,Vector3(width,.72 if not flap else .6,depth),coat)
 orb(core,Vector3(0,-.067,.12),Vector3(width*.86,.62 if not flap else .54,depth*.89),cream)
 head.position=Vector3(0,.29 if longbody else .32,.5 if longbody else .18)
 if kind=="stag":head.position.y+=.22
 if kind=="tortoise" or kind=="mole":head.position.y=.015
 if kind=="ray":head.position.y=.03
 orb(head,Vector3.ZERO,Vector3(size,size*.86,size*.87),coat)
 orb(head,Vector3(0,-.113,size*.23),Vector3(size*.85,size*.45,size*.51),cream)
 if kind=="owl":horn(head,Vector3(0,-.10,.44),.1,.18,trim,0,2.05)
 elif kind not in ["moth","ray","newt"]:orb(head,Vector3(0,-.067,.48*size),Vector3(.124,.081,.09),ink)
 else:orb(head,Vector3(0,-.125,.438),Vector3(.095,.034,.03),ink)
 for side in [-1.0,1.0]:
  var s:float=side
  if kind in ["owl","moth"]:
   orb(head,Vector3(s*.189,.025,.307),Vector3(.365,.37,.17),cream)
  var eye:=Node3D.new()
  head.add_child(eye)
  eyes.append(eye)
  eye.position=Vector3(s*size*.223,.023,size*.39+(.053 if kind in ["owl","moth"] else .0))
  eye.rotation.y=s*.26
  orb(eye,Vector3.ZERO,Vector3(.154,.202,.091),ink)
  orb(eye,Vector3(.016,-.038,.023),Vector3(.106,.10,.055),trim,.31)
  orb(eye,Vector3(-.019,.042,.046),Vector3.ONE*.053,"#fffbe9",1.05)
  orb(head,Vector3(s*size*.308,-.092,size*.335),Vector3(.119,.054,.057),"#f68362",.18)
  match kind:
   "kit","drake","owl","fox":
    horn(head,Vector3(s*.264,.353,0),.187,.46,coat,-s*.31)
    horn(head,Vector3(s*.267,.365,.083),.109,.31,trim,-s*.31)
   "hare":
    orb(head,Vector3(s*.222,.573,-.09),Vector3(.237,.83,.206),coat).rotation.z=-s*.23
    orb(head,Vector3(s*.222,.59,-.025),Vector3(.16,.675,.12),trim,.22).rotation.z=-s*.23
   "stag":
    orb(head,Vector3(.388*s,.184,0),Vector3(.36,.17,.13),coat).rotation.z=s*.5
    horn(head,Vector3(.25*s,.504,0),.096,.74,trim,-s*.42,-.21,.61)
    horn(head,Vector3(.36*s,.623,.035),.063,.38,trim,-s*.99,.16,.44)
   "newt":
    for i in 3:orb(head,Vector3(s*.474,.197-.145*i,0),Vector3(.38,.143,.113),trim,.37).rotation.z=s*(.64-.51*i)
   "moth":
    orb(head,Vector3(.196*s,.44,0),Vector3(.052,.51,.052),ink).rotation.z=-s*.46
    orb(head,Vector3(.30*s,.665,0),Vector3.ONE*.141,trim,1.47)
   "cub","otter","mole":
    orb(head,Vector3(s*.31,.258,-.056),Vector3(.279,.302,.18),coat)
    orb(head,Vector3(s*.31,.258,-.008),Vector3(.181,.19,.126),trim)
   "ray":
    horn(head,Vector3(.245*s,.277,0),.105,.39,trim,-s*.72)
  if flap:wing(s)
  if kind not in ["moth","ray"]:
   for j in (2 if longbody else 1):
    var joint:=Node3D.new()
    core.add_child(joint)
    legs.append(joint)
    joint.position=Vector3(s*width*.292,-.094,(j-.5)*.64 if longbody else 0)
    orb(joint,Vector3(0,-ground*.32,0),Vector3(.214,ground*.85,.26),coat)
    orb(joint,Vector3(0,-ground+.184,.055),Vector3(.223,.182,.335),ink if stout or kind=="stag" else cream)
  if not longbody and not flap:
   orb(core,Vector3(s*.32,0,.152),Vector3(.195,.361,.19),coat).rotation.z=s*.42
   orb(core,Vector3(s*.37,-.137,.18),Vector3(.173,.151,.186),cream)
 if kind in ["cub","tortoise","mole"]:
  orb(core,Vector3(0,.181,-.19),Vector3(1.01,.73,.967),"#504352")
  for i in 5:
   var a:=TAU*i/5
   horn(core,Vector3(.33*cos(a),.481,-.19+.31*sin(a)),.185,.49 if kind=="mole" else .298,trim,-cos(a)*.4,sin(a)*.38,.27)
  horn(head,Vector3(0,.32,.12),.132,.24,trim)
 elif kind!="moth":
  tail.position=Vector3(0,.02,-depth*.39)
  var length:=.43 if kind in ["hare","owl"] else .84
  orb(tail,Vector3(0,.143,-length*.33),Vector3(.249,.254,length),coat).rotation.x=.51
  orb(tail,Vector3(0,.31,-length*.67),Vector3(.304,.29,length*.57),trim,.29).rotation.x=.7
 for j in 3:
  var leaf:=orb(head,Vector3((j-1)*.105,.33,.084),Vector3(.12,.302,.115),trim,.17)
  leaf.rotation=Vector3(-.54,0,(1-j)*.76)
 if id==4:
  for i in 7:
   orb(core,Vector3(.309*sin(i*.898),.134+.168*cos(i*.898),.304),Vector3(.28,.33,.254),cream)
  for i in 3:
   horn(tail,Vector3(.142*(i-1),.47,-.626),.174,.598,"#ffb529",.44*(1-i),-.61,1.28)
  var fire:=OmniLight3D.new()
  tail.add_child(fire)
  fire.position=Vector3(0,.55,-.48)
  fire.light_color=Color("#ff6d22")
  fire.light_energy=1.24
  fire.omni_range=1.34
 if id==1:
  for j in 7:
   orb(core,Vector3(.225*sin(j),.33,-.25+.221*cos(j)),Vector3(.24,.42,.19),trim).rotation.z=sin(j)
  orb(core,Vector3(0,.554,-.2),Vector3.ONE*.28,"#ff877b",.26)

func wing(s:float):
 var joint:=Node3D.new()
 core.add_child(joint)
 joint.position=Vector3(.22*s,.107,-.10)
 wings.append(joint)
 if kind=="moth":
  for k in 2:
   var y:=.297-k*.604
   var x:=s*(.446-.10*k)
   for j in 3:
    var f:float=[1,.8,.39][j]
    var color:String=[ink,trim,coat][j]
    orb(joint,Vector3(x,y,j*.036),Vector3(.6,.986-.22*k,.109)*f,color,.28).rotation.z=s*(-.91+k*1.74)
   orb(joint,Vector3(x,y,.089),Vector3.ONE*.152,cream,.8)
 else:
  for i in 5:
   orb(joint,Vector3(s*(.436-i*.049),.024,.052-i*.139),Vector3(.97-i*.09,.152,.277),trim if i in [0,4] else coat,.11).rotation.y=-s*i*.12

func face(d:Vector3,dt:float):
 if absf(d.x)+absf(d.z)>.002:rotation.y=lerp_angle(rotation.y,atan2(d.x,d.z),1-exp(-dt*11))

func pose(dt:float,speed:=0.0,charge:=0.0,leap:=0.0,twist:=0.0):
 age+=dt
 hurt=move_toward(hurt,0,dt*3.7)
 var stride:=minf(speed*.74,1)
 gait+=dt*(3.9+speed*3.6)
 var bob:=sin(age*3.62)
 core.position=Vector3(0,leap-.116*charge,.12*charge-.29*hurt)
 core.rotation=Vector3(charge*.38-leap*.45-hurt*.53,twist,.17*hurt)
 if mushroom:
  mushroom.flinch=hurt
  mushroom.pose(dt,speed,charge,0,0,leap,0)
  return
 core.position.y+=ground+.026*bob+(.422+.102*sin(age*3.4) if flap else absf(sin(gait))*.079*stride)
 head.rotation=Vector3(.08*cos(age*2.7)+.18*charge,.15*sin(age*1.91),.07*sin(age*2.64))
 tail.rotation=Vector3(.27*bob,.52*sin(age*4.41),0)
 for eye in eyes:eye.scale.y=.08 if fmod(age,3.31)<.097 else 1.0
 for i in wings.size():wings[i].rotation.z=(i*2-1)*sin(age*(10.6 if kind=="moth" else 7.1))*.79
 for i in legs.size():
  var sign_step:=1 if (i==0 or i==3) else -1
  legs[i].rotation.x=sin(gait)*sign_step*.68*stride
  legs[i].position.y=-.094+maxf(0,cos(gait)*sign_step)*.116*stride
