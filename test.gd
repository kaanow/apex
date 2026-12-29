extends Node
# Not shipped. --reach checks the map with the real movement code; --boss fights the bear; --shots takes pictures.
var game
var args: Array
const S := 1.0 / 60.0

func _ready() -> void:
	game.set_physics_process(false)
	await get_tree().process_frame
	if "--reach" in args: reach()
	elif "--parts" in args: parts()
	elif "--looks" in args:
		game.set_physics_process(true)
		await looks()
	elif "--boss" in args: await fight()
	else:
		game.set_physics_process(true)
		await shots()
	get_tree().quit()

func idle() -> Dictionary:
	return {x = 0.0, y = 0.0, jump = false, jump_p = false, atk_p = false, dash_p = false, heal = false, any = false}

func reach() -> void:
	for e in game.enemies: e.queue_free()
	game.enemies.clear()
	for dash in [false, true]:
		var pl: Player = game.player
		pl.can_dash = dash
		var seen := {}
		var todo: Array = [game.level.dens[0]]
		seen[key(todo[0])] = true
		while todo.size() > 0:
			var from: Vector2 = todo.pop_back()
			for dir in [-1.0, 1.0]:
				for plan in [[0, -1], [1, -1], [8, -1], [30, -1], [30, 14], [30, 24], [30, 34], [31, -1]]:
					if plan[1] >= 0 and not dash: continue
					pl.position = from; pl.vel = Vector2.ZERO; pl.floor_ = true; pl.dash_t = 0; pl.dash_cd = 0; pl.dash_ok = true; pl.lock = 0; pl.buf = 0; pl.drop = false; pl.wall = 0; pl.coyote = 0; pl.atk_cd = 0; pl.inv = 0
					var x: float = dir
					for f in 100:
						var i := idle()
						i.x = x
						i.jump = f < plan[0] or plan[0] == 31
						i.jump_p = f == 0 and plan[0] > 0
						i.dash_p = f == plan[1]
						if plan[0] == 31 and f > 4 and pl.wall != 0 and not pl.floor_ and f % 12 == 0: i.jump_p = true; x = -pl.wall
						pl.step(S, i)
						if game.level.spiked(pl.position): break
						if pl.floor_ and f > 5:
							var k := key(pl.position)
							if not seen.has(k): seen[k] = true; todo.append(pl.position)
							if plan[0] > 0: break
		var see := func(p: Vector2) -> bool:
			for k in seen: if Vector2(k.x * 24, k.y * 48).distance_to(p) < 80: return true
			return false
		print("REACH dash=%s spots=%d shrine=%s den2=%s arena=%s" % [dash, seen.size(), see.call(game.level.shrine), see.call(game.level.dens[1]), see.call(Level.at(125, 28))])

var cur := {}
func drive(n: int, inp: Callable) -> void:
	for k in n:
		cur = idle(); inp.call(k); game.step(S)

func ok(n: String, good: bool, info = "") -> void:
	print("PART %s %s %s" % ["ok  " if good else "FAIL", n, info])

# A quiet copy of the world with one wolf-shaped target that never fights back.
func fresh(ids: Array, kind := "", gap := 70.0, hp := 20) -> Enemy:
	game.restart()
	for e in game.enemies: e.queue_free()
	game.enemies.clear()
	game.boss = null
	game.bot = func(): return cur
	var pl: Player = game.player
	pl.owned = []; pl.worn = {}; pl.art.graft = pl.worn
	for id in ids: game.gain(id, true)
	pl.position = Level.at(33, 28); pl.face = 1; pl.combo = 0; pl.hide_cd = 0; pl.atk_cd = 0
	pl.vel = Vector2.ZERO; pl.floor_ = true
	drive(5, func(_k): pass)
	if kind == "": return null
	var e := Enemy.new().setup(kind, pl.position + Vector2(gap, 0), game)
	e.hp = hp
	e.st = "stuffed"      # no such state, so it just stands there
	game.actors.add_child(e); game.enemies.append(e)
	return e

func claws(n: int) -> void:
	drive(n * 28, func(k): cur.atk_p = k % 28 == 0; game.player.inv = 1.0)

func top(ids: Array, again := false) -> float:
	fresh(ids)
	var y0: float = game.player.position.y
	var best := [0.0]
	drive(90, func(k): cur.jump = true; cur.jump_p = k == 0 or (again and k == 22); best[0] = maxf(best[0], y0 - game.player.position.y))
	return best[0]

func dist(ids: Array) -> float:
	fresh(ids)
	var x0: float = game.player.position.x
	drive(60, func(_k): cur.x = 1.0)
	return game.player.position.x - x0

