extends Node
# Not shipped. See tools/check.sh. Numbers are area numbers plus 1: 1-4 modern, 5-7 the Coal Swamp, 8-10 the Tyrant Days, 11-13 the Long Winter, 14-16 the Martians.
var game
var args: Array
const S := 1.0 / 60.0

func _ready() -> void:
	game.set_physics_process(false)
	await get_tree().process_frame
	var what: String = args[0].trim_prefix("--")
	var area := int(what.trim_prefix("reach").trim_prefix("boss").trim_prefix("shots")) - 1
	if what.begins_with("reach"): reach(area)
	elif what == "saving": saving()
	elif what == "input": input()
	elif what == "turns": turns()
	elif what == "swamp": swamp()
	elif what == "gait": await gaits()
	elif what == "late": late()
	elif what == "later":
		game.set_physics_process(true)
		await later()
	elif what.begins_with("perf"): await perf(int(what.trim_prefix("perf")))
	elif what == "icon": await icon()
	elif what == "extras": extras()
	elif "--parts" in args: parts()
	elif "--eras" in args:
		game.set_physics_process(true)
		await eras()
	elif "--looks" in args:
		game.set_physics_process(true)
		await looks()
	elif what.begins_with("boss"): await fight(area)
	else:
		game.set_physics_process(true)
		await shots(area)
	get_tree().quit()

func idle() -> Dictionary:
	return {x = 0.0, y = 0.0, jump = false, jump_p = false, atk_p = false, dash_p = false, heal = false}

# Floods one area using real jumps, wall jumps, pounces and swimming from every spot it can stand on.
func reach(area: int) -> void:
	var lv: Level = game.level
	var good := true
	for dash in ([false, true] if area in [0, 4, 7, 10, 13] else [true]):   # with and without the move learned here
		game.travel(area)
		for e in game.enemies: e.queue_free()
		game.enemies.clear()
		var pl: Player = game.player
		pl.can_dash = Level.era_id(area) != "swamp" and (dash or area in [10, 13]); pl.can_twice = Level.era_id(area) == "stars" and dash
		if dash:   # as if every rotten floor had been slammed, and every wall of ice roared at
			for y in lv.H: for x in lv.W: lv.smash(x, y); lv.smash(x, y, 6)
		var seen := {}
		var todo: Array = [lv.dens[0]]
		seen[key(todo[0])] = true
		while todo.size() > 0:
			var from: Vector2 = todo.pop_back()
			for dir in [-1.0, 1.0]:
				# [frames jump is held, frame of the pounce, special]
				for plan in [[0, -1, ""], [1, -1, ""], [8, -1, ""], [30, -1, ""], [30, 14, ""], [30, 24, ""], [30, 34, ""], [30, 15, "twice"], [30, 22, "twice"], [0, -1, "lift"], [30, -1, "lift"], [99, -1, "wall"], [0, -1, "dive"], [0, -1, "stroke"], [0, -1, "up"]]:
					if plan[1] >= 0 and not pl.can_dash: continue
					var special: String = plan[2]
					pl.position = from; pl.vel = Vector2.ZERO
					if special == "lift" and not lv.lifts.any(func(q): return q.has_point(from - Vector2(0, 30))): continue
					if special == "twice" and not pl.can_twice: continue
					if special in ["dive", "stroke", "up"] and not lv.wet(from - Vector2(0, 20)): continue
					pl.floor_ = true; pl.dash_t = 0; pl.dash_cd = 0; pl.dash_ok = true; pl.lock = 0; pl.buf = 0; pl.drop = false; pl.wall = 0; pl.coyote = 0; pl.atk_cd = 0; pl.inv = 0
					var x: float = dir if special != "up" else 0.0
					var up := 0   # frames since it left the top of a lift
					for f in (300 if special == "lift" else 100):
						var i := idle()
						i.x = x
						i.y = 1.0 if special == "dive" else 0.0
						i.jump = f < plan[0]
						i.jump_p = (f == 0 and plan[0] > 0) or (special in ["stroke", "up"] and f % 16 == 0)
						if special == "lift":
							if up == 0 and f > 30 and absf(pl.vel.y) < 20: up = f
							i.x = dir if up > 0 else 0.0; i.jump = plan[0] > 0 and up > 0; i.jump_p = i.jump and f == up
						i.dash_p = f == plan[1] or (special == "twice" and f > plan[1] and (f - plan[1]) % 30 == 0)
						if special == "wall" and f > 4 and pl.wall != 0 and not pl.floor_ and f % 12 == 0: i.jump_p = true; x = -pl.wall
						pl.step(S, i)
						if lv.spiked(pl.position) or lv.tarry(pl.position - Vector2(0, 44)): break
						if (pl.floor_ and f > 5 and (special != "lift" or up > 0)) or (pl.wet and f % 12 == 11):
							var k := key(pl.position)
							if not seen.has(k): seen[k] = true; todo.append(pl.position)
							if plan[0] > 0 and pl.floor_: break
		var miss: Array = []
		var want := {"exit": Vector2(lv.exit_.get_center().x, lv.exit_.end.y) if lv.exit_.has_area() else lv.arena.get_center() + Vector2(0, lv.arena.size.y / 2)}
		for k in lv.dens.size(): want["den%d" % k] = lv.dens[k]
		for k in lv.hearts.size(): want["heart%d" % k] = lv.hearts[k]
		for k in lv.spawns.size(): if lv.spawns[k][0] not in ["eagle", "fly", "ptero", "tera", "flyer"]: want["%s%d" % [lv.spawns[k][0], k]] = Level.at(lv.spawns[k][1], lv.spawns[k][2])
		if lv.shrine != null: want["shrine"] = lv.shrine
		for n in want:
			var hit := false
			for k in seen: if Vector2(k.x * 24, k.y * 48).distance_to(want[n]) < 90: hit = true; break
			if not hit: miss.append(n)
		print("REACH area %d move=%s spots=%d cannot reach: %s" % [area + 1, dash, seen.size(), miss])
		for n in seen:   # the floor under every enemy and den must be solid ground
			pass
	for k in lv.dens: if not lv.solid(k + Vector2(0, 5)): print("REACH FAIL den in the air ", k)
	for e in lv.spawns: if e[0] not in ["eagle", "shark", "fly", "gulper", "ptero", "tera", "flyer", "mosa", "seal"] and (not lv.solid(Level.at(e[1], e[2]) + Vector2(0, 5)) or lv.solid(Level.at(e[1], e[2]) - Vector2(0, 5))): print("REACH FAIL badly placed ", e)
	for e in lv.spawns: if e[0] in ["shark", "gulper", "mosa", "seal"] and not lv.wet(Level.at(e[1], e[2]) - Vector2(0, 5)): print("REACH FAIL dry shark ", e)

