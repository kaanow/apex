class_name Player extends Node2D
const RUN := 310.0
const JUMP := -770.0
const GRAV := 2050.0
var game
var vel := Vector2.ZERO
var hw := 17.0
var hh := 38.0
var floor_ := false
var wall := 0
var drop := false
var face := 1.0
var hp := 5
var max_hp := 5
var wet := false
var ice := false
var blood := 0.0          # 0..100, a heal costs 33
var can_dash := false
var can_slam := false
var can_roar := false
var can_deflect := false
var can_twice := false
var roar_cd := 0.0
var twice := false        # the second pounce in the air is still unused
var fury := 0.0           # Dire Jaws: hits do 1 more while this runs
var blade_cd := 0.0
var flaps := 0
var slam := false          # falling, claws first
var hover := 0.0
var hang := 0.0           # Condor Tail: no falling while this runs
var hangs := 0
var extra := 0            # pounces left in the air from Flying Vanes
var since := 9.0          # time since the last claw, for turning blows
var cling := 0            # the side of the wall Hundred Legs are holding, or 0
var eyes_cd := 0.0
var slow := 0.0           # everything else moves slowly while this runs
var meals := 0
var heirs: Array = []     # parts kept from earlier eras: always on, and never in worn
var coyote := 0.0
var buf := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_ok := true
var atk_cd := 0.0
var lock := 0.0
var inv := 0.0
var heal_t := 0.0
var safe := Vector2.ZERO
var struck: Array = []
var art: Beast
var owned: Array = []      # part ids, see parts.gd
var worn := {}             # slot -> part id
var air_jump := false
var hide_cd := 0.0
var shell_cd := 0.0
var combo := 0

func _init() -> void:
	art = Beast.new().setup("amph")
	add_child(art)

func knows(move: String) -> bool:
	return {"slam": can_slam, "roar": can_roar, "deflect": can_deflect, "twice": can_twice}.get(move, can_dash)

func has(id: String) -> bool:
	return id in worn.values() or id in heirs

# How many of these you have on. An heirloom and a worn part of the same kind add up.
func count(ids: Array) -> int:
	return ids.filter(has).size()

func wear(id: String) -> void:
	if id in heirs: return
	var s: String = Parts.ALL[id].slot
	if worn.get(s) == id: worn.erase(s)
	else: worn[s] = id
	dress()

# Tells the drawing what is on each slot: heirlooms first, the worn part last.
func dress() -> void:
	art.graft = {}
	for id in heirs + worn.values():
		var s: String = Parts.ALL[id].slot
		if not art.graft.has(s): art.graft[s] = []
		art.graft[s].append(id)

func box() -> Rect2:
	return Rect2(position.x - hw, position.y - hh, hw * 2, hh)

