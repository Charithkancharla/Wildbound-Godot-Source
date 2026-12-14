extends RefCounted
## The campaign story is discovered at field landmarks and resolved at the gates.

const CHAPTERS := [
	{
		"title":"A Light Gone Quiet", "speaker":"Keeper Rowan", "site":"Rowan's field camp",
		"intro":["Last night the bridge bell rang on its own. By dawn, the Wildheart lights along the river had gone out.", "Cindlet came all the way to camp with a spark in its tail. It keeps looking back at the meadow. I think it wants you to follow.", "Earn its trust, then look for tracks near the bend. Call its name before you ever ask it to fight."],
		"clue":["The footprints circle a split in the earth. A violet thread is pulling warmth out of the moss.", "Shroomble is guarding its nest. Weaken it and offer your hand when it stops defending itself."],
		"victory":["Shroomble brought back a shard of bark. There's a trail etched into it, leading to a waystation below Forgotten Hollow."],
	},
	{
		"title":"Under the Roots", "speaker":"Keeper Rowan", "site":"The Rootway post",
		"intro":["My sister Sera built the old waystations. Each one listened to the Wildheart so we could warn villages when the seasons turned.", "The Hollow post is humming again. The pattern sounds like her old signal for an emergency."],
		"clue":["Mosskit scraped soil off a service plate. Only one word survived: KEEP.", "The roots beyond it are moving against the wind. Follow Mosskit before they close."],
		"victory":["The Hollow door opened for Mosskit. Inside, a line of lights pointed deeper underground."],
	},
	{
		"title":"A Message in Stone", "speaker":"Sera’s recording", "site":"Cracked relay",
		"intro":["If this recorder still works, the winter reserves have failed. I diverted a little warmth from the Wildheart.", "The board called it temporary. Every day they asked me to turn the dial a little farther."],
		"clue":["Crystmole's taps repeat the relay signal. Something below is answering it.", "The Verdant Sigil can isolate this relay. Get it working before the roots seal the shaft."],
		"victory":["The Verdant Sigil answers your touch. A recording points to Emberfall, where somebody is still running the kiln."],
	},
	{
		"title":"The Price of Warmth", "speaker":"Keeper Rowan", "site":"Kiln watch shelter",
		"intro":["The kiln kept Havenwood warm through the long winter. My sister never told me she had put the Wildheart on its other end.", "There are empty nests all along this road. What saved us drove these Wildkin from their homes."],
		"clue":["The Kiln Sentinel is holding the final valve open. Its orders date back to the first frost.", "Take the Ember Sigil before the next surge reaches the valley."],
		"victory":["When the valve closed, the gauge dropped for the first time in years. The gauge on the coast is still rising."],
	},
	{
		"title":"The Flood Archive", "speaker":"Sera’s recording", "site":"Tide archive buoy",
		"intro":["I built the Engine to save one valley. I forgot to ask what the coast would lose.", "When the tides began running backward, I asked them to stop the intake. They told me the valley still needed the heat."],
		"clue":["The Abyss Warden circles the last intact archive. Its Undertow Ring leaves a safe pocket up close.", "The Tide Sigil holds the map to the main intake. Protect it from the next surge."],
		"victory":["The archive charts a pressure line up to Frostveil. Someone marked the glacier as the emergency shutoff."],
	},
	{
		"title":"Winter’s Debt", "speaker":"Keeper Rowan", "site":"Snowline shelter",
		"intro":["The glacier used to melt slowly all summer. Now a whole shelf goes every time the intake pulses.", "Sera sent me here with a warning. I didn't understand it until the road washed out behind me."],
		"clue":["The Glacier Custodian is bracing the shutoff with its shoulders. Its frost shockwave reaches farther than the others.", "The Frost Sigil will let the Custodian power down. Take shelter before the ice breaks."],
		"victory":["Your sigils shut the intake. The Engine still has a reserve, and the pulse at the Nexus is getting stronger."],
	},
	{
		"title":"The Heart That Remained", "speaker":"Sera’s recording", "site":"Broken intake tower",
		"intro":["I split my shutdown key into four sigils. If you're hearing this, somebody helped you bring them back together.", "The Engine will aim at whoever reaches for its core. When it marks the floor, keep moving."],
		"clue":["The sigils hum in the order your companions joined you. The broken path to the Engine lights up.", "Cindlet's spark was the first light the Engine missed. It is enough to guide you in."],
		"victory":["The Engine falls quiet. Somewhere beyond the ridge, the bridge bell rings once. Then the river carries the sound away.", "Rowan: The Wildheart is breathing again. Let's make a place where the creatures can come back on their own."],
	},
	{
		"title":"The Wildheart’s Trial", "speaker":"Keeper Rowan", "site":"New growth memorial",
		"intro":["Watch the young leaves at the foot of the old tower. They grew in the time it took us to walk back.", "The sanctuary wants to train guardians for the next winter. The Engine's shell can still simulate its old attacks. The trial is yours to take."],
		"clue":["The training shell recognizes your four sigils. Four phases are ready.", "Choose the partner you want beside you when you face all four."],
		"victory":["The trial lights go out, one by one. A new signal sounds from the valley: three soft notes, then silence.", "Rowan: That used to mean a storm was coming. Today, it means everyone made it home."],
	},
]

const HABITAT := {
	"cindlet":"Keeper Rowan’s field camp in Sunmeadow",
	"shroomble":"Sunmeadow’s first expedition arena",
	"mosskit":"Forgotten Hollow’s Rootway",
	"crystmole":"Forgotten Hollow’s relay chamber",
	"thistleskip":"Sunmeadow’s lower den and the Hollow",
	"stoneback":"Forgotten Hollow and Emberfall",
	"lanternmoth":"Sunmeadow, Forgotten Hollow, and Tidal Expanse",
	"ashwing":"Emberfall and Wildheart Nexus",
	"brookwhisk":"Tidal Expanse and Frostveil",
	"rimehorn":"Frostveil and Wildheart Nexus",
	"sentinel":"Emberfall’s kiln", "abyss":"The Flood Archive",
	"glacier":"Frostveil’s glacier shutoff", "engine":"Wildheart Nexus",
}

static func record(chapter: int) -> Dictionary:
	return CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)]
