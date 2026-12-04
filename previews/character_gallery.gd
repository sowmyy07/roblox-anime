extends Node3D
## Character gallery controls (play the scene to use them; the editor shows the same lineup).
##   Left-drag orbit · wheel zoom · right/middle-drag pan
##   1-5 focus a character · 0 whole lineup · T turntable · E cycle expressions · F front view

const EXPRESSIONS := ["(own)", "neutral", "happy", "smug", "grin", "smart", "evil_grin", "shock", "sad", "angry", "laugh", "worried"]

@onready var camera: Camera3D = $Camera
@onready var characters: Array[CharacterBase] = _find_characters()

var target := Vector3(0, 2.9, 0)
var yaw := 0.0
var pitch := 6.0
var distance := 25.0
var turntable := false
var _expr_i := 0
var _own_expr := {}
var _help: Label


func _ready() -> void:
	for c in characters: _own_expr[c] = c.expression
	_help = Label.new()
	_help.position = Vector2(16, 12)
	_help.add_theme_color_override("font_color", Color(0.1, 0.1, 0.12))
	_help.text = "Drag orbit · wheel zoom · right-drag pan · 1-5 focus · 0 all · T turntable · E expression · F front"
	var layer := CanvasLayer.new()
	layer.add_child(_help)
	add_child(layer)
	view_lineup()


func _find_characters() -> Array[CharacterBase]:
	var out: Array[CharacterBase] = []
	for c in $Characters.get_children():
		if c is CharacterBase: out.append(c)
	return out


## Whole lineup, seen from `yaw_deg` around the vertical axis (0 = front).
func view_lineup(yaw_deg := 0.0) -> void:
	target = Vector3(0, 2.8, -5.0); yaw = yaw_deg; pitch = 6.0; distance = 14.5
	_apply()


## One character filling the frame.
func view_character(i: int, yaw_deg := 0.0) -> void:
	target = characters[i].global_position + Vector3(0, 3.0, 0); yaw = yaw_deg; pitch = 5.0; distance = 7.5
	_apply()


func set_all_expressions(e: String) -> void:
	for c in characters: c.expression = _own_expr[c] if e == "(own)" else e


func _apply() -> void:
	var p := deg_to_rad(pitch); var y := deg_to_rad(yaw)
	camera.position = target + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * distance
	camera.look_at(target)


func _process(delta: float) -> void:
	if turntable:
		for c in characters: c.rotation.y += delta * 0.8


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= e.relative.x * 0.3; pitch = clampf(pitch + e.relative.y * 0.3, -10.0, 80.0); _apply()
		elif e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var b := camera.global_transform.basis
			target += (-b.x * e.relative.x + b.y * e.relative.y) * distance * 0.0015; _apply()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: distance = maxf(3.0, distance * 0.9); _apply()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = minf(80.0, distance * 1.1); _apply()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_0: view_lineup()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var i: int = e.keycode - KEY_1
				if i < characters.size(): view_character(i)
			KEY_T: turntable = not turntable
			KEY_F:
				for c in characters: c.rotation.y = 0.0
				yaw = 0.0; _apply()
			KEY_E:
				_expr_i = (_expr_i + 1) % EXPRESSIONS.size()
				set_all_expressions(EXPRESSIONS[_expr_i])
				_help.text = "Expression: " + EXPRESSIONS[_expr_i]
