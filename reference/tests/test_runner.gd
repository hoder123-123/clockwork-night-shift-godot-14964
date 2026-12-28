extends Node
## 《发条夜班》headless 回归测试。
## 运行：godot --headless --path reference --fixed-fps 60 -- --run-tests
## 输出：逐条 PASS/FAIL + 末尾 JSON 汇总（passed/failed/tests）。

var main_ref: Node = null
var passed := 0
var failed := 0
var results: Array = []
var current_name := ""
var _test_fail := 0
var _test_done := false
var _level: GameLevel = null
var _last_stats = null


func run_all() -> void:
	if main_ref != null:
		main_ref.set("save_enabled", false)
	var tests := [
		"test_walk_and_jump",
		"test_coyote_time",
		"test_jump_buffer",
		"test_double_jump",
		"test_wall_slide_and_wall_jump",
		"test_dash_and_cooldown",
		"test_dash_breaks_breakable_wall",
		"test_zipline",
		"test_phase_switch",
		"test_one_way_platform",
		"test_bounce_pad",
		"test_patrol_gear_and_respawn",
		"test_spikes_respawn",
		"test_checkpoint",
		"test_gears_unlock_exit",
		"test_exit_locked_without_gears",
		"test_star_rating",
		"test_level_unlock_record",
	]
	for t in tests:
		current_name = t
		_test_fail = 0
		_test_done = false
		Controls.scripted = true
		Controls.reset()
		await call(t)
		if _level != null and is_instance_valid(_level):
			_level.queue_free()
			_level = null
		await get_tree().process_frame
		var ok := _test_fail == 0 and _test_done
		if ok:
			passed += 1
		else:
			failed += 1
		results.append({"name": t, "passed": ok})
		print("%s  %s" % ["PASS" if ok else "FAIL", t])
	print("RESULT_JSON " + JSON.stringify({"passed": passed, "failed": failed, "tests": results}))


func _expect(cond: bool, detail: String) -> bool:
	if not cond:
		_test_fail += 1
		print("    assert failed: " + detail)
	return cond


func _done() -> void:
	_test_done = true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _base_rows() -> Array:
	var r := []
	r.append("########################################")
	for y in range(1, 20):
		r.append("#" + ".".repeat(38) + "#")
	r.append("########################################")
	r.append("########################################")
	return r


func _put(rows: Array, x: int, y: int, ch: String) -> void:
	var s: String = rows[y]
	rows[y] = s.substr(0, x) + ch + s.substr(x + 1)


func _make(rows: Array, target_time := 60.0) -> GameLevel:
	if _level != null and is_instance_valid(_level):
		_level.queue_free()
		await get_tree().process_frame
	var lvl := GameLevel.new()
	add_child(lvl)
	lvl.build("T", {"map": "\n".join(rows), "title": "测试关", "target_time": target_time})
	lvl.spawn_player()
	lvl.completed.connect(func(s): _last_stats = s)
	_level = lvl
	return lvl


# ------------------------------------------------------------------ tests

func test_walk_and_jump() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	_expect(p.is_on_floor(), "player should land on the floor")
	var x0 := p.global_position.x
	Controls.move_axis = 1.0
	await _frames(30)
	_expect(p.global_position.x - x0 > 60.0, "run right should move >60px in 0.5s (got %.1f)" % (p.global_position.x - x0))
	Controls.move_axis = 0.0
	await _frames(12)

	var y0 := p.global_position.y
	Controls.jump_held = true
	var min_y := y0
	for i in 45:
		await get_tree().physics_frame
		min_y = minf(min_y, p.global_position.y)
	Controls.jump_held = false
	var rise := y0 - min_y
	_expect(rise > 78.0 and rise < 100.0, "full jump rise should be ~90px (got %.1f)" % rise)
	await _frames(40)

	y0 = p.global_position.y
	Controls.jump_held = true
	await _frames(2)
	Controls.jump_held = false
	min_y = y0
	for i in 40:
		await get_tree().physics_frame
		min_y = minf(min_y, p.global_position.y)
	var short_rise := y0 - min_y
	_expect(short_rise < rise * 0.65, "short hop should be lower than full jump (%.1f vs %.1f)" % [short_rise, rise])
	_done()


