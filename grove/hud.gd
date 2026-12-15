extends Control
const A=preload("res://grove/atlas.gd")
const GOLD=Color("#ffdb8b")
const MILK=Color("#fff6df")
const FAINT=Color("#bdd3c8")
const DEEP=Color("#0b201ff3")
const PINE=Color("#173b34")
const OUT=Color("#6f957d88")
var g:Node
var hits:Array=[]
var font:=ThemeDB.fallback_font
var bold:=FontVariation.new()
var cache:={}
func _ready():
 bold.base_font=font
 bold.variation_embolden=.62
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 size=Vector2(1152,768)

func box(x,y,w,h,bg:=DEEP,edge:=Color.TRANSPARENT,r:=14):
 var key:=[bg,edge,r]
 if not cache.has(key):
  var style:=StyleBoxFlat.new()
  style.bg_color=bg
  style.set_corner_radius_all(r)
  style.border_color=edge
  style.set_border_width_all(1 if edge.a>0 else 0)
  cache[key]=style
 draw_style_box(cache[key],Rect2(x,y,w,h))

func txt(x,y,s:String,px:=18,c:=MILK,heavy:=false,centered:=false):
 var f:Font=bold if heavy else font
 var at:=Vector2(x,y)
 if centered:at.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
 draw_string(f,at+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(0,.035,.028,.67))
 draw_string(f,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func mid(y,s:String,px:=18,c:=MILK,heavy:=false):
 txt(576,y,s,px,c,heavy,true)

func hit(x,y,w,h,action:int):
 hits.append([Rect2(x,y,w,h),action])
func press(p:Vector2):
 for pair in hits:
  if pair[0].has_point(p):
   var action:int=pair[1]
   if action<0:g.pick(-1-action)
   else:g.command(action)
   break

func hue(id:int)->Color:return Color(A.HUES[id>>2])

func _draw():
 if not g:return
 hits.clear()
 match g.mode:
  "story","choose":intro()
  "ending":
   box(98,492,956,220)
   mid(535,"THE WILDHEART    /    FIVE VOICES",16,GOLD,true)
   mid(590,"The valley sings again",35,MILK,true)
   mid(635,"Mira   “Each of your companions brought back a different note. Listen to them together.”",18)
   mid(680,"E    Keep exploring   •   "+str(g.team.size())+" of 20 companions",17,GOLD,true)
   hit(0,0,1152,768,KEY_E)
  "world":explore()
  "battle":fight()
  "result":result()
 if g.overlay!="":
  hits.clear()
  draw_rect(Rect2(0,0,1152,768),Color(.015,.055,.065,.7))
  if g.overlay=="team":team()
  else:atlas()

func intro():
 if g.mode=="story":
  draw_rect(Rect2(0,0,1152,41),DEEP)
  mid(28,"W I L D B O U N D      /      F I R S T    B O N D S",15,GOLD,true)
  box(65,538,1022,190,DEEP,OUT,21)
  txt(106,580,"MIRA    /    HAVENWOOD",16,GOLD,true)
  if g.page==0:
   txt(106,626,"“Every morning, five different calls used to wake this village.",25,MILK,true)
   txt(106,662,"Last night a violet crack split the ground. Today I heard none.”",24)
  else:
   txt(106,626,"“Choose a friend. Let them lead the fight and listen for a reply.",24,MILK,true)
   txt(106,662,"Bring back a voice from each habitat to heal the Wildheart.”",24)
  txt(844,705,"E    /    Continue    "+str(g.page+1)+" of 2",16,GOLD,true)
  hit(0,0,1152,768,KEY_E)
 else:
  box(332,33,488,96,DEEP,OUT,20)
  mid(66,"HAVENWOOD    /    FIRST BOND",15,GOLD,true)
  mid(106,"Who will walk beside you?",28,MILK,true)
  for j in 4:
   var id:int=A.STARTERS[j]
   var x:=29+j*275
   var sel:bool=g.choice==j
   var c:=hue(id)
   box(x,532,267,139,PINE if sel else DEEP,c if sel else OUT)
   txt(x+18,562,str(j+1)+"   /   "+A.ELEMENTS[j].to_upper()+"   •   "+["HEAL","POWER","EVADE","GUARD"][j],14,c,true)
   txt(x+18,601,A.NAMES[id],27,MILK,true)
   txt(x+18,631,A.MOVES[id],17,c,true)
   txt(x+18,654,A.TRAITS[A.EFFECTS[id]],15,FAINT)
   hit(x,187,267,484,KEY_1+j)
  box(345,687,462,57,DEEP,GOLD,26)
  mid(723,"E    /    Choose "+A.NAMES[A.STARTERS[g.choice]],21,GOLD,true)
  hit(345,687,462,57,KEY_E)

func explore():
 var zone:int=maxi(g.zone,0)
 var c:=Color(A.HUES[zone])
 box(23,22,345,89,DEEP,OUT)
 txt(43,54,A.REGIONS[zone],23,c,true)
 txt(43,87,"Wildheart   %d / 5      •      Team   %d / 20"%[g.collected(),g.team.size()],17)
 var pos:=Vector2(1044,113)
 draw_circle(pos,87,DEEP)
 draw_arc(pos,85,0,TAU,72,OUT,1.75,true)
 for id in 20:
  var v:Vector2=(A.DENS[id]-A.flat(g.hero.position)).rotated(g.yaw)*1.73
  if v.length()>72 and id!=g.tracked:continue
  var dot:=pos+v.limit_length(73)
  draw_circle(dot,4.7 if id not in g.team else 2.75,hue(id))
  if id==g.tracked:draw_arc(dot,9,0,TAU,25,GOLD,2,true)
 draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-11),pos+Vector2(7,8),pos+Vector2(0,5),pos+Vector2(-7,8)]),MILK)
 if g.tracked>=0:
  var d:float=A.flat(g.hero.position).distance_to(A.DENS[g.tracked])
  txt(1044,222,A.NAMES[g.tracked]+"   %d m"%roundi(d),17,GOLD,true,true)
 if g.near_id>=0:
  box(347,585,458,65,DEEP,GOLD,30)
  var label:String="Train with" if g.near_id in g.team else "Challenge"
  mid(626,"E     "+label+" "+A.NAMES[g.near_id],22,GOLD,true)
 elif g.timer>0:
  box(270,594,612,52,DEEP,OUT)
  mid(627,g.message,17,MILK,true)
 box(23,676,296,68,DEEP,OUT)
 txt(43,703,A.NAMES[g.active]+"    Lv. "+str(g.level(g.active)),19,hue(g.active),true)
 txt(43,729,A.MOVES[g.active],16)
 box(346,686,780,56,DEEP,OUT)
 txt(367,721,"WASD   Walk      Shift   Run      H   Greet      M   Map      T   Team      E   Interact",17,MILK,true)