# i: x, y (-1 up, 1 down), jump, jump_p, atk_p, dash_p, heal
func step(dt: float, i: Dictionary) -> void:
	for k in ["coyote", "buf", "dash_cd", "atk_cd", "lock", "inv", "hide_cd", "shell_cd", "eyes_cd", "slow", "roar_cd", "fury", "blade_cd", "hang"]: set(k, maxf(0, get(k) - dt))
	since += dt
	if i.jump_p: buf = 0.12
	wet = game.level.wet(position - Vector2(0, 20))
	if wet or floor_ or wall != 0: twice = can_twice; flaps = 3; extra = count(["vanes"]); hangs = 3
	if wet: air_jump = true; dash_ok = true
	if floor_:
		coyote = 0.09
		dash_ok = true
		air_jump = true
		if game.level.solid(position + Vector2(-hw, 5)) and game.level.solid(position + Vector2(hw, 5)): safe = position
	var healing: bool = i.heal and floor_ and blood >= 33 and hp < max_hp and dash_t <= 0
	if healing:
		heal_t += dt
		if heal_t > (0.38 if has("blubber") else 0.75):
			heal_t = 0; blood -= 33; hp += 1
			game.sfx.play("heal"); game.fx.dust(position - Vector2(0, 20), 14, Color("ff5964"), 220)
	else: heal_t = 0
	if i.x != 0 and lock <= 0 and dash_t <= 0: face = signf(i.x)
	# In the air, Pounce with the stick down is a slam. Before the pounce is learned, the button alone does it.
	if i.dash_p and can_roar and i.y < 0 and dash_t <= 0 and not slam:
		if roar_cd <= 0: roar_cd = 3.0; art.jaw = 1.0; game.bellow(self)
	elif i.dash_p and can_slam and not floor_ and not wet and not slam and dash_t <= 0 and (i.y > 0 or not can_dash):
		slam = true; vel = Vector2(0, -180)
		game.sfx.play("dash", 0, 0.7)
	elif i.dash_p and can_dash and not slam and dash_cd <= 0 and (dash_ok or twice or extra > 0):
		if not dash_ok:
			if twice: twice = false
			else: extra -= 1
		dash_t = 0.21 * (1 + count(["sabrelegs"]) / 3.0); dash_cd = 0.24 if has("leotail") else 0.48; dash_ok = floor_
		if wall != 0 and not floor_: face = -wall
		struck.clear()
		if has("smoke"): game.shots.append([position, Vector2.ZERO, "puff", 1.0, []])
		game.sfx.play("dash"); game.fx.dust(position - Vector2(0, 16), 9)
	_crawl(i, healing)
	if slam:
		vel = Vector2(move_toward(vel.x, i.x * 90, 900 * dt), minf(vel.y + 6500 * dt, 1300))
		if randf() < 0.6: game.fx.dust(position - Vector2(randf_range(-14, 14), 40), 1, Color("ffe2a6"), 60)
		if wet: slam = false
	elif dash_t > 0:
		dash_t -= dt
		vel = Vector2(face * 900, 0)
		game.pounce_hits(self)
		if dash_t <= 0: vel.x = face * RUN
	else:
		var want: float = 0.0 if healing else i.x * RUN * (1.0 + 0.25 * count(["wolflegs"]) + 0.2 * count(["snowlegs"]) + 0.12 * count(["raplegs"]))
		if lock <= 0: vel.x = move_toward(vel.x, want, ((1300 if ice and not has("snowlegs") else 3600) if floor_ else 2600) * dt)
		if wet:   # swimming: slow, floaty, every press of jump is a stroke
			var sp := minf(2, 1 + 0.5 * count(["fin", "eeltail", "mosatail"]))
			vel.x = clampf(vel.x, -215 * sp, 215 * sp)
			vel.y = move_toward(vel.y, 235.0 if i.y > 0 else 90.0, (900 if vel.y > 90 else 700) * dt)
			if buf > 0:
				buf = 0
				vel.y = -330 if game.level.wet(position - Vector2(0, 62)) else JUMP * (1.2 if has("eeltail") else 0.92)
				game.sfx.play("jump", -4, 0.7)
		else: vel.y = minf(vel.y + GRAV * dt, 950 if hang <= 0 else 0)
		if not i.jump and vel.y < -260 and not wet: vel.y = move_toward(vel.y, -260, 5200 * dt)
		var hold: bool = wall != 0 and not floor_ and i.x == wall
		var slip := 0.0 if has("dragonlegs") else 130.0
		if hold and vel.y > slip: vel.y = slip; dash_ok = true; air_jump = true
		if cling != 0:
			vel.y = 170.0 * (-1.0 if i.x == cling else i.y); air_jump = true; dash_ok = true
			if i.x == 0: vel.x = 0
		if floor_ or wet or wall != 0: hover = 1.1
		elif has("flywings") and i.jump and hover > 0 and vel.y > 0: vel.y = 0; hover -= dt
		if has("wings") and i.jump and not floor_ and vel.y > 150: vel.y = 150
		if has("pwings") and i.jump and not floor_ and vel.y > 110:
			vel.y = 110
			if lock <= 0 and i.x != 0: vel.x = move_toward(vel.x, i.x * RUN * 1.4, 4200 * dt)
		var tar: bool = game.level.tarry(position - Vector2(0, 4))
		if tar:   # it lets you go slowly, or not at all
			vel.x = clampf(vel.x, -95, 95); vel.y = minf(vel.y, 42); coyote = 0.05
			if randf() < 0.1: game.fx.dust(position - Vector2(randf_range(-14, 14), 6), 1, Color("3a2b1e"), 60)
		for l in game.level.lifts:
			if l.has_point(position - Vector2(0, 30)):
				vel.y = move_toward(vel.y, 260.0 if i.y > 0 else (-430.0 if position.y > l.position.y + 90 else 0.0), 3800 * dt)
				air_jump = true; dash_ok = true; coyote = 0.05
		if buf > 0 and not healing:
			if i.y > 0 and floor_ and game.level.tile(int(position.x / 48), int((position.y + 4) / 48)) == 2:
				position.y += 3; buf = 0; drop = true
			elif coyote > 0:
				vel.y = JUMP * (1.0 + 0.13 * count(["lionlegs"]) + 0.22 * count(["stilts"]) + 0.06 * count(["raplegs"])) * (0.86 if tar else 1.0); buf = 0; coyote = 0; game.sfx.play("jump"); game.fx.dust(position, 5)
			elif wall_side() != 0:
				var w := wall_side()
				cling = 0
				vel = Vector2(-w * 350, JUMP * 0.95); face = -w; lock = 0.13; buf = 0; dash_ok = true
				game.sfx.play("jump"); game.fx.dust(position + Vector2(w * hw, -18), 6)
			elif has("terawings") and flaps > 0:
				vel.y = JUMP * 0.62; buf = 0; flaps -= 1
				game.sfx.play("dash", -6, 1.5); game.fx.dust(position - Vector2(0, 14), 7, Color("4a4b56"), 180)
			elif has("wings") and air_jump:
				vel.y = JUMP * 0.88; buf = 0; air_jump = false
				game.sfx.play("dash", -4, 1.3); game.fx.dust(position - Vector2(0, 14), 12, Color("d8c7ae"), 200)
	if i.atk_p and atk_cd <= 0 and dash_t <= 0 and not slam and not healing: attack(i.y)
	var was := vel.y
	game.level.slide(self, dt)
	if slam and (floor_ or game.slam_meets(self)):
		slam = false
		game.slam(self)
	elif floor_ and was > 700 and has("machinelegs"): game.stomp(self)
	drop = drop and not floor_ and vel.y < 200
	if floor_ and was > 600: game.fx.dust(position, 7)
	pose(dt, i, healing)

