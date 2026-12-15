extends RefCounted
## Entries are grouped by habitat. The second coordinate on the map is world Z.
const REGIONS=["Sunmeadow","Emberfall","Silverstream","Stone Hollow","Frostveil"]
const ELEMENTS=["Grove","Ember","Tide","Stone","Frost"]
const HUES=["#a7e879","#ff9b57","#71dffe","#f1ca81","#b9bcff"]
const STRONG=[3,0,1,4,2]
const CAMPS=[Vector2(0,10),Vector2(-37,12),Vector2(37,12),Vector2(-37,-36),Vector2(37,-36)]
const STARTERS=[1,4,8,12]
const NAMES=[
 "Shroomble","Mosskit","Thistleskip","Lantern Moth",
 "Cindlet","Ashwing","Coalhorn","Sunplume",
 "Bubbryn","Brookwhisk","Ripplefin","Reedwing",
 "Pebblit","Crystmole","Stoneback","Cliffowl",
 "Rimehorn","Snowdrop","Glintwing","Driftpaw"]
const DENS=[
 Vector2(0,-3),Vector2(0,-24),Vector2(0,34),Vector2(0,-48),
 Vector2(-48,0),Vector2(-26,0),Vector2(-48,24),Vector2(-26,24),
 Vector2(48,24),Vector2(26,0),Vector2(48,0),Vector2(26,24),
 Vector2(-26,-24),Vector2(-48,-48),Vector2(-48,-24),Vector2(-26,-48),
 Vector2(48,-48),Vector2(26,-24),Vector2(26,-48),Vector2(48,-24)]
const FORMS=["fungus","kit","hare","moth","fox","drake","stag","owl","newt","otter","ray","moth","cub","mole","tortoise","owl","stag","hare","ray","kit"]
const COATS=["9d4baf","52ab6b","b38ac5","73469d","ea7636","a33837","502d35","c34923","42bada","36749b","19799d","339487","c18251","735079","4d6861","885337","94b6d9","e2dbff","8368c5","5d77bb"]
const TRIM=["ffad82","bded47","ff86b4","ffb135","ff751f","ff9b42","f86b24","ffcd48","ff988b","85ebfc","52fbd0","b9ef62","ffca60","e877fb","dfb053","ffe699","83fdff","b792ef","6deaff","df97fd"]
const MOVES=["Drowsy Spores","Briar Bloom","Hare's Feint","Moonlit Dust","Embertrail","Cinder Swoop","Kiln Rush","Solar Fan","Bubble Slip","Spring Surge","Wave Fold","Reed Song","Quartz Wall","Faultline Drill","Granite Shell","Echo Call","Hoarfrost Charge","Snow Veil","Ice Prism","Drift Fang"]
const EFFECTS=["sleep","mend","dodge","mark","burn","dodge","burn","mark","dodge","mend","mark","sleep","shield","mark","shield","sleep","sleep","mend","shield","burn"]
const TRAITS={"mend":"Heal 24 HP","burn":"Two extra hits","dodge":"Evade the reply","shield":"Block two hits","mark":"Next hit +18","sleep":"Skip their turn"}
const HP=[106,102,91,88,98,95,121,93,99,107,102,92,126,112,130,97,122,96,104,101]
const POWER=[21,23,27,25,29,28,23,26,24,23,26,25,20,26,20,26,25,24,25,28]
const TRAILS=["Under the mushroom caps","By the old root trail","On the south meadow","Where the canopy glows","Among the warm stones","Above the ash path","Beside the lava vents","In the copper leaves","Along the southern pool","On the river path","Near the blue shallows","In the tall reeds","Under the stone arch","In the amethyst field","On the basalt shelf","High along the cliffs","Near the ice spires","On the snowy pass","Above the frozen trail","Below the blue pines"]
static func point(v:Vector2)->Vector3:return Vector3(v.x,0,v.y)
static func flat(p:Vector3)->Vector2:return Vector2(p.x,p.z)
static func zone(p:Vector3)->int:
 if absf(p.x)<15:return 0
 if p.z> -12:return 1 if p.x<0 else 2
 return 3 if p.x<0 else 4
static func factor(a:int,b:int)->float:
 if STRONG[a>>2]==b>>2:return 1.35
 if STRONG[b>>2]==a>>2:return .76
 return 1.0
