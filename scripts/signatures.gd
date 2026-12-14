extends RefCounted
## Catalog and target effects shared by the campaign and Two-Player Hunt.

enum Effect { BURN, SNARE, GUARD, MEND, MARK, STAGGER }
const CAST_DURATION := 0.84

const MOVES := {
	"cindlet":     {"name":"Embertrail",        "effect":Effect.BURN,    "power":10, "extra":5,  "reach":184.0, "cooldown":5.5},
	"shroomble":   {"name":"Drowsy Spores",     "effect":Effect.SNARE,   "power":15, "extra":3.0,"reach":176.0, "cooldown":6.0},
	"mosskit":     {"name":"Briar Snare",       "effect":Effect.SNARE,   "power":16, "extra":2.6,"reach":225.0, "cooldown":5.8},
	"crystmole":   {"name":"Faultline Drill",   "effect":Effect.MARK,    "power":14, "extra":16, "reach":163.0, "cooldown":5.4},
	"thistleskip": {"name":"Hare's Feint",      "effect":Effect.STAGGER, "power":19, "extra":1.2,"reach":181.0, "cooldown":4.4},
	"ashwing":     {"name":"Cinder Swoop",      "effect":Effect.BURN,    "power":15, "extra":4,  "reach":245.0, "cooldown":6.1},
	"brookwhisk":  {"name":"Springwater Surge", "effect":Effect.MEND,    "power":17, "extra":22, "reach":195.0, "cooldown":6.5},
	"rimehorn":    {"name":"Hoarfrost Charge",  "effect":Effect.SNARE,   "power":23, "extra":2.5,"reach":161.0, "cooldown":5.5},
	"lanternmoth": {"name":"Moonlit Dust",      "effect":Effect.MARK,    "power":12, "extra":20, "reach":246.0, "cooldown":5.8},
	"stoneback":   {"name":"Granite Shell",     "effect":Effect.GUARD,   "power":12, "extra":3.4,"reach":164.0, "cooldown":6.3},
	"solcinder":   {"name":"Sunblade Wake",     "effect":Effect.BURN,    "power":19, "extra":7,  "reach":227.0, "cooldown":5.6},
	"mycrown":     {"name":"Spore Dominion",    "effect":Effect.SNARE,   "power":23, "extra":3.8,"reach":216.0, "cooldown":6.5},
	"mosswarden":  {"name":"Canopy Bulwark",    "effect":Effect.GUARD,   "power":20, "extra":4.6,"reach":214.0, "cooldown":6.4},
	"veinburrow":  {"name":"Shattervein",       "effect":Effect.MARK,    "power":24, "extra":24, "reach":203.0, "cooldown":5.8},
	"copperdrake": {"name":"Furnace Dive",      "effect":Effect.STAGGER, "power":35, "extra":1.4,"reach":250.0, "cooldown":6.5},
	"tideweaver":  {"name":"Restoring Current", "effect":Effect.MEND,    "power":24, "extra":33, "reach":230.0, "cooldown":6.8},
	"bramblejack": {"name":"Thornstep",         "effect":Effect.STAGGER, "power":29, "extra":1.6,"reach":210.0, "cooldown":5.0},
	"cairnback":   {"name":"Cairn Bastion",     "effect":Effect.GUARD,   "power":21, "extra":5.0,"reach":188.0, "cooldown":6.6},
	"moonveil":    {"name":"Veil of Lanterns",  "effect":Effect.MARK,    "power":18, "extra":26, "reach":255.0, "cooldown":6.0},
	"glacihart":   {"name":"Whiteout Stampede", "effect":Effect.SNARE,   "power":30, "extra":3.1,"reach":190.0, "cooldown":6.2},
}

const BOSS_MOVES := {
	"sentinel": {"name":"Kiln Eruption", "radius":164.0, "inner":0.0, "aimed":false, "detail":"A wide eruption centered on the Sentinel."},
	"abyss":    {"name":"Undertow Ring", "radius":182.0, "inner":60.0,"aimed":false, "detail":"A tidal ring with a safe pocket close to the Warden."},
	"glacier":  {"name":"Glacier Break", "radius":200.0, "inner":0.0, "aimed":false, "detail":"A broad frost shockwave. Run out early or take cover."},
	"engine":   {"name":"Fault Lock",    "radius":104.0, "inner":0.0, "aimed":true,  "detail":"Locks onto your position when the warning appears. Move out of the marked area."},
}

const TINTS := {
	"Ember": Color("#ff953d"), "Grove": Color("#b7f484"), "Stone": Color("#f2c38e"),
	"Tide": Color("#65e2ff"), "Frost": Color("#b7caff"), "Fracture": Color("#d08fff"),
}
# Each arrow is an advantage. The reverse matchup resists damage.
const ADVANTAGE := {"Ember":"Grove", "Grove":"Stone", "Stone":"Frost", "Frost":"Tide", "Tide":"Ember"}

static func tint(element: String) -> Color:
	return TINTS.get(element, Color.WHITE)

static func damage(amount: int, source: String, target: String) -> int:
	if source == target:
		return amount
	if ADVANTAGE.get(source) == target:
		return roundi(amount * 1.25)
	if ADVANTAGE.get(target) == source:
		return roundi(amount * 0.8)
	return amount

