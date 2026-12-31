class_name Level extends Node2D
# The maps: tile grids carved out of solid rock, plus the box-vs-tile physics everything uses.
const T := 48.0
const NAMES := ["The Bone Cavern", "The Drowned Mire", "The White Ridge", "The Carrion Throne",
	"The Steaming Shallows", "The Drowned Forest", "The Burning Peat",
	"The Fern Plain", "The Nesting Cliffs", "The Last Day",
	"The White Steppe", "The Tar Fields", "The Den of Long Winter",
	"The Pit", "The Larder", "The Red Weed"]
# Eras in the order you live them. Area numbers are fixed for good, because saves use them; new areas go on the end of NAMES.
const ERAS := [
	{id = "swamp", name = "The Coal Swamp", when = "310 million years ago", body = "amph", you = "a giant amphibian", areas = [4, 5, 6], end = "The rest sinks into the peat."},
	{id = "dino", name = "The Tyrant Days", when = "66 million years ago", body = "raptor", you = "a raptor", areas = [7, 8, 9], end = "The rest burns with the sky."},
	{id = "ice", name = "The Long Winter", when = "20 thousand years ago", body = "sabre", you = "a sabretooth", areas = [10, 11, 12], end = "The rest stays in the ice."},
	{id = "modern", name = "The Age of Teeth", when = "Now", body = "tiger", you = "a white tiger", areas = [0, 1, 2, 3], end = "They will drink the rest."},
	{id = "stars", name = "The War of the Worlds", when = "Tonight", body = "apex", you = "everything you have ever been", areas = [13, 14, 15], end = ""}]
# sky top, sky bottom, light, three backdrop layers, rock, ground, lit edge, grass
const PALS := [
	["0f1b27", "3a6270", "73c7d9", "315360", "213c49", "142733", "0a0e15", "1d2d38", "5f8490", "33505a"],
	["10201a", "47684a", "b9d977", "375440", "263f31", "172a22", "090f0c", "1f3326", "7d9a58", "4a6a3a"],
	["1a2436", "8fa9c4", "e4f2ff", "7389a6", "50658a", "33456a", "0e1420", "8da3bd", "f1f8ff", "b9cde0"],
	["1c0c10", "7a3530", "ff8a4d", "60282a", "431b20", "2a1016", "0f080a", "3a1a1a", "b4614a", "6e2f2a"],
	["16291f", "7f9a62", "e6e58a", "5c7a52", "42603f", "29432d", "0d130c", "2c3a1d", "93a850", "5f8038"],
	["0c2226", "3f7a70", "8fe6c4", "3a6a60", "285048", "173630", "07100f", "1c3428", "5fa07a", "3d7a4e"],
	["22100c", "a4552a", "ffb04a", "6e3820", "4a2618", "2c170f", "0d0806", "33201a", "c47a3c", "6b4a22"],
	["2c4a5c", "e0a860", "ffe0a0", "8a7a5a", "5c5c40", "38442c", "12150c", "3f4a22", "b9b04c", "6f8a34"],
	["274a66", "d9b48a", "fff0c8", "8a7f78", "635852", "443a36", "171210", "5a4636", "d8a468", "8a8a3c"],
	["2a0a0c", "d8481c", "ffb060", "7a2c1c", "4c1a14", "2c100e", "0e0706", "3a1c14", "e0683a", "5c3a1c"],
	["22344e", "b9cfe0", "ffffff", "8ba3bc", "647d98", "43597a", "101826", "a9bfd6", "ffffff", "c9dbea"],
	["2c2a30", "b98f5c", "ffd9a0", "7d6a56", "57493e", "3a312c", "120e0c", "54463a", "d6b88c", "8f8a5c"],
	["0c1630", "5c7fb0", "bfe4ff", "4a638c", "33476c", "20304e", "080d1a", "7f98b8", "e8f4ff", "a8c4de"],
	["0a1418", "2c5a44", "8cff8a", "28483c", "1c342e", "122420", "080d0e", "2e383c", "aebcc2", "c23a34"],
	["140c10", "5a2c2c", "ff9a6a", "4a2828", "341c20", "221318", "0c0809", "38302e", "c79a4a", "d8402e"],
	["1c0a12", "c0503a", "ffc890", "7a3034", "501f28", "30121a", "10070a", "3c2226", "e0785a", "d02a30"]]
