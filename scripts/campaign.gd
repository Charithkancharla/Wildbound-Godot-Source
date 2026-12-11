extends RefCounted
## Encounter order, final-boss phases, and species definitions for the local campaign.

const ENTRY := Vector2(166, 500)
const PARTNER := Vector2(275, 482)
const FOE := Vector2(874, 477)
const EXIT := Vector2(1030, 445)
const SPECIES := {
	"cindlet": {"name":"Cindlet", "element":"Ember", "hp":100, "power":26, "height":67, "sprites":["eclipse/cindlet_idle", "eclipse/cindlet_run"], "lore":"A restless ember fox whose tail flares when a friend is nearby."},
	"shroomble": {"name":"Shroomble", "element":"Grove", "hp":110, "power":22, "height":66, "sprites":["eclipse/shroomble"], "lore":"This forest dweller warns its colony with rings of violet spores."},
	"mosskit": {"name":"Mosskit", "element":"Grove", "hp":98, "power":27, "height":68, "sprites":["creatures/mosskit"], "lore":"New leaves grow along its back where the old forest canopy lets light in."},
	"crystmole": {"name":"Crystmole", "element":"Stone", "hp":124, "power":24, "height":78, "sprites":["creatures/crystmole"], "lore":"Its crystal plates resonate with footsteps long before a traveler arrives."},
	"sentinel": {"name":"Kiln Sentinel", "element":"Ember", "height":106, "sprites":["creatures/sentinel"], "lore":"An ancient keeper that still circles the forgotten smelters."},
	"abyss": {"name":"Abyss Warden", "element":"Tide", "height":100, "sprites":["creatures/abyss"], "lore":"It carries the memory of drowned roads in the curl of its fin."},
	"glacier": {"name":"Glacier Custodian", "element":"Frost", "height":120, "sprites":["creatures/glacier"], "lore":"Ice settles into new layers on its shoulders every winter."},
	"engine": {"name":"Severance Engine", "element":"Fracture", "height":128, "sprites":["creatures/engine"], "lore":"A machine shaped around a stolen fragment of the Wildheart."},
}
const CHAPTERS := [
	{"region":"Sunmeadow", "title":"First Expedition", "art":"eclipse/sunmeadow", "foe":"shroomble", "phases":[100], "pulse":19, "seconds":2.3, "recruit":true, "reward":"shroomble", "intro":"Bond with Cindlet, then find the wild Shroomble.", "clear":"Shroomble joined your team. Follow the gold trail marker east."},
	{"region":"Forgotten Hollow", "title":"Under the Roots", "art":"regions/hollow", "foe":"mosskit", "phases":[112], "pulse":20, "seconds":2.15, "recruit":true, "reward":"mosskit", "intro":"Recruit Mosskit to follow the Fracture deeper into the Hollow.", "clear":"Mosskit knows a route through the old ruins."},
	{"region":"Forgotten Hollow", "title":"The Verdant Sigil", "art":"regions/hollow", "foe":"crystmole", "phases":[135], "pulse":22, "seconds":2.08, "recruit":false, "reward":"crystmole", "intro":"Challenge Crystmole to open the route to Emberfall.", "clear":"Verdant Sigil earned. Crystmole has joined your team."},
	{"region":"Emberfall", "title":"Ashes of Progress", "art":"regions/ember", "foe":"sentinel", "phases":[146], "pulse":22, "seconds":1.95, "recruit":false, "intro":"The Kiln Sentinel guards a passage to the coast.", "clear":"Ember Sigil earned. The route to Tidal Expanse is open."},
	{"region":"Tidal Expanse", "title":"Secrets Beneath the Tide", "art":"regions/tidal", "foe":"abyss", "phases":[122, 84], "pulse":24, "seconds":1.85, "recruit":false, "intro":"Defeat the Abyss Warden to recover the tide archive.", "clear":"Tidal Sigil earned. The archive points to Frostveil."},
	{"region":"Frostveil", "title":"The Frozen Truth", "art":"regions/frost", "foe":"glacier", "phases":[155, 96], "pulse":25, "seconds":1.82, "recruit":false, "intro":"Challenge the Glacier Custodian for the last sigil.", "clear":"Frost Sigil earned. The path to the Wildheart Nexus is open."},
	{"region":"Wildheart Nexus", "title":"The Last Resonance", "art":"regions/nexus", "foe":"engine", "phases":[150, 112, 96], "pulse":26, "seconds":1.72, "recruit":false, "intro":"Shut down all three phases of the Severance Engine.", "clear":"The engine is silent. Approach the gold marker to restore the Wildheart."},
	{"region":"Wildheart Nexus", "title":"Crown Trial", "art":"regions/nexus", "foe":"engine", "phases":[138, 126, 118, 112], "pulse":27, "seconds":1.6, "recruit":false, "intro":"Face the four-phase Crown Trial, with any recruited Wildkin.", "clear":"Crown earned. Your expedition is complete."},
]
const FINALE := 6
