extends Node2D
class_name GameLevel
## 关卡：从 ASCII 地图生成碰撞、机关、拾取物与美术。
## 图例：
##   #  实心砖      .  空气          =  单向板        ^  尖刺（致命）
##   P  出生点      K  检查点        g  齿轮（需集齐） B  弹射风箱
##   X  可破坏墙   1/2 相位平台(0/1) S  相位开关       z/Z 滑索起点/终点
##   e  出口门      p  巡逻齿轮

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
var _checkpoints: Array = []          # [{pos: Vector2, active: bool}]
var _exit_rect := Rect2()
var _exit_open := false
var _gear_areas: Array = []           # Area2D (freed when taken)
var _phase_platforms: Array = []      # [{body, shape, phase}]
var _breakables: Array = []           # [{body}]
var _patrols: Array = []              # PatrolGear
var _interact_prev := false
var _spawned := false
var _hazard_nodes: Array = []
var _solid_body: StaticBody2D


func build(id: String, data: Dictionary) -> void:
	level_id = id
	title = String(data.get("title", id))
	subtitle = String(data.get("subtitle", ""))
	target_time = float(data.get("target_time", 60.0))
	_spawned = false
	finished = false
	running = true
	_solid_body = StaticBody2D.new()
	_solid_body.name = "Solids"
	add_child(_solid_body)

	var raw: String = String(data["map"])
	var rows := raw.strip_edges().split("\n")
	if rows.size() < ROWS:
		while rows.size() < ROWS:
			rows.append("")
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
					_spawn_at(x, y)
				"K":
					_add_checkpoint(Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - 2.0))
				"g":
					_add_gear(Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5))
				"B":
					_add_pad(Vector2(x * TILE, y * TILE))
				"X":
					_add_breakable(Vector2(x * TILE, y * TILE))
				"1":
					_add_phase_platform(Vector2(x * TILE, y * TILE), 0)
				"2":
					_add_phase_platform(Vector2(x * TILE, y * TILE), 1)
				"S":
					_add_switch(Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - 12.0))
				"z":
					_ziplines.append({"a": Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5), "b": Vector2.ZERO})
				"Z":
					for z in _ziplines:
						if z["b"] == Vector2.ZERO:
							z["b"] = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
							break
				"e":
					_add_exit(Vector2(x * TILE, y * TILE))
				"p":
					_add_patrol(Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - 12.0))
	queue_redraw()


func _spawn_at(x: int, y: int) -> void:
	checkpoint_pos = Vector2(x * TILE + TILE * 0.5, (y + 1) * TILE - Player.BODY_H * 0.5 - 1.0)
	checkpoint_index = 0
	_spawned = true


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
	area.name = "Gear_%d" % total_gears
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
	var inner := Polygon2D.new()
	var pts2 := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0
		pts2.append(Vector2(cos(a), sin(a)) * 4.0)
	inner.polygon = pts2
	inner.color = Color("#7a5a1a")
	area.add_child(inner)
	area.body_entered.connect(_on_gear_entered.bind(area))
	add_child(area)
	_gear_areas.append(area)


func _add_checkpoint(pos: Vector2) -> void:
	_checkpoints.append({"pos": pos, "active": false})
	var area := Area2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, 44.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(pos.x, pos.y - 14.0)
	area.add_child(col)
	var idx := _checkpoints.size() - 1
	area.body_entered.connect(_on_checkpoint_entered.bind(idx))
	add_child(area)


func _add_pad(pos: Vector2) -> void:
	_pad_rects.append(Rect2(pos.x + 1.0, pos.y + 8.0, TILE - 2.0, 16.0))
	var area := Area2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE - 2.0, 14.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(pos.x + TILE * 0.5, pos.y + 12.0)
	area.add_child(col)
	area.body_entered.connect(_on_pad_entered)
	add_child(area)


func _add_breakable(pos: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, TILE)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = pos + Vector2(TILE * 0.5, TILE * 0.5)
	body.add_child(col)
	body.set_meta("breakable", Callable(self, "_shatter").bind(body))
	add_child(body)
	_breakables.append({"body": body, "pos": pos})


