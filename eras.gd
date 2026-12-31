class_name Eras
# Drawing for the Dinosaurs, the Ice Age and the Martians: animals, machines, and how their parts look when worn.
# Everything draws on the Beast it is given, which must be in its _draw.
const INK := Beast.INK
const BONE := Beast.BONE
const BRASS := Color("c79a4a")
const GLASS := Color("8fe9e0")
const LIGHT := Color("fff2b8")
const KINDS := ["raptor", "rap", "carno", "rex", "ptero", "mosa", "seal", "flyer", "handler", "selenite", "tripod"]
# Colours of worn claws, legs and tails.
const TINT := {"sickle": "b0793e", "raplegs": "b0793e", "giantpaws": "8d8276", "snowlegs": "c3c9d2", "calipers": "aebcc2", "stilts": "6f7360", "mosatail": "35606e",
	"scorplegs": "a8642c", "bullegs": "9a4636", "sabrelegs": "9c7a5c", "machinelegs": "aebcc2", "wingclaws": "c08a5a", "condorclaws": "4a4b56", "moonhands": "6f7360"}

static func draw(b: Beast) -> void:
	match b.kind:
		"raptor", "rap", "carno", "rex": _biped(b)
		"ptero": _ptero(b)
		"mosa", "seal": _swimmer(b)
		_: _star(b)

# --- two-legged hunters ---------------------------------------------------

static func chest(b: Beast) -> Vector2:
	return Vector2(b.s.L * 0.36, -b.s.H - b.s.ch * 0.35 + b.crouch * b.s.H * 0.3 + sin(b.ph * 2) * 2 * b.run + sin(b.t * 2.4) * 0.7)

static func throat(b: Beast) -> Vector2:
	var up: float = b.s.up
	return chest(b) + Vector2(b.s.ch * (0.75 + (1 - up) * 0.55), -b.s.ch * (0.4 + up * 1.35))

