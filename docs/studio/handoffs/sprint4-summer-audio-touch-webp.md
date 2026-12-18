# 程式部交接：Godot 音效、觸控、WebP 與本機 CI（Summer）

- 負責：Summer（程式／整合）
- 日期：2026-12-18
- 基底：`main` 工作樹（未切換分支、未 commit、未 push、未合併）
- 規章來源：已讀 `claude/learning-loop` commit `19c2536` 的 `CLAUDE.md`、`docs/studio/learning-loop.md` 與 `.claude/skills/` 六份技能；另對照 `claude/sprint4` 的 `docs/studio`。
- 狀態：本機驗證完成；**CI 尚未建立、尚未真機測試**。本單供 QA 與 Claude（整合／QA）審查，不代替 QA 放行。
- 備註：前一張交接單 `docs/studio/handoffs/sprint4-eng-audio-touch-web.md` 保留不刪；本單補上學習迴圈、完整改檔清單與本機 CI 結果。

## 一、改了哪些檔案

### 新增

- `godot/scripts/systems/sfx.gd`：24 組原創即時合成音效、12 個播放器輪替、`SFX` 匯流排。
- `godot/scripts/ui/touch_controls.gd`：遊玩／對話／結局三組觸控按鍵、76 px 命中區與雙字標籤字級。
- `godot/tools/convert_assets_webp.py`：PNG／JPG 轉 WebP 工具，預設乾跑、`--apply` 才寫檔。
- `docs/studio/handoffs/sprint4-eng-audio-touch-web.md`：先前工程交接單（保留）。
- `docs/studio/handoffs/sprint4-summer-audio-touch-webp.md`：本交接單。

### 修改（已追蹤檔案）

- 設定與文件：`README.md`、`godot/.gitignore`、`godot/project.godot`
- 音效接入：`godot/scripts/boss/stone_gate.gd`、`godot/scripts/enemies/lantern_moth.gd`、`godot/scripts/enemies/straw_doll.gd`、`godot/scripts/level/night_level.gd`、`godot/scripts/level/npc.gd`、`godot/scripts/level/prop_scatter.gd`、`godot/scripts/level/starfire.gd`、`godot/scripts/main.gd`、`godot/scripts/player/cat_rig_view.gd`、`godot/scripts/player/player.gd`、`godot/scripts/systems/enemy_fx.gd`、`godot/scripts/systems/enemy_rhythm.gd`、`godot/scripts/ui/hud.gd`、`godot/scripts/ui/menu_screen.gd`、`godot/scripts/ui/title_screen.gd`
- 觸控對話與選單：`godot/scripts/main.gd`、`godot/scripts/ui/dialogue_box.gd`、`godot/scripts/ui/menu_screen.gd`、`godot/scripts/ui/hud.gd`、`godot/scripts/ui/title_screen.gd`
- WebP 與路徑遷移：`godot/scripts/ui/menu_art.gd`、`godot/scripts/systems/fx_art.gd`、`godot/scripts/systems/player_death.gd`、`godot/scripts/systems/cat_rig.gd`，以及上列所有載入素材的腳本
- 清理未用符號：`godot/scripts/ui/hud.gd`、`godot/scripts/player/cat_rig_view.gd`、`godot/scripts/systems/fx_art.gd`、`godot/scripts/systems/player_death.gd`、`godot/scripts/ui/menu_art.gd`、`src/game/systems/lostSand.ts`、`src/game/systems/traversal.ts`
- 測試：`godot/tests/run_tests.gd`

### 素材

- 新增 238 個 `godot/assets/**/*.webp`（231 張 PNG + 7 張 JPG 轉檔）。
- 刪除來源 231 張 PNG、7 張 JPG，以及 47 個已追蹤的 `.import`。
- 目前 `godot/assets` 沒有殘留 PNG／JPG；GDScript／測試沒有殘留 `.png`／`.jpg` 素材路徑（截圖用 `save_png` 不在此限）。

## 二、預期行為

1. 桌面啟動（沒有觸控事件、沒有 `--touch-ui`）：不顯示觸控鍵，鍵盤／手把流程與原本相同。
2. 手機／平板：自動顯示觸控鍵；命中區至少 76 遊戲像素、視覺圖在命中區內且按鍵不重疊；可一指移動、另一指操作其他動作。齒輪與選單可觸控。
3. 對話與結局：對話顯示「前／後／確認」，確認鍵走 `ui_accept` 並以訊號呼叫 `DialogueBox.press_confirm()`；「確認」「繼續」為單行，不壓到石板內框；結局顯示「繼續」。
4. 音效：跳躍、閃避、攻擊、命中、受傷、燈臺、星火、裂牆、頭目預兆與倒下、選單、對話確認都有聲音；設定 → 聲音只有主音量與音效，拖動音效滑桿以 160 ms 節流試聽燈臺音；不合成背景音樂。
5. 網頁與素材：所有 Godot 素材由 WebP 載入，沒有缺圖；`MenuArt` 可依序尋找 `.webp`／`.png`／`.jpg`；本機網頁匯出 `index.pck` 約 12.25 MB（`index.wasm` 不變，約 37.7 MB）。
6. 既有流程：不改變頭目、存檔、死亡重生、暫停與七夜推進規則；未新增背景音樂或外部音檔。

## 三、本機測試結果（`godot-local-ci`）

