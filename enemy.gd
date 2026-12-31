class_name Enemy extends Node2D
const HP := {"wolf": 3, "eagle": 2, "croc": 6, "lion": 8, "bear": 62, "polar": 24, "komodo": 5, "shark": 4, "leopard": 5,
	"fly": 2, "scorp": 3, "pede": 5, "gulper": 4, "queen": 46,
	"rap": 3, "carno": 8, "ptero": 2, "mosa": 6, "rex": 58, "dire": 3, "smilo": 7, "tera": 3, "seal": 5, "shortface": 54, "flyer": 3, "handler": 5, "selenite": 8, "tripod": 125}
# Seconds to come about when the player gets behind it. It cannot attack until it has.
const TURN := {"wolf": 0.45, "eagle": 0.35, "croc": 0.8, "lion": 0.55, "bear": 0.4, "polar": 0.35, "komodo": 0.75, "shark": 0.35, "leopard": 0.35,
	"fly": 0.4, "scorp": 0.6, "pede": 0.9, "gulper": 0.4, "queen": 0.55,
	"rap": 0.35, "carno": 0.7, "ptero": 0.35, "mosa": 0.45, "rex": 0.8, "dire": 0.4, "smilo": 0.45, "tera": 0.35, "seal": 0.35, "shortface": 0.45, "flyer": 0.4, "handler": 0.5, "selenite": 0.9, "tripod": 0.4}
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
var held := 0.0          # cannot move: slammed, or in scorpion pincers
var flipped := 0.0       # a pede on its back, soft side up
var mark := 0.0          # where the queen's sting will land
var stabs := 0
var glass := false       # caught by the Martians, and let out
var art: Beast

func setup(k: String, p: Vector2, g, elite := false) -> Enemy:
	kind = k; game = g; position = p; home = p; hp = HP[k]
	var s: Dictionary = Beast.SPEC[k]
	hw = s.L * 0.5 + 4; hh = s.H + s.ch * 1.1
	if k == "bear": hw = 62; hh = 104
	elif k == "polar": hw = 56; hh = 92
	elif k in ["shark", "gulper"]: hw = 36; hh = 34
	elif k in ["mosa", "seal"]: hw = 46; hh = 40
	elif k == "rex": hw = 78; hh = 150
	elif k == "shortface": hw = 68; hh = 118
	elif k == "carno": hw = 48; hh = 92
	elif k == "tripod": hw = 52; hh = 205
	elif k == "selenite": hw = 42; hh = 92
	elif k == "handler": hw = 28; hh = 88
	elif k == "flyer": hw = 28; hh = 78
	elif k == "fly": hw = 30; hh = 40
	elif k == "queen": hw = 74; hh = 88
	boss = game != null and game.BOSS.has(k)
	if elite: size = 1.4; hp *= 2; hw *= size; hh *= size
	max_hp = hp
	art = Beast.new().setup(k)
	add_child(art)
	return self

func whelp() -> Enemy:   # one of the queen's young
	size = 0.62; hp = 1; max_hp = 1; hw *= size; hh *= size
	return self

func armoured(d: Vector2) -> bool:   # plates turn claws from the front and above
	if kind == "selenite": return held <= 0 and stag <= 0 and d.x != face and st != "rest"
	return kind == "pede" and flipped <= 0 and stag <= 0 and d.x != face

func flying() -> bool:
	return kind in ["eagle", "fly", "ptero", "tera", "flyer"]

func swims() -> bool:
	return kind in ["shark", "gulper", "mosa", "seal"]

func box() -> Rect2:
	return Rect2(position.x - hw, position.y - hh, hw * 2, hh)

