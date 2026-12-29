class_name Pad extends Node2D
# Thumb controls: a floating stick on the left, four buttons on the right. Also reads the keyboard.
var game
var size := Vector2(1280, 720)
var used := false
var stick := -1
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var held := {}       # finger index -> button name
var tapped := {}
var spot := Vector2.INF   # where the last finger landed
var btn := {}

func layout(s: Vector2) -> void:
	size = s
	var tall := s.y > s.x
	var o := Vector2(s.x - 128, s.y - (230 if tall else 128))
	btn = {"jump": [o, 74.0], "claw": [o + Vector2(-150, 8), 66.0], "dash": [o + Vector2(-20, -152), 56.0], "heal": [o + Vector2(-158, -132), 48.0], "menu": [Vector2(s.x - 62, 62), 42.0], "body": [Vector2(s.x - 158, 62), 42.0]}
	queue_redraw()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.device != InputEvent.DEVICE_ID_EMULATION: used = true
			tapped["any"] = true
			spot = e.position
			if game.mode not in ["play", "kill"]: return
			for k in btn:
				if e.position.distance_to(btn[k][0]) < btn[k][1] * 1.2:
					held[e.index] = k; tapped[k] = true
					queue_redraw()
					return
			if e.position.x < size.x * 0.55 and stick < 0:
				stick = e.index; origin = e.position; knob = Vector2.ZERO
		else:
			held.erase(e.index)
			if e.index == stick: stick = -1; knob = Vector2.ZERO
	elif e is InputEventScreenDrag:
		if e.index == stick:
			knob = e.position - origin
			if knob.length() > 70:
				origin += knob - knob.limit_length(70); knob = knob.limit_length(70)
	elif e is InputEventKey and e.pressed and not e.echo:
		used = false
		tapped["any"] = true
		match e.physical_keycode:
			KEY_SPACE, KEY_K: tapped["jump"] = true; tapped["ok"] = true
			KEY_J, KEY_X: tapped["claw"] = true
			KEY_L, KEY_SHIFT: tapped["dash"] = true
			KEY_I, KEY_TAB: tapped["body"] = true
			KEY_ESCAPE, KEY_P: tapped["menu"] = true
			KEY_UP, KEY_W: tapped["up"] = true
			KEY_DOWN, KEY_S: tapped["down"] = true
			KEY_ENTER: tapped["ok"] = true
	queue_redraw()

func read() -> Dictionary:
	var h := held.values()
	var x := 0.0
	var y := 0.0
	if stick >= 0:
		if absf(knob.x) > 16: x = signf(knob.x)
		if absf(knob.y) > 34 and absf(knob.y) > absf(knob.x) * 0.9: y = signf(knob.y)
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): x = -1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): x = 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): y = -1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): y = 1
	var r := {x = x, y = y, jump = "jump" in h or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_K),
		jump_p = tapped.has("jump"), atk_p = tapped.has("claw"), dash_p = tapped.has("dash"),
		heal = "heal" in h or Input.is_physical_key_pressed(KEY_H), any = tapped.has("any"), body = tapped.has("body"), menu = tapped.has("menu"), up = tapped.has("up"), down = tapped.has("down"), ok = tapped.has("ok"), spot = spot}
	spot = Vector2.INF
	tapped.clear()
	return r

func _draw() -> void:
	if game.mode not in ["play", "kill"]: return
	var m: Vector2 = btn.menu[0]
	draw_circle(m, 42, Color(0, 0, 0, 0.45)); draw_arc(m, 42, 0, TAU, 40, Color("cfc9b4"), 2.5, true)
	for k in 2: draw_rect(Rect2(m.x - 12 + k * 16, m.y - 14, 8, 28), Color.WHITE)
	if game.player.owned.size() > 0:
		var b: Vector2 = btn.body[0]
		draw_circle(b, 42, Color(0, 0, 0, 0.45)); draw_arc(b, 42, 0, TAU, 40, Color("cfc9b4"), 2.5, true)
		draw_string(game.f_body, b + Vector2(-40, 9), "Body", HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color.WHITE)
	if not used: return
	var f: Font = game.f_body
	var p := origin if stick >= 0 else Vector2(150, btn.jump[0].y - 20)
	draw_circle(p, 78, Color(1, 1, 1, 0.06)); draw_arc(p, 78, 0, TAU, 40, Color(1, 1, 1, 0.22), 2, true)
	draw_circle(p + knob, 34, Color(1, 1, 1, 0.22))
	for k in btn:
		if k in ["body", "menu"] or k == "dash" and not game.player.can_dash: continue
		var on: bool = k in held.values()
		var ready: bool = k != "heal" or (game.player.blood >= 33 and game.player.hp < game.player.max_hp)
		var c: Color = {"jump": Color("8fc7d8"), "claw": Color("f1ede2"), "dash": Color("ffc34d"), "heal": Color("e0303c")}[k]
		draw_circle(btn[k][0], btn[k][1], Color(c, 0.4 if on else 0.13 if ready else 0.05))
		draw_arc(btn[k][0], btn[k][1], 0, TAU, 40, Color(c, 0.75 if ready else 0.2), 2.5, true)
		draw_string(f, btn[k][0] + Vector2(-60, 9), {"jump": "Jump", "claw": "Claw", "dash": "Pounce", "heal": "Hold\nheal".replace("\n", " ")}[k], HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color(1, 1, 1, 0.9 if ready else 0.35))