func test_coyote_time() -> void:
	var rows := _base_rows()
	_put(rows, 10, 18, "P")
	for y in [20, 21]:
		for x in range(13, 39):
			_put(rows, x, y, ".")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	Controls.move_axis = 1.0
	var left_ground := false
	for i in 200:
		await get_tree().physics_frame
		if not p.is_on_floor():
			left_ground = true
			break
	_expect(left_ground, "player should walk off the ledge")
	Controls.jump_held = true
	await _frames(2)
	_expect(p.velocity.y < -200.0, "coyote jump should still start (vy=%.1f)" % p.velocity.y)
	Controls.jump_held = false
	Controls.move_axis = 0.0
	_done()


func test_jump_buffer() -> void:
	var rows := _base_rows()
	_put(rows, 5, 2, "P")
	var lvl := await _make(rows)
	await _frames(5)
	var p := lvl.player
	var pressed := false
	for i in 200:
		await get_tree().physics_frame
		if p.velocity.y > 0.0 and p.global_position.y > 439.0:
			Controls.jump_held = true
			pressed = true
			break
	_expect(pressed, "player should fall close to the floor")
	var jumped := false
	for i in 12:
		await get_tree().physics_frame
		if p.velocity.y < -100.0:
			jumped = true
			break
	_expect(jumped, "buffered jump should fire on landing")
	Controls.jump_held = false
	_done()


func test_double_jump() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	Controls.jump_held = true
	await _frames(1)
	_expect(p.stat_jumps == 1, "ground jump fires")
	await _frames(6)
	if not _expect("air_jumps" in p, "player must expose remaining air jumps"):
		_done()
		return
	_expect(p.air_jumps == 1, "one air jump available after ground jump")
	Controls.jump_held = false
	await _frames(2)
	Controls.jump_held = true
	await _frames(2)
	_expect(p.stat_double_jumps == 1, "double jump fires on second press")
	_expect(p.air_jumps == 0, "air jump consumed")
	Controls.jump_held = false
	await _frames(2)
	Controls.jump_held = true
	await _frames(3)
	_expect(p.stat_double_jumps == 1, "no third jump in mid-air")
	Controls.jump_held = false
	_done()


func test_wall_slide_and_wall_jump() -> void:
	var rows := _base_rows()
	for y in range(6, 20):
		_put(rows, 20, y, "#")
	_put(rows, 5, 18, "P")
	var lvl := await _make(rows)
	await _frames(10)
	var p := lvl.player
	p.global_position = Vector2(20 * 24 - 7 - 1, 300)
	p.velocity = Vector2.ZERO
	Controls.move_axis = 1.0
	await _frames(20)
	_expect(p.wall_sliding, "player should be wall sliding (wall_dir=%d, on_wall=%s)" % [p.wall_dir, str(p.is_on_wall())])
	_expect(p.velocity.y <= 96.0, "wall slide caps fall speed (vy=%.1f)" % p.velocity.y)
	Controls.jump_held = true
	await _frames(2)
	_expect(p.velocity.x < -100.0 and p.velocity.y < -200.0, "wall jump pushes away and up (vx=%.1f vy=%.1f)" % [p.velocity.x, p.velocity.y])
	Controls.jump_held = false
	Controls.move_axis = 0.0
	_done()


func test_dash_and_cooldown() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	var x0 := p.global_position.x
	Controls.move_axis = 1.0
	Controls.dash_held = true
	await _frames(2)
	Controls.dash_held = false
	await _frames(12)
	_expect(p.global_position.x - x0 > 100.0, "dash should cover >100px quickly (got %.1f)" % (p.global_position.x - x0))
	_expect(p.stat_dashes == 1, "exactly one dash fired")
	# 冷却中再按冲刺不应触发
	Controls.dash_held = true
	await _frames(2)
	Controls.dash_held = false
	_expect(p.stat_dashes == 1, "dash is on cooldown (stat_dashes=%d)" % p.stat_dashes)
	Controls.move_axis = 0.0
	await _frames(60)
	Controls.dash_held = true
	await _frames(2)
	Controls.dash_held = false
	_expect(p.stat_dashes == 2, "dash fires again after cooldown")
	_done()


func test_dash_breaks_breakable_wall() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	for y in range(14, 20):
		_put(rows, 10, y, "X")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	p.global_position = Vector2(150, 445)
	p.velocity = Vector2.ZERO
	Controls.move_axis = 1.0
	await _frames(10)
	Controls.dash_held = true
	await _frames(2)
	Controls.dash_held = false
	await _frames(40)
	_expect(p.global_position.x > 255.0, "player should dash through the shattered wall (x=%.1f)" % p.global_position.x)
	var broken := 0
	for b in lvl._breakables:
		if b["body"] == null:
			broken += 1
	_expect(broken >= 1, "breakable wall shattered (%d tiles)" % broken)
	Controls.move_axis = 0.0
	_done()


