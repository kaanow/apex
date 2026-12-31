class_name Beast extends Node2D
# Side-on animals drawn in code. Origin is the ground under the middle, facing +x.
const INK := Color("07090e")
const BLOOD := Color("b00d17")
const MEAT := Color("7d0f16")
const BONE := Color("e6dfc8")
# L body length, H hip height, ch/wa chest and waist thickness, hs head size, lw leg width
const SPEC := {
	"tiger": {L = 58, H = 30, ch = 15, wa = 11, hs = 13, lw = 9, head = "cat", c = "ece8de", d = "b9b6b4", eye = "6fe0ff", tail = 50, tw = 5},
	"wolf": {L = 54, H = 32, ch = 14, wa = 9, hs = 11, lw = 7, head = "dog", c = "6a7486", d = "444c5c", eye = "ffd23c", tail = 34, tw = 9},
	"lion": {L = 78, H = 42, ch = 21, wa = 15, hs = 17, lw = 12, head = "cat", c = "b98a4c", d = "7c5629", eye = "ffb02e", tail = 58, tw = 5},
	"croc": {L = 96, H = 17, ch = 15, wa = 15, hs = 15, lw = 10, head = "croc", c = "64805a", d = "3d5239", eye = "e9ff4a", tail = 96, tw = 21},
	"bear": {L = 128, H = 66, ch = 43, wa = 37, hs = 30, lw = 25, head = "bear", c = "7d5638", d = "523622", eye = "ff5a3c", tail = 8, tw = 10},
	"komodo": {L = 84, H = 18, ch = 13, wa = 14, hs = 12, lw = 9, head = "croc", long = 2.2, c = "9a8a62", d = "655a3e", eye = "ff9a2e", tail = 92, tw = 15},
	"leopard": {L = 62, H = 30, ch = 14, wa = 11, hs = 12, lw = 10, head = "cat", c = "c9cfd8", d = "8d97a6", eye = "9dff9a", tail = 66, tw = 8},
	"polar": {L = 116, H = 58, ch = 37, wa = 34, hs = 25, lw = 23, head = "bear", c = "dfe6ea", d = "a3b1bd", eye = "7fd0ff", tail = 7, tw = 10},
	"shark": {L = 74, H = 18, ch = 17, wa = 15, hs = 17, lw = 8, head = "fish", c = "6f8794", d = "465a66", eye = "0a0a0a", tail = 34, tw = 22},
	"amph": {L = 60, H = 20, ch = 15, wa = 14, hs = 16, lw = 11, head = "amph", c = "8a9448", d = "56632f", eye = "ffb43c", tail = 60, tw = 18},
	"fly": {L = 44, H = 26, ch = 8, wa = 7, hs = 9, lw = 3, head = "bug", c = "3f9c8c", d = "1d4650", eye = "ff6a3c", tail = 0, tw = 5},
	"scorp": {L = 62, H = 17, ch = 12, wa = 11, hs = 11, lw = 6, head = "bug", c = "a8642c", d = "5a3315", eye = "ffe04c", tail = 34, tw = 8},
	"queen": {L = 164, H = 46, ch = 34, wa = 30, hs = 32, lw = 16, head = "bug", c = "cdb48c", d = "7d5f42", eye = "ff3c3c", tail = 90, tw = 22},
	"pede": {L = 132, H = 12, ch = 14, wa = 14, hs = 12, lw = 4, head = "bug", c = "b5522a", d = "4a2416", eye = "ffd23c", tail = 0, tw = 5},
	"gulper": {L = 78, H = 16, ch = 17, wa = 14, hs = 18, lw = 6, head = "fish", c = "66785c", d = "3b4a38", eye = "d8ff5a", tail = 40, tw = 18},
	"raptor": {L = 56, H = 36, ch = 14, wa = 12, hs = 11, lw = 9, up = 1.0, head = "dino", c = "3f8a80", d = "1d454e", eye = "ffcf3c", tail = 60, tw = 11, quill = "e8573a"},
	"rap": {L = 56, H = 36, ch = 14, wa = 12, hs = 11, lw = 9, up = 1.0, head = "dino", c = "b0793e", d = "5a361a", eye = "ff6a3c", tail = 60, tw = 11, quill = "3f7f9a"},
	"carno": {L = 96, H = 56, ch = 26, wa = 23, hs = 21, lw = 17, up = 0.6, head = "dino", c = "9a4636", d = "56231c", eye = "ffe04c", tail = 92, tw = 21},
	"rex": {L = 160, H = 88, ch = 44, wa = 40, hs = 40, lw = 28, up = 0.62, head = "dino", c = "66743f", d = "363f22", eye = "ffb02e", tail = 150, tw = 38},
	"ptero": {L = 40, H = 28, ch = 9, wa = 7, hs = 9, lw = 4, head = "ptero", c = "c08a5a", d = "6d3f2a", eye = "ffe04c", tail = 0, tw = 4},
	"mosa": {L = 90, H = 18, ch = 18, wa = 15, hs = 18, lw = 8, head = "swim", c = "35606e", d = "1c3844", eye = "ffd23c", tail = 36, tw = 22},
	"seal": {L = 80, H = 18, ch = 17, wa = 15, hs = 15, lw = 8, head = "swim", c = "8b99a5", d = "4c5863", eye = "201a18", tail = 34, tw = 20},
	"sabre": {L = 60, H = 31, ch = 17, wa = 12, hs = 13, lw = 11, head = "cat", c = "d0a266", d = "8a6238", eye = "9fe8ff", tail = 16, tw = 8},
	"smilo": {L = 78, H = 40, ch = 22, wa = 16, hs = 17, lw = 14, head = "cat", c = "9c7a5c", d = "604632", eye = "ffcc44", tail = 16, tw = 9},
	"dire": {L = 60, H = 36, ch = 17, wa = 11, hs = 13, lw = 9, head = "dog", c = "bcc4cf", d = "737d8c", eye = "ff8a3c", tail = 36, tw = 10},
	"tera": {L = 34, H = 20, ch = 11, wa = 8, hs = 10, lw = 5, head = "bird", c = "3a3b45", d = "22232b", eye = "ffd23c", tail = 24, tw = 13},
	"shortface": {L = 122, H = 86, ch = 42, wa = 34, hs = 29, lw = 23, head = "bear", c = "94897c", d = "5c5148", eye = "9fe8ff", tail = 8, tw = 10},
	"apex": {L = 60, H = 31, ch = 16, wa = 11, hs = 13, lw = 10, head = "cat", c = "2f3a52", d = "171c2a", eye = "ffe27a", tail = 54, tw = 6},
	"flyer": {L = 54, H = 30, ch = 14, wa = 12, hs = 12, lw = 5, head = "star", c = "c79a4a", d = "6b4a1e", eye = "fff2b8", tail = 30, tw = 5},
	"handler": {L = 50, H = 56, ch = 18, wa = 14, hs = 12, lw = 7, head = "star", c = "c79a4a", d = "6b4a1e", eye = "fff2b8", tail = 30, tw = 5},
	"selenite": {L = 84, H = 52, ch = 32, wa = 26, hs = 16, lw = 12, head = "star", c = "c79a4a", d = "6b4a1e", eye = "fff2b8", tail = 0, tw = 5},
	"tripod": {L = 120, H = 150, ch = 40, wa = 32, hs = 30, lw = 14, head = "star", c = "c79a4a", d = "6b4a1e", eye = "fff2b8", tail = 60, tw = 5},
	"eagle": {L = 34, H = 20, ch = 11, wa = 8, hs = 10, lw = 5, head = "bird", c = "6d5340", d = "46342a", eye = "ffd23c", tail = 24, tw = 13},
}
var kind := "tiger"
var s: Dictionary
var ph := 0.0       # gait phase
var run := 0.0      # 0 standing, 1 full run
var air := false
var vy := 0.0
var swipe := 0.0    # 1 at the start of a claw swipe, falling to 0
var aim := Vector2.RIGHT
var jaw := 0.0
var crouch := 0.0
var head_rot := 0.0
var flash := 0.0
var gore := 0.0     # how blood-soaked it is
var only := ""      # for torn-off pieces: head, front, rear, leg, tail, wing
var headless := false
var sting := 0.0    # a scorpion tail: 0 curled, 1 stabbing
var limp := false   # tail hangs loose, for a scorpion on its back
var graft := {}      # slot -> part ids, the worn one last, for the player. See Player.dress
const FAT := {"paws": 1.75, "talons": 0.8, "frost": 1.6, "giantpaws": 1.8, "queenclaw": 1.5}   # how thick a worn front leg is
var t := randf() * 9.0