var W := 142
var H := 40
var idx := 0
var g := PackedByteArray()  # 0 air, 1 rock, 2 one-way ledge, 3 spikes, 4 water, 5 rotten wood (rock until slammed), 6 ice wall (rock until roared at), 7 tar
var pal: Array = PALS[0]
var spawns: Array = []       # [kind, tile x, tile y of the floor, optional "elite"]
var dens: Array[Vector2] = []
var shrine = null            # where a move is learned, or null
var gift := "dash"           # which move: dash (pounce), slam, roar, deflect or twice
var lifts: Array[Rect2] = []   # columns of light that carry you up
var sky := false             # burning rocks fall here
var chase := 0.0             # past here, once the guardian is dead, fire follows you
var vents: Array = []        # [tile x, floor y, true if it only burns once the guardian is furious]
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
	load_area(ERAS[0].areas[0])

static func era_of(i: int) -> int:
	for e in ERAS.size(): if i in ERAS[e].areas: return e
	return 0

static func era_id(i: int) -> String:
	return ERAS[era_of(i)].id

# The area after or before this one in the same era, or -1.
static func beside(i: int, d: int) -> int:
	var a: Array = ERAS[era_of(i)].areas
	var k: int = a.find(i) + d
	return a[k] if k >= 0 and k < a.size() else -1

func load_area(i: int) -> void:
	idx = i
	pal = PALS[i].map(func(c): return Color(c))
	g.resize(W * H)
	g.fill(1)
	spawns = []; dens = []; shrine = null; signs = []; hearts = []; icicles = []; gates = []; vents = []; gift = "dash"; lifts = []; sky = false; chase = 0
	shut = false; arena = Rect2(); exit_ = Rect2()
	[_cavern, _mire, _ridge, _throne, _shallows, _forest, _peat, _plain, _cliffs, _lastday, _steppe, _tar, _winter, _landing, _gallery, _trophies][i].call()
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
	for p in get_children(): p.queue_redraw()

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
	carve(127, 24, 9, 4)
	gates = [[99, 24, 27], [128, 24, 27]]
	arena = tiles(103, 17, 24, 11)
	exit_ = tiles(132, 24, 4, 4); back_in = at(130, 28)
	spawns = [["leopard", 15, 28], ["komodo", 30, 28], ["eagle", 37, 19], ["lion", 45, 28], ["leopard", 60, 13], ["lion", 70, 13, "elite"],
		["croc", 78, 28], ["wolf", 86, 28], ["wolf", 89, 28], ["bear", 121, 28]]
	signs = [[at(94, 23), "Something breathes behind the door", "Something breathes behind the door"], [at(131, 23), "The light was not there before", "The light was not there before"]]

# --- the Coal Swamp ---

func _shallows() -> void:
	carve(2, 19, 22, 9); put(14, 26, 3, 2, 1)
	carve(24, 16, 22, 12); put(27, 28, 9, 5, 4); put(30, 25, 3, 1, 2)
	carve(46, 16, 20, 12); put(50, 22, 12, 3, 1)   # a fallen trunk: go over or through
	carve(66, 6, 8, 22); put(66, 25, 3, 1, 2); put(71, 22, 3, 1, 2); put(66, 19, 3, 1, 2); put(71, 16, 3, 1, 2)
	carve(74, 6, 25, 8)                             # slam shrine
	carve(95, 14, 4, 6); put(95, 14, 4, 1, 5)       # the only way on is through the rotten floor
	carve(83, 20, 31, 8)
	carve(84, 28, 4, 4); put(84, 28, 4, 1, 5)       # hidden heart under more of it
	carve(114, 24, 14, 4)
	dens = [at(6, 28), at(110, 28)]
	shrine = at(88, 14); gift = "slam"
	hearts = [at(85, 32)]
	exit_ = tiles(125, 24, 3, 4); back_in = at(122, 28)
	spawns = [["scorp", 21, 28], ["fly", 41, 22], ["scorp", 48, 28], ["scorp", 57, 28], ["fly", 60, 19],
		["scorp", 79, 14], ["pede", 105, 28], ["fly", 100, 24], ["scorp", 90, 28]]
	signs = [[at(9, 24), "Slide left thumb to run", "A / D to run", "Left stick to run"],
		[at(15, 22), "JUMP. Hold for height", "Space to jump. Hold for height", "A to jump. Hold for height"],
		[at(21, 23), "CLAW. Aim with the stick", "J or click to claw. W / S to aim up or down", "X to claw. Aim with the stick"],
		[at(31, 22), "You breathe water as well as air", "You breathe water as well as air"],
		[at(70, 27), "Jump off walls to climb", "Jump off walls to climb"],
		[at(97, 11), "Rotten wood. Leap, then SLAM", "Rotten wood. Leap, then SLAM"],
		[at(107, 23), "Claws skid off its plates. Slam it", "Claws skid off its plates. Slam it"]]