static func description(move: Dictionary) -> String:
	match move.effect:
		Effect.BURN: return "Burns the target for %d damage over three hits." % (int(move.extra) * 3)
		Effect.SNARE: return "Slows the target and its next attack for %.1fs." % float(move.extra)
		Effect.GUARD: return "Blocks the next pulse within %.1fs. Can be cast from safety." % float(move.extra)
		Effect.MEND: return "Restores %d HP. Can be cast out of attack range." % int(move.extra)
		Effect.MARK: return "Exposes the target for the next hit within 5s (+%d damage)." % int(move.extra)
		Effect.STAGGER: return "Delays the target's next attack by %.1fs." % float(move.extra)
	return ""

static func defensive(move: Dictionary) -> bool:
	return move.effect == Effect.GUARD or move.effect == Effect.MEND

class TargetEffects:
	const BURN_INTERVAL := 0.55
	var snare := 0.0
	var mark := 0.0
	var mark_bonus := 0
	var burn_hits := 0
	var burn_timer := 0.0
	var burn_damage := 0

	func clear() -> void:
		snare = 0.0
		mark = 0.0
		mark_bonus = 0
		burn_hits = 0

	func apply(move: Dictionary) -> void:
		match move.effect:
			Effect.BURN:
				burn_hits = 3
				burn_timer = BURN_INTERVAL
				burn_damage = int(move.extra)
			Effect.SNARE:
				snare = maxf(snare, float(move.extra))
			Effect.MARK:
				mark = 5.0
				mark_bonus = maxi(mark_bonus, int(move.extra))

	func take_mark() -> int:
		var bonus := mark_bonus if mark > 0.0 else 0
		mark = 0.0
		mark_bonus = 0
		return bonus

	func tick(delta: float) -> int:
		snare = maxf(0.0, snare - delta)
		mark = maxf(0.0, mark - delta)
		if mark == 0.0:
			mark_bonus = 0
		if burn_hits == 0:
			return 0
		burn_timer -= delta
		var dealt := 0
		while burn_timer <= 0.0 and burn_hits > 0:
			burn_hits -= 1
			burn_timer += BURN_INTERVAL
			dealt += burn_damage
		return dealt

static func draw_cast(canvas: CanvasItem, effect: int, origin: Vector2, target: Vector2, color: Color, remaining: float) -> void:
	var progress := 1.0 - clampf(remaining / CAST_DURATION, 0.0, 1.0)
	var alpha := 1.0 - progress
	var direction := origin.direction_to(target)
	var perpendicular := direction.orthogonal()
	if progress < 0.27:
		var charge := 1.0 - progress / 0.27
		for i in range(5):
			var ray := Vector2.from_angle(i * TAU / 5.0 + progress * 2.9)
			canvas.draw_line(origin + ray * (34.0 + 44.0 * charge), origin + ray * (16.0 + 36.0 * charge), Color(color.lightened(0.3), 0.88), 2.5, true)
	if progress > 0.20 and not effect in [Effect.GUARD, Effect.MEND]:
		var released := (progress - 0.20) / 0.8
		var ring := 9.0 + 66.0 * released
		canvas.draw_set_transform(target, 0, Vector2(1.0, 0.55))
		canvas.draw_arc(Vector2.ZERO, ring, 0, TAU, 40, Color(color, (1.0 - released) * 0.76), 3.0, true)
		canvas.draw_set_transform(Vector2.ZERO)
		for i in range(10):
			var ray := Vector2.from_angle(float(i) * TAU / 10.0 + 0.3)
			canvas.draw_line(target + ray * ring * 0.54, target + ray * ring, Color(color.lightened(0.45), (1.0 - released) * 0.82), 2, true)
	match effect:
		Effect.BURN, Effect.STAGGER:
			var cut := clampf((progress - 0.10) * 3.4, 0.0, 1.0)
			var head := origin.lerp(target, cut)
			if cut > 0.05:
				canvas.draw_colored_polygon(PackedVector2Array([origin, origin.lerp(head, 0.56) + perpendicular * 17.0 * alpha,
					head, origin.lerp(head, 0.56) - perpendicular * 12.0 * alpha]), Color(color, 0.75 * alpha))
				canvas.draw_line(origin.lerp(head, 0.22), head, Color(color.lightened(0.55), 0.95 * alpha), 4.2 * alpha + 1.0, true)
				for i in range(5):
					var offset := perpendicular * (float(i) - 2.0) * 10.2
					var start := origin.lerp(head, float(i) * 0.12)
					canvas.draw_line(start + offset, start.lerp(head, 0.75) + offset * 0.55, Color(color, alpha * 0.88), 2, true)
		Effect.SNARE, Effect.GUARD, Effect.MEND:
			var center := target if effect == Effect.SNARE else origin
			var radius := 16.0 + 55.0 * progress
			for i in range(12):
				var angle := i * TAU / 12.0 + progress
				var offset := Vector2(cos(angle), sin(angle) * 0.52) * radius
				canvas.draw_circle(center + offset, 2.5 + alpha * 3.0, Color(color, alpha), true, -1, true)
			canvas.draw_arc(center, radius * 0.75, 0, TAU, 40, Color(color, alpha * 0.65), 2, true)
		Effect.MARK:
			for i in range(3):
				var offset := Vector2.from_angle(i * TAU / 3 + progress) * (62.0 - 42 * progress)
				canvas.draw_line(target + offset, target + offset * 0.45, Color(color, alpha), 5, true)
