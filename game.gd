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
var help: Help
var water: Water
var weather: Weather
var actors: Node2D
var enemies: Array = []
var loot: Array = []       # dropped body parts: {id, n (its picture), vel, life}
var luck := 0.0
var due: Array = []        # spawn numbers that return as soon as there is room
var shots: Array = []      # rocks and shockwaves: [pos, vel, kind, life]
var mode := "title"        # title, pass (between eras), play, pause, body, heir (choosing what to keep), kill, help, dead, won
var pass_t := 0.0
var pass_note := ""
var other := {}            # an earlier hunt, kept in the save but no longer on the menu
var den := 0
var cp_area := 0           # where you wake: area and den
var rested := -1
var felled: Array = []     # tags of guardians and giants that stay dead
var got_hearts: Array = []
var hanging: Array = []    # icicles still up
var saved := {}
var save_path := "user://apex.json"   # empty in tests
var buzz := true
var full := true
var desktop := false
var sure := false
var sel := 0
var card := ""
var card_t := 0.0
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
var view := Vector2(1280, 720)
var f_body: Font = preload("res://fonts/body.ttf")
var f_head: Font = preload("res://fonts/head.ttf")
var f_gore: Font = preload("res://fonts/gore.ttf")
var bot: Callable          # tests drive the player through this
var frozen := 0.0
var burn := -1.0           # where the fire front is, once it is chasing you
var sky_t := 1.0
var glow: GradientTexture2D

const BOSS := {   # name on the health bar, what the door says, the kill
	"bear": ["OLD RUIN, THE GRIZZLY", "OLD RUIN HAS NOT EATEN TODAY", "OLD RUIN, RUINED"],
	"polar": ["THE WHITE DEATH", "THE WHITE DEATH SMELLS YOU", "RED SNOW"],
	"queen": ["THE PALE QUEEN", "THE PALE QUEEN FEELS YOUR FOOTSTEPS", "THE QUEEN IS SPLIT"],
	"rex": ["OLD THUNDER, THE TYRANT", "OLD THUNDER HAS SEEN YOU", "THE TYRANT HAS FALLEN"],
	"shortface": ["LONG WINTER, THE GIANT BEAR", "LONG WINTER WAKES HUNGRY", "THE WINTER IS OVER"],
	"tripod": ["THE FIGHTING-MACHINE", "ULLA, ULLA, ULLA, ULLA", "NOTHING ABOVE YOU"]}

class Back extends Node2D:
	var game
	func _draw() -> void:
		var v: Vector2 = game.view
		var q: Array = game.level.pal
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(v.x, 0), v, Vector2(0, v.y)]), PackedColorArray([q[0], q[0], q[1], q[1]]))
		var hz := v.y * (0.5 if v.x > v.y else 0.42)
		for g in 3:  # drifting light
			draw_texture_rect(game.glow, Rect2(fposmod(g * 640.0 - game.cam.x * 0.06, v.x + 900) - 700, hz - 420, 900, 760), false, Color(q[2], 0.17))
		for l in 3:
			var par: float = [0.12, 0.27, 0.5][l]
			var c: Color = q[3 + l]
			var gap: float = [430.0, 560.0, 820.0][l]
			var sc: float = [0.7, 1.05, 1.6][l]
			var off: float = game.cam.x * par
			var by: float = hz + 100 + l * 45 - (game.cam.y - 1250) * par * 0.6
			for i in range(int(off / gap) - 1, int((off + v.x) / gap) + 2):
				var r := absf(fposmod(sin(i * 12.9 + l * 4.1) * 437.5, 1.0))
				var p := Vector2(i * gap - off + r * 180, by)
				var era := Level.era_id(game.level.idx)
				if era == "swamp" or (era == "dino" and r < 0.6): scale_tree(p, sc, r if era == "swamp" else 0.4, c, i)
				elif era == "dino": peak(p, sc, c, true)
				elif era == "ice" and r < 0.5: peak(p, sc, c, false)
				elif era == "stars": case_(p, sc, r, c)
				elif r < 0.55:  # a giant's ribcage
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

	# A mountain: smoking in the Tyrant Days, white-capped in the Long Winter.
	func peak(p: Vector2, sc: float, c: Color, fire: bool) -> void:
		var top := p + Vector2(0, -300) * sc
		draw_colored_polygon(PackedVector2Array([p + Vector2(-330, 420) * sc, top + Vector2(-34 if fire else -4, 0) * sc, top + Vector2(34 if fire else 4, 0) * sc, p + Vector2(330, 420) * sc]), c)
		if fire:
			draw_line(top + Vector2(-30, 3) * sc, top + Vector2(30, 3) * sc, Color(1, 0.45, 0.15, 0.7), 7 * sc, true)
			for k in 5: draw_circle(top + Vector2(k * 26 + sin(game.clock * 0.6 + k) * 8, -30 - k * 34) * sc, (22 + k * 9) * sc, Color(c, 0.55))
		else: draw_colored_polygon(PackedVector2Array([top + Vector2(0, -2) * sc, top + Vector2(52, 118) * sc, top + Vector2(18, 90) * sc, top + Vector2(-6, 128) * sc, top + Vector2(-52, 112) * sc]), Color(1, 1, 1, 0.5))

	# Fighting-machines on the skyline, and tanks with something in them.
	func case_(p: Vector2, sc: float, r: float, c: Color) -> void:
		if r < 0.55 or game.level.idx != 14:
			if r > 0.75: return
			var w := sin(game.clock * 0.7 + r * 20)
			var h := p + Vector2(w * 14, -330 - r * 90) * sc
			for k in 3:
				var knee := h.lerp(p + Vector2((k - 1) * 120 + w * 20 * (k - 1), 420) * sc, 0.42) + Vector2((k - 1) * 46, -10) * sc
				draw_line(h + Vector2((k - 1) * 14, 10) * sc, knee, c, 11 * sc, true); draw_line(knee, p + Vector2((k - 1) * 120 + w * 20 * (k - 1), 420) * sc, c, 8 * sc, true)
			draw_colored_polygon(PackedVector2Array([h + Vector2(-46, 14) * sc, h + Vector2(-40, -24) * sc, h + Vector2(0, -46) * sc, h + Vector2(44, -26) * sc, h + Vector2(60, 0) * sc, h + Vector2(20, 18) * sc]), c)
			draw_circle(h + Vector2(-50, 6) * sc, 24 * sc, c)
			for k in 3: draw_line(h + Vector2(k * 16 - 14, 14) * sc, h + Vector2(k * 18 - 20 + sin(game.clock * 1.4 + k) * 12, 92) * sc, c, 3.5 * sc, true)
			draw_circle(h + Vector2(26, 0) * sc, 6 * sc, Color(0.55, 1, 0.5, 0.75))
			return
		var b := Rect2(p + Vector2(-70, -260) * sc, Vector2(140, 330) * sc)
		draw_rect(b, Color(game.level.pal[2], 0.13)); draw_rect(b, c, false, 9 * sc)
		draw_rect(Rect2(b.position + Vector2(-14, 330) * sc, Vector2(168, 400) * sc), c)
		draw_circle(p + Vector2(8, -30) * sc, 40 * sc, c); draw_circle(p + Vector2(30, -92) * sc, 25 * sc, c)   # it is standing very still
		draw_line(p + Vector2(8, -30) * sc, p + Vector2(30, -92) * sc, c, 26 * sc, true); draw_line(p + Vector2(-20, -20) * sc, p + Vector2(-24, 66) * sc, c, 14 * sc, true); draw_line(p + Vector2(28, -10) * sc, p + Vector2(30, 66) * sc, c, 14 * sc, true)

	# Giant clubmosses and horsetails: the forest that became coal.
	func scale_tree(p: Vector2, sc: float, r: float, c: Color, i: int) -> void:
		if r < 0.6:   # bare trunk, forked crown
			var top := p + Vector2(0, -330 - r * 160) * sc
			draw_colored_polygon(PackedVector2Array([p + Vector2(-34, 420) * sc, top + Vector2(-10, 0) * sc, top + Vector2(10, 0) * sc, p + Vector2(38, 420) * sc]), c)
			for s in [-1, 1]:
				var f := top + Vector2(s * 62, -70) * sc
				draw_line(top + Vector2(0, 8) * sc, f, c, 13 * sc, true)
				for k in 9: draw_line(f, f + Vector2.from_angle(-PI / 2 + s * 0.3 + (k - 4) * 0.36) * (74 + 16 * sin(k * 2.0 + i)) * sc, c, 6 * sc, true)
		else:   # horsetail: a jointed stem with whorls of needles
			for k in 7:
				var a := p + Vector2(0, 60 - k * 62) * sc
				draw_line(a + Vector2(0, 360 if k == 0 else 0) * sc, a - Vector2(0, 62) * sc, c, (17 - k * 1.8) * sc, true)
				for j in 8: draw_line(a, a + Vector2((j - 3.5) * (22 - k * 2), -34 + absf(j - 3.5) * 5) * sc, c, 3.5 * sc, true)