func setup(k: String) -> Beast:
	kind = k
	s = SPEC[k]
	return self

func wears(id: String) -> bool:
	return graft.values().any(func(a): return id in a)

func top(slot: String) -> String:
	return graft[slot][-1] if graft.has(slot) else ""

func under(slot: String) -> String:
	return graft[slot][maxi(0, graft[slot].size() - 2)] if graft.has(slot) else ""

func _process(dt: float) -> void:
	t += dt
	flash = maxf(0, flash - dt * 6)
	# Drawing an animal is most of the work in a frame, so skip the ones nobody can see.
	var p := get_global_transform_with_canvas().origin
	var far: float = (s.L + s.H + s.tail) * 2.5 * absf(global_scale.y) + 200
	if get_viewport_rect().grow(far).has_point(p): queue_redraw()

func col(k: String) -> Color:
	return Color(s[k]).lerp(Color.WHITE, clampf(flash, 0, 1) * 0.85)

func smooth(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	var n := p.size()
	for i in n:
		for j in 4:
			o.append(p[i].cubic_interpolate(p[(i + 1) % n], p[(i - 1 + n) % n], p[(i + 2) % n], j / 4.0))
	return o

func shape(p: PackedVector2Array, c: Color, soft := true) -> void:
	if soft: p = smooth(p)
	var tri := Geometry2D.triangulate_polygon(p)
	if tri.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, p, PackedColorArray([c]))
	p.append(p[0])
	draw_polyline(p, INK, 3.0, true)

func limb(a: Vector2, b: Vector2, w1: float, w2: float, c: Color) -> void:
	var n := (b - a).normalized().orthogonal()
	for e in [2.0, 0.0]:
		var k: Color = INK if e > 0 else c
		draw_circle(a, w1 / 2 + e, k, true, -1, true)
		draw_circle(b, w2 / 2 + e, k, true, -1, true)
		draw_colored_polygon(PackedVector2Array([a + n * (w1 / 2 + e), b + n * (w2 / 2 + e), b - n * (w2 / 2 + e), a - n * (w1 / 2 + e)]), k)