static func _biped(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	var L: float = b.s.L
	var H: float = b.s.H
	var ch: float = b.s.ch
	var wa: float = b.s.wa
	var lw: float = b.s.lw
	match b.only:
		"face": dino_head(b, Transform2D.IDENTITY); return
		"head": dino_head(b, Transform2D.IDENTITY); b._stump(Vector2(-b.s.hs * 0.7, 2), b.s.hs * 0.6); return
		"leg":
			b.leg(Vector2(0, -H * 0.5), Vector2(4, H * 0.4), -0.8, c); _toe(b, Vector2(4, H * 0.4), lw); b._stump(Vector2(0, -H * 0.5), lw * 0.8); return
		"tail": _long_tail(b, Vector2.ZERO, c, d); b._stump(Vector2.ZERO, b.s.tw * 0.7); return
		"front", "rear":
			var f := b.only == "front"
			b.shape(PackedVector2Array([Vector2(-wa, -wa * 0.7), Vector2(0, -wa), Vector2(wa, -wa * 0.7), Vector2(wa * 1.1, wa * 0.3), Vector2(0, wa * 0.9), Vector2(-wa, wa * 0.6)]), c)
			for i in 3: b.draw_line(Vector2((i - 1) * wa * 0.5, -wa * 0.8), Vector2((i - 1) * wa * 0.5 - 3, wa * 0.1), d, lw * 0.35, true)
			if f: b.limb(Vector2(wa * 0.5, wa * 0.4), Vector2(wa * 1.2, wa * 1.1), lw * 0.6, lw * 0.4, c)
			else: b.leg(Vector2(0, wa * 0.3), Vector2(8, wa * 0.3 + H * 0.6), -0.8, c)
			b._stump(Vector2(-wa if f else wa, 0), wa * 0.6); return
	var g := b.graft
	var hip := Vector2(-L * 0.12, -H + b.crouch * H * 0.35 + sin(b.ph * 2) * 2 * b.run)
	var cs := chest(b)
	var nk := throat(b)
	var rc := worn_col(b.top("legs"), c)
	var fc := worn_col(b.top("claws"), c)
	var rc2 := worn_col(b.under("legs"), c)   # with two parts on a slot, the far limb wears the older one
	var fc2 := worn_col(b.under("claws"), c)
	back_under(b, Vector2(4, hip.y - wa * 0.6), c)
	b.leg(hip, b.foot_at(hip.x + 3, PI, false), -0.85, rc2.darkened(0.25)); _toe(b, b.foot_at(hip.x + 3, PI, false), lw)
	if g.has("tail"): b._tail(hip + Vector2(-wa * 0.9, -wa * 0.2), c)
	else: _long_tail(b, hip + Vector2(-wa * 0.5, -wa * 0.15), c, d)
	b.limb(cs + Vector2(ch * 0.3, ch * 0.2), cs + Vector2(ch * 0.9, ch * 1.1), lw * 0.6, lw * 0.45, fc2.darkened(0.25))
	if b.under("claws") != b.top("claws"): hand_over(b, cs + Vector2(ch * 0.9, ch * 1.1), 0.3, lw * 0.8, b.under("claws"))
	b.shape(PackedVector2Array([hip + Vector2(-wa * 1.1, 0), hip + Vector2(-wa * 0.3, -wa * 0.95), cs + Vector2(-ch * 0.5, -ch * 0.95), cs + Vector2(ch * 0.7, -ch * 0.75), cs + Vector2(ch * 0.8, ch * 0.35), cs + Vector2(0, ch * 0.95), hip + Vector2(wa * 0.6, wa * 0.8), hip + Vector2(-wa * 0.6, wa * 0.75)]), c)
	for i in 6:   # bars across the back
		var p := (hip + Vector2(-wa * 0.7, -wa * 0.7)).lerp(cs + Vector2(ch * 0.4, -ch * 0.75), i / 5.0)
		b.draw_line(p, p + Vector2(-wa * 0.15, wa * (0.75 + 0.2 * (i % 2))), d, lw * 0.36, true)
	if b.gore > 0.5: b.draw_circle(cs + Vector2(ch * 0.3, ch * 0.5), ch * 0.4 * b.gore, Beast.BLOOD)
	if b.wears("pedelegs"): Swamp.many_legs(b, -L * 0.4, L * 0.35, hip.y + wa * 0.3, 6, Color("6b321d"), 5)
	if b.wears("scorplegs"): Swamp.many_legs(b, -L * 0.45, L * 0.3, hip.y + wa * 0.2, 3, Color("a8642c"), 8)
	back_over(b, Vector2(0, hip.y - wa * 0.85), L, wa)
	b.leg(hip, b.foot_at(hip.x - 2, 0, false), -0.85, rc); _toe(b, b.foot_at(hip.x - 2, 0, false), lw)
	b.limb(cs + Vector2(ch * 0.2, 0), nk, ch * 1.15, b.s.hs * 1.05, c)
	var sh := cs + Vector2(ch * 0.25, ch * 0.35)
	var arm := 1.0 if b.s.has("quill") else 0.5   # the big ones have famously little arms
	var hand := sh + Vector2(ch * 0.8, ch * 0.75) * (0.6 + arm * 0.4)
	lw *= 0.4 + arm * 0.6
	if b.swipe > 0: hand = sh + Vector2.from_angle(b.aim.angle() + lerpf(1.0, -1.1, b.swipe)) * H * 1.05 * arm
	b.limb(sh, sh.lerp(hand, 0.5) + Vector2(-2, ch * 0.25), lw * 0.75, lw * 0.6, fc); b.limb(sh.lerp(hand, 0.5) + Vector2(-2, ch * 0.25), hand, lw * 0.6, lw * 0.45, fc)
	if b.s.has("quill"):
		for i in 5: b.draw_line(sh.lerp(hand, 0.25 + i * 0.16), sh.lerp(hand, 0.25 + i * 0.16) + Vector2(-9, 8 + i), Color(b.s.quill), 3.5, true)
	hand_over(b, hand, (hand - sh).angle(), lw)
	if not g.is_empty():
		if g.has("claws"): b._seam(sh, lw * 0.7, 0.2)
		if g.has("legs"): b._seam(hip, lw * 0.9, -0.2)
		if g.has("tail"): b._seam(hip + Vector2(-wa * 0.9, -wa * 0.2), 7, PI / 2)
		if g.has("back"): b._seam(Vector2(3, hip.y - wa * 0.8), 7, 0)
	if b.headless: b._stump(nk, b.s.hs * 0.7)
	else:
		if g.has("head"): b._seam(nk + Vector2(-b.s.hs * 0.3, 4), b.s.hs * 0.7, PI / 2)
		b._head(Transform2D(b.head_rot, nk))

static func _toe(b: Beast, p: Vector2, lw: float) -> void:   # the raised killing claw, raptors only
	if not b.s.has("quill"): return
	b.draw_line(p + Vector2(lw * 0.3, -lw * 0.5), p + Vector2(lw * 1.1, -lw * 1.05), INK, lw * 0.5, true)
	b.draw_line(p + Vector2(lw * 0.3, -lw * 0.5), p + Vector2(lw * 1.05, -lw), BONE, lw * 0.28, true)

static func _long_tail(b: Beast, p: Vector2, c: Color, d: Color) -> void:
	var up := PackedVector2Array(); var dn := PackedVector2Array()
	var q := p
	var a := PI + 0.12
	for i in 8:
		var k := i / 7.0
		var n: Vector2 = Vector2.from_angle(a).orthogonal() * b.s.tw * (1 - k * 0.85) * 0.75
		up.append(q + n); dn.append(q - n)
		a += sin(b.t * 2.6 + i * 0.7) * 0.05 - clampf(b.vy, -400, 400) * 0.0002
		q += Vector2.from_angle(a) * b.s.tail / 7.0
	dn.reverse(); up.append_array(dn)
	b.shape(up, c, false)
	for i in 3: b.draw_line(up[1 + i * 2], up[up.size() - 2 - i * 2], d, 3.5, true)
	if b.s.has("quill"):
		for i in 5: b.draw_line(q + Vector2(9, 0), q + Vector2(9, 0) + Vector2.from_angle(a + (i - 2) * 0.35) * 24, Color(b.s.quill) if i % 2 else d, 4.5, true)

static func dino_head(b: Beast, m: Transform2D, kind := "") -> void:
	if kind == "": kind = b.kind
	var sp: Dictionary = Beast.SPEC[kind]
	var r: float = b.s.hs if kind == b.kind else b.s.hs * 1.25
	var c := Color(sp.c).lerp(Color.WHITE, b.flash * 0.85)
	var d := Color(sp.d)
	var deep := 1.25 if kind in ["rex", "carno"] else 0.9
	var long := 1.95 if kind == "carno" else 2.35
	if sp.has("quill"):
		for i in 5: b.draw_line(m * Vector2(-r * 0.4, -r * 0.4), m * (Vector2(-r * 0.4, -r * 0.4) + Vector2.from_angle(PI + 0.25 + i * 0.27) * r * (1.35 - 0.1 * i)), Color(sp.quill) if i % 2 == 0 else d, r * 0.27, true)
	b.draw_set_transform_matrix(m * Transform2D(b.jaw * 0.7, Vector2(-r * 0.2, r * 0.3)))
	b.shape(PackedVector2Array([Vector2(-r * 0.3, 0), Vector2(r * (long - 0.2), r * 0.02), Vector2(r * (long - 0.25), r * 0.28), Vector2(r * 0.3, r * 0.5 * deep)]), d, false)
	if b.jaw > 0.1:
		b.draw_line(Vector2(0, 0), Vector2(r * (long - 0.35), 0), Color("a3242c"), r * 0.22)
		for i in 6: b.draw_colored_polygon(PackedVector2Array([Vector2(r * (0.45 + i * 0.26) - r * 0.1, 0), Vector2(r * (0.45 + i * 0.26) + r * 0.1, 0), Vector2(r * (0.45 + i * 0.26), -r * 0.3)]), BONE)
	b.draw_set_transform_matrix(m)
	b.shape(PackedVector2Array([Vector2(-r * 0.9, r * 0.1), Vector2(-r * 0.6, -r * 0.75 * deep), Vector2(r * 0.4, -r * 0.8 * deep), Vector2(r * long * 0.75, -r * 0.48 * deep), Vector2(r * long, -r * 0.08), Vector2(r * long * 0.95, r * 0.25), Vector2(r * 0.4, r * 0.3), Vector2(-r * 0.5, r * 0.6)]), c)
	for i in 7: b.draw_colored_polygon(PackedVector2Array([Vector2(r * (0.45 + i * 0.24) - r * 0.1, r * 0.2), Vector2(r * (0.45 + i * 0.24) + r * 0.1, r * 0.2), Vector2(r * (0.45 + i * 0.24), r * (0.52 + 0.1 * (i % 2)))]), BONE)
	b.draw_circle(Vector2(r * long * 0.9, -r * 0.1), r * 0.1, INK)
	if kind == "carno": horns(b, r)
	var e := Vector2(r * 0.25, -r * 0.35 * deep)
	if b.wears("eyes"): Swamp.bug_eye(b, e, r * 0.62, Color("ff6a3c"))
	else:
		b.draw_circle(e, r * 0.36, Color(Color(sp.eye), 0.3)); b.draw_circle(e, r * 0.21, Color(sp.eye)); b.draw_line(e - Vector2(0, r * 0.17), e + Vector2(0, r * 0.17), INK, r * 0.1)
		b.draw_line(e + Vector2(-r * 0.35, -r * 0.3), e + Vector2(r * 0.4, -r * 0.12), INK, r * 0.18, true)
	if b.gore > 0.1:
		b.draw_circle(Vector2(r * long * 0.85, r * 0.15), r * 0.32 * minf(1, b.gore + 0.3), Beast.BLOOD)
		b.draw_line(Vector2(r * long * 0.8, r * 0.3), Vector2(r * long * 0.8, r * (0.6 + b.gore * 0.6)), Beast.BLOOD, r * 0.18, true)

# --- wearing --------------------------------------------------------------

static func worn_col(id: String, c: Color) -> Color:
	return {"paws": Color("7d5638"), "talons": Color("d8a531"), "frost": Color("dfe6ea"), "pincers": Color("a8642c"), "queenclaw": Color("cdb48c"),
		"wolflegs": Color("6a7486"), "lionlegs": Color("b98a4c"), "dragonlegs": Color("9a8a62"), "pedelegs": Color("6b321d")}.get(id, Color(TINT[id]) if TINT.has(id) else c)

# Heads that take the place of your own. True if it drew one. The transform is already set to the head.
static func new_head(b: Beast, r: float, m: Transform2D) -> bool:
	if not b.wears("rexjaws"): return false
	dino_head(b, m, "rex")
	return true

# Things that sit on whatever head you have.
static func on_head(b: Beast, r: float) -> void:
	if b.wears("horns"): horns(b, r * 1.15)
	if b.wears("sabres"): sabres(b, r, 1.15)
	if b.wears("brain"):
		for i in 3: ribbon(b, Vector2(r * (0.1 + i * 0.3), r * 0.5), r * 1.3, PI / 2 + 0.3 - i * 0.25, SKIN.lightened(0.15), 3)
		for x in [0.05, 0.75]: b.draw_circle(Vector2(r * x, -r * 0.3), r * 0.42, INK); b.draw_circle(Vector2(r * x, -r * 0.3), r * 0.34, Color("241018")); b.draw_circle(Vector2(r * x + r * 0.09, -r * 0.38), r * 0.14, Color("d8f0b0"))
	if b.wears("lens"):
		for q in [[r * 0.72, BRASS], [r * 0.52, INK], [r * 0.44, GLASS], [r * 0.2, LIGHT]]: b.draw_circle(Vector2(r * 0.4, -r * 0.35), q[0], q[1])

static func horns(b: Beast, r: float) -> void:
	for s in 2: b.shape(PackedVector2Array([Vector2(-r * 0.1 + s * r * 0.35, -r * 0.7), Vector2(r * 0.05 + s * r * 0.35, -r * 1.55), Vector2(r * 0.3 + s * r * 0.35, -r * 0.75)]), Color("d9cba4"), false)

static func sabres(b: Beast, r: float, x: float) -> void:
	for s in 2: b.shape(PackedVector2Array([Vector2(r * (x - 0.42 + s * 0.3), r * 0.22), Vector2(r * (x - 0.16 + s * 0.3), r * 0.22), Vector2(r * (x - 0.42 + s * 0.3), r * 1.35)]), BONE, false)

static func back_under(b: Beast, at: Vector2, _c: Color) -> void:
	var flap := (sin(b.t * 14) * 0.8 + 0.1) if b.air and b.vy < 0 else 0.75 if b.air else -0.12
	var ids: Array = b.graft.get("back", [])
	for n in ids.size():
		var p := at + Vector2(-13, 2) * (ids.size() - 1 - n)   # heirlooms sit further back
		match ids[n]:
			"wings": b._wing(p + Vector2(3, 0), flap * 0.9 + 0.1, Color("46342a"))
			"terawings": b._wing(p + Vector2(3, 0), flap * 0.9 + 0.1, Color("1c1d24"))
			"pwings": membrane(b, p + Vector2(3, 0), flap * 0.9 + 0.1, 1.0, Color("6d3f2a"))
			"flywings": Swamp.wings(b, p, 58, b.t * (44 if b.air else 5))
			"vanes": vane(b, p + Vector2(5, -3), flap * 0.35, STEEL.darkened(0.35))

static func back_over(b: Beast, at: Vector2, L: float, wa: float, skip := []) -> void:
	var flap := (sin(b.t * 14) * 0.8 + 0.1) if b.air and b.vy < 0 else 0.75 if b.air else -0.12
	var ids: Array = b.graft.get("back", [])
	for n in ids.size():
		if ids[n] in skip: continue
		var p := at + Vector2(-13, 2) * (ids.size() - 1 - n)   # heirlooms sit further back
		match ids[n]:
			"wings": b._wing(p, flap, Color("6d5340"))
			"terawings": b._wing(p, flap, Color("2f3038"))
			"pwings": membrane(b, p, flap, 1.0, Color("c08a5a"))
			"plates": Swamp.plates(b, -L * 0.4, L * 0.35, p.y + 2, 15, Color("b5522a"))
			"fin": b.shape(PackedVector2Array([p + Vector2(-14, 2), p + Vector2(-20, -26), p + Vector2(12, 0)]), Color("6f8794"), false)
			"hide":
				for i in 7: b.draw_colored_polygon(PackedVector2Array([p + Vector2((i - 3) * 8 - 6, 1), p + Vector2((i - 3) * 8 + 6, 1), p + Vector2((i - 3) * 8 - 1, -12)]), Color("3d5239"))
			"blubber": b.shape(PackedVector2Array([p + Vector2(-L * 0.45, wa * 0.5), p + Vector2(-L * 0.3, -wa * 0.55), p + Vector2(L * 0.1, -wa * 0.75), p + Vector2(L * 0.38, -wa * 0.2), p + Vector2(L * 0.3, wa * 0.5)]), Color("8b99a5"))
			"shield": disc(b, p + Vector2(0, 4), 20)
			"vanes": vane(b, p, flap * 0.35, STEEL)
			"spines":
				for i in 7: b.shape(PackedVector2Array([p + Vector2((i - 3) * L * 0.12 - 5, 4), p + Vector2((i - 3) * L * 0.12 + 5, 4), p + Vector2((i - 3) * L * 0.12 - 7, -20 + absf(i - 3) * 3)]), Color("9a4636") if i % 2 else BONE, false)

static func hand_over(b: Beast, p: Vector2, ang: float, lw: float, id := "?") -> void:
	if id == "?": id = b.top("claws")
	var a := ang if b.swipe > 0 else 0.3
	match id:
		"pincers", "queenclaw": Swamp.pincer(b, p, lw * (0.8 if id == "pincers" else 1.1), 0.5 if b.swipe > 0 else 0.15, a, worn_col(id, BONE))
		"calipers": calipers(b, p, 26, 0.5 if b.swipe > 0 else 0.2, a)
		"sickle":
			for i in 3: b.draw_line(p, p + Vector2.from_angle(a + (i - 1) * 0.5) * lw * 2.4, INK, 6.0, true); b.draw_line(p, p + Vector2.from_angle(a + (i - 1) * 0.5) * lw * 2.3, BONE, 3.0, true)
		"paws", "giantpaws", "frost":
			b.draw_circle(p, lw * 1.1 + 2, INK); b.draw_circle(p, lw * 1.1, worn_col(id, BONE))
			for i in 4: b.draw_line(p + Vector2.from_angle(a + (i - 1.5) * 0.4) * lw, p + Vector2.from_angle(a + (i - 1.5) * 0.4) * lw * 1.8, BONE, 3.0, true)
		"wingclaws":   # three hooks and a rag of wing skin
			b.shape(PackedVector2Array([p + Vector2(-4, 0), p + Vector2.from_angle(a + 1.9) * lw * 3.2, p + Vector2.from_angle(a + 1.0) * lw * 1.5]), Color("6d3f2a"), false)
			for i in 3: b.draw_line(p, p + Vector2.from_angle(a + (i - 1) * 0.55) * lw * 2.1, INK, 5.5, true); b.draw_line(p, p + Vector2.from_angle(a + (i - 1) * 0.55) * lw * 2.0, Color("ffe04c"), 2.8, true)
		"condorclaws":
			for i in 4: b.draw_line(p, p + Vector2.from_angle(a + (i - 1.5) * 0.45) * lw * 2.2, INK, 6.5, true); b.draw_line(p, p + Vector2.from_angle(a + (i - 1.5) * 0.45) * lw * 2.1, Color("d8584a"), 3.2, true)
		"moonhands": goad(b, p, a)
		"talons", "":
			for i in 3: b.draw_line(p, p + Vector2.from_angle(a + (i - 1) * 0.5) * lw * 1.2, BONE, 2.5, true)

static func goad(b: Beast, p: Vector2, a: float) -> void:   # the Selenites' spiked prod
	var u := Vector2.from_angle(a); var n := u.orthogonal()
	b.draw_line(p - u * 14, p + u * 34, INK, 8, true); b.draw_line(p - u * 13, p + u * 32, BRASS, 4.5, true)
	b.draw_line(p + u * 24 - n * 8, p + u * 24 + n * 8, BRASS, 4.5, true)
	b.draw_colored_polygon(PackedVector2Array([p + u * 30 - n * 6, p + u * 52, p + u * 30 + n * 6]), BONE)

static func vane(b: Beast, p: Vector2, f: float, c: Color) -> void:   # half a flying-machine: "something flat and broad"
	b.shape(PackedVector2Array([p + Vector2(10, 0), p + Vector2(-8, -8 - 14 * f), p + Vector2(-54, -20 - 40 * f), p + Vector2(-62, -12 - 40 * f), p + Vector2(-20, 6)]), c, false)
	b.draw_line(p + Vector2(4, 0), p + Vector2(-52, -15 - 38 * f), c.darkened(0.4), 2.5, true)

static func feathers(b: Beast, p: Vector2, len: float, a: float, c1: Color, c2: Color) -> void:   # a fan of tail feathers
	for i in 5:
		var e := p + Vector2.from_angle(a + (i - 2) * 0.2) * (len - absf(i - 2) * 5)
		b.limb(p, e, 5, 11, c1 if i % 2 else c2)

static func pipe(b: Beast, p: Vector2, a: float) -> void:   # a short funnel that breathes black smoke
	var u := Vector2.from_angle(a)
	b.limb(p, p + u * 26, 9, 14, STEEL.darkened(0.25)); b.draw_circle(p + u * 28, 6, INK)
	for i in 4:
		var k := fposmod(b.t * 0.8 + i * 0.25, 1.0)
		b.draw_circle(p + u * (30 + k * 34) + Vector2(0, -k * 16), 5 + k * 9, Color(0.03, 0.03, 0.05, 0.85 * (1 - k)))

static func ribbon(b: Beast, p: Vector2, len: float, a: float, c: Color, w := 5.0) -> void:
	var l := PackedVector2Array()
	for i in 9: l.append(p + Vector2.from_angle(a) * len * i / 8.0 + Vector2.from_angle(a).orthogonal() * sin(b.t * 4 - i * 0.8 + a * 3) * i * 1.1)
	b.draw_polyline(l, INK, w + 3, true); b.draw_polyline(l, c, w, true); b.draw_polyline(l, Color(1, 1, 1, 0.5), w * 0.3, true)

static func membrane(b: Beast, p: Vector2, f: float, k: float, c: Color) -> void:
	var wrist := p + Vector2(8, -34 * f - 4) * k
	var tip := p + Vector2(-46 + 14 * absf(f), -62 * f - 2) * k
	b.shape(PackedVector2Array([p + Vector2(8, 0) * k, wrist, tip, p + Vector2(-30, -14 * f + 8) * k, p + Vector2(-14, 6) * k]), c.darkened(0.2), false)
	b.draw_line(p + Vector2(4, 0) * k, wrist, INK, 8 * k, true); b.draw_line(p + Vector2(4, 0) * k, wrist, c, 5 * k, true)
	b.draw_line(wrist, tip, INK, 6 * k, true); b.draw_line(wrist, tip, c, 3 * k, true)

# --- in the air and the water ---------------------------------------------

static func _ptero(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	if b.only == "wing": membrane(b, Vector2.ZERO, 0.6, 1.0, c); b._stump(Vector2(4, 0), 5); return
	if b.only == "head": _beak(b, Vector2.ZERO, c); b._stump(Vector2(-8, 2), 6); return
	if b.only == "leg": b.limb(Vector2(0, -12), Vector2(4, 4), 7, 5, c); hand_over(b, Vector2(4, 4), 0, 7, "wingclaws"); b._stump(Vector2(0, -12), 5); return
	var y := -26.0
	var f := sin(b.t * (8.0 if not b.air else 2.0)) * (1.0 if not b.air else 0.2)
	if b.only == "": membrane(b, Vector2(4, y - 3), f * 0.9 + 0.25, 1.25, d)
	b.shape(PackedVector2Array([Vector2(-22, y + 2), Vector2(-6, y - 8), Vector2(14, y - 7), Vector2(18, y + 3), Vector2(0, y + 9)]), c)
	for i in 2: b.limb(Vector2(-12 + i * 5, y + 5), Vector2(-22 + i * 5, y + 15), 4, 2.5, d)
	if b.headless or b.only != "": b._stump(Vector2(17, y - 3), 7)
	else:
		b.limb(Vector2(14, y - 3), Vector2(24, y - 11), 8, 6, c); _beak(b, Vector2(27, y - 13), c)
	if b.only == "": membrane(b, Vector2(0, y - 3), f, 1.25, c)

static func _beak(b: Beast, p: Vector2, c: Color) -> void:
	var o := b.jaw * 9
	b.shape(PackedVector2Array([p + Vector2(-4, 4), p + Vector2(34, 5 + o), p + Vector2(-2, 9)]), Color("d9a24a").darkened(0.2), false)
	b.shape(PackedVector2Array([p + Vector2(-7, 2), p + Vector2(-34, -17), p + Vector2(4, -8), p + Vector2(37, 2), p + Vector2(4, 5)]), Color("d9a24a"), false)
	b.draw_line(p + Vector2(-6, -2), p + Vector2(-27, -13), Color("c23a2a"), 4, true)
	b.draw_circle(p, 6, c); b.draw_circle(p + Vector2(2, -2), 2.8, Color("ffe04c")); b.draw_circle(p + Vector2(2.6, -2), 1.3, INK)

static func _swimmer(b: Beast) -> void:
	var c := b.col("c")
	var d := b.col("d")
	var fur: bool = b.kind == "seal"
	if b.only == "head": _snout(b, Vector2.ZERO, c, d, fur); b._stump(Vector2(-10, 0), 13); return
	if b.only == "tail": _fluke(b, Vector2.ZERO, c); b._stump(Vector2.ZERO, 7); return
	var y := -20.0
	var w := sin(b.t * 6) * 5
	if b.only == "": _fluke(b, Vector2(-50, y + w), c)
	b.shape(PackedVector2Array([Vector2(-54, y + w), Vector2(-20, y - 12), Vector2(14, y - 17), Vector2(34, y - 10), Vector2(34, y + 11), Vector2(8, y + 17), Vector2(-24, y + 10)]), c)
	b.shape(PackedVector2Array([Vector2(-20, y + 9), Vector2(8, y + 6), Vector2(33, y + 5), Vector2(32, y + 11), Vector2(8, y + 16)]), Color("d5dde0"), false)
	for i in 7:
		if fur: b.draw_circle(Vector2(-34 + i * 10, y - 4 + (i * 7 % 9)), 2.6, d)
		else: b.draw_line(Vector2(-32 + i * 9, y - 12), Vector2(-35 + i * 9, y + 1), d, 4.0, true)
	for k in [[14, 1.0], [-22, 0.65]]: b.shape(PackedVector2Array([Vector2(k[0], y + 9), Vector2(k[0] - 20 * k[1], y + 30 * k[1] + sin(b.t * 5) * 3), Vector2(k[0] + 12, y + 11)]), d, false)
	if b.only != "": b._stump(Vector2(-50, y), 8)
	if b.headless or b.only != "": b._stump(Vector2(34, y), 13)
	else: _snout(b, Vector2(36, y), c, d, fur)

static func _snout(b: Beast, p: Vector2, c: Color, d: Color, fur: bool) -> void:
	var o := 0.15 + b.jaw * 0.6
	var l := 32.0 if fur else 50.0
	b.shape(PackedVector2Array([p + Vector2(-8, 4), p + Vector2(l * 0.92, 6 + o * 22), p + Vector2(l * 0.7, 11 + o * 20), p + Vector2(-8, 13)]), d, false)
	b.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 3), p + Vector2(l * 0.9, 2), p + Vector2(l * 0.85, 5 + o * 20)]), Color("6d1019"))
	b.shape(PackedVector2Array([p + Vector2(-9, -11), p + Vector2(8, -13), p + Vector2(l * 0.7, -5), p + Vector2(l, 0), p + Vector2(l * 0.9, 4), p + Vector2(-9, 6)]), c)
	for i in 5 if fur else 7:
		var x := l * (0.25 + i * (0.15 if fur else 0.11))
		b.draw_colored_polygon(PackedVector2Array([p + Vector2(x - 2, 3), p + Vector2(x + 2, 3), p + Vector2(x, 10)]), BONE)
	b.draw_circle(p + Vector2(9, -6), 4, INK); b.draw_circle(p + Vector2(10, -6), 2.4, Color(b.s.eye))
	if b.gore > 0.1: b.draw_circle(p + Vector2(l * 0.8, 6), 6 * b.gore, Beast.BLOOD)