# Saves, wipes, loads and compares. Uses its own file.
func saving() -> void:
	var pl: Player = game.player
	game.save_path = "user://test.json"
	game.restart(0)
	pl.owned = []; pl.worn = {}
	game.gain("wings", true); game.gain("fangs", true); game.gain("jaws", true)
	pl.can_dash = true; game.travel(2); game.felled.append("2:8")
	pl.position = game.level.hearts[0]; game._places(); ok("heart adds a life", pl.max_hp == 6 and pl.hp == 6)
	pl.position = game.level.dens[1]; pl.floor_ = true; game._places()
	game.kills = 7
	game.save_game()
	var d: Dictionary = game.read_save()
	pl.owned = []; pl.worn = {}; game.restart(0)
	ok("new hunt starts over", game.level.idx == 0 and pl.max_hp == 5 and not pl.can_dash)
	d.erase("slam"); d.erase("heirs")   # as written before the swamp existed
	game.load_save(d)
	ok("area and den", game.level.idx == 2 and pl.position.distance_to(game.level.dens[1]) < 5)
	ok("parts", pl.owned == ["wings", "fangs", "jaws"] and pl.has("wings") and pl.has("fangs") and not pl.has("jaws"), pl.worn)
	ok("progress", pl.can_dash and pl.max_hp == 6 and game.kills == 7 and "2:0" in game.got_hearts)
	ok("old saves still load", not d.has("other") and pl.heirs == [])
	ok("beaten guardian stays dead", game.boss == null and game.enemies.size() == 10, game.enemies.size())
	pl.position = game.level.hearts[0]; game._places(); ok("heart only once", pl.max_hp == 6)
	var f := FileAccess.open(game.save_path, FileAccess.WRITE); f.store_string("{broken"); f.close()
	ok("broken save is ignored", game.read_save().is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.save_path = ""
	# areas join up both ways
	game.restart(0); pl.position = game.level.exit_.get_center(); game._places(); ok("walk on to area 2", game.level.idx == 1)
	pl.position.x = 20; game._places(); ok("walk back to area 1", game.level.idx == 0 and pl.position.distance_to(game.level.back_in) < 5)
	# menus
	game.mode = "pause"; game.choose("resume"); ok("resume", game.mode == "play")
	game.choose("quit"); ok("quit to title", game.mode == "title" and game.menu()[0][0] == "continue")
	pl.can_dash = true; game.save_game(); game.saved.erase("other"); game.mode = "title"
	game.choose("new"); ok("asks before erasing", game.mode == "title")
	game.choose("new"); ok("new hunt starts in the swamp", game.mode == "pass" and game.level.idx == 4 and pl.art.kind == "amph" and not pl.can_dash)
	ok("old hunt kept out of sight", not "other" in game.menu_ids("title") and int(game.saved.other.area) == 1)
	game.mode = "title"; game.choose("new"); game.choose("new"); ok("the first one set aside stays", game.mode == "pass" and int(game.saved.other.area) == 1)
	game.mode = "title"; game.choose("continue"); game.save_game(); ok("and goes on being saved", int(game.saved.other.area) == 1)

var cur := {}
func drive(n: int, inp: Callable) -> void:
	for k in n:
		cur = idle(); inp.call(k); game.step(S)

func ok(n: String, good: bool, info = "") -> void:
	print("PART %s %s %s" % ["ok  " if good else "FAIL", n, info])

# A quiet copy of the world with one wolf-shaped target that never fights back.
func fresh(ids: Array, kind := "", gap := 70.0, hp := 20) -> Enemy:
	game.restart(0)
	for e in game.enemies: e.queue_free()
	game.enemies.clear()
	game.boss = null; pl_clean()
	game.bot = func(): return cur
	var pl: Player = game.player
	pl.owned = []; pl.worn = {}; pl.dress()
	for id in ids: game.gain(id, true)
	pl.position = Level.at(33, 28); pl.face = 1; pl.combo = 0; pl.hide_cd = 0; pl.shell_cd = 0; pl.atk_cd = 0; pl.dash_cd = 0; pl.dash_t = 0
	pl.vel = Vector2.ZERO; pl.floor_ = true
	drive(5, func(_k): pass)
	if kind == "": return null
	var e := Enemy.new().setup(kind, pl.position + Vector2(gap, 0), game)
	e.hp = hp
	e.st = "stuffed"      # no such state, so it just stands there
	game.actors.add_child(e); game.enemies.append(e)
	return e

func pl_clean() -> void:
	game.frozen = 0; game.player.slam = false; game.player.slow = 0; game.player.eyes_cd = 0; game.player.meals = 0; game.player.hover = 0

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
	e = fresh(["frost"], "croc"); claws(1); ok("frost", e.chill > 0.5, e.chill)
	for k in [[], ["fin"]]:
		e = fresh(k, "croc", 90.0); pl.can_dash = true
		drive(20, func(q): cur.dash_p = q == 0); ok("pounce %s" % [k], e.hp == (17 if k.size() else 19), e.hp)
	var gaps: Array = []
	for k in [[], ["leotail"]]:
		fresh(k); pl.can_dash = true; pl.position.x = Level.at(26, 28).x
		var x0 := pl.position.x
		drive(60, func(q): cur.dash_p = true); gaps.append(pl.position.x - x0)
	ok("leopard tail", gaps[1] > gaps[0] * 1.15, gaps)
	for k in [[], ["dragonlegs"]]:
		fresh(k); pl.position = Vector2(52 * 48 - 40, 17.6 * 48); pl.position = Vector2(51 * 48 + 18, 16 * 48); pl.floor_ = false; pl.vel = Vector2(0, 100)
		drive(30, func(_q): cur.x = -1.0); ok("wall slide %s" % [k], absf(pl.vel.y - (0.0 if k.size() else 130.0)) < 1, pl.vel.y)
	e = fresh(["mane"], "croc"); claws(1); ok("mane", pl.blood == 15, pl.blood)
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

func press(e: InputEvent) -> Dictionary:
	game.pad._input(e)
	return game.pad.read()

func joy(b: int, on := true) -> InputEvent:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on
	return e

func push(a: int, v: float) -> InputEvent:
	var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v
	return e

func click(p: Vector2, b := MOUSE_BUTTON_LEFT) -> InputEvent:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = true; e.position = p
	return e

func tap(k: int) -> InputEvent:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = true
	return e

func input() -> void:
	var pad: Pad = game.pad
	fresh(["fangs", "jaws"]); game.bot = Callable()
	var r := press(joy(JOY_BUTTON_A)); ok("A jumps", r.jump and r.jump_p and pad.dev == "pad")
	r = game.pad.read(); ok("held, pressed once", r.jump and not r.jump_p)
	r = press(joy(JOY_BUTTON_A, false)); ok("released", not r.jump)
	ok("X claws", press(joy(JOY_BUTTON_X)).atk_p); ok("B pounces", press(joy(JOY_BUTTON_B)).dash_p)
	r = press(push(JOY_AXIS_TRIGGER_RIGHT, 0.9)); ok("RT pounces", r.dash_p); ok("RT once", not pad.read().dash_p)
	ok("Y heals", press(joy(JOY_BUTTON_Y)).heal); press(joy(JOY_BUTTON_Y, false))
	ok("LT heals", press(push(JOY_AXIS_TRIGGER_LEFT, 0.9)).heal); press(push(JOY_AXIS_TRIGGER_LEFT, 0.0))
	ok("stick runs", press(push(JOY_AXIS_LEFT_X, -0.8)).x == -1.0); ok("drift ignored", press(push(JOY_AXIS_LEFT_X, 0.15)).x == 0.0)
	press(push(JOY_AXIS_LEFT_X, 0.0)); ok("stick aims up", press(push(JOY_AXIS_LEFT_Y, -0.9)).y == -1.0); press(push(JOY_AXIS_LEFT_Y, 0.0))
	ok("d-pad runs", press(joy(JOY_BUTTON_DPAD_RIGHT)).x == 1.0); press(joy(JOY_BUTTON_DPAD_RIGHT, false))
	pad._input(joy(JOY_BUTTON_START)); game.step(S); ok("Menu pauses", game.mode == "pause")
	pad._input(joy(JOY_BUTTON_DPAD_DOWN)); game.step(S); ok("d-pad moves in menus", game.sel == 1 and game.menu()[1][0] == "help")
	pad._input(joy(JOY_BUTTON_B)); game.step(S); ok("B goes back", game.mode == "play")
	pad._input(joy(JOY_BUTTON_START)); game.step(S); pad._input(joy(JOY_BUTTON_A)); game.step(S); ok("A picks Resume", game.mode == "play")
	pad._input(joy(JOY_BUTTON_BACK)); game.step(S); ok("View opens the body screen", game.mode == "body" and game.body.pick == "jaws")
	pad._input(joy(JOY_BUTTON_A)); game.step(S); ok("A wears", game.player.has("jaws"))
	pad._input(joy(JOY_BUTTON_DPAD_LEFT)); game.step(S); ok("marker moves", game.body.pick == "fangs")
	pad._input(joy(JOY_BUTTON_DPAD_DOWN)); game.step(S); ok("marker goes down a row", Parts.ALL[game.body.pick].slot == "claws", game.body.pick)
	pad._input(joy(JOY_BUTTON_B)); game.step(S); ok("B closes it", game.mode == "play")
	pad.gone(0, false); ok("unplugging pauses", game.mode == "pause" and pad.dev == "keys"); game.mode = "play"
	r = press(tap(KEY_SPACE)); ok("Space jumps", r.jump_p and pad.dev == "keys")
	var alt: InputEventKey = tap(KEY_ENTER); alt.keycode = KEY_ENTER; alt.alt_pressed = true; ok("Alt+Enter picks nothing", not press(alt).ok); ok("Enter does", press(tap(KEY_ENTER)).ok)
	r = press(click(Vector2(400, 400))); ok("click claws, no thumb stick", r.atk_p and not pad.used and r.x == 0.0)
	ok("right click pounces", press(click(Vector2(400, 400), MOUSE_BUTTON_RIGHT)).dash_p)
	pad._input(click(pad.btn.menu[0])); game.step(S); ok("click pause", game.mode == "pause")
	pad._input(click(game.menu_rect(0).get_center())); game.step(S); ok("click Resume", game.mode == "play")
	var e := InputEventScreenTouch.new(); e.index = 0; e.pressed = true; e.position = pad.btn.jump[0]
	r = press(e); ok("touch still jumps", r.jump_p and pad.used)
	game.mode = "pause"; game.choose("help"); ok("help opens", game.mode == "help" and game.help.rows()[5][1].contains("tap Claw"))
	pad._input(joy(JOY_BUTTON_B)); game.step(S); ok("B closes help", game.mode == "pause"); game.mode = "title"; game.choose("help")
	pad._input(tap(KEY_ESCAPE)); game.step(S); ok("Esc closes help, back to the title", game.mode == "title")
	game.desktop = true
	for m in ["title", "pause"]:
		game.mode = m; game.saved = {v = 1}
		var last: Rect2 = game.menu_rect(game.menu().size() - 1)
		ok("%s menu fits" % m, last.end.y <= game.view.y, [last.end.y, game.view.y])

# Jumps to the far side of each animal: it must hold its back turned for a moment, then face the player.
func turns() -> void:
	for kind in Enemy.TURN:
		if kind in ["shark", "gulper", "mosa", "seal"]: continue
		var e := fresh([], kind, 100.0, 60)
		var pl: Player = game.player
		e.awake = true; e.st = "idle"; e.cd = 0; e.face = -1.0
		pl.position.x = e.position.x + e.hw + 60
		var n := [0, 0, 0, 0]   # frames until it faces round, attacks begun before that, clawed from behind
		drive(120, func(k):
			pl.inv = 1.0; cur.atk_p = k == 2; if k == 0: pl.face = -1
			if kind == "rex": e.last = "tail"   # its one answer to someone behind it, tested in late()
			if e.face > 0: n[3] = 1
			if n[3] == 0 and n[1] == 0:
				n[0] = k
				if e.st != "idle": n[1] = 1
				if e.hp < 60: n[2] = 1)
		ok("%s turns" % kind, n[3] == 1 and absf(n[0] * S - Enemy.TURN[kind]) < 0.12 and n[1] == 0 and n[2] == 1, [n, n[0] * S])
	var e := fresh([], "shark", 0.0, 60)
	e.face = -1.0; ok("shark turns", e.turn_to(100, 0.2) and not e.turn_to(100, 0.2) and e.face > 0)

func icon() -> void:   # writes icon.png, the tiger's head
	var sv := SubViewport.new(); sv.size = Vector2i(512, 512); sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var n := Node2D.new(); sv.add_child(n)
	n.draw.connect(func():
		var sb := StyleBoxFlat.new(); sb.bg_color = Color("24485a"); sb.set_corner_radius_all(100); sb.border_color = Color("07090e"); sb.set_border_width_all(10)
		n.draw_style_box(sb, Rect2(12, 12, 488, 488))
		n.draw_circle(Vector2(256, 256), 180, Color("8e101a")))
	var b := Beast.new().setup("tiger"); b.only = "face"; b.jaw = 1.0; b.gore = 0.25
	b.scale = Vector2.ONE * 13; b.position = Vector2(212, 262); sv.add_child(b)
	for k in 5: await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("res://icon.png")
	print("ICON done")

func looks() -> void:
	RenderingServer.render_loop_enabled = false
	var sets := [["fangs", "talons", "wolflegs", "wings"], ["jaws", "paws", "lionlegs", "hide", "tail"], ["mane", "frost", "dragonlegs", "fin", "leotail"]]
	for n in 3:
		fresh(sets[n]); game.zoom = 2.6; game.zoom_to = 2.6; cur = idle();
		await game.wait(0.3); await snap("p%d" % n)
		cur.jump = true; cur.jump_p = true; await game.wait(0.06); cur.jump_p = false; await game.wait(0.12); await snap("p%d_air" % n)
	fresh(["fangs", "jaws", "talons", "paws", "wolflegs", "wings", "tail"]); game.mode = "body"; cur = idle()
	await game.wait(0.2); await snap("menu")
	game.desktop = true; game.pad.dev = "keys"; game.player.can_dash = true; game.mode = "help"; await game.wait(0.1); await snap("help_keys")
	game.pad.dev = "pad"; await game.wait(0.1); await snap("help_pad"); game.desktop = false; game.pad.dev = "touch"; await game.wait(0.1); await snap("help_touch")
	game.mode = "body"
	get_tree().root.size = Vector2i(560, 1100); await game.wait(0.4); await snap("menu_tall"); game.mode = "help"; await game.wait(0.1); await snap("help_tall"); game.mode = "body"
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
	if game.boss == null: for q in game.enemies: if e == null or absf(q.position.x - pl.position.x) < absf(e.position.x - pl.position.x): e = q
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
			if not pl.can_dash: i.x = -signf(d); i.jump_p = pl.floor_ or pl.wall != 0
		elif e.move == "rush": i.x = signf(d) if not pl.floor_ else -signf(d); i.jump_p = (pl.floor_ and absf(d) < 330) or pl.wall != 0
		else:
			i.x = -signf(d)
			if absf(pl.position.x - (game.level.arena.position.x - 48 if d > 0 else game.level.arena.end.x + 48)) < 170:  # cornered: pounce out underneath
				i.x = signf(d); i.dash_p = absf(d) < 200
	else:
		i.x = signf(d) if absf(d) > 118 else (signf(d) if signf(d) != pl.face else 0.0)
		i.atk_p = absf(d) < 150 and think % 14 == 0
		if pl.hp <= 3 and pl.blood >= 33 and absf(d) > 260: i = idle(); i.heal = true
	return i

# Fights a guardian from outside its door, with the parts and lives a player might have by then.
func fight(area: int) -> void:
	# lives, heirlooms, and what is worn over them. "--bare" fights without the heirlooms.
	var load_out: Array = {2: [11, ["sting", "sickle", "giantpaws"], ["wolflegs"]], 3: [15, ["sting", "sickle", "giantpaws"], ["paws", "fangs", "wolflegs"]], 6: [7, [], ["sting"]],
		9: [10, ["sting"], ["sickle", "raplegs"]], 12: [13, ["sting", "sickle"], ["giantpaws", "snowlegs", "packjaws"]], 15: [17, ["sting", "sickle", "giantpaws", "fangs"], ["calipers", "stilts", "shield"]]}[area]
	# "--strong0" to "--strong3": what a careful player may really own by then, all built on Plates and Tyrant Jaws.
	for a in args:
		if a.begins_with("--strong"):
			var k := int(a.trim_prefix("--strong"))
			var ice: String = ["giantpaws", "sabrelegs", "giantpaws", "condorclaws"][k]
			load_out = {12: [14, ["plates", "rexjaws"], [["giantpaws", "packjaws", "blubber"], ["condorclaws", "packjaws", "snowlegs", "blubber"], ["giantpaws", "packjaws", "diretail"], ["giantpaws", "terawings"]][k]],
				3: [18, ["plates", "rexjaws", ice], [["paws", "fangs", "hide", "wolflegs"], ["paws", "jaws", "hide", "leotail"], ["frost", "mane", "hide", "tail"], ["paws", "fangs", "wings"]][k]],
				15: [21, ["plates", "rexjaws", ice, ["paws", "leotail", "mane", "frost"][k]], [["calipers", "lens", "shield", "ribbon", "stilts"], ["calipers", "lens", "vanes", "smoke", "machinelegs"], ["moonhands", "lens", "shield", "ribbon", "stilts"], ["calipers", "brain", "shield", "ribbon", "stilts"]][k]]}[area]
	if "--pack" in args: pack(area, load_out); return
	for skill in [0.2, 0.5, 0.8]:
		var wins := 0
		var secs := 0.0
		var left := 0.0
		for n in 20:
			game.restart(0)
			var pl: Player = game.player
			pl.owned = []; pl.worn = {}; pl.dress()
			for k in load_out[2]: game.gain(k, true)
			if "--bare" not in args: pl.heirs = load_out[1]
			pl.dress(); game.travel(area)
			pl.can_dash = area not in [4, 5, 6]; pl.can_slam = area > 3; pl.can_roar = area > 9; pl.can_twice = area > 12; pl.max_hp = load_out[0]; pl.hp = pl.max_hp
			for e in game.enemies.duplicate(): if not e.boss: game.enemies.erase(e); e.queue_free()
			pl.position = Vector2(game.level.arena.position.x + 60, game.level.arena.end.y)
			game.bot = brain.bind(skill)
			var f := 0
			while game.mode == "play" and f < 60 * 120 and not (game.boss and game.boss.stag > 0):
				var h0 := pl.hp
				game.step(S); f += 1
				if pl.hp < h0:
					var w: String = game.boss.st + " " + game.boss.move
					for s in game.shots: if s[0].distance_to(pl.position) < 70: w = s[2]
					why[w] = why.get(w, 0) + 1
			if game.boss and game.boss.stag > 0: wins += 1
			secs += f * S
			left += game.boss.hp
		print("BOSS %s skill=%.1f wins=%d/20 avg=%.0fs health left %.1f " % [game.boss.kind, skill, wins, secs / 20, left / 20], why)
		why = {}
		await get_tree().process_frame

# Ordinary animals, three at a time: how many lives they cost and how long they last. Not a pass or fail, a measure.
func pack(area: int, load_out: Array) -> void:
	var foes: Array = {2: ["wolf", "leopard", "wolf"], 3: ["lion", "wolf", "leopard"], 6: ["scorp", "pede", "scorp"], 9: ["rap", "carno", "rap"], 12: ["dire", "smilo", "dire"], 15: ["handler", "selenite", "handler"]}[area]
	var lost := 0.0
	var secs := 0.0
	var died := 0
	for n in 20:
		game.restart(0); var pl: Player = game.player
		pl.owned = []; pl.worn = {}; pl.heirs = []; pl.dress()
		for k in load_out[2]: game.gain(k, true)
		pl.heirs = load_out[1]; pl.dress(); game.travel(area)
		pl.can_dash = area != 6; pl.can_slam = true; pl.can_roar = area > 9; pl.can_twice = area > 12; pl.max_hp = load_out[0]; pl.hp = pl.max_hp
		var a: Rect2 = game.level.arena
		var tile := Vector2i(Vector2(a.get_center().x, a.end.y) / 48)
		game.level.spawns = [[foes[0], tile.x, tile.y], [foes[1], tile.x + 3, tile.y], [foes[2], tile.x - 3, tile.y]]
		for e in game.enemies: e.queue_free()
		game.enemies.clear(); game.boss = null
		for k in 3: game.bring(k)
		pl.position = Vector2(a.position.x + 60, a.end.y); game.bot = brain.bind(0.5)
		var f := 0
		while game.mode in ["play", "kill"] and f < 60 * 60 and not game.enemies.is_empty():
			game.step(S); f += 1
			if game.mode == "kill":   # count a finisher as done
				game.mode = "play"
				for e in game.enemies.duplicate(): if e.stag > 0: game.enemies.erase(e); e.queue_free()
		secs += f * S; lost += pl.max_hp - maxi(0, pl.hp); died += int(game.mode == "dead" or pl.hp <= 0)
	print("PACK area %d %s: lives lost %.1f of %d, %.0fs, died %d/20" % [area + 1, load_out[1], lost / 20, load_out[0], secs / 20, died])

# What one frame costs in each area, looking at every animal in turn: script time, draw calls and triangles. perf0-3 take four areas each.
func perf(part: int) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var bare := "--bare" in args   # script time alone, nothing reaches the graphics card
	RenderingServer.render_loop_enabled = not bare; Engine.max_fps = 0
	game.bot = idle
	for area in range(part * 4, part * 4 + 4):
		var sum := [0.0, 0.0, 0.0, 0.0]
		var top := 0.0
		var n := 0
		var t0 := Time.get_ticks_usec()
		game.travel(area)
		for q in game.level.spawns.slice(0, 7):
			at(q[1], q[2]); game.mode = "play"
			for k in (30 if bare else 8):
				var c := (Time.get_ticks_usec() - t0) / 1000.0
				t0 = Time.get_ticks_usec()
				if bare: await get_tree().process_frame
				else: await RenderingServer.frame_post_draw
				game.step(S)
				game.player.position = Level.at(q[1], q[2]); game.player.inv = 9; game.cam = game.player.position
				if k < 3: continue
				n += 1
				top = maxf(top, c)
				sum[0] += c; sum[1] += RenderingServer.viewport_get_measured_render_time_cpu(vp)
				sum[2] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME); sum[3] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("PERF %-24s frame %.1f ms (worst %.1f), render %.1f ms, %d draw calls, %d triangles" % [Level.NAMES[area], sum[0] / n, top, sum[1] / n, sum[2] / n, sum[3] / n])