func leg(hip: Vector2, foot: Vector2, bend: float, c: Color, paw := true, fat := 1.0) -> void:
	var lw: float = s.lw * fat
	var l: float = s.H * 0.62
	var d := foot - hip
	var m := minf(d.length(), l * 2 - 0.5)
	foot = hip + d.normalized() * m
	var knee := (hip + foot) / 2 + d.normalized().orthogonal() * bend * sqrt(maxf(0, l * l - m * m / 4))
	limb(hip, knee, lw * 1.35, lw, c)
	limb(knee, foot, lw, lw * 0.75, c)
	if paw:
		limb(foot + Vector2(0, -lw * 0.3), foot + Vector2(lw * 0.55, -lw * 0.25), lw * 0.8, lw * 0.65, c)
		if gore > 0.25: draw_circle(foot + Vector2(lw * 0.4, -lw * 0.3), lw * 0.42, BLOOD)
		for i in 3: draw_line(foot + Vector2(lw * (0.5 + i * 0.2), -2), foot + Vector2(lw * (0.75 + i * 0.2), 1), BONE, 1.5)

# Where a foot is in its step, for every walker: forward while it is lifted, back along the ground while it bears weight.
func gait(a: float, reach: float, lift: float) -> Vector2:
	return Vector2(-cos(a) * reach, -maxf(0, sin(a)) * lift) * run

func foot_at(x: float, off: float, front: bool) -> Vector2:
	if air:
		var k := clampf(vy / 700.0, -1, 1)
		return Vector2(x + (18.0 if front else -20.0) * s.H / 30.0 * (1.0 if front else 1.0 - k * 0.5), -s.H * (0.25 + (0.25 if front else 0.05) * -k) - off * 2)
	return Vector2(x, 0) + gait(ph + off, s.H * 0.75, s.H * 0.45)

func body_pts(part: String) -> PackedVector2Array:
	var L: float = s.L / 2.0
	var y: float = -s.H - s.wa * 0.35 + crouch * s.H * 0.4
	var bob := sin(ph * 2) * 2.0 * run + sin(t * 2.4) * 0.8
	y += bob
	var c: float = s.ch
	var w: float = s.wa
	var hump := c * 0.45 if s.head == "bear" else 0.0
	if part == "front":
		return PackedVector2Array([Vector2(0, y - w * 0.8), Vector2(L * 0.6, y - c - hump), Vector2(L + c * 0.5, y - c * 0.7), Vector2(L + c * 0.6, y + c * 0.2), Vector2(L * 0.6, y + c), Vector2(0, y + w * 0.8), Vector2(5, y + 3), Vector2(-5, y)])
	if part == "rear":
		return PackedVector2Array([Vector2(0, y - w * 0.8), Vector2(6, y - 2), Vector2(-3, y + 3), Vector2(0, y + w * 0.8), Vector2(-L * 0.7, y + w), Vector2(-L - w * 0.7, y + w * 0.2), Vector2(-L - w * 0.4, y - w * 0.8), Vector2(-L * 0.6, y - w * 1.1)])
	return PackedVector2Array([Vector2(-L - w * 0.7, y), Vector2(-L * 0.75, y - w * 1.1), Vector2(0, y - w * 0.85), Vector2(L * 0.6, y - c - hump), Vector2(L + c * 0.5, y - c * 0.7), Vector2(L + c * 0.6, y + c * 0.2), Vector2(L * 0.6, y + c), Vector2(0, y + w * 0.7), Vector2(-L * 0.7, y + w)])

func neck() -> Vector2:
	if s.head == "dino": return Eras.throat(self)
	return Vector2(s.L / 2.0 + s.ch * 0.55, -s.H - s.wa * 0.35 - s.ch * 0.5 + crouch * s.H * 0.5 + sin(ph * 2) * 2.0 * run)

