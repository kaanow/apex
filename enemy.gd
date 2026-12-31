class_name Enemy extends Node2D
const HP := {"wolf": 3, "eagle": 2, "croc": 6, "lion": 8, "bear": 62, "polar": 24, "komodo": 5, "shark": 4, "leopard": 5}
# Seconds to come about when the player gets behind it. It cannot attack until it has.
const TURN := {"wolf": 0.45, "eagle": 0.35, "croc": 0.8, "lion": 0.55, "bear": 0.4, "polar": 0.35, "komodo": 0.75, "shark": 0.35, "leopard": 0.35}
var game
var kind := ""
var vel := Vector2.ZERO
var hw := 24.0
var hh := 40.0
var floor_ := false
var wall := 0
var drop := false
var face := -1.0
var hp := 3
var st := "idle"
var tm := 0.0
var cd := 0.6
var home := Vector2.ZERO
var move := ""
var strike := Rect2()    # active claw or bite area
var stag := 0.0          # staggered: open to an execution
var last := ""
var turn := 0.0          # how long it has been turning around
var slim := 1.0          # drawn narrower halfway through a turn
var awake := false
var boss := false
var size := 1.0
var max_hp := 3
var chill := 0.0         # slowed by polar paws
var tag := ""
var pool := Rect2()      # sharks stay in here
var bleed := 0.0         # a wolf-fang wound: when it runs out it costs 1 health
var art: Beast

func setup(k: String, p: Vector2, g, elite := false) -> Enemy:
	kind = k; game = g; position = p; home = p; hp = HP[k]
	var s: Dictionary = Beast.SPEC[k]
	hw = s.L * 0.5 + 4; hh = s.H + s.ch * 1.1
	if k == "bear": hw = 62; hh = 104
	elif k == "polar": hw = 56; hh = 92
	elif k == "shark": hw = 36; hh = 34
	boss = k in ["bear", "polar"]
	if elite: size = 1.4; hp *= 2; hw *= size; hh *= size
	max_hp = hp
	art = Beast.new().setup(k)
	add_child(art)
	return self

func box() -> Rect2:
	return Rect2(position.x - hw, position.y - hh, hw * 2, hh)

func big() -> bool:
	return kind in ["croc", "lion", "bear", "polar"] or size > 1

func go(s: String, t: float) -> void:
	st = s; tm = t; turn = 0

func turn_to(x: float, dt: float) -> bool:   # true while it is still facing the wrong way
	if absf(x) < 12: return false
	if signf(x) == face: turn = 0; return false
	turn += dt
	if turn < TURN[kind]: return true
	turn = 0; face = signf(x)
	return false

func step(dt: float) -> void:
	var pl: Player = game.player
	var d := pl.position - position
	tm -= dt; cd -= dt
	strike = Rect2()
	if stag > 0:
		stag -= dt
		vel.x = move_toward(vel.x, 0, 900 * dt)
		vel.y += 1800 * dt
		game.level.slide(self, dt)
		art.crouch = 1.0; art.run = 0; art.head_rot = 0.45 + sin(art.t * 9) * 0.07; art.jaw = 0.5
		if randf() < 0.25: game.fx.spray(position - Vector2(-face * hw * 0.6, hh * 0.6), Vector2.UP, 1, 130, 1.2)
		if stag <= 0: game.die(self, Vector2(-face, -0.3))
		return
	if chill > 0:
		chill -= dt; dt *= 0.5
		if randf() < 0.2: game.fx.dust(position - Vector2(randf_range(-hw, hw), hh * randf()), 1, Color("d8f1ff"), 60)
	if kind == "eagle": _eagle(dt, d)
	elif kind == "shark": _shark(dt, d)
	else:
		vel.y = minf(vel.y + 1900 * dt, 1000)
		if boss: _bear(dt, d)
		else: _hunter(dt, d)
		game.level.slide(self, dt)
	slim = move_toward(slim, 0.3 if turn > TURN[kind] - 0.1 else 1.0, dt * 7)
	art.scale = Vector2(face * slim, 1) * size
	art.modulate = Color(0.65, 0.85, 1.25) if chill > 0 else Color.WHITE
	art.air = not floor_ and kind != "eagle"
	art.vy = vel.y
	art.run = clampf(absf(vel.x) / 200, 0, 1)
	art.ph += absf(vel.x) * dt * 1.55 / Beast.SPEC[kind].H
	art.swipe = maxf(0, art.swipe - dt * 4)

func ledge_ahead() -> bool:
	var q := position + Vector2(face * (hw + 8), 10)
	return not game.level.solid(q)