func big() -> bool:
	return boss or kind in ["croc", "lion", "pede", "carno", "smilo", "selenite"] or size > 1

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
	if not boss and not flying() and not swims() and game.level.tarry(position - Vector2(0, 12)):   # the tar takes anything
		vel = Vector2(0, 40); position.y += 40 * dt; art.crouch = 1; art.jaw = 1; art.head_rot = -0.5 + sin(art.t * 12) * 0.2
		if game.level.tarry(position - Vector2(0, hh * 0.8)): game.sunk(self)
		return
	if held > 0 or flipped > 0:
		held -= dt; flipped -= dt
		vel.x = move_toward(vel.x, 0, 1500 * dt)
		vel.y = 0.0 if flying() or swims() else minf(vel.y + 1900 * dt, 1000)
		game.level.slide(self, dt)
		art.run = 0.0; art.ph += dt * 14
		art.rotation = PI if flipped > 0 else 0.0
		art.position.y = -hh * 0.95 if flipped > 0 else 0.0
		if flipped <= 0 and st != "stuffed": go("idle", 0); cd = maxf(cd, 0.5)
		return
	art.sting = maxf(0, art.sting - dt * 3.5)
	if kind in ["eagle", "ptero", "tera"]: _eagle(dt, d)
	elif kind == "flyer": _flyer(dt, d)
	elif kind == "fly": _fly(dt, d)
	elif swims(): _shark(dt, d)
	else:
		vel.y = minf(vel.y + 1900 * dt, 1000)
		if kind == "queen": _queen(dt, d)
		elif kind == "rex": _rex(dt, d)
		elif kind == "tripod": _tripod(dt, d)
		elif boss: _bear(dt, d)
		else: _hunter(dt, d)
		game.level.slide(self, dt)
	slim = move_toward(slim, 0.3 if turn > TURN[kind] - 0.1 else 1.0, dt * 7)
	art.scale = Vector2(face * slim, 1) * size
	art.modulate = Color(0.65, 0.85, 1.25) if chill > 0 else Color(0.72, 1.12, 1.15, 0.9) if glass else Color.WHITE
	art.air = not floor_ and not flying()
	art.vy = vel.y
	art.run = clampf(absf(vel.x) / 200, 0, 1)
	art.ph += vel.x * face * dt * 1.55 / (Beast.SPEC[kind].H * size * maxf(art.run, 0.35))   # short steps come quicker, so planted feet do not skate
	art.swipe = maxf(0, art.swipe - dt * 4)

func ledge_ahead() -> bool:
	var q := position + Vector2(face * (hw + 8), 10)
	return not game.level.solid(q)

