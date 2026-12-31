class_name Pad extends Node2D
# Touch (a floating stick and four buttons), keyboard and mouse, and controller. The last one used decides the prompts.
var game
var size := Vector2(1280, 720)
const KEYS := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_K], "claw": [KEY_J, KEY_X], "dash": [KEY_L, KEY_SHIFT], "heal": [KEY_H], "body": [KEY_I, KEY_TAB],
	"menu": [KEY_ESCAPE, KEY_P], "ok": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], "back": [KEY_ESCAPE]}
# Named by position, Xbox style: A is the bottom button on every controller.
const JOY := {"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT], "up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN],
	"jump": [JOY_BUTTON_A], "claw": [JOY_BUTTON_X], "dash": [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER], "heal": [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER],
	"body": [JOY_BUTTON_BACK], "menu": [JOY_BUTTON_START], "ok": [JOY_BUTTON_A], "back": [JOY_BUTTON_B]}
var dev := "keys"         # touch, keys or pad
var used: bool:           # are the thumb controls showing?
	get: return dev == "touch"
var joy := 0
var joy_down := {}
var axis := {}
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
			dev = "touch"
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
	elif e is InputEventMouse:
		if e.device == InputEvent.DEVICE_ID_EMULATION: return   # a finger, already handled above
		if e is InputEventMouseButton and e.pressed:
			dev = "keys"
			if e.button_index == MOUSE_BUTTON_LEFT:
				spot = e.position
				if game.mode != "play": return
				for k in ["menu", "body"]:
					if e.position.distance_to(btn[k][0]) < btn[k][1] * 1.2: tapped[k] = true; return
				tapped["claw"] = true
			elif e.button_index == MOUSE_BUTTON_RIGHT: tapped["dash"] = true
	elif e is InputEventKey and e.pressed and not e.echo:
		dev = "keys"
		if e.alt_pressed and e.keycode == KEY_ENTER: return   # fullscreen, see game.gd
		for k in KEYS:
			if e.physical_keycode in KEYS[k]: tapped[k] = true
	elif e is InputEventJoypadButton:
		if e.pressed:
			dev = "pad"
			joy = e.device
			joy_down[e.button_index] = true
			for k in JOY:
				if e.button_index in JOY[k]: tapped[k] = true
		else: joy_down.erase(e.button_index)
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5: dev = "pad"; joy = e.device
		var was: float = axis.get(e.axis, 0.0)
		axis[e.axis] = e.axis_value
		var now: float = e.axis_value
		match e.axis:   # a push past half way counts as one press
			JOY_AXIS_LEFT_X:
				if now > 0.55 and was <= 0.55: tapped["right"] = true
				if now < -0.55 and was >= -0.55: tapped["left"] = true
			JOY_AXIS_LEFT_Y:
				if now > 0.55 and was <= 0.55: tapped["down"] = true
				if now < -0.55 and was >= -0.55: tapped["up"] = true
			JOY_AXIS_TRIGGER_RIGHT:
				if now > 0.4 and was <= 0.4: tapped["dash"] = true
	queue_redraw()

func gone(device: int, connected: bool) -> void:   # controller unplugged or flat
	if connected or device != joy: return
	axis.clear(); joy_down.clear()
	if dev == "pad":
		dev = "keys"
		if game.mode == "play" and not game.bot.is_valid(): game.mode = "pause"

func let_go() -> void:   # focus went elsewhere, so releases may never arrive
	axis.clear(); joy_down.clear(); held.clear(); stick = -1; knob = Vector2.ZERO

func down(k: String) -> bool:
	for c in KEYS.get(k, []): if Input.is_physical_key_pressed(c): return true
	for c in JOY.get(k, []): if joy_down.has(c): return true
	return k in held.values()

