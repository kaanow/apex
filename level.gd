class_name Level extends Node2D
# The map: a tile grid carved out of solid rock, plus the box-vs-tile physics everything uses.
const T := 48.0
const W := 142
const H := 40
var g := PackedByteArray()  # 0 air, 1 rock, 2 one-way ledge, 3 spikes
var gate_shut := false
const GATE_X := 110
var spawns: Array = []       # [kind, tile x, tile y of the floor]
var dens: Array[Vector2] = []
var shrine := Vector2.ZERO
var signs: Array = []        # [pos, touch text, keyboard text]

func _init() -> void:
	g.resize(W * H)
	g.fill(1)
	# Den and first steps
	carve(2, 20, 23, 8); put(14, 26, 3, 2, 1); put(20, 25, 3, 3, 1)
	# Wolf run
	carve(25, 18, 26, 10); put(36, 25, 4, 1, 2); put(42, 22, 4, 1, 2)
	# Shaft up
	carve(51, 6, 8, 22)
	put(51, 25, 3, 1, 2); put(56, 22, 3, 1, 2); put(51, 19, 3, 1, 2); put(56, 16, 3, 1, 2); put(51, 13, 3, 1, 1)
	# Pounce shrine, guarded
	carve(32, 6, 19, 7)
	# Spike pit: needs the pounce
	carve(59, 19, 26, 9); carve(65, 28, 7, 5); put(65, 32, 7, 1, 3)
	# Lion's gallery
	carve(85, 15, 24, 13); put(89, 25, 4, 1, 2); put(95, 22, 5, 1, 2); put(98, 26, 3, 2, 1)
	# Boss arena
	carve(109, 24, 3, 4); carve(112, 17, 26, 11)
	dens = [at(6, 28), at(79, 28)]
	shrine = at(35, 13)
	spawns = [["wolf", 33, 28], ["eagle", 43, 20], ["wolf", 47, 28], ["croc", 41, 13], ["wolf", 62, 28],
		["wolf", 88, 28], ["eagle", 93, 19], ["croc", 95, 28], ["lion", 105, 28], ["bear", 132, 28]]
	signs = [[at(9, 24), "Slide left thumb to run", "A / D to run"],
		[at(15, 22), "JUMP. Hold for height", "Space to jump. Hold for height"],
		[at(29, 23), "CLAW. Aim with the stick", "J to claw. W / S to aim up or down"],
		[at(55, 26), "Jump off walls to climb", "Jump off walls to climb"],
		[at(62, 23), "Too wide to jump. Climb first", "Too wide to jump. Climb first"]]

static func at(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * T, y * T)

func put(x: int, y: int, w: int, h: int, v: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			g[j * W + i] = v

func carve(x: int, y: int, w: int, h: int) -> void:
	put(x, y, w, h, 0)

func tile(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H: return 1
	if gate_shut and x == GATE_X: return 1
	return g[y * W + x]

func solid(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor(p.y / T))) == 1

# Moves a box whose origin is the middle of its feet. o needs position, vel, hw, hh, floor_, wall, drop.
func slide(o, dt: float) -> void:
	o.wall = 0
	var p: Vector2 = o.position
	p.x += o.vel.x * dt
	var s := 1 if o.vel.x > 0 else -1
	if o.vel.x != 0:
		var tx := int(floor((p.x + s * o.hw) / T))
		for ty in range(int(floor((p.y - o.hh + 2) / T)), int(floor((p.y - 2) / T)) + 1):
			if tile(tx, ty) == 1:
				p.x = (tx * T - o.hw - 0.01) if s > 0 else ((tx + 1) * T + o.hw + 0.01)
				o.wall = s
				o.vel.x = 0
				break
	var was := p.y
	p.y += o.vel.y * dt
	o.floor_ = false
	var x0 := int(floor((p.x - o.hw + 1) / T))
	var x1 := int(floor((p.x + o.hw - 1) / T))
	if o.vel.y >= 0:
		var ty := int(floor(p.y / T))
		for tx in range(x0, x1 + 1):
			var t := tile(tx, ty)
			if t == 1 or (t == 2 and was <= ty * T + 0.5 and not o.drop):
				p.y = ty * T
				o.vel.y = 0
				o.floor_ = true
				break
	else:
		var ty := int(floor((p.y - o.hh) / T))
		for tx in range(x0, x1 + 1):
			if tile(tx, ty) == 1:
				p.y = (ty + 1) * T + o.hh + 0.01
				o.vel.y = 0
				break
	o.position = p

func spiked(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor((p.y - 4) / T))) == 3