func test_zipline() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 8, 10, "z")
	_put(rows, 24, 10, "Z")
	for x in range(22, 28):
		_put(rows, x, 11, "=")
	var lvl := await _make(rows)
	await _frames(10)
	var p := lvl.player
	var start := Vector2(8 * 24 + 12, 10 * 24 + 12)
	var goal := Vector2(24 * 24 + 12, 10 * 24 + 12)
	p.global_position = start
	p.velocity = Vector2.ZERO
	await _frames(4)
	_expect(p.zipline_active, "zipline should engage near the z anchor")
	await _frames(70)
	_expect(not p.zipline_active, "zipline ride finished")
	_expect(p.global_position.distance_to(goal) < 60.0, "player should arrive near the Z anchor (d=%.1f)" % p.global_position.distance_to(goal))
	_done()


func test_phase_switch() -> void:
	var rows := _base_rows()
	_put(rows, 10, 18, "P")
	_put(rows, 10, 18, "S")   # overwritten below by P at 10,18? keep switch separate
	_put(rows, 4, 18, "P")
	for x in [12, 13, 14]:
		_put(rows, x, 14, "1")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	if not _expect(lvl._phase_platforms.size() == 3, "3 phase tiles built"):
		_done()
		return
	_expect(lvl._phase_platforms[0]["shape"].disabled == false, "phase-0 platform is solid at phase 0")
	# 站到开关旁
	p.global_position = Vector2(10 * 24 + 12, 450)
	p.velocity = Vector2.ZERO
	await _frames(5)
	Controls.interact_held = true
	await _frames(2)
	Controls.interact_held = false
	_expect(lvl.phase == 1, "interact toggles phase to 1")
	_expect(lvl._phase_platforms[0]["shape"].disabled == true, "phase-0 platform disabled at phase 1")
	# 站到原平台位置应掉下去
	p.global_position = Vector2(13 * 24 + 12, 325)
	p.velocity = Vector2.ZERO
	await _frames(30)
	_expect(p.global_position.y > 400.0, "player falls through the disabled platform (y=%.1f)" % p.global_position.y)
	_done()


func test_one_way_platform() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	for x in range(20, 25):
		_put(rows, x, 17, "=")
	var lvl := await _make(rows)
	await _frames(10)
	var p := lvl.player
	p.global_position = Vector2(22 * 24 + 12, 440)
	p.velocity = Vector2.ZERO
	await _frames(25)
	_expect(p.is_on_floor(), "player stands on floor under the one-way platform (y=%.1f)" % p.global_position.y)
	Controls.jump_held = true
	await _frames(45)
	Controls.jump_held = false
	_expect(p.global_position.y <= 400.0, "player jumped up through and landed on the one-way platform (y=%.1f)" % p.global_position.y)
	_expect(p.is_on_floor(), "player rests on the one-way platform")
	_done()


func test_bounce_pad() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 10, 19, "B")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	var base_y := p.global_position.y
	Controls.move_axis = 1.0
	var bounced := false
	for i in 200:
		await get_tree().physics_frame
		if p.velocity.y < -500.0:
			bounced = true
			break
	_expect(bounced, "bounce pad should launch the player")
	var min_y := p.global_position.y
	for i in 50:
		await get_tree().physics_frame
		min_y = minf(min_y, p.global_position.y)
	_expect(base_y - min_y > 150.0, "bounce rise should exceed 150px (got %.1f)" % (base_y - min_y))
	Controls.move_axis = 0.0
	_done()


func test_patrol_gear_and_respawn() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 20, 18, "p")
	var lvl := await _make(rows)
	await _frames(20)
	if not _expect(lvl._patrols.size() == 1, "patrol gear spawned"):
		_done()
		return
	var gear: PatrolGear = lvl._patrols[0]
	var gx0: float = gear.global_position.x
	await _frames(60)
	_expect(absf(gear.global_position.x - gx0) > 20.0, "patrol gear moves along the floor")
	var p := lvl.player
	p.global_position = gear.global_position
	await _frames(4)
	_expect(lvl.deaths == 1, "touching patrol gear kills the player (deaths=%d)" % lvl.deaths)
	_expect(absf(p.global_position.x - lvl.checkpoint_pos.x) < 30.0, "player respawns at checkpoint")
	_done()