func _shatter(body: Node) -> void:
	if body == null or not is_instance_valid(body):
		return
	var origin := Vector2.ZERO
	var found := false
	for b in _breakables:
		if b["body"] == body:
			origin = b["pos"] + Vector2(TILE * 0.5, TILE * 0.5)
			found = true
			break
	if not found:
		return
	# 冲击波：击碎半径 34px 内的可破坏墙
	for b in _breakables:
		if b["body"] == null or not is_instance_valid(b["body"]):
			continue
		var c: Vector2 = b["pos"] + Vector2(TILE * 0.5, TILE * 0.5)
		if c.distance_to(origin) <= 34.0:
			b["body"].queue_free()
			b["body"] = null
	toast.emit("墙被扳手砸开了！")
	queue_redraw()


func _add_phase_platform(pos: Vector2, need_phase: int) -> void:
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE, TILE)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = pos + Vector2(TILE * 0.5, TILE * 0.5)
	col.disabled = (need_phase != phase)
	body.add_child(col)
	add_child(body)
	_phase_platforms.append({"body": body, "shape": col, "phase": need_phase, "pos": pos})


func _add_switch(pos: Vector2) -> void:
	_switch_pos.append(pos)
	var area := Area2D.new()
	area.position = pos
	var shape := CircleShape2D.new()
	shape.radius = 22.0
	var col := CollisionShape2D.new()
	col.shape = shape
	area.add_child(col)
	area.set_meta("is_switch", true)
	add_child(area)


func _add_exit(pos: Vector2) -> void:
	_exit_rect = Rect2(pos.x + 2.0, pos.y - 6.0, TILE - 4.0, TILE + 6.0)
	_exit_open = false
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


func _add_patrol(pos: Vector2) -> void:
	var g := PatrolGear.new()
	g.position = pos
	g.dir = 1 if (_patrols.size() % 2 == 0) else -1
	g.range_min_x = pos.x - 120.0
	g.range_max_x = pos.x + 120.0
	g.add_to_group("patrols")
	add_child(g)
	_patrols.append(g)


# ------------------------------------------------------------------ player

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

	# 交互：相位开关
	var interact := Controls.interact_held
	if interact and not _interact_prev:
		_try_interact()
	_interact_prev = interact

	# 滑索：靠近起点即挂上
	if not player.zipline_active:
		for z in _ziplines:
			if z["b"] != Vector2.ZERO and player.global_position.distance_to(z["a"]) < 16.0:
				player.start_zipline(z["b"])
				break

	# 掉出世界
	if player.global_position.y > ROWS * TILE + 60.0:
		_kill_player()

	# 巡逻齿轮接触
	for p in _patrols:
		if is_instance_valid(p) and p.bounding_rect().intersects(player.bounding_rect()):
			_kill_player()
			break


func _try_interact() -> void:
	for i in _switch_pos.size():
		var sp: Vector2 = _switch_pos[i]
		if player.global_position.distance_to(sp) < 34.0:
			toggle_phase()
			return


func toggle_phase() -> void:
	phase = 1 - phase
	for p in _phase_platforms:
		p["shape"].disabled = (p["phase"] != phase)
	toast.emit("齿轮闸门切换：相位 %s" % ("A" if phase == 0 else "B"))
	queue_redraw()


# ------------------------------------------------------------------ signals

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
	_exit_open = (gears >= total_gears)
	gear_changed.emit(gears, total_gears)
	toast.emit("齿轮 %d / %d" % [gears, total_gears])
	queue_redraw()


func _on_checkpoint_entered(body: Node, idx: int) -> void:
	if body != player:
		return
	if idx + 1 < checkpoint_index:
		return
	checkpoint_index = idx + 1
	checkpoint_pos = _checkpoints[idx]["pos"]
	for i in _checkpoints.size():
		if i <= idx:
			_checkpoints[i]["active"] = true
	checkpoint_reached.emit()
	toast.emit("检查点已记录")
	queue_redraw()


func _on_pad_entered(body: Node) -> void:
	if body == player and not player.zipline_active:
		player.bounce()
		toast.emit("弹射风箱！")


func _on_exit_entered(body: Node) -> void:
	if body != player or finished:
		return
	if gears < total_gears:
		toast.emit("钟还没上发条：还差 %d 个齿轮" % (total_gears - gears))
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
	toast.emit("咔嚓！回到检查点")
	queue_redraw()