func _hunter(dt: float, d: Vector2) -> void:
	var see := absf(d.x) < (340 if kind == "croc" else 420) and absf(d.y) < 150
	var spd: float = {"wolf": 150.0, "croc": 70.0, "lion": 175.0, "komodo": 85.0, "leopard": 215.0}[kind]
	match st:
		"idle":
			art.crouch = move_toward(art.crouch, 0, dt * 5); art.jaw = move_toward(art.jaw, 0.1, dt * 4)
			if see:
				var about := turn_to(d.x, dt)
				vel.x = 0.0 if about or ledge_ahead() or absf(d.x) < hw else face * spd
				if not about and cd <= 0 and absf(d.x) < {"croc": 230, "komodo": 400}.get(kind, 270):
					move = "leap"
					if kind == "lion" and absf(d.x) < 135: move = "swipe"
					elif kind == "croc" or (kind == "komodo" and absf(d.x) < 170): move = "snap"
					elif kind == "komodo": move = "spit"
					go("wind", {"wolf": 0.45, "croc": 0.55, "lion": 0.42, "komodo": 0.6, "leopard": 0.3}[kind])
					game.sfx.play("growl", -5, 1.3 if kind == "wolf" else 0.9)
			else:
				turn = 0
				vel.x = face * spd * 0.4
				if wall != 0 or ledge_ahead(): face *= -1; vel.x = 0
		"wind":
			vel.x = move_toward(vel.x, -face * 30, 900 * dt)
			art.crouch = move_toward(art.crouch, 0.9, dt * 5); art.jaw = 0.9
			if tm <= 0:
				if move == "leap": vel = Vector2(face * clampf(absf(d.x) * 2.1, 260, 580), -390); go("act", 0.9)
				elif move == "snap": go("act", 0.32)
				elif move == "spit":
					go("act", 0.15); game.sfx.play("squelch", 0, 1.6)
					var tt := 0.75
					game.shots.append([position + Vector2(face * 60 * size, -34 * size), Vector2(d.x / tt - face * 60, (d.y - 10) / tt - 340 * tt), "venom", 3.0])
				else: go("act", 0.2); art.swipe = 1; game.fx.arc(position + Vector2(face * 40, -hh * 0.6), 0.0 if face > 0 else PI, 105); game.sfx.play("swipe", 0, 0.7)
		"act":
			art.crouch = 0; art.jaw = 1.0
			if move == "snap":
				vel.x = 0.0 if ledge_ahead() else face * 520
				strike = Rect2(position + Vector2(face * 80 - 40, -38), Vector2(80, 36))
			elif move == "swipe": strike = Rect2(position + Vector2(face * 80 - 60, -hh - 5), Vector2(120, hh))
			if tm <= 0 or (move == "leap" and floor_ and tm < 0.8):
				vel.x *= 0.2
				go("rest", {"wolf": 0.5, "croc": 0.85, "lion": 0.55, "komodo": 0.9, "leopard": 0.35}[kind])
				if kind == "leopard" and last != "leap" and absf(d.x) < 330 and signf(d.x) == face: last = "leap"; go("wind", 0.22)   # a second spring
				else: last = ""
		"rest":
			vel.x = move_toward(vel.x, 0, 1500 * dt); art.jaw = 0.25
			if tm <= 0: cd = randf_range(0.3, 0.8); go("idle", 0)

func _eagle(dt: float, d: Vector2) -> void:
	art.air = st == "act"
	match st:
		"idle":
			var want := home + Vector2(sin(art.t * 0.9) * 90, sin(art.t * 2.1) * 14)
			if d.length() < 430: want = Vector2(clampf(game.player.position.x - signf(d.x) * 170, home.x - 260, home.x + 260), game.player.position.y - 190)
			vel = vel.move_toward((want - position).limit_length(100) * 1.9, 900 * dt)
			var about := turn_to(d.x, dt)
			if d.length() < 380 and cd <= 0 and not about: go("wind", 0.4); game.sfx.play("growl", -8, 2.6)
		"wind":
			vel = vel.move_toward(Vector2(-face * 40, -90), 900 * dt)
			if tm <= 0: vel = (d - Vector2(0, 18)).normalized() * 560; go("act", 0.62)
		"act":
			if tm <= 0 or floor_ or wall != 0: cd = 1.3; go("idle", 0)
	game.level.slide(self, dt)
	art.rotation = lerp_angle(art.rotation, clampf(vel.y / 900, -0.4, 0.7) * face if st == "act" else 0.0, minf(1, dt * 9))