static func _fluke(b: Beast, p: Vector2, c: Color) -> void:
	b.shape(PackedVector2Array([p + Vector2(5, -6), p + Vector2(-14, -4), p + Vector2(-34, -16), p + Vector2(-24, 1), p + Vector2(-36, 20), p + Vector2(-12, 6), p + Vector2(5, 6)]), c, false)

# --- the war: H. G. Wells's Martians (1898) and Selenites (1901), drawn from his words, not from any film ---

const SKIN := Color("6e5a48")     # "oily brown", "grey-brown, shiny, leathery"
const STEEL := Color("aebcc2")
const CASE := Color("8a8f7a")

static func lens(b: Beast, p: Vector2, r: float, open: float) -> void:   # the heat-ray's mirror
	b.draw_circle(p, r + 2, INK); b.draw_circle(p, r, BRASS); b.draw_circle(p, r * 0.74, Color("1c2a22"))
	b.draw_circle(p, r * (0.3 + open * 0.4), Color("ffd98a").lerp(Color("ff5a2a"), open)); b.draw_circle(p, r * 0.22, Color.WHITE)

static func disc(b: Beast, p: Vector2, r: float) -> void:   # a Selenite's body case: a ribbed cylinder with spikes
	var c := CASE.lerp(Color.WHITE, b.flash * 0.6)
	for i in 5: b.draw_colored_polygon(PackedVector2Array([p + Vector2((i - 2) * r * 0.4 - 4, -r * 0.6), p + Vector2((i - 2) * r * 0.4 + 4, -r * 0.6), p + Vector2((i - 2) * r * 0.42, -r * 1.15)]), BONE)
	b.shape(PackedVector2Array([p + Vector2(-r, r * 0.5), p + Vector2(-r * 0.95, -r * 0.45), p + Vector2(-r * 0.4, -r * 0.75), p + Vector2(r * 0.4, -r * 0.75), p + Vector2(r * 0.95, -r * 0.45), p + Vector2(r, r * 0.5)]), c, false)
	for i in 4: b.draw_line(p + Vector2((i - 1.5) * r * 0.45, -r * 0.62), p + Vector2((i - 1.5) * r * 0.48, r * 0.45), c.darkened(0.4), 2.5, true)

