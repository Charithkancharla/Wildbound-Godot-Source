extends Node2D
## Cel ranger. All joints are in the original 362-pixel cell coordinates.
## The stance foot moves opposite the actor at the same speed until toe-off.
const SHEET = preload("res://art/anime/ranger.png")
const CELL := 362
const SIDE := Vector2(0, CELL)
const RUN := Vector2(3 * CELL, CELL)
const BACK := Vector2(0, 2 * CELL)
const SHADE := Color(0.73, 0.78, 0.86)
const Art = preload("res://scripts/visual_art.gd")
signal planted(point: Vector2)
var cycle := 0.0
var amount := 0.0
var sprint := 0.0
var clock := 0.0
var idle_time := 0.0
var settle := 0.0
var lean := 0.0
var reach := 0.0
var gesture_time := 0.0
var row := 1
var face := 1.0
var unit := 0.3
var stride := 112.0
var stance := 0.37
var tilt := 0.0

func greet() -> void:
	gesture_time = 0.9

func advance(dt: float, motion: Vector2, heading: Vector2, height: float) -> void:
	clock += dt
	unit = height / 332.0
	var travel := motion.length()
	var moving := travel > 0.01
	var speed := travel / maxf(dt, 0.001)
	if moving:
		gesture_time = 0.0
		if amount < 0.01:
			cycle = 0.0
			settle = 0.55
		idle_time = 0
	else:
		if idle_time == 0 and amount > 0.4:
			settle = 1.0
		idle_time += dt
	if absf(heading.x) >= absf(heading.y) * 0.94:
		face = signf(heading.x)
		row = 1
	else:
		row = 0 if heading.y > 0 else 2
	gesture_time = maxf(0, gesture_time - dt)
	reach = smoothstep(0, 0.24, 0.9 - gesture_time) * smoothstep(0, 0.32, gesture_time)
	amount = move_toward(amount, float(moving), dt * (9 if moving else 6))
	sprint = move_toward(sprint, smoothstep(123, 205, speed), dt * 7)
	settle = move_toward(settle, 0, dt * 5.5)
	lean = lerpf(lean, clampf(motion.x / maxf(dt * 225, 0.01), -1, 1), 1 - exp(-dt * 11))
	tilt = lerpf(tilt, 0.055 * lean if row != 1 else -0.045 * settle, 1 - exp(-dt * 12))
	stride = lerpf(70, 112, sprint) * (1.0 if row == 1 else 0.80)
	stance = lerpf(0.55, 0.35, sprint)
	if moving:
		var before := floori(cycle * 2)
		cycle += travel / stride
		if floori(cycle * 2) != before:
			var offset := _foot(0.0, 1 if cycle >= 1.0 else -1, false)
			planted.emit(offset * unit * Vector2(face if row == 1 else 1.0, 1))
		cycle = fposmod(cycle, 1.0)
	queue_redraw()

# Local boot sole. Swing uses a late extension and a quicker passing pose.
func _foot(t: float, side: int, lift: bool) -> Vector2:
	var swing := clampf((t - stance) / (1 - stance), 0, 1)
	var span := stride * stance / unit
	var x := (stance * 0.5 - t) * stride / unit
	if t > stance:
		x = (smoothstep(0.16, 0.93, swing) - 0.5) * span
		x -= sin(swing * PI) * sprint * 31
	var rise := sin(swing * PI) * (16 + 46 * sprint) if lift else 0.0
	if row == 1:
		return Vector2(lerpf(-18 * side, x, amount), -rise * amount - (9 if side < 0 else 0))
	var sign_y := 1.0 if row == 0 else -1.0
	return Vector2(30 * side, (sign_y * x * 0.42 - rise * 0.45) * amount)

# Draw a textured, joint-local polygon without changing the source atlas.
func _piece(cell: Vector2, pivot: Vector2, target: Vector2, angle: float, outline: PackedVector2Array, tint := Color.WHITE, stretch := Vector2.ONE) -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for p in outline:
		points.append(target + ((p - pivot) * stretch).rotated(angle))
		uv.append((p + cell) / SHEET.get_size())
	draw_polygon(points, PackedColorArray([tint]), uv, SHEET)