func _hunter(dt: float, d: Vector2) -> void:
	var see := absf(d.x) < (340 if kind == "croc" else 420) and absf(d.y) < 150
	var spd: float = {"wolf": 150.0, "croc": 70.0, "lion": 175.0, "komodo": 85.0, "leopard": 215.0, "scorp": 105.0, "pede": 80.0,
		"rap": 225.0, "carno": 130.0, "dire": 200.0, "smilo": 165.0, "handler": 110.0, "selenite": 75.0}[kind]
	match st:
		"idle":
			art.crouch = move_toward(art.crouch, 0, dt * 5); art.jaw = move_toward(art.jaw, 0.1, dt * 4)
			if see:
				var about := turn_to(d.x, dt)
				vel.x = 0.0 if about or ledge_ahead() or absf(d.x) < hw else face * spd
				if not about and cd <= 0 and absf(d.x) < {"croc": 230, "komodo": 400, "scorp": 200, "pede": 330, "carno": 380, "handler": 190, "selenite": 210, "rap": 300}.get(kind, 270):
					move = "leap"
					if kind in ["lion", "smilo"] and absf(d.x) < 135: move = "swipe"
					elif kind == "croc" or (kind == "komodo" and absf(d.x) < 170): move = "snap"
					elif kind == "komodo": move = "spit"
					elif kind == "scorp": move = "snap" if absf(d.x) < 105 * size else "stab"
					elif kind == "pede": move = "ram"
					elif kind == "carno": move = "snap" if absf(d.x) < 150 * size else "ram"
					elif kind == "handler": move = "stab"
					elif kind == "selenite": move = "ram"
					go("wind", {"wolf": 0.45, "croc": 0.55, "lion": 0.42, "komodo": 0.6, "leopard": 0.3, "scorp": 0.5, "pede": 0.65, "rap": 0.32, "carno": 0.55, "dire": 0.38, "smilo": 0.45, "handler": 0.5, "selenite": 0.7}[kind])
					game.sfx.play("growl", -5, {"wolf": 1.3, "scorp": 2.2, "pede": 1.8, "rap": 1.9, "dire": 1.1, "carno": 0.7, "handler": 3.0, "selenite": 2.4}.get(kind, 0.9))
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
				elif move == "stab": go("act", 0.22); art.sting = 1; game.sfx.play("swipe", 0, 1.4)
				elif move == "ram": go("act", 0.95); game.sfx.play("dash", 0, 0.8)
				elif move == "spit":
					go("act", 0.15); game.sfx.play("squelch", 0, 1.6)
					var tt := 0.75
					game.shots.append([position + Vector2(face * 60 * size, -34 * size), Vector2(d.x / tt - face * 60, (d.y - 10) / tt - 340 * tt), "venom", 3.0])
				else: go("act", 0.2); art.swipe = 1; game.fx.arc(position + Vector2(face * 40, -hh * 0.6), 0.0 if face > 0 else PI, 105); game.sfx.play("swipe", 0, 0.7)
		"act":
			art.crouch = 0; art.jaw = 1.0
			if move == "snap":
				vel.x = 0.0 if ledge_ahead() else face * (520 if kind != "scorp" else 260)
				var r := 80.0 if kind != "scorp" else 52.0 * size
				strike = Rect2(position + Vector2(face * r - 40, -38), Vector2(80, 36))
				if kind == "carno": strike = Rect2(position + Vector2(face * 85 * size - 48, -100 * size), Vector2(96, 90 * size))
			elif move == "stab":   # over its own head, into the ground a body length ahead
				vel.x = 0; art.sting = 1
				strike = Rect2(position + Vector2(face * 125 * size - 34 * size, -62 * size), Vector2(68, 62) * size)
			elif move == "ram":
				vel.x = 0.0 if ledge_ahead() else face * (430 if kind != "selenite" else 330)
				if wall != 0: vel = Vector2(-face * 120, -200); tm = 0; game.shake = 6; game.sfx.play("boom", -8)
			elif move == "swipe": strike = Rect2(position + Vector2(face * 80 - 60, -hh - 5), Vector2(120, hh))
			if tm <= 0 or (move == "leap" and floor_ and tm < 0.8):
				vel.x *= 0.2
				go("rest", {"wolf": 0.5, "croc": 0.85, "lion": 0.55, "komodo": 0.9, "leopard": 0.35, "scorp": 0.7, "pede": 1.1, "rap": 0.42, "carno": 0.9, "dire": 0.45, "smilo": 0.6, "handler": 0.7, "selenite": 1.2}[kind])
				if kind in ["leopard", "smilo"] and last != "leap" and absf(d.x) < 330 and signf(d.x) == face: last = "leap"; go("wind", 0.22)   # a second spring
				elif last != "again" and signf(d.x) == face and absf(d.x) < 260 and randf() < 0.17 * game.player.heirs.size():   # later prey strikes twice
					last = "again"; go("wind", 0.3)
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
			if d.length() < (440 if kind == "tera" else 380) and cd <= 0 and not about: go("wind", 0.4); game.sfx.play("growl", -8, 2.6)
		"wind":
			vel = vel.move_toward(Vector2(-face * 40, -90), 900 * dt)
			if tm <= 0: vel = (d - Vector2(0, 18)).normalized() * 560; go("act", 0.62)
		"act":
			if tm <= 0 or floor_ or wall != 0: cd = 1.3; go("idle", 0)
	game.level.slide(self, dt)
	art.rotation = lerp_angle(art.rotation, clampf(vel.y / 900, -0.4, 0.7) * face if st == "act" else 0.0, minf(1, dt * 9))