func _complete() -> void:
	if finished:
		return
	finished = true
	running = false
	var stars := 1
	if time <= target_time:
		stars += 1
	if deaths == 0:
		stars += 1
	completed.emit({
		"level": level_id,
		"title": title,
		"time": time,
		"deaths": deaths,
		"gears": gears,
		"total_gears": total_gears,
		"stars": stars,
		"target_time": target_time,
	})


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	# 背景：深夜钟楼
	draw_rect(Rect2(0, 0, COLS * TILE, ROWS * TILE), Color("#141322"))
	for i in 6:
		var a := 0.03 + 0.015 * i
		draw_rect(Rect2(0, 60 + i * 72, COLS * TILE, 36), Color(0.72, 0.6, 0.35, a))
	# 大钟的月轮
	draw_circle(Vector2(COLS * TILE - 92.0, 96.0), 44.0, Color("#2a2740"))
	draw_circle(Vector2(COLS * TILE - 92.0, 96.0), 34.0, Color("#3a3558"))

	for r in _oneway_rects:
		draw_rect(r, Color("#8a7a5a"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color("#d8c08a"))
	for r in _solid_rects:
		draw_rect(r, Color("#3a3a58"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 3.0), Color("#6a6a92"))
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - 2.0, r.size.x, 2.0), Color("#26263c"))
	for r in _spike_rects:
		var n := 4
		for i in n:
			var x0: float = r.position.x + r.size.x * float(i) / n
			draw_colored_polygon(PackedVector2Array([
				Vector2(x0, r.end.y), Vector2(x0 + r.size.x / n * 0.5, r.position.y), Vector2(x0 + r.size.x / n, r.end.y)
			]), Color("#d9534f"))
	for r in _pad_rects:
		draw_rect(r, Color("#4a7f6a"))
		draw_rect(Rect2(r.position.x + 2.0, r.position.y - 4.0, r.size.x - 4.0, 4.0), Color("#8fe3b0"))
	for b in _breakables:
		if b["body"] != null and is_instance_valid(b["body"]):
			var p: Vector2 = b["pos"]
			draw_rect(Rect2(p.x, p.y, TILE, TILE), Color("#7a5a3a"))
			draw_line(Vector2(p.x, p.y), Vector2(p.x + TILE, p.y + TILE), Color("#3a2a1a"), 2.0)
			draw_line(Vector2(p.x + TILE, p.y), Vector2(p.x, p.y + TILE), Color("#3a2a1a"), 2.0)
	for pp in _phase_platforms:
		var active: bool = (pp["phase"] == phase)
		var col := Color("#e8a13a") if pp["phase"] == 0 else Color("#3aa7e8")
		if not active:
			col = Color(col.r, col.g, col.b, 0.22)
		draw_rect(Rect2(pp["pos"].x, pp["pos"].y, TILE, TILE), col)
		if active:
			draw_rect(Rect2(pp["pos"].x, pp["pos"].y, TILE, 3.0), Color("#fff2c0"))
	for sp in _switch_pos:
		draw_rect(Rect2(sp.x - 2.0, sp.y - 2.0, 4.0, 18.0), Color("#9aa4c0"))
		draw_circle(sp + Vector2(0, -6), 6.0, Color("#e8a13a") if phase == 0 else Color("#3aa7e8"))
		draw_rect(Rect2(sp.x - 14.0, sp.y + 14.0, 28.0, 4.0), Color("#59607a"))
	for z in _ziplines:
		if z["b"] != Vector2.ZERO:
			draw_line(z["a"], z["b"], Color("#c9c14a"), 2.0)
			draw_circle(z["a"], 5.0, Color("#fff3b0"))
			draw_circle(z["b"], 5.0, Color("#fff3b0"))
	for cp in _checkpoints:
		var base: Vector2 = cp["pos"]
		draw_rect(Rect2(base.x - 2.0, base.y - 52.0, 3.0, 54.0), Color("#9aa4c0"))
		var flag := Color("#ffd24a") if cp["active"] else Color("#5a618a")
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x + 1.0, base.y - 52.0), Vector2(base.x + 20.0, base.y - 45.0), Vector2(base.x + 1.0, base.y - 38.0)
		]), flag)
	# 出口门
	if _exit_rect.size.x > 0.0:
		draw_rect(_exit_rect, Color("#3c6e57") if _exit_open else Color("#3a3a4a"))
		draw_rect(Rect2(_exit_rect.position.x + 4.0, _exit_rect.position.y + 4.0, _exit_rect.size.x - 8.0, _exit_rect.size.y - 4.0),
			Color("#7fe0a8") if _exit_open else Color("#55556a"))
		draw_circle(Vector2(_exit_rect.end.x - 6.0, _exit_rect.position.y + _exit_rect.size.y * 0.55), 2.0, Color("#1c1c28"))