func bar(id:int,x:int,hp:int,total:int,desc:String):
 var c:=hue(id)
 box(x,28,369,106,DEEP,OUT)
 txt(x+18,54,desc+"   /   "+A.ELEMENTS[id>>2].to_upper(),14,c,true)
 txt(x+18,90,A.NAMES[id],24,MILK,true)
 txt(x+254,90,"%d / %d"%[hp,total],17,MILK,true)
 box(x+18,104,333,11,Color("#38504a"),Color.TRANSPARENT,5)
 if hp>0:box(x+18,104,maxf(5,333.0*hp/total),11,c,Color.TRANSPARENT,5)

func fight():
 var b=g.duel
 var id:int=g.active
 bar(id,26,b.health[id],g.maxhp(id),"PARTNER    LV. "+str(g.level(id)))
 bar(b.enemy,757,b.hp,b.max_wild,"WILD" if b.enemy not in g.team else "PRACTICE")
 box(465,37,222,41,DEEP)
 mid(64,"ROUND    %02d"%maxi(1,b.round_no+(1 if b.phase=="ready" else 0)),16,GOLD,true)
 box(194,534,764,53,DEEP,OUT,26)
 mid(568,b.detail,18,GOLD if b.ready_to_catch() else MILK,true)
 var ratio:=A.factor(id,b.enemy)
 var attack:="Pounce"
 var type:="Strong  ×1.35" if ratio>1 else "Resisted  ×0.76" if ratio<1 else "Physical hit"
 var charging:bool=b.cooldown.get(id,0)>0
 var titles:=[attack,A.MOVES[id],"Shelter","Heartcall"]
 var subs:=[type,"Recharging" if charging else A.TRAITS[A.EFFECTS[id]],"Heal 26 + block","Bond now" if b.ready_to_catch() else "On team" if b.enemy in g.team else "At 30% HP"]
 for i in 4:
  var x:=26+i*277
  var live:bool=b.phase=="ready" and not (i==1 and charging) and not (i==3 and not b.ready_to_catch())
  var c:Color=[MILK,hue(id),Color("#8bedcc"),GOLD][i] if live else FAINT
  box(x,605,268,91,PINE if live else DEEP,c if live else OUT)
  txt(x+16,642,["1","2","3","E"][i]+"    "+titles[i],21,c,true)
  txt(x+16,673,subs[i],16,c)
  hit(x,605,268,91,KEY_1+i)
 box(354,709,444,42,DEEP)
 mid(736,"T    Switch partner          R    Withdraw",16,MILK,true)
 hit(354,709,220,42,KEY_T)
 hit(574,709,224,42,KEY_R)

func result():
 var d=g.duel
 var title:String={"won":"Practice complete","lost":"Time to rest","caught":A.NAMES[d.enemy]+" joined your team"}[d.outcome]
 box(132,521,888,197,DEEP,OUT,24)
 mid(566,"W I L D B O U N D    /    "+A.REGIONS[d.enemy>>2].to_upper(),15,hue(d.enemy),true)
 mid(617,title,32,MILK,true)
 mid(654,"Your companions will recover at Havenwood." if d.outcome=="lost" else A.NAMES[g.active]+"   Lv. "+str(g.level(g.active))+"      •      T   Switch partners on the trail",18)
 mid(694,"E    Continue",18,GOLD,true)
 hit(0,0,1152,768,KEY_E)

