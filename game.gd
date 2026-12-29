extends Node2D
# Apex: a side-on hunt. Runs the world, the camera, combat, executions and the on-screen display.
const T := 48.0
var level: Level
var player: Player
var fx: Fx
var sfx: Sfx
var pad: Pad
var world: Node2D
var hud: Hud
var body: Body
var actors: Node2D
var enemies: Array = []
var loot: Array = []       # dropped body parts: {id, n (its picture), vel, life}
var luck := 0.0
var shots: Array = []      # rocks and shockwaves: [pos, vel, kind, life]
var mode := "title"        # title, play, body, kill, dead, won
var den := 0
var cam := Vector2.ZERO
var zoom := 1.0
var zoom_to := 1.0
var focus = null
var shake := 0.0
var caption := ""
var cap_t := 0.0
var hint := ""
var hint_t := 0.0
var red := 0.0
var boss: Enemy
var clock := 0.0
var kills := 0
var deaths := 0
var bear_dead := false
var view := Vector2(1280, 720)
var f_body: Font = preload("res://fonts/body.ttf")
var f_head: Font = preload("res://fonts/head.ttf")
var f_gore: Font = preload("res://fonts/gore.ttf")
var bot: Callable          # tests drive the player through this
var frozen := 0.0
var glow: GradientTexture2D

class Back extends Node2D:
	var game
	func _draw() -> void:
		var v: Vector2 = game.view
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), v, Vector2(0, v.y)]), PackedColorArray([Color("0f1b27"), Color("0f1b27"), Color("3a6270"), Color("3a6270")]))
		var hz := v.y * (0.5 if v.x > v.y else 0.42)
		for g in 3:  # drifting light
			draw_texture_rect(game.glow, Rect2(fposmod(g * 640.0 - game.cam.x * 0.06, v.x + 900) - 700, hz - 420, 900, 760), false, Color(0.45, 0.78, 0.85, 0.17))
		for l in 3:
			var par: float = [0.12, 0.27, 0.5][l]
			var c: Color = [Color("315360"), Color("213c49"), Color("142733")][l]
			var gap: float = [430.0, 560.0, 820.0][l]
			var sc: float = [0.7, 1.05, 1.6][l]
			var off: float = game.cam.x * par
			var by: float = hz + 100 + l * 45 - (game.cam.y - 1250) * par * 0.6
			for i in range(int(off / gap) - 1, int((off + v.x) / gap) + 2):
				var r := absf(fposmod(sin(i * 12.9 + l * 4.1) * 437.5, 1.0))
				var p := Vector2(i * gap - off + r * 180, by)
				if r < 0.55:  # a giant's ribcage
					for k in 6:
						var x := p.x + k * 46 * sc
						var h := (190 - absf(k - 2.5) * 26) * sc
						draw_arc(Vector2(x, p.y - h * 0.3), h * 0.62, -PI * 0.55, PI * 0.5, 16, c, 11 * sc, true)
					draw_line(p + Vector2(-60, -118) * sc, p + Vector2(270, -128) * sc, c, 17 * sc, true)
				else:  # dead tree
					draw_colored_polygon(PackedVector2Array([p + Vector2(-20, 400) * sc, p + Vector2(-9, -300) * sc, p + Vector2(7, -300) * sc, p + Vector2(26, 400) * sc]), c)
					for k in 5:
						var s := 1 if k % 2 else -1
						var a := p + Vector2(0, -60 - k * 52) * sc
						var b := a + Vector2(s * (110 - k * 12), -70) * sc
						draw_line(a, b, c, (10 - k) * sc, true); draw_line(b, b + Vector2(s * 26, -48) * sc, c, 4 * sc, true)
			draw_rect(Rect2(0, by + 130, v.x, v.y), Color(c, 0.75))