func parts() -> void:
	var pl: Player = game.player
	ok("wolflegs", dist(["wolflegs"]) > dist([]) * 1.15, [dist([]), dist(["wolflegs"])])
	ok("lionlegs", top(["lionlegs"]) > top([]) * 1.15, [top([]), top(["lionlegs"])])
	ok("wings double jump", top(["wings"], true) > top([], true) * 1.3, [top([], true), top(["wings"], true)])
	fresh(["wings"]); pl.position.y -= 330; pl.floor_ = false; pl.vel = Vector2.ZERO
	drive(40, func(_k): cur.jump = true)
	ok("wings glide", pl.vel.y > 0 and pl.vel.y <= 190, pl.vel.y)
	var e := fresh([], "croc"); claws(1); var a := e.hp
	e = fresh(["paws"], "croc"); claws(1); ok("paws", a == 19 and e.hp == 18, [a, e.hp])
	e = fresh(["fangs"], "croc"); claws(1); drive(80, func(_k): pl.inv = 1.0); ok("fangs", e.hp == 18, e.hp)
	e = fresh(["jaws"], "croc")
	for n in 3:   # recoil pushes the two apart, so close the gap each time
		pl.position.x = e.position.x - 70; claws(1)
	ok("jaws", e.hp == 15, e.hp)
	e = fresh(["tail"], "croc", -70.0); claws(1); a = e.hp
	e = fresh([], "croc", -70.0); claws(1); ok("tail", a == 19 and e.hp == 20, [a, e.hp])
	e = fresh(["talons"], "croc", 0.0); pl.position.y -= 70; pl.floor_ = false
	drive(3, func(k): cur.y = 1.0; cur.atk_p = k == 0; pl.inv = 1.0)
	ok("talons and bounce", e.hp == 17 and pl.vel.y < 0, [e.hp, pl.vel.y])
	e = fresh(["mane"], "croc"); claws(1); ok("mane", pl.blood == 19, pl.blood)
	fresh(["hide"]); game.hurt(Vector2.RIGHT); a = pl.hp; pl.inv = 0; game.hurt(Vector2.RIGHT)
	ok("hide blocks one hit", a == 5 and pl.hp == 4, [a, pl.hp])
	fresh(["fangs", "jaws"]); ok("one per slot", pl.has("fangs") and not pl.has("jaws") and pl.owned.size() == 2)
	pl.wear("jaws"); ok("swap", pl.has("jaws") and not pl.has("fangs")); pl.wear("jaws"); ok("take off", pl.worn.is_empty())
	fresh([]); game.luck = 1.0; game.drop_part("bear", pl.position); ok("bear drops", game.loot.size() == 1)
	drive(90, func(_k): pass); ok("picked up and worn", pl.has("paws"))
	game.mode = "play"; cur = idle(); cur.body = true; game.step(S); ok("body screen opens", game.mode == "body")
	cur = idle(); cur.spot = game.body.boxes().paws.get_center(); game.step(S); ok("tap takes off", pl.worn.is_empty())
	cur = idle(); cur.spot = game.body.shut().get_center(); game.step(S); ok("closes", game.mode == "play")
	var none := 0
	for n in 1000: if Parts.roll("wolf", [], 0) == "": none += 1
	ok("wolf drops sometimes", none > 580 and none < 720, "%d of 1000 gave nothing" % none)

func looks() -> void:
	RenderingServer.render_loop_enabled = false
	var sets := [["fangs", "talons", "wolflegs", "wings"], ["jaws", "paws", "lionlegs", "hide", "tail"], ["mane", "paws", "wolflegs", "wings", "tail"]]
	for n in 3:
		fresh(sets[n]); game.zoom = 2.6; game.zoom_to = 2.6; cur = idle(); cur.any = false
		await game.wait(0.3); await snap("p%d" % n)
		cur.jump = true; cur.jump_p = true; await game.wait(0.06); cur.jump_p = false; await game.wait(0.12); await snap("p%d_air" % n)
	fresh(["fangs", "jaws", "talons", "paws", "wolflegs", "wings", "tail"]); game.mode = "body"; cur = idle()
	await game.wait(0.2); await snap("menu")
	get_tree().root.size = Vector2i(560, 1100); await game.wait(0.4); await snap("menu_tall")
	get_tree().root.size = Vector2i(1280, 720); await game.wait(0.3)
	fresh([]); game.luck = 1.0; game.drop_part("eagle", game.player.position + Vector2(130, 0)); await game.wait(0.8); await snap("loot")

func key(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x / 24), roundi(p.y / 48))