func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true  # drawing is off between pictures: no GPU here
	for k in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://out/%s.png" % n)
	RenderingServer.render_loop_enabled = false

func at(x: int, y: int) -> void:
	game.player.position = Level.at(x, y); game.player.vel = Vector2.ZERO; game.cam = game.player.position; game.player.inv = 0

func shots(area: int) -> void:
	var inp := {v = idle()}
	game.bot = func(): var r: Dictionary = inp.v; inp.v = r.duplicate(); inp.v.atk_p = false; inp.v.jump_p = false; inp.v.dash_p = false; return r
	if area == 0:
		await game.wait(0.3); await snap("1_title")
		game.saved = {v = 1}; game.mode = "pause"; await game.wait(0.1); await snap("1_pause"); game.saved = {}
	game.player.max_hp = 9; game.player.hp = 7
	var spots: Array = [
		[[33, 28, "wolf"], [62, 12, ""], [105, 28, "lion"]],
		[[27, 31, "shark"], [52, 33, ""], [40, 28, "komodo"], [104, 16, "komodo"]],
		[[27, 28, "leopard"], [47, 16, ""], [74, 20, ""], [108, 28, "polar"]],
		[[30, 28, "komodo"], [66, 13, "lion"], [44, 10, ""], [117, 28, "bear"]],
		[[16, 28, "scorp"], [38, 28, "fly"], [91, 14, ""], [98, 28, "pede"]],
		[[36, 31, "gulper"], [27, 13, ""], [70, 28, ""], [92, 37, "pede"]],
		[[24, 28, ""], [62, 14, ""], [110, 28, "queen"], [127, 28, ""]],
		[[24, 28, "rap"], [41, 22, "ptero"], [67, 16, ""], [104, 28, "carno"]],
		[[28, 34, "mosa"], [68, 9, ""], [111, 28, "carno"]],
		[[26, 28, ""], [76, 28, "rex"], [106, 28, ""], [131, 28, ""]],
		[[23, 28, "dire"], [66, 16, ""], [69, 28, ""], [92, 28, "smilo"]],
		[[24, 28, ""], [70, 14, ""], [93, 32, "seal"], [104, 24, "tera"]],
		[[28, 27, ""], [12, 17, ""], [76, 28, "shortface"], [96, 28, ""]],
		[[20, 28, "flyer"], [32, 24, ""], [46, 16, "handler"], [98, 28, "selenite"]],
		[[27, 28, "handler"], [62, 11, "selenite"], [104, 26, ""], [113, 28, "carno"]],
		[[22, 28, "selenite"], [48, 28, ""], [72, 28, "tripod"]]][area]
	for n in spots.size():
		var k: Array = spots[n]
		game.travel(area); game.mode = "play"; at(k[0], k[1]); game.player.inv = 60
		await game.wait(0.5); await snap("a%d_%d" % [area + 1, n])
		if k[2] == "": continue
		for e in game.enemies.duplicate():
			if e.kind == k[2] and absf(e.position.x - game.player.position.x) < 700:
				e.awake = true; e.hp = 1; game.player.position = e.position - Vector2(e.hw + 20, 0)
				game.hit(e, 1, Vector2.RIGHT)
				if e.stag > 0:
					await game.wait(0.2); game.hit(e, 1, Vector2.RIGHT); await game.wait(1.6)
				else: await game.wait(0.2)
				await snap("a%d_%d_kill" % [area + 1, n])
				break
	print("SHOTS done")
	while game.mode == "kill": await game.wait(0.2)
	if area == 0:   # wide screen, controller prompts, long menus
		get_tree().root.size = Vector2i(1720, 720); game.pad.dev = "pad"; game.desktop = true
		game.travel(0); game.cap_t = 0; game.card_t = 0; game.mode = "play"; await game.wait(0.5); print("pc ", game.mode, game.view, game.pad.btn.menu); await snap("pc_play")
		game.mode = "pause"; await game.wait(0.1); await snap("pc_pause")
		game.saved = {v = 1}; game.mode = "title"; await game.wait(0.1); await snap("pc_title")
		game.gain("fangs", true); game.mode = "body"; await game.wait(0.1); await snap("pc_body")