class Front extends Node2D:
	var game
	func _draw() -> void:
		var lv: Level = game.level
		for i in lv.dens.size():  # dens: a bed of bones that glows when it is your den
			var p := lv.dens[i]
			if game.den == i and game.cp_area == lv.idx: draw_texture_rect(game.glow, Rect2(p - Vector2(150, 170), Vector2(300, 260)), false, Color(1, 0.62, 0.3, 0.4))
			for k in 7: draw_line(p + Vector2(-44 + k * 14, -2), p + Vector2(-52 + k * 17, -15 - (k % 3) * 7), Color("cfc9b4"), 5.0, true)
			draw_arc(p + Vector2(0, -2), 52, PI, TAU, 20, Color("8f8c7c"), 6.0, true)
		for i in lv.hearts.size():   # a still-beating heart: one more life
			if "%d:%d" % [lv.idx, i] in game.got_hearts: continue
			var p := lv.hearts[i] + Vector2(0, -34)
			var b := 1.0 + 0.16 * maxf(0, sin(game.clock * 6)) * float(fmod(game.clock, 1.4) < 0.9)
			draw_texture_rect(game.glow, Rect2(p - Vector2(90, 90), Vector2(180, 180)), false, Color(1, 0.15, 0.2, 0.55))
			draw_line(p + Vector2(4, -10), p + Vector2(10, -28), Color("7d0f16"), 7.0, true)
			draw_circle(p + Vector2(-7, -4) * b, 12 * b, Color("c4101c")); draw_circle(p + Vector2(7, -4) * b, 12 * b, Color("a80d18"))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-18, 0) * b, p + Vector2(18, 0) * b, p + Vector2(1, 22) * b]), Color("b50e1a"))
			draw_circle(p + Vector2(-8, -8), 3, Color(1, 0.7, 0.7))
		for c in game.hanging:
			var p := Level.at(c[0], c[1])
			for k in [[-14, 34], [0, 58], [13, 28]]: draw_colored_polygon(PackedVector2Array([p + Vector2(k[0] - 7, -2), p + Vector2(k[0] + 7, -2), p + Vector2(k[0], k[1])]), Color("dff3ff"))
		for a in lv.vents: vent(a)
		if game.goes_on():   # the seam at the end of an era
			var p := Vector2(lv.exit_.get_center().x + 20, lv.exit_.end.y)
			draw_texture_rect(game.glow, Rect2(p - Vector2(230, 260), Vector2(460, 420)), false, Color(1, 0.6, 0.2, 0.55 + 0.15 * sin(game.clock * 2)))
			if Level.era_id(lv.idx) == "modern":   # something above is lifting things up
				draw_colored_polygon(PackedVector2Array([p + Vector2(-26, -192), p + Vector2(26, -192), p + Vector2(74, 0), p + Vector2(-74, 0)]), Color(0.5, 1, 0.5, 0.35 + 0.1 * sin(game.clock * 5)))
				for k in 6: draw_circle(p + Vector2(sin(k * 2.2) * 40, -fposmod(game.clock * 60 + k * 33, 190)), 4, Color("fff2b8"))
			else: for k in 9: draw_circle(p + Vector2((k - 4) * 17, -4 - (k % 3) * 5), 15 - absf(k - 4) * 1.5, Color("120b09") if k % 2 else Color("2b1a12"))
			if Level.era_id(lv.idx) != "modern": for k in 5: draw_line(p + Vector2((k - 2) * 24 - 8, -14), p + Vector2((k - 2) * 24 + 8, -8), Color(1, 0.55, 0.15, 0.6 + 0.4 * sin(game.clock * 3 + k)), 3.0, true)
		for l in lv.lifts:
			draw_rect(l, Color(0.5, 1, 0.5, 0.13 + 0.03 * sin(game.clock * 3))); draw_rect(l.grow_individual(-34, 0, -34, 0), Color(1, 0.95, 0.72, 0.1))
			for k in 16: draw_circle(Vector2(l.position.x + 14 + fposmod(k * 47.0, l.size.x - 28), l.end.y - fposmod(game.clock * 190 + k * 97.0, l.size.y)), 2.5 + k % 3, Color(0.75, 1, 0.6, 0.6))
			for y in [l.position.y, l.end.y - 8]: draw_rect(Rect2(l.position.x, y, l.size.x, 8), Color("c79a4a"))
		if game.burn >= 0:
			for k in 26:
				var u := absf(fposmod(sin(k * 51.3) * 913.7, 1.0))
				var y := lv.exit_.end.y - k * 26.0
				draw_circle(Vector2(game.burn - 40 + sin(game.clock * 9 + k * 2.1) * 30, y), 60 + 30 * u, Color("8a1d10"))
			for k in 26: draw_circle(Vector2(game.burn - 74 + sin(game.clock * 11 + k * 1.7) * 26, lv.exit_.end.y - k * 26.0), 54, Color("ff8f2a"))
			draw_rect(Rect2(game.burn - 2100, lv.exit_.end.y - 700, 2030, 720), Color("ff8f2a"))
		if lv.shrine != null and not game.player.knows(lv.gift):
			var p: Vector2 = lv.shrine + Vector2(0, -46 + sin(game.clock * 2) * 6)
			draw_texture_rect(game.glow, Rect2(p - Vector2(130, 130), Vector2(260, 260)), false, Color(1, 0.75, 0.3, 0.7))
			if lv.gift == "slam":
				for k in 3: draw_polyline(PackedVector2Array([p + Vector2(-20, -24 + k * 16), p + Vector2(0, -8 + k * 16), p + Vector2(20, -24 + k * 16)]), Color("ffd98a"), 6.0, true)
			elif lv.gift == "roar":
				for k in 3: draw_arc(p + Vector2(-20, 0), 16 + k * 14, -0.8, 0.8, 12, Color("ffd98a"), 6.0, true)
			elif lv.gift == "twice":
				for k in 2: draw_polyline(PackedVector2Array([p + Vector2(-20 + k * 20, -18), p + Vector2(-2 + k * 20, 0), p + Vector2(-20 + k * 20, 18)]), Color("ffd98a"), 7.0, true)
			elif lv.gift == "deflect":
				draw_line(p + Vector2(-20, -20), p + Vector2(20, 20), Color("ffd98a"), 7.0, true); draw_line(p + Vector2(20, -20), p + Vector2(-20, 20), Color("ffd98a"), 7.0, true); draw_circle(p, 7, Color.WHITE)
			else:
				for k in 3: draw_line(p + Vector2(-18 + k * 14, -20), p + Vector2(-8 + k * 14, 20), Color("ffd98a"), 6.0, true)
		for s in lv.signs if game.mode == "play" and game.cap_t <= 0 and game.card_t <= 0 else []:
			var near := clampf(1.6 - absf(game.player.position.x - s[0].x) / 330.0, 0, 1)
			if near > 0: draw_string(game.f_body, s[0] - Vector2(250, 0), {"touch": s[1], "keys": s[2], "pad": s[s.size() - 1] if s.size() > 3 else s[2]}[game.pad.dev], HORIZONTAL_ALIGNMENT_CENTER, 500, 27, Color(0.92, 0.96, 0.95, near))
		if lv.shut:
			for a in lv.gates:
				for k in 4: draw_line(Vector2((a[0] + 0.15 + k * 0.24) * 48, a[1] * 48), Vector2((a[0] + 0.1 + k * 0.26) * 48, (a[2] + 1) * 48 + 4), Color("cfc9b4"), 9.0, true)
		for s in game.shots:
			if s[2] == "rock":
				draw_circle(s[0], 20, Color("07090e")); draw_circle(s[0], 17, Color("52656e")); draw_circle(s[0] + Vector2(-5, -5), 7, Color("7b929c"))
			elif s[2] == "ice": draw_colored_polygon(PackedVector2Array([s[0] + Vector2(-10, -34), s[0] + Vector2(10, -34), s[0] + Vector2(0, 22)]), Color("dff3ff"))
			elif s[2] == "meteor":
				draw_texture_rect(game.glow, Rect2(s[0].x - 60, s[5] - 34, 120, 52), false, Color(1, 0.3, 0.1, 0.75))
				if s[0].y < s[4]: continue
				for k in 5: draw_circle(s[0] - Vector2(sin(game.clock * 20 + k) * 4, k * 20), 19 - k * 3, Color(1, 0.6 - k * 0.09, 0.15, 0.8 - k * 0.14))
				draw_circle(s[0], 17, Color("2a120c")); draw_circle(s[0] + Vector2(-4, 5), 9, Color("ffc34d"))
			elif s[2] == "smoke":
				if s[1].y > 0: draw_line(s[0] - Vector2(0, 26), s[0], Color("aebcc2"), 14, true)
				else: for k in 7: draw_circle(s[0] + Vector2((k - 3) * 15 + sin(game.clock * 2 + k) * 5, -14 - (k * 5 % 3) * 11), 24 * minf(1, s[3] * 2), Color(0.02, 0.02, 0.03, 0.85))
			elif s[2] == "puff":
				for k in 6: draw_circle(s[0] + Vector2((k - 2.5) * 13 + sin(game.clock * 3 + k) * 5, -14 - (k * 5 % 3) * 13), 20 * minf(1, s[3] * 2), Color(0.02, 0.02, 0.03, 0.8))
			elif s[2] in ["bolt", "back", "blade"]:
				var u: Vector2 = s[1].normalized()
				var c := Color("ff9a4a") if s[2] == "blade" else Color("ffd98a") if s[2] == "back" else Color("ffb060")
				if s[2] == "blade": draw_arc(s[0] - u * 30, 40, u.angle() - 0.8, u.angle() + 0.8, 14, c, 8, true)
				else: draw_line(s[0] - u * 26, s[0], Color(c, 0.5), 13, true); draw_circle(s[0], 9, c); draw_circle(s[0], 5, Color.WHITE)
			elif s[2] == "venom":
				draw_circle(s[0], 13, Color(0.6, 0.9, 0.2, 0.3)); draw_circle(s[0], 8, Color("b6e63a")); draw_circle(s[0] - s[1] * 0.02, 5, Color("7fae1f"))
			else:
				for k in 4: draw_colored_polygon(PackedVector2Array([s[0] + Vector2(k * 13 - 30, 0), s[0] + Vector2(k * 13 - 12, 0), s[0] + Vector2(k * 13 - 21 + signf(s[1].x) * 8, -22 - 18 * absf(sin(game.clock * 20 + k)))]), Color("cfe6ea"))
		for e in game.enemies:   # the heat-ray: a thread of light first, then the ray itself
			if e.kind == "tripod" and e.move == "ray" and e.st in ["wind", "act"]:
				var a: Vector2 = e.position + Vector2(e.face * 66, -170 + e.art.crouch * 40)
				var x: float = lv.arena.end.x if e.face > 0 else lv.arena.position.x
				var b := Vector2(x, e.position.y - 26)
				if e.st == "wind": draw_line(a, e.position + Vector2(e.face * 90, -26), Color(1, 0.5, 0.2, 0.4), 2, true); draw_line(e.position + Vector2(e.face * 90, -26), b, Color(1, 0.5, 0.2, 0.55), 2, true)
				else:
					for q in [[34.0, Color(1, 0.4, 0.1, 0.35)], [20.0, Color(1, 0.75, 0.35, 0.8)], [8.0, Color.WHITE]]:
						draw_line(a, e.position + Vector2(e.face * 90, -26), q[1], q[0] * 0.6, true); draw_line(e.position + Vector2(e.face * 90, -26), b, q[1], q[0], true)
		for l in game.loot:
			var p: Vector2 = l.n.position
			draw_texture_rect(game.glow, Rect2(p - Vector2(80, 80), Vector2(160, 160)), false, Color(1, 0.8, 0.35, 0.6 + 0.2 * sin(game.clock * 5)))
			draw_string(game.f_body, p + Vector2(-120, -44), Parts.ALL[l.id].name, HORIZONTAL_ALIGNMENT_CENTER, 240, 25, Color("ffe2a6"))
		for e in game.enemies:
			if e.stag > 0 and game.mode == "play":
				var p: Vector2 = e.position + Vector2(0, -e.hh - 34 + sin(game.clock * 9) * 4)
				draw_string(game.f_head, p - Vector2(100, 0), "FINISH IT", HORIZONTAL_ALIGNMENT_CENTER, 200, 26, Color("ff3b46"))

	func vent(a: Array) -> void:
		var p := Vector2((a[0] + 0.5) * 48, a[1] * 48)
		for k in 4: draw_circle(p + Vector2((k - 1.5) * 13, 2), 8, Color("1a0f0a"))
		var h: float = game.burning(a)
		if h == 0: return
		if h < 0:   # about to go: bubbles and a glow
			draw_texture_rect(game.glow, Rect2(p - Vector2(60, 50), Vector2(120, 80)), false, Color(1, 0.5, 0.1, 0.7))
			for k in 4: draw_circle(p + Vector2(sin(k * 2.4) * 18, -fposmod(game.clock * 60 + k * 11, 34)), 3.5, Color("ffc34d"))
			return
		draw_texture_rect(game.glow, Rect2(p - Vector2(130, 230), Vector2(260, 290)), false, Color(1, 0.45, 0.1, 0.5))
		for q in [[24.0, 132.0, Color("d8431a")], [16.0, 104.0, Color("ff8f2a")], [9.0, 68.0, Color("ffe9a0")]]:
			var l := PackedVector2Array(); var rr := PackedVector2Array()
			for k in 7:
				var u := k / 6.0
				var x: float = q[0] * (1 - u * u) * (0.8 + 0.3 * sin(game.clock * 23 + k * 1.9)) + 0.5
				var y: float = -q[1] * h * u
				var bend := sin(game.clock * 17 + k) * 7 * u
				l.append(p + Vector2(-x + bend, y)); rr.append(p + Vector2(x + bend, y))
			rr.reverse(); l.append_array(rr)
			if not Geometry2D.triangulate_polygon(l).is_empty(): draw_colored_polygon(l, q[2])