class Front extends Node2D:
	var game
	func _draw() -> void:
		var lv: Level = game.level
		for i in lv.dens.size():  # dens: a bed of bones that glows when it is your den
			var p := lv.dens[i]
			if game.den == i: draw_texture_rect(game.glow, Rect2(p - Vector2(150, 170), Vector2(300, 260)), false, Color(1, 0.62, 0.3, 0.4))
			for k in 7: draw_line(p + Vector2(-44 + k * 14, -2), p + Vector2(-52 + k * 17, -15 - (k % 3) * 7), Color("cfc9b4"), 5.0, true)
			draw_arc(p + Vector2(0, -2), 52, PI, TAU, 20, Color("8f8c7c"), 6.0, true)
		if not game.player.can_dash:
			var p := lv.shrine + Vector2(0, -46 + sin(game.clock * 2) * 6)
			draw_texture_rect(game.glow, Rect2(p - Vector2(130, 130), Vector2(260, 260)), false, Color(1, 0.75, 0.3, 0.7))
			for k in 3: draw_line(p + Vector2(-18 + k * 14, -20), p + Vector2(-8 + k * 14, 20), Color("ffd98a"), 6.0, true)
		for s in lv.signs if game.mode == "play" and game.cap_t <= 0 else []:
			var near := clampf(1.6 - absf(game.player.position.x - s[0].x) / 330.0, 0, 1)
			if near > 0: draw_string(game.f_body, s[0] - Vector2(250, 0), s[1] if game.pad.used else s[2], HORIZONTAL_ALIGNMENT_CENTER, 500, 27, Color(0.92, 0.96, 0.95, near))
		if lv.gate_shut:
			for k in 4: draw_line(Vector2((Level.GATE_X + 0.15 + k * 0.24) * 48, 24 * 48), Vector2((Level.GATE_X + 0.1 + k * 0.26) * 48, 28 * 48 + 4), Color("cfc9b4"), 9.0, true)
		for s in game.shots:
			if s[2] == "rock":
				draw_circle(s[0], 20, Color("07090e")); draw_circle(s[0], 17, Color("52656e")); draw_circle(s[0] + Vector2(-5, -5), 7, Color("7b929c"))
			else:
				for k in 4: draw_colored_polygon(PackedVector2Array([s[0] + Vector2(k * 13 - 30, 0), s[0] + Vector2(k * 13 - 12, 0), s[0] + Vector2(k * 13 - 21 + signf(s[1].x) * 8, -22 - 18 * absf(sin(game.clock * 20 + k)))]), Color("cfe6ea"))
		for l in game.loot:
			var p: Vector2 = l.n.position
			draw_texture_rect(game.glow, Rect2(p - Vector2(80, 80), Vector2(160, 160)), false, Color(1, 0.8, 0.35, 0.6 + 0.2 * sin(game.clock * 5)))
			draw_string(game.f_body, p + Vector2(-120, -44), Parts.ALL[l.id].name, HORIZONTAL_ALIGNMENT_CENTER, 240, 25, Color("ffe2a6"))
		for e in game.enemies:
			if e.stag > 0 and game.mode == "play":
				var p: Vector2 = e.position + Vector2(0, -e.hh - 34 + sin(game.clock * 9) * 4)
				draw_string(game.f_head, p - Vector2(100, 0), "FINISH IT", HORIZONTAL_ALIGNMENT_CENTER, 200, 26, Color("ff3b46"))