# The slam, the swamp parts, the heirloom and the way between eras.
func swamp() -> void:
	var pl: Player = game.player
	var high := func(): pl.position.y -= 130; pl.floor_ = false
	var e := fresh([], "croc", 40.0); pl.can_slam = true; high.call()
	drive(40, func(k): cur.dash_p = k == 1); ok("slam hits for 2", e.hp == 18, e.hp)
	e = fresh(["plates"], "croc", 130.0); pl.can_slam = true; high.call()
	drive(40, func(k): cur.dash_p = k == 1); ok("plates: 3, wider", e.hp == 17, e.hp)
	fresh([]); pl.can_slam = true; pl.can_dash = true; high.call()
	drive(3, func(k): cur.dash_p = k == 1); ok("button pounces once learned", pl.dash_t > 0 and not pl.slam)
	fresh([]); pl.can_slam = true; pl.can_dash = true; high.call()
	drive(3, func(k): cur.y = 1.0; cur.dash_p = k == 1); ok("down and pounce slams", pl.slam)
	e = fresh([], "pede", 90.0); e.face = -1; claws(1); ok("plates turn a claw", e.hp == 20, e.hp)
	e = fresh([], "pede", 90.0); e.face = 1; claws(1); ok("not from behind", e.hp == 19, e.hp)
	e = fresh(["queenclaw"], "pede", 90.0); e.face = -1; claws(1); ok("queen's claws cut through", e.hp == 18, e.hp)
	e = fresh([], "pede", 60.0); e.face = -1; pl.can_slam = true; high.call(); drive(40, func(k): cur.dash_p = k == 1; pl.inv = 1.0)
	var a := e.flipped; pl.position.x = e.position.x - 90; claws(1); ok("slam flips it", a > 1 and e.hp == 17, [a, e.hp])
	e = fresh(["pincers"], "wolf", 70.0); claws(1); ok("pincers hold", e.hp == 19 and e.held > 0, e.held)
	e = fresh(["sting"], "croc", 165.0); claws(1); a = e.hp; e = fresh([], "croc", 165.0); claws(1); ok("sting reaches further", a == 19 and e.hp == 20, [a, e.hp])
	fresh(["maw"]); pl.hp = 2
	for k in 2: e = Enemy.new().setup("wolf", pl.position + Vector2(200, 0), game); game.actors.add_child(e); game.enemies.append(e); game.die(e, Vector2.RIGHT)
	ok("maw feeds", pl.hp == 3, pl.hp)
	fresh(["flywings"]); pl.position.y -= 200; pl.floor_ = false; drive(40, func(_k): cur.jump = true); ok("hover", pl.vel.y == 0, pl.vel.y)
	drive(60, func(_k): cur.jump = true); ok("hover ends", pl.floor_)
	fresh(["pedelegs"])
	game.travel(3); for q in game.enemies: q.queue_free()
	game.enemies.clear(); pl.position = Level.at(53, 28); pl.vel = Vector2.ZERO; pl.floor_ = true
	drive(110, func(_k): cur.x = 1.0); var y0 := pl.position.y; ok("walks into a wall and climbs", y0 < 26.5 * 48, y0 / 48)
	drive(60, func(_k): pass); ok("hangs still", pl.position.y == y0 and pl.cling == 1)
	drive(10, func(_k): cur.y = 1.0); ok("crawls down", pl.position.y > y0 + 15)
	drive(12, func(k): cur.jump = true; cur.jump_p = k == 0); ok("jumps off", pl.cling == 0 and pl.vel.x < 0 and pl.vel.y < 0, pl.vel)
	game.travel(4); var near: int = game.enemies.size(); game.travel(5); ok("walking into an area finds everything there", near == 9 and game.enemies.size() == 10 and game.due.is_empty())
	# resting brings everything back, near ones once there is room
	for area in Level.NAMES.size():
		for n in 2:
			game.felled = []; game.den = 0; game.travel(area); game.mode = "play"; game.bot = func(): return cur
			var all: int = game.level.spawns.size()
			for q in game.enemies: q.queue_free()
			game.enemies.clear(); game.rested = -1
			if n == 1: game.enemies.append(game.bring(0)); game.enemies.pop_back()   # one survivor
			pl.position = game.level.dens[-1]; pl.floor_ = true; game._places()
			var back: int = game.enemies.size(); var wait: int = game.due.size()
			pl.position = Vector2(-3000, 0); game.returning()
			ok("area %d all return" % [area + 1], back + wait == all and game.enemies.size() == all and game.due.is_empty(), "%d at once, %d after" % [back, wait])
	e = fresh(["eyes"], "wolf", 120.0); e.st = "wind"; e.tm = 0.1; drive(2, func(_k): pass); ok("eyes slow danger", pl.slow > 0)
	# rotten wood
	game.restart(4); for q in game.enemies: q.queue_free()
	game.enemies.clear(); game.bot = func(): return cur
	pl.position = Level.at(96, 14); drive(20, func(_k): pass); ok("rotten floor holds", pl.floor_ and pl.position.y == 14 * 48)
	pl.can_slam = true; drive(80, func(k): cur.jump = true; cur.jump_p = k == 0; cur.dash_p = k == 18); ok("slam goes through it", pl.position.y > 20 * 48, pl.position.y / 48)
	game.restart(4); pl.position = game.level.shrine; game._places(); ok("learns the slam", pl.can_slam and not pl.can_dash)
	# vents
	game.travel(5); var burnt := [false]; pl.position = Level.at(70, 28); pl.hp = 5; for q in game.enemies: q.queue_free()
	game.enemies.clear(); drive(220, func(_k): burnt[0] = burnt[0] or pl.hp < 5); ok("vents burn", burnt[0] and pl.hp >= 3, pl.hp)
	# the queen's door, her brood, and what comes after
	game.save_path = "user://test2.json"
	game.travel(6); pl.max_hp = 8; pl.hp = 8; var b: Enemy = game.boss
	pl.position = Level.at(103, 28); game._places(); ok("queen wakes", b.awake and game.level.shut)
	game.hatch(b.position); ok("brood", game.enemies[-1].hp == 1 and not game.enemies[-1].big())
	b.awake = false; game.boss = null; game.level.shut = false
	pl.owned = []; pl.worn = {}; for k in ["queenclaw", "flywings", "eyes"]: game.gain(k, true)
	cur = idle(); pl.position = game.level.exit_.get_center(); game.step(S); ok("asks what to keep", game.mode == "heir")
	cur.spot = game.body.shut().get_center(); game.step(S); cur = idle(); game.step(S); ok("not yet", game.mode == "play")
	pl.position = game.level.exit_.get_center(); game.step(S)
	cur.spot = game.body.boxes().flywings.get_center(); game.step(S); ok("first tap marks", game.mode == "heir" and game.body.pick == "flywings"); game.step(S)
	ok("reborn as a raptor", game.mode == "pass" and game.level.idx == 7 and pl.art.kind == "raptor" and pl.position.distance_to(game.level.dens[0]) < 5)
	ok("one part, moves and hearts", pl.worn.is_empty() and pl.owned == ["flywings"] and pl.has("flywings") and pl.can_slam and pl.max_hp == 8, pl.owned)
	ok("body screen shows it among the new", game.body.boxes().has("flywings") and game.body.boxes().has("pwings") and not game.body.boxes().has("eyes"))
	var d: Dictionary = game.read_save(); pl.owned = []; pl.worn = {}; game.restart(); game.load_save(d)
	ok("heirloom survives a reload", pl.has("flywings") and pl.heirs == ["flywings"] and pl.can_slam and game.level.idx == 7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path)); game.save_path = ""
	cur = idle(); cur.jump_p = true; game.mode = "pass"; game.pass_t = 1.0; game.step(S); ok("tap skips the wait", game.mode == "play")
	pl.position.x = 20; game._places(); ok("no way back between eras", game.level.idx == 7)

