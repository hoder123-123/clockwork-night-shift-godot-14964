extends Node
## Central input state (autoload "Controls").
## Real keyboard is polled in _physics_process unless scripted == true.
## Tests / autopilot set scripted = true and drive the fields directly.

var scripted := false
var move_axis := 0.0
var jump_held := false
var dash_held := false
var interact_held := false
var pause_held := false


func _physics_process(_delta: float) -> void:
	if scripted:
		return
	move_axis = 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		move_axis -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		move_axis += 1.0
	jump_held = Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_W) \
		or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_Z)
	dash_held = Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_X) \
		or Input.is_key_pressed(KEY_J)
	interact_held = Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_F)
	pause_held = Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_P)


func reset() -> void:
	move_axis = 0.0
	jump_held = false
	dash_held = false
	interact_held = false
	pause_held = false