static func calipers(b: Beast, p: Vector2, len: float, open: float, ang: float) -> void:
	var u := Vector2.from_angle(ang)
	var n := u.orthogonal()
	for s in [-1.0, 1.0]:
		var l := PackedVector2Array([p, p + u * len * 0.45 + n * s * len * (0.25 + open * 0.35), p + u * len + n * s * len * open * 0.25])
		b.draw_polyline(l, INK, len * 0.17 + 3, true); b.draw_polyline(l, STEEL.lerp(Color.WHITE, b.flash * 0.6), len * 0.17, true)
	b.draw_circle(p, len * 0.16 + 2, INK); b.draw_circle(p, len * 0.16, BRASS)

static func _stilt(b: Beast, a: Vector2, foot: Vector2, bend: float, w: float, c := STEEL) -> void:
	var knee := a.lerp(foot, 0.45) + Vector2(bend, -absf(bend) * 0.5)
	c = c.lerp(Color.WHITE, b.flash * 0.6)
	b.limb(a, knee, w, w * 0.7, c); b.limb(knee, foot, w * 0.7, w * 0.45, c.darkened(0.2))
	b.draw_circle(knee, w * 0.6, c.darkened(0.45))

static func spill(b: Beast, p: Vector2, r: float) -> void:   # torn metal, and what runs out of a Martian
	for i in 7:
		var u := Vector2.from_angle(i * TAU / 7 + r)
		b.draw_colored_polygon(PackedVector2Array([p + u.orthogonal() * r * 0.3, p + u * r * (1.2 + 0.4 * sin(i * 2.3)), p - u.orthogonal() * r * 0.3]), STEEL.darkened(0.3))
	b.draw_circle(p, r * 0.7, Color("7a3418")); b.draw_circle(p, r * 0.35, Color("b4582c"))

