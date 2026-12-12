extends RefCounted

const TRACKS := Vector2(402, 416)
const DEN_A := Vector2(653, 584)
const DEN_B := Vector2(807, 412)
const TRAIL_GATE := Vector2(1013, 481)
const TRAIL_SITES := [
 [TRACKS, DEN_A, DEN_B, TRAIL_GATE],
 [Vector2(467, 504), Vector2(636, 424), Vector2(837, 571), Vector2(1010, 459)],
 [Vector2(378, 565), Vector2(540, 430), Vector2(838, 521), Vector2(1010, 459)],
 [Vector2(333, 470), Vector2(609, 555), Vector2(789, 447), Vector2(1013, 518)],
 [Vector2(405, 542), Vector2(583, 431), Vector2(799, 539), Vector2(1013, 460)],
 [Vector2(470, 435), Vector2(648, 541), Vector2(860, 447), Vector2(1005, 547)],
 [Vector2(405, 450), Vector2(587, 575), Vector2(846, 466), Vector2(1014, 523)],
 [Vector2(438, 532), Vector2(647, 432), Vector2(824, 551), Vector2(1014, 523)],
]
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
}

static func field_art(chapter: int) -> String:
 match chapter:
  0: return "regions/trails"
  1, 2: return "regions/trail_hollow"
  3: return "regions/trail_ember"
  4: return "regions/trail_tidal"
  5: return "regions/trail_frost"
  _: return "regions/highlands"

static func hunt(id: String) -> Dictionary:
 return {"foe":id, "phases":[100], "pulse":17, "seconds":2.22, "recruit":true,
  "reward":id, "clear":"Wildkin recruited. Return through the trail gate."}
