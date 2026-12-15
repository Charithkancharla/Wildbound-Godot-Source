extends Node2D
## Environment animation in map coordinates. The same gust bends plants,
## pushes fallen leaves, and passes across the river.
const Art = preload("res://scripts/visual_art.gd")
var terrain
var clock := 0.0
var marks: Array[Dictionary] = []
var canopy := false
var gust := 0.0

func _process(dt: float) -> void:
	clock += dt
	gust = 0.6 + 0.4 * sin(clock * 1.14)
	for i in range(marks.size()-1, -1, -1):
		marks[i].life -= dt
		if marks[i].life < 0: marks.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if terrain == null or terrain.palette.is_empty(): return
	if canopy:
		_drift()
		return
	if terrain.field_mode:
		_current()
	elif terrain.haven:
		_fountain()
	elif terrain.biome == 3:
		_falls(Vector2(74,83), Vector2(108,204), 35.0)
		_falls(Vector2(159,127), Vector2(186,218), 18.0)
	for m in marks:
		var t: float = 1.0 - m.life
		var color := Color("#dfb877") if m.wood else Color("#b1cee3") if m.rock else Color("#f6d790")
		draw_set_transform(m.at, m.heading.angle(), Vector2(1, 0.53))
		draw_texture_rect(Art.shadow_texture(), Rect2(-8,-5,16,10),false,Color(0.08,0.05,0.04,0.62*m.life))
		draw_set_transform(Vector2.ZERO)
		if t > 0.52: continue
		var opacity := (1.0 - t/0.52)
		for j in range(5):
			var p: Vector2 = m.at - m.heading * (4 + t * 20)
			p += Vector2.from_angle(j * 2.4) * (1 + t * 33)
			p.y -= sin(PI*t/0.52) * (4+j*2)
			if j < 2:
				var span := Vector2(11,6) * (1+t*2)
				draw_texture_rect(Art.shadow_texture(),Rect2(p-span,span*2),false,Color(color,0.26*opacity))
			else:
				draw_line(p,p+Vector2(2,-2),Color(color,opacity*0.9),1.65,true)

func _drift() -> void:
	var size: Vector2 = terrain.SIZE if terrain.field_mode else terrain.ROOM
	var hue := Color(["#f5d369","#a4d586","#ff964a","#74eed5","#f6fdff","#d2a1ff"][terrain.biome])
	if terrain.haven: hue = Color("#ffa850")
	for i in range(68 if terrain.field_mode else 25):
		var t := clock * (0.62 + 0.18 * (i % 5))
		var a := i * 12.34
		var p := Vector2(fposmod(i * 187.23 + 53*t + 19*sin(t*1.4+a),size.x), fposmod(63.93*i + 28*t + 32*sin(t*1.9+a),size.y))
		var width := 0.42 + 0.19 * (i%5)
		if not terrain.field_mode and p.y > 375 and not terrain.haven: continue
		draw_set_transform(p, sin(a+t*2.6) * 1.9, Vector2(width, width*(0.2+absf(cos(t*4.1+a)))))
		draw_colored_polygon([Vector2(-6,0),Vector2(0,-2.8), Vector2(6,1),Vector2(0,2.3)],Color(hue,0.84))
		draw_line(Vector2(-4,0),Vector2(4,0),Color(hue.lightened(0.43),0.73),0.9,true)
	draw_set_transform(Vector2.ZERO)

func _current() -> void:
	var tint: Color = terrain.palette[4].lightened(0.44)
	for i in range(132):
		var t := clock * (0.54 if terrain.biome == 2 else 1.0)
		var y := fposmod(137.68*i + t*(62+i%7*11),1460)
		if absf(y - 824) < 63: continue
		var x: float = terrain.river_center(y) + sin(i*31.45)*71 + sin(y*0.072+i)*3
		var alpha := 0.22+0.22*sin(t*3+i)
		var p := Vector2(x,y)
		draw_line(p, p + Vector2(4+i%11, 1+sin(y*0.07)*2),Color(tint,alpha),1.4,true)
		draw_circle(p+Vector2(-3,-5),1.25,Color(tint,alpha*1.4),true,-1,true)
	for i in range(16):
		var t := fposmod(clock*0.67+i*0.327,1)
		var y := 170.0 + i*78
		if absf(y-824)<83: continue
		draw_set_transform(Vector2(terrain.river_center(y)+sin(i*2.6)*61, y+t*42),0,Vector2(1,0.43))
		draw_arc(Vector2.ZERO, 3+t*19,0.3,5.1,20,Color(tint,0.45*(1-t)),1.2,true)
	draw_set_transform(Vector2.ZERO)

func _falls(top: Vector2, bottom: Vector2, width: float) -> void:
	for i in range(43):
		var f := fposmod(clock*(1.34+0.08*(i%6))+i*0.39,1)
		var p := top.lerp(bottom,f*f)
		p.x += sin(i*41.21)*width*0.49 + f*2.5*sin(clock*4+i)
		draw_line(p,p+Vector2(1,2+f*6),Color(0.82,1.0,1.0,sin(f*PI)*0.63),1.5,true)
		var spray := bottom+Vector2(sin(i*43.8)*width*0.68,-sin(f*PI)*8)
		draw_circle(spray,1.5, Color(0.86,1.0,0.98,0.66*(1-f)),true,-1,true)

func _fountain() -> void:
	_falls(Vector2(445,141),Vector2(455,180),28)
	_falls(Vector2(462,180),Vector2(477,216),41)
	for i in range(16):
		var t := fposmod(clock*0.69+float(i)*0.31,1)
		var at := Vector2(483+sin(i*5.7)*86,225+cos(i*3.83)*14)
		draw_set_transform(at,0,Vector2(1,0.27))
		draw_arc(Vector2.ZERO,5+31*t,-1.8,2.6,26,Color(0.67,1,0.93,0.8*(1-t)),1.6,true)
	draw_set_transform(Vector2.ZERO)