class Water extends Node2D:
	var game
	func _draw() -> void:
		var c: Color = game.level.pal[2]
		for r in game.level.runs:   # [x, y, width, is surface]
			draw_rect(Rect2(r[0] * 48, r[1] * 48 + (8 if r[3] else 0), r[2] * 48, 40 if r[3] else 48), Color(c.r * 0.25, c.g * 0.42, c.b * 0.4, 0.4))
			if r[3]:
				var pts := PackedVector2Array()
				for i in r[2] * 3 + 1: pts.append(Vector2(r[0] * 48 + i * 16, r[1] * 48 + 8 + sin(game.clock * 2.4 + i * 0.7) * 3))
				draw_polyline(pts, Color(c, 0.7), 3.0, true)

class Weather extends Node2D:   # dust, spores, snow or embers
	var game
	func _draw() -> void:
		var v: Vector2 = game.view
		var k: int = game.level.idx
		var t := Time.get_ticks_msec() * 0.001
		var fall: float = [9.0, -14.0, 75.0, -48.0, -11.0, 16.0, -55.0, -9.0, 14.0, 60.0, 80.0, -8.0, 110.0, -22.0, -12.0, -18.0][k]
		var c: Color = [Color(0.8, 0.95, 1, 0.22), Color(0.8, 1, 0.5, 0.35), Color(1, 1, 1, 0.75), Color(1, 0.55, 0.2, 0.7), Color(1, 1, 0.6, 0.35), Color(0.6, 1, 0.8, 0.35), Color(1, 0.55, 0.2, 0.75),
				Color(1, 0.95, 0.6, 0.35), Color(1, 0.9, 0.8, 0.3), Color(1, 0.5, 0.2, 0.8), Color(1, 1, 1, 0.8), Color(0.9, 0.85, 0.7, 0.35), Color(0.85, 0.95, 1, 0.8), Color(0.85, 0.6, 1, 0.4), Color(0.6, 1, 0.95, 0.4), Color(1, 0.7, 0.9, 0.45)][k]
		for i in [26, 34, 70, 46, 34, 34, 54, 30, 30, 70, 80, 34, 80, 40, 40, 46][k]:
			var a := absf(fposmod(sin(i * 91.7) * 4375.5, 1.0))
			var b := absf(fposmod(sin(i * 37.3) * 9137.3, 1.0))
			var p := Vector2(fposmod(a * v.x * 1.3 - game.cam.x * (0.4 + b * 0.6) + sin(t * (0.4 + b) + i) * 30, v.x), fposmod(b * v.y + t * fall * (0.5 + a), v.y))
			draw_circle(p, 1.3 + a * 2.2, Color(c, c.a * (0.4 + b * 0.6)))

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
			text(game.f_gore, game.menu_rect(0).position.y - 92, "APEX", 130, Color("d3131f"))
			text(game.f_body, game.menu_rect(0).position.y - 32, "Everything here is at the top of the food chain.", 32, Color("dfe9e8"))
			draw_string(game.f_body, Vector2(24, v.y - 22), "Version " + str(ProjectSettings.get_setting("application/config/version")), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("9fb8bd"))
			if v.y > v.x: text(game.f_body, v.y - 70, "Turn your phone sideways for a wider view", 26, Color("9fb8bd"))
			menu()
			return
		if game.mode == "pass":
			var a := clampf(minf(game.pass_t * 1.6, (5.0 - game.pass_t) * 2), 0, 1)
			var e: Dictionary = Level.ERAS[Level.era_of(game.level.idx)]
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.02, 0.03, clampf((5.2 - game.pass_t) * 2, 0, 1)))
			text(game.f_body, v.y * 0.36, e.when, 34, Color(0.62, 0.72, 0.74, a))
			text(game.f_gore, v.y * 0.36 + 84, e.name, 78, Color(0.83, 0.07, 0.12, a))
			text(game.f_body, v.y * 0.36 + 146, "You wake as %s." % e.you, 34, Color(1, 1, 1, a))
			if game.pass_note != "": text(game.f_body, v.y * 0.36 + 194, game.pass_note, 30, Color(1, 0.89, 0.65, a))
			return
		var per: int = pl.max_hp if pl.max_hp < 11 else ceili(pl.max_hp / 2.0)
		var gap := minf(38, (v.x - 340) / per)
		for i in pl.max_hp:  # lives as fangs, in two rows once there are many
			var p := Vector2(122 + (i % per) * gap, 30 + (i / per) * 44)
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
			var y := v.y - 46 if v.x > v.y else 150.0
			text(game.f_head, y - 12, game.BOSS[game.boss.kind][0], 26, Color("f1ede2"))
			draw_rect(Rect2((v.x - w) / 2, y, w, 10), Color(0, 0, 0, 0.7))
			draw_rect(Rect2((v.x - w) / 2, y, w * maxf(0, game.boss.hp) / game.boss.max_hp, 10), Color("c4101c"))
		if game.cap_t > 0:
			text(game.f_gore, v.y * (0.24 if v.x > v.y else 0.2), game.caption, 58, Color(0.85, 0.06, 0.1, minf(1, game.cap_t * 2)))
		if game.card_t > 0 and game.cap_t <= 0 and game.mode == "play":
			var a := minf(1, minf(game.card_t, 3.2 - game.card_t) * 1.6)
			text(game.f_head, v.y * 0.2, game.card.to_upper(), 58, Color(0.95, 0.95, 0.9, a))
		if game.hint_t > 0: text(game.f_body, v.y * 0.33 + 20, game.hint, 32, Color(1, 0.93, 0.8, minf(1, game.hint_t)))
		if game.mode == "dead":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.1, 0, 0.01, 0.55))
			text(game.f_gore, v.y * 0.4, "PREY", 110, Color("d3131f"))
			menu()
		if game.mode == "won":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.03, 0.05, 0.6))
			text(game.f_gore, v.y * 0.3, "APEX", 120, Color("d3131f"))
			text(game.f_body, v.y * 0.3 + 66, "Nothing left above you.  %d kills, %d deaths, %d:%02d" % [game.kills, game.deaths, int(game.clock) / 60, int(game.clock) % 60], 32, Color.WHITE)
			menu()
		if game.mode == "pause":
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.03, 0.05, 0.75))
			text(game.f_head, v.y * 0.2, Level.NAMES[game.level.idx].to_upper(), 50, Color("f1ede2"))
			menu()
	func menu() -> void:
		var m: Array = game.menu()
		for k in m.size():
			var r: Rect2 = game.menu_rect(k)
			var on: bool = k == game.sel and not game.pad.used
			draw_rect(r, Color(0.45, 0.05, 0.09, 0.85) if k == 0 or on else Color(0.12, 0.15, 0.18, 0.88))
			draw_rect(r, Color("ff3b46") if on else Color(1, 1, 1, 0.18), false, 2)
			draw_string(game.f_body, Vector2(r.position.x, r.get_center().y + 11), m[k][1], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 33, Color.WHITE)

