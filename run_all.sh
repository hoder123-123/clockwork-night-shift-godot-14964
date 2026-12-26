#!/usr/bin/env bash
# 一键回归：先导入脚本类缓存，再跑参考成品与起始工程的测试。
set -euo pipefail
GODOT="${GODOT:-godot}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "== Godot: $("$GODOT" --version) =="
echo "-- import reference"
"$GODOT" --headless --path "$ROOT/reference" --import >/dev/null 2>&1 || true
echo "-- reference tests (expect 18 passed / 0 failed)"
"$GODOT" --headless --path "$ROOT/reference" --fixed-fps 60 -- --run-tests
echo "-- import starter"
"$GODOT" --headless --path "$ROOT/starter" --import >/dev/null 2>&1 || true
echo "-- starter tests (expected to fail until the task is solved)"
"$GODOT" --headless --path "$ROOT/starter" --fixed-fps 60 -- --run-tests || true
echo "== done =="
