extends CharacterBody2D
class_name Player
## 起始工程：只有基础奔跑与跳跃（v1）。
## TODO(1) 二段跳（空中再按一次跳跃，每次落地/蹬墙后重置）
## TODO(2) 土狼时间（0.1s）与跳跃缓冲（0.12s）
## TODO(3) 可变高度跳跃（上升中松开跳跃键截断上升）
## TODO(4) 蹬墙滑跳（贴墙下滑限速 95px/s；按跳弹开 vx=310，vy=-480）
## TODO(5) 扳手冲刺（Shift/X：900px/s 持续 0.14s，冷却 0.8s，可撞碎裂纹墙）
## TODO(6) 滑索（靠近 z 锚点自动滑向 Z 锚点，480px/s）
## TODO(7) 弹射风箱（bounce）：速度 ≥ 840px/s 向上

signal jumped(kind: String)

const RUN_SPEED := 250.0
const ACCEL := 2400.0
const FRICTION := 2600.0
const AIR_ACCEL := 1800.0
const GRAVITY := 1500.0
const MAX_FALL := 640.0
const JUMP_VELOCITY := -520.0
const BODY_W := 14.0
const BODY_H := 22.0

var spawn_point := Vector2.ZERO
var facing := 1
var alive := true
var input_enabled := true
var invulnerable := 0.0
var zipline_active := false
var wall_sliding := false
var wall_dir := 0
var stat_jumps := 0
var stat_double_jumps := 0
var stat_wall_jumps := 0
var stat_dashes := 0

var _jump_prev := false


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(BODY_W, BODY_H)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.name = "Body"
	add_child(col)
	spawn_point = global_position


func bounding_rect() -> Rect2:
	return Rect2(global_position - Vector2(BODY_W * 0.5, BODY_H * 0.5), Vector2(BODY_W, BODY_H))


func reset_to(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	invulnerable = 0.0
	_jump_prev = Controls.jump_held


func die() -> void:
	alive = false
	velocity = Vector2.ZERO


func bounce() -> void:
	pass  # TODO(7)


func start_zipline(target: Vector2) -> void:
	pass  # TODO(6)


func _physics_process(delta: float) -> void:
	if not alive:
		return
	var axis: float = Controls.move_axis if input_enabled else 0.0
	var jump_held: bool = Controls.jump_held if input_enabled else false
	var jump_pressed: bool = jump_held and not _jump_prev
	_jump_prev = jump_held

	var on_floor := is_on_floor()
	if jump_pressed and on_floor:
		velocity.y = JUMP_VELOCITY
		stat_jumps += 1
		jumped.emit("ground")

	if absf(axis) > 0.01:
		velocity.x = move_toward(velocity.x, axis * RUN_SPEED, (ACCEL if on_floor else AIR_ACCEL) * delta)
		facing = int(sign(axis))
	else:
		velocity.x = move_toward(velocity.x, 0.0, (FRICTION if on_floor else AIR_ACCEL * 0.5) * delta)

	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	if invulnerable > 0.0:
		invulnerable = maxf(0.0, invulnerable - delta)
	move_and_slide()


func _draw() -> void:
	var half := Vector2(BODY_W * 0.5, BODY_H * 0.5)
	draw_rect(Rect2(-half.x, -half.y, BODY_W, BODY_H), Color("#3a5a8a"))
	draw_rect(Rect2(-half.x, -half.y, BODY_W, 7.0), Color("#e8b04b"))
	draw_rect(Rect2(-half.x, -half.y + 7.0, BODY_W, 6.0), Color("#f2c9a0"))
	draw_rect(Rect2(-half.x + 3.0, -half.y + 10.0, 3.0, 3.0), Color("#1a1a24"))
	draw_rect(Rect2(half.x - 6.0, -half.y + 10.0, 3.0, 3.0), Color("#1a1a24"))