func _forest() -> void:
	carve(0, 24, 2, 4); carve(2, 18, 18, 10)
	carve(20, 9, 40, 19); put(20, 28, 40, 7, 4); put(30, 27, 3, 8, 1); put(44, 27, 3, 8, 1)   # lagoon and two stumps
	put(36, 24, 4, 1, 2); put(41, 21, 3, 1, 2); put(36, 18, 3, 1, 2); put(31, 15, 3, 1, 2); put(24, 13, 5, 2, 1); put(51, 24, 4, 1, 2)
	carve(60, 16, 26, 12); put(82, 28, 4, 1, 5)
	carve(80, 29, 28, 8); put(80, 34, 2, 1, 2); put(80, 31, 2, 1, 2)
	carve(108, 14, 8, 23); put(108, 34, 3, 1, 2); put(113, 31, 3, 1, 2); put(108, 28, 3, 1, 2); put(113, 25, 3, 1, 2); put(108, 22, 3, 1, 2); put(113, 19, 3, 1, 2)
	carve(116, 11, 14, 8)
	dens = [at(6, 28), at(63, 28), at(104, 37)]
	hearts = [at(26, 13)]
	exit_ = tiles(127, 15, 3, 4); back_in = at(124, 19)
	vents = [[70, 28], [78, 28], [89, 37], [98, 37]]
	spawns = [["scorp", 16, 28], ["gulper", 38, 33], ["fly", 40, 14], ["gulper", 53, 33], ["fly", 54, 20], ["scorp", 67, 28], ["scorp", 74, 28],
		["pede", 94, 37], ["fly", 101, 32], ["scorp", 119, 19, "elite"]]
	signs = [[at(17, 23), "Things swim here with wider mouths than yours", "Things swim here with wider mouths than yours"],
		[at(68, 23), "The peat breathes fire. Wait for it", "The peat breathes fire. Wait for it"]]

func _peat() -> void:
	carve(0, 24, 2, 4); carve(2, 20, 16, 8)
	carve(18, 14, 30, 14); put(32, 25, 4, 1, 2); put(38, 22, 4, 1, 2)
	carve(22, 28, 8, 5); put(22, 28, 2, 1, 1); put(27, 28, 3, 1, 1); put(24, 28, 3, 1, 5); put(22, 31, 2, 1, 2)
	carve(48, 8, 8, 20); put(48, 25, 3, 1, 2); put(53, 22, 3, 1, 2); put(48, 19, 3, 1, 2); put(53, 16, 3, 1, 2)
	carve(56, 7, 22, 7); carve(78, 7, 6, 21); carve(84, 20, 12, 8)
	carve(96, 24, 3, 4); carve(99, 15, 24, 13); carve(123, 24, 9, 4)
	dens = [at(6, 28), at(90, 28)]
	hearts = [at(28, 33)]
	gates = [[97, 24, 27], [124, 24, 27]]
	arena = tiles(101, 15, 21, 13)
	exit_ = tiles(128, 24, 4, 4); back_in = at(126, 28)
	vents = [[20, 28], [34, 28], [43, 28], [61, 14], [69, 14], [81, 28], [104, 28, true], [111, 28, true], [118, 28, true]]
	spawns = [["pede", 38, 28], ["fly", 30, 20], ["scorp", 46, 28], ["fly", 43, 17], ["scorp", 65, 14], ["fly", 71, 9], ["pede", 74, 14, "elite"],
		["scorp", 86, 28], ["queen", 117, 28]]
	signs = [[at(25, 23), "Hollow underfoot", "Hollow underfoot"], [at(91, 23), "The ground clicks", "The ground clicks"],
		[at(127, 23), "Lie down in the peat", "Lie down in the peat"]]

# --- the Tyrant Days ---