class Hud extends Node2D:
	var game
	func text(f: Font, y: float, s: String, size: int, c: Color) -> void:
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var k: float = minf(1.0, (game.view.x - 40) / w)
		draw_string(f, Vector2((game.view.x - w * k) / 2, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size * k), c)
	func _draw() -> void:
		var v: Vector2 = game.view
		var pl: Player = game.player
		for e in 4:  # soft dark edges
			var q: Array = [[Vector2.ZERO, Vector2(v.x, 0), Vector2(v.x, 150), Vector2(0, 150)], [Vector2(0, v.y), v, v - Vector2(0, 170), Vector2(0, v.y - 170)], [Vector2.ZERO, Vector2(0, v.y), Vector2(110, v.y), Vector2(110, 0)], [Vector2(v.x, 0), v, v - Vector2(110, 0), Vector2(v.x - 110, 0)]][e]
			var c := Color(0.01, 0.02, 0.04, 0.6)
			draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, Color(c, 0), Color(c, 0)]))
		if game.red > 0: draw_rect(Rect2(Vector2.ZERO, v), Color(0.6, 0, 0.04, game.red * 0.4))
		if game.mode == "title":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.03, 0.05, 0.55))
			text(game.f_gore, v.y * 0.4, "APEX", 130, Color("d3131f"))
			text(game.f_body, v.y * 0.4 + 60, "Everything here is at the top of the food chain.", 32, Color("dfe9e8"))
			text(game.f_head, v.y * 0.4 + 160, "TAP TO HUNT", 40, Color(1, 1, 1, 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.004)))
			if v.y > v.x: text(game.f_body, v.y * 0.4 + 215, "Turn your phone sideways for a wider view", 26, Color("9fb8bd"))
			return
		for i in 5:  # lives as fangs
			var p := Vector2(122 + i * 38, 30)
			var on: bool = i < pl.hp
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(24, 0), p + Vector2(19, 22), p + Vector2(8, 38), p + Vector2(4, 18)]), Color("f4efdf") if on else Color(1, 1, 1, 0.14))
		var c := Vector2(66, 60)
		draw_circle(c, 40, Color("07090e")); draw_arc(c, 40, 0, TAU, 40, Color("cfc9b4"), 3, true)
		var f: float = pl.blood / 100.0
		if f > 0.02:
			var pts := PackedVector2Array()
			var a := asin(clampf(1 - 2 * f, -1, 1))
			for i in 25: pts.append(c + Vector2.from_angle(lerpf(a, PI - a, i / 24.0)) * 35)
			draw_colored_polygon(pts, Color("c4101c") if pl.blood >= 33 else Color("6e131a"))
		if game.boss and is_instance_valid(game.boss) and game.boss.awake:
			var w := minf(620, v.x - 80)
			var y := v.y - 46 if v.x > v.y else 128.0
			text(game.f_head, y - 12, "OLD RUIN, THE GRIZZLY", 26, Color("f1ede2"))
			draw_rect(Rect2((v.x - w) / 2, y, w, 10), Color(0, 0, 0, 0.7))
			draw_rect(Rect2((v.x - w) / 2, y, w * maxf(0, game.boss.hp) / Enemy.HP.bear, 10), Color("c4101c"))
		if game.cap_t > 0:
			text(game.f_gore, v.y * (0.24 if v.x > v.y else 0.2), game.caption, 58, Color(0.85, 0.06, 0.1, minf(1, game.cap_t * 2)))
		if game.hint_t > 0: text(game.f_body, v.y * 0.33 + 20, game.hint, 32, Color(1, 0.93, 0.8, minf(1, game.hint_t)))
		if game.mode == "dead":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0, 0.01, 0.55))
			text(game.f_gore, v.y * 0.42, "PREY", 110, Color("d3131f"))
			text(game.f_body, v.y * 0.42 + 70, "Tap to wake in your den", 34, Color.WHITE)
		if game.mode == "won":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.03, 0.05, 0.6))
			text(game.f_gore, v.y * 0.38, "APEX", 120, Color("d3131f"))
			text(game.f_body, v.y * 0.38 + 66, "Nothing left above you.  %d kills, %d deaths, %d:%02d" % [game.kills, game.deaths, int(game.clock) / 60, int(game.clock) % 60], 32, Color.WHITE)
			text(game.f_body, v.y * 0.38 + 120, "Tap to hunt again", 30, Color("9fb8bd"))