# The help screen: every move, worded for whatever was used last.
class Help extends Node2D:
	var game
	var from := "title"   # where to go back to, and which menu line was marked
	var sel := 0
	var foot := 0.0       # where the last line ended
	func rows() -> Array:   # [move, how]
		var n: int = ["touch", "keys", "pad"].find(game.pad.dev)
		var pl: Player = game.player
		var all := [
			["Run", "Slide your left thumb", "A / D or the arrow keys", "Left stick or d-pad"],
			["Jump", "The Jump button. Hold it to go higher", "Space. Hold it to go higher", "A. Hold it to go higher"],
			["Climb", "Jump off a wall while sliding down it"],
			["Claw", "The Claw button", "J or left click", "X"],
			["Claw up", "Hold your thumb up and tap Claw", "Hold W and press J or click", "Hold up and press X"],
			["Claw down", "In the air, %s. You bounce off hits" % game.pad.word("dive")],
			["Pounce", "The Pounce button", "L, Shift or right click", "B, RB or RT"] if pl.can_dash and not pl.can_twice else ["Pounce", "The Pounce button. Twice in the air", "L, Shift or right click. Twice in the air", "B, RB or RT. Twice in the air"] if pl.can_dash else ["Pounce", "Not learned yet"],
			["Slam", "In the air, %s" % game.pad.word("slam")] if pl.can_slam else ["Slam", "Not learned yet"],
			["Roar", "%s. It stops small prey and breaks ice" % game.start_big(game.pad.word("roar"))] if pl.can_roar else [],
			["Turn a blow", "Claw at the very moment something strikes"] if pl.can_deflect else [],
			["Heal", "Hold Heal on the ground. Costs a third of your blood", "Hold H on the ground. Costs a third of your blood", "Hold Y on the ground. Costs a third of your blood"],
			["Finish", "Claw a big animal again once it staggers"],
			["Drop down", "On a thin ledge, aim down and jump"],
			["Swim", "Each jump is a stroke. Aim down to dive"],
			["Body parts", "Tap Body to change what you wear. Kept parts are always on", "I or Tab to change what you wear. Kept parts are always on", "View to change what you wear. Kept parts are always on"] if pl.owned.size() > 0 else ["Body parts", "Torn from your kills. Wear them for new abilities"],
			["Pause", "The button at the top right", "Esc or P", "Menu"]]
		all = all.filter(func(q): return q.size() > 0)
		if pl.has("talons"): all[5][1] += ". Eagle Talons add 2 damage"
		if pl.has("pedelegs"): all[2] = ["Climb", "Walk into a wall. Let go to hang still, up or down to crawl, jump to leap off"]
		if pl.has("wings"): all[1] = ["Jump", all[1][n + 1] + ". Again in the air for a wingbeat"]
		if game.desktop: all.append(["Fullscreen", "Ctrl+Cmd+F, or the menu" if OS.has_feature("macos") else "F11, or the menu"])
		return all.map(func(r): return [r[0], r[1] if r.size() == 2 else r[n + 1]])
	func _process(_dt: float) -> void:
		visible = game.mode == "help"
		if visible: queue_redraw()
	func _draw() -> void:
		var v: Vector2 = game.view
		var f: Font = game.f_body
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.04, 0.06, 0.99))
		draw_string(game.f_head, Vector2(28, 64), "HOW TO PLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("d3131f"))
		var s: Rect2 = game.body.shut()
		draw_rect(s, Color(1, 1, 1, 0.12))
		draw_string(f, s.position + Vector2(0, 38), "Close", HORIZONTAL_ALIGNMENT_CENTER, s.size.x, 30, Color.WHITE)
		var tall := v.y > v.x
		var x := 28.0 if tall else maxf(28, v.x / 2 - 560)
		var w := v.x - 2 * x - 180
		var rs := rows()
		var hs := rs.map(func(r): return f.get_multiline_string_size(r[1], HORIZONTAL_ALIGNMENT_LEFT, w, 28).y)
		var y := 150.0 if tall else 96.0
		var gap := minf(26, (v.y - y - 14 - hs.reduce(func(a, b): return a + b)) / rs.size())
		for k in rs.size():
			if k % 2 == 0: draw_rect(Rect2(x - 12, y, v.x - 2 * x + 24, hs[k] + gap), Color(1, 1, 1, 0.05))
			var base := y + gap / 2 + f.get_ascent(28)
			draw_string(f, Vector2(x, base), rs[k][0], HORIZONTAL_ALIGNMENT_LEFT, 170, 28, Color("9fb8bd"))
			draw_multiline_string(f, Vector2(x + 180, base), rs[k][1], HORIZONTAL_ALIGNMENT_LEFT, w, 28, -1, Color.WHITE)
			y += hs[k] + gap
		foot = y

# The body screen: one row per slot, one box per part.
class Body extends Node2D:
	var game
	var icons := {}
	var pick := "fangs"
	const GOLD := Color("e0b455")
	func _ready() -> void:
		for id in Parts.ALL:
			var b := Beast.new().setup(Parts.ALL[id].from)
			b.only = Parts.ALL[id].icon
			b.jaw = 0.5
			icons[id] = b
			add_child(b)
	func shown(id: String) -> bool:   # this era's parts, and any you still have from another
		return Parts.era(id) == Level.ERAS[Level.era_of(game.level.idx)].id or id in game.player.owned
	func boxes() -> Dictionary:
		var v: Vector2 = game.view
		var out := {}
		var side := 88.0
		var kept: Array = game.player.heirs
		var x0 := maxf(20, (v.x - side - 990) / 2) + side
		var wide := v.x - x0 - 20
		var rows := 6 if kept.size() > 0 else 5
		var y0 := 92.0 if v.x > v.y else 150.0
		var h := minf(150, (v.y - y0 - 18) / rows)
		for n in kept.size():   # what you keep for good has a row of its own on top
			var kw := minf(330, wide / maxi(3, kept.size()))
			out[kept[n]] = Rect2(x0 + n * kw + 4, y0 + 4, kw - 8, h - 8)
		if kept.size() > 0: y0 += h
		var most := 3
		for s in Parts.SLOTS: most = maxi(most, Parts.ALL.keys().filter(func(id): return Parts.ALL[id].slot == s and id not in kept and shown(id)).size())
		var w := minf(330, wide / most)
		for i in Parts.SLOTS.size():
			var n := 0
			for id in Parts.ALL:
				if Parts.ALL[id].slot != Parts.SLOTS[i] or id in kept or not shown(id): continue
				out[id] = Rect2(x0 + n * w + 4, y0 + i * h + 4, w - 8, h - 8)
				n += 1
		return out
	func steer(i: Dictionary) -> void:   # move the marker with keys or a controller
		var d := Vector2(float(i.get("right", false)) - float(i.get("left", false)), float(i.get("down", false)) - float(i.get("up", false)))
		var bs := boxes()
		if d != Vector2.ZERO:
			var from: Vector2 = bs[pick].get_center()
			var best := INF
			var to := pick
			for id in bs:
				var g: Vector2 = bs[id].get_center() - from
				if g.dot(d) < 5: continue
				var far := absf(g.dot(d)) + 3 * absf(g.dot(d.orthogonal()))
				if far < best: best = far; to = id
			pick = to
			game.sfx.play("hit", -14, 2.0)
		if i.get("ok", false) and pick in game.player.owned and game.mode == "body":
			game.player.wear(pick); game.sfx.play("squelch", -4)
	func shut() -> Rect2:
		return Rect2(game.view.x - 160, 20, 140, 56)
	func _process(_dt: float) -> void:
		visible = game.mode in ["body", "heir"]
		if not visible: return
		var bs := boxes()
		for id in icons:
			var b: Beast = icons[id]
			b.visible = id in game.player.owned
			if not b.visible: continue
			var r: Rect2 = bs[id]
			var wide := r.size.x > 250
			var sp: Dictionary = Beast.SPEC[b.kind]
			var span: float = {"head": sp.hs * 3.4, "leg": sp.H * 1.0 + sp.lw, "tail": sp.tail * 1.1, "wing": 60.0, "front": sp.L * 0.8, "torso": sp.L, "walk": 46.0, "arm": 74.0}[b.only]
			if b.kind in ["scorp", "queen"] and b.only == "leg": span = sp.ch * 3.4
			elif b.kind == "pede": span = 27.0 if b.only == "leg" else 56.0
			b.scale = Vector2.ONE * (54.0 if wide else 27.0) / span * (0.8 if sp.head == "dino" and b.only == "head" else 1.0)
			b.position = r.position + (Vector2(48, r.size.y * 0.5) if wide else Vector2(r.size.x - 34, r.size.y - 24))
			if b.kind in ["scorp", "queen"] and b.only == "leg": b.position.x -= 14 if wide else 10
			if b.kind == "pede": b.position.y += 12 * b.scale.y
			if b.only in ["tail", "wing"]: b.position.x += 18 if b.kind != "scorp" else 2
			if b.only == "tail" and b.kind in ["gulper", "tera", "flyer", "rap"]: b.scale *= {"gulper": 0.75, "tera": 0.7, "flyer": 0.55, "rap": 0.8}[b.kind]; b.position.x -= {"gulper": 6, "tera": 6, "flyer": 0, "rap": 0}[b.kind]
			if b.only == "wing" and b.kind == "flyer": b.scale *= 1.5
			if b.kind == "handler" and b.only == "tail": b.position.x -= 34 if wide else 22; b.scale *= 0.75
		queue_redraw()
	func _draw() -> void:
		var v: Vector2 = game.view
		var f: Font = game.f_body
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.04, 0.06, 0.99))
		draw_string(game.f_head, Vector2(28, 64), ("KEEP ONE" if game.player.heirs.is_empty() else "KEEP ONE MORE") if game.mode == "heir" else "YOUR BODY", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color("d3131f"))
		if game.mode == "heir": draw_string(f, Vector2(290 if game.player.heirs.is_empty() else 380, 60) if v.x > v.y else Vector2(28, 116), ("%s it again to keep it for good. " + Level.ERAS[Level.era_of(game.level.idx)].end) % ("Tap" if game.pad.used else "Choose"), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("ffe2a6"))
		var s := shut()
		draw_rect(s, Color(1, 1, 1, 0.12))
		draw_string(f, s.position + Vector2(0, 38), "Not yet" if game.mode == "heir" else "Close", HORIZONTAL_ALIGNMENT_CENTER, s.size.x, 30, Color.WHITE)
		var bs := boxes()
		var seen := {}
		for id in bs:
			var r: Rect2 = bs[id]
			var p: Dictionary = Parts.ALL[id]
			var kept: bool = id in game.player.heirs
			var row: String = "Kept" if kept else Parts.TITLE[p.slot]
			if not seen.has(row):
				seen[row] = true
				draw_string(f, Vector2(r.position.x - 84, r.get_center().y + 9), row, HORIZONTAL_ALIGNMENT_LEFT, 80, 28, GOLD if kept else Color("9fb8bd"))
			var on: bool = not kept and (game.player.has(id) if game.mode != "heir" else id == pick)
			var got: bool = id in game.player.owned
			draw_rect(r, Color("5a1218") if on else Color("3a2c12") if kept else Color(1, 1, 1, 0.08 if got else 0.03))
			if on or kept: draw_rect(r, Color("ff3b46") if on else GOLD, false, 3 if on else 2)
			if id == pick and not game.pad.used: draw_rect(r.grow(3), Color.WHITE, false, 3)
			if not got:
				draw_string(f, Vector2(r.position.x, r.get_center().y + 9), "Not found", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color(1, 1, 1, 0.28))
				continue
			var wide := r.size.x > 250
			var x := r.position.x + (100 if wide else 10)
			var w := r.size.x - (108 if wide else 18)
			var size := 27 if wide else 25
			size = int(minf(size, size * w / f.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x))
			draw_string(f, Vector2(x, r.position.y + 32), p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)
			var small := 23   # shrink the text until it fits
			while small > 15 and f.get_multiline_string_size(p.does, HORIZONTAL_ALIGNMENT_LEFT, w, small).y > r.size.y - 38: small -= 1
			draw_multiline_string(f, Vector2(x, r.position.y + 36 + small), p.does, HORIZONTAL_ALIGNMENT_LEFT, w, small, -1, Color("c9d6d6"))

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
	water = Water.new(); water.game = self; world.add_child(water)
	player = Player.new(); player.game = self; actors.add_child(player)
	sfx = Sfx.new(); add_child(sfx)
	var hl := CanvasLayer.new(); add_child(hl)
	weather = Weather.new(); weather.game = self; hl.add_child(weather)
	hud = Hud.new(); hud.game = self; hl.add_child(hud)
	pad = Pad.new(); pad.game = self; pad.dev = "touch" if DisplayServer.is_touchscreen_available() and not OS.has_feature("pc") else "keys"; Input.joy_connection_changed.connect(pad.gone); hl.add_child(pad)
	body = Body.new(); body.game = self; hl.add_child(body)
	help = Help.new(); help.game = self; hl.add_child(help)
	get_tree().root.size_changed.connect(relayout)
	relayout()
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: save_path = ""
	saved = read_save() if save_path != "" else {}
	if not saved.is_empty():
		sfx.switch(saved.get("sound", true)); buzz = saved.get("buzz", true); full = saved.get("full", true)
	desktop = OS.has_feature("pc") and save_path != ""
	if desktop:   # sizes are in real pixels, so a sharp screen needs more of them
		var k := maxf(1, DisplayServer.screen_get_scale())
		var most := Vector2(DisplayServer.screen_get_usable_rect().size) * 0.9
		var w := get_tree().root
		w.min_size = Vector2i(Vector2(640, 360) * k)
		w.size = Vector2i(Vector2(1280, 720) * minf(k, minf(most.x / 1280, most.y / 720)))
		w.move_to_center()
	set_full(full)
	restart()
	mode = "title"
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

func restart(area: int = Level.ERAS[0].areas[0]) -> void:   # a new hunt; body parts carry over unless wiped
	clock = 0; kills = 0; deaths = 0
	felled = []; got_hearts = []; cp_area = area; den = 0
	player.can_dash = false; player.can_slam = false; player.can_roar = false; player.can_deflect = false; player.can_twice = false; player.heirs = []; player.max_hp = 5; player.dress()
	respawn()

func respawn() -> void:
	travel(cp_area)
	player.hp = player.max_hp; player.blood = 0; player.art.gore = 0
	mode = "play"

# Loads an area and stands the player at its den, or at its far end when walking back.
func travel(area: int, back := false) -> void:
	for l in loot:   # never lose a part by dying or leaving
		gain(l.id, true); l.n.queue_free()
	loot.clear()
	for e in enemies: e.queue_free()
	enemies.clear(); shots.clear(); fx.wipe()
	level.load_area(area)
	player.art.setup(Level.ERAS[Level.era_of(area)].body)
	player.slam = false; player.slow = 0; player.fury = 0; burn = -1; sky_t = 2.5
	if area == 0 and player.can_dash: level.gift = "deflect"   # the pounce was learned eras ago
	hanging = level.icicles.duplicate(); due.clear()
	boss = null; focus = null; zoom_to = base_zoom()
	populate()
	player.position = level.back_in if back else level.dens[mini(den, level.dens.size() - 1)]
	if back: player.face = -1
	player.safe = player.position
	player.vel = Vector2.ZERO; player.inv = 0; player.dash_t = 0
	player.ice = level.icy()
	player.visible = true
	rested = -1 if back else den
	cam = player.position
	card = Level.NAMES[area]; card_t = 3.2
	Engine.time_scale = 1