func _draw() -> void:
	var rock := Color("0a0e15")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for r in [Rect2(-2000, -2000, W * T + 4000, 2001), Rect2(-2000, H * T - 1, W * T + 4000, 2000), Rect2(-2000, -10, 2001, H * T + 20), Rect2(W * T - 1, -10, 2000, H * T + 20)]: draw_rect(r, rock)
	for y in H:
		var run := -1
		for x in W + 1:
			var s := x < W and g[y * W + x] == 1
			if s and run < 0: run = x
			if not s and run >= 0:
				draw_rect(Rect2(run * T, y * T, (x - run) * T, T + 1), rock)
				run = -1
	for y in H:
		for x in W:
			var t := g[y * W + x]
			var o := Vector2(x, y) * T
			if t == 1:
				if y > 0 and g[(y - 1) * W + x] != 1:  # lit ground lip with grass and bones
					var pts := PackedVector2Array([o + Vector2(0, 14)])
					for i in 7: pts.append(o + Vector2(i * 8, rng.randf_range(-5, 2) if i % 6 else 0.0))
					pts.append(o + Vector2(T, 14))
					draw_colored_polygon(pts, Color("1d2d38"))
					draw_polyline(pts.slice(1, 8), Color("5f8490"), 2.5, true)
					for i in rng.randi_range(1, 4):
						var b := o + Vector2(rng.randf() * T, 1)
						draw_line(b, b + Vector2(rng.randf_range(-7, 7), -rng.randf_range(6, 17)), Color("33505a"), 2.0, true)
					if rng.randf() < 0.07: _skull(o + Vector2(24, -7), rng.randf_range(-0.4, 0.4))
				if y < H - 1 and g[(y + 1) * W + x] != 1 and rng.randf() < 0.6:  # hanging rock and roots
					var a := o + Vector2(rng.randf() * 20, T - 2)
					var l := rng.randf_range(12, 60)
					draw_colored_polygon(PackedVector2Array([a, a + Vector2(rng.randf_range(12, 26), 0), a + Vector2(9, l)]), rock)
				for s in [-1, 1]:
					var nx: int = x + s
					if nx >= 0 and nx < W and g[y * W + nx] != 1:
						var ex := o.x + (0.0 if s < 0 else T)
						draw_line(Vector2(ex, o.y), Vector2(ex, o.y + T), Color("2a404b"), 2.5)
						draw_line(Vector2(ex, o.y + rng.randf() * T), Vector2(ex - s * rng.randf_range(8, 24), o.y + rng.randf() * T), Color("16222c"), 3.0, true)
			elif t == 2:  # rib-bone ledge
				draw_rect(Rect2(o.x, o.y, T + 1, 9), Color("8f8c7c"))
				draw_rect(Rect2(o.x, o.y + 6, T + 1, 5), Color("4d4b43"))
				draw_line(o + Vector2(24, 10), o + Vector2(20, 26), Color("6b685c"), 6.0, true)
			elif t == 3:
				for i in 3:
					var a := o + Vector2(i * 16, T)
					draw_colored_polygon(PackedVector2Array([a, a + Vector2(16, 0), a + Vector2(8 + rng.randf_range(-4, 4), -T * rng.randf_range(0.6, 0.95))]), Color("a9a693"))

func _skull(p: Vector2, r: float) -> void:
	draw_set_transform(p, r)
	draw_circle(Vector2.ZERO, 10, Color("a9a693"))
	draw_rect(Rect2(2, -2, 17, 8), Color("a9a693"))
	draw_circle(Vector2(4, -2), 3, Color("0a0e15"))
	for i in 3: draw_line(Vector2(7 + i * 4, 6), Vector2(7 + i * 4, 10), Color("a9a693"), 2.0)
	draw_set_transform(Vector2.ZERO)
