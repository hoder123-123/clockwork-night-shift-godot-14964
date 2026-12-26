# 需求清单 R1–R12 与验收映射

> 每条需求给出：可判定的阈值（是/否）、参考实现位置、对应测试断言、对应 playtest rubric 条目。
> 参考实现路径均为 `reference/` 下相对路径；测试名见 `reference/tests/test_runner.gd`。

| 编号 | 需求（可判定阈值） | 参考实现 | 测试断言 | rubric |
|---|---|---|---|---|
| R1 | 基础移动：地面最高速 250 px/s（±5%）；0.5s 内可从静止跑到 >60px；实心砖四面阻挡；单向板可按 R7 穿过 | `scripts/player.gd`（RUN_SPEED/ACCEL/FRICTION/AIR_ACCEL、`_physics_process` 水平段）；`scripts/level.gd` `_add_solid_rect` | `test_walk_and_jump`（奔跑位移 >60px / 0.5s） | F1 |
| R2 | 跳跃手感：满跳上升 78–100px（理论 90）；短按明显更低（< 满跳 65%）；土狼 0.1s 内仍可起跳；落地前 0.12s 内按跳能在落地瞬间起跳 | `scripts/player.gd`（JUMP_VELOCITY、JUMP_CUT_SPEED、COYOTE_TIME、JUMP_BUFFER_TIME 与对应分支） | `test_walk_and_jump`（高度区间）、`test_coyote_time`、`test_jump_buffer` | F2 |
| R3 | 二段跳：空中再按一次跳（-460），每次落地 / 蹬墙 / 弹射后重置为 1 次；不存在三段跳 | `scripts/player.gd`（air_jumps / DOUBLE_JUMP_VELOCITY） | `test_double_jump`（stat_double_jumps 恰好 1、air_jumps==0、第三按无效） | F3 |
| R4 | 蹬墙滑跳：贴墙下滑速度 ≤ 95px/s；贴墙按跳 vx 反方向 < -100、vy < -200；0.16s 内方向键不覆盖 | `scripts/player.gd`（WALL_SLIDE_SPEED、WALL_JUMP_X/Y、wall_lock） | `test_wall_slide_and_wall_jump` | F4 |
| R5 | 扳手冲刺：Shift/X 触发，0.2s 内水平位移 >100px；0.8s 冷却内再按不触发；撞到 `X` 后以撞击点 34px 内的可破坏墙全部消失、玩家能穿过 | `scripts/player.gd`（DASH_SPEED/TIME/COOLDOWN、`_hit_breakables`）；`scripts/level.gd` `_add_breakable`/`_shatter` | `test_dash_and_cooldown`、`test_dash_breaks_breakable_wall` | F5 |
| R6 | 滑索：走到 `z` 16px 内自动挂上，480px/s 滑到 `Z`，70 帧内到达终点 60px 内并落地 | `scripts/player.gd`（start_zipline、zipline 分支）；`scripts/level.gd` `_ziplines` 与挂载判定 | `test_zipline` | F6 |
| R7 | 机关：`S` 34px 内按 E 切换相位（1/2 平台实体/失效互换）；`=` 单向板可从下方跳穿并落其上；`B` 弹射使上升 >150px | `scripts/level.gd` `_add_phase_platform`/`_add_switch`/`toggle_phase`/`_add_oneway`/`_add_pad`；`scripts/player.gd` `bounce` | `test_phase_switch`、`test_one_way_platform`、`test_bounce_pad` | F7 |
| R8 | 巡逻齿轮：60 帧内位移 >20px；碰墙/边界/悬空掉头；碰到玩家 → 失误 +1 并回检查点 | `scripts/patrol_gear.gd`；`scripts/level.gd` `_add_patrol` 与 `_physics_process` 接触判定 | `test_patrol_gear_and_respawn` | F8 |
| R9 | 检查点与失误：`K` 记录重生点（x 误差 <2px）；尖刺/齿轮/掉出世界 → 失误 +1、回到最近检查点（x 误差 <30px）、0.6s 无敌 | `scripts/level.gd` `_add_checkpoint`/`_on_checkpoint_entered`/`_kill_player` | `test_checkpoint`、`test_spikes_respawn`、`test_patrol_gear_and_respawn` | F9 |
| R10 | 齿轮与出口：每关 3 个 `g`，全部吃到才可通关（少一个时撞出口 `finished==false`）；集齐后撞 `e` 触发 completed 并带 stars | `scripts/level.gd` `_add_gear`/`_on_gear_entered`/`_on_exit_entered`/`_complete` | `test_gears_unlock_exit`、`test_exit_locked_without_gears` | F10 |
| R11 | 结算与评分：stars = 1 + (time ≤ target_time) + (deaths == 0)，取值 1..3；结算面板显示用时/失误/齿轮/★ | `scripts/level.gd` `_complete`；`scripts/main.gd` `_on_level_completed` | `test_star_rating`（三种情形 3/2/1 星） | F11 |
| R12 | 关卡流程：4 关顺序解锁；`record_result` 写解锁与最佳星级（低星不覆盖高星）；主菜单列出关卡与锁定态；存档 `user://clockwork_profile.cfg`；Esc 暂停、R 重开、Q 主菜单、Enter 确认 | `scripts/main.gd`（load/save/record_result/_show_menu/toggle_pause/_unhandled_input）；`scripts/levels.gd` | `test_level_unlock_record`（+ 试玩 rubric F12 人工核对菜单与暂停） | F12 |

## 对客户 5 条验收标准的覆盖

1. **四件套齐全**：`task/`（原始需求 + 演进）、`starter/`（起始工程）、`reference/`（参考成品）、`playtest/rubric.md`（验收 rubric）在同一仓库内，本文件给出索引与映射。
2. **参考工程可运行、可验收**：`reference/` 在 Godot 4.8 stable 下 `--run-tests` 18/18 通过；窗口模式可完整游玩 4 关（截图见 `docs/screenshots/`）。
3. **两种验收材料都有**：可执行测试（`reference/tests/test_runner.gd`，starter 中同一份）+ Agent 试玩方案与 rubric（`playtest/`）。
4. **每项验收对应原始需求**：上表逐条给出 R# ↔ 实现 ↔ 断言 ↔ rubric。
5. **来源与授权**：`SOURCES.md` + `LICENSE`；全部原创，MIT（代码）+ CC0（美术/文档），覆盖模型训练与评测并可改写。

## 难度说明（为何是「困难」）

- 需要同时实现多套相互作用的手感系统（可变跳跃 × 土狼/缓冲 × 二段跳 × 蹬墙 × 冲刺冷却），任何一处时序错误都会在自动测试里暴露（如土狼窗、缓冲窗、wall_lock、冲刺冷却）。
- 机关与关卡数据分离：关卡由 ASCII 数据驱动，拓扑上有 4 个不同主题的关卡、8 类机关/敌人/拾取物与 3 层结算（星、解锁、存档）。
- 另有 18 个可执行断言覆盖成功路径与负向路径（出口未集齐齿轮须锁定、第三跳无效、冷却内冲刺无效、低星不覆盖高星）。