執行環境：macOS，Godot 4.6 stable（`/private/tmp/godot46/Godot.app/Contents/MacOS/Godot`，因 `godot` 不在 PATH），以 `HOME=/private/tmp/astra_home` 隔離 `user://`，日誌存於 `/private/tmp/learning_loop_ci/`。CI 使用 Godot 4.5.1，仍以 CI 結果為準。

| 段 | 結果 |
|---|---|
| `--import` | exit 0；無 `SCRIPT ERROR`／`Parse Error`／`Failed to load script` |
| 邏輯測試 `res://tests/run_tests.gd` | exit 0；通過 88 項、失敗 0 項 |
| `--via-title`（900 幀） | `TITLE_READY`、`TITLE_CHOSEN new`、`SMOKE_OK`；無禁止錯誤 |
| `--pause-check`（3000 幀） | `PAUSE_TRACE ok`（plain／dialogue／boss 皆 ok）、`SMOKE_OK`；無禁止錯誤 |
| 第一夜（5400 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| `--resume-outro`（900 幀） | `SMOKE_OK`；`finished true`；無禁止錯誤 |
| `--force-death`（1500 幀） | `DEATH_TRACE ok`（`deaths: 2`、`respawns: 2`）、`SMOKE_OK`；無禁止錯誤 |
| 第二夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| 第三夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| 第四夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| 第五夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| 第六夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |
| 第七夜（4200 幀） | `SMOKE_OK`；`boss defeated`、`finished true`；無禁止錯誤 |

補充：

- 全部日誌掃描 `SCRIPT ERROR`／`Parse Error`／`Failed to load script` 為 0 筆。
- 邏輯測試有 1 筆刻意觸發的 `ConfigFile parse error at user://test_settings.cfg`（測試壞檔 fallback），不是腳本錯誤。
- 各 headless 試玩段有 Godot 退出時的 `ObjectDB instances leaked at exit` 警告；本輪未修改此既有警告，也未以它判定失敗。
- 同工作樹先前已跑觸控 GUI 截圖（`--smoke-frames=300 --touch-ui --shot-dir=...`）：`SMOKE_OK`，已人工檢視「確認」雙字不溢出；本輪依 `godot-local-ci` 重跑 headless 邏輯與七夜試玩，未重跑 CI 的完整截圖矩陣。
- 未跑：GitHub Actions CI、真實 iOS／Android 觸控與音訊解鎖、瀏海安全區、完整網頁瀏覽器回歸。

## 四、技能更新

本次符合 `studio-learning-loop` 的觸發條件（多步驟、實際抓到 UI 截圖問題、使用 `godot-local-ci` 時遇到環境落差）。**以下只是建議內容，尚未修改 `.claude/skills/`**，因為技能目前在未合併的 `claude/learning-loop` 分支，本次也不得切分支或改動既有工作樹。

### 建議修正 `godot-local-ci`

- 在步驟前加環境段落：若 `godot` 不在 PATH，設定 `GODOT=/path/to/Godot`，後續指令改用 `"$GODOT"`；不要在找不到指令時直接跳過檢查。
- 提醒 `timeout` 在部分 macOS 環境需改用 `gtimeout`，或先確認指令存在。
- 建議用暫存 `HOME`（macOS）／`XDG_DATA_HOME`（Linux）隔離 `user://`，避免本機測試改到玩家設定或存檔。
- 要求每一段各自存 log、記錄 exit code，並同時檢查 `SMOKE_OK`（或 `PAUSE_TRACE ok`／`DEATH_TRACE ok`）與三種禁止錯誤字串；不要只看整體 exit code。
- 記錄本機 Godot 版本；若和 CI 的 4.5.1 不同，要在交接單標明，仍以 CI 為準。

### 建議修正 `ui-change-check`

- 觸控相關改動加檢查：每顆按鍵命中區至少 76 遊戲像素、命中區包住視覺圖、按鍵彼此不重疊、不遮 HUD／對話面板。
- 標籤文字要用實際字型量字寬；雙字按鍵不可壓到石板內框，也不能自動換行成兩行。
- 用 `--fixed-fps 60 -- --smoke-frames=300 --touch-ui --shot-dir=<資料夾>` 跑一次 GUI 截圖，至少檢查一般遊玩與 `dialogue.png` 的「前／後／確認」；結局要另外看「繼續」。

### 建議修正 `art-asset-intake`

- 新素材若是 PNG／JPG，先用 `godot/tools/convert_assets_webp.py` 乾跑，確認品質設定後才加 `--apply`；`--apply` 會刪除來源檔與 `.import`。
- 轉檔後同步更新 GDScript／測試的素材路徑，再跑 `--import`、邏輯測試與網頁匯出，確認沒有缺圖並記錄 PCK 大小。

### 建議修正 `studio-learning-loop`

- 補上讀取未合併分支技能的方式：`git fetch origin <branch>` 後若 `origin/<branch>` 不存在，使用同一個 commit 的 `FETCH_HEAD` 或明確 refspec；不要為了讀技能而切換目前分支。
- 補上「技能在未合併 PR、目前工作樹不能改技能檔時」的做法：先依技能執行，把修正建議完整寫進交接單「技能更新」節，待該技能分支合併後再由總監或下一個工作階段套用，避免兩邊分叉。

### 不需要更新

- `qa-blind-test`：本次是程式自測，不是 QA 驗收，未使用此技能。
- `behavior-systems-review`：本次沒有修改七罪、人格、NPC 攻擊或世界狀態規則，未使用此技能。
