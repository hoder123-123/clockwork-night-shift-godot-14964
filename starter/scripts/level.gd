extends Node2D
class_name GameLevel
## 起始工程：关卡加载器（v1 基础版）。
## 已实现：# 实心砖、= 单向板、^ 尖刺、P 出生点、g 齿轮、e 出口、K 检查点占位、p 巡逻齿轮占位。
## TODO(1) 相位平台 1/2 与开关 S
## TODO(2) 可破坏墙 X（需玩家冲刺）
## TODO(3) 弹射风箱 B
## TODO(4) 巡逻齿轮 p（见 patrol_gear.gd）
## TODO(5) 滑索 z/Z
## TODO(6) 检查点 K 激活与重生点
## TODO(7) 计时、评星与结算统计

signal completed(stats: Dictionary)
signal gear_changed(count: int, total: int)
signal died_count_changed(deaths: int)
signal checkpoint_reached
signal toast(text: String)

const TILE := 24.0
const COLS := 40
const ROWS := 22

var level_id := ""
var title := ""
var subtitle := ""
var target_time := 60.0

var player: Player
var total_gears := 0
var gears := 0
var deaths := 0
var time := 0.0
var running := true
var finished := false
var phase := 0
var checkpoint_pos := Vector2.ZERO
var checkpoint_index := 0

var _solid_rects: Array = []
var _oneway_rects: Array = []
var _spike_rects: Array = []
var _pad_rects: Array = []
var _switch_pos: Array = []
var _ziplines: Array = []
var _checkpoints: Array = []
var _exit_rect := Rect2()
var _exit_open := true
var _gear_areas: Array = []
var _phase_platforms: Array = []
var _breakables: Array = []
var _patrols: Array = []
var _hazard_nodes: Array = []
var _solid_body: StaticBody2D


func build(id: String, data: Dictionary) -> void:
	level_id = id
	title = String(data.get("title", id))
	subtitle = String(data.get("subtitle", ""))
	target_time = float(data.get("target_time", 60.0))
	finished = false
	running = true
	_solid_body = StaticBody2D.new()
	_solid_body.name = "Solids"
	add_child(_solid_body)

	var raw: String = String(data["map"])
	var rows := raw.strip_edges().split("\n")
	for y in mini(rows.size(), ROWS):
		var line: String = rows[y]
		for x in mini(line.length(), COLS):
			var c := line[x]
			match c:
				"#":
					_add_solid_rect(Rect2(x * TILE, y * TILE, TILE, TILE))
				"=":
					_add_oneway(Vector2(x * TILE, y * TILE))
				"^":
					_spike_rects.append(Rect2(x * TILE + 2.0, y * TILE + 10.0, TILE - 4.0, 14.0))
					_add_hazard(Rect2(x * TILE + 2.0, y * TILE + 10.0, TILE - 4.0, 14.0))
				"P":
					checkpoint_pos = Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - Player.BODY_H * 0.5 - 1.0)
				"g":
					_add_gear(Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5))
				"e":
					_add_exit(Vector2(x * TILE, y * TILE))
				"K", "B", "X", "1", "2", "S", "z", "Z", "p":
					pass   # TODO: 尚未实现的机关 / 敌人
	queue_redraw()


func _add_solid_rect(r: Rect2) -> void:
	_solid_rects.append(r)
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = r.position + r.size * 0.5
	_solid_body.add_child(col)


func _add_oneway(pos: Vector2) -> void:
	_oneway_rects.append(Rect2(pos.x, pos.y + 1.0, TILE, 5.0))
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, 6.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.one_way_collision = true
	col.one_way_collision_margin = 4.0
	col.position = Vector2(pos.x + TILE * 0.5, pos.y + 4.0)
	body.add_child(col)
	add_child(body)


func _add_hazard(r: Rect2) -> void:
	var area := Area2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = r.position + r.size * 0.5
	area.add_child(col)
	area.body_entered.connect(_on_hazard_body)
	add_child(area)
	_hazard_nodes.append(area)


