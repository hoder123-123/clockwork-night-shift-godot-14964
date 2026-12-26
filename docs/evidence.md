# 实跑证据（docs/evidence.md）

## 环境

- OS：Windows 11
- Godot：`4.8.stable.official.6b1d9928d`
- 命令均在仓库根目录执行，使用 Godot 控制台版（headless 输出完整）

## 1. 参考成品 `reference/`

```bash
godot --headless --path reference --import
godot --headless --path reference --fixed-fps 60 -- --run-tests
```

原始输出（逐条断言）：

```
PASS  test_walk_and_jump
PASS  test_coyote_time
PASS  test_jump_buffer
PASS  test_double_jump
PASS  test_wall_slide_and_wall_jump
PASS  test_dash_and_cooldown
PASS  test_dash_breaks_breakable_wall
PASS  test_zipline
PASS  test_phase_switch
PASS  test_one_way_platform
PASS  test_bounce_pad
PASS  test_patrol_gear_and_respawn
PASS  test_spikes_respawn
PASS  test_checkpoint
PASS  test_gears_unlock_exit
PASS  test_exit_locked_without_gears
PASS  test_star_rating
PASS  test_level_unlock_record
RESULT_JSON {"failed":0,"passed":18,"tests":[{"name":"test_walk_and_jump","passed":true},{"name":"test_coyote_time","passed":true},{"name":"test_jump_buffer","passed":true},{"name":"test_double_jump","passed":true},{"name":"test_wall_slide_and_wall_jump","passed":true},{"name":"test_dash_and_cooldown","passed":true},{"name":"test_dash_breaks_breakable_wall","passed":true},{"name":"test_zipline","passed":true},{"name":"test_phase_switch","passed":true},{"name":"test_one_way_platform","passed":true},{"name":"test_bounce_pad","passed":true},{"name":"test_patrol_gear_and_respawn","passed":true},{"name":"test_spikes_respawn","passed":true},{"name":"test_checkpoint","passed":true},{"name":"test_gears_unlock_exit","passed":true},{"name":"test_exit_locked_without_gears","passed":true},{"name":"test_star_rating","passed":true},{"name":"test_level_unlock_record","passed":true}]}
```

`SCRIPT ERROR` 行数：**0**

## 2. 起始工程 `starter/`（未实现，预期失败）

```bash
godot --headless --path starter --import
godot --headless --path starter --fixed-fps 60 -- --run-tests
```

原始输出：

```
FAIL  test_walk_and_jump
FAIL  test_coyote_time
FAIL  test_jump_buffer
FAIL  test_double_jump
FAIL  test_wall_slide_and_wall_jump
FAIL  test_dash_and_cooldown
FAIL  test_dash_breaks_breakable_wall
FAIL  test_zipline
FAIL  test_phase_switch
PASS  test_one_way_platform
FAIL  test_bounce_pad
FAIL  test_patrol_gear_and_respawn
PASS  test_spikes_respawn
FAIL  test_checkpoint
PASS  test_gears_unlock_exit
FAIL  test_exit_locked_without_gears
FAIL  test_star_rating
FAIL  test_level_unlock_record
RESULT_JSON {"failed":15,"passed":3,"tests":[{"name":"test_walk_and_jump","passed":false},{"name":"test_coyote_time","passed":false},{"name":"test_jump_buffer","passed":false},{"name":"test_double_jump","passed":false},{"name":"test_wall_slide_and_wall_jump","passed":false},{"name":"test_dash_and_cooldown","passed":false},{"name":"test_dash_breaks_breakable_wall","passed":false},{"name":"test_zipline","passed":false},{"name":"test_phase_switch","passed":false},{"name":"test_one_way_platform","passed":true},{"name":"test_bounce_pad","passed":false},{"name":"test_patrol_gear_and_respawn","passed":false},{"name":"test_spikes_respawn","passed":true},{"name":"test_checkpoint","passed":false},{"name":"test_gears_unlock_exit","passed":true},{"name":"test_exit_locked_without_gears","passed":false},{"name":"test_star_rating","passed":false},{"name":"test_level_unlock_record","passed":false}]}
```

## 3. 截图（窗口模式）

```bash
godot --path reference -- --screenshot --out=<绝对路径>
```

产物：`docs/screenshots/menu.png`、`L1.png`、`L2.png`、`L3.png`、`L4.png`（960×540）。

