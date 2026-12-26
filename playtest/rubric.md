# 评分 Rubric ·《发条夜班》

> 每条为「是/否」可判定；总分 100。**通过线 70**，且 F 组功能条目（F1–F12）不得有任意一条为「否」。
> 判定手段：自动测试（`reference --run-tests`）+ 实际试玩（`playtest_plan.md`）。

| 编号 | 评分项 | 是/否判定标准 | 分值 |
|---|---|---|---|
| F1 | 基础移动 | `test_walk_and_jump` PASS：0.5s 内右移 >60px，角色始终落在地面不穿墙 | 6 |
| F2 | 跳跃手感 | 同测试 PASS：满跳上升 78–100px，短跳 < 满跳 65%；`test_coyote_time`、`test_jump_buffer` PASS | 8 |
| F3 | 二段跳 | `test_double_jump` PASS：空中恰多一次跳跃且无三段跳 | 6 |
| F4 | 蹬墙滑跳 | `test_wall_slide_and_wall_jump` PASS：下滑 ≤96px/s、壁跳 vx<-100 且 vy<-200 | 6 |
| F5 | 冲刺与破墙 | `test_dash_and_cooldown` + `test_dash_breaks_breakable_wall` PASS | 8 |
| F6 | 滑索 | `test_zipline` PASS：挂上、滑到终点 60px 内、70 帧内完成 | 6 |
| F7 | 机关三件套 | `test_phase_switch`、`test_one_way_platform`、`test_bounce_pad` 全 PASS | 10 |
| F8 | 巡逻齿轮 | `test_patrol_gear_and_respawn` PASS：移动、撞人扣命回检查点 | 6 |
| F9 | 检查点与失误 | `test_checkpoint`、`test_spikes_respawn` PASS | 6 |
| F10 | 齿轮与出口 | `test_gears_unlock_exit`、`test_exit_locked_without_gears` 全 PASS | 8 |
| F11 | 评分与结算 | `test_star_rating` PASS（3/2/1 三档）；试玩时结算面板显示三颗星与用时 | 6 |
| F12 | 关卡流程与存档 | `test_level_unlock_record` PASS；试玩：主菜单显示四关与锁定态、Esc 暂停可用、R 重开有效 | 8 |
| V1 | 视觉一致性 | 截图/试玩：像素风统一（960×540、深蓝夜景 + 暖黄齿轮/安全帽）、HUD 不遮挡、可读 | 6 |
| V2 | 稳定性 | 全程（含 `--run-tests` 与 4 关试玩）无 `SCRIPT ERROR`、无引擎报错、无卡死 | 6 |
| V3 | 文档与可复现 | README 的命令照抄可跑；环境版本写明；来源与授权说明存在 | 4 |

## 评分示例

**参考成品（`reference/`）**：F1–F12 全 PASS（18/18 测试），四关可玩，视觉一致，无报错 → **100/100 通过**。

**起始工程（`starter/`，未实现）**：`--run-tests` 3 PASS / 15 FAIL → F1–F12 多项为「否」→ **不通过**（按「F 组不得有否」直接判否）。

**部分完成示例**：只做了移动+跳跃+二段跳，其余未做 → F1/F2/F3 可过（20 分），F4–F12 否 → 不通过。

## 判定流程（建议）

1. 跑 `godot --headless --path reference --fixed-fps 60 -- --run-tests`，读 `RESULT_JSON` 与逐条 PASS/FAIL → 填 F1–F12 的「是/否」。
2. 窗口模式按 `playtest_plan.md` 逐关试玩 1 遍 → 填 F11 的试玩部分、F12 的菜单/暂停、V1、V2。
3. 查 README / SOURCES → 填 V3。
4. 求和；按「总分 ≥70 且 F1–F12 无否」给最终结论。