func _draw() -> void:
	if s.head == "bird":
		_bird()
		return
	if kind == "shark":
		_shark()
		return
	if kind in Swamp.KINDS:
		Swamp.draw(self)
		return
	if kind in Eras.KINDS:
		Eras.draw(self)
		return
	var c := col("c")
	var d := col("d")
	var L: float = s.L / 2.0
	var hy: float = -s.H + crouch * s.H * 0.4
	match only:
		"face":   # a clean head, for the icon
			_head(Transform2D(0, Vector2.ZERO))
			return
		"head":
			_head(Transform2D(0, Vector2.ZERO)); _stump(Vector2(-s.hs * 0.7, 2), s.hs * 0.55)
			for i in 4: draw_circle(Vector2(-s.hs * (0.9 + i * 0.32), 2 + i * i), s.hs * 0.2, BONE)
			return
		"leg":
			leg(Vector2(0, -s.H * 0.5), Vector2(4, s.H * 0.4), 0.8, c); _stump(Vector2(0, -s.H * 0.5), s.lw * 0.8)
			return
		"tail":
			_tail(Vector2.ZERO, c); _stump(Vector2.ZERO, s.tw * 0.5)
			return
		"front", "rear":
			var f := only == "front"
			draw_set_transform(Vector2(-L * 0.5 if f else L * 0.5, s.H * 0.7))
			shape(body_pts(only), c)
			_marks(only)
			leg(Vector2(L if f else -L, hy), Vector2((L if f else -L) + 14, -s.H * 0.2), 0.8 if f else -0.8, c)
			draw_circle(Vector2(0, -s.H - s.wa * 0.3), s.wa * 0.75, MEAT)
			for i in 3: draw_arc(Vector2(3 if f else -3, -s.H - s.wa * 0.3), s.wa * (0.25 + i * 0.2), -1.2, 1.4, 8, BONE, 2.0, true)
			if f: _stump(neck() + Vector2(-2, 4), s.hs * 0.55)
			else: _stump(Vector2(-L - s.wa * 0.6, -s.H - s.wa * 0.3), minf(12, s.wa * 0.45))
			var gut := PackedVector2Array()
			for i in 14: gut.append(Vector2((-1 if f else 1) * i * 3.2, -s.H * 0.7 + sin(i * 1.3) * 6 + i * 1.5))
			draw_polyline(gut, Color("5e0c14"), 8.0, true); draw_polyline(gut, Color("d97a80"), 5.0, true)
			draw_set_transform(Vector2.ZERO)
			return
	# far legs, tail, body, near legs, head
	var fc := Eras.worn_col(top("claws"), c)      # front and hind leg colours change with grafts
	var fat: float = FAT.get(top("claws"), 1.0)
	var old := under("claws")      # with two parts on a slot, the far leg wears the older one
	Eras.back_under(self, Vector2(5, hy - s.wa), c)
	leg(Vector2(-L + 4, hy), foot_at(-L + 4, PI, false), -0.9, Eras.worn_col(under("legs"), c).darkened(0.22), true)
	leg(Vector2(L - 4, hy), foot_at(L - 4, 0.6, true), 0.8, Eras.worn_col(old, c).darkened(0.22), true, FAT.get(old, 1.0))
	if old != top("claws"): _hand(old, Vector2(L - 4, hy), foot_at(L - 4, 0.6, true), false)
	_tail(Vector2(-L - s.wa * 0.5, body_pts("")[0].y - 3), c)
	shape(body_pts(""), c)
	_marks("")
	if wears("plates"): Swamp.plates(self, -L * 0.9, L * 0.7, hy - s.wa * 0.85, 15, Color("b5522a"))
	if wears("scorplegs"): Swamp.many_legs(self, -L * 0.95, L * 0.2, hy + s.wa * 0.3, 3, Color("a8642c"), 8)
	if wears("pedelegs"): Swamp.many_legs(self, -L * 0.95, L * 0.3, hy + s.wa * 0.4, 6, Color("6b321d"), 5)
	if wears("hide"):
		for i in 8:
			var x := lerpf(-L * 1.05, L, i / 7.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, hy - s.wa * 1.0), Vector2(x + 6, hy - s.wa * 1.0), Vector2(x - 1, hy - s.wa * 1.0 - 13)]), Color("3d5239"))
			draw_circle(Vector2(x, hy - s.wa * 0.8), 5, Color("64805a"))
	if wears("fin"): shape(PackedVector2Array([Vector2(-14, hy - s.wa * 0.9), Vector2(-20, hy - s.wa - 27), Vector2(12, hy - s.wa * 1.05)]), Color("6f8794"), false)
	leg(Vector2(-L, hy), foot_at(-L, 0, false), -0.9, Eras.worn_col(top("legs"), c))
	var ff := foot_at(L, PI + 0.6, true)
	if swipe > 0:
		var a := aim.angle() + lerpf(1.1, -1.3, swipe)
		ff = Vector2(L, hy) + Vector2.from_angle(a) * s.H * 1.2
	leg(Vector2(L, hy), ff, 0.8, fc, true, fat)
	_hand(top("claws"), Vector2(L, hy), ff, swipe > 0)
	Eras.back_over(self, Vector2(2, hy - s.wa), s.L, s.wa, ["plates", "hide", "fin"])
	if not graft.is_empty():
		if graft.has("claws"): _seam(Vector2(L + 1, hy - 3), s.lw * 0.95, 0.2)
		if graft.has("legs"): _seam(Vector2(-L, hy - 2), s.lw * 0.9, -0.2)
		if graft.has("tail"): _seam(Vector2(-L - s.wa * 0.45, body_pts("")[0].y - 2), 7, PI / 2)
		if graft.has("back"): _seam(Vector2(3, hy - s.wa), 7, 0)
	if headless: _stump(neck(), s.hs * 0.7)
	else:
		if graft.has("head"): _seam(neck() + Vector2(-s.hs * 0.55, 5), s.hs * 0.7, PI / 2)
		_head(Transform2D(head_rot, neck()))

# What a worn part puts on the end of a front leg.
func _hand(id: String, from: Vector2, foot: Vector2, cut: bool) -> void:
	var d := foot - from
	var p := from + d.limit_length(s.H * 1.24)
	if id in ["pincers", "queenclaw"]: Swamp.pincer(self, p + Vector2(3, -4), 7.0 if id == "pincers" else 10.0, 0.5 if cut else 0.15, d.angle() if cut else 0.1, Eras.worn_col(id, BONE))
	if id in ["calipers", "sickle", "wingclaws", "condorclaws", "moonhands"]: Eras.hand_over(self, p + Vector2(4, -4), d.angle(), s.lw * 0.9, id)

