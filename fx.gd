class_name Fx extends Node2D
# Blood, sparks, claw arcs and torn-off pieces.
var game
var drops: Array = []   # [pos, vel, size, colour, life, sticks]
var arcs: Array = []    # [pos, angle, reach, life]
var gibs: Array = []    # {n, pos, vel, spin, rest, bleed}
var stains: Stains
var bits: Node2D          # pieces lie behind the living

class Stains extends Node2D:
	var a: Array = []
	func add(p: Vector2, r: float, wall: bool, tint: Color) -> void:
		a.append([p, r, wall, tint.darkened(randf_range(0.3, 0.6))])
		if a.size() > 420: a = a.slice(80)
		queue_redraw()
	func _draw() -> void:
		for s in a:
			var c: Color = s[3]
			if s[2]:
				draw_line(s[0], s[0] + Vector2(0, s[1] * 4.0), c, s[1], true)
				draw_circle(s[0], s[1], c)
			else:
				draw_set_transform(s[0], 0, Vector2(1.9, 0.45))
				draw_circle(Vector2.ZERO, s[1], c)
				draw_set_transform(Vector2.ZERO)
				if s[1] > 5: draw_line(s[0], s[0] + Vector2(0, s[1] * 2.2), c, 3.0, true)

func spray(p: Vector2, dir: Vector2, n: int, speed := 420.0, spread := 0.7, kind := "") -> void:
	var c: Color = {"bug": Swamp.ICHOR, "star": Color("8a3a1a")}.get(Beast.SPEC[kind].head if kind != "" else "", Color("c4101c"))
	for i in n:
		var v := dir.rotated(randf_range(-spread, spread)) * speed * randf_range(0.25, 1.15)
		drops.append([p + Vector2(randf_range(-5, 5), randf_range(-5, 5)), v, randf_range(1.8, 6.0), c.darkened(randf() * 0.45), randf_range(0.9, 2.2), true])
	if drops.size() > 520: drops = drops.slice(drops.size() - 520)

func dust(p: Vector2, n: int, c := Color("7d98a0"), speed := 130.0) -> void:
	for i in n:
		drops.append([p, Vector2.from_angle(-randf() * PI) * speed * randf_range(0.3, 1), randf_range(2, 5), Color(c, 0.55), randf_range(0.25, 0.6), false])

func arc(p: Vector2, ang: float, reach: float) -> void:
	arcs.append([p, ang, reach, 1.0])

func gib(kind: String, part: String, p: Vector2, face: float, vel: Vector2, headless := false, size := 1.0) -> void:
	var b := Beast.new().setup(kind)
	b.only = part
	b.headless = headless
	b.gore = 1.0
	b.jaw = 0.8 if part == "head" else 0.0
	b.scale = Vector2(face, 1) * size
	b.position = p
	bits.add_child(b)
	gibs.append({n = b, vel = vel, spin = randf_range(-9, 9), rest = false, bleed = 3.0, r = {"head": Beast.SPEC[kind].hs * 0.8, "leg": 6.0, "tail": 5.0, "wing": 6.0}.get(part, Beast.SPEC[kind].wa * 0.8)})
	if gibs.size() > 46:
		gibs[0].n.queue_free()
		gibs.pop_front()

func wipe() -> void:
	for g in gibs: g.n.queue_free()
	gibs.clear(); drops.clear(); stains.a.clear(); stains.queue_redraw()

func step(dt: float) -> void:
	var lv: Level = game.level
	var keep: Array = []
	for d in drops:
		d[4] -= dt
		if d[4] <= 0: continue
		d[1].y += (1300.0 if d[5] else -60.0) * dt
		var q: Vector2 = d[0] + d[1] * dt
		if d[5] and lv.wet(q):
			continue
		if d[5] and lv.solid(q):
			if randf() < 0.55:
				var from_top: bool = not lv.solid(Vector2(q.x, d[0].y - 6)) and d[1].y > 0
				stains.add(Vector2(q.x, floorf(q.y / 48) * 48 + 2) if from_top and lv.solid(Vector2(d[0].x, q.y)) else q, d[2] * randf_range(0.8, 1.7), not from_top, d[3])
			continue
		d[0] = q
		keep.append(d)
	drops = keep
	for a in arcs: a[3] -= dt * 6.5
	arcs = arcs.filter(func(a): return a[3] > 0)
	for g in gibs:
		if g.bleed > 0 and absf(g.n.position.x - game.player.position.x) < 1100:
			g.bleed -= dt
			if randf() < 0.5: spray(g.n.position, Vector2.UP, 1, 150, 1.5, g.n.kind)
		if g.rest: continue
		g.vel.y += 1500 * dt
		var p: Vector2 = g.n.position
		var q: Vector2 = p + g.vel * dt
		if lv.solid(Vector2(q.x, p.y)): g.vel.x *= -0.4; q.x = p.x; spray(p, Vector2.UP, 3, 160, 1.5, g.n.kind)
		if lv.solid(q + Vector2(0, g.r)):
			if g.vel.y > 160:
				spray(q, Vector2.UP, 5, 200, 1.2, g.n.kind)
				g.vel.y *= -0.32; g.vel.x *= 0.6; g.spin *= 0.5
			else:
				g.rest = true
				g.n.set_process(false); g.n.queue_redraw()   # lies still from now on, so one last drawing will do
			q.y = floorf((q.y + g.r) / 48) * 48 - g.r if g.vel.y >= 0 or g.rest else p.y
		g.n.position = q
		g.n.rotation += g.spin * dt
	queue_redraw()

func _draw() -> void:
	for d in drops:
		if d[5]: draw_line(d[0], d[0] - d[1] * 0.022, d[3], d[2], true)
		draw_circle(d[0], d[2] * 0.5, d[3])
	for a in arcs:
		for k in 3:  # three parallel claw marks
			var pts := PackedVector2Array()
			var back := PackedVector2Array()
			for i in 11:
				var u := i / 10.0
				var an: float = a[1] + lerpf(-0.95, 0.95, u)
				var r: float = a[2] * (0.62 + k * 0.19)
				pts.append(a[0] + Vector2.from_angle(an) * r)
				back.append(a[0] + Vector2.from_angle(an) * (r - sin(u * PI) * 10.0 * a[3] - 0.6))
			back.reverse()
			pts.append_array(back)
			if not Geometry2D.triangulate_polygon(pts).is_empty(): draw_colored_polygon(pts, Color(0.95, 0.99, 1.0, a[3]))