# A Martian: a round body that is all head, two great dark eyes, a quivering beak, sixteen whips in two bunches.
static func martian(b: Beast, p: Vector2, r: float) -> void:
	var c := SKIN.lerp(Color.WHITE, b.flash * 0.7)
	var q := sin(b.t * 7) * r * 0.05
	for i in 8:
		var a := PI * 0.5 + (0.55 if i < 4 else -0.35) + (i % 4 - 1.5) * 0.2
		var l := PackedVector2Array()
		for k in 6: l.append(p + Vector2(r * (0.05 if i < 4 else 0.5), r * 0.6) + Vector2.from_angle(a) * r * 0.24 * k + Vector2.from_angle(a).orthogonal() * sin(b.t * 5 - k + i * 1.7) * k * r * 0.035)
		b.draw_polyline(l, INK, r * 0.2, true); b.draw_polyline(l, c.lightened(0.1), r * 0.11, true)
	var o := PackedVector2Array()
	for i in 20: o.append(p + Vector2.from_angle(i * TAU / 20) * Vector2(r * 1.04 + q, r - q))
	b.shape(o, c)
	b.draw_arc(p + Vector2(-r * 0.15, -r * 0.1), r * 0.7, PI * 1.05, PI * 1.5, 10, c.lightened(0.35), r * 0.1, true)   # oily shine
	for i in 3: b.draw_arc(p + Vector2(-r * 0.6, r * 0.1), r * (0.12 + i * 0.12), 0.6, 2.4, 6, c.darkened(0.3), 1.5, true)
	for x in [0.12, 0.7]:
		b.draw_circle(p + Vector2(r * x, -r * 0.12), r * 0.27, INK); b.draw_circle(p + Vector2(r * x, -r * 0.12), r * 0.22, Color("241018"))
		b.draw_circle(p + Vector2(r * x + r * 0.05, -r * 0.16), r * 0.09, Color("d8f0b0"))
	var j := r * (0.1 + b.jaw * 0.25)
	b.shape(PackedVector2Array([p + Vector2(r * 0.22, r * 0.25), p + Vector2(r * 0.5, r * 0.36), p + Vector2(r * 0.78, r * 0.25), p + Vector2(r * 0.52, r * 0.52 + j)]), Color("3a1a18"), false)   # the V-shaped mouth
	b.draw_line(p + Vector2(r * 0.52, r * 0.5 + j), p + Vector2(r * 0.52, r * 0.66 + j + absf(q) * 3), Color(1, 1, 0.8, 0.5), 2, true)