const ROOM := 330.0   # nothing comes back closer to you than this

# Brings back everything that is not already here, except guardians and giants you have beaten.
func populate(arriving := true) -> void:
	var here := enemies.map(func(e): return e.tag)
	due.clear()
	for k in level.spawns.size():
		var tag := "%d:%d" % [level.idx, k]
		if tag in felled or tag in here: continue
		if arriving: bring(k)
		else: due.append(k)
	if not arriving: returning()

func bring(k: int) -> Enemy:
	var s: Array = level.spawns[k]
	var e := Enemy.new().setup(s[0], Level.at(s[1], s[2]), self, s.size() > 3 and s[3] == "elite")
	e.glass = s.size() > 3 and s[3] == "glass"
	e.tag = "%d:%d" % [level.idx, k]
	if e.swims(): e.pool = level.pool_at(s[1], s[2] - 1)
	actors.add_child(e); actors.move_child(e, 0)
	enemies.append(e)
	# Heirlooms are always on, so each one toughens what is still to come.
	e.max_hp = ceili(e.max_hp * (1 + (0.1 if grown(e) else 0.2) * player.heirs.size())); e.hp = e.max_hp
	if e.boss: boss = e
	return e

# After a rest: the ones too close to you wait until you have moved off.
func returning() -> void:
	for k in due.duplicate():
		var p := Level.at(level.spawns[k][1], level.spawns[k][2])
		if p.distance_to(player.position) < ROOM: continue
		due.erase(k)
		bring(k).cd = 1.6   # time to see it coming
		fx.dust(p - Vector2(0, 12), 26, level.pal[2], 240)

# --- saving ---------------------------------------------------------------

func save_game() -> void:
	var d := {v = 1, area = cp_area, den = den, owned = player.owned, worn = player.worn, dash = player.can_dash, slam = player.can_slam, roar = player.can_roar, deflect = player.can_deflect, twice = player.can_twice, heirs = player.heirs, max_hp = player.max_hp,
		felled = felled, hearts = got_hearts, clock = clock, kills = kills, deaths = deaths, luck = luck, sound = sfx.on, buzz = buzz, full = full}
	if not other.is_empty(): d.other = other
	saved = d
	if save_path == "": return
	var t := JSON.stringify(d)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f: f.store_string(t); f.close()
	var ls = _local()   # in a browser, keep a second copy that is written at once
	if ls: ls.write(t)

func _local():
	return JavaScriptBridge.get_interface("apexStore") if OS.has_feature("web") else null

func read_save() -> Dictionary:
	var t := ""
	var ls = _local()
	if ls:
		var v = ls.read()
		if v != null: t = str(v)
	if t == "" and save_path != "" and FileAccess.file_exists(save_path): t = FileAccess.get_file_as_string(save_path)
	var j := JSON.new()
	var d = j.data if t != "" and j.parse(t) == OK else null
	return d if d is Dictionary and d.get("v") == 1.0 else {}

func load_save(d: Dictionary) -> void:
	cp_area = clampi(int(d.area), 0, Level.NAMES.size() - 1); den = maxi(0, int(d.den))
	player.owned = d.owned.filter(func(k): return Parts.ALL.has(k))
	player.heirs = d.get("heirs", []).filter(func(k): return Parts.ALL.has(k))
	player.worn = {}
	for s in d.worn:
		var k: String = d.worn[s]
		if k in player.heirs:   # saved before 0.8, when an heirloom filled its slot: put on what it kept off
			for q in player.owned: if q not in player.heirs and Parts.ALL[q].slot == s: player.worn[s] = q
		elif Parts.ALL.has(k): player.worn[s] = k
	player.dress()
	player.can_dash = d.dash; player.can_slam = d.get("slam", false); player.can_roar = d.get("roar", false); player.can_deflect = d.get("deflect", false); player.can_twice = d.get("twice", false); player.max_hp = int(d.max_hp)
	other = d.get("other", {})
	felled = d.felled; got_hearts = d.hearts
	clock = d.clock; kills = int(d.kills); deaths = int(d.deaths); luck = d.luck
	respawn()

# --- menus ----------------------------------------------------------------

func menu() -> Array:   # [id, label]
	var snd := ["sound", "Sound: %s" % ("on" if sfx.on else "off")]
	match mode:
		"title":
			var m := [["new", "Tap again to erase this hunt" if sure else "New hunt"], snd]
			m.append(["help", "How to play"])
			if not saved.is_empty():
				m.push_front(["continue", "Continue"])
			if desktop: m.append_array([["full", full_label()], ["exit", "Quit"]])
			return m
		"pause":
			var m := [["resume", "Resume"], ["help", "How to play"], snd, ["buzz", "Vibration: %s" % ("on" if buzz else "off")], ["den", "Return to den"], ["quit", "Save and quit to title"]]
			if desktop: m.insert(4, ["full", full_label()])
			return m
		"dead": return [["den", "Wake in your den"], ["quit", "Quit to title"]]
		"won": return [["resume", "Keep hunting"], ["quit", "Quit to title"]]
	return []

func menu_ids(m: String) -> Array:
	mode = m
	return menu().map(func(q): return q[0])

func full_label() -> String:
	return "Fullscreen: %s" % ("on" if full else "off")

func set_full(v: bool) -> void:
	full = v
	if desktop and save_path != "": get_tree().root.mode = Window.MODE_FULLSCREEN if v else Window.MODE_WINDOWED

func menu_rect(k: int) -> Rect2:
	var top: float = view.y * ({"pause": 0.27, "title": 0.46}.get(mode, 0.55))
	if view.y > view.x: top = view.y * (0.52 if mode != "pause" else 0.3)
	var gap := minf(84, (view.y - top - 12) / menu().size())   # squeeze long menus onto short screens
	return Rect2(view.x / 2 - 240, top + k * gap, 480, gap - 10)

func choose(id: String) -> void:
	sfx.play("hit", -8, 1.5)
	if id != "new": sure = false
	match id:
		"continue": load_save(saved)
		"new":
			if not saved.is_empty() and not sure: sure = true; return
			sure = false
			if not saved.is_empty() and not saved.has("other"): other = saved   # out of sight, but not lost
			elif saved.has("other"): other = saved.other
			player.owned = []; player.worn = {}; player.dress(); luck = 0
			restart(); save_game(); begin("")
		"resume": mode = "play"
		"help": help.from = mode; help.sel = sel; mode = "help"; return
		"den": respawn()
		"sound": sfx.switch(not sfx.on); if not saved.is_empty(): save_game()
		"buzz": buzz = not buzz; save_game()
		"full":
			set_full(not full)
			if not saved.is_empty(): save_game()
			return
		"exit": get_tree().quit()
		"quit": save_game(); respawn(); card_t = 0; mode = "title"
	sel = 0

func rumble(ms: int) -> void:
	if not buzz or save_path == "": return
	if pad.used: Input.vibrate_handheld(ms)
	elif pad.dev == "pad": Input.start_joy_vibration(pad.joy, 0.35, minf(1, ms / 120.0), ms / 1000.0 + 0.05)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and pad: pad.let_go()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not saved.is_empty() and (mode in ["play", "pause", "body", "heir", "pass", "won"] or (mode == "help" and help.from == "pause")): save_game()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED] and mode == "play" and save_path != "" and not bot.is_valid(): mode = "pause"

func base_zoom() -> float:
	return 0.92 if view.y > view.x else 1.12

func _unhandled_key_input(e: InputEvent) -> void:
	if desktop and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed) or (e.keycode == KEY_F and e.ctrl_pressed and e.meta_pressed)): choose("full")

func _physics_process(dt: float) -> void:
	step(dt)

func step(dt: float) -> void:
	var i: Dictionary = bot.call() if bot.is_valid() else pad.read()
	cap_t -= dt; hint_t -= dt
	red = maxf(0, red - dt * 1.6)
	shake = maxf(0, shake - dt * 30)
	card_t -= dt
	if mode != "title": sfx.music("hunt" if boss and is_instance_valid(boss) and boss.awake else str(level.idx))
	if mode in ["title", "pause", "dead", "won"]:
		var m := menu()
		if (i.get("menu", false) or i.get("back", false)) and mode == "pause": mode = "play"
		elif mode in ["title", "pause"] or cap_t < -0.6:   # a beat before death can be tapped away
			if i.get("up", false): sel = posmod(sel - 1, m.size())
			if i.get("down", false): sel = posmod(sel + 1, m.size())
			if i.get("ok", false): choose(m[mini(sel, m.size() - 1)][0])
			else:
				for k in m.size():
					if menu_rect(k).has_point(i.get("spot", Vector2.INF)): choose(m[k][0]); break
		if mode in ["pause", "help"]: return
	elif mode == "play" and i.get("menu", false): mode = "pause"; sel = 0
	elif mode == "help":
		if i.get("ok", false) or i.get("menu", false) or i.get("back", false) or body.shut().has_point(i.get("spot", Vector2.INF)): mode = help.from; sel = help.sel
		return
	elif mode == "pass":
		pass_t += dt
		if pass_t > 5.2 or (pass_t > 0.7 and (i.jump_p or i.atk_p or i.get("ok", false) or i.get("spot", Vector2.INF) != Vector2.INF)): mode = "play"; card_t = 3.2
		return
	elif mode == "heir":
		if i.get("menu", false) or i.get("back", false) or body.shut().has_point(i.get("spot", Vector2.INF)):
			mode = "play"; player.position.x = level.exit_.position.x - 40; player.vel = Vector2.ZERO
			return
		body.steer(i)
		if i.get("ok", false) and body.pick not in player.heirs: ascend(body.pick); return
		var bs := body.boxes()
		for id in bs:
			if bs[id].has_point(i.get("spot", Vector2.INF)) and id in player.owned and id not in player.heirs:
				if body.pick == id: ascend(id); return
				body.pick = id; sfx.play("squelch", -4)
		return
	elif mode == "body":
		if i.get("body", false) or i.get("menu", false) or i.get("back", false) or body.shut().has_point(i.get("spot", Vector2.INF)): mode = "play"
		else:
			body.steer(i)
			var bs := body.boxes()
			for id in bs:
				if bs[id].has_point(i.get("spot", Vector2.INF)) and id in player.owned:
					player.wear(id); sfx.play("squelch", -4)
		return
	elif i.get("body", false) and mode == "play" and player.owned.size() > 0: mode = "body"; body.pick = player.owned[-1]; player.slam = false
	elif frozen > 0: frozen -= dt
	elif mode == "play":
		clock += dt
		player.step(dt, i)
		var ed := dt * (0.35 if player.slow > 0 else 1.0)
		for e in enemies.duplicate():
			if player.eyes_cd <= 0 and player.has("eyes") and e.st in ["wind", "act"] and e.tm < 0.2 and e.position.distance_to(player.position) < 260:
				player.eyes_cd = 5; player.slow = 0.8; sfx.play("heal", -8, 0.6)
			if e.bleed > 0 and e.stag <= 0:
				e.bleed -= dt
				if randf() < 0.3: fx.spray(e.position - Vector2(0, e.hh * 0.5), Vector2.UP, 1, 120, 1.4, e.kind)
				if e.bleed <= 0:
					hit(e, 1, Vector2.UP, true)
					if mode != "play" or e.is_queued_for_deletion(): continue
			if absf(e.position.x - player.position.x) < 1100 and absf(e.position.y - player.position.y) < 700: e.step(ed * pace(e))
		_shots(ed)
		_loot(dt)
		_contact()
		_places()
		if mode == "play": _doom(dt)
		if due.size() > 0 and mode == "play": returning()
	fx.step(dt)
	var look: Vector2 = focus if focus != null else player.position + Vector2(player.face * 70, -50)
	cam = cam.lerp(look, minf(1, dt * (9.0 if focus != null else 5.5)))
	zoom = lerpf(zoom, zoom_to, minf(1, dt * 7))
	var mid := view * Vector2(0.5, 0.5 if view.x > view.y else 0.42)
	var half := view / 2 / zoom
	var c := Vector2(clampf(cam.x, half.x + 20, level.W * T - half.x - 20), cam.y)
	world.scale = Vector2.ONE * zoom
	world.position = mid - c * zoom + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake

