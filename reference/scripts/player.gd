extends CharacterBody2D
class_name Player
## 玩家控制器（参考实现）。
## 位移能力：奔跑、可变高度跳跃、土狼时间、跳跃缓冲、二段跳、蹬墙滑跳、
## 扳手冲刺（破墙）、滑索。

signal jumped(kind: String)

const RUN_SPEED := 250.0
const ACCEL := 2400.0
const FRICTION := 2600.0
const AIR_ACCEL := 1800.0
const GRAVITY := 1500.0
const MAX_FALL := 640.0
const JUMP_VELOCITY := -520.0
const DOUBLE_JUMP_VELOCITY := -460.0
const WALL_JUMP_X := 310.0
const WALL_JUMP_Y := -480.0
const WALL_SLIDE_SPEED := 95.0
const COYOTE_TIME := 0.1
const JUMP_BUFFER_TIME := 0.12
const JUMP_CUT_SPEED := 200.0
const DASH_SPEED := 900.0
const DASH_TIME := 0.14
const DASH_COOLDOWN := 0.8
const WALL_LOCK_TIME := 0.16
const ZIP_SPEED := 480.0
const BOUNCE_SPEED := -840.0
const BODY_W := 14.0
const BODY_H := 22.0

var spawn_point := Vector2.ZERO
var facing := 1
var air_jumps := 1
var coyote := 0.0
var jump_buffer := 0.0
var dash_timer := 0.0
var dash_cd := 0.0
var dash_dir := 1
var wall_dir := 0
var wall_sliding := false
var wall_lock := 0.0
var cut_available := false
var zipline_active := false
var zipline_target := Vector2.ZERO
var invulnerable := 0.0
var alive := true
var input_enabled := true

var _jump_prev := false
var _dash_prev := false
var _was_on_floor := false
var stat_jumps := 0
var stat_double_jumps := 0
var stat_wall_jumps := 0
var stat_dashes := 0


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
	air_jumps = 1
	coyote = 0.0
	jump_buffer = 0.0
	dash_timer = 0.0
	dash_cd = 0.0
	wall_lock = 0.0
	wall_sliding = false
	wall_dir = 0
	cut_available = false
	zipline_active = false
	invulnerable = 0.0
	_jump_prev = Controls.jump_held
	_dash_prev = Controls.dash_held


func die() -> void:
	if not alive:
		return
	alive = false
	velocity = Vector2.ZERO


func revive() -> void:
	alive = true
	alive = true


func bounce() -> void:
	velocity.y = BOUNCE_SPEED
	cut_available = false
	air_jumps = 1
	wall_lock = 0.0


func start_zipline(target: Vector2) -> void:
	if zipline_active:
		return
	zipline_active = true
	zipline_target = target
	velocity = Vector2.ZERO
	cut_available = false