func eras() -> void:   # pictures: swamp parts on both bodies, the heirloom choice, the screen between eras, two hunts on the title
	RenderingServer.render_loop_enabled = false
	var sets := [["maw", "pincers", "pedelegs", "flywings", "sting"], ["eyes", "queenclaw", "plates", "eeltail"], []]
	for n in 6:
		fresh(sets[n % 3]); game.player.art.setup("amph" if n < 3 else "tiger"); game.zoom = 2.6; game.zoom_to = 2.6; cur = idle()
		await game.wait(0.3); cur.atk_p = n % 3 == 0; await game.wait(0.05); cur.atk_p = false; await snap("e%d" % n)
	game.restart(6); game.pad.dev = "touch"
	for k in ["maw", "eyes", "pincers", "queenclaw", "pedelegs", "flywings", "sting"]: game.gain(k, true)
	game.mode = "heir"; game.body.pick = "flywings"; await game.wait(0.1); await snap("heir")
	game.player.max_hp = 8; game.player.can_slam = true; game.ascend("flywings"); await game.wait(1.6); await snap("pass")
	for k in ["wings", "hide", "fin"]: game.gain(k, true)
	game.mode = "body"; await game.wait(0.1); await snap("heir_body")
	get_tree().root.size = Vector2i(560, 1100); await game.wait(0.3); await snap("heir_body_tall")
	game.restart(6); game.player.owned = []; for k in ["maw", "eyes", "pincers", "queenclaw", "pedelegs", "flywings", "sting"]: game.gain(k, true)
	game.mode = "heir"; await game.wait(0.1); await snap("heir_tall")
	game.player.max_hp = 12; game.player.can_slam = true; game.mode = "play"; game.card_t = 0; await game.wait(0.1); await snap("play_tall")
	get_tree().root.size = Vector2i(1280, 720); await game.wait(0.3)
	game.saved = {v = 1, other = {area = 4}}; game.respawn(); game.card_t = 0; game.mode = "title"; await game.wait(0.1); await snap("title_saved")