# A mediocre player: approaches, claws, jumps away from danger, sometimes.
var think := 0
var dodge := true
var seen_move := ""
var why := {}
func brain(skill: float) -> Dictionary:
	var i := idle()
	var pl: Player = game.player
	var e = game.boss
	if e == null or not is_instance_valid(e): return i
	var d: float = e.position.x - pl.position.x
	think += 1
	i.jump = true
	var threat: bool = e.st == "act" or (e.st == "wind" and e.tm < 0.35)
	for s in game.shots: if absf(s[0].x - pl.position.x) < 150: threat = true
	if e.stag > 0: i.x = signf(d); i.atk_p = absf(d) < 150; return i
	if e.st + e.move != seen_move: seen_move = e.st + e.move; dodge = randf() < skill
	if threat and dodge:
		var near_wave := false
		for s in game.shots: if s[2] == "wave" and absf(s[0].x - pl.position.x) < 110: near_wave = true
		if near_wave: i.jump_p = pl.floor_
		elif e.st == "act" and e.move == "charge":  # pounce straight through
			i.x = signf(d); i.dash_p = absf(d) < 190
		else:
			i.x = -signf(d)
			if absf(pl.position.x - (112 * 48 if d > 0 else 138 * 48)) < 170:  # cornered: pounce out underneath
				i.x = signf(d); i.dash_p = absf(d) < 200
	else:
		i.x = signf(d) if absf(d) > 118 else (signf(d) if signf(d) != pl.face else 0.0)
		i.atk_p = absf(d) < 150 and think % 14 == 0
		if pl.hp <= 3 and pl.blood >= 33 and absf(d) > 260: i = idle(); i.heal = true
	return i

func fight() -> void:
	for skill in [0.2, 0.5, 0.8]:
		var wins := 0
		var secs := 0.0
		var left := 0.0
		for n in 20:
			game.respawn()
			var pl: Player = game.player
			pl.can_dash = true
			pl.position = Level.at(115, 28)
			game.bot = brain.bind(skill)
			var f := 0
			while game.mode == "play" and f < 60 * 150 and not (game.boss and game.boss.stag > 0):
				var h0 := pl.hp
				game.step(S); f += 1
				if pl.hp < h0:
					var b = game.boss
					var w: String = b.st + " " + b.move
					for s in game.shots: if s[0].distance_to(pl.position) < 70: w = s[2]
					why[w] = why.get(w, 0) + 1
			if game.boss and game.boss.stag > 0: wins += 1
			secs += f * S
			left += game.boss.hp
		print("BOSS skill=%.1f wins=%d/20 avg=%.0fs, bear health left %.1f" % [skill, wins, secs / 20, left / 20], why)
		why = {}
		await get_tree().process_frame

func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true  # drawing is off between pictures: no GPU here
	for k in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://out/%s.png" % n)
	RenderingServer.render_loop_enabled = false

func at(x: int, y: int) -> void:
	game.player.position = Level.at(x, y); game.player.vel = Vector2.ZERO; game.cam = game.player.position; game.player.inv = 0

func shots() -> void:
	var inp := {v = idle()}
	game.bot = func(): var r: Dictionary = inp.v; inp.v = r.duplicate(); inp.v.atk_p = false; inp.v.jump_p = false; inp.v.dash_p = false; return r
	await game.wait(0.4); await snap("1_title")
	game.mode = "play"
	inp.v.x = 1.0; await game.wait(0.5); await snap("2_run")
	game.respawn(); at(31, 28); game.player.face = 1.0; inp.v.x = 0.0
	for k in 3: inp.v.atk_p = true; await game.wait(0.12); if k == 1: await snap("3_claw") 
	for e in game.enemies.duplicate():
		if e.kind == "wolf" and e.position.x < 40 * 48: e.hp = 1; game.player.position = e.position - Vector2(60, 0); game.hit(e, 1, Vector2.RIGHT); break
	await game.wait(0.22); await snap("4_wolfkill")
	game.player.inv = 9; await game.wait(1.0); await snap("5_after")
	for k in [["croc", 38, 13], ["lion", 102, 28], ["bear", 128, 28]]:
		game.respawn(); at(k[1], k[2]); game.player.inv = 30; game.player.can_dash = true
		await game.wait(0.45); await snap("6_%s" % k[0])
		for e in game.enemies.duplicate():
			if e.kind == k[0]:
				e.awake = true; e.hp = 1; game.player.position = e.position - Vector2(e.hw + 20, 0)
				game.hit(e, 1, Vector2.RIGHT); await game.wait(0.4); await snap("7_%s_stag" % k[0])
				game.hit(e, 1, Vector2.RIGHT)
				await game.wait(0.75); await snap("8_%s_bite" % k[0])
				await game.wait(0.85); await snap("9_%s_tear" % k[0])
				await game.wait(1.6); await snap("9b_%s_end" % k[0])
				break
	game.respawn(); at(62, 28); await game.wait(0.3); await snap("a_pit")
	print("SHOTS done")
