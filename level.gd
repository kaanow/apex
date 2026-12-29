class_name Level extends Node2D
# The maps: tile grids carved out of solid rock, plus the box-vs-tile physics everything uses.
const T := 48.0
const NAMES := ["The Bone Cavern", "The Drowned Mire", "The White Ridge", "The Carrion Throne"]
# sky top, sky bottom, light, three backdrop layers, rock, ground, lit edge, grass
const PALS := [
	["0f1b27", "3a6270", "73c7d9", "315360", "213c49", "142733", "0a0e15", "1d2d38", "5f8490", "33505a"],
	["10201a", "47684a", "b9d977", "375440", "263f31", "172a22", "090f0c", "1f3326", "7d9a58", "4a6a3a"],
	["1a2436", "8fa9c4", "e4f2ff", "7389a6", "50658a", "33456a", "0e1420", "8da3bd", "f1f8ff", "b9cde0"],
	["1c0c10", "7a3530", "ff8a4d", "60282a", "431b20", "2a1016", "0f080a", "3a1a1a", "b4614a", "6e2f2a"]]
var W := 142
var H := 40
var idx := 0
var g := PackedByteArray()  # 0 air, 1 rock, 2 one-way ledge, 3 spikes, 4 water
var pal: Array = PALS[0]
var spawns: Array = []       # [kind, tile x, tile y of the floor, optional "elite"]
var dens: Array[Vector2] = []
var shrine = null            # where the pounce is learned, or null
var signs: Array = []        # [pos, touch text, keyboard text, optional controller text]
var hearts: Array[Vector2] = []
var icicles: Array = []      # tile x, y of the ceiling, each falls once per visit
var gates: Array = []        # [tile x, top, bottom], solid while shut
var shut := false
var arena := Rect2()         # stepping in here wakes the guardian
var exit_ := Rect2()         # leads to the next area
var runs: Array = []         # water, as [x, y, width, is surface]
var back_in := Vector2.ZERO  # where you stand when coming back from it

func _init() -> void:
	load_area(0)

func load_area(i: int) -> void:
	idx = i
	pal = PALS[i].map(func(c): return Color(c))
	g.resize(W * H)
	g.fill(1)
	spawns = []; dens = []; shrine = null; signs = []; hearts = []; icicles = []; gates = []
	shut = false; arena = Rect2(); exit_ = Rect2()
	[_cavern, _mire, _ridge, _throne][i].call()
	runs = []
	for y in H:
		var x := 0
		while x < W:
			if g[y * W + x] == 4:
				var x0 := x
				var top: bool = tile(x, y - 1) != 4 and tile(x, y - 1) != 1
				while x < W and g[y * W + x] == 4 and (tile(x, y - 1) != 4 and tile(x, y - 1) != 1) == top: x += 1
				runs.append([x0, y, x - x0, top])
			else: x += 1
	queue_redraw()

# The open pool a shark at this tile lives in, in pixels.
func pool_at(x: int, y: int) -> Rect2:
	var y0 := y
	while tile(x, y0 - 1) == 4: y0 -= 1
	var y1 := y
	while tile(x, y1 + 1) == 4: y1 += 1
	var x0 := x
	while tile(x0 - 1, y0) == 4: x0 -= 1
	var x1 := x
	while tile(x1 + 1, y0) == 4: x1 += 1
	return tiles(x0, y0, x1 - x0 + 1, y1 - y0 + 1)

func tiles(x: int, y: int, w: int, h: int) -> Rect2:
	return Rect2(x * T, y * T, w * T, h * T)