func _process(_dt: float) -> void:
	if desktop and get_tree().root.mode != Window.MODE_MINIMIZED:   # the system can change it too
		full = get_tree().root.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	for n in [hud, pad, water, weather, world.get_node("Front"), get_child(0).get_child(0)]: n.queue_redraw()

func start_big(s: String) -> String:
	return s[0].to_upper() + s.substr(1)

func say(s: String, t := 1.7) -> void:
	caption = s; cap_t = t

func _places() -> void:
	for i in level.dens.size():
		if player.position.distance_to(level.dens[i]) < 60 and player.floor_:
			if rested != i:
				rested = i; den = i; cp_area = level.idx
				player.hp = player.max_hp; player.art.gore = 0
				populate(false); save_game()
				hint = "Rested and saved. The hunted return"; hint_t = 2.4
				sfx.play("heal")
		elif rested == i and player.position.distance_to(level.dens[i]) > 250: rested = -1
	for i in level.hearts.size():
		var id := "%d:%d" % [level.idx, i]
		if id not in got_hearts and player.position.distance_to(level.hearts[i]) < 56:
			got_hearts.append(id)
			player.max_hp += 1; player.hp = player.max_hp
			hint = "YOU ATE A HEART. One more life"; hint_t = 4
			sfx.play("crunch"); sfx.play("squelch", 3); sfx.play("heal"); shake = 8; red = 0.6
			fx.spray(level.hearts[i] - Vector2(0, 30), Vector2.UP, 40, 380, 1.4)
			save_game()
	for c in hanging.duplicate():
		var p := Level.at(c[0], c[1])
		if absf(p.x - player.position.x - player.vel.x * 0.25) < 62 and player.position.y > p.y and player.position.y < p.y + 12 * T:
			hanging.erase(c); shots.append([p + Vector2(0, 36), Vector2(0, 40), "ice", 5.0])
			sfx.play("crunch", -6, 2.0)
	if level.exit_.has_point(player.position - Vector2(0, 10)):
		var on := Level.beside(level.idx, 1)
		if on < 0:   # the end of an era
			for l in loot: gain(l.id, true); l.n.queue_free()
			loot.clear()
			player.slam = false; player.dash_t = 0; mode = "heir"
			var new := player.owned.filter(func(k): return k not in player.heirs)
			if new.is_empty(): ascend("")
			else: body.pick = new[-1]
			return
		cp_area = on; den = 0
		travel(cp_area); save_game(); return
	if player.position.x < 0.7 * T and Level.beside(level.idx, -1) >= 0:
		travel(Level.beside(level.idx, -1), true); return
	for a in level.vents:
		if burning(a) > 0.4 and player.inv <= 0 and Rect2(a[0] * T + 6, a[1] * T - 118, T - 12, 118).intersects(player.box()): hurt(Vector2(signf(player.position.x - (a[0] + 0.5) * T), -0.6))
	if level.shrine != null and not player.knows(level.gift) and player.position.distance_to(level.shrine) < 62:
		if level.gift == "roar": player.can_roar = true; hint = "You learned to ROAR. %s" % start_big(pad.word("roar"))
		elif level.gift == "deflect": player.can_deflect = true; hint = "You learned to TURN A BLOW. Claw at the very moment something strikes"
		elif level.gift == "twice": player.can_twice = true; hint = "You learned to pounce TWICE before you land"
		elif level.gift == "slam": player.can_slam = true; hint = "You learned to SLAM. In the air, %s" % pad.word("slam")
		else: player.can_dash = true; hint = "You learned to POUNCE. %s, even in mid-air" % pad.word("dash") + (". Slam is now thumb down and Pounce" if player.can_slam and pad.used else ". Slam is now down and Pounce" if player.can_slam else "")
		hint_t = 6
		sfx.play("roar"); shake = 8; red = 0.5
		fx.dust(level.shrine - Vector2(0, 40), 40, Color("ffd98a"), 380)
		save_game()
	if boss and not boss.awake and level.arena.has_point(player.position - Vector2(0, 10)):
		boss.awake = true; boss.cd = 1.4
		level.shut = true
		sfx.play("ulla" if boss.kind == "tripod" else "roar", 5, 0.8); shake = 14
		boss.art.jaw = 1
		hint = BOSS[boss.kind][1]; hint_t = 2.2
	if level.spiked(player.position):
		hurt(Vector2.UP, true)

# 0 quiet, -1 about to burn, otherwise how high the flame stands.
func burning(a: Array) -> float:
	if a.size() > 2 and not (boss and is_instance_valid(boss) and boss.awake and boss.stag <= 0 and boss.hp <= boss.max_hp / 2): return 0.0
	var u := fposmod(clock + a[0] * 0.37, 3.4)
	return 0.0 if u < 1.7 else -1.0 if u < 2.6 else minf(1, minf((u - 2.6) * 8, (3.4 - u) * 5))

# What the place itself does: burning rocks, the fire front, tar.
func _doom(dt: float) -> void:
	if level.tarry(player.position - Vector2(0, 44)): hurt(Vector2.UP, true); return
	if level.sky and not (boss and is_instance_valid(boss) and boss.awake):
		sky_t -= dt
		if sky_t <= 0:
			sky_t = randf_range(1.0, 1.9)
			if level.dens.all(func(p): return p.distance_to(player.position) > 330): meteor(player.position.x + player.vel.x * 0.9 + randf_range(-70, 230) * player.face)
	if level.chase > 0 and boss == null and player.position.x > level.chase:
		if burn < 0: burn = level.chase - 460; sfx.play("roar", 6, 0.5); say("RUN", 1.4)
		burn = maxf(burn + 236 * dt, player.position.x - 820)
		shake = maxf(shake, 3.5)
		if player.position.x < burn + 26: burn -= 330; hurt(Vector2(1, -0.6)); player.position.x += 4
	else: burn = -1

func meteor(x: float, up := 0.0) -> void:
	var c := Vector2i(int(x / T), int((player.position.y - 20) / T))
	if level.tile(c.x, c.y) == 1: return
	var a := c.y; var b := c.y
	while level.tile(c.x, a - 1) != 1: a -= 1
	while level.tile(c.x, b + 1) not in [1, 3, 4]: b += 1
	shots.append([Vector2(x, a * T - 20 + up), Vector2(0, 150), "meteor", 6.0, a * T, (b + 1) * T])

func goes_on() -> bool:
	return level.exit_.has_area() and Level.beside(level.idx, 1) < 0

func begin(note: String) -> void:
	mode = "pass"; pass_t = 0; pass_note = note; card_t = 0; hint_t = 0; cap_t = 0

# Leaves an era for the next one, keeping one part, every move and every heart.
func ascend(id: String) -> void:
	if id != "" and id not in player.owned: return
	if id != "" and id not in player.heirs: player.heirs.append(id)
	player.owned = player.heirs.duplicate(); player.worn = {}
	player.dress(); player.meals = 0
	luck = 0; den = 0
	cp_area = Level.ERAS[Level.era_of(level.idx) + 1].areas[0]
	respawn(); save_game()
	sfx.play("roar", 0, 0.7)
	begin("" if id == "" else "%s is part of you now." % Parts.ALL[id].name)

# The world answers what you have become: for each heirloom, everything moves and strikes 7% faster.
# Guardians after the modern ones were made for a grown hunter, so they gain less.
func pace(e: Enemy = null) -> float:
	return 1 + (0.02 if e and grown(e) else 0.07) * player.heirs.size()

func grown(e: Enemy) -> bool:
	return e.boss and e.kind not in ["bear", "polar"]

func _contact() -> void:
	if player.inv > 0 or player.dash_t > 0 or player.slam or mode != "play": return
	var b := player.box()
	for e in enemies:
		if e.stag > 0 or e.flipped > 0 or e.held > 0 or (e.move == "stride" and e.st == "act"): continue   # a stride goes over your head
		if (e.strike.has_area() and e.strike.intersects(b)) or e.box().grow(-5 if not e.boss else -16).intersects(b):
			if turned(e): return
			hurt(Vector2(signf(player.position.x - e.position.x), -0.6), false, force(e.boss)); return
	for s in shots:
		if s[2] in ["blade", "back", "puff"] or (s[2] == "meteor" and s[0].y < s[4] + 20): continue
		if Rect2(s[0] - Vector2(16, 26), Vector2(32, 34)).intersects(b):
			hurt(Vector2(signf(s[1].x), -0.6), false, force(false)); return

# After three eras of hearts, guardians hit for 2. See force().
func heavy() -> bool:
	return player.can_roar or player.can_twice

# What a blow costs you. With three heirlooms ordinary animals hit for 2 as well, and with four guardians hit for 3.
func force(guardian: bool) -> int:
	if guardian: return 3 if player.heirs.size() >= 4 else 2 if heavy() else 1
	return 2 if player.heirs.size() >= 3 else 1

# A claw thrown in the moment something strikes turns it aside.
func turned(e: Enemy) -> bool:
	if not (player.can_deflect or player.has("brain")) or player.since > 0.108 * (1 + player.count(["brain"])) or e.st != "act" or signf(e.position.x - player.position.x) != player.face: return false
	player.inv = 0.4; player.blood = minf(100, player.blood + 10)
	player.vel.x = -player.face * 240; player.lock = 0.1
	sfx.play("hit", 3, 2.8); shake = 8; frozen = 0.1
	fx.dust(player.position + Vector2(player.face * 40, -30), 20, Color("fff2b8"), 380)
	if not e.boss: e.held = 1.0
	return true

# Stops small prey, brings down icicles and breaks walls of ice.
func bellow(p: Player) -> void:
	sfx.play("roar", 4, 1.25); shake = maxf(shake, 12); rumble(80)
	for k in 3: fx.arc(p.position + Vector2(p.face * (30 + k * 40), -28), 0.0 if p.face > 0 else PI, 70 + k * 34)
	for e in enemies:
		if e.stag <= 0 and e.position.distance_to(p.position) < 340 and (not e.big() or e.kind == "selenite"): e.held = 1.4; e.strike = Rect2()
	for c in hanging.duplicate():
		if Level.at(c[0], c[1]).distance_to(p.position) < 560: hanging.erase(c); shots.append([Level.at(c[0], c[1]) + Vector2(0, 36), Vector2(0, 40), "ice", 5.0])
	var at := Vector2i(p.position / T)
	for y in range(at.y - 6, at.y + 6): for x in range(at.x - 6, at.x + 7):
		if level.rotten(x, y, 6):
			for q in level.smash(x, y, 6): fx.dust(q, 12, Color("dff3ff"), 340)
			sfx.play("crunch", 5, 1.5)