# The body screen: one row per slot, one box per part.
class Body extends Node2D:
	var game
	var icons := {}
	func _ready() -> void:
		for id in Parts.ALL:
			var b := Beast.new().setup(Parts.ALL[id].from)
			b.only = Parts.ALL[id].icon
			b.jaw = 0.5
			icons[id] = b
			add_child(b)
	func boxes() -> Dictionary:
		var v: Vector2 = game.view
		var out := {}
		var side := 88.0
		var w := minf(330, (v.x - side - 40) / 3)
		var x0 := (v.x - side - w * 3) / 2 + side
		var h := minf(150, (v.y - 110) / 5)
		var y0 := 92.0 if v.x > v.y else 150.0
		for i in Parts.SLOTS.size():
			var n := 0
			for id in Parts.ALL:
				if Parts.ALL[id].slot != Parts.SLOTS[i]: continue
				out[id] = Rect2(x0 + n * w + 4, y0 + i * h + 4, w - 8, h - 8)
				n += 1
		return out
	func shut() -> Rect2:
		return Rect2(game.view.x - 160, 20, 140, 56)
	func _process(_dt: float) -> void:
		visible = game.mode == "body"
		if not visible: return
		var bs := boxes()
		for id in icons:
			var b: Beast = icons[id]
			var r: Rect2 = bs[id]
			b.visible = id in game.player.owned
			var wide := r.size.x > 250
			var sp: Dictionary = Beast.SPEC[b.kind]
			var span: float = {"head": sp.hs * 3.4, "leg": sp.H * 1.0 + sp.lw, "tail": sp.tail * 1.1, "wing": 60.0, "front": sp.L * 0.8}[b.only]
			b.scale = Vector2.ONE * (54.0 if wide else 27.0) / span
			b.position = r.position + (Vector2(48, r.size.y * 0.5) if wide else Vector2(r.size.x - 34, 26))
			if b.only in ["tail", "wing"]: b.position.x += 18
		queue_redraw()
	func _draw() -> void:
		var v: Vector2 = game.view
		var f: Font = game.f_body
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.04, 0.06, 0.99))
		draw_string(game.f_head, Vector2(28, 64), "YOUR BODY", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("d3131f"))
		var s := shut()
		draw_rect(s, Color(1, 1, 1, 0.12))
		draw_string(f, s.position + Vector2(0, 38), "Close", HORIZONTAL_ALIGNMENT_CENTER, s.size.x, 30, Color.WHITE)
		var bs := boxes()
		var seen := {}
		for id in bs:
			var r: Rect2 = bs[id]
			var p: Dictionary = Parts.ALL[id]
			if not seen.has(p.slot):
				seen[p.slot] = true
				draw_string(f, Vector2(r.position.x - 84, r.get_center().y + 9), Parts.TITLE[p.slot], HORIZONTAL_ALIGNMENT_LEFT, 80, 28, Color("9fb8bd"))
			var on: bool = game.player.has(id)
			var got: bool = id in game.player.owned
			draw_rect(r, Color("5a1218") if on else Color(1, 1, 1, 0.08 if got else 0.03))
			if on: draw_rect(r, Color("ff3b46"), false, 3)
			if not got:
				draw_string(f, Vector2(r.position.x, r.get_center().y + 9), "Not found", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color(1, 1, 1, 0.28))
				continue
			var wide := r.size.x > 250
			var x := r.position.x + (100 if wide else 10)
			var w := r.size.x - (108 if wide else 18)
			draw_string(f, Vector2(x, r.position.y + 32), p.name, HORIZONTAL_ALIGNMENT_LEFT, w if wide else w - 40, 27 if wide else 25, Color.WHITE)
			draw_multiline_string(f, Vector2(x, r.position.y + 58), p.does, HORIZONTAL_ALIGNMENT_LEFT, w, 23, 3, Color("c9d6d6"))

func _ready() -> void:
	randomize()
	glow = GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0))
	glow.gradient = gr
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5); glow.fill_to = Vector2(1, 0.5)
	glow.width = 128; glow.height = 128
	var bl := CanvasLayer.new(); bl.layer = -5; add_child(bl)
	var back := Back.new(); back.game = self; back.name = "Back"; bl.add_child(back)
	world = Node2D.new(); add_child(world)
	level = Level.new(); world.add_child(level)
	var stains := Fx.Stains.new(); world.add_child(stains)
	var front := Front.new(); front.game = self; front.name = "Front"; world.add_child(front)
	var bits := Node2D.new(); world.add_child(bits)
	actors = Node2D.new(); world.add_child(actors)
	fx = Fx.new(); fx.game = self; fx.stains = stains; fx.bits = bits; world.add_child(fx)
	player = Player.new(); player.game = self; actors.add_child(player)
	sfx = Sfx.new(); add_child(sfx)
	var hl := CanvasLayer.new(); add_child(hl)
	hud = Hud.new(); hud.game = self; hl.add_child(hud)
	pad = Pad.new(); pad.game = self; pad.used = DisplayServer.is_touchscreen_available(); hl.add_child(pad)
	body = Body.new(); body.game = self; hl.add_child(body)
	get_tree().root.size_changed.connect(relayout)
	relayout()
	restart()
	mode = "title"
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and ResourceLoader.exists("res://test.gd"):
		var n: Node = load("res://test.gd").new()
		n.set("game", self); n.set("args", a)
		add_child(n)
	print("APEX ready")

func relayout() -> void:
	var w := get_tree().root
	var want := Vector2i(720, 1280) if w.size.y > w.size.x else Vector2i(1280, 720)
	if w.content_scale_size != want: w.content_scale_size = want
	view = get_viewport_rect().size
	pad.layout(view)

func restart() -> void:
	den = 0; clock = 0; kills = 0; deaths = 0; bear_dead = false
	player.can_dash = false
	respawn()

