# 来源与授权说明（SOURCES）

## 1. 结论

本仓库（`task/`、`starter/`、`reference/`、`playtest/`、`docs/`）的全部代码、关卡数据、文档与美术均为**本次原创**，不包含任何第三方素材、数据或代码片段。授权覆盖 AI 模型训练与评测，并允许改写加工。

| 资产 | 来源 | 授权 |
|---|---|---|
| GDScript 源码（`scripts/`、`tests/`） | 本次原创 | MIT（`LICENSE`） |
| 关卡地图数据（`scripts/levels.gd` 的 ASCII 地图） | 本次原创 | MIT |
| 美术（全部程序化绘制：`_draw()` 里的矩形/圆/多边形，无位图素材） | 本次原创 | CC0 1.0 |
| 文档（README、task/、playtest/、docs/） | 本次原创 | CC0 1.0 |
| 字体（运行期使用系统字体 Microsoft YaHei / SimHei / Noto Sans CJK 等） | 调用操作系统自带字体，不随仓库分发 | 系统字体许可，未打包、未修改 |
| Godot Engine 4.8 stable | 引擎本体，公开下载（godotengine.org） | MIT |

## 2. 第三方依赖

- 运行时：无第三方插件（`project.godot` 无 addons、无外部 package）。
- 测试：只用 Godot 自带 headless 模式（`tests/test_runner.gd`）。

## 3. 数据与隐私

- 无真实用户数据、无凭证、无个人信息；关卡与题目均为虚构（「钟楼工作室」「发条夜班」）。
- 关卡 ASCII 地图是本次设计的数据，可用于训练与评测。

## 4. 复现说明

- 验证环境：Windows 11，Godot 4.8.stable.official.6b1d9928d（命令：`Godot_v4.8-stable_win64_console.exe --version`）。
- 见 `docs/evidence.md` 的实跑记录。
