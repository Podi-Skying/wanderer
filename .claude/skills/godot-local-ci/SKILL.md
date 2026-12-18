---
name: godot-local-ci
description: 交接給 QA 或開 PR 前，在本機用和 CI 相同的指令跑 Godot 邏輯測試與七夜試玩，避免推上去才發現壞掉。
---

# 本機跑一次和 CI 一樣的檢查

指令來源：`.github/workflows/godot.yml`。CI 改了就同步改這裡。

## 步驟

在 repo 根目錄執行（需要已安裝 Godot 4，`godot` 在 PATH 上）：

```bash
godot --headless --path godot --import
timeout 180 godot --headless --path godot -s res://tests/run_tests.gd
timeout 180 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=900 --via-title
timeout 240 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=3000 --pause-check
timeout 180 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=5400
timeout 180 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=900 --resume-outro
timeout 180 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=1500 --force-death
for n in 2 3 4 5 6 7; do timeout 180 godot --headless --path godot --fixed-fps 60 -- --smoke-frames=4200 "--night=$n"; done
```

每一段的輸出都要：

- 沒有 `SCRIPT ERROR`、`Parse Error`、`Failed to load script`。
- 試玩段有 `SMOKE_OK`。

## 常見錯誤

- 只跑第一夜就交接：第二到第七夜各自有不同地形和頭目，常常只在某一夜壞。
- 修 bug 沒加測試：品質標準要求每個修正都在 `godot/tests/run_tests.gd` 加一條能抓到它的測試。
- 截圖那一步在 CI 慢的 runner 上要 13–14 分鐘，本機可以不跑，但畫面有變動時要交給美術總監看截圖。

## 變更紀錄
- 2026-12-18 Claude：建立，指令抄自 godot.yml。