func _cavern() -> void:
	carve(2, 20, 23, 8); put(14, 26, 3, 2, 1); put(20, 25, 3, 3, 1)
	carve(25, 18, 26, 10); put(36, 25, 4, 1, 2); put(42, 22, 4, 1, 2)
	carve(51, 6, 8, 22)          # shaft up
	put(51, 25, 3, 1, 2); put(56, 22, 3, 1, 2); put(51, 19, 3, 1, 2); put(56, 16, 3, 1, 2); put(51, 13, 3, 1, 1)
	carve(32, 6, 19, 7)          # pounce shrine, guarded
	carve(59, 8, 8, 4)           # hidden heart
	carve(59, 19, 26, 9); carve(65, 28, 7, 5); put(65, 32, 7, 1, 3)   # spike pit: needs the pounce
	carve(85, 15, 24, 13); put(89, 25, 4, 1, 2); put(95, 22, 5, 1, 2); put(98, 26, 3, 2, 1)
	carve(109, 24, 12, 4)
	dens = [at(6, 28), at(79, 28)]
	shrine = at(35, 13)
	hearts = [at(64, 12)]
	exit_ = tiles(118, 24, 3, 4); back_in = at(115, 28)
	spawns = [["wolf", 33, 28], ["eagle", 43, 20], ["wolf", 47, 28], ["croc", 41, 13], ["wolf", 62, 28],
		["wolf", 88, 28], ["eagle", 93, 19], ["croc", 95, 28], ["lion", 105, 28]]
	signs = [[at(9, 24), "Slide left thumb to run", "A / D to run", "Left stick to run"],
		[at(15, 22), "JUMP. Hold for height", "Space to jump. Hold for height", "A to jump. Hold for height"],
		[at(29, 23), "CLAW. Aim with the stick", "J or click to claw. W / S to aim up or down", "X to claw. Aim with the stick"],
		[at(55, 26), "Jump off walls to climb", "Jump off walls to climb"],
		[at(62, 23), "Too wide to jump. Climb first", "Too wide to jump. Climb first"]]

func _mire() -> void:
	carve(0, 24, 2, 4); carve(2, 16, 20, 12)
	carve(22, 16, 12, 12); put(23, 28, 9, 5, 4); put(26, 25, 3, 1, 2)
	carve(34, 14, 22, 14); put(38, 25, 4, 1, 2); put(44, 22, 4, 1, 2)
	carve(56, 16, 18, 12); put(58, 28, 14, 6, 4); put(61, 25, 3, 1, 2); put(67, 25, 3, 1, 2)
	put(50, 31, 8, 3, 4)         # flooded side cave with a heart
	carve(74, 18, 12, 10)
	carve(86, 8, 8, 20); put(86, 25, 3, 1, 2); put(91, 22, 3, 1, 2); put(86, 19, 3, 1, 2); put(91, 16, 3, 1, 1)
	carve(94, 8, 26, 8); put(101, 13, 3, 1, 2); carve(120, 12, 10, 4)
	dens = [at(6, 28), at(78, 28)]
	hearts = [at(51, 34)]
	exit_ = tiles(127, 12, 3, 4); back_in = at(124, 16)
	spawns = [["croc", 17, 28], ["shark", 27, 32], ["komodo", 40, 28], ["eagle", 46, 18], ["croc", 51, 28],
		["shark", 62, 33], ["shark", 69, 32], ["komodo", 98, 16], ["croc", 107, 16], ["komodo", 115, 16, "elite"]]
	signs = [[at(20, 23), "You can swim. So can they", "You can swim. So can they"],
		[at(49, 26), "Something glows under the rock", "Something glows under the rock"]]

func _ridge() -> void:
	carve(0, 24, 2, 4); carve(2, 20, 18, 8); put(13, 26, 4, 2, 1)
	carve(20, 10, 24, 18); put(22, 25, 4, 1, 2); put(28, 22, 4, 1, 2); put(34, 19, 4, 1, 2); put(40, 16, 4, 12, 1)
	carve(44, 8, 26, 8); carve(50, 16, 6, 6); put(50, 21, 6, 1, 3); carve(60, 16, 6, 6); put(60, 21, 6, 1, 3)
	carve(70, 8, 8, 20); carve(63, 24, 7, 4)     # long drop, with a heart tucked behind it
	carve(78, 20, 14, 8)
	carve(92, 24, 3, 4); carve(95, 15, 24, 13); carve(119, 24, 11, 4)
	dens = [at(6, 28), at(83, 28)]
	hearts = [at(64, 28)]
	gates = [[93, 24, 27], [120, 24, 27]]
	arena = tiles(97, 15, 21, 13)
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	icicles = [[30, 10], [47, 8], [53, 8], [57, 8], [63, 8], [68, 8], [87, 20]]
	spawns = [["wolf", 18, 28], ["leopard", 27, 28], ["wolf", 36, 28], ["eagle", 33, 15], ["leopard", 47, 16], ["eagle", 58, 11],
		["leopard", 68, 16], ["wolf", 74, 28], ["polar", 113, 28]]
	signs = [[at(27, 26), "Mind the ice. It lets go", "Mind the ice. It lets go"]]