func respawn() -> void:
	for e in enemies: e.queue_free()
	enemies.clear(); shots.clear(); fx.wipe()
	for l in loot: gain(l.id, true)   # never lose a part by dying
	for l in loot: l.n.queue_free()
	loot.clear()
	level.gate_shut = false
	boss = null; focus = null; zoom_to = base_zoom()
	for s in level.spawns:
		var e := Enemy.new().setup(s[0], Level.at(s[1], s[2]), self)
		actors.add_child(e); actors.move_child(e, 0)
		enemies.append(e)
		if s[0] == "bear": boss = e
	player.position = level.dens[den]
	player.safe = player.position
	player.vel = Vector2.ZERO
	player.hp = 5; player.blood = 0; player.inv = 0; player.dash_t = 0; player.art.gore = 0
	player.art.visible = true; player.visible = true
	cam = player.position
	Engine.time_scale = 1
	mode = "play"

func base_zoom() -> float:
	return 0.92 if view.y > view.x else 1.12

func _physics_process(dt: float) -> void:
	step(dt)

func step(dt: float) -> void:
	var i: Dictionary = bot.call() if bot.is_valid() else pad.read()
	cap_t -= dt; hint_t -= dt
	red = maxf(0, red - dt * 1.6)
	shake = maxf(0, shake - dt * 30)
	if mode in ["title", "dead", "won"]:
		if i.any and (mode == "title" or cap_t < -0.6):
			if mode == "title": mode = "play"
			elif mode == "dead": respawn()
			else: restart()
	elif mode == "body":
		if i.get("body", false) or body.shut().has_point(i.get("spot", Vector2.INF)): mode = "play"
		else:
			var bs := body.boxes()
			for id in bs:
				if bs[id].has_point(i.get("spot", Vector2.INF)) and id in player.owned:
					player.wear(id); sfx.play("squelch", -4)
		return
	elif i.get("body", false) and mode == "play" and player.owned.size() > 0: mode = "body"
	elif frozen > 0: frozen -= dt
	elif mode == "play":
		clock += dt
		player.step(dt, i)
		for e in enemies.duplicate():
			if e.bleed > 0 and e.stag <= 0:
				e.bleed -= dt
				if randf() < 0.3: fx.spray(e.position - Vector2(0, e.hh * 0.5), Vector2.UP, 1, 120, 1.4)
				if e.bleed <= 0:
					hit(e, 1, Vector2.UP, true)
					if mode != "play" or e.is_queued_for_deletion(): continue
			if absf(e.position.x - player.position.x) < 1100 and absf(e.position.y - player.position.y) < 700: e.step(dt)
		_shots(dt)
		_loot(dt)
		_contact()
		_places()
	fx.step(dt)
	var look: Vector2 = focus if focus != null else player.position + Vector2(player.face * 70, -50)
	cam = cam.lerp(look, minf(1, dt * (9.0 if focus != null else 5.5)))
	zoom = lerpf(zoom, zoom_to, minf(1, dt * 7))
	var mid := view * Vector2(0.5, 0.5 if view.x > view.y else 0.42)
	var half := view / 2 / zoom
	var c := Vector2(clampf(cam.x, half.x + 20, Level.W * T - half.x - 20), cam.y)
	world.scale = Vector2.ONE * zoom
	world.position = mid - c * zoom + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake

func _process(_dt: float) -> void:
	for n in [hud, pad, world.get_node("Front"), get_child(0).get_child(0)]: n.queue_redraw()

func say(s: String, t := 1.7) -> void:
	caption = s; cap_t = t

func _places() -> void:
	for i in level.dens.size():
		if player.position.distance_to(level.dens[i]) < 60 and player.floor_:
			if den != i or player.hp < 5:
				den = i; player.hp = 5; player.art.gore = 0
				hint = "Den. You wake here if you die"; hint_t = 2.4
				sfx.play("heal")
	if not player.can_dash and player.position.distance_to(level.shrine) < 62:
		player.can_dash = true
		hint = "You learned to POUNCE. %s, even in mid-air" % ("Tap Pounce" if pad.used else "Press L or Shift"); hint_t = 5
		sfx.play("roar"); shake = 8; red = 0.5
		fx.dust(level.shrine - Vector2(0, 40), 40, Color("ffd98a"), 380)
	if boss and not boss.awake and not bear_dead and player.position.x > 114 * T:
		boss.awake = true; boss.cd = 1.4
		level.gate_shut = true
		sfx.play("roar", 5, 0.8); shake = 14
		boss.art.jaw = 1
		hint = "OLD RUIN HAS NOT EATEN TODAY"; hint_t = 2.2
	if level.spiked(player.position):
		hurt(Vector2.UP, true)