func _stump(p: Vector2, r: float) -> void:
	# ragged skin, a rim of fat, wet muscle, a snapped bone, then strings of sinew that swing and drip
	var rim := PackedVector2Array()
	var fat := PackedVector2Array()
	for i in 14:
		var q := 1.0 + 0.32 * sin(i * 2.7 + r) + (0.22 if i % 2 else 0.0)
		rim.append(p + Vector2.from_angle(i * TAU / 14) * (r * q + 2))
		fat.append(p + Vector2.from_angle(i * TAU / 14 + 0.1) * r * (0.72 + q * 0.2))
	draw_colored_polygon(rim, Color("4c070d"))
	rim.append(rim[0]); draw_polyline(rim, INK, 2.0, true)
	draw_colored_polygon(fat, Color("d8a88a"))
	draw_circle(p, r * 0.8, MEAT)
	for i in 5:
		var a := i * TAU / 5 + r
		draw_circle(p + Vector2.from_angle(a) * r * 0.45, r * 0.27, BLOOD if i % 2 else Color("d4323c"))
	var tip := p + Vector2(r * 0.25, -r * 0.35)
	draw_line(p, tip, INK, r * 0.62 + 3); draw_line(p, tip, BONE, r * 0.62)
	draw_circle(tip, r * 0.31, BONE); draw_circle(tip, r * 0.17, Color("8a1a22"))
	for i in 4:
		var o := p + Vector2(lerpf(-r, r, i / 3.0) * 0.8, r * 0.5)
		var l := r * (0.9 + 0.6 * absf(sin(i * 3.1 + r)))
		var down := Vector2.DOWN.rotated(-global_rotation * signf(global_scale.y) + sin(t * 3 + i) * 0.25)
		var e := o + down * l
		draw_polyline(PackedVector2Array([o, o.lerp(e, 0.5) + Vector2(sin(t * 4 + i) * 2, 0), e]), Color("a81822") if i % 2 else Color("e08a8a"), 2.2, true)
		var k := fposmod(t * 0.9 + i * 0.27, 1.0)
		draw_circle(e + down * k * k * 26, 2.4 * (1 - k * 0.5), BLOOD)

# Raw join between the tiger and a stolen part: torn skin, thread stitches and a slow bleed.
func _seam(p: Vector2, r: float, a: float) -> void:
	var u := Vector2.from_angle(a)
	var n := u.orthogonal()
	var pts := PackedVector2Array()
	for i in 10:
		var k := i / 9.0 * 2 - 1
		pts.append(p + u * k * r * 1.25 + n * (2.6 + (1.8 if i % 2 else 0.0)))
	for i in 10:
		var k := 1 - i / 9.0 * 2
		pts.append(p + u * k * r * 1.25 - n * (2.6 + (1.8 if i % 2 else 0.0)))
	draw_colored_polygon(pts, Color("6a0b12"))
	draw_line(p - u * r, p + u * r, Color("d4323c"), 2.2, true)
	for i in 4:
		var q := p + u * lerpf(-r, r, i / 3.0)
		draw_line(q - n * 5.5, q + n * 5.5, Color("1b1412"), 1.8, true)
	draw_line(p + u * r * 0.4, p + u * r * 0.4 + Vector2(0, 9 + sin(t * 1.7) * 3), BLOOD, 2.4, true)

func _tail(p: Vector2, c: Color) -> void:
	var ids: Array = graft.get("tail", [""])
	for i in ids.size(): _one_tail(p, c, ids[i], (i - (ids.size() - 1) / 2.0) * 0.55)

func _one_tail(p: Vector2, c: Color, id: String, tilt: float) -> void:
	if id == "sting":
		Swamp.stinger(self, p, 34, 10, sting, Color("a8642c").lerp(Color.WHITE, flash * 0.85))
		return
	if id == "fan": Eras.feathers(self, p, 62, PI + 0.1 + tilt, Color("3f7f9a"), Color("b0793e")); return
	if id == "condortail": Eras.feathers(self, p, 54, PI + 0.05 + tilt, Color("4a4b56"), Color("22232b")); return
	if id == "smoke": Eras.pipe(self, p, PI + 0.25 + tilt); return
	if id == "ribbon":
		for i in 3: Eras.ribbon(self, p, 58, PI + tilt - 0.35 + i * 0.35, Color("8a705a"))
		return
	var croc: bool = s.head in ["croc", "amph"] or id in ["tail", "eeltail", "mosatail"]
	var tl: float = 66.0 if id != "" else float(s.tail)
	var tw: float = {"tail": 17.0, "leotail": 9.0, "eeltail": 24.0, "mosatail": 26.0, "diretail": 24.0}.get(id, float(s.tw))
	if id != "": c = Color({"tail": "64805a", "eeltail": "66785c", "mosatail": "35606e", "diretail": "8d97a6"}.get(id, "c9cfd8")).lerp(Color.WHITE, flash * 0.85)
	var n := 9
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	var q := p
	var a := PI - (0.5 if s.head == "cat" else -0.25)
	if croc: a = PI - 0.12
	a += tilt
	for i in n:
		var k := float(i) / (n - 1)
		var w: float = tw * (1 - k * 0.8) if s.head != "dog" else s.tw * (0.5 + sin(k * PI) * 0.7) * (1.05 - k)
		var nn := Vector2.from_angle(a).orthogonal()
		up.append(q + nn * w * 0.55); dn.append(q - nn * w * 0.55)
		a += sin(t * 3.0 + i * 0.7) * 0.09 + (0.13 if s.head == "cat" and not croc else 0.0) - clampf(vy, -400, 400) * 0.0002
		q += Vector2.from_angle(a) * tl / (n - 1)
	dn.reverse(); up.append_array(dn)
	if s.tail > 0: shape(up, c, false)
	if kind == "lion": draw_circle(q, 7, Color("3d2412"))
	if kind == "tiger" and not croc:
		for i in 3: draw_line(up[2 + i * 2], up[up.size() - 3 - i * 2], INK, 3.0, true)