func _add_gear(pos: Vector2) -> void:
	total_gears += 1
	var area := Area2D.new()
	area.position = pos
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	var col := CollisionShape2D.new()
	col.shape = shape
	area.add_child(col)
	var art := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		pts.append(Vector2(cos(a), sin(a)) * 10.0)
	art.polygon = pts
	art.color = Color("#ffd24a")
	area.add_child(art)
	area.body_entered.connect(_on_gear_entered.bind(area))
	add_child(area)
	_gear_areas.append(area)


func _add_exit(pos: Vector2) -> void:
	_exit_rect = Rect2(pos.x + 2.0, pos.y - 6.0, TILE - 4.0, TILE + 6.0)
	_exit_open = true
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, 8.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(pos.x + TILE * 0.5, pos.y + TILE - 4.0)
	body.add_child(col)
	var area := Area2D.new()
	var ashape := RectangleShape2D.new()
	ashape.size = Vector2(TILE - 4.0, TILE + 8.0)
	var acol := CollisionShape2D.new()
	acol.shape = ashape
	acol.position = Vector2(pos.x + TILE * 0.5, pos.y + TILE * 0.5)
	area.add_child(acol)
	area.body_entered.connect(_on_exit_entered)
	add_child(area)


func spawn_player() -> Player:
	player = Player.new()
	player.name = "Player"
	player.position = checkpoint_pos
	add_child(player)
	player.reset_to(checkpoint_pos)
	player.spawn_point = checkpoint_pos
	return player


func _physics_process(delta: float) -> void:
	if not running or finished:
		return
	time += delta
	if player == null:
		return
	if player.global_position.y > ROWS * TILE + 60.0:
		_kill_player()


func _on_hazard_body(body: Node) -> void:
	if body == player:
		_kill_player()


func _on_gear_entered(body: Node, area: Area2D) -> void:
	if body != player:
		return
	if area.get_meta("taken", false):
		return
	area.set_meta("taken", true)
	gears += 1
	if is_instance_valid(area):
		area.queue_free()
	gear_changed.emit(gears, total_gears)
	toast.emit("齿轮 %d / %d" % [gears, total_gears])
	queue_redraw()


func _on_exit_entered(body: Node) -> void:
	if body != player or finished:
		return
	_complete()


func _kill_player() -> void:
	if finished or not running:
		return
	if player.invulnerable > 0.0:
		return
	deaths += 1
	player.reset_to(checkpoint_pos)
	player.invulnerable = 0.6
	died_count_changed.emit(deaths)
	toast.emit("咔嚓！回到起点")
	queue_redraw()


func _complete() -> void:
	if finished:
		return
	finished = true
	running = false
	completed.emit({
		"level": level_id,
		"title": title,
		"time": time,
		"deaths": deaths,
		"gears": gears,
		"total_gears": total_gears,
		"stars": 1,   # TODO(7): 按用时与失误评星
		"target_time": target_time,
	})


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	draw_rect(Rect2(0, 0, COLS * TILE, ROWS * TILE), Color("#141322"))
	for i in 6:
		var a := 0.03 + 0.015 * i
		draw_rect(Rect2(0, 60 + i * 72, COLS * TILE, 36), Color(0.72, 0.6, 0.35, a))
	draw_circle(Vector2(COLS * TILE - 92.0, 96.0), 44.0, Color("#2a2740"))
	draw_circle(Vector2(COLS * TILE - 92.0, 96.0), 34.0, Color("#3a3558"))
	for r in _oneway_rects:
		draw_rect(r, Color("#8a7a5a"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color("#d8c08a"))
	for r in _solid_rects:
		draw_rect(r, Color("#3a3a58"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), Color("#6a6a92"))
	for r in _spike_rects:
		var n := 4
		for i in n:
			var x0: float = r.position.x + r.size.x * float(i) / n
			draw_colored_polygon(PackedVector2Array([
				Vector2(x0, r.end.y), Vector2(x0 + r.size.x / n * 0.5, r.position.y), Vector2(x0 + r.size.x / n, r.end.y)
			]), Color("#d9534f"))
	if _exit_rect.size.x > 0.0:
		draw_rect(_exit_rect, Color("#3c6e57"))
		draw_rect(Rect2(_exit_rect.position.x + 4.0, _exit_rect.position.y + 4.0, _exit_rect.size.x - 8.0, _exit_rect.size.y - 4.0), Color("#7fe0a8"))