func _contact() -> void:
	if player.inv > 0 or player.dash_t > 0 or mode != "play": return
	var b := player.box()
	for e in enemies:
		if e.stag > 0: continue
		if (e.strike.has_area() and e.strike.intersects(b)) or e.box().grow(-5 if e.kind != "bear" else -16).intersects(b):
			hurt(Vector2(signf(player.position.x - e.position.x), -0.6)); return
	for s in shots:
		if Rect2(s[0] - Vector2(16, 26), Vector2(32, 34)).intersects(b):
			hurt(Vector2(signf(s[1].x), -0.6)); return

func hurt(dir: Vector2, spikes := false) -> void:
	if mode != "play" or (player.inv > 0 and not spikes): return
	if not spikes and player.has("hide") and player.hide_cd <= 0:
		player.hide_cd = 12; player.inv = 0.9; player.vel = Vector2(dir.x * 260, -200); player.lock = 0.12
		sfx.play("hit", 0, 0.6); shake = 6
		fx.dust(player.position - Vector2(0, 26), 16, Color("7f9f72"), 260)
		return
	player.hp -= 1
	player.inv = 1.2
	player.dash_t = 0
	sfx.play("hurt"); shake = 12; red = 1; frozen = 0.09
	fx.spray(player.position - Vector2(0, 24), dir, 22)
	player.vel = Vector2(dir.x * 380, -380); player.lock = 0.18
	if player.hp <= 0:
		mode = "dead"; deaths += 1; cap_t = 0
		player.visible = false
		sfx.play("crunch"); sfx.play("squelch")
		tear("tiger", player.position, player.face, Vector2(dir.x, -0.8), "burst")
	elif spikes:
		player.position = player.safe; player.vel = Vector2.ZERO

# --- the player's attacks -------------------------------------------------

func claw(r: Rect2, d: Vector2, dmg := 1) -> bool:
	var got := false
	for e in enemies.duplicate():
		if r.intersects(e.box()): 
			if player.has("jaws") and not got and player.combo % 3 == 2: dmg += 2; sfx.play("crunch", 3)
			got = true; hit(e, dmg, d)
	for s in shots.duplicate():
		if s[2] == "rock" and r.has_point(s[0]): shots.erase(s); fx.dust(s[0], 12); got = true
	return got

func pounce_hits(p: Player) -> void:
	for e in enemies.duplicate():
		if e not in p.struck and p.box().grow(8).intersects(e.box()):
			p.struck.append(e); hit(e, 1, Vector2(p.face, 0))

func hit(e: Enemy, dmg: int, d: Vector2, bleeding := false) -> void:
	if e.kind == "bear" and not e.awake: return
	if e.stag > 0:
		if mode == "play": execute(e)
		return
	e.hp -= dmg
	if player.has("fangs") and not bleeding and e.bleed <= 0: e.bleed = 1.1
	e.art.flash = 1.0
	player.blood = minf(100, player.blood + (0 if bleeding else 19 if player.has("mane") else 11))
	player.art.gore = minf(1, player.art.gore + 0.07)
	var at := e.position + Vector2(clampf(player.position.x - e.position.x, -e.hw * 0.7, e.hw * 0.7), -e.hh * 0.55)
	fx.spray(at, (d + Vector2(0, -0.35)).normalized(), 16)
	fx.spray(at, -d, 5, 220)
	sfx.play("hit"); sfx.play("squelch", -7, 1.4)
	frozen = 0.0 if bleeding else 0.045; shake = maxf(shake, 4)
	if e.kind != "bear": e.vel.x += d.x * (190 if not e.big() else 70)
	if e.hp <= 0:
		if e.big():
			e.stag = 4.0 if e.kind != "bear" else 60.0
			e.strike = Rect2()
			sfx.play("growl", 2, 0.8); shake = 10
		else: die(e, d)

func die(e: Enemy, d: Vector2) -> void:
	kills += 1
	enemies.erase(e)
	e.queue_free()
	var how: String = ["head", "half", "burst"].pick_random()
	if d.y > 0.5: how = "burst"
	tear(e.kind, e.position, e.face, d, how)
	drop_part(e.kind, e.position)
	say({"head": ["DECAPITATED", "HEADLESS"], "half": ["TORN IN HALF", "GUTTED"], "burst": ["RIPPED APART", "SHREDDED"]}[how].pick_random(), 1.1)
	sfx.play("crunch"); sfx.play("squelch", 3, 0.8)
	shake = 11; frozen = 0.08
	player.blood = minf(100, player.blood + 12)
	player.art.gore = minf(1, player.art.gore + 0.2)