# Everything the last three eras added: parts, moves, tar, fire, the way on and the ending.
func late() -> void:
	var pl: Player = game.player
	var a := 0.0
	var e := fresh(["horns"], "croc", 90.0); pl.can_dash = true; drive(20, func(q): cur.dash_p = q == 0); ok("horns", e.hp == 18 and e.held > 0, e.hp)
	e = fresh(["rexjaws"], "croc")
	for n in 4: pl.position.x = e.position.x - 70; claws(1)
	ok("rexjaws: 1 1 1 5", e.hp == 12, e.hp)
	e = fresh(["sickle"], "croc"); e.max_hp = 20; claws(1); a = e.hp; pl.position.x = e.position.x - 70; claws(1); ok("sickle", a == 17 and e.hp == 16, [a, e.hp])
	ok("raplegs", dist(["raplegs"]) > dist([]) * 1.08 and top(["raplegs"]) > top([]) * 1.08)
	ok("snowlegs", dist(["snowlegs"]) > dist([]) * 1.12); ok("stilts", top(["stilts"]) > top([]) * 1.35, [top([]), top(["stilts"])])
	fresh(["pwings"]); pl.position.y -= 330; pl.floor_ = false; drive(40, func(_k): cur.jump = true; cur.x = 1.0); ok("pwings", pl.vel.y <= 145 and pl.vel.x > 400, pl.vel)
	fresh(["terawings"]); pl.position.y -= 100; pl.floor_ = false; pl.flaps = 3; pl.coyote = 0; var n := [0]
	drive(100, func(k): cur.jump_p = k % 18 == 0; cur.jump = true; if cur.jump_p and pl.flaps > 0 and not pl.floor_: n[0] += 1)
	ok("terawings: three beats", n[0] == 3, n[0])
	e = fresh(["mosatail"], "croc", -70.0); claws(1); ok("mosatail", e.hp == 18, e.hp)
	e = fresh(["sabres"], "croc"); e.hp = 6; e.max_hp = 20; claws(1); ok("sabres", e.stag > 0, e.hp)
	e = fresh(["packjaws"], "croc"); pl.fury = 5; claws(1); ok("packjaws", e.hp == 18, e.hp)
	e = fresh(["giantpaws"], "croc"); claws(1); ok("giantpaws", e.hp == 17, e.hp)
	e = fresh(["calipers"], "croc", 130.0); claws(1); ok("calipers reach", e.hp == 18, e.hp)
	fresh(["blubber"]); pl.hp = 2; pl.blood = 100; drive(50, func(_k): cur.heal = true); ok("blubber", pl.hp == 4, pl.hp)
	e = fresh(["lens"], "croc", 230.0); claws(1); ok("lens", e.hp == 19, e.hp)
	e = fresh(["ribbon"], "croc"); claws(1); ok("ribbon", pl.blood == 17, pl.blood)
	fresh(["shield"]); game.hurt(Vector2.RIGHT); a = pl.hp; pl.inv = 0; pl.shell_cd = 0; game.hurt(Vector2.RIGHT); ok("shield", a == 5 and pl.hp == 5, pl.hp)
	# heirlooms are always on, and add to a worn part of the same slot
	e = fresh([], "croc"); game.gain("giantpaws", true); pl.heirs = ["giantpaws"]; pl.worn = {}; pl.dress(); game.gain("queenclaw", true)
	ok("both on", pl.has("giantpaws") and pl.has("queenclaw") and pl.worn == {claws = "queenclaw"} and pl.art.graft.claws == ["giantpaws", "queenclaw"], pl.worn)
	claws(1); ok("both hit", e.hp == 16, e.hp)
	pl.wear("giantpaws"); ok("cannot take an heirloom off", pl.has("giantpaws") and pl.worn == {claws = "queenclaw"})
	e = fresh(["jaws", "rexjaws"], "croc", 70.0, 40); pl.heirs = ["jaws"]; pl.wear("jaws"); pl.worn = {head = "rexjaws"}
	var bites: Array = []
	for q in 11: pl.position = Vector2(e.position.x - 70, e.position.y); pl.combo = q; a = e.hp; claws(1); bites.append(int(a - e.hp))
	e = fresh(["giantpaws", "sickle"], "croc"); e.max_hp = 20; pl.heirs = ["giantpaws"]; pl.worn = {claws = "sickle"}; claws(1); ok("what a part says is what it adds", e.hp == 15, e.hp)
	ok("two jaws keep their own count", bites == [1, 1, 3, 5, 1, 3, 1, 5, 3, 1, 1], bites)
	fresh(["hide", "shield"]); pl.heirs = ["hide"]; pl.worn = {back = "shield"}; pl.hp = 5
	for q in 3: pl.inv = 0; game.hurt(Vector2.RIGHT)
	ok("hide and shell each block one", pl.hp == 4, pl.hp)
	fresh([]); pl.owned = ["plates", "pwings", "horns"]; pl.heirs = ["plates"]; pl.worn = {back = "plates"}; game.save_game(); var old: Dictionary = game.saved.duplicate(true); game.load_save(old)
	game.travel(9); ok("guardians grow with heirlooms", game.boss.hp == 64 and game.boss.max_hp == 64, game.boss.hp); game.travel(0)
	ok("0.7 save: heirloom on, slot refilled", pl.has("plates") and pl.worn == {back = "pwings"}, pl.worn)
	game.mode = "heir"; game.body.pick = "pwings"; cur = idle(); cur.spot = game.body.boxes().plates.get_center(); game.step(S)
	ok("a kept part is no choice", game.mode == "heir" and game.body.pick == "pwings")
	game.body.pick = "plates"; cur = idle(); cur.ok = true; game.step(S); ok("not with a button either", game.mode == "heir"); game.mode = "play"
	# moves
	e = fresh([], "wolf", 150.0); pl.can_dash = true; pl.can_roar = true; drive(3, func(k): cur.y = -1.0; cur.dash_p = k == 0); ok("roar holds", e.held > 1 and pl.dash_t <= 0, e.held)
	for can in [false, true]:
		e = fresh([], "wolf", 25.0); pl.can_deflect = can; pl.inv = 0; e.st = "act"; e.tm = 9; e.move = "none"
		drive(1, func(_k): cur.atk_p = true); drive(1, func(_k): pass); ok("turn a blow %s" % can, pl.hp == (5 if can else 4), pl.hp)
	e = fresh([], "croc", 260.0); pl.can_deflect = true; pl.inv = 0; game.shots.append([pl.position + Vector2(75, -26), Vector2(-430, 0), "bolt", 2.0]); drive(60, func(k): cur.atk_p = k == 0); ok("bolt goes back", pl.hp == 5 and e.hp == 17, [pl.hp, e.hp])
	var air: Array = []
	for can in [false, true]:
		fresh([]); pl.can_dash = true; pl.can_twice = can; pl.position = Level.at(26, 21); pl.floor_ = false; pl.dash_ok = true; pl.twice = can; n = [0]
		drive(40, func(k): cur.dash_p = k in [0, 30]; if pl.dash_t > 0.19: n[0] += 1)
		air.append(n[0])
	ok("pounces twice in the air", air[1] > air[0], air)
	e = fresh([], "selenite", 100.0); e.face = -1; claws(1); a = e.hp; pl.can_roar = true; game.bellow(pl); pl.position.x = e.position.x - 90; claws(1); ok("disc turns claws until it is roared at", a == 20 and e.hp == 19, [a, e.hp])
	e = fresh([], "rex", -200.0, 60); game.restart(0); game.travel(9); var b: Enemy = game.boss
	pl.position = Vector2(b.position.x - 200, b.position.y); b.awake = true; b.face = 1; b.cd = 0; drive(3, func(_k): pl.inv = 1.0); ok("tyrant swings its tail behind it", b.move == "tail" and b.st == "wind")
	# the places
	clear(11); pl.position = Level.at(24, 28); pl.floor_ = false; pl.safe = Level.at(20, 28); pl.hp = 5; drive(100, func(_k): pass); ok("tar drags you under", pl.hp == 4 and pl.position.x < 21 * 48, [pl.hp, pl.position / 48])
	pl.position = Level.at(24, 28); pl.inv = 0; drive(40, func(k): cur.jump = k > 20; cur.jump_p = k == 21; cur.x = 1.0); ok("or you jump out", pl.position.y < 27.5 * 48, pl.position.y / 48)
	e = Enemy.new().setup("dire", Level.at(24, 28) + Vector2(24, 0), game); game.actors.add_child(e); game.enemies.append(e); pl.position = Level.at(30, 28); drive(120, func(_k): pl.inv = 1.0); ok("tar takes wolves", e not in game.enemies)
	clear(10); pl.position = Level.at(69, 28); pl.can_dash = true; pl.can_roar = true; drive(3, func(k): cur.y = -1.0; cur.dash_p = k == 0); ok("roar breaks the ice", not game.level.solid(Vector2(72.5, 25) * 48))
	clear(9); pl.position = Level.at(30, 28); game.sky_t = 0; drive(2, func(_k): pass); ok("the sky falls", game.shots.any(func(s): return s[2] == "meteor")); drive(240, func(_k): pl.inv = 1.0); ok("and lands", game.shots.size() < 4, game.shots.size())
	game.boss = null; pl.position = Level.at(98, 28); pl.max_hp = 9; pl.hp = 9; drive(300, func(_k): pass); ok("fire catches the slow", pl.hp < 9 and pl.hp > 3, pl.hp)
	clear(9); game.boss = null; pl.can_dash = true; pl.max_hp = 9; pl.hp = 9; pl.position = Level.at(98, 28)
	drive(900, func(k): cur.x = 1.0; cur.jump = true; cur.jump_p = pl.floor_ and (pl.wall != 0 or not (game.level.solid(pl.position + Vector2(70, 10)) or game.level.solid(pl.position + Vector2(70, 98))))); ok("the fast get away", game.mode == "heir" or game.level.idx != 9 or pl.position.x > 132 * 48, [pl.position.x / 48, pl.hp])
	clear(13); pl.position = Level.at(32, 28); drive(150, func(_k): pass); ok("light lifts you", pl.position.y < 13 * 48, pl.position.y / 48)
	# every era leads to the next, and the last ends the hunt
	game.restart(); pl.owned = []; pl.worn = {}; pl.heirs = []
	var gifts := {4: "slam", 7: "dash", 10: "roar", 0: "deflect", 13: "twice"}
	for k in Level.ERAS.size():
		var era: Dictionary = Level.ERAS[k]
		ok("%s: body and move" % era.id, game.level.idx == era.areas[0] and pl.art.kind == era.body and game.level.gift == gifts[era.areas[0]] and not pl.knows(game.level.gift), [game.level.idx, game.level.gift])
		pl.position = game.level.shrine; game._places(); ok("learned", pl.knows(gifts[era.areas[0]]))
		for q in era.areas.slice(1): pl.position = game.level.exit_.get_center(); game._places()
		var id: String = Parts.ALL.keys().filter(func(p): return Parts.era(p) == era.id and not pl.worn.has(Parts.ALL[p].slot))[0]
		game.gain(id, true)
		if k < 4: pl.position = game.level.exit_.get_center(); game._places(); ok("era ends with a choice", game.mode == "heir", game.level.idx); game.ascend(id); game.mode = "play"
	ok("heirlooms leave every slot free but the last part's", pl.worn.size() == 1 and pl.heirs.all(func(k): return pl.has(k)), pl.worn)
	ok("four heirlooms, five moves", pl.heirs.size() == 4 and pl.can_dash and pl.can_slam and pl.can_roar and pl.can_deflect and pl.can_twice, pl.heirs)
	game.save_path = "user://test3.json"; game.save_game(); var d: Dictionary = game.read_save(); game.restart(); game.load_save(d)
	ok("all of it saved", pl.can_roar and pl.can_deflect and pl.can_twice and game.level.idx == 15 and pl.heirs.size() == 4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path)); game.save_path = ""
	# an old modern hunt that had already beaten Old Ruin can go on
	game.load_save({v = 1.0, area = 3.0, den = 1.0, owned = ["paws"], worn = {claws = "paws"}, dash = true, max_hp = 9.0, felled = ["3:9"], hearts = [], clock = 1.0, kills = 1.0, deaths = 0.0, luck = 0.0})
	ok("old finished hunt goes on", game.boss == null and game.goes_on() and not pl.can_roar)
	for k in Parts.ALL: ok("part %s can drop" % k, Parts.CHANCE.get(Parts.ALL[k].from, 0) > 0 and Level.ERAS.any(func(q): return q.id == Parts.era(k)) and Level.ERAS.filter(func(q): return q.id == Parts.era(k))[0].areas.any(func(i): game.level.load_area(i); return game.level.spawns.any(func(q): return q[0] == Parts.ALL[k].from)))

