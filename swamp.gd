class_name Swamp
# How the animals of the Coal Swamp are drawn, and how their parts look on another body.
# Everything here draws on the Beast it is given, which must be in its _draw.
const INK := Beast.INK
const BONE := Beast.BONE
const KINDS := ["fly", "scorp", "queen", "pede", "gulper"]
const ICHOR := Color("a9c22f")   # insects do not bleed red

static func draw(b: Beast) -> void:
	match b.kind:
		"fly": _fly(b)
		"scorp", "queen": _scorp(b)
		"pede": _pede(b)
		"gulper": _gulper(b)

# A torn end: cracked shell round wet meat.
static func stump(b: Beast, p: Vector2, r: float) -> void:
	var rim := PackedVector2Array()
	for i in 12: rim.append(p + Vector2.from_angle(i * TAU / 12) * r * (1.25 if i % 2 else 0.95))
	b.shape(rim, Color("4a5a14"), false)
	b.draw_circle(p, r * 0.75, ICHOR)
	b.draw_circle(p + Vector2(r * 0.2, -r * 0.1), r * 0.4, Color("e3ec8a"))
	var down := Vector2.DOWN.rotated(-b.global_rotation * signf(b.global_scale.y))
	for i in 3: b.draw_line(p + Vector2((i - 1) * r * 0.5, 0), p + Vector2((i - 1) * r * 0.5, 0) + down * r * (1.3 + 0.4 * sin(b.t * 3 + i)), Color("7d9320"), 2.5, true)

static func pincer(b: Beast, p: Vector2, r: float, open: float, ang: float, c: Color) -> void:
	var u := Vector2.from_angle(ang)
	var n := u.orthogonal()
	b.draw_circle(p, r + 2, INK); b.draw_circle(p, r, c)
	for s in [-1.0, 1.0]:
		var tip: Vector2 = p + u * r * 2.7 + n * s * r * (0.15 + open)
		b.shape(PackedVector2Array([p + n * s * r * 0.95, p + u * r * 1.5 + n * s * r * (1.1 + open * 0.8), tip, p + u * r * 1.2 + n * s * r * (0.25 + open * 0.5), p + u * r * 0.4]), c, false)

# A scorpion's tail from its root. st: 0 curled over the back, 1 stabbing forward.
static func stinger(b: Beast, p: Vector2, len: float, w: float, st: float, c: Color, limp := false) -> void:
	var tip := p + Vector2(len * 0.45, -len * 1.05).lerp(Vector2(len * 2.1, -len * 0.05), st) + Vector2(sin(b.t * 2.2), cos(b.t * 1.7)) * 2.5
	var mid := p + Vector2(-len * 0.75, -len * 1.25).lerp(Vector2(len * 0.6, -len * 1.9), st)
	if limp: tip = p + Vector2(-len * 1.5, -len * 0.1); mid = p + Vector2(-len * 0.7, -len * 0.45)
	var last := p
	for i in 7:
		var k := i / 6.0
		var q := p.lerp(mid, k).lerp(mid.lerp(tip, k), k)
		b.limb(last, q, w * (1 - k * 0.35), w * (0.9 - k * 0.35), c.darkened(0.18 if i % 2 else 0.0))
		last = q
	var u := (tip - mid).normalized()
	b.draw_circle(tip, w * 0.55 + 2, INK); b.draw_circle(tip, w * 0.55, c.lightened(0.1))
	b.shape(PackedVector2Array([tip + u.orthogonal() * w * 0.35, tip + u * w * 1.5 + Vector2(0, w * 0.3), tip - u.orthogonal() * w * 0.35]), Color("2a130a"), false)