func team():
 box(38,52,1076,664,DEEP,OUT,23)
 txt(75,112,"Your companions",33,MILK,true)
 txt(833,107,"T    Close       E    Deploy",17,GOLD,true)
 for i in g.team.size():
  var id:int=g.team[i]
  var x:int=74+i%5*202
  var y:=149+floori(i/5.0)*112
  var c:=hue(id)
  box(x,y,193,103,PINE if i==g.cursor else Color("#132e29"),GOLD if i==g.cursor else OUT)
  txt(x+12,y+27,("LEAD   " if id==g.active else "")+A.ELEMENTS[id>>2].to_upper()+"  •  LV "+str(g.level(id)),13,c,true)
  txt(x+12,y+56,A.NAMES[id],19,MILK,true)
  var hp:int=g.duel.health.get(id,g.maxhp(id)) if g.mode=="battle" else g.maxhp(id)
  txt(x+12,y+85,"%d / %d HP"%[hp,g.maxhp(id)],15,c)
  hit(x,y,193,103,-1-i)
 var selected:int=g.team[g.cursor]
 txt(76,640,A.MOVES[selected]+"    /    "+A.TRAITS[A.EFFECTS[selected]],22,hue(selected),true)
 txt(76,680,A.TRAILS[selected]+"     •     Strong against "+A.ELEMENTS[A.STRONG[selected>>2]],17)
 hit(826,67,132,63,KEY_T)
 hit(958,67,132,63,KEY_E)

func atlas():
 box(25,29,1102,710,DEEP,OUT,20)
 txt(61,87,"Verdant Reach",32,GOLD,true)
 txt(845,84,"M    Close      E    Track",17,MILK,true)
 hit(816,40,140,68,KEY_M)
 hit(956,40,140,68,KEY_E)
 var origin:=Vector2(322,407)
 var sc:=4.04
 var offset:=Vector2(0,12)
 for z in [1,2,3,4,0]:
  var pt:Vector2=origin+(A.CAMPS[z]+offset)*sc
  var c:=Color(A.HUES[z])
  var size:=Vector2(175,190) if z!=0 else Vector2(120,392)
  draw_rect(Rect2(pt-size/2 if z!=0 else origin-size/2,size),Color(c,.15))
 draw_circle(origin+Vector2(37,35)*sc,32,Color("#188f9e"))
 for x in [-48,-26,0,26,48]:
  draw_line(origin+Vector2(x,-36)*sc,origin+Vector2(x,46 if x==0 else 36)*sc,OUT,3)
 for y in [-24,12,24]:draw_line(origin+Vector2(-48,y)*sc,origin+Vector2(48,y)*sc,OUT,3)
 for id in 20:
  var pos:Vector2=origin+(A.DENS[id]+offset)*sc
  draw_circle(pos,14,hue(id))
  draw_circle(pos,11,DEEP)
  txt(pos.x,pos.y+5,str(id+1),13,hue(id),true,true)
  if id==g.cursor or g.tracked==id:draw_arc(pos,19,0,TAU,36,GOLD if id==g.cursor else MILK,2)
  hit(pos.x-17,pos.y-17,34,34,-1-id)
 var marker:Vector2=origin+(A.flat(g.hero.position)+offset)*sc
 draw_circle(marker,8,Color("#ffffff"))
 draw_circle(marker,5,Color("#ff652b"))
 txt(65,151,"N     /     WHITE DOT   •   YOU",14,FAINT,true)
 for z in 5:
  var y:=127+z*102
  var c:=Color(A.HUES[z])
  var gate:bool=z in g.visited
  txt(605,y+18,str(z+1)+"    "+A.REGIONS[z],18,c,true)
  txt(928,y+18,"Travel here" if gate else "Walk to unlock",15,FAINT)
  hit(601,y-8,480,35,KEY_1+z)
  for i in 4:
   var id:=z*4+i
   var x:=605+(i%2)*242
   var ty:=y+46+floori(i*.5)*27
   var title:="%02d   %s"%[id+1,A.NAMES[id]]
   if id in g.team:title+="   +"
   if id==g.cursor:box(x-5,ty-20,231,25,PINE,c,5)
   txt(x,ty,title,16,GOLD if id==g.cursor else MILK)
   hit(x-5,ty-20,231,25,-1-id)
 txt(64,657,"Select a species to track it.   +   On team",17,MILK,true)
 txt(64,694,"1 – 5    Visit a camp once to unlock fast travel",16,FAINT)
 txt(607,662,A.MOVES[g.cursor]+"    /    "+A.TRAITS[A.EFFECTS[g.cursor]],18,hue(g.cursor),true)
 txt(607,697,A.TRAILS[g.cursor],17)