# Hangs level with you, then darts straight through.
func _fly(dt: float, d: Vector2) -> void:
	match st:
		"idle":
			art.jaw = 0.1
			var want := home + Vector2(sin(art.t * 1.1) * 110, sin(art.t * 2.7) * 18)
			var near := d.length() < 440
			if near: want = Vector2(clampf(game.player.position.x - signf(d.x) * 200, home.x - 330, home.x + 330), clampf(game.player.position.y - 4 + sin(art.t * 4) * 12, home.y - 150, home.y + 280))
			vel = vel.move_toward((want - position).limit_length(110) * 2.6, 1500 * dt)
			var about := turn_to(d.x, dt)
			if near and cd <= 0 and not about and absf(d.y) < 46: go("wind", 0.42); game.sfx.play("growl", -9, 3.4)
		"wind":
			art.jaw = 1.0
			vel = vel.move_toward(Vector2(-face * 70, 0), 1200 * dt)
			if tm <= 0: vel = Vector2(face * 700, clampf(d.y * 1.2, -70, 70)); go("act", 0.55); game.sfx.play("dash", -4, 1.7)
		"act":
			if tm <= 0 or wall != 0: cd = randf_range(1.2, 1.8); go("idle", 0)
	game.level.slide(self, dt)
	art.rotation = lerp_angle(art.rotation, face * clampf(absf(vel.x) / 2600, 0, 0.25), minf(1, dt * 9))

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

# Keeps its distance and shines a bolt at you.
func _flyer(dt: float, d: Vector2) -> void:
	var near := d.length() < 520
	match st:
		"idle":
			art.jaw = 0.1
			var want := home + Vector2(sin(art.t * 0.8) * 80, sin(art.t * 1.7) * 16)
			if near: want = Vector2(clampf(game.player.position.x - signf(d.x) * 270, home.x - 300, home.x + 300), clampf(game.player.position.y - 90, home.y - 120, home.y + 240))
			vel = vel.move_toward((want - position).limit_length(90) * 1.8, 900 * dt)
			var about := turn_to(d.x, dt)
			if near and cd <= 0 and not about: go("wind", 0.6); game.sfx.play("heal", -10, 2.4)
		"wind":
			art.jaw = minf(1, 1 - tm / 0.6)
			vel = vel.move_toward(Vector2.ZERO, 900 * dt)
			if tm <= 0:
				var from := position + Vector2(face * 20, -44)
				game.shots.append([from, (game.player.position - Vector2(0, 26) - from).normalized() * 430, "bolt", 1.8])
				game.sfx.play("dash", -4, 2.4); vel = Vector2(-face * 160, 0); go("act", 0.25)
		"act":
			if tm <= 0:
				if stabs < 1 and game.player.heirs.size() > 3: stabs += 1; go("wind", 0.3)   # a second bolt
				else: stabs = 0; cd = randf_range(1.2, 1.9); go("idle", 0)
	game.level.slide(self, dt)
	art.rotation = lerp_angle(art.rotation, clampf(vel.x / 1200, -0.2, 0.2), minf(1, dt * 9))