func _limb(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var n := (b-a).normalized().orthogonal()
	draw_line(a, b, Color("#19181e"), width + 4, true)
	draw_circle(b, width * 0.5 + 2, Color("#19181e"), true, -1, true)
	draw_line(a, b, color, width, true)
	draw_circle(b, width * 0.5, color, true, -1, true)
	draw_line(a + n * width * 0.29, b + n * width * 0.28, color.lightened(0.12), width * 0.16, true)

func _leg(hip: Vector2, sole: Vector2, side: int, step_time: float) -> void:
	var near := side == 1
	var tint := SHADE if not near and row == 1 else Color.WHITE
	var ankle := sole - Vector2(0, 18)
	var line := ankle - hip
	var bend := sqrt(maxf(1, 70 * 70 - line.length_squared() * 0.25))
	var knee := hip.lerp(ankle, 0.49)
	if row == 1:
		knee += line.normalized().orthogonal() * minf(69, bend) * (0.23 + 0.29 * amount + 0.49 * sprint + reach * 0.55)
	else:
		knee.x += side * (3 + bend * 0.08)
	_limb(hip, knee, 40, Color("#403333") * tint)
	_limb(knee, ankle, 27, Color("#553b30") * tint)
	var angle := (ankle-knee).angle() - PI * 0.5
	var thigh_angle := (knee-hip).angle() - PI*0.5
	_piece(RUN,Vector2(194,173),hip,thigh_angle+0.98,[Vector2(187,146),Vector2(249,191),Vector2(261,211),Vector2(241,232),Vector2(223,224),Vector2(178,192)],tint,Vector2(1,1)*(hip.distance_to(knee)/63.0))
	if row == 1:
		_piece(SIDE, Vector2(198,248), knee, angle, [Vector2(181,235),Vector2(217,235),Vector2(214,304),Vector2(183,304)], tint, Vector2(1, (ankle-knee).length()/54.0))
		# Separate ankle pivot keeps the sole level throughout the planted interval.
		var toe := angle * smoothstep(stance,stance+0.18,step_time) * (1-smoothstep(0.83,1,step_time))
		_piece(SIDE, Vector2(198,308), ankle, toe,[Vector2(183,288),Vector2(214,288),Vector2(242,307),Vector2(242,332),Vector2(182,332)],tint)
	else:
		var cell := BACK if row == 2 else Vector2.ZERO
		var p := Vector2(182 + side * 27, 248 if row == 0 else 253)
		var half := Vector2(26, 0)
		var end := Vector2(0, 78 if row == 0 else 91)
		_piece(cell, p, knee, angle, [p-half-Vector2(0,10),p+half-Vector2(0,10),p+half+end,p-half+end], tint, Vector2(1, (ankle-knee).length()/(57 if row == 0 else 69)))

func _arm(shoulder: Vector2, beat: float, near: bool) -> void:
	var tint := Color.WHITE if near else SHADE
	var swing := sin(beat * TAU + 1.05)
	var upper_angle := swing * (0.43 + 0.61 * sprint) * amount - reach * (0.72 if near else -0.15)
	var elbow := shoulder + Vector2(0, 52).rotated(upper_angle)
	var wrist := elbow + Vector2(0, 45).rotated(upper_angle - 0.15 - 1.50 * sprint - reach * 0.82)
	_limb(shoulder, elbow, 22, Color("#866c52") * tint)
	_limb(elbow, wrist, 19, Color("#4a332b") * tint)
	_piece(SIDE,Vector2(161,121),shoulder,upper_angle,[Vector2(145,119),Vector2(178,119),Vector2(175,161),Vector2(168,173),Vector2(150,173),Vector2(143,160)],tint)
	var forearm := (wrist-elbow).angle()-PI*0.5
	_piece(SIDE,Vector2(159,170),elbow,forearm,[Vector2(144,163),Vector2(173,163),Vector2(175,208),Vector2(168,217),Vector2(151,218),Vector2(143,199)],tint)

func _draw() -> void:
	var mirror := face if row == 1 else 1.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(mirror * unit, unit))
	var pulse := sin(clock * 3.4)
	var bounce := cos((cycle - 0.14) * TAU * 2) * amount
	var hip := Vector2(0, -153 + bounce * (3 + sprint * 7) + settle * 13 + reach * 48 + amount * 10)
	var left := _foot(cycle, 1, true)
	var right := _foot(fposmod(cycle + 0.5, 1), -1, true)
	for foot in [left, right]:
		var opacity := 0.65 * (1.0 - smoothstep(5, 58, -foot.y))
		draw_texture_rect(Art.shadow_texture(), Rect2(Vector2(foot.x-29, -7), Vector2(61, 16)), false, Color(0.06, 0.04, 0.05, opacity))
	var sway := sin(cycle * TAU) * amount
	var body := hip + Vector2(0, pulse * 2.7)
	if row == 1:
		var run := sprint > 0.54
		var pitch := tilt + reach * 0.43 + bounce * 0.022 + (0.12 * sprint if not run else -0.10 * (1 - sprint))
		var joint := Vector2(173, 175) if run else Vector2(181, 183)
		var shoulder := body + (Vector2(17,-76) if run else Vector2(-14,-78)).rotated(pitch)
		_leg(hip, right, -1, fposmod(cycle+0.5,1.0))
		_arm(shoulder+Vector2(29,0), cycle+0.5, false)
		_leg(hip, left, 1, cycle)
		if run:
			_piece(RUN, joint, body, pitch, [Vector2(167,0),Vector2(324,0),Vector2(268,105),Vector2(241,114),Vector2(227,131),Vector2(206,136),Vector2(190,182),Vector2(169,207),Vector2(100,201),Vector2(60,192),Vector2(54,95),Vector2(168,73)])
			var knot := body + (Vector2(177,70) - joint).rotated(pitch)
			_piece(RUN,Vector2(177,70),knot,pitch+sin(clock*11.2)*0.096+0.05*sway,[Vector2(52,34),Vector2(180,38),Vector2(179,79),Vector2(112,76),Vector2(56,111)])
		else:
			_piece(SIDE, joint, body, pitch, [Vector2(141,4),Vector2(265,4),Vector2(267,163),Vector2(220,144),Vector2(210,186),Vector2(177,192),Vector2(181,122),Vector2(144,147),Vector2(139,220),Vector2(129,249),Vector2(67,242),Vector2(82,143),Vector2(143,103)])
			var knot := body + (Vector2(150,74) - joint).rotated(pitch)
			_piece(SIDE,Vector2(150,74),knot,pitch+0.08*sin(clock*3.2)+0.09*sway,[Vector2(78,59),Vector2(154,61),Vector2(152,86),Vector2(97,132),Vector2(74,117)])
			_piece(RUN, Vector2(147,153), body + Vector2(-25,-10), pitch - 0.12,[Vector2(121,129),Vector2(156,111),Vector2(183,144),Vector2(156,183),Vector2(128,181),Vector2(119,165)])
		_arm(shoulder + Vector2(0,16), cycle, true)
		var pad := Vector2(167,100)
		_piece(SIDE,pad,shoulder,pitch+0.12*sway,[Vector2(144,105),Vector2(148,85),Vector2(165,78),Vector2(187,92),Vector2(182,113),Vector2(143,121)])
	else:
		hip.x += sway * 6
		_leg(hip - Vector2(20,0), right, -1, fposmod(cycle+0.5,1.0))
		_leg(hip + Vector2(20,0), left, 1, cycle)
		var cell := BACK if row == 2 else Vector2.ZERO
		var pivot := Vector2(182, 190 if row == 2 else 177)
		var angle := tilt + sway * 0.055 + 0.009 * pulse
		_piece(cell,pivot,body,angle,[Vector2(60,4),Vector2(305,4),Vector2(304,236),Vector2(217,222),Vector2(200,206),Vector2(153,206),Vector2(139,224),Vector2(62,224)])
	draw_set_transform(Vector2.ZERO)