static func smoke(b: Beast, p: Vector2, r: float) -> void:   # green puffs from the joints
	for i in 3:
		var u := fposmod(b.t * 0.9 + i * 0.33, 1.0)
		b.draw_circle(p + Vector2(-u * r * 2 * (0.4 + b.run), -u * r * 2.4), r * (0.4 + u * 0.6), Color(0.45, 0.95, 0.4, 0.4 * (1 - u)))

static func helmet(b: Beast, p: Vector2, r: float) -> void:   # a Selenite's: round, many-spiked, dark goggles at the side
	var c := CASE.lightened(0.15).lerp(Color.WHITE, b.flash * 0.6)
	for i in 9:
		var u := Vector2.from_angle(PI + 0.1 + i * 0.36)
		b.draw_line(p + u * r * 0.8, p + u * r * 1.6, INK, r * 0.3, true); b.draw_line(p + u * r * 0.8, p + u * r * 1.52, BONE, r * 0.15, true)
	b.draw_circle(p, r + 2, INK); b.draw_circle(p, r, c)
	b.shape(PackedVector2Array([p + Vector2(r * 0.6, -r * 0.1), p + Vector2(r * 1.5, r * 0.3), p + Vector2(r * 0.6, r * 0.55)]), c.darkened(0.25), false)   # bird-like
	b.draw_circle(p + Vector2(r * 0.25, -r * 0.1), r * 0.42, INK); b.draw_circle(p + Vector2(r * 0.25, -r * 0.1), r * 0.3, Color("3c6a4a").lerp(Color("ff7a4a"), b.jaw)); b.draw_circle(p + Vector2(r * 0.32, -r * 0.2), r * 0.09, Color.WHITE)