# Hundred Legs: walking into a wall climbs it, letting go of the stick hangs still, and pushing away drops off.
func _crawl(i: Dictionary, healing: bool) -> void:
	if not has("pedelegs") or healing or wet or slam or dash_t > 0 or lock > 0: cling = 0; return
	var on := func(s: int) -> bool: return game.level.solid(position + Vector2(s * (hw + 5), -8))
	if i.x != 0: cling = int(i.x) if on.call(int(i.x)) else 0
	elif cling != 0 and (not on.call(cling) or (floor_ and i.y >= 0)): cling = 0

func wall_side() -> int:
	for s in [1, -1]:
		if game.level.solid(position + Vector2(s * (hw + 5), -8)) and game.level.solid(position + Vector2(s * (hw + 5), -30)): return s
	return 0

func attack(y: float) -> void:
	var big := has("paws") or has("giantpaws") or has("calipers")
	# Heavy claws add their slowness as well as their damage.
	atk_cd = (0.3 + 0.1 * count(["paws", "calipers"]) + 0.25 * count(["giantpaws"])) * (0.75 if has("moonhands") else 1.0)
	since = 0
	if has("condortail") and not floor_ and not wet and y <= 0 and hangs > 0: hangs -= 1; hang = 0.26
	var d := Vector2(face, 0)
	if y < 0: d = Vector2.UP
	elif y > 0 and not floor_: d = Vector2.DOWN
	art.swipe = 1.0
	art.aim = Vector2(1, 0) if d.x != 0 else d
	art.head_rot = 0.0 if d.x != 0 else d.y * 0.5
	var c := position + Vector2(0, -24)
	game.fx.arc(c + d * 14, d.angle(), 100 if big else 74)
	game.sfx.play("swipe")
	var r := Rect2(c + d * 48 - Vector2(48, 34), Vector2(96, 68)) if d.x != 0 else Rect2(c + d * 48 - Vector2(40, 46), Vector2(80, 92))
	if big: r = r.grow(16)
	var dmg := 1 + count(["paws", "calipers", "queenclaw"]) + 2 * count(["giantpaws"])
	if has("calipers") and d.x != 0: r = Rect2(c + d * 66 - Vector2(66, 40), Vector2(132, 80))
	if fury > 0: dmg += 1
	if has("wingclaws") and not floor_ and not wet: dmg += 1
	if has("bullegs") and absf(vel.x) > RUN * 0.9: dmg += 1
	if has("lens") and blade_cd <= 0:
		blade_cd = 0.8
		game.shots.append([c + d * 40, d * 720, "blade", 0.45])
	if has("talons") and d == Vector2.DOWN: dmg += 2
	var got: bool = game.claw(r, d, dmg)
	if got and count(["jaws", "rexjaws"]) > 0:
		combo += 1
		if (has("jaws") and combo % 3 == 2) or (has("rexjaws") and combo % 4 == 3): art.jaw = 1.0   # the next one is the bite
	if has("sting") and d.x != 0:
		art.sting = 1.0
		game.claw(Rect2(c + d * 135 - Vector2(40, 34), Vector2(80, 68)), d, 1)
	if has("tail") and d.x != 0:
		game.fx.arc(c - d * 14, (-d).angle(), 82)
		game.claw(Rect2(c - d * 52 - Vector2(48, 30), Vector2(96, 60)), -d, 1)
	if has("mosatail") and d.x != 0:
		game.fx.arc(c - d * 14, (-d).angle(), 90)
		game.claw(Rect2(c - d * 56 - Vector2(52, 30), Vector2(104, 60)), -d, 2)
	if d == Vector2.UP: game.break_wood(position + Vector2(0, -80))   # from below, claws are enough
	if d == Vector2.DOWN and (got or game.level.spiked(position + Vector2(0, 40)) or game.level.spiked(position + Vector2(0, 64))):
		vel.y = -640; dash_ok = true; air_jump = true; coyote = 0
	elif got and d.x != 0 and not has("scorplegs"):
		vel.x = -d.x * 190; lock = 0.07