func read() -> Dictionary:
	var x := 0.0
	var y := 0.0
	if stick >= 0:
		if absf(knob.x) > 16: x = signf(knob.x)
		if absf(knob.y) > 34 and absf(knob.y) > absf(knob.x) * 0.9: y = signf(knob.y)
	var ax: float = axis.get(JOY_AXIS_LEFT_X, 0.0)
	var ay: float = axis.get(JOY_AXIS_LEFT_Y, 0.0)
	if absf(ax) > 0.3: x = signf(ax)
	if absf(ay) > 0.5 and absf(ay) > absf(ax) * 0.9: y = signf(ay)
	if down("left"): x = -1
	if down("right"): x = 1
	if down("up"): y = -1
	if down("down"): y = 1
	var r := {x = x, y = y, jump = down("jump"), jump_p = tapped.has("jump"), atk_p = tapped.has("claw"), dash_p = tapped.has("dash"),
		heal = down("heal") or axis.get(JOY_AXIS_TRIGGER_LEFT, 0.0) > 0.4, spot = spot}
	for k in ["body", "menu", "up", "down", "left", "right", "ok", "back"]: r[k] = tapped.has(k)
	spot = Vector2.INF
	tapped.clear()
	return r

# The word for a control on whatever was used last.
func word(k: String) -> String:
	if k == "roar": return {"touch": "hold your left thumb up and tap Pounce", "keys": "hold W and press L or Shift", "pad": "hold up and press B or RT"}[dev]
	if k == "slam":   # needs the stick only once the pounce shares its button
		if game.player.can_dash: return {"touch": "hold your left thumb down and tap Pounce", "keys": "hold S and press L or Shift", "pad": "hold down and press B or RT"}[dev]
		return {"touch": "tap Slam", "keys": "press L or Shift", "pad": "press B or RT"}[dev]
	return {"touch": {"dash": "Tap Pounce", "body": "Tap Body", "dive": "hold your left thumb down and tap Claw"}, "keys": {"dash": "Press L or Shift", "body": "Press I", "dive": "hold S and press J or click"}, "pad": {"dash": "Press B or RT", "body": "Press View", "dive": "hold down and press X"}}[dev][k]

func _draw() -> void:
	if game.mode not in ["play", "kill"]: return
	var m: Vector2 = btn.menu[0]
	draw_circle(m, 42, Color(0, 0, 0, 0.45)); draw_arc(m, 42, 0, TAU, 40, Color("cfc9b4"), 2.5, true)
	for k in 2: draw_rect(Rect2(m.x - 12 + k * 16, m.y - 14, 8, 28), Color.WHITE)
	if not used: draw_string(game.f_body, m + Vector2(-40, 70), {"keys": "Esc", "pad": "Menu"}[dev], HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color(1, 1, 1, 0.6))
	if game.player.owned.size() > 0:
		var b: Vector2 = btn.body[0]
		draw_circle(b, 42, Color(0, 0, 0, 0.45)); draw_arc(b, 42, 0, TAU, 40, Color("cfc9b4"), 2.5, true)
		draw_string(game.f_body, b + Vector2(-40, 9), "Body", HORIZONTAL_ALIGNMENT_CENTER, 80, 26, Color.WHITE)
		if not used: draw_string(game.f_body, b + Vector2(-40, 70), {"keys": "I", "pad": "View"}[dev], HORIZONTAL_ALIGNMENT_CENTER, 80, 22, Color(1, 1, 1, 0.6))
	if not used: return
	var f: Font = game.f_body
	var p := origin if stick >= 0 else Vector2(150, btn.jump[0].y - 20)
	draw_circle(p, 78, Color(1, 1, 1, 0.06)); draw_arc(p, 78, 0, TAU, 40, Color(1, 1, 1, 0.22), 2, true)
	draw_circle(p + knob, 34, Color(1, 1, 1, 0.22))
	for k in btn:
		if k in ["body", "menu"] or k == "dash" and not (game.player.can_dash or game.player.can_slam): continue
		var on: bool = k in held.values()
		var ready: bool = k != "heal" or (game.player.blood >= 33 and game.player.hp < game.player.max_hp)
		var c: Color = {"jump": Color("8fc7d8"), "claw": Color("f1ede2"), "dash": Color("ffc34d"), "heal": Color("e0303c")}[k]
		draw_circle(btn[k][0], btn[k][1], Color(c, 0.4 if on else 0.13 if ready else 0.05))
		draw_arc(btn[k][0], btn[k][1], 0, TAU, 40, Color(c, 0.75 if ready else 0.2), 2.5, true)
		draw_string(f, btn[k][0] + Vector2(-60, 9), {"jump": "Jump", "claw": "Claw", "dash": "Pounce" if game.player.can_dash else "Slam", "heal": "Hold\nheal".replace("\n", " ")}[k], HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color(1, 1, 1, 0.9 if ready else 0.35))
