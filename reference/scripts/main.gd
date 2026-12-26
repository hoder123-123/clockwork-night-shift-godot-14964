extends Node
## 《发条夜班》主流程：主菜单 / 关卡 / HUD / 结算 / 存档 / 测试与截图入口。

const SAVE_PATH := "user://clockwork_profile.cfg"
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
var _pause_box: VBoxContainer
var _title: Label
var _level_label: Label
var _time_label: Label
var _gear_label: Label
var _death_label: Label
var _toast_label: Label
var _toast_left := 0.0
var _result_title: Label
var _result_stats: Label
var _result_hint: Label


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
	if args.has("--screenshot"):
		await _run_screenshots(args)
		return
	load_profile()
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

	# ---- 菜单 ----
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
	for i in ORDER.size():
		var id: String = ORDER[i]
		var d: Dictionary = Levels.get_level(id)
		var b := Button.new()
		b.name = "Btn_" + id
		b.custom_minimum_size = Vector2(420, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_menu_button.bind(id))
		_menu_box.add_child(b)
	var hint := Label.new()
	hint.text = "方向键 / A D 移动 · 空格 跳跃（按住更高；空中再按 = 二段跳）· 贴墙下滑时按跳 = 蹬墙跳\nShift / X 冲刺（可撞碎裂纹墙）· E 拨动闸门开关 · Esc 暂停 · Enter 开始"
	hint.add_theme_font_size_override("font_size", 13)
	_menu_box.add_child(hint)

	# ---- HUD ----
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

	# ---- 结算 ----
	_result_box = VBoxContainer.new()
	_result_box.position = Vector2(230, 130)
	_result_box.size = Vector2(500, 300)
	_result_box.add_theme_constant_override("separation", 8)
	_ui.add_child(_result_box)
	_result_title = Label.new()
	_result_title.add_theme_font_size_override("font_size", 40)
	_result_box.add_child(_result_title)
	_result_stats = Label.new()
	_result_stats.add_theme_font_size_override("font_size", 20)
	_result_box.add_child(_result_stats)
	_result_hint = Label.new()
	_result_hint.text = "[Enter] 下一关    [Esc] 返回主菜单"
	_result_box.add_child(_result_hint)

	# ---- 暂停 ----
	_pause_box = VBoxContainer.new()
	_pause_box.position = Vector2(340, 200)
	_pause_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_pause_box)
	var pt := Label.new()
	pt.text = "—— 暂停 ——"
	pt.add_theme_font_size_override("font_size", 36)
	_pause_box.add_child(pt)
	var ph := Label.new()
	ph.text = "[Esc] 继续    [R] 重开本关    [Q] 回主菜单"
	_pause_box.add_child(ph)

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
	_hud.visible = (state == "play" or state == "paused")
	_result_box.visible = (state == "result")
	_pause_box.visible = (state == "paused")


# ------------------------------------------------------------------ menu

func _show_menu() -> void:
	_clear_level()
	_set_visible_state("menu")
	for i in ORDER.size():
		var id: String = ORDER[i]
		var b: Button = _menu_box.get_node_or_null("Btn_" + id)
		if b == null:
			continue
		var d: Dictionary = Levels.get_level(id)
		var locked := (i + 1) > unlocked
		var rec: Dictionary = best.get(id, {})
		var stars := int(rec.get("stars", 0))
		var star_txt := ""
		for s in 3:
			star_txt += "★" if s < stars else "☆"
		b.text = "%s  %s  %s" % [d["title"], ("未解锁" if locked else "可进入"), (star_txt if not locked else "")]
		b.disabled = locked


func _on_menu_button(id: String) -> void:
	start_level(id)


func _start_first() -> void:
	var idx := clampi(unlocked - 1, 0, ORDER.size() - 1)
	start_level(ORDER[idx])


# ------------------------------------------------------------------ level flow

func _clear_level() -> void:
	if current_level != null and is_instance_valid(current_level):
		current_level.queue_free()
	current_level = null
	paused = false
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
	_gear_label.text = "齿轮 0/%d" % current_level.total_gears
	_time_label.text = "0.0s"
	_death_label.text = "失误 0"
	if _toast_left > 0.0:
		pass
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
	record_result(stats["level"], stats)
	_set_visible_state("result")
	_result_title.text = "钟声敲响 · 完成！"
	_result_stats.text = "%s\n用时 %.1f 秒（目标 %.0f 秒）   失误 %d   齿轮 %d/%d\n评分  %s" % [
		stats["title"], stats["time"], stats["target_time"], stats["deaths"], stats["gears"], stats["total_gears"],
		"★".repeat(stats["stars"]) + "☆".repeat(3 - stats["stars"])]
	_result_hint.text = ("[Enter] 下一关    [Esc] 返回主菜单" if _next_id() != "" else "[Enter] 返回主菜单    [Esc] 主菜单")


func _next_id() -> String:
	var idx := ORDER.find(current_id)
	if idx >= 0 and idx + 1 < ORDER.size():
		return ORDER[idx + 1]
	return ""


func _next_level() -> void:
	var nid := _next_id()
	if nid != "":
		start_level(nid)
	else:
		_show_menu()


func _restart_level() -> void:
	if current_id != "":
		start_level(current_id)


func toggle_pause() -> void:
	if mode == "play":
		paused = true
		_set_visible_state("paused")
		if current_level != null:
			current_level.running = false
			if current_level.player != null:
				current_level.player.input_enabled = false
	elif mode == "paused":
		paused = false
		_set_visible_state("play")
		if current_level != null:
			current_level.running = true
			if current_level.player != null:
				current_level.player.input_enabled = true
		Controls.reset()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if mode == "menu":
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			_start_first()
	elif mode == "play":
		if k == KEY_ESCAPE:
			toggle_pause()
		elif k == KEY_R:
			_restart_level()
	elif mode == "paused":
		if k == KEY_ESCAPE:
			toggle_pause()
		elif k == KEY_R:
			paused = false
			_restart_level()
		elif k == KEY_Q:
			_show_menu()
	elif mode == "result":
		if k == KEY_ENTER or k == KEY_KP_ENTER:
			_next_level()
		elif k == KEY_ESCAPE:
			_show_menu()


# ------------------------------------------------------------------ profile

func load_profile() -> void:
	unlocked = 1
	best = {}
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		unlocked = int(cfg.get_value("progress", "unlocked", 1))
		var b = cfg.get_value("progress", "best", {})
		if b is Dictionary:
			best = b


func save_profile() -> void:
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "best", best)
	cfg.save(SAVE_PATH)


func record_result(level_id: String, stats: Dictionary) -> void:
	var idx := ORDER.find(level_id)
	if idx >= 0:
		unlocked = maxi(unlocked, mini(idx + 2, ORDER.size()))
	var prev: Dictionary = best.get(level_id, {})
	if int(stats.get("stars", 0)) > int(prev.get("stars", 0)):
		best[level_id] = {"stars": stats.get("stars", 0), "time": stats.get("time", 0.0)}
	save_profile()
	if mode == "menu":
		_show_menu()


# ------------------------------------------------------------------ screenshots

func _run_screenshots(args: Array) -> void:
	var out_dir := "user://shots"
	for a in args:
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_build_ui()
	_set_visible_state("none")
	for id in ORDER:
		var data: Dictionary = Levels.get_level(id)
		var lvl := GameLevel.new()
		add_child(lvl)
		lvl.build(id, data)
		lvl.spawn_player()
		for i in 20:
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(out_dir.path_join(id + ".png"))
		lvl.queue_free()
		await get_tree().process_frame
	# menu
	_show_menu()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("menu.png"))
	get_tree().quit(0)
