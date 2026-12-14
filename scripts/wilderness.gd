extends RefCounted

const ALTERNATE_DEN := [
 "lanternmoth", "thistleskip", "lanternmoth", "ashwing",
 "brookwhisk", "rimehorn", "stoneback", "lanternmoth",
]
const SPRING := Vector2(386, 561)
const COVER := Vector2(590, 464)
const RUNE := Vector2(685, 580)
const HABITATS := [
 ["thistleskip", "lanternmoth"], ["stoneback", "lanternmoth"], ["stoneback", "thistleskip"],
 ["ashwing", "stoneback"], ["brookwhisk", "lanternmoth"], ["rimehorn", "brookwhisk"],
 ["rimehorn", "ashwing"], ["rimehorn", "ashwing"],
]
const EVOLUTION := {
 "cindlet":"solcinder", "shroomble":"mycrown", "mosskit":"mosswarden", "crystmole":"veinburrow",
 "ashwing":"copperdrake", "brookwhisk":"tideweaver",
 "thistleskip":"bramblejack", "stoneback":"cairnback", "lanternmoth":"moonveil", "rimehorn":"glacihart",
}
const EVOLVE_BOND := 3
const EXTRA := {
 "thistleskip": {"name":"Thistleskip","element":"Grove","hp":91,"power":25,"height":72,"lore":"A quick hare that trails burrs and hides in bracken."},
 "ashwing": {"name":"Ashwing","element":"Ember","hp":96,"power":30,"height":74,"lore":"A young wyvern drawn to volcanic vents."},
 "brookwhisk": {"name":"Brookwhisk","element":"Tide","hp":108,"power":23,"height":75,"lore":"A creek runner that reads currents with its whiskers."},
 "rimehorn": {"name":"Rimehorn","element":"Frost","hp":114,"power":27,"height":83,"lore":"A sure-footed grazer that leaves crystalline tracks."},
 "lanternmoth": {"name":"Lantern Moth","element":"Grove","hp":90,"power":28,"height":76,"lore":"Its wings flicker with light gathered under the moon."},
 "stoneback": {"name":"Stoneback","element":"Stone","hp":128,"power":22,"height":73,"lore":"It curls beneath loose rocks to let the rain pass."},
 "solcinder": {"name":"Solcinder","element":"Ember","hp":125,"power":34,"height":94,"lore":"Cindlet's grown form trails a blade of radiant fire."},
 "mycrown": {"name":"Mycrown","element":"Grove","hp":136,"power":29,"height":97,"lore":"Shroomble's evolved crown shelters a colony of tiny spores."},
 "mosswarden": {"name":"Mosswarden","element":"Grove","hp":129,"power":34,"height":94,"lore":"Mosskit matures into the guardian of its old canopy."},
 "veinburrow": {"name":"Veinburrow","element":"Stone","hp":152,"power":31,"height":99,"lore":"Crystmole's fused plate armor rings when struck."},
 "copperdrake": {"name":"Copperdrake","element":"Ember","hp":126,"power":37,"height":102,"lore":"A mature Ashwing can stay aloft on a thermal updraft."},
 "tideweaver": {"name":"Tideweaver","element":"Tide","hp":145,"power":30,"height":99,"lore":"Brookwhisk becomes long-bodied and swift as a spring tide."},
 "bramblejack": {"name":"Bramblejack","element":"Grove","hp":116,"power":34,"height":87,"lore":"A grown Thistleskip threads thorn thickets so fast the branches close behind it."},
 "cairnback": {"name":"Cairnback","element":"Stone","hp":162,"power":31,"height":96,"lore":"A mature Stoneback stacks new stones on its own shell. Small Wildkin shelter underneath it."},
 "moonveil": {"name":"Moonveil","element":"Grove","hp":116,"power":35,"height":87,"lore":"Lantern Moth grows pale patterns that other Wildkin follow on nights with no moon."},
 "glacihart": {"name":"Glacihart","element":"Frost","hp":147,"power":36,"height":104,"lore":"Rimehorn's mature antlers hold the cold. Fresh frost forms in the tracks it leaves behind."},
}

static func hunt(id: String) -> Dictionary:
 return {"foe":id, "phases":[100], "pulse":17, "seconds":2.22, "recruit":true,
  "reward":id, "clear":"Wildkin recruited. Return through the trail gate."}