# 0.9: the second part for every slot.
func extras() -> void:
	var pl: Player = game.player
	game.bot = func(): return cur
	for q in Level.ERAS: for s in Parts.SLOTS: ok("two %s parts in %s" % [s, q.id], Parts.ALL.keys().filter(func(k): return Parts.era(k) == q.id and Parts.ALL[k].slot == s).size() >= 2)
	var e2 := fresh(["scorplegs"], "croc"); pl.vel = Vector2.ZERO; game.hurt(Vector2.RIGHT); ok("scorpion legs hold", pl.vel == Vector2.ZERO and pl.hp == pl.max_hp - 1)
	for id in ["", "spines"]:
		e2 = fresh([id] if id else [], "croc"); var was: int = e2.hp; e2.position.x = pl.position.x + 70; game.hurt(Vector2.LEFT); ok("spines %s" % id, was - e2.hp == (3 if id else 0), was - e2.hp)
	fresh(["fan"]); var miss := 0
	for n in 500: pl.inv = 0; pl.hp = 5; game.hurt(Vector2.RIGHT); miss += int(pl.hp == 5)
	ok("fan", miss > 60 and miss < 145, miss)
	for id in ["", "condorclaws"]:
		e2 = fresh([id] if id else [], "croc"); e2.hp = 4; e2.max_hp = 20; game.hit(e2, 1, Vector2.RIGHT); ok("condor talons %s" % id, e2.hp == (2 if id else 3), e2.hp)
	var far: Array = []
	for id in ["", "sabrelegs"]:
		fresh([id] if id else []); pl.can_dash = true; pl.position.x = Level.at(26, 28).x; var x0: float = pl.position.x; drive(25, func(q): cur.dash_p = q == 0); far.append(pl.position.x - x0)
	ok("sabretooth legs", far[1] > far[0] * 1.15, far)
	fresh(["diretail"], "wolf"); game.hit(game.enemies[0], 99, Vector2.RIGHT); ok("dire tail", pl.blood >= 27, pl.blood)
	var cds: Array = []
	for id in ["", "moonhands", "calipers", "giantpaws"]: fresh([id] if id else []); drive(1, func(_q): cur.atk_p = true); cds.append(pl.atk_cd)
	ok("claw speeds", cds[1] < cds[0] and cds[2] > cds[0] and cds[3] > cds[2], cds)
	var ys: Array = []
	for id in ["", "condortail"]:
		fresh([id] if id else []); pl.position.y -= 200; pl.floor_ = false; pl.vel.y = 0; var y0: float = pl.position.y; drive(15, func(q): cur.atk_p = q == 0); ys.append(pl.position.y - y0)
	ok("condor tail hangs", ys[1] < ys[0] * 0.5, ys)
	for id in ["", "machinelegs"]:
		e2 = fresh([id] if id else [], "croc"); var h0: int = e2.hp; e2.position.x = pl.position.x + 60; pl.inv = 9; pl.position.y -= 220; pl.floor_ = false; drive(60, func(_q): pass); ok("machine legs %s" % id, h0 - e2.hp == (1 if id else 0), h0 - e2.hp)
	for id in ["", "vanes"]:
		fresh([id] if id else []); pl.can_dash = true; pl.can_twice = false; pl.position.y -= 230; pl.floor_ = false; pl.dash_ok = true; pl.twice = false; pl.extra = pl.count(["vanes"])
		var n2 := 0
		for k in 3:
			pl.dash_cd = 0; pl.dash_t = 0; pl.vel.y = 0; drive(1, func(_q): cur.dash_p = true); n2 += int(pl.dash_t > 0)
		ok("vanes %s" % id, n2 == (2 if id else 1), n2)
	fresh(["smoke"], "croc"); pl.can_dash = true; drive(2, func(q): cur.dash_p = q == 0); ok("smoke stays", game.shots.any(func(s): return s[2] == "puff"))
	fresh([]); pl.heirs = ["plates", "rexjaws", "giantpaws", "paws"]; ok("blows grow", game.force(false) == 2 and game.force(true) == 3 and game.pace() > 1.2); pl.heirs = []; ok("but not at first", game.force(false) == 1 and is_equal_approx(game.pace(), 1))