func tear(kind: String, p: Vector2, face: float, d: Vector2, how: String) -> void:
	var s: Dictionary = Beast.SPEC[kind]
	var mid := p + Vector2(0, -s.H - 4)
	var v := (d.normalized() + Vector2(0, -0.8)) * 330
	fx.spray(mid, d + Vector2(0, -0.6), 46, 560, 0.9)
	fx.spray(mid, Vector2.UP, 26, 480, 1.4)
	var end := mid + Vector2(face * s.L * 0.6, -4)
	if kind == "eagle":
		fx.gib(kind, "head", end, face, v + Vector2(0, -190))
		for k in 2: fx.gib(kind, "wing", mid, face, v.rotated(randf_range(-0.9, 0.9)))
		fx.gib(kind, "torso", mid, face, v * 0.4, true)
		return
	fx.gib(kind, "head", end, face, v * (1.25 if how != "half" else 0.6) + Vector2(0, -230))
	fx.gib(kind, "front", mid + Vector2(face * s.L * 0.25, 0), face, v * 0.55 + Vector2(face * 110, -60))
	fx.gib(kind, "rear", mid - Vector2(face * s.L * 0.25, 0), face, v * 0.35 + Vector2(-face * 130, -40))
	if how == "burst":
		for k in 3: fx.gib(kind, "leg", mid, face, v.rotated(randf_range(-1.1, 1.1)) * randf_range(0.7, 1.4))
	if s.tail > 20 and how != "head": fx.gib(kind, "tail", mid - Vector2(face * s.L * 0.5, 0), face, v * 0.5 + Vector2(-face * 160, -140))

func wait(t: float) -> void:
	await get_tree().create_timer(t, false, true).timeout

# A staggered beast can be finished: three bites, then something comes off.
func execute(e: Enemy) -> void:
	mode = "kill"
	var side := signf(player.position.x - e.position.x)
	if side == 0: side = -e.face
	var y := e.position.y
	var pa := player.art
	player.dash_t = 0; player.vel = Vector2.ZERO; player.visible = true
	var throat := e.position + Vector2(side * e.hw * 0.45, -e.hh * 0.55)
	e.face = side; e.art.scale.x = side
	player.face = -side; pa.scale = Vector2(-side, 1)
	pa.rotation = side * 0.45 if e.kind != "croc" else 0.0
	pa.air = false; pa.run = 0
	player.position = Vector2(throat.x + side * 34, y - (e.hh * 0.42 if e.kind != "croc" else 0.0))
	focus = throat + Vector2(0, -10); zoom_to = base_zoom() * 1.75
	if e.kind == "croc": e.art.rotation = PI; e.art.position.y = -e.hh * 0.9
	sfx.play("growl", 3, 0.8)
	for k in 3:
		pa.jaw = 1.0; pa.head_rot = -0.35
		await wait(0.2)
		pa.jaw = 0.15; pa.head_rot = 0.4; pa.swipe = 0.6
		sfx.play("crunch", 2, 1.0 - k * 0.12); sfx.play("squelch", 3)
		shake = 7 + k * 3; red = 0.6
		pa.gore = minf(1, pa.gore + 0.3); e.art.gore = 1; e.art.jaw = 1; e.art.head_rot = randf_range(-0.6, 0.6)
		fx.spray(throat, Vector2(side * 0.6, -1), 34, 520, 0.8)
		fx.spray(throat, Vector2(-side, -0.5), 18, 380, 0.7)
		for w in 4:  # shake the bite
			player.position.x += 5 if w % 2 else -5
			await wait(0.045)
	Engine.time_scale = 0.35
	sfx.play("crunch", 5, 0.6); sfx.play("squelch", 6, 0.6)
	shake = 20; red = 1
	var s: Dictionary = Beast.SPEC[e.kind]
	if e.kind == "croc":
		say("DISEMBOWELLED", 1.6)
		enemies.erase(e); e.visible = false
		tear("croc", e.position, side, Vector2(-side * 0.4, -1), "half")
	else:
		say({"lion": "THE KING IS HEADLESS", "bear": "OLD RUIN, RUINED"}.get(e.kind, "DECAPITATED"), 2.0)
		e.art.headless = true
		fx.gib(e.kind, "head", e.position + Vector2(side * (s.L * 0.6), -e.hh * 0.8), side, Vector2(side * 210, -640))
	var stump: Vector2 = e.position + e.art.neck() * Vector2(side, 1)
	for k in (9 if e.kind != "bear" else 18):  # arterial spray in pulses
		if e.kind != "croc": fx.spray(stump, Vector2(side * 0.35, -1), 15 if k % 3 else 34, 640, 0.28)
		else: fx.spray(throat, Vector2.UP, 14, 460, 0.8)
		await wait(0.085)
	Engine.time_scale = 1
	if e.kind != "croc":
		enemies.erase(e); e.visible = false
		fx.gib(e.kind, "front", e.position + Vector2(side * s.L * 0.25, -s.H), side, Vector2(side * 90, -60))
		fx.gib(e.kind, "rear", e.position - Vector2(side * s.L * 0.25, s.H), side, Vector2(-side * 90, -60))
		sfx.play("boom")
	var was_bear := e.kind == "bear"
	drop_part(e.kind, e.position)
	e.queue_free()
	kills += 1
	player.hp = mini(5, player.hp + (2 if player.has("mane") else 1)); player.blood = 100
	pa.rotation = 0; pa.head_rot = 0; pa.jaw = 0
	player.position = Vector2(clampf(player.position.x, 3 * T, (Level.W - 5) * T), y - 1)
	player.inv = 0.8
	focus = null; zoom_to = base_zoom()
	mode = "play"
	if was_bear:
		bear_dead = true; boss = null; shots.clear()
		level.gate_shut = false
		sfx.play("roar", 5, 1.2)
		await wait(5.0)   # time to grab what it dropped
		while mode == "body": await wait(0.3)
		if mode == "play": mode = "won"; cap_t = 0