func _physics_process(delta: float) -> void:
	if not alive:
		return

	var axis: float = Controls.move_axis if input_enabled else 0.0
	var jump_held: bool = Controls.jump_held if input_enabled else false
	var dash_held: bool = Controls.dash_held if input_enabled else false
	var jump_pressed: bool = jump_held and not _jump_prev
	var dash_pressed: bool = dash_held and not _dash_prev
	_jump_prev = jump_held
	_dash_prev = dash_held

	# --- 滑索：沿直线匀速滑到终点，到达后给一个小的向上弹出 ---
	if zipline_active:
		var to := zipline_target - global_position
		var step := ZIP_SPEED * delta
		if to.length() <= step:
			global_position = zipline_target
			zipline_active = false
			velocity = Vector2(0.0, -60.0)
			air_jumps = 1
		else:
			global_position += to.normalized() * step
		return

	# --- 冲刺 ---
	if dash_pressed and dash_cd <= 0.0 and dash_timer <= 0.0:
		dash_dir = int(sign(axis)) if absf(axis) > 0.1 else facing
		facing = dash_dir
		dash_timer = DASH_TIME
		dash_cd = DASH_COOLDOWN
		cut_available = false
		stat_dashes += 1

	if dash_cd > 0.0:
		dash_cd = maxf(0.0, dash_cd - delta)

	if dash_timer > 0.0:
		dash_timer -= delta
		velocity = Vector2(dash_dir * DASH_SPEED, 0.0)
		move_and_slide()
		_hit_breakables()
		if dash_timer <= 0.0:
			velocity.x = dash_dir * RUN_SPEED * 0.5
		return

	# --- 墙面接触（来自上一帧 move_and_slide 的结果） ---
	wall_dir = 0
	if is_on_wall():
		var n := get_wall_normal()
		if absf(n.x) > 0.7:
			wall_dir = int(sign(-n.x))

	var on_floor := is_on_floor()
	if on_floor:
		coyote = COYOTE_TIME
		if not _was_on_floor:
			air_jumps = 1
	else:
		coyote = maxf(0.0, coyote - delta)
	_was_on_floor = on_floor

	# --- 跳跃缓冲 ---
	if jump_pressed:
		jump_buffer = JUMP_BUFFER_TIME
	elif jump_buffer > 0.0:
		jump_buffer = maxf(0.0, jump_buffer - delta)

	if wall_lock > 0.0:
		wall_lock = maxf(0.0, wall_lock - delta)

	# --- 蹬墙跳 ---
	if jump_buffer > 0.0 and wall_dir != 0 and not on_floor:
		velocity = Vector2(-wall_dir * WALL_JUMP_X, WALL_JUMP_Y)
		facing = -wall_dir
		wall_lock = WALL_LOCK_TIME
		jump_buffer = 0.0
		cut_available = true
		air_jumps = 1
		stat_wall_jumps += 1
		jumped.emit("wall")
	# --- 地面跳（含土狼时间） ---
	elif jump_buffer > 0.0 and (on_floor or coyote > 0.0):
		velocity.y = JUMP_VELOCITY
		jump_buffer = 0.0
		coyote = 0.0
		cut_available = true
		stat_jumps += 1
		jumped.emit("ground")
	# --- 二段跳 ---
	elif jump_buffer > 0.0 and air_jumps > 0 and not on_floor:
		velocity.y = DOUBLE_JUMP_VELOCITY
		air_jumps -= 1
		jump_buffer = 0.0
		cut_available = true
		stat_double_jumps += 1
		jumped.emit("double")

	# --- 可变高度：上升中松开跳跃键则截断上升速度 ---
	if cut_available:
		if velocity.y >= 0.0:
			cut_available = false
		elif not jump_held:
			velocity.y = maxf(velocity.y, -JUMP_CUT_SPEED)
			cut_available = false

	# --- 水平速度 ---
	if wall_lock <= 0.0:
		if absf(axis) > 0.01:
			var target := axis * RUN_SPEED
			velocity.x = move_toward(velocity.x, target, (ACCEL if on_floor else AIR_ACCEL) * delta)
			facing = int(sign(axis))
		else:
			velocity.x = move_toward(velocity.x, 0.0, (FRICTION if on_floor else AIR_ACCEL * 0.5) * delta)

	# --- 重力与贴墙下滑 ---
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	wall_sliding = (not on_floor) and wall_dir != 0 and velocity.y > 0.0
	if wall_sliding:
		velocity.y = minf(velocity.y, WALL_SLIDE_SPEED)

	if invulnerable > 0.0:
		invulnerable = maxf(0.0, invulnerable - delta)

	move_and_slide()


func _hit_breakables() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var collider := c.get_collider()
		if collider != null and collider.has_meta("breakable"):
			var cb = collider.get_meta("breakable")
			if cb is Callable and cb.is_valid():
				cb.call()


func _draw() -> void:
	# 简易像素工人：黑发、深色工装、暖黄头灯
	var half := Vector2(BODY_W * 0.5, BODY_H * 0.5)
	draw_rect(Rect2(-half.x, -half.y, BODY_W, BODY_H), Color("#3a5a8a"))
	draw_rect(Rect2(-half.x, -half.y, BODY_W, 7.0), Color("#e8b04b"))   # 安全帽
	draw_rect(Rect2(-half.x, -half.y + 7.0, BODY_W, 6.0), Color("#f2c9a0"))  # 脸
	draw_rect(Rect2(-half.x + 3.0, -half.y + 10.0, 3.0, 3.0), Color("#1a1a24"))
	draw_rect(Rect2(half.x - 6.0, -half.y + 10.0, 3.0, 3.0), Color("#1a1a24"))
	draw_rect(Rect2(-half.x + 2.0, half.y - 6.0, BODY_W - 4.0, 6.0), Color("#1b1d2b"))
	if wall_sliding:
		draw_rect(Rect2(-facing * 10.0 - 2.0, -6.0, 4.0, 4.0), Color("#fff3b0"))
	if dash_timer > 0.0:
		draw_rect(Rect2(-half.x - dash_dir * 6.0, -half.y + 4.0, BODY_W + 6.0, 4.0), Color("#ffd76a"))