static func _star(b: Beast) -> void:
	var k: float = b.s.hs / 14.0
	match b.only:
		"head", "face":
			if b.kind == "selenite": helmet(b, Vector2.ZERO, 12)
			elif b.kind == "tripod": hood(b, Vector2.ZERO)
			elif b.kind == "flyer" and b.gore < 0.5: lens(b, Vector2.ZERO, 14, 0.3)
			else: martian(b, Vector2.ZERO, 15 * k)
			spill(b, Vector2(-13, 8) * k, 6 * k); return
		"leg":
			if b.kind == "handler": calipers(b, Vector2.ZERO, 26, 0.5, 0.4)
			else: _stilt(b, Vector2(0, -14) * k, Vector2(6, 14) * k, 7 * k, 7 * k, CASE if b.kind == "selenite" else STEEL)
			spill(b, Vector2(0, -8) * k, 5 * k); return
		"walk": _stilt(b, Vector2(-4, -18), Vector2(8, 18), 9, 9); spill(b, Vector2(-4, -18), 6); return
		"arm": goad(b, Vector2(4, 2), -0.4); _stilt(b, Vector2(-16, -8), Vector2(4, 2), 3, 8, CASE); spill(b, Vector2(-16, -8), 5); return
		"tail" when b.kind == "flyer": pipe(b, Vector2(16, 6), PI); spill(b, Vector2(18, 6), 6); return
		"tail":
			for i in 3: ribbon(b, Vector2.ZERO, 46 * k, 0.6 + (i - 1) * 0.3, SKIN.lightened(0.15))
			spill(b, Vector2.ZERO, 6 * k); return
		"front", "rear", "torso", "wing":
			if b.kind == "selenite" and b.only == "front": disc(b, Vector2.ZERO, 24); spill(b, Vector2(-10, 12), 8); return
			b.shape(PackedVector2Array([Vector2(-18, 4) * k, Vector2(-8, -12) * k, Vector2(14, -9) * k, Vector2(18, 6) * k, Vector2(2, 11) * k]), STEEL); spill(b, Vector2(8, 4) * k, 8 * k); return
	match b.kind:
		"flyer":   # "something flat and broad"
			var p := Vector2(0, -40 + sin(b.t * 2.2) * 3)
			smoke(b, p + Vector2(-34, 8), 9)
			if not b.headless: martian(b, p + Vector2(0, -12), 17)
			var c := STEEL.lerp(Color.WHITE, b.flash * 0.8)
			b.shape(PackedVector2Array([p + Vector2(-58, 2), p + Vector2(-20, 0), p + Vector2(34, 2), p + Vector2(44, 9), p + Vector2(20, 17), p + Vector2(-30, 15)]), c)
			b.draw_line(p + Vector2(-44, 6), p + Vector2(34, 8), c.darkened(0.4), 3, true)
			for i in 3: ribbon(b, p + Vector2(-16 + i * 14, 15), 30, PI / 2 + 0.25, STEEL.darkened(0.2), 3)
			lens(b, p + Vector2(38, 13), 9, b.jaw)
		"handler":   # "a metallic spider with five jointed, agile legs"
			var y := -54 + b.crouch * 14 + sin(b.t * 2) * 1.5
			for i in 5:
				var a := b.ph * 1.8 + i * TAU * 0.4
				_stilt(b, Vector2((i - 2) * 9, y + 8), Vector2((i - 2) * 23, 0) + b.gait(a, 20, 14), (i - 2) * 9.0 + 2, 7)
			b.shape(PackedVector2Array([Vector2(-32, y + 10), Vector2(-28, y - 6), Vector2(28, y - 6), Vector2(32, y + 10), Vector2(0, y + 17)]), STEEL)
			smoke(b, Vector2(-26, y - 6), 7)
			if b.headless: spill(b, Vector2(2, y - 12), 10)
			else: martian(b, Vector2(0, y - 18), 17)
			for i in 2: ribbon(b, Vector2(20 - i * 40, y + 8), 34, 1.1 + i * 0.9, STEEL.darkened(0.15), 4)
			var reach := maxf(b.sting, b.swipe)
			var hand := Vector2(34 + reach * 66, y + 8 + reach * 26)
			_stilt(b, Vector2(18, y), hand, 4 - reach * 6, 8); calipers(b, hand, 30, 0.2 + b.jaw * 0.6, 0.35 - reach * 0.3)
		"selenite":
			var y := -50 + b.crouch * 10 + sin(b.ph * 2) * 2 * b.run
			for i in 2:   # short thighs, long shanks, little feet
				var a := b.ph * 1.3 + i * PI
				_stilt(b, Vector2(-8 + i * 14, y + 18), Vector2(-8 + i * 16, -2) + b.gait(a, 26, 14), 7, 7, CASE.darkened(0.3))
			for i in 3: ribbon(b, Vector2(18, y - 8 + i * 8), 24, 0.3 + i * 0.35, Color("5c5a44"), 3)
			disc(b, Vector2(0, y), 28)
			if b.headless: spill(b, Vector2(6, y - 24), 10)
			else: helmet(b, Vector2(8, y - 32), 16)
			var hand := Vector2(26 + b.crouch * -10 + b.run * 10 + b.jaw * 14, y + 6)   # the clanging arm and its goad
			_stilt(b, Vector2(14, y - 2), hand, 3, 7, CASE.darkened(0.15))
			b.draw_line(hand - Vector2(24, -4), hand + Vector2(46, -8), INK, 9, true); b.draw_line(hand - Vector2(23, -4), hand + Vector2(40, -7), BRASS, 5, true)
			b.draw_line(hand + Vector2(30, -14), hand + Vector2(32, 2), BRASS, 5, true); b.draw_colored_polygon(PackedVector2Array([hand + Vector2(40, -12), hand + Vector2(62, -10), hand + Vector2(41, -2)]), BONE)
		"tripod": _tripod(b)