# --- body parts -----------------------------------------------------------

func drop_part(kind: String, p: Vector2) -> void:
	var id := Parts.roll(kind, player.owned + loot.map(func(l): return l.id), luck)
	if id == "":
		luck += 0.15
		return
	luck = 0
	var b := Beast.new().setup(kind)
	b.only = Parts.ALL[id].icon
	b.gore = 1
	b.scale = Vector2.ONE * (0.9 if kind != "bear" else 0.6)
	b.position = p - Vector2(0, 40)
	actors.add_child(b)
	loot.append({id = id, n = b, vel = Vector2(0, -420), life = 0.0})

func gain(id: String, quiet := false) -> void:
	if id in player.owned: return
	var p: Dictionary = Parts.ALL[id]
	player.owned.append(id)
	if not player.worn.has(p.slot): player.wear(id)
	if quiet: return
	hint = "%s. %s%s" % [p.name.to_upper(), p.does, "" if player.has(id) else (". Tap Body to wear" if pad.used else ". Press I to wear")]
	hint_t = 4.5
	sfx.play("squelch", 2); sfx.play("heal")
	fx.dust(player.position - Vector2(0, 30), 26, Color("ffd98a"), 300)

func _loot(dt: float) -> void:
	for l in loot.duplicate():
		l.life += dt
		l.vel.y += 1300 * dt
		var q: Vector2 = l.n.position + l.vel * dt
		if l.vel.y > 0 and (level.solid(q + Vector2(0, 26)) or level.tile(int(q.x / T), int((q.y + 26) / T)) >= 2):
			q.y = l.n.position.y; l.vel = Vector2.ZERO
		l.n.position = q
		l.n.rotation = sin(l.life * 2.5) * 0.18
		if l.life > 0.5 and player.box().grow(24).has_point(q):
			loot.erase(l); l.n.queue_free(); gain(l.id)

# --- boss hazards ---------------------------------------------------------

func rocks(n: int) -> void:
	for k in n: shots.append([Vector2(clampf(player.position.x + randf_range(-330, 330), 113 * T, 137 * T), 17.6 * T - k * 70), Vector2(0, 90), "rock", 5.0])

func wave(p: Vector2, s: int) -> void:
	shots.append([p + Vector2(s * 70, 0), Vector2(s * 370, 0), "wave", 1.7])

func _shots(dt: float) -> void:
	var keep: Array = []
	for s in shots:
		s[3] -= dt
		if s[2] == "rock": s[1].y += 760 * dt
		s[0] += s[1] * dt
		if s[2] == "rock" and s[0].y > 18 * T and level.solid(s[0] + Vector2(0, 14)):
			fx.dust(s[0], 14); sfx.play("hit", -6, 0.6); continue
		if s[2] == "wave" and level.solid(s[0] - Vector2(0, 10)): continue
		if s[3] > 0: keep.append(s)
	shots = keep