# Four glassy wings, beating too fast to see clearly.
static func wings(b: Beast, p: Vector2, len: float, beat: float) -> void:
	for i in 4:
		var a := -PI / 2 + (-0.62 if i % 2 else 0.12) + sin(beat + (PI if i % 2 else 0.0) + i) * 0.42 - (0.25 if i > 1 else 0.0)
		var u := Vector2.from_angle(a)
		var n := u.orthogonal() * len * 0.11
		var l := PackedVector2Array([p, p + u * len * 0.4 + n, p + u * len * 0.92 + n * 0.8, p + u * len, p + u * len * 0.85 - n * 0.7, p + u * len * 0.3 - n * 0.6])
		b.draw_colored_polygon(l, Color(0.75, 0.95, 0.95, 0.42).lerp(Color.WHITE, b.flash * 0.6))
		l.append(l[0]); b.draw_polyline(l, Color(0.05, 0.12, 0.14, 0.85), 1.8, true)
		b.draw_line(p, p + u * len * 0.95, Color(0.05, 0.12, 0.14, 0.7), 2.0, true)
		for j in 3: b.draw_line(p + u * len * (0.3 + j * 0.2), p + u * len * (0.42 + j * 0.2) + n * 0.8, Color(0.05, 0.12, 0.14, 0.45), 1.2, true)

static func bug_eye(b: Beast, p: Vector2, r: float, c: Color) -> void:
	b.draw_circle(p, r + 2, INK); b.draw_circle(p, r, c.darkened(0.35))
	for i in 7: b.draw_circle(p + Vector2.from_angle(i * TAU / 6) * r * (0.55 if i < 6 else 0.0), r * 0.23, c)
	b.draw_circle(p + Vector2(-r * 0.3, -r * 0.4), r * 0.18, Color.WHITE)

static func many_legs(b: Beast, x0: float, x1: float, y: float, n: int, c: Color, w := 4.0) -> void:
	for i in n:
		var x := lerpf(x0, x1, float(i) / maxi(1, n - 1))
		var a := b.ph * 1.6 + i * 0.9
		var foot := Vector2(x + cos(a) * 6 * b.run, minf(0, -maxf(0, sin(a)) * 5 * b.run))
		if b.air: foot = Vector2(x - 4, y + 13)
		var knee := Vector2((x + foot.x) / 2 + 4, y + (foot.y - y) * 0.45)
		b.limb(Vector2(x, y), knee, w, w * 0.8, c); b.limb(knee, foot, w * 0.8, w * 0.4, c)

static func plates(b: Beast, x0: float, x1: float, y: float, h: float, c: Color) -> void:
	for i in 5:
		var x := lerpf(x0, x1, i / 4.0)
		var w := absf(x1 - x0) / 7.0
		b.shape(PackedVector2Array([Vector2(x - w, y + h * 0.7), Vector2(x - w * 0.9, y - h * 0.3), Vector2(x, y - h * 0.75), Vector2(x + w, y - h * 0.25), Vector2(x + w * 1.2, y + h * 0.7)]), c.darkened(0.15 if i % 2 else 0.0))

# --- the animals ----------------------------------------------------------