# The tyrant turns slowly, so it swings its tail at anything behind it. It bites, charges and stamps.
func _rex(dt: float, d: Vector2) -> void:
	if not awake: return
	var fury := hp <= max_hp / 2
	var q := 0.78 if fury else 1.0
	match st:
		"idle":
			var behind := signf(d.x) != face and absf(d.x) > 12
			art.crouch = move_toward(art.crouch, 0, dt * 4); art.jaw = 0.15
			if behind and cd <= 0 and absf(d.x) < 240 and last != "tail":
				move = "tail"; last = move; vel.x = 0; go("wind", 0.5 * q); game.sfx.play("growl", 0, 0.6); return
			var about := turn_to(d.x, dt)
			vel.x = face * 120 if absf(d.x) > 200 and not about else 0.0
			if absf(vel.x) > 0 and randf() < dt * 2.4: game.shake = maxf(game.shake, 3)
			if cd <= 0 and not about:
				var opts := ["bite", "bite", "stomp"] if absf(d.x) < 280 else ["charge", "stomp", "charge"]
				if last == "charge": opts = ["stomp", "bite"]
				if fury and last != "roar" and randf() < 0.25: opts = ["roar"]
				move = opts.pick_random(); last = move
				go("wind", {"bite": 0.58, "charge": 0.85, "stomp": 0.6, "roar": 0.5}[move] * q)
				game.sfx.play("growl", 1, 0.5)
		"wind":
			vel.x = move_toward(vel.x, 0, 1200 * dt)
			if move != "tail": art.jaw = 1.0
			if move == "bite": art.head_rot = move_toward(art.head_rot, -0.5, dt * 3)
			else: art.crouch = move_toward(art.crouch, 0.8, dt * 3)
			if tm <= 0:
				match move:
					"bite": go("act", 0.28); art.head_rot = 0.45; game.sfx.play("crunch", 2, 0.6)
					"charge": go("act", 2.0); game.sfx.play("roar", 3, 0.9)
					"stomp": vel.y = -520; go("act", 2)
					"tail": go("act", 0.3); game.fx.arc(position + Vector2(-face * 90, -50), PI if face > 0 else 0.0, 170); game.sfx.play("swipe", 3, 0.4)
					"roar": go("act", 1.0); game.sfx.play("roar", 6, 0.6); game.shake = 20; for k in 5: game.meteor(randf_range(game.level.arena.position.x + 40, game.level.arena.end.x - 40), -k * 130.0)
		"act":
			art.crouch = 0
			match move:
				"bite":
					vel.x = face * 330
					strike = Rect2(position + Vector2(face * 135 - 70, -125), Vector2(140, 120))
					if tm <= 0: art.head_rot = 0; go("rest", 0.75 * q)
				"charge":
					vel.x = face * (560 if fury else 480); art.head_rot = 0.3
					strike = Rect2(position + Vector2(face * 125 - 55, -115), Vector2(110, 105))
					if wall != 0:
						art.head_rot = 0.5; game.shake = 18; game.sfx.play("boom"); game.rocks(4); vel = Vector2(-face * 120, -200); go("rest", 1.5)
					elif tm <= 0: go("rest", 0.4)
				"stomp":
					if floor_ and tm < 1.9:
						game.shake = 16; game.sfx.play("boom"); game.fx.dust(position, 26); vel.x = 0
						game.wave(position, 1); game.wave(position, -1); if fury: game.rocks(3)
						go("rest", 0.9 * q)
				"tail":
					strike = Rect2(position + Vector2(-face * 160 - 90, -80), Vector2(180, 76))
					if tm <= 0: cd = 0.1; go("rest", 0.4)
				"roar":
					vel.x = 0; art.jaw = 1; art.head_rot = -0.4
					if tm <= 0: art.head_rot = 0; go("rest", 0.5)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4; art.head_rot = move_toward(art.head_rot, 0, dt * 2)
			if tm <= 0: cd = 0.25 if fury else 0.55; go("idle", 0)