func _throne() -> void:
	carve(0, 24, 2, 4); carve(2, 20, 16, 8)
	carve(18, 14, 30, 14); carve(23, 28, 5, 4); put(23, 31, 5, 1, 3); carve(33, 28, 9, 4); put(33, 31, 9, 1, 3); put(36, 25, 3, 1, 2)
	carve(48, 6, 7, 22); carve(41, 6, 7, 4)      # climb, with a heart at the top left
	put(52, 25, 3, 1, 2); put(48, 22, 2, 1, 2); put(53, 19, 2, 1, 2); put(48, 16, 2, 1, 2); put(53, 13, 2, 1, 1); put(48, 11, 2, 1, 2)
	carve(55, 6, 20, 7)
	carve(75, 6, 6, 22); carve(81, 18, 17, 10); put(85, 25, 3, 1, 2)
	carve(98, 24, 3, 4); carve(101, 17, 26, 11)
	dens = [at(6, 28), at(94, 28)]
	hearts = [at(42, 10)]
	gates = [[99, 24, 27]]
	arena = tiles(103, 17, 24, 11)
	spawns = [["leopard", 15, 28], ["komodo", 30, 28], ["eagle", 37, 19], ["lion", 45, 28], ["leopard", 60, 13], ["lion", 70, 13, "elite"],
		["croc", 78, 28], ["wolf", 86, 28], ["wolf", 89, 28], ["bear", 121, 28]]
	signs = [[at(94, 23), "Something breathes behind the door", "Something breathes behind the door"]]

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
	if shut:
		for a in gates: if x == a[0] and y >= a[1] and y <= a[2]: return 1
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

func wet(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor(p.y / T))) == 4

func spiked(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor((p.y - 4) / T))) == 3

func _draw() -> void:
	var rock: Color = pal[6]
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
					draw_colored_polygon(pts, pal[7])
					draw_polyline(pts.slice(1, 8), pal[8], 2.5, true)
					for i in rng.randi_range(1, 4):
						var b := o + Vector2(rng.randf() * T, 1)
						draw_line(b, b + Vector2(rng.randf_range(-7, 7), -rng.randf_range(6, 17)), pal[9], 2.0, true)
					if rng.randf() < 0.07: _skull(o + Vector2(24, -7), rng.randf_range(-0.4, 0.4))
					if idx == 2: draw_line(o + Vector2(0, 3), o + Vector2(T, 3), Color.WHITE, 7.0, true)
				if y < H - 1 and g[(y + 1) * W + x] != 1 and rng.randf() < 0.6:  # hanging rock and roots
					var a := o + Vector2(rng.randf() * 20, T - 2)
					var l := rng.randf_range(12, 60)
					draw_colored_polygon(PackedVector2Array([a, a + Vector2(rng.randf_range(12, 26), 0), a + Vector2(9, l)]), rock)
				for s in [-1, 1]:
					var nx: int = x + s
					if nx >= 0 and nx < W and g[y * W + nx] != 1:
						var ex := o.x + (0.0 if s < 0 else T)
						draw_line(Vector2(ex, o.y), Vector2(ex, o.y + T), pal[7], 2.5)
						draw_line(Vector2(ex, o.y + rng.randf() * T), Vector2(ex - s * rng.randf_range(8, 24), o.y + rng.randf() * T), pal[7].darkened(0.4), 3.0, true)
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
