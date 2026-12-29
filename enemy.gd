class_name Enemy extends Node2D
const HP := {"wolf": 3, "eagle": 2, "croc": 6, "lion": 8, "bear": 22}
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
var awake := false
var bleed := 0.0         # a wolf-fang wound: when it runs out it costs 1 health
var art: Beast

func setup(k: String, p: Vector2, g) -> Enemy:
	kind = k; game = g; position = p; home = p; hp = HP[k]
	var s: Dictionary = Beast.SPEC[k]
	hw = s.L * 0.5 + 4; hh = s.H + s.ch * 1.1
	if k == "bear": hw = 62; hh = 104
	art = Beast.new().setup(k)
	add_child(art)
	return self

func box() -> Rect2:
	return Rect2(position.x - hw, position.y - hh, hw * 2, hh)

func big() -> bool:
	return kind in ["croc", "lion", "bear"]

func go(s: String, t: float) -> void:
	st = s; tm = t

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
	if kind == "eagle": _eagle(dt, d)
	else:
		vel.y = minf(vel.y + 1900 * dt, 1000)
		if kind == "bear": _bear(dt, d)
		else: _hunter(dt, d)
		game.level.slide(self, dt)
	art.scale.x = face
	art.air = not floor_ and kind != "eagle"
	art.vy = vel.y
	art.run = clampf(absf(vel.x) / 200, 0, 1)
	art.ph += absf(vel.x) * dt * 1.55 / Beast.SPEC[kind].H
	art.swipe = maxf(0, art.swipe - dt * 4)

func ledge_ahead() -> bool:
	var q := position + Vector2(face * (hw + 8), 10)
	return not game.level.solid(q)

func _hunter(dt: float, d: Vector2) -> void:
	var see := absf(d.x) < (420 if kind != "croc" else 340) and absf(d.y) < 150
	var spd: float = {"wolf": 150.0, "croc": 70.0, "lion": 175.0}[kind]
	match st:
		"idle":
			art.crouch = move_toward(art.crouch, 0, dt * 5); art.jaw = move_toward(art.jaw, 0.1, dt * 4)
			if see:
				face = signf(d.x) if absf(d.x) > 12 else face
				vel.x = 0.0 if ledge_ahead() or absf(d.x) < hw else face * spd
				if cd <= 0 and absf(d.x) < (270 if kind != "croc" else 230):
					move = "swipe" if kind == "lion" and absf(d.x) < 135 else "leap" if kind != "croc" else "snap"
					go("wind", {"wolf": 0.45, "croc": 0.55, "lion": 0.42}[kind])
					game.sfx.play("growl", -5, 1.3 if kind == "wolf" else 0.9)
			else:
				vel.x = face * spd * 0.4
				if wall != 0 or ledge_ahead(): face *= -1; vel.x = 0
		"wind":
			vel.x = move_toward(vel.x, -face * 30, 900 * dt)
			art.crouch = move_toward(art.crouch, 0.9, dt * 5); art.jaw = 0.9
			if tm <= 0:
				if move == "leap": vel = Vector2(face * clampf(absf(d.x) * 2.1, 260, 580), -390); go("act", 0.9)
				elif move == "snap": go("act", 0.32)
				else: go("act", 0.2); art.swipe = 1; game.fx.arc(position + Vector2(face * 40, -hh * 0.6), 0.0 if face > 0 else PI, 105); game.sfx.play("swipe", 0, 0.7)
		"act":
			art.crouch = 0; art.jaw = 1.0
			if move == "snap":
				vel.x = 0.0 if ledge_ahead() else face * 520
				strike = Rect2(position + Vector2(face * 80 - 40, -38), Vector2(80, 36))
			elif move == "swipe": strike = Rect2(position + Vector2(face * 80 - 60, -hh - 5), Vector2(120, hh))
			if tm <= 0 or (move == "leap" and floor_ and tm < 0.8):
				vel.x *= 0.2
				go("rest", {"wolf": 0.5, "croc": 0.85, "lion": 0.55}[kind])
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
			if absf(d.x) > 8: face = signf(d.x)
			if d.length() < 380 and cd <= 0: go("wind", 0.4); game.sfx.play("growl", -8, 2.6)
		"wind":
			vel = vel.move_toward(Vector2(-face * 40, -90), 900 * dt)
			if tm <= 0: vel = (d - Vector2(0, 18)).normalized() * 560; go("act", 0.62)
		"act":
			if tm <= 0 or floor_ or wall != 0: cd = 1.3; go("idle", 0)
	game.level.slide(self, dt)
	art.rotation = lerp_angle(art.rotation, clampf(vel.y / 900, -0.4, 0.7) * face if st == "act" else 0.0, minf(1, dt * 9))

func _bear(dt: float, d: Vector2) -> void:
	if not awake: return
	var fury := hp <= HP.bear / 2
	var q := 0.72 if fury else 1.0
	match st:
		"idle":
			face = signf(d.x) if absf(d.x) > 20 else face
			vel.x = face * 95 if absf(d.x) > 165 else 0.0
			art.crouch = move_toward(art.crouch, 0, dt * 4); art.jaw = 0.15
			if cd <= 0:
				var opts := ["swipe", "swipe", "slam"] if absf(d.x) < 200 else ["charge", "slam", "charge"]
				if last == "charge": opts = ["slam", "swipe"] if absf(d.x) < 260 else ["slam"]
				move = opts.pick_random(); last = move
				go("wind", {"swipe": 0.6, "charge": 0.75, "slam": 0.55}[move] * q)
				game.sfx.play("growl", 0, 0.7)
		"wind":
			vel.x = move_toward(vel.x, 0, 1200 * dt)
			art.jaw = 1.0
			if move == "swipe": art.head_rot = -0.3
			else: art.crouch = move_toward(art.crouch, 1, dt * 4)
			if tm <= 0:
				art.head_rot = 0
				if move == "charge": go("act", 2.2); game.sfx.play("roar", 0, 1.1)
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
			else:
				strike = Rect2(position + Vector2(face * 95 - 65, -110), Vector2(130, 110))
				vel.x = face * 70
				if tm <= 0: go("rest", 0.7 * q)
		"rest":
			vel.x = move_toward(vel.x, 0, 700 * dt); art.jaw = 0.4
			if tm <= 0: cd = 0.25 if fury else 0.6; go("idle", 0)