func test_spikes_respawn() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	for x in [10, 11, 12]:
		_put(rows, x, 19, "^")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	Controls.move_axis = 1.0
	var died := false
	for i in 240:
		await get_tree().physics_frame
		if lvl.deaths > 0:
			died = true
			break
	Controls.move_axis = 0.0
	_expect(died, "spikes should kill the player")
	_expect(absf(p.global_position.x - lvl.checkpoint_pos.x) < 30.0, "player respawned at checkpoint (x=%.1f)" % p.global_position.x)
	_done()


func test_checkpoint() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 15, 18, "K")
	for x in [20, 21, 22]:
		_put(rows, x, 19, "^")
	var lvl := await _make(rows)
	await _frames(15)
	var p := lvl.player
	Controls.move_axis = 1.0
	var reached := false
	for i in 300:
		await get_tree().physics_frame
		if lvl.checkpoint_index == 1:
			reached = true
			break
	Controls.move_axis = 0.0
	_expect(reached, "checkpoint should be reached")
	_expect(absf(lvl.checkpoint_pos.x - (15 * 24 + 12)) < 2.0, "checkpoint position recorded (%.1f)" % lvl.checkpoint_pos.x)
	p.global_position = Vector2(21 * 24 + 12, 470)
	p.velocity = Vector2.ZERO
	await _frames(4)
	_expect(lvl.deaths == 1, "player dies on spikes after checkpoint")
	_expect(absf(p.global_position.x - lvl.checkpoint_pos.x) < 20.0, "respawn uses checkpoint, not start (x=%.1f)" % p.global_position.x)
	_done()


func test_gears_unlock_exit() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 5, 19, "g")
	_put(rows, 8, 19, "g")
	_put(rows, 11, 19, "g")
	_put(rows, 15, 18, "e")
	var lvl := await _make(rows)
	await _frames(15)
	_last_stats = null
	Controls.move_axis = 1.0
	var gear_seen := false
	var done := false
	for i in 400:
		await get_tree().physics_frame
		if lvl.gears == 3:
			gear_seen = true
		if lvl.finished:
			done = true
			break
	Controls.move_axis = 0.0
	_expect(gear_seen, "all 3 gears collected by walking")
	_expect(done, "exit completes the level once gears are collected")
	_expect(_last_stats != null and int(_last_stats.get("stars", 0)) >= 1, "completed stats emitted with stars")
	_done()


func test_exit_locked_without_gears() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	_put(rows, 5, 19, "g")
	_put(rows, 30, 19, "g")
	_put(rows, 11, 18, "e")
	var lvl := await _make(rows)
	await _frames(15)
	Controls.move_axis = 1.0
	await _frames(80)
	Controls.move_axis = 0.0
	_expect(lvl.gears == 1, "only one gear collected")
	_expect(not lvl.finished, "exit must stay locked while gears are missing")
	_done()


func test_star_rating() -> void:
	var rows := _base_rows()
	_put(rows, 3, 18, "P")
	var lvl := await _make(rows, 60.0)
	await _frames(10)
	lvl.time = 59.0
	lvl.deaths = 0
	_last_stats = null
	lvl._complete()
	_expect(_last_stats != null and int(_last_stats["stars"]) == 3, "3 stars: fast and no deaths")

	lvl = await _make(rows, 60.0)
	await _frames(5)
	lvl.time = 61.0
	lvl.deaths = 0
	_last_stats = null
	lvl._complete()
	_expect(_last_stats != null and int(_last_stats["stars"]) == 2, "2 stars: slow, no deaths")

	lvl = await _make(rows, 60.0)
	await _frames(5)
	lvl.time = 61.0
	lvl.deaths = 2
	_last_stats = null
	lvl._complete()
	_expect(_last_stats != null and int(_last_stats["stars"]) == 1, "1 star: slow and died")
	_done()


func test_level_unlock_record() -> void:
	if main_ref == null:
		_expect(false, "main_ref missing")
		return
	main_ref.set("save_enabled", false)
	main_ref.set("unlocked", 1)
	main_ref.set("best", {})
	main_ref.call("record_result", "L1", {"stars": 2, "time": 55.0})
	_expect(int(main_ref.get("unlocked")) >= 2, "completing L1 unlocks L2 (unlocked=%d)" % int(main_ref.get("unlocked")))
	var b: Dictionary = main_ref.get("best")
	_expect(int(b.get("L1", {}).get("stars", 0)) == 2, "best stars recorded")
	main_ref.call("record_result", "L1", {"stars": 1, "time": 99.0})
	b = main_ref.get("best")
	_expect(int(b.get("L1", {}).get("stars", 0)) == 2, "lower star record does not overwrite best")
	_done()
