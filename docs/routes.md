# 输入回放与修订记录

Windows，Godot 4.8.stable.official.6b1d9928d，固定 60 FPS。每一行 ROUTE 依次给出关卡、是否满足测试断言和本次游戏模拟秒数。秒数用于复现对照，不设为跨机器的硬性门槛。

```text
godot --headless --path reference --fixed-fps 60 res://tests/routes.tscn
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org

L1 walk (295.0, 469.0) G1/4 P0 D0
L1 double (534.0, 398.0) G1/4 P0 D0
L1 double (704.0, 326.0) G2/4 P0 D0
L1 jump (586.0, 254.0) G3/4 P0 D0
L1 jump (706.0, 182.0) G3/4 P0 D0
L1 double (901.0, 62.0) G4/4 P0 D0
L1 walk (863.0, 62.0) G4/4 P0 D0
ROUTE L1 true 5.85
L2 pad (132.0, 246.0) G1/3 P0 D0
L2 walk (256.0, 277.0) G1/3 P0 D0
L2 switch (256.0, 277.0) G1/3 P1 D0
L2 walk (466.0, 277.0) G2/3 P1 D0
L2 switch (466.0, 277.0) G2/3 P0 D0
L2 walk (697.0, 277.0) G3/3 P0 D0
ROUTE L2 true 3.82
L3 hop (105.0, 469.0) G1/3 P0 D0
L3 jump (116.0, 398.0) G1/3 P0 D0
L3 jump (231.0, 326.0) G1/3 P0 D0
L3 jump (248.0, 254.0) G2/3 P0 D0
L3 zip (731.0, 251.0) G3/3 P0 D0
L3 walk (746.0, 254.0) G3/3 P0 D0
L3 dash (836.0, 254.0) G3/3 P0 D0
ROUTE L3 true 3.7
L4 walk (192.0, 469.0) G1/3 P0 D0
L4 dash (320.0, 469.0) G1/3 P0 D0
L4 pad (372.0, 246.0) G1/3 P0 D0
L4 switch (373.0, 241.0) G1/3 P1 D0
L4 walk (395.0, 278.0) G2/3 P1 D0
L4 jump (518.0, 277.0) G2/3 P1 D0
L4 jump (645.0, 277.0) G3/3 P1 D0
L4 switch (637.0, 277.0) G3/3 P0 D0
L4 jump (792.0, 277.0) G3/3 P0 D0
L4 jump (898.0, 277.0) G3/3 P0 D0
L4 walk (888.0, 277.0) G3/3 P0 D0
ROUTE L4 true 5.33
```

1. 移除出口生成时一个从未加入场景树且未释放的碰撞体及其子节点。实际出口仍使用原 Area2D 与原碰撞范围，关卡与碰撞逻辑未变。
2. 两套工程保持同一单元测试。对未实现的二段跳计数、相位平台与巡逻敌人，先记录失败，再结束该用例，避免缺失属性或数组越界打断执行。参考版的后续断言保持不变。
3. 重新按 README 的原测试命令分别执行，参考版依旧 18 项通过、0 项失败，退出码 0。起始版为刻意留缺的练习，3 项通过、15 项失败，退出码 1。两次运行均未出现脚本错误与退出泄漏警告。新增回放仅随参考工程提供。