func clear(area: int) -> void:
	game.restart(0); game.travel(area); game.mode = "play"; game.bot = func(): return cur
	for q in game.enemies: q.queue_free()
	game.enemies.clear(); game.player.inv = 0; game.player.wall = 0

func later() -> void:   # pictures: the new bodies wearing parts, a late body screen, help and the fire
	RenderingServer.render_loop_enabled = false
	var sets := [["horns", "sickle", "raplegs", "pwings", "mosatail"], ["rexjaws", "pincers", "wolflegs", "wings", "eeltail"], ["sabres", "giantpaws", "snowlegs", "terawings"], ["rexjaws", "blubber", "calipers", "stilts", "ribbon"], ["lens", "calipers", "stilts", "shield", "ribbon"], ["packjaws", "sickle", "pedelegs", "pwings", "sting"]]
	sets += [["wingclaws", "bullegs", "spines", "fan"], ["condorclaws", "sabrelegs", "condortail"], ["brain", "moonhands", "machinelegs", "vanes", "smoke"], ["scorplegs", "diretail"], ["scorplegs", "spines", "smoke", "brain", "wingclaws"]]
	for n in sets.size():
		fresh(sets[n]); game.player.art.setup(["raptor", "raptor", "sabre", "sabre", "apex", "apex", "raptor", "sabre", "apex", "raptor", "amph"][n]); game.zoom = 2.6; game.zoom_to = 2.6; cur = idle()
		await game.wait(0.3); await snap("l%d" % n)
	var both := [["maw", "horns"], ["plates", "sickle", "pwings", "queenclaw", "rexjaws"], ["flywings", "pwings", "giantpaws", "wings", "talons", "mane"], ["sting", "mosatail", "snowlegs", "leotail", "lionlegs", "jaws"], ["pedelegs", "rexjaws", "terawings", "pincers", "shield", "calipers", "ribbon"]]
	for n in 5:   # heirlooms, all but the last few, and what is worn over them
		fresh([]); var pl: Player = game.player; pl.owned = both[n].duplicate(); pl.heirs = both[n].slice(0, [1, 1, 2, 3, 4][n]); pl.worn = {}
		for id in both[n].slice(pl.heirs.size()): pl.worn[Parts.ALL[id].slot] = id
		pl.dress(); pl.art.setup(["raptor", "raptor", "sabre", "tiger", "apex"][n]); game.zoom = 2.6; game.zoom_to = 2.6; cur = idle()
		await game.wait(0.3); await snap("h%d" % n)
	game.restart(13); game.player.owned = []; game.player.worn = {}
	for k in ["maw", "horns", "sabres", "fangs", "lens", "calipers", "stilts", "shield", "ribbon"]: game.gain(k, true)
	for k in ["can_dash", "can_slam", "can_roar", "can_deflect", "can_twice"]: game.player.set(k, true)
	game.player.heirs = ["maw", "horns", "sabres", "fangs"]; game.player.worn.erase("head"); game.player.wear("lens")
	game.pad.dev = "touch"; game.mode = "body"; await game.wait(0.1); await snap("late_body"); game.mode = "help"; await game.wait(0.1); await snap("late_help"); print("help ends ", game.help.foot, " of ", game.view.y)
	game.player.max_hp = 21; game.player.hp = 19; game.mode = "play"; await game.wait(0.1); await snap("late_hud")
	for k in [7]:
		game.restart(k); game.player.owned = ["plates"]; game.player.worn = {}; game.player.heirs = ["plates"]
		for id in ["horns", "sickle", "raplegs", "pwings", "rexjaws", "mosatail"]: game.gain(id, true)
		game.mode = "heir"; game.body.pick = "pwings"; game.pad.used = false; await game.wait(0.1); await snap("late_choice")
	for k in [4, 13, 10, 7]:
		game.restart(k); game.player.owned = []; game.player.worn = {}
		for id in Parts.ALL: if Parts.era(id) == Level.era_id(k): game.gain(id, true)
		game.mode = "body"; await game.wait(0.1); await snap("late_parts%d" % k)
	get_tree().root.size = Vector2i(560, 1100); await game.wait(0.3); game.mode = "help"; await game.wait(0.1); await snap("late_help_tall"); game.mode = "heir"; await game.wait(0.1); await snap("late_heir_tall"); game.mode = "play"; game.player.max_hp = 21; game.card_t = 0; await game.wait(0.1); await snap("late_tall")
	get_tree().root.size = Vector2i(1280, 720); await game.wait(0.3)
	clear(9); game.boss = null; cur = idle(); game.player.position = Level.at(103, 28); game.player.inv = 60; await game.wait(1.2); await snap("late_fire")
	clear(3); at(130, 28); game.boss = null; await game.wait(0.4); await snap("late_beam")

# Walks every leg shape and checks that planted feet stay near where they were put and lifted ones swing forward. Pictures of the tripod's steps.
func gaits() -> void:
	for kind in Beast.SPEC:
		var b := Beast.new().setup(kind); b.run = 1.0
		var bad := 0
		for k in 60:
			b.ph = k * 0.1; var p := b.gait(b.ph, 10, 10); b.ph += 0.01; var q := b.gait(b.ph, 10, 10)
			if (p.y < -0.5 and q.x < p.x) or (p.y > -0.01 and q.y > -0.01 and q.x > p.x + 0.001): bad += 1
		if bad > 0: ok("%s feet" % kind, false, bad)
		b.free()
	for kind in ["tripod", "handler", "selenite", "rex", "wolf", "scorp"]:
		var e := fresh([], kind, 420.0, 60); game.boss = null; e.awake = true; e.st = "idle"; e.face = -1
		var x0 := e.position.x; var p0 := e.art.ph
		drive(20, func(_k): e.cd = 9; game.player.inv = 1.0; game.player.position.x = e.position.x - 330)
		ok("%s steps forward as it walks forward" % kind, e.position.x < x0 - 5 and e.art.ph > p0, [x0 - e.position.x, e.art.ph - p0])
	fresh([]); var ph: float = game.player.art.ph; drive(20, func(_k): cur.x = -1.0); ok("player too, facing left", game.player.art.ph > ph)
	if DisplayServer.get_name() == "headless": return
	RenderingServer.render_loop_enabled = false
	var row: Array = []
	fresh([]); game.boss = null
	for q in [["tripod", -230], ["rex", 60], ["handler", 250], ["selenite", 340], ["tiger", 440], ["raptor", -400]]:
		var b := Beast.new().setup(q[0]); b.position = game.player.position + Vector2(q[1], 0); game.actors.add_child(b); row.append(b)
	game.player.visible = false; drive(90, func(_k): pass); game.card_t = 0
	for k in 6:
		for b in row: b.ph = k * (0.56 if b.kind == "tripod" else 1.05); b.run = 0.8; b.queue_redraw()
		await snap("gait%d" % k)