static func _fly(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	if b.only == "wing": wings(b, Vector2.ZERO, 46, 0.4); stump(b, Vector2.ZERO, 4); return
	if b.only == "head":
		_fly_head(b, Vector2.ZERO); stump(b, Vector2(-8, 1), 5); return
	var y := -24.0
	for i in 8:   # long banded tail
		var k := i / 7.0
		var q := Vector2(-10 - k * 56, y + sin(b.t * 5 - i * 0.5) * k * 5 + k * 3)
		b.draw_circle(q, 7.5 - k * 3.5 + 2, INK); b.draw_circle(q, 7.5 - k * 3.5, c if i % 2 else d)
	for i in 3: b.limb(Vector2(2 + i * 6, y + 7), Vector2(9 + i * 7, y + 19), 3, 2, d)
	b.shape(PackedVector2Array([Vector2(-16, y), Vector2(-4, y - 12), Vector2(14, y - 9), Vector2(17, y + 4), Vector2(0, y + 10)]), c)
	if b.only == "": wings(b, Vector2(0, y - 9), 68, b.t * 46)
	if b.headless or b.only != "": stump(b, Vector2(17, y - 2), 6)
	else: _fly_head(b, Vector2(22, y - 2))

static func _fly_head(b: Beast, p: Vector2) -> void:
	var o := b.jaw * 6
	for s in [-1.0, 1.0]: b.shape(PackedVector2Array([p + Vector2(4, 3 + s * 2), p + Vector2(16, 5 + s * (3 + o)), p + Vector2(8, 5 + s * 6)]), Color("2a130a"), false)
	b.draw_circle(p, 11, INK); b.draw_circle(p, 9, b.col("d"))
	bug_eye(b, p + Vector2(3, -4), 7.5, Color(b.s.eye))

static func _scorp(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	var L: float = b.s.L
	var H: float = b.s.H
	var r: float = b.s.ch
	match b.only:
		"leg":
			b.limb(Vector2(0, -H * 0.5), Vector2(r * 0.7, -H * 0.9), b.s.lw, b.s.lw * 0.8, c); pincer(b, Vector2(r * 1.2, -H * 0.6), r * 0.55, 0.4, 0.4, c); stump(b, Vector2(0, -H * 0.5), b.s.lw * 0.6); return
		"tail": stinger(b, Vector2(-L * 0.1, L * 0.25), L * 0.42, r * 0.75, 0, c); stump(b, Vector2(-L * 0.1, L * 0.25), r * 0.4); return
		"head": _scorp_face(b, Vector2.ZERO, c); stump(b, Vector2(-r * 0.7, 0), r * 0.6); return
	var y := -H - r * 0.3 + b.crouch * H * 0.35 + sin(b.t * 2.4) * 0.8
	var f := b.only == "front"
	var whole := b.only == ""
	if whole or f: _arm(b, Vector2(L * 0.42, y), r, c.darkened(0.3), 0.5)
	for side in 2:
		for i in 4:
			var x := lerpf(-L * 0.32, L * 0.3, i / 3.0)
			if not whole and (x > 0) != f: continue
			var a := b.ph * 1.4 + i * 1.7 + side * PI
			var foot := Vector2(x + (i - 1.5) * L * 0.17 + cos(a) * H * 0.4 * b.run, -maxf(0, sin(a)) * H * 0.35 * b.run)
			if b.air: foot.y = -H * 0.25
			var knee := Vector2(lerpf(x, foot.x, 0.65), y - H * 0.42)
			var k := c.darkened(0.32 if side == 0 else 0.1)
			b.limb(Vector2(x, y + 2), knee, b.s.lw, b.s.lw * 0.8, k); b.limb(knee, foot, b.s.lw * 0.8, b.s.lw * 0.35, k)
	if whole: stinger(b, Vector2(-L * 0.45, y - r * 0.2), L * 0.62, r * 0.85, b.sting, c, b.limp)
	for i in 7:   # overlapping back plates
		var x := lerpf(-L * 0.45, L * 0.38, i / 6.0)
		if not whole and (x > 0) != f: continue
		var h := r * (0.72 + 0.38 * sin((i + 1.0) / 8.0 * PI))
		b.shape(PackedVector2Array([Vector2(x - L * 0.1, y + h * 0.75), Vector2(x - L * 0.1, y - h * 0.6), Vector2(x, y - h), Vector2(x + L * 0.1, y - h * 0.55), Vector2(x + L * 0.11, y + h * 0.7)]), c if i % 2 else c.lerp(d, 0.45))
	if b.kind == "queen" and whole:   # her brood rides on her back
		for i in 5: b.draw_circle(Vector2(lerpf(-L * 0.3, L * 0.2, i / 4.0), y - r * (1.05 + 0.12 * sin(b.t * 6 + i * 2))), r * 0.2 + 2, INK); b.draw_circle(Vector2(lerpf(-L * 0.3, L * 0.2, i / 4.0), y - r * (1.05 + 0.12 * sin(b.t * 6 + i * 2))), r * 0.2, c.lightened(0.25))
	if not whole: stump(b, Vector2(0, y), r * 0.8)
	if whole or f:
		_scorp_face(b, Vector2(L * 0.45, y), c)
		_arm(b, Vector2(L * 0.42, y + r * 0.3), r, c, b.swipe)

static func _scorp_face(b: Beast, p: Vector2, c: Color) -> void:
	var r: float = b.s.ch
	b.shape(PackedVector2Array([p + Vector2(-r * 0.6, -r * 0.8), p + Vector2(r * 0.5, -r * 0.55), p + Vector2(r * 0.8, r * 0.1), p + Vector2(r * 0.4, r * 0.65), p + Vector2(-r * 0.6, r * 0.7)]), c)
	for s in [-1.0, 1.0]: b.shape(PackedVector2Array([p + Vector2(r * 0.5, r * 0.15), p + Vector2(r * 1.15, r * (0.3 + s * (0.12 + b.jaw * 0.25))), p + Vector2(r * 0.5, r * 0.5)]), Color("2a130a"), false)
	for i in 3: b.draw_circle(p + Vector2(r * (0.05 + i * 0.2), -r * (0.4 - i * 0.08)), r * 0.13, Color(b.s.eye))

static func _arm(b: Beast, p: Vector2, r: float, c: Color, reach: float) -> void:
	var elbow := p + Vector2(r * (0.9 + reach * 0.4), -r * (1.0 - reach * 0.6))
	var hand := p + Vector2(r * (1.9 + reach * 1.1), -r * 0.25 + sin(b.t * 2) * 1.5)
	b.limb(p, elbow, r * 0.5, r * 0.45, c); b.limb(elbow, hand, r * 0.45, r * 0.4, c)
	pincer(b, hand, r * 0.6, 0.12 + b.jaw * 0.55, 0.05, c)

static func _pede(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	var L: float = b.s.L
	if b.only == "leg": many_legs(b, -8, 8, -16, 3, d, 6); stump(b, Vector2(0, -16), 6); return
	if b.only in ["head", "front", "rear", "tail"]:   # a run of plates, or the face
		if b.only == "head": _pede_face(b, Vector2.ZERO); stump(b, Vector2(-9, 0), 9); return
		many_legs(b, -16, 16, -10, 4, d); plates(b, -20, 20, -14, 15, c)
		stump(b, Vector2(-26 if b.only == "front" else 27, -13), 10); return
	var pts: Array = []
	for i in 10:
		var k := i / 9.0
		pts.append(Vector2(lerpf(-L / 2, L / 2 - 8, k) - pow(k, 3) * b.crouch * 22, -15 + sin(b.ph * 1.5 - i * 0.8) * 2.5 * b.run - pow(k, 3) * b.crouch * 44))
	for i in 10:   # legs
		var a := b.ph * 1.6 + i * 0.9
		for s in 2:
			var foot: Vector2 = Vector2(pts[i].x + cos(a + s * PI) * 7 * b.run + s * 4, minf(pts[i].y + 15, 0))
			b.limb(pts[i], foot, 5, 2.5, d if s else d.darkened(0.3))
	for i in 10:   # armour, tail to head
		var p: Vector2 = pts[i]
		var h := 15.0 * (0.62 + 0.45 * sin((i + 1.5) / 11.5 * PI))
		b.shape(PackedVector2Array([p + Vector2(-9, h * 0.6), p + Vector2(-8, -h * 0.6), p + Vector2(0, -h), p + Vector2(9, -h * 0.55), p + Vector2(11, h * 0.6)]), c if i % 2 else c.lerp(d, 0.4))
		b.draw_line(p + Vector2(-5, -h * 0.55), p + Vector2(5, -h * 0.55), Color(1, 0.8, 0.5, 0.5), 2.0, true)
	_pede_face(b, pts[9] + Vector2(11, 2))

static func _pede_face(b: Beast, p: Vector2) -> void:
	for s in 2: b.draw_polyline(PackedVector2Array([p + Vector2(4, -6), p + Vector2(14, -18 + s * 5 + sin(b.t * 5 + s) * 2), p + Vector2(27, -17 + s * 8 + sin(b.t * 4 + s) * 4)]), INK, 3.0, true)
	b.draw_circle(p, 12, INK); b.draw_circle(p, 10, b.col("d").lightened(0.15))
	for s in [-1.0, 1.0]: b.shape(PackedVector2Array([p + Vector2(5, 3 + s * 2), p + Vector2(16, 5 + s * (5 + b.jaw * 7)), p + Vector2(21, 5 + s * (1 + b.jaw * 4)), p + Vector2(9, 5 + s * 7)]), Color("d8a531"), false)
	b.draw_circle(p + Vector2(4, -4), 3, Color(b.s.eye))

static func _gulper(b: Beast) -> void:   # all jaw, with an eel behind it
	var c := b.col("c")
	var d := b.col("d")
	if b.only == "head": maw(b, Vector2.ZERO, 1.0, c, d); b._stump(Vector2(-14, 0), 13); return
	var y := -19.0
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	var from := 0 if b.only != "tail" else 4
	var to := 9 if b.only != "torso" else 5
	var off := Vector2(32, 0) if b.only == "tail" else Vector2.ZERO
	for i in range(from, to):
		var k := i / 8.0
		var q := Vector2(20 - k * 92, y + sin(b.t * 7 - i * 0.75) * (2 + k * 9)) + off
		var w := lerpf(16, 4, k)
		up.append(q - Vector2(0, w + (7 if i > 3 and i < 8 else 0))); dn.append(q + Vector2(0, w + (4 if i > 4 and i < 8 else 0)))
	dn.reverse(); up.append_array(dn)
	b.shape(up, c)
	if b.only != "tail":
		for i in 5: b.draw_circle(Vector2(10 - i * 11, y - 6 + (i % 2) * 7), 3.4, d)
		b.limb(Vector2(4, y + 12), Vector2(-3, y + 22), 6, 4, d)   # laughably small arms
	if b.only == "tail": b._stump(Vector2(16, y), 8); return
	if b.headless or b.only != "": b._stump(Vector2(24, y), 13)
	else: maw(b, Vector2(26, y), 1.0, c, d)

static func maw(b: Beast, p: Vector2, k: float, c: Color, d: Color) -> void:
	var o := (0.12 + b.jaw * 0.75)
	var hinge := p + Vector2(-10, 4) * k
	var lo := Vector2.from_angle(o * 0.8)
	var ln := lo.orthogonal()
	b.shape(PackedVector2Array([hinge, hinge + lo * 44 * k, hinge + lo * 40 * k + ln * 9 * k, hinge + ln * 12 * k]), d, false)
	b.draw_colored_polygon(PackedVector2Array([hinge, p + Vector2(32, 2) * k, hinge + lo * 40 * k]), Color("6d1019"))
	b.shape(PackedVector2Array([p + Vector2(-16, -13) * k, p + Vector2(6, -17) * k, p + Vector2(35, -7) * k, p + Vector2(37, 1) * k, p + Vector2(-12, 7) * k]), c)
	for i in 6:
		var x := -2.0 + i * 6.5
		b.draw_colored_polygon(PackedVector2Array([p + Vector2(x - 2, 1) * k, p + Vector2(x + 2.5, 1) * k, p + Vector2(x, 9 if i % 2 else 13) * k]), BONE)
		var q := hinge + lo * (10 + i * 5.6) * k
		b.draw_colored_polygon(PackedVector2Array([q - lo * 2 * k, q + lo * 2 * k, q - ln * 7 * k]), BONE)
	b.draw_circle(p + Vector2(7, -11) * k, 5.5 * k, INK); b.draw_circle(p + Vector2(7, -11) * k, 4 * k, Color("d8ff5a")); b.draw_circle(p + Vector2(8.5, -11) * k, 1.6 * k, INK)
	if b.gore > 0.1: b.draw_circle(p + Vector2(28, 5) * k, 6 * b.gore * k, Beast.BLOOD)

# The player's own head in the Coal Swamp: a broad flat shovel of a skull, eyes on top, feathery gills behind.
static func shovel(b: Beast, r: float, c: Color, d: Color, at: Transform2D) -> void:
	for i in 3:   # gills
		var a := PI + 0.75 - i * 0.55 + sin(b.t * 2.2 + i) * 0.1
		var o := Vector2(-r * 0.55, -r * 0.25 + i * r * 0.22)
		var e := o + Vector2.from_angle(a) * r * 1.05
		b.draw_line(o, e, INK, 6.5, true)
		for j in 4:
			var q := o.lerp(e, 0.35 + j * 0.21)
			for s in [-1, 1]: b.draw_line(q, q + Vector2.from_angle(a + s * 0.8) * r * 0.36, Color("d8584a"), 2.4, true)
		b.draw_line(o, e, Color("a83a34"), 3.0, true)
	b.draw_set_transform_matrix(at * Transform2D(b.jaw * 0.7, Vector2(-r * 0.35, r * 0.22)))
	b.shape(PackedVector2Array([Vector2(-r * 0.3, -r * 0.1), Vector2(r * 1.95, -r * 0.02), Vector2(r * 1.8, r * 0.26), Vector2(r * 0.7, r * 0.5), Vector2(-r * 0.2, r * 0.42)]), Color("d6cf94").lerp(Color.WHITE, b.flash), false)
	if b.jaw > 0.1:
		b.draw_line(Vector2(0, 0), Vector2(r * 1.75, 0), Color("a3242c"), 4.0)
		for i in 6: b.draw_colored_polygon(PackedVector2Array([Vector2(r * (0.5 + i * 0.24) - 2, 0), Vector2(r * (0.5 + i * 0.24) + 2, 0), Vector2(r * (0.5 + i * 0.24), -r * 0.24)]), BONE)
	b.draw_set_transform_matrix(at)
	b.shape(PackedVector2Array([Vector2(-r * 0.95, -r * 0.05), Vector2(-r * 0.7, -r * 0.62), Vector2(r * 0.3, -r * 0.66), Vector2(r * 1.2, -r * 0.34), Vector2(r * 1.72, -r * 0.08), Vector2(r * 1.66, r * 0.16), Vector2(r * 0.6, r * 0.26), Vector2(-r * 0.6, r * 0.42)]), c)
	for i in 7: b.draw_colored_polygon(PackedVector2Array([Vector2(r * (0.35 + i * 0.2) - 1.8, r * 0.18), Vector2(r * (0.35 + i * 0.2) + 1.8, r * 0.18), Vector2(r * (0.35 + i * 0.2), r * 0.4)]), BONE)
	for i in 4: b.draw_circle(Vector2(r * (-0.45 + i * 0.4), -r * (0.18 + 0.12 * (i % 2))), r * 0.1, d)
	b.draw_circle(Vector2(r * 1.5, -r * 0.08), r * 0.08, INK)
	if b.graft.get("head") == "eyes": bug_eye(b, Vector2(r * 0.25, -r * 0.6), r * 0.62, Color("ff6a3c"))
	else:
		var e := Vector2(r * 0.25, -r * 0.7)
		b.draw_circle(e, r * 0.36 + 2, INK); b.draw_circle(e, r * 0.36, c)
		b.draw_circle(e + Vector2(r * 0.06, 0), r * 0.23, Color(b.s.eye)); b.draw_line(e + Vector2(-r * 0.12, 0), e + Vector2(r * 0.26, 0), INK, 2.5, true)
	if b.gore > 0.1:
		b.draw_circle(Vector2(r * 1.4, r * 0.16), r * 0.32 * minf(1, b.gore + 0.3), Beast.BLOOD)
		b.draw_line(Vector2(r * 1.3, r * 0.3), Vector2(r * 1.3, r * (0.5 + b.gore * 0.6)), Beast.BLOOD, 2.5, true)