func sunk(e: Enemy) -> void:
	kills += 1
	if e.size > 1: felled.append(e.tag)
	enemies.erase(e); e.queue_free(); say("THE TAR KEEPS IT", 1.2); sfx.play("squelch", 2, 0.5)

func hurt(dir: Vector2, spikes := false, much := 1) -> void:
	if mode != "play" or (player.inv > 0 and not spikes): return
	var hide: bool = player.has("hide") and player.hide_cd <= 0
	if not spikes and (hide or (player.has("shield") and player.shell_cd <= 0)):
		if hide: player.hide_cd = 12
		else: player.shell_cd = 6
		player.inv = 0.9; player.vel = Vector2(dir.x * 260, -200); player.lock = 0.12
		sfx.play("hit", 0, 0.6); shake = 6
		fx.dust(player.position - Vector2(0, 26), 16, Color("7f9f72"), 260)
		return
	if not spikes and player.has("fan") and randf() < 0.2:
		player.inv = 0.6; sfx.play("swipe", 0, 1.8); fx.dust(player.position - Vector2(0, 30), 12, Color("3f7f9a"), 260)
		return
	player.hp -= much
	player.inv = 1.2
	player.dash_t = 0; player.slam = false
	rumble(70)
	sfx.play("hurt"); shake = 12; red = 1; frozen = 0.09
	fx.spray(player.position - Vector2(0, 24), dir, 22)
	if not player.has("scorplegs"): player.vel = Vector2(dir.x * 380, -380); player.lock = 0.18
	if player.has("spines") and player.hp > 0 and not spikes:
		fx.arc(player.position - Vector2(0, 26), 0.0 if dir.x < 0 else PI, 90)
		for e in enemies.duplicate(): if e.stag <= 0 and e.box().grow(70).has_point(player.position - Vector2(0, 26)): hit(e, 3, -dir, true)
	if player.hp <= 0:
		mode = "dead"; deaths += 1; cap_t = 0; sel = 0
		player.visible = false
		sfx.play("crunch"); sfx.play("squelch")
		tear(player.art.kind, player.position, player.face, Vector2(dir.x, -0.8), "burst")
	elif spikes:
		player.position = player.safe; player.vel = Vector2.ZERO

# --- the player's attacks -------------------------------------------------

func slam_meets(p: Player) -> bool:
	for e in enemies: if e.stag <= 0 and p.box().intersects(e.box()): return true
	return false

# The end of a slam: hurts everything close by, turns a pede on its back and goes through rotten wood.
func slam(p: Player) -> void:
	var far := 150.0 if p.has("plates") else 95.0
	var met := false
	p.inv = maxf(p.inv, 0.3)
	shake = maxf(shake, 9); rumble(60)
	sfx.play("boom", -2); fx.dust(p.position, 18, Color("ffe2a6"), 260)
	for s in [-1, 1]: fx.arc(p.position + Vector2(0, -8), 0.0 if s > 0 else PI, far * 0.8)
	var r := Rect2(p.position + Vector2(-far, -58), Vector2(far * 2, 72))
	for e in enemies.duplicate():
		if not r.intersects(e.box()): continue
		met = true
		if e.kind == "pede" and e.stag <= 0: e.flipped = 3.2; e.strike = Rect2(); e.vel = Vector2(0, -260); sfx.play("crunch", 2)
		elif e.kind == "selenite" and e.stag <= 0: e.held = 1.4
		elif not e.big(): e.held = 0.5
		hit(e, 3 if p.has("plates") else 2, Vector2(signf(e.position.x - p.position.x), -0.4))
	if mode != "play": return
	var broke := false
	for x in [0, -20, 20]: broke = break_wood(p.position + Vector2(x, 8)) or broke
	if broke: p.floor_ = false; p.vel.y = 120
	elif met and not p.floor_: p.vel.y = -560; p.dash_ok = true; p.air_jump = true

# Machine Legs: a hard landing hits whatever stands close.
func stomp(p: Player) -> void:
	var r := Rect2(p.position + Vector2(-90, -50), Vector2(180, 62))
	for s in [-1, 1]: fx.arc(p.position + Vector2(0, -8), 0.0 if s > 0 else PI, 64)
	shake = maxf(shake, 4); sfx.play("boom", -9, 1.5)
	for e in enemies.duplicate(): if e.stag <= 0 and r.intersects(e.box()): hit(e, 1, Vector2(signf(e.position.x - p.position.x), -0.3), true)

func break_wood(p: Vector2) -> bool:
	var gone := level.smash(int(p.x / T), int(p.y / T))
	for q in gone: fx.dust(q, 12, Color("8a5a30"), 300)
	if gone.size() > 0: sfx.play("crunch", 4, 0.7); sfx.play("boom", -4)
	return gone.size() > 0

func claw(r: Rect2, d: Vector2, dmg := 1) -> bool:
	var got := false
	for e in enemies.duplicate():
		if r.intersects(e.box()): 
			if player.has("rexjaws") and not got and player.combo % 4 == 3: dmg += 4; sfx.play("crunch", 4, 0.7)
			if player.has("jaws") and not got and player.combo % 3 == 2: dmg += 2; sfx.play("crunch", 3)
			got = true; hit(e, dmg, d)
	for s in shots.duplicate():
		if s[2] in ["venom", "bolt"] and player.can_deflect and r.has_point(s[0]):   # straight back where it came from
			s[1] = -s[1].normalized() * 620 if s[2] == "bolt" else Vector2(d.x * 560, -120); s[2] = "back"; s[3] = 1.4; got = true; sfx.play("hit", 2, 2.6)
		elif s[2] in ["rock", "ice", "venom", "bolt", "meteor"] and r.has_point(s[0]): shots.erase(s); fx.dust(s[0], 12); got = true
	return got

func pounce_hits(p: Player) -> void:
	for e in enemies.duplicate():
		if e not in p.struck and p.box().grow(8).intersects(e.box()):
			p.struck.append(e); hit(e, 1 + 2 * p.count(["fin"]) + p.count(["horns"]), Vector2(p.face, 0))
			if p.has("horns") and is_instance_valid(e) and not e.boss: e.held = 0.8

func hit(e: Enemy, dmg: int, d: Vector2, bleeding := false) -> void:
	if e.boss and not e.awake: return
	if e.stag > 0:
		if mode == "play": execute(e)
		return
	if not bleeding and not player.slam and e.armoured(d) and not player.has("queenclaw") and d != Vector2.UP:
		sfx.play("hit", -2, 2.6); fx.dust(e.position - Vector2(signf(e.position.x - player.position.x) * e.hw * 0.7, e.hh * 0.6), 7, Color("ffe2a6"), 260)
		return
	if player.has("pincers") and not bleeding and not e.big(): e.held = 0.7
	if player.has("sickle") and not bleeding and e.hp == e.max_hp: dmg += 2
	if player.has("condorclaws") and not bleeding and e.hp < e.max_hp * 0.5: dmg += 1
	e.hp -= dmg
	if player.has("sabres") and e.big() and not e.boss and e.hp <= e.max_hp * 0.25: e.hp = 0
	if player.has("fangs") and not bleeding and e.bleed <= 0: e.bleed = 1.1
	e.art.flash = 1.0
	if player.has("frost") and not bleeding: e.chill = 1.5
	player.blood = minf(100, player.blood + (0 if bleeding else 11 + 4 * player.count(["mane"]) + 6 * player.count(["ribbon"])))
	player.art.gore = minf(1, player.art.gore + 0.07)
	var at := e.position + Vector2(clampf(player.position.x - e.position.x, -e.hw * 0.7, e.hw * 0.7), -e.hh * 0.55)
	fx.spray(at, (d + Vector2(0, -0.35)).normalized(), 16, 420.0, 0.7, e.kind)
	fx.spray(at, -d, 5, 220, 0.7, e.kind)
	sfx.play("hit"); sfx.play("squelch", -7, 1.4)
	frozen = 0.0 if bleeding else 0.045; shake = maxf(shake, 4)
	if not e.boss: e.vel.x += d.x * (190 if not e.big() else 70)
	if e.hp <= 0:
		if e.big():
			if e.kind == "pede": e.flipped = 0; e.art.rotation = 0; e.art.position.y = 0
			e.stag = 4.0 if not e.boss else 60.0
			e.strike = Rect2()
			sfx.play("growl", 2, 0.8); shake = 10
		else: die(e, d)

func die(e: Enemy, d: Vector2) -> void:
	kills += 1; ate(); player.fury = 8.0 if player.has("packjaws") else 0.0
	if e.boss or e.size > 1: felled.append(e.tag)
	rumble(40)
	enemies.erase(e)
	e.queue_free()
	var how: String = ["head", "half", "burst"].pick_random()
	if d.y > 0.5: how = "burst"
	tear(e.kind, e.position, e.face, d, how, e.size)
	drop_part(e.kind, e.position)
	say({"head": ["DECAPITATED", "HEADLESS"], "half": ["TORN IN HALF", "GUTTED"], "burst": ["RIPPED APART", "SHREDDED"]}[how].pick_random() if Beast.SPEC[e.kind].head != "star" else ["SMASHED OPEN", "SLAIN, AFTER ALL", "SCRAPPED"].pick_random(), 1.1)
	if e.glass: fx.dust(e.position - Vector2(0, e.hh * 0.5), 26, Color("8fe9e0"), 420); sfx.play("crunch", 0, 2.2)
	sfx.play("crunch"); sfx.play("squelch", 3, 0.8)
	shake = 11; frozen = 0.08
	player.blood = minf(100, player.blood + 12 + 15 * player.count(["diretail"]))
	player.art.gore = minf(1, player.art.gore + 0.2)

func ate() -> void:   # the gulper's maw feeds you
	player.meals += 1
	if player.has("maw") and player.meals % 2 == 0 and player.hp < player.max_hp: player.hp += 1; sfx.play("heal")

func hatch(p: Vector2, kind := "scorp") -> void:
	var e := Enemy.new().setup(kind, p, self)
	if kind == "scorp": e.whelp()
	else: e.glass = true; fx.dust(p - Vector2(0, 30), 30, Color("8fe9e0"), 400)
	e.tag = "whelp"; e.face = signf(player.position.x - p.x); e.vel = Vector2(e.face * 60, -300)
	actors.add_child(e); enemies.append(e)

