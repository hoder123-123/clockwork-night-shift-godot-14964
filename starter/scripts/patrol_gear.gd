extends CharacterBody2D
class_name PatrolGear
## 巡逻齿轮：沿平台来回巡逻的敌人。
## 碰到玩家 -> 玩家死亡回到检查点；碰墙 / 到边界 / 前方悬空 -> 掉头。

const SPEED := 62.0
const GRAVITY := 1500.0

var dir := 1
var range_min_x := 0.0
var range_max_x := 0.0
var radius := 11.0
var _ray := PhysicsRayQueryParameters2D.new()


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var col := CollisionShape2D.new()
	col.shape = shape
	col.name = "Body"
	add_child(col)
	collision_layer = 2
	collision_mask = 1
	if range_max_x <= range_min_x:
		range_min_x = global_position.x - 60.0
		range_max_x = global_position.x + 60.0


func bounding_rect() -> Rect2:
	return Rect2(global_position - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + GRAVITY * delta, 640.0)
	velocity.x = dir * SPEED
	move_and_slide()
	if is_on_wall():
		dir = -dir
	if global_position.x <= range_min_x:
		dir = 1
	elif global_position.x >= range_max_x:
		dir = -1
	# 前方悬空检测
	if is_on_floor():
		_ray.from = global_position + Vector2(dir * 12.0, 0.0)
		_ray.to = global_position + Vector2(dir * 12.0, 42.0)
		_ray.collision_mask = 1
		_ray.exclude = [get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(_ray)
		if hit.is_empty():
			dir = -dir


func _draw() -> void:
	var c := Color("#c9a24a")
	var r := radius
	draw_circle(Vector2.ZERO, r, c)
	draw_circle(Vector2.ZERO, r * 0.45, Color("#3a2e1a"))
	for i in 8:
		var a := TAU * float(i) / 8.0
		var p := Vector2(cos(a), sin(a)) * (r + 1.0)
		draw_rect(Rect2(p - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), c)