func _shark(dt: float, d: Vector2) -> void:
	art.jaw = move_toward(art.jaw, 0.9 if st != "idle" else 0.1, dt * 5)
	var near: bool = absf(game.player.position.x - pool.get_center().x) < pool.size.x / 2 + 150 and absf(d.y) < 420
	match st:
		"idle":
			var about := near and turn_to(d.x, dt)
			var want := Vector2(face * 110, sin(art.t * 1.3) * 25)
			if near:
				want = Vector2(0.0 if about else clampf(d.x * 2, -260, 260), clampf((maxf(game.player.position.y, pool.position.y + 80) - position.y) * 2, -200, 200))
			vel = vel.move_toward(want, 700 * dt)
			if cd <= 0 and near and not about and absf(d.x) < 190:
				if game.player.wet: go("wind", 0.35)
				elif game.player.position.y < pool.position.y + 20: go("wind", 0.5)
				game.fx.dust(Vector2(position.x, pool.position.y), 8, Color("cfe6ea"), 170)
		"wind":
			vel = vel.move_toward(Vector2(0, 60), 900 * dt)
			if tm <= 0:
				if game.player.wet: vel = d.normalized() * 520; move = "dart"; go("act", 0.45)
				else: vel = Vector2(clampf(d.x / 0.55, -330, 330), -900); move = "leap"; go("act", 2.0)
				game.sfx.play("dash", 2, 0.6)
				game.fx.dust(Vector2(position.x, pool.position.y), 18, Color("cfe6ea"), 320)
		"act":
			if move == "leap":
				vel.y += 1500 * dt
				if vel.y > 0 and position.y > pool.position.y + 60: vel *= 0.3; cd = 1.3; go("idle", 0); game.fx.dust(Vector2(position.x, pool.position.y), 18, Color("cfe6ea"), 320)
			elif tm <= 0: cd = 1.0; go("idle", 0)
	if wall != 0: face = -wall
	game.level.slide(self, dt)
	position.x = clampf(position.x, pool.position.x + hw, pool.end.x - hw)
	if st != "act" or move == "dart": position.y = clampf(position.y, pool.position.y + 44, pool.end.y - 2)
	floor_ = false
	art.rotation = lerp_angle(art.rotation, face * clampf(vel.y / 700, -1.2, 1.2) if st == "act" else 0.0, minf(1, dt * 10))

func _bear(dt: float, d: Vector2) -> void:
	if not awake: return
	var fury := hp <= max_hp / 2
	var q := 0.72 if fury else 1.0
	match st:
		"idle":
			var about := turn_to(d.x, dt)
			vel.x = face * 95 if absf(d.x) > 165 and not about else 0.0
			art.crouch = move_toward(art.crouch, 0, dt * 4); art.jaw = 0.15
			if cd <= 0 and not about:
				var opts := ["swipe", "swipe", "slam"] if absf(d.x) < 200 else ["charge", "slam", "charge"]
				if last == "charge": opts = ["slam", "swipe"] if absf(d.x) < 260 else ["slam"]
				if fury and last != "roar" and randf() < 0.28: opts = ["roar"]
				move = opts.pick_random(); last = move
				go("wind", {"swipe": 0.6, "charge": 0.75, "slam": 0.55, "roar": 0.5}[move] * q)
				game.sfx.play("growl", 0, 0.7)
		"wind":
			vel.x = move_toward(vel.x, 0, 1200 * dt)
			art.jaw = 1.0
			if move == "swipe": art.head_rot = -0.3
			else: art.crouch = move_toward(art.crouch, 1, dt * 4)
			if tm <= 0:
				art.head_rot = 0
				if move == "charge": go("act", 2.2); game.sfx.play("roar", 0, 1.1)
				elif move == "roar":
					go("act", 0.9); game.sfx.play("roar", 5, 0.8); game.shake = 18; game.rocks(6)
				elif move == "slam": vel = Vector2(clampf(d.x * 0.9, -560, 560), -900); go("act", 3)
				else: go("act", 0.22); art.swipe = 1; game.fx.arc(position + Vector2(face * 55, -70), 0.0 if face > 0 else PI, 150); game.sfx.play("swipe", 3, 0.5)
		"act":
			art.crouch = 0
			if move == "charge":
				vel.x = face * (610 if fury else 530)
				if wall != 0:
					game.shake = 16; game.sfx.play("boom"); game.fx.dust(position + Vector2(face * hw, -40), 20)
					game.rocks(5 if fury else 3)
					vel = Vector2(-face * 150, -260); go("rest", 1.0)
				elif tm <= 0: go("rest", 0.4)
			elif move == "slam":
				if floor_ and tm < 2.8:
					game.shake = 14; game.sfx.play("boom"); game.fx.dust(position, 24)
					game.wave(position, 1); game.wave(position, -1)
					vel.x = 0; go("rest", 0.95 * q)
			elif move == "roar":
				vel.x = 0; art.jaw = 1; art.head_rot = -0.35
				if tm <= 0: art.head_rot = 0; go("rest", 0.6)
			else:
				strike = Rect2(position + Vector2(face * 95 - 65, -110), Vector2(130, 110))
				vel.x = face * 70
				if tm <= 0: go("rest", 0.7 * q)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4
			if tm <= 0: cd = 0.25 if fury else 0.6; go("idle", 0)