func tear(kind: String, p: Vector2, face: float, d: Vector2, how: String, size := 1.0) -> void:
	var s: Dictionary = Beast.SPEC[kind]
	var mid := p + Vector2(0, (-s.H - 4) * size)
	var v := (d.normalized() + Vector2(0, -0.8)) * 330
	fx.spray(mid, d + Vector2(0, -0.6), 46, 560, 0.9, kind)
	fx.spray(mid, Vector2.UP, 26, 480, 1.4, kind)
	var end := mid + Vector2(face * s.L * 0.6, -4)
	if kind in ["eagle", "ptero", "tera"]:
		fx.gib(kind, "head", end, face, v + Vector2(0, -190))
		for k in 2: fx.gib(kind, "wing", mid, face, v.rotated(randf_range(-0.9, 0.9)))
		fx.gib(kind, "torso", mid, face, v * 0.4, true)
		return
	if kind == "fly":
		fx.gib(kind, "head", end, face, v + Vector2(0, -190))
		for k in 4: fx.gib(kind, "wing", mid, face, v.rotated(randf_range(-1.2, 1.2)))
		fx.gib(kind, "torso", mid, face, v * 0.4, true)
		return
	if kind == "pede":
		fx.gib(kind, "head", end, face, v + Vector2(0, -190), false, size)
		for k in 3: fx.gib(kind, ["front", "tail", "rear"][k], mid + Vector2((k - 1) * 42 * size, 0), face, v.rotated((k - 1) * 0.5) * 0.7, false, size)
		for k in 3: fx.gib(kind, "leg", mid, face, v.rotated(randf_range(-1.1, 1.1)), false, size)
		return
	if kind == "flyer":
		fx.gib(kind, "head", end, face, v + Vector2(0, -190))
		for k in 3: fx.gib(kind, "tail", mid, face, v.rotated(randf_range(-1.2, 1.2)))
		fx.gib(kind, "torso", mid, face, v * 0.4)
		return
	if kind in ["shark", "gulper", "mosa", "seal"]:
		fx.gib(kind, "head", end, face, v + Vector2(0, -190))
		fx.gib(kind, "torso", mid, face, v * 0.5, true)
		fx.gib(kind, "tail", mid - Vector2(face * 40, 0), face, v * 0.6 + Vector2(-face * 150, -120))
		return
	fx.gib(kind, "head", end, face, v * (1.25 if how != "half" else 0.6) + Vector2(0, -230), false, size)
	fx.gib(kind, "front", mid + Vector2(face * s.L * 0.25, 0), face, v * 0.55 + Vector2(face * 110, -60), false, size)
	fx.gib(kind, "rear", mid - Vector2(face * s.L * 0.25, 0), face, v * 0.35 + Vector2(-face * 130, -40), false, size)
	if how == "burst":
		for k in 3: fx.gib(kind, "leg", mid, face, v.rotated(randf_range(-1.1, 1.1)) * randf_range(0.7, 1.4), false, size)
	if s.tail > 20 and how != "head": fx.gib(kind, "tail", mid - Vector2(face * s.L * 0.5, 0), face, v * 0.5 + Vector2(-face * 160, -140), false, size)

func wait(t: float) -> void:
	await get_tree().create_timer(t, false, true).timeout

# A staggered beast can be finished: three bites, then something comes off.
func lost(e) -> bool:   # the area was left or restarted in the middle of a finisher
	if is_instance_valid(e) and not e.is_queued_for_deletion(): return false
	Engine.time_scale = 1; focus = null; zoom_to = base_zoom()
	return true

func execute(e: Enemy) -> void:
	mode = "kill"
	var low: bool = e.kind in ["croc", "komodo", "scorp", "pede", "queen", "mosa", "seal"]
	if e.boss or e.size > 1: felled.append(e.tag)
	var side := signf(player.position.x - e.position.x)
	if side == 0: side = -e.face
	var y := e.position.y
	var pa := player.art
	player.dash_t = 0; player.vel = Vector2.ZERO; player.visible = true
	var throat := e.position + Vector2(side * e.hw * 0.45, -e.hh * 0.55)
	e.face = side; e.art.scale = Vector2(side, 1) * e.size
	player.face = -side; pa.scale = Vector2(-side, 1)
	pa.rotation = side * 0.45 if not low else 0.0
	pa.air = false; pa.run = 0
	player.position = Vector2(throat.x + side * 34, y - (e.hh * 0.42 if not low else 0.0))
	focus = throat + Vector2(0, -10); zoom_to = base_zoom() * 1.75
	if low: e.art.limp = true; e.art.crouch = 0; e.art.rotation = PI; e.art.position.y = -e.hh * 0.9
	sfx.play("growl", 3, 0.8)
	for k in 3:
		pa.jaw = 1.0; pa.head_rot = -0.35
		await wait(0.2)
		if lost(e): return
		pa.jaw = 0.15; pa.head_rot = 0.4; pa.swipe = 0.6
		rumble(50)
		sfx.play("crunch", 2, 1.0 - k * 0.12); sfx.play("squelch", 3)
		shake = 7 + k * 3; red = 0.6
		pa.gore = minf(1, pa.gore + 0.3); e.art.gore = 1; e.art.jaw = 1; e.art.head_rot = randf_range(-0.6, 0.6)
		fx.spray(throat, Vector2(side * 0.6, -1), 34, 520, 0.8, e.kind)
		fx.spray(throat, Vector2(-side, -0.5), 18, 380, 0.7, e.kind)
		for w in 4:  # shake the bite
			player.position.x += 5 if w % 2 else -5
			await wait(0.045)
			if lost(e): return
	Engine.time_scale = 0.35
	sfx.play("crunch", 5, 0.6); sfx.play("squelch", 6, 0.6)
	shake = 20; red = 1
	var s: Dictionary = Beast.SPEC[e.kind]
	rumble(180)
	if low:
		say(BOSS[e.kind][2] if e.boss else "DISEMBOWELLED", 2.0 if e.boss else 1.6)
		enemies.erase(e); e.visible = false
		tear(e.kind, e.position, side, Vector2(-side * 0.4, -1), "half", e.size)
	else:
		say(BOSS[e.kind][2] if e.boss else "THE KING IS HEADLESS" if e.kind == "lion" else "SMASHED OPEN" if s.head == "star" else "DECAPITATED", 2.0)
		e.art.headless = true
		fx.gib(e.kind, "head", e.position + Vector2(side * (s.L * 0.6 * e.size), -e.hh * 0.8), side, Vector2(side * 210, -640), false, e.size)
	var stump: Vector2 = e.position + e.art.neck() * Vector2(side, 1) * e.size
	for k in (9 if not e.boss else 18):  # arterial spray in pulses
		if not low: fx.spray(stump, Vector2(side * 0.35, -1), 15 if k % 3 else 34, 640, 0.28, e.kind)
		else: fx.spray(throat, Vector2.UP, 14, 460, 0.8, e.kind)
		await wait(0.085)
		if lost(e): return
	Engine.time_scale = 1
	if not low:
		enemies.erase(e); e.visible = false
		fx.gib(e.kind, "front", e.position + Vector2(side * s.L * 0.25, -s.H), side, Vector2(side * 90, -60), false, e.size)
		fx.gib(e.kind, "rear", e.position - Vector2(side * s.L * 0.25, s.H), side, Vector2(-side * 90, -60), false, e.size)
		sfx.play("boom")
	var was_last := e.kind == "tripod"
	var was_boss := e.boss
	drop_part(e.kind, e.position)
	e.queue_free()
	kills += 1; ate(); player.fury = 8.0 if player.has("packjaws") else 0.0
	player.hp = mini(player.max_hp, player.hp + (2 if player.has("mane") else 1)); player.blood = 100
	pa.rotation = 0; pa.head_rot = 0; pa.jaw = 0
	player.position = Vector2(clampf(player.position.x, 3 * T, (level.W - 5) * T), y - 1)
	player.inv = 0.8
	focus = null; zoom_to = base_zoom()
	mode = "play"
	if was_boss:
		boss = null; shots.clear()
		for q in enemies.duplicate(): if q.tag == "whelp": die(q, Vector2.UP)
		level.shut = false
		sfx.play("roar" if not was_last else "ulla", 5, 1.2 if not was_last else 0.6)
		save_game()
	if was_last:
		await wait(5.0)   # time to grab what it dropped
		while mode in ["body", "pause"]: await wait(0.3)
		if mode == "play": mode = "won"; cap_t = 0; sel = 0; save_game()

# --- body parts -----------------------------------------------------------

func drop_part(kind: String, p: Vector2) -> void:
	var id := Parts.roll(kind, player.owned + loot.map(func(l): return l.id), luck, Level.era_id(level.idx))
	if id == "":
		luck += 0.15
		return
	luck = 0
	var b := Beast.new().setup(kind)
	b.only = Parts.ALL[id].icon
	b.gore = 1
	b.scale = Vector2.ONE * (0.9 if kind not in BOSS and kind != "carno" else 0.5)
	b.position = p - Vector2(0, 40)
	actors.add_child(b)
	loot.append({id = id, n = b, vel = Vector2(0, -420), life = 0.0})

func gain(id: String, quiet := false) -> void:
	if id in player.owned: return
	var p: Dictionary = Parts.ALL[id]
	player.owned.append(id)
	if not player.worn.has(p.slot): player.wear(id)
	if quiet: return
	hint = "%s. %s%s" % [p.name.to_upper(), "+2 damage when you %s in the air" % pad.word("dive") if id == "talons" else p.does, "" if player.has(id) else ". %s to wear" % pad.word("body")]
	hint_t = 4.5
	save_game()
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
	for k in n: shots.append([Vector2(clampf(player.position.x + randf_range(-330, 330), level.arena.position.x + 30, level.arena.end.x - 30), level.arena.position.y + 28 - k * 70), Vector2(0, 90), "rock", 5.0])

func wave(p: Vector2, s: int) -> void:
	shots.append([p + Vector2(s * 70, 0), Vector2(s * 370, 0), "wave", 1.7])

func _shots(dt: float) -> void:
	var keep: Array = []
	for s in shots:
		s[3] -= dt
		if s[2] in ["rock", "ice"]: s[1].y += 760 * dt
		elif s[2] == "smoke" and s[1].y > 0:
			s[1].y += 700 * dt
			if level.solid(s[0] + s[1] * dt + Vector2(0, 4)): s[0].y = level.arena.end.y - 2; s[1] = Vector2.ZERO; s[3] = 2.2; sfx.play("squelch", -6, 0.5)
		elif s[2] == "venom": s[1].y += 680 * dt
		elif s[2] == "meteor": s[1].y += 520 * dt
		s[0] += s[1] * dt
		if (s[2] in ["ice", "venom"] or (s[2] == "rock" and s[0].y > level.arena.position.y + T)) and level.solid(s[0] + Vector2(0, 14)):
			fx.dust(s[0], 14); sfx.play("hit", -6, 0.6); continue
		if s[2] == "puff":
			for e in enemies.duplicate():
				if e not in s[4] and e.stag <= 0 and e.box().grow(26).has_point(s[0] - Vector2(0, 24)): s[4].append(e); hit(e, 1, Vector2(signf(e.position.x - s[0].x), 0), true)
		if s[2] == "meteor" and s[0].y > s[5] - 12:
			fx.dust(s[0], 22, Color("ff8f2a"), 320); sfx.play("boom", -8, 1.4); shake = maxf(shake, 4); continue
		if s[2] in ["bolt", "blade", "back"]:
			if level.solid(s[0]): fx.dust(s[0], 6, Color("fff2b8"), 160); continue
			if s[2] != "bolt":
				var met := false
				for e in enemies.duplicate():
					if e.stag <= 0 and e.box().grow(8).has_point(s[0]): met = true; hit(e, 1 if s[2] == "blade" else 3, Vector2(signf(s[1].x), 0)); break
				if met: continue
		if s[2] == "wave" and level.solid(s[0] - Vector2(0, 10)): continue
		if s[3] > 0: keep.append(s)
	shots = keep
