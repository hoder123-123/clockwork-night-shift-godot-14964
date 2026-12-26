extends Node
## 起始工程主流程（v1）：主菜单只有一个「开始游戏」，只加载第一关。
## TODO(8) 主菜单列出已解锁关卡与最佳星级（存档读到 unlocked / best）
## TODO(9) 关卡选择、解锁流程（完成第 N 关解锁第 N+1 关）与存档（user://clockwork_profile.cfg）
## TODO(10) 结算界面：用时 / 失误 / 齿轮 / 三星评分 / 下一关
## TODO(11) 暂停界面（Esc）与重开（R）

const ORDER := ["L1", "L2", "L3", "L4"]

var unlocked := 1
var best := {}
var save_enabled := true
var mode := "boot"
var current_level: GameLevel = null
var current_id := ""
var paused := false

var _canvas: CanvasLayer
var _ui: Control
var _menu_box: VBoxContainer
var _hud: Control
var _result_box: VBoxContainer
var _level_label: Label
var _time_label: Label
var _gear_label: Label
var _death_label: Label
var _toast_label: Label
var _toast_left := 0.0
var _result_stats: Label


func _ready() -> void:
	Controls.scripted = false
	var args := OS.get_cmdline_user_args()
	if args.has("--run-tests"):
		Controls.scripted = true
		Controls.reset()
		var tr: Node = load("res://tests/test_runner.gd").new()
		tr.set("main_ref", self)
		add_child(tr)
		await tr.call("run_all")
		get_tree().quit(0 if tr.get("failed") == 0 else 1)
		return
	_build_ui()
	_show_menu()


func _build_ui() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 10
	add_child(_canvas)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.size = Vector2(960, 540)
	_canvas.add_child(_ui)
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "PingFang SC", "Arial Unicode MS"])
	theme.default_font = font
	theme.default_font_size = 18
	_ui.theme = theme

	_menu_box = VBoxContainer.new()
	_menu_box.position = Vector2(140, 70)
	_menu_box.size = Vector2(680, 420)
	_menu_box.add_theme_constant_override("separation", 10)
	_ui.add_child(_menu_box)
	var t := Label.new()
	t.text = "发条夜班"
	t.add_theme_font_size_override("font_size", 56)
	_menu_box.add_child(t)
	var sub := Label.new()
	sub.text = "CLOCKWORK NIGHT SHIFT  ·  钟楼夜班维修工"
	sub.add_theme_font_size_override("font_size", 16)
	_menu_box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	_menu_box.add_child(gap)
	var b := Button.new()
	b.name = "Btn_start"
	b.custom_minimum_size = Vector2(420, 42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "开始游戏（第一关）"
	b.pressed.connect(func(): start_level("L1"))
	_menu_box.add_child(b)
	var hint := Label.new()
	hint.text = "方向键 / A D 移动 · 空格 跳跃 · Esc 暂停 · Enter 开始"
	hint.add_theme_font_size_override("font_size", 13)
	_menu_box.add_child(hint)

	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.size = Vector2(960, 540)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_hud)
	_level_label = _hud_label(Vector2(16, 8), 18)
	_gear_label = _hud_label(Vector2(600, 8), 18)
	_time_label = _hud_label(Vector2(700, 8), 18)
	_death_label = _hud_label(Vector2(870, 8), 18)
	_toast_label = _hud_label(Vector2(0, 500), 18)
	_toast_label.size = Vector2(960, 30)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_result_box = VBoxContainer.new()
	_result_box.position = Vector2(230, 130)
	_result_box.size = Vector2(500, 300)
	_ui.add_child(_result_box)
	var rt := Label.new()
	rt.text = "关卡完成！"
	rt.add_theme_font_size_override("font_size", 40)
	_result_box.add_child(rt)
	_result_stats = Label.new()
	_result_stats.add_theme_font_size_override("font_size", 20)
	_result_box.add_child(_result_stats)
	var rh := Label.new()
	rh.text = "[Enter] 重开本关    [Esc] 返回主菜单"
	_result_box.add_child(rh)

	_set_visible_state("none")


func _hud_label(pos: Vector2, fsize: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fsize)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(l)
	return l


func _set_visible_state(state: String) -> void:
	mode = state
	_menu_box.visible = (state == "menu")
	_hud.visible = (state == "play")
	_result_box.visible = (state == "result")


func _show_menu() -> void:
	_clear_level()
	_set_visible_state("menu")


func _clear_level() -> void:
	if current_level != null and is_instance_valid(current_level):
		current_level.queue_free()
	current_level = null
	Controls.reset()


func start_level(id: String) -> void:
	_clear_level()
	current_id = id
	var data: Dictionary = Levels.get_level(id)
	current_level = GameLevel.new()
	current_level.name = "Level_" + id
	add_child(current_level)
	current_level.build(id, data)
	current_level.spawn_player()
	current_level.completed.connect(_on_level_completed)
	current_level.gear_changed.connect(_on_gear_changed)
	current_level.died_count_changed.connect(_on_death)
	current_level.toast.connect(_on_toast)
	_set_visible_state("play")
	_update_hud()


func _process(delta: float) -> void:
	if mode == "play" and current_level != null and is_instance_valid(current_level):
		_time_label.text = "%.1fs" % current_level.time
		if _toast_left > 0.0:
			_toast_left -= delta
			if _toast_left <= 0.0:
				_toast_label.text = ""


func _update_hud() -> void:
	if current_level == null:
		return
	_level_label.text = current_level.title
	_gear_label.text = "齿轮 %d/%d" % [current_level.gears, current_level.total_gears]
	_death_label.text = "失误 %d" % current_level.deaths


func _on_gear_changed(_c: int, _t: int) -> void:
	_update_hud()


func _on_death(_d: int) -> void:
	_update_hud()


func _on_toast(text: String) -> void:
	_toast_label.text = text
	_toast_left = 2.2


func _on_level_completed(stats: Dictionary) -> void:
	_set_visible_state("result")
	_result_stats.text = "%s\n用时 %.1f 秒   失误 %d   齿轮 %d/%d" % [
		stats["title"], stats["time"], stats["deaths"], stats["gears"], stats["total_gears"]]


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if mode == "menu" and (k == KEY_ENTER or k == KEY_KP_ENTER):
		start_level("L1")
	elif mode == "result":
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			start_level(current_id)
		elif k == KEY_ESCAPE:
			_show_menu()


func record_result(level_id: String, stats: Dictionary) -> void:
	# TODO(9): 记录最佳成绩并解锁下一关
	pass