# The fighting-machine: a steel arm, a foot where you stand, the heat-ray along the ground, a stride over your head.
# Hurt, it stamps and empties its basket. Nearly dead, it uses the black smoke.
func _tripod(dt: float, d: Vector2) -> void:
	if not awake: return
	var stage := 0 if hp > max_hp * 0.66 else 1 if hp > max_hp * 0.33 else 2
	var q: float = [1.0, 0.88, 0.76][stage]
	match st:
		"idle":
			var about := turn_to(d.x, dt)
			vel.x = face * 130 if absf(d.x) > 230 and not about else 0.0
			art.crouch = move_toward(art.crouch, 0, dt * 4); art.jaw = 0.15
			if cd <= 0 and not about:
				var opts := ["reach", "reach", "stride"] if absf(d.x) < 260 else ["ray", "stride", "sting"]
				if stage > 0: opts.append_array(["stamp", "sting"])
				if stage > 1: opts.append("smoke")
				opts = opts.filter(func(o): return o != last)
				if stage > 0 and stabs < stage and game.enemies.size() < 2: opts = ["case"]
				move = opts.pick_random(); last = move
				go("wind", {"reach": 0.55, "stride": 0.45, "ray": 0.8, "sting": 0.75, "stamp": 0.55, "smoke": 0.5, "case": 0.8}[move] * q)
				mark = game.player.position.x
				game.sfx.play("heal", -4, 0.5)
		"wind":
			vel.x = move_toward(vel.x, 0, 1200 * dt)
			art.jaw = move_toward(art.jaw, 1, dt * 3)
			if move == "sting":
				if tm > 0.3: mark = move_toward(mark, game.player.position.x, 900 * dt)
				game.fx.dust(Vector2(mark + randf_range(-30, 30), position.y - 2), 1, Color("c79a4a"), 150)
			elif move == "stamp": art.crouch = move_toward(art.crouch, 1, dt * 4)
			if tm <= 0:
				match move:
					"reach": go("act", 0.26); art.swipe = 1; game.sfx.play("swipe", 3, 0.6); game.fx.arc(position + Vector2(face * 70, -90), 0.0 if face > 0 else PI, 160)
					"stride": go("act", 1.3); mark = position.x + face * (absf(d.x) + 230); game.sfx.play("dash", 2, 0.4)
					"ray": go("act", 0.4); game.sfx.play("dash", 4, 0.6); game.sfx.play("squelch", 0, 0.5); game.shake = 7
					"sting": go("act", 0.2); game.sfx.play("swipe", 3, 0.7)
					"stamp": vel.y = -420; go("act", 2)
					"smoke":
						go("rest", 0.8); game.sfx.play("boom", 0, 1.6)
						for k in 4: game.shots.append([Vector2(clampf(game.player.position.x + (k - 1.5) * 190, game.level.arena.position.x + 40, game.level.arena.end.x - 40), game.level.arena.position.y + 30 - k % 2 * 90), Vector2(0, 40), "smoke", 5.0])
					"case":
						stabs += 1; go("rest", 0.9); game.shake = 10; game.sfx.play("crunch", 4, 1.8)
						for k in 2: game.hatch(Vector2(game.level.arena.position.x + 120 if k else game.level.arena.end.x - 120, position.y - 20), "rap" if stage == 1 else "dire")
		"act":
			art.crouch = 0
			if move == "sting":
				art.swipe = 1; vel.x = 0
				strike = Rect2(mark - 44, position.y - 130, 88, 130)
				if tm <= 0:
					game.shake = 8; game.sfx.play("boom", -4); game.fx.dust(Vector2(mark, position.y), 12, Color("c79a4a")); go("rest", 0.6 * q)
			elif move == "stamp":
				if floor_ and tm < 1.9:
					game.shake = 14; game.sfx.play("boom"); game.fx.dust(position, 24); game.wave(position, 1); game.wave(position, -1); go("rest", 0.85 * q)
			elif move == "ray":
				vel.x = 0; art.jaw = 1
				strike = Rect2(position.x + 60, position.y - 42, 1400, 34) if face > 0 else Rect2(position.x - 1460, position.y - 42, 1400, 34)
				if tm <= 0: go("rest", 0.7 * q)
			elif move == "stride":
				vel.x = face * 620
				if tm <= 0 or wall != 0 or signf(mark - position.x) != face: vel.x = 0; game.shake = 6; game.sfx.play("boom", -6); cd = 0.15; go("rest", 0.3)
			else:
				strike = Rect2(position + Vector2(face * 115 - 75, -120), Vector2(150, 112)); vel.x = face * 110
				if tm <= 0: go("rest", 0.75 * q)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4
			if tm <= 0: cd = [0.55, 0.4, 0.25][stage]; go("idle", 0)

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
				if kind == "shortface" and absf(d.x) >= 200 and absf(d.x) < 320: opts.append("swipe")   # it reaches a long way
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
					stabs = 0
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
				vel.x = face * (70 if kind != "shortface" else 210)
				if tm <= 0:
					if kind == "shortface" and stabs < 1 and (fury or randf() < 0.5): stabs += 1; go("wind", 0.42)   # one paw, then the other
					else: stabs = 0; go("rest", 0.7 * q)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4
			if tm <= 0: cd = 0.25 if fury else 0.6; go("idle", 0)