func _plain() -> void:
	carve(2, 16, 30, 12); put(15, 26, 4, 2, 1)
	carve(32, 12, 28, 16); put(37, 25, 4, 1, 2); put(43, 22, 4, 1, 2); put(49, 19, 4, 1, 2); put(55, 16, 5, 1, 2)
	carve(60, 9, 16, 7)                          # pounce shrine
	carve(60, 19, 30, 9); carve(68, 28, 8, 5); put(68, 32, 8, 1, 3)
	carve(90, 13, 22, 15); put(94, 25, 4, 1, 2); put(100, 22, 4, 1, 2); put(94, 19, 4, 1, 2)
	carve(84, 13, 6, 4)                          # a ledge with a heart
	carve(112, 24, 18, 4)
	dens = [at(6, 28), at(116, 28)]
	shrine = at(72, 16); gift = "dash"
	hearts = [at(85, 17)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	spawns = [["rap", 23, 28], ["rap", 27, 28], ["ptero", 45, 17], ["carno", 53, 28], ["rap", 65, 16], ["rap", 82, 28], ["rap", 87, 28],
		["ptero", 97, 17], ["carno", 106, 28]]
	signs = [[at(24, 22), "They hunt in pairs", "They hunt in pairs"], [at(64, 23), "Too wide to jump. Climb first", "Too wide to jump. Climb first"]]

func _cliffs() -> void:
	carve(0, 24, 2, 4); carve(2, 18, 18, 10)
	carve(20, 12, 20, 16); put(20, 28, 16, 7, 4); put(26, 25, 3, 1, 2)
	put(36, 31, 9, 3, 4)                         # flooded cave with a heart
	carve(40, 3, 8, 25); put(40, 25, 3, 1, 2); put(45, 22, 3, 1, 2); put(40, 19, 3, 1, 2); put(45, 16, 3, 1, 2); put(40, 13, 3, 1, 2)
	carve(48, 3, 30, 7); carve(65, 10, 7, 5); put(65, 14, 7, 1, 3)
	carve(78, 3, 7, 25); carve(85, 19, 14, 9)
	carve(99, 13, 24, 15); put(103, 25, 4, 1, 2); put(110, 22, 4, 1, 2)
	carve(123, 24, 7, 4)
	dens = [at(6, 28), at(51, 10), at(90, 28)]
	hearts = [at(43, 34)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	vents = [[95, 28], [107, 28]]
	spawns = [["rap", 16, 28], ["mosa", 28, 34], ["ptero", 32, 17], ["rap", 58, 10], ["rap", 62, 10], ["ptero", 70, 5], ["carno", 75, 10],
		["ptero", 105, 17], ["rap", 103, 28], ["carno", 115, 28, "elite"]]
	signs = [[at(18, 22), "Bigger than the last thing that swam here", "Bigger than the last thing that swam here"]]

func _lastday() -> void:
	sky = true
	carve(0, 24, 2, 4); carve(2, 16, 20, 12); carve(22, 12, 30, 16); put(38, 25, 4, 1, 2)
	carve(31, 29, 5, 3); put(31, 28, 5, 1, 5)
	carve(52, 18, 10, 10); carve(62, 24, 3, 4); carve(65, 13, 26, 15); carve(91, 24, 3, 4)
	carve(94, 15, 44, 13); put(101, 26, 3, 2, 1); carve(108, 28, 3, 4); put(108, 31, 3, 1, 3); put(117, 26, 3, 2, 1); carve(126, 28, 3, 4); put(126, 31, 3, 1, 3)
	dens = [at(6, 28), at(56, 28)]
	hearts = [at(33, 32)]
	gates = [[63, 24, 27], [92, 24, 27]]
	arena = tiles(67, 13, 23, 15)
	exit_ = tiles(134, 24, 4, 4); back_in = at(131, 28)
	chase = 97 * T
	vents = [[26, 28], [46, 28]]
	spawns = [["rap", 17, 28], ["rap", 24, 28], ["ptero", 35, 17], ["carno", 43, 28], ["rap", 49, 28], ["rap", 51, 28], ["rex", 84, 28]]
	signs = [[at(11, 22), "The sky is falling. Keep moving", "The sky is falling. Keep moving"], [at(57, 23), "The ground shakes in time", "The ground shakes in time"],
		[at(95, 23), "RUN", "RUN"]]

# --- the Long Winter ---

func _steppe() -> void:
	carve(2, 17, 28, 11)
	carve(30, 11, 26, 17); put(34, 25, 4, 1, 2); put(40, 22, 4, 1, 2); put(46, 19, 4, 1, 2); put(51, 16, 5, 1, 2)
	carve(56, 9, 18, 7)                          # roar shrine
	carve(56, 20, 20, 8); put(72, 20, 2, 8, 6)   # the way on is frozen shut
	carve(76, 13, 24, 15); put(84, 25, 4, 1, 2); put(89, 22, 4, 1, 2); put(94, 19, 4, 1, 2)
	carve(100, 15, 6, 4); put(100, 15, 1, 4, 6)
	carve(100, 24, 30, 4)
	dens = [at(6, 28), at(78, 28)]
	shrine = at(70, 16); gift = "roar"
	hearts = [at(104, 19)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	icicles = [[13, 17], [20, 17], [60, 20], [66, 20]]
	spawns = [["dire", 21, 28], ["dire", 26, 28], ["tera", 42, 16], ["smilo", 48, 28], ["dire", 62, 16], ["dire", 88, 28], ["tera", 91, 16],
		["smilo", 95, 28], ["dire", 110, 28], ["dire", 115, 28]]
	signs = [[at(24, 22), "The pack is bigger now", "The pack is bigger now"], [at(67, 23), "Frozen shut. Something loud might do it", "Frozen shut. Something loud might do it"]]

func _tar() -> void:
	carve(0, 24, 2, 4); carve(2, 18, 16, 10)
	carve(18, 13, 34, 15); put(22, 28, 5, 3, 7); put(32, 28, 7, 3, 7); put(34, 25, 3, 1, 2); put(44, 28, 5, 3, 7)
	carve(52, 6, 8, 22); put(52, 25, 3, 1, 2); put(57, 22, 3, 1, 2); put(52, 19, 3, 1, 2); put(57, 16, 3, 1, 2)
	carve(60, 6, 26, 8); put(74, 6, 2, 8, 6)
	carve(86, 6, 7, 22); carve(93, 19, 20, 9); put(86, 28, 14, 7, 4); put(77, 31, 9, 3, 4)
	carve(113, 14, 10, 14); carve(123, 24, 7, 4)
	dens = [at(6, 28), at(62, 14), at(104, 28)]
	hearts = [at(79, 34)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	icicles = [[68, 6], [82, 6], [97, 19], [116, 14]]
	spawns = [["dire", 14, 28], ["dire", 29, 28], ["tera", 36, 18], ["smilo", 41, 28], ["dire", 50, 28], ["dire", 69, 14], ["smilo", 81, 14],
		["seal", 93, 33], ["tera", 108, 22], ["smilo", 118, 28, "elite"]]
	signs = [[at(20, 22), "Tar. Jump before it has you", "Tar. Jump before it has you"]]

func _winter() -> void:
	carve(0, 24, 2, 4); carve(2, 20, 14, 8)
	carve(16, 11, 34, 17); put(25, 28, 6, 3, 7); put(18, 25, 3, 1, 2); put(22, 22, 3, 1, 2); put(17, 19, 3, 1, 2); put(38, 25, 4, 1, 2)
	carve(9, 13, 7, 4); put(15, 13, 1, 4, 6)
	carve(50, 19, 12, 9); carve(62, 24, 3, 4); carve(65, 13, 26, 15); carve(91, 24, 11, 4)
	dens = [at(6, 28), at(56, 28)]
	hearts = [at(11, 17)]
	gates = [[63, 24, 27], [92, 24, 27]]
	arena = tiles(67, 13, 23, 15)
	exit_ = tiles(98, 24, 4, 4); back_in = at(95, 28)
	icicles = [[21, 11], [28, 11], [34, 11], [40, 11], [46, 11], [53, 19]]
	spawns = [["dire", 13, 28], ["dire", 23, 28], ["tera", 30, 17], ["dire", 35, 28], ["smilo", 42, 28], ["tera", 45, 18], ["dire", 48, 28], ["shortface", 84, 28]]
	signs = [[at(57, 23), "Taller than the door", "Taller than the door"]]

# --- the war ---

func _landing() -> void:
	carve(2, 14, 26, 14); carve(28, 8, 24, 20); put(37, 16, 12, 1, 1); lifts = [tiles(31, 10, 3, 18), tiles(86, 9, 3, 19)]
	carve(52, 19, 30, 9); carve(57, 28, 11, 5); put(57, 32, 11, 1, 3)
	carve(82, 9, 26, 19); put(92, 14, 6, 1, 1)
	carve(108, 24, 22, 4)
	dens = [at(6, 28), at(79, 28)]
	shrine = at(46, 16); gift = "twice"
	hearts = [at(96, 14)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	vents = [[72, 28], [112, 28]]
	spawns = [["wolf", 17, 28, "glass"], ["flyer", 23, 21], ["handler", 42, 28], ["flyer", 40, 12], ["rap", 75, 28, "glass"], ["flyer", 92, 20],
		["selenite", 100, 28], ["scorp", 116, 28, "glass"], ["handler", 120, 28]]
	signs = [[at(17, 22), "They keep us for the blood. This one got out", "They keep us for the blood. This one got out"], [at(32, 23), "Step into the light", "Step into the light"],
		[at(98, 22), "Its shell turns claws. Get behind it", "Its shell turns claws. Get behind it"]]

func _gallery() -> void:
	carve(0, 24, 2, 4); carve(2, 18, 14, 10); carve(16, 13, 26, 15)
	carve(42, 3, 6, 25); carve(48, 3, 36, 8); carve(84, 3, 6, 25)
	carve(90, 19, 10, 9); carve(100, 9, 20, 19); put(109, 15, 9, 1, 1); carve(120, 24, 10, 4)
	lifts = [tiles(43, 5, 3, 23), tiles(103, 10, 3, 18)]
	dens = [at(6, 28), at(51, 11), at(94, 28)]
	hearts = [at(116, 15)]
	exit_ = tiles(127, 24, 3, 4); back_in = at(124, 28)
	vents = [[21, 28], [30, 28], [38, 28], [61, 11], [72, 11], [109, 28]]
	spawns = [["handler", 26, 28], ["flyer", 34, 19], ["dire", 35, 28, "glass"], ["smilo", 57, 11, "glass"], ["selenite", 67, 11], ["flyer", 78, 6],
		["pede", 81, 11, "glass"], ["flyer", 108, 19], ["carno", 114, 28, "glass"], ["handler", 118, 28]]
	signs = [[at(8, 22), "Every age, kept fresh", "Every age, kept fresh"]]

func _trophies() -> void:
	carve(0, 24, 2, 4); carve(2, 18, 26, 10); carve(28, 8, 14, 20); put(36, 14, 6, 1, 1); lifts = [tiles(30, 9, 3, 19)]
	carve(42, 19, 12, 9); carve(54, 24, 3, 4); carve(57, 9, 34, 19)
	dens = [at(6, 28), at(48, 28)]
	hearts = [at(40, 14)]
	gates = [[55, 24, 27]]
	arena = tiles(59, 9, 31, 19)
	vents = [[14, 28], [63, 28, true], [74, 28, true], [85, 28, true]]
	spawns = [["flyer", 12, 22], ["leopard", 18, 28, "glass"], ["selenite", 24, 28], ["handler", 38, 28], ["flyer", 37, 20], ["tripod", 80, 28]]
	signs = [[at(49, 23), "Ulla, ulla, ulla, ulla", "Ulla, ulla, ulla, ulla"]]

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
	var t := g[y * W + x]
	return 1 if t == 5 or t == 6 else t

func rotten(x: int, y: int, what := 5) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H and g[y * W + x] == what

# Smashes a patch of rotten wood, or of ice wall if what is 6. It grows back when the area is loaded again.
func smash(x: int, y: int, what := 5) -> Array:
	var gone: Array = []
	var todo := [Vector2i(x, y)]
	while todo.size() > 0:
		var c: Vector2i = todo.pop_back()
		if not rotten(c.x, c.y, what): continue
		g[c.y * W + c.x] = 0
		gone.append(Vector2(c.x + 0.5, c.y + 0.5) * T)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: todo.append(c + d)
	for p in get_children() if gone.size() > 0 else []:
		if gone.any(func(q): return Rect2(Vector2(p.from) * T, Vector2(PART) * T).grow(T).has_point(q)): p.queue_redraw()
	return gone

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

func tarry(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor(p.y / T))) == 7

func icy() -> bool:
	return idx in [2, 10, 12]

func wet(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor(p.y / T))) == 4

func spiked(p: Vector2) -> bool:
	return tile(int(floor(p.x / T)), int(floor((p.y - 4) / T))) == 3

func _draw() -> void:
	var rock: Color = pal[6]
	for r in [Rect2(-2000, -2000, W * T + 4000, 2001), Rect2(-2000, H * T - 1, W * T + 4000, 2000), Rect2(-2000, -10, 2001, H * T + 20), Rect2(W * T - 1, -10, 2000, H * T + 20)]: draw_rect(r, rock)
	for y in H:
		var run := -1
		for x in W + 1:
			var s := x < W and g[y * W + x] == 1
			if s and run < 0: run = x
			if not s and run >= 0:
				draw_rect(Rect2(run * T, y * T, (x - run) * T, T + 1), rock)
				run = -1

# Everything on top of the bare rock is drawn in sections, so that only the ones on screen cost anything.
const PART := Vector2i(12, 10)
class Part extends Node2D:
	var from: Vector2i
	func _draw() -> void:
		get_parent().dress(self, from)

func _ready() -> void:
	for y in range(0, H, PART.y): for x in range(0, W, PART.x):
		var p := Part.new(); p.from = Vector2i(x, y); add_child(p)

func dress(on: Node2D, from: Vector2i) -> void:
	var rock: Color = pal[6]
	var rng := RandomNumberGenerator.new()
	var era := era_id(idx)
	for y in range(from.y, mini(H, from.y + PART.y)):
		for x in range(from.x, mini(W, from.x + PART.x)):
			var t := g[y * W + x]
			if t == 0 or t == 4: continue
			rng.seed = hash(Vector3i(x, y, idx))   # each tile keeps its look when a neighbour is smashed
			var o := Vector2(x, y) * T
			if t == 1:
				if era == "stars":   # riveted plates and strips of light
					if (x + y) % 3 == 0: on.draw_rect(Rect2(o + Vector2(4, 4), Vector2(T - 8, T - 8)), Color(pal[7], 0.35), false, 2)
					if y > 0 and g[(y - 1) * W + x] not in [1, 5]:
						on.draw_rect(Rect2(o, Vector2(T + 1, 12)), pal[7]); on.draw_line(o, o + Vector2(T, 0), pal[8], 4.0)
						for i in 3: on.draw_circle(o + Vector2(8 + i * 16, 7), 2, pal[0])
						if rng.randf() < [0.2, 0.45, 0.95][idx - 13]: _weed(on, o + Vector2(rng.randf() * T, 2), rng)
					if y < H - 1 and g[(y + 1) * W + x] != 1: on.draw_rect(Rect2(o + Vector2(0, T - 7), Vector2(T + 1, 7)), pal[7])
				elif y > 0 and g[(y - 1) * W + x] not in [1, 7]:  # lit ground lip with grass and bones
					var pts := PackedVector2Array([o + Vector2(0, 14)])
					for i in 7: pts.append(o + Vector2(i * 8, rng.randf_range(-5, 2) if i % 6 else 0.0))
					pts.append(o + Vector2(T, 14))
					on.draw_colored_polygon(pts, pal[7])
					on.draw_polyline(pts.slice(1, 8), pal[8], 2.5, true)
					for i in rng.randi_range(1, 4):
						var b := o + Vector2(rng.randf() * T, 1)
						on.draw_line(b, b + Vector2(rng.randf_range(-7, 7), -rng.randf_range(6, 17)), pal[9], 2.0, true)
					if era in ["swamp", "dino"]: _fern(on, o + Vector2(rng.randf() * T, 2), rng.randf(), rng.randf_range(-0.3, 0.3))
					elif rng.randf() < 0.07: _skull(on, o + Vector2(24, -7), rng.randf_range(-0.4, 0.4))
					if idx == 2 or idx in [10, 12]: on.draw_line(o + Vector2(0, 3), o + Vector2(T, 3), Color.WHITE, 7.0, true)
				if y < H - 1 and era != "stars" and g[(y + 1) * W + x] != 1 and rng.randf() < 0.6:  # hanging rock and roots
					var a := o + Vector2(rng.randf() * 20, T - 2)
					var l := rng.randf_range(12, 60)
					on.draw_colored_polygon(PackedVector2Array([a, a + Vector2(rng.randf_range(12, 26), 0), a + Vector2(9, l)]), rock)
				for s in [-1, 1]:
					var nx: int = x + s
					if nx >= 0 and nx < W and g[y * W + nx] != 1:
						var ex := o.x + (0.0 if s < 0 else T)
						on.draw_line(Vector2(ex, o.y), Vector2(ex, o.y + T), pal[7], 2.5)
						on.draw_line(Vector2(ex, o.y + rng.randf() * T), Vector2(ex - s * rng.randf_range(8, 24), o.y + rng.randf() * T), pal[7].darkened(0.4), 3.0, true)
			elif t == 6:  # ice wall
				on.draw_rect(Rect2(o.x, o.y, T + 1, T + 1), Color("a8d8f0"))
				on.draw_line(o + Vector2(rng.randf() * T, 0), o + Vector2(rng.randf() * T, T), Color("e8f8ff"), 4.0, true)
				on.draw_line(o + Vector2(0, rng.randf() * T), o + Vector2(T, rng.randf() * T), Color("78b4d8"), 3.0, true)
				on.draw_colored_polygon(PackedVector2Array([o + Vector2(8, 6), o + Vector2(22, 10), o + Vector2(10, 26)]), Color(1, 1, 1, 0.6))
			elif t == 7:
				on.draw_rect(Rect2(o.x, o.y + (9 if g[(y - 1) * W + x] != 7 else 0), T + 1, T), Color("0b0806"))
				if g[(y - 1) * W + x] != 7: on.draw_line(o + Vector2(0, 9), o + Vector2(T, 9), Color("6b5238"), 3.0); on.draw_circle(o + Vector2(rng.randf_range(8, 40), 10), rng.randf_range(3, 7), Color("2a1f16"))
			elif t == 5:  # rotten wood
				on.draw_rect(Rect2(o.x, o.y, T + 1, T), Color("4a2f1c"))
				for i in 4: on.draw_line(o + Vector2(0, 7 + i * 11), o + Vector2(T, 5 + i * 11 + rng.randf() * 5), Color("6e4a2a") if i % 2 else Color("2a190f"), 4.0, true)
				on.draw_circle(o + Vector2(rng.randf_range(8, 40), rng.randf_range(12, 38)), rng.randf_range(4, 8), Color("150c08"))
				on.draw_line(o, o + Vector2(T, 0), Color("b98a4a"), 3.0)
				for i in 2: on.draw_circle(o + Vector2(rng.randf() * T, -2), rng.randf_range(3, 6), Color("d9b36a"))
			elif t == 2 and era == "stars":
				on.draw_rect(Rect2(o.x, o.y, T + 1, 10), Color("5a666a")); on.draw_rect(Rect2(o.x, o.y, T + 1, 3), pal[8])
			elif t == 2 and era in ["swamp", "dino"]:  # fallen scale-tree trunk
				on.draw_rect(Rect2(o.x, o.y, T + 1, 14), Color("5b4a30"))
				on.draw_rect(Rect2(o.x, o.y, T + 1, 4), Color("8fa04c"))
				for i in 4: on.draw_colored_polygon(PackedVector2Array([o + Vector2(i * 12 + 6, 5), o + Vector2(i * 12 + 11, 9), o + Vector2(i * 12 + 6, 13), o + Vector2(i * 12 + 1, 9)]), Color("3a2e1d"))
			elif t == 2:  # rib-bone ledge
				on.draw_rect(Rect2(o.x, o.y, T + 1, 9), Color("8f8c7c"))
				on.draw_rect(Rect2(o.x, o.y + 6, T + 1, 5), Color("4d4b43"))
				on.draw_line(o + Vector2(24, 10), o + Vector2(20, 26), Color("6b685c"), 6.0, true)
			elif t == 3:
				for i in 3:
					var a := o + Vector2(i * 16, T)
					on.draw_colored_polygon(PackedVector2Array([a, a + Vector2(16, 0), a + Vector2(8 + rng.randf_range(-4, 4), -T * rng.randf_range(0.6, 0.95))]), Color("a9a693"))

func _weed(on: Node2D, p: Vector2, rng: RandomNumberGenerator) -> void:   # the red weed, "cactus-like", spreading over everything
	for k in 3:
		var a := -PI / 2 + (k - 1) * 0.5 + rng.randf_range(-0.2, 0.2)
		var q := p
		for j in rng.randi_range(2, 4):
			var e := q + Vector2.from_angle(a) * rng.randf_range(8, 13)
			on.draw_line(q, e, Color(pal[9]).darkened(0.35), 8, true); on.draw_line(q, e, pal[9], 5, true); on.draw_circle(e, 4, Color(pal[9]).lightened(0.15))
			q = e; a += rng.randf_range(-0.5, 0.5)

func _fern(on: Node2D, p: Vector2, k: float, lean: float) -> void:
	var c: Color = pal[9].darkened(0.35 * k)
	for i in 3:   # arching fronds with leaflets
		var a := -PI / 2 + lean + (i - 1) * 0.7
		var l := 16.0 + 24.0 * k
		var q := p
		for j in 5:
			var n := q + Vector2.from_angle(a) * l / 5
			on.draw_line(q, n, c, 2.5, true)
			for s in [-1, 1]: on.draw_line(n, n + Vector2.from_angle(a + s * 1.1) * (9 - j * 1.4) * (0.6 + k * 0.6), c, 2.0, true)
			q = n; a += (i - 1) * 0.22

func _skull(on: Node2D, p: Vector2, r: float) -> void:
	on.draw_set_transform(p, r)
	on.draw_circle(Vector2.ZERO, 10, Color("a9a693"))
	on.draw_rect(Rect2(2, -2, 17, 8), Color("a9a693"))
	on.draw_circle(Vector2(4, -2), 3, Color("0a0e15"))
	for i in 3: on.draw_line(Vector2(7 + i * 4, 6), Vector2(7 + i * 4, 10), Color("a9a693"), 2.0)
	on.draw_set_transform(Vector2.ZERO)