func _marks(part: String) -> void:
	var b := body_pts("")
	var L: float = s.L / 2.0
	var y0 := b[2].y
	if kind in ["tiger", "apex"]:
		for i in 7:
			var x := lerpf(-L * 0.95, L * 0.95, i / 6.0)
			if (part == "front" and x < 2) or (part == "rear" and x > -2): continue
			var top: float = y0 - 1 - (4.0 if x > L * 0.3 else 0.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, top), Vector2(x + 3, top), Vector2(x + 2 + sin(i) * 3, top + s.wa * 1.15)]), Color("26242c") if kind == "tiger" else Color("8fd8ff").lerp(Color.WHITE, 0.3 + 0.3 * sin(t * 2 + i)))
	elif s.head == "croc" and kind != "komodo":
		for i in 9:
			var x := lerpf(-L, L * 0.9, i / 8.0)
			if (part == "front" and x < 2) or (part == "rear" and x > -2): continue
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, y0 + 1), Vector2(x + 6, y0 + 1), Vector2(x - 1, y0 - 8)]), col("d"))
	else:
		for i in 6:
			var x := lerpf(-L * 0.8, L * 0.8, i / 5.0)
			if (part == "front" and x < 2) or (part == "rear" and x > -2): continue
			draw_line(Vector2(x, y0 + s.wa * 0.5), Vector2(x - s.wa * 0.4, y0 + s.wa * 0.9), col("d"), 2.5, true)
	if kind == "amph":   # pale belly and wet blotches
		if part == "": draw_line(Vector2(-L * 0.8, b[8].y - 3), Vector2(L * 0.7, b[6].y - 4), Color("d6cf94").lerp(Color.WHITE, flash), 6.0, true)
		for i in 9:
			var x := lerpf(-L * 0.95, L * 0.9, fposmod(i * 0.382, 1.0))
			if (part == "front" and x < 2) or (part == "rear" and x > -2): continue
			draw_circle(Vector2(x, y0 + 4 + (i % 3) * s.wa * 0.4), 3.2 + i % 3, col("d"))
			draw_circle(Vector2(x - 1, y0 + 3 + (i % 3) * s.wa * 0.4), 1.2, Color("c8d27a"))
	if kind == "leopard":
		for i in 12:
			var x := lerpf(-L * 0.95, L * 0.95, fposmod(i * 0.382, 1.0))
			if (part == "front" and x < 2) or (part == "rear" and x > -2): continue
			draw_arc(Vector2(x, y0 + 3 + (i % 3) * s.wa * 0.55), 3.2, 0.4, 5.4, 8, Color("3a3f4a"), 2.2, true)
	if gore > 0.5 and part == "":
		draw_circle(Vector2(L * 0.8, y0 + s.ch * 0.9), s.ch * 0.45 * gore, BLOOD)
		draw_circle(Vector2(L * 0.45, y0 + s.ch), s.ch * 0.3 * gore, BLOOD)

