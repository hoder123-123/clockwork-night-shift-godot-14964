# 发条夜班 · Clockwork Night Shift

**Godot 4.8 · 2D 像素平台跳跃 · 完整游戏开发题（困难）— 参考题包**

本仓库是 ClawHunt「完整游戏开发题（Godot）」数据采集单的一个完整题包，一个仓库交付一件题：

| 目录 | 内容 |
|---|---|
| `task/brief.md` | 原始需求（委托口吻）+ 三轮需求演进记录（v1→v3） |
| `task/requirements.md` | R1–R12 需求清单 + 需求↔实现↔测试↔rubric 映射表 |
| `starter/` | 起始工程：可运行（奔跑/跳跃/瓦片/尖刺/齿轮/出口），机关与结算留 TODO |
| `reference/` | 参考成品：完整可玩的 4 关 + 主菜单 + 结算 + 存档；含 `tests/` 可执行测试 |
| `playtest/` | Agent 试玩方案：操作说明、逐关目标、评分 rubric 与判分示例 |
| `docs/screenshots/` | 参考成品截图（主菜单 + 四关） |
| `docs/evidence.md` | 实跑证据：环境、命令、原始输出摘要、starter 初始失败清单 |

## 快速验证

环境：Godot **4.8 stable**（公开下载，MIT），Windows / Linux 均可；无第三方插件、无网络依赖。

```bash
# 0) 首次运行前先生成脚本类缓存（headless 导入）
godot --headless --path reference --import
godot --headless --path starter --import

# 1) 参考成品：全部通过（18 passed / 0 failed）
godot --headless --path reference --fixed-fps 60 -- --run-tests

# 2) 起始工程：预期失败（3 passed / 15 failed）
godot --headless --path starter --fixed-fps 60 -- --run-tests

# 3) 正常游玩参考成品（窗口模式）
godot --path reference

# 4) 重新生成截图（窗口模式）
godot --path reference -- --screenshot --out=<绝对路径目录>
```

也可以直接运行 `run_all.sh`（Linux/macOS/Git Bash）或 `run_all.cmd`（Windows，需设置 `GODOT` 环境变量为 Godot 控制台可执行文件路径）。

## 操作

- `A/D` 或 `←/→` 移动；`空格 / W / ↑ / Z` 跳跃（按住更高，空中再按 = 二段跳）
- 贴墙下滑时按跳 = 蹬墙跳
- `Shift / X / J` 扳手冲刺（可撞碎裂纹墙）
- `E / F` 拨动齿轮闸门开关（相位平台）
- `Esc / P` 暂停；`R` 重开本关；`Q` 回主菜单；`Enter` 确认

## 测试覆盖（18 项，见 `reference/tests/test_runner.gd`）

| # | 测试 | 验证的需求 |
|---|---|---|
| 1 | test_walk_and_jump | R1 R2（奔跑距离、满跳 78–100px、短跳明显更低） |
| 2 | test_coyote_time | R2 土狼时间 |
| 3 | test_jump_buffer | R2 跳跃缓冲 |
| 4 | test_double_jump | R3 二段跳（且无三段跳） |
| 5 | test_wall_slide_and_wall_jump | R4 蹬墙滑跳 |
| 6 | test_dash_and_cooldown | R5 冲刺位移与冷却 |
| 7 | test_dash_breaks_breakable_wall | R5 冲刺破墙 |
| 8 | test_zipline | R6 滑索 |
| 9 | test_phase_switch | R7 相位平台 + 开关 |
| 10 | test_one_way_platform | R7 单向板 |
| 11 | test_bounce_pad | R7 弹射风箱 |
| 12 | test_patrol_gear_and_respawn | R8 巡逻齿轮 + 重生 |
| 13 | test_spikes_respawn | R9 尖刺 + 重生 |
| 14 | test_checkpoint | R9 检查点 |
| 15 | test_gears_unlock_exit | R10 齿轮开出口 + 结算 |
| 16 | test_exit_locked_without_gears | R10 未集齐齿轮出口锁定 |
| 17 | test_star_rating | R11 三星评分 |
| 18 | test_level_unlock_record | R12 解锁与最佳星级记录 |

## 许可与来源

- 代码：MIT（见 `LICENSE`）；美术与文档：CC0。
- 全部由本次原创编写，无第三方素材、无外部数据、无音乐/音效。
- 引擎：Godot Engine 4.8 stable（MIT）。

详见 `SOURCES.md`。
