---
name: godot-local-ci
description: 交接給 QA 或開 PR 前，在本機用和 CI 相同的指令跑 Godot 邏輯測試與七夜試玩，避免推上去才發現壞掉。
---

# 本機跑一次和 CI 一樣的檢查

指令來源：`.github/workflows/godot.yml`。CI 改了就同步改這裡。

## 步驟

在 repo 根目錄執行。先設定 Godot 執行檔與逾時指令：

- Godot 不在 PATH 時用絕對路徑，macOS 通常是 `/Applications/Godot.app/Contents/MacOS/Godot`。下面的 `godot` 換成 `"$GODOT"`。
- macOS 沒有 `timeout`：`brew install coreutils` 後用 `gtimeout`，或拿掉 `timeout 180` 自己盯著。
- 想避免動到自己的存檔，可暫時把 `HOME` 指到暫存資料夾，隔離 `user://`。
- 每段輸出存成 log 並記下結束碼，交接單要附。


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

- 記下本機 Godot 版本（`"$GODOT" --version`）。CI 用 4.5.1，版本不同時以 CI 結果為準。

已知不影響結果的訊息：邏輯測試刻意觸發的 `ConfigFile parse error`，以及 headless 結束時的 `ObjectDB instances leaked at exit`。

## 常見錯誤

- 只跑第一夜就交接：第二到第七夜各自有不同地形和頭目，常常只在某一夜壞。
- 修 bug 沒加測試：品質標準要求每個修正都在 `godot/tests/run_tests.gd` 加一條能抓到它的測試。
- 截圖那一步在 CI 慢的 runner 上要 13–14 分鐘，本機可以不跑，但畫面有變動時要交給美術總監看截圖。

## 變更紀錄
- 2026-12-18 Claude：建立，指令抄自 godot.yml。
- 2026-12-18 Claude：依 Summer 在 Kai 的 Mac 上第一次照做的回饋，補 macOS 路徑、gtimeout、HOME 隔離、版本與已知訊息。