func _head(m: Transform2D) -> void:
	var r: float = s.hs
	var c := col("c")
	var d := col("d")
	var base := draw_t
	draw_set_transform_matrix(base * m)
	if kind == "lion" or wears("mane"):
		var mane := PackedVector2Array()
		for i in 16: mane.append(Vector2.from_angle(i * TAU / 16) * r * (1.9 if i % 2 else 1.5) + Vector2(-r * 0.4, r * 0.25))
		shape(mane, Color("4a2b14").lerp(Color.WHITE, flash * 0.8), false)
	if Eras.new_head(self, r, base * m) or s.head == "dino":
		if not wears("rexjaws"):
			if wears("maw"): Swamp.maw(self, Vector2.ZERO, r / 13.0, Color("66785c").lerp(Color.WHITE, flash * 0.85), Color("3b4a38"))
			else: Eras.dino_head(self, base * m)
		Eras.on_head(self, r)
		draw_set_transform_matrix(base)
		return
	if kind == "apex":   # every body you have worn left something
		for i in 3: draw_line(Vector2(-r * 0.6, r * 0.1), Vector2(-r * 0.6, r * 0.1) + Vector2.from_angle(PI + 0.5 - i * 0.4 + sin(t * 2 + i) * 0.1) * r * 1.2, Color("d8584a"), 4.0, true)
		for i in 4: draw_line(Vector2(-r * 0.2, -r * 0.6), Vector2(-r * 0.2, -r * 0.6) + Vector2.from_angle(PI + 0.5 + i * 0.25) * r * 1.4, Color("e8573a") if i % 2 else Color("3f8a80"), 3.5, true)
	var long: float = {"cat": 1.25, "dog": 1.9, "croc": 3.1, "bear": 1.6, "amph": 1.4}[s.head]
	long = s.get("long", long)
	var th: float = {"cat": 0.62, "dog": 0.42, "croc": 0.36, "bear": 0.55, "amph": 0.62}[s.head]
	var flat: bool = s.head in ["croc", "amph"]
	var rows: bool = s.head == "croc"
	var tooth := 1.0
	if wears("jaws"): d = Color("64805a"); long = 2.1; rows = true
	if wears("packjaws"): d = Color("737d8c"); tooth = 1.5
	if wears("fangs"): d = Color("6a7486"); tooth = 1.7
	if wears("maw"):
		Swamp.maw(self, Vector2.ZERO, r / 15.0, Color("66785c").lerp(Color.WHITE, flash * 0.85), Color("3b4a38"))
		Eras.on_head(self, r)
		draw_set_transform_matrix(base)
		return
	if s.head == "amph":
		Swamp.shovel(self, r, c, d, base * m)
		Eras.on_head(self, r)
		draw_set_transform_matrix(base)
		return
	# lower jaw
	draw_set_transform_matrix(base * m * Transform2D(jaw * 0.75, Vector2(r * 0.2, r * 0.35)))
	shape(PackedVector2Array([Vector2(-r * 0.3, 0), Vector2(r * (long - 0.35), r * 0.02), Vector2(r * (long - 0.3), r * 0.3), Vector2(0, r * 0.45)]), d, false)
	if jaw > 0.1:
		draw_line(Vector2(0, 0), Vector2(r * (long - 0.5), 0), Color("a3242c"), 3.0)
		for i in (7 if s.head == "croc" else 4 if rows else 2):
			var x: float = r * (long - 0.45) - i * r * (0.38 if rows else 0.4)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 0), Vector2(x + 2, 0), Vector2(x, -r * 0.3)]), BONE)
	draw_set_transform_matrix(base * m)
	# ears
	if not flat:
		var e := r * (0.75 if s.head == "dog" else 0.5)
		var ex := -r * 0.45
		if s.head == "dog": shape(PackedVector2Array([Vector2(ex - e * 0.5, -r * 0.6), Vector2(ex - e * 0.3, -r - e * 0.9), Vector2(ex + e * 0.5, -r * 0.8)]), d, false)
		else: draw_circle(Vector2(ex, -r * 0.95), e * 0.8 + 2, INK); draw_circle(Vector2(ex, -r * 0.95), e * 0.8, d)
	# skull and muzzle
	shape(PackedVector2Array([Vector2(-r, 0), Vector2(-r * 0.6, -r * 0.85), Vector2(r * 0.25, -r * (0.95 if not flat else 0.7)), Vector2(r * 0.8, -r * th * 0.75), Vector2(r * long, -r * th * 0.6), Vector2(r * (long + 0.12), r * 0.1), Vector2(r * long * 0.9, r * 0.38), Vector2(r * 0.2, r * 0.5), Vector2(-r * 0.6, r * 0.75)]), c)
	draw_circle(Vector2(r * (long + 0.02), -r * th * 0.4), r * 0.17, INK)
	for i in (7 if s.head == "croc" else 4 if rows else 2):
		var x: float = r * (long - 0.15) - i * r * (0.38 if rows else 0.42)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.4, r * 0.3), Vector2(x + 2.4, r * 0.3), Vector2(x, r * (0.72 if s.head == "cat" else 0.6) * tooth)]), BONE)
	if kind == "tiger":
		for i in 3: draw_line(Vector2(-r * (0.1 + i * 0.28), -r * 0.8), Vector2(-r * (0.05 + i * 0.22), -r * 0.35), INK, 2.5, true)
		draw_line(Vector2(-r * 0.3, r * 0.3), Vector2(r * 0.1, r * 0.1), INK, 2.0, true)
	var eye := Vector2(r * 0.4, -r * 0.32)
	if wears("eyes"):
		Swamp.bug_eye(self, Vector2(r * 0.25, -r * 0.45), r * 0.62, Color("ff6a3c"))
		draw_set_transform_matrix(base)
		return
	draw_circle(eye, r * 0.36, Color(Color(s.eye), 0.25))
	draw_circle(eye, r * 0.17, Color(s.eye))
	if kind in ["sabre", "smilo", "apex"]: Eras.sabres(self, r * (0.8 if kind == "apex" else 1.0), long)
	Eras.on_head(self, r)
	draw_line(eye + Vector2(-r * 0.3, -r * 0.3), eye + Vector2(r * 0.3, -r * 0.12), INK, 2.5, true)
	if gore > 0.1:
		draw_circle(Vector2(r * long * 0.85, r * 0.2), r * 0.38 * minf(1, gore + 0.3), BLOOD)
		draw_line(Vector2(r * long * 0.8, r * 0.4), Vector2(r * long * 0.8, r * (0.6 + gore * 0.6)), BLOOD, 2.5, true)
	draw_set_transform_matrix(base)

var draw_t := Transform2D.IDENTITY

func _bird() -> void:
	var c := col("c")
	var d := col("d")
	if only == "leg":
		limb(Vector2(0, -12), Vector2(3, 6), 6, 5, Color("d8a531")); _stump(Vector2(0, -12), 5)
		for i in 3: limb(Vector2(3, 6), Vector2(-7 + i * 10, 14), 4, 2, Color("d8a531"))
		return
	if only == "tail": Eras.feathers(self, Vector2(8, 0), 30, PI, c.lightened(0.15), d); _stump(Vector2(8, 0), 6); return
	if only == "wing":
		_wing(Vector2.ZERO, 0.5, c); _stump(Vector2.ZERO, 5); return
	if only == "head":
		_bird_head(Vector2.ZERO); _stump(Vector2(-7, 2), 6); return
	var y: float = -s.H - 4.0
	var f := sin(t * (9.0 if not air else 2.0)) * (1.0 if not air else 0.15)
	if only == "": _wing(Vector2(2, y - 4), f * 0.9 + 0.2, d)
	shape(PackedVector2Array([Vector2(-15, y), Vector2(-42, y - 5), Vector2(-44, y + 9), Vector2(-15, y + 7)]), d, false)
	shape(PackedVector2Array([Vector2(-20, y), Vector2(0, y - 11), Vector2(19, y - 7), Vector2(20, y + 4), Vector2(0, y + 11)]), c)
	for i in 2: limb(Vector2(-2 + i * 7, y + 9), Vector2(2 + i * 9, y + 20), 4, 3, Color("d8a531"))
	if headless: _stump(Vector2(19, y - 6), 7)
	else: _bird_head(Vector2(23, y - 9))
	if only == "": _wing(Vector2(-2, y - 4), f, c)