# The queen: pincers up close, a sting that lands where you were standing, and a rush. Hurt, she drops her young and stings in threes.
func _queen(dt: float, d: Vector2) -> void:
	if not awake: return
	var fury := hp <= max_hp / 2
	var q := 0.8 if fury else 1.0
	match st:
		"idle":
			var about := turn_to(d.x, dt)
			vel.x = face * 105 if absf(d.x) > 180 and not about else 0.0
			art.crouch = move_toward(art.crouch, 0, dt * 4); art.jaw = 0.2
			if cd <= 0 and not about:
				var opts := ["snap", "snap", "sting"] if absf(d.x) < 190 else ["sting", "sting", "rush"]
				if last == "rush": opts = ["sting"]
				if fury and last != "brood" and randf() < 0.35 and game.enemies.size() < 2: opts = ["brood"]
				move = opts.pick_random(); last = move; stabs = 2 if fury else 0
				go("wind", {"snap": 0.55, "sting": 0.7, "rush": 0.75, "brood": 0.6}[move] * q)
				mark = game.player.position.x
				game.sfx.play("growl", 0, 1.5)
		"wind":
			vel.x = move_toward(vel.x, 0, 1200 * dt)
			art.jaw = 1.0
			if move == "rush": art.crouch = move_toward(art.crouch, 1, dt * 4)
			elif move == "sting":   # the ground shows where it will land; it stops tracking just before
				if tm > 0.3: mark = move_toward(mark, clampf(game.player.position.x, position.x - 330, position.x + 330), 900 * dt)
				game.fx.dust(Vector2(mark + randf_range(-30, 30), position.y - 2), 1, Color("ff5964"), 150)
			if tm <= 0:
				match move:
					"rush": go("act", 1.6); game.sfx.play("roar", 0, 1.5)
					"sting": go("act", 0.2); game.sfx.play("swipe", 3, 0.7)
					"brood":
						go("rest", 0.9); game.sfx.play("squelch", 3); game.shake = 10
						for k in 2: game.hatch(position + Vector2((k * 2 - 1) * 50, -hh))
					_: go("act", 0.24); art.swipe = 1; game.sfx.play("swipe", 3, 0.6)
		"act":
			art.crouch = 0
			if move == "rush":
				vel.x = face * (560 if fury else 480)
				if wall != 0:
					game.shake = 15; game.sfx.play("boom"); game.fx.dust(position + Vector2(face * hw, -40), 20)
					vel = Vector2(-face * 130, -220); go("rest", 1.2)
				elif tm <= 0: go("rest", 0.5)
			elif move == "sting":
				art.sting = 1; vel.x = 0
				strike = Rect2(mark - 42, position.y - 110, 84, 110)
				if tm <= 0:
					game.shake = 8; game.sfx.play("boom", -4); game.fx.dust(Vector2(mark, position.y), 12)
					if stabs > 0: stabs -= 1; go("wind", 0.48)
					else: go("rest", 0.65 * q)
			else:
				strike = Rect2(position + Vector2(face * 115 - 70, -96), Vector2(140, 92))
				vel.x = face * 90
				if tm <= 0: go("rest", 0.7 * q)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4
			if tm <= 0: cd = 0.2 if fury else 0.45; go("idle", 0)