func pose(dt: float, i: Dictionary, healing: bool) -> void:
	art.scale = Vector2(face, 1)
	art.air = not floor_ and not wet and cling == 0
	art.vy = vel.y
	art.run = move_toward(art.run, clampf(absf(vel.x) / RUN, 0, 1), dt * 8)
	art.ph += vel.x * face * dt * 0.052
	art.swipe = maxf(0, art.swipe - dt * 6)
	art.sting = maxf(0, art.sting - dt * 5)
	art.jaw = move_toward(art.jaw, 0.9 if art.swipe > 0 or dash_t > 0 else 0.0, dt * 9)
	art.crouch = move_toward(art.crouch, 1.0 if healing else 0.0, dt * 7)
	if art.swipe <= 0: art.head_rot = move_toward(art.head_rot, 0, dt * 6)
	art.rotation = lerp_angle(art.rotation, face * clampf(vel.y / 1800.0, -0.4, 0.4) if not floor_ and dash_t <= 0 else 0.0, minf(1, dt * 12))
	if slam: art.rotation = face * 1.15; art.swipe = 0.6; art.jaw = 1.0
	visible = inv <= 0 or fmod(inv, 0.14) < 0.09
	if cling != 0:
		art.run = move_toward(art.run, minf(1, absf(vel.y) / 170), dt * 10); art.ph += absf(vel.y) * dt * 0.09
	if (wall != 0 and not floor_ and i.x == wall) or (cling != 0 and not floor_): art.rotation = -face * 1.05