static func hood(b: Beast, p: Vector2) -> void:   # "the brazen hood that surmounted it", with the pilot inside
	var c := BRASS.lerp(Color.WHITE, b.flash * 0.7)
	martian(b, p + Vector2(12, 10), 23)
	b.shape(PackedVector2Array([p + Vector2(-44, 18), p + Vector2(-46, -14), p + Vector2(-24, -40), p + Vector2(12, -44), p + Vector2(42, -26), p + Vector2(54, -6), p + Vector2(14, -14), p + Vector2(-8, 0), p + Vector2(-10, 24)]), c)
	for i in 3: b.draw_line(p + Vector2(-38 + i * 13, 8 - i * 4), p + Vector2(-30 + i * 17, -26 - i * 5), c.darkened(0.3), 3, true)

# The fighting-machine. Its basket holds what is left of the hunters it caught before you.
static func _tripod(b: Beast) -> void:
	var y := -176 + b.crouch * 40 + sin(b.t * 1.7) * 4
	for i in 3:
		var a := b.ph * 1.86 + i * TAU / 3
		var foot := Vector2((i - 1) * 58, 0) + b.gait(a, 52, 40)
		if i == 2 and b.swipe > 0.5 and b.sting > 0: foot += Vector2(30, -10)
		_stilt(b, Vector2((i - 1) * 20, y + 34), foot, (i - 1) * 26.0 + 5, 14)
		b.shape(PackedVector2Array([foot + Vector2(-15, 2), foot + Vector2(-6, -11), foot + Vector2(8, -11), foot + Vector2(18, 2)]), STEEL.darkened(0.2), false)
		smoke(b, Vector2((i - 1) * 40, y + 86), 9)
	# the basket, "much as a workman's basket hangs over his shoulder"
	var q := Vector2(-58, y + 4)
	Swamp.pincer(b, q + Vector2(-16, -30), 9, 0.3, -1.9, Color("cdb48c"))
	b.shape(PackedVector2Array([q + Vector2(-8, -20), q + Vector2(2, -46), q + Vector2(28, -36), q + Vector2(28, -28), q + Vector2(10, -18)]), BONE, false); b.draw_circle(q + Vector2(6, -34), 3.5, INK)
	for i in 4: b.draw_colored_polygon(PackedVector2Array([q + Vector2(10 + i * 5, -30), q + Vector2(14 + i * 5, -30), q + Vector2(12 + i * 5, -21)]), BONE)
	b.draw_circle(q + Vector2(-4, -24), 12, INK); b.draw_circle(q + Vector2(-4, -24), 10, BONE); b.draw_circle(q + Vector2(-8, -27), 3.2, INK)
	b.shape(PackedVector2Array([q + Vector2(-34, -20), q + Vector2(26, -20), q + Vector2(18, 34), q + Vector2(-22, 34)]), Color("d8dcd4").lerp(Color.WHITE, b.flash), false)
	for i in 5: b.draw_line(q + Vector2(-30 + i * 13, -18), q + Vector2(-20 + i * 9.5, 32), Color("6f7a7c"), 2.5, true)
	for i in 4: b.draw_line(q + Vector2(-32 + i * 3, -10 + i * 13), q + Vector2(24 - i * 2, -10 + i * 13), Color("6f7a7c"), 2.5, true)
	b.shape(PackedVector2Array([Vector2(-38, y + 34), Vector2(-34, y + 10), Vector2(34, y + 10), Vector2(38, y + 34), Vector2(0, y + 48)]), STEEL)
	for i in 5: ribbon(b, Vector2((i - 2) * 14, y + 42), 62 - absf(i - 2) * 8, PI / 2 + (i - 2) * 0.12 - b.run * 0.3, STEEL.darkened(0.2), 5)   # "articulate ropes of steel"
	if b.headless: spill(b, Vector2(0, y - 2), 26)
	else: hood(b, Vector2(0, y - 6))
	var reach := b.swipe
	var hand := Vector2(56 + reach * 74, y + 40 + reach * 62)
	_stilt(b, Vector2(30, y + 22), hand, 10 - reach * 14, 10); calipers(b, hand, 38, 0.2 + b.jaw * 0.5, 0.7 - reach * 0.3)
	var g := Vector2(58, y + 6)
	b.limb(Vector2(28, y + 18), g, 9, 6, STEEL); lens(b, g + Vector2(8, 0), 15, b.jaw)