func _bird_head(p: Vector2) -> void:
	draw_circle(p, 12, INK); draw_circle(p, 10, (Color("ece6da") if kind == "eagle" else Color("d8584a")).lerp(Color.WHITE, flash))
	shape(PackedVector2Array([p + Vector2(7, -5), p + Vector2(20, -2), p + Vector2(20, 8), p + Vector2(8, 4)]), Color("e0a52b"), false)
	draw_circle(p + Vector2(3, -2), 2.5, INK)
	draw_line(p + Vector2(-2, -6), p + Vector2(8, -4), INK, 2.5, true)

func _wing(p: Vector2, f: float, c: Color) -> void:
	var tip := p + Vector2(-8 - 22 * (1 - absf(f)), -46 * f - 3)
	for i in 7:  # flight feathers, shoulder to tip
		var k := i / 6.0
		var a := p.lerp(tip, k)
		var ang := lerp_angle(PI - 0.15, (tip - p).angle(), k * 0.75)
		var e := a + Vector2.from_angle(ang) * (22 + 12 * k)
		var n := Vector2.from_angle(ang).orthogonal() * 5.5
		shape(PackedVector2Array([a + n, a + n * 0.9 + (e - a) * 0.7, e, a - n * 0.9 + (e - a) * 0.7, a - n]), c.darkened(0.25 if i % 2 else 0.1), false)
	limb(p, tip, 11, 6, c)

func _shark() -> void:
	var c := col("c")
	var d := col("d")
	var y := -20.0
	if only == "head":
		_shark_head(Vector2.ZERO, c, d); _stump(Vector2(-10, 2), 13); return
	if only == "tail":
		_fin_tail(Vector2.ZERO, c); _stump(Vector2.ZERO, 7); return
	var w := sin(t * 9) * 4
	if only == "": _fin_tail(Vector2(-44, y + w), c)
	shape(PackedVector2Array([Vector2(-48, y + w), Vector2(-20, y - 13), Vector2(12, y - 18), Vector2(34, y - 12), Vector2(34, y + 13), Vector2(8, y + 17), Vector2(-22, y + 10)]), c)
	shape(PackedVector2Array([Vector2(-20, y + 10), Vector2(8, y + 5), Vector2(34, y + 4), Vector2(34, y + 13), Vector2(8, y + 17)]), Color("d5dde0"), false)
	shape(PackedVector2Array([Vector2(-8, y - 15), Vector2(-12, y - 40), Vector2(14, y - 17)]), d, false)
	shape(PackedVector2Array([Vector2(4, y + 9), Vector2(-16, y + 30), Vector2(18, y + 12)]), d, false)
	for i in 3: draw_line(Vector2(22 + i * 4, y - 6), Vector2(20 + i * 4, y + 6), INK, 2.0, true)
	if only != "" : _stump(Vector2(-44, y), 8)
	if headless or only != "": _stump(Vector2(34, y), 14)
	else: _shark_head(Vector2(36, y), c, d)

func _shark_head(p: Vector2, c: Color, _d: Color) -> void:
	var j := 0.25 + jaw * 0.6
	shape(PackedVector2Array([p + Vector2(-8, 4), p + Vector2(20, 6 + j * 16), p + Vector2(16, 12 + j * 18), p + Vector2(-8, 14)]), Color("d5dde0"), false)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 2), p + Vector2(24, 2), p + Vector2(19, 6 + j * 16)]), Color("6d1019"))
	for i in 5:
		draw_colored_polygon(PackedVector2Array([p + Vector2(4 + i * 4, 1), p + Vector2(8 + i * 4, 1), p + Vector2(6 + i * 4, 8)]), BONE)
		var k := i / 4.0
		var b := (p + Vector2(4, 6 + j * 4)).lerp(p + Vector2(19, 6 + j * 16), k)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-2, 1), b + Vector2(2, 2), b + Vector2(0, -6)]), BONE)
	shape(PackedVector2Array([p + Vector2(-9, -12), p + Vector2(12, -10), p + Vector2(34, 0), p + Vector2(22, 4), p + Vector2(-9, 5)]), c)
	draw_circle(p + Vector2(12, -4), 3.2, INK); draw_circle(p + Vector2(13, -5), 1.0, Color.WHITE)
	if gore > 0.1: draw_circle(p + Vector2(20, 6), 6 * gore, BLOOD)

func _fin_tail(p: Vector2, c: Color) -> void:
	shape(PackedVector2Array([p + Vector2(4, -5), p + Vector2(-14, -4), p + Vector2(-32, -26), p + Vector2(-22, 0), p + Vector2(-29, 18), p + Vector2(-12, 5), p + Vector2(4, 5)]), c, false)
