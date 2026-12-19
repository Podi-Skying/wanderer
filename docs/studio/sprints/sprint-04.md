# Sprint 4：七罪、操作介面、房間制大地圖

**期間：** 2026-12-18 起，分支 `claude/sprint4`
**目標：** 七罪懲罰上線；選單和對話操作照總監要求修好；地圖從單排橫向關卡改成可以上下左右走的房間制，做出全城大地圖的第一個切片。
**不做：** 背景音樂、新頭目。

## 已完成（CI 全綠）

| 模組 | 內容 | CI | 交接單 |
|---|---|---|---|
| 七罪 v1 | 傲慢、暴怒、怠惰三種懲罰；NPC 三次警告；存檔第 2 版遷移 | 95 項測試 | [sprint4-eng-sins.md](../handoffs/sprint4-eng-sins.md) |
| 操作介面 | 移除製作名單；選單可用滑鼠點；Enter 繼續對話；觸發距離修正；地面補到畫面底 | 99 項 | [sprint4-eng-ui.md](../handoffs/sprint4-eng-ui.md) |
| 房間地基 | 房間資料格式、房間鏡頭、轉場、往下穿平台、地圖畫面、探索紀錄、存檔第 3 版 | 104 項 | [sprint4-eng-rooms.md](../handoffs/sprint4-eng-rooms.md) |

## 進行中與待辦

| # | 模組 | 負責 | 驗收條件 | 狀態 |
|---|---|---|---|---|
| 1 | 全城切片：城門區 17 間＋鏡市 2 間 | Claude 程式代理 | 19 間房可以上下左右走；地圖畫面顯示；七夜不退步 | 待開工 |
| 2 | WO-001 音效、觸控、WebP | Summer | 見 [inbox/summer/WO-001](../inbox/summer/WO-001-audio-touch-web.md) | 等 Summer 推分支 |
| 3 | WO-001 全城美術方向＋打擊感規格 | Gemini | 見 [inbox/gemini/WO-001](../inbox/gemini/WO-001-city-art-and-hitfeel.md) | 等 Gemini 交付 |
| 4 | 24 張新圖接進遊戲 | Claude 美術代理 | 看不到程式幾何；不重疊；不過曝 | 等總監生成 |
| 5 | Sprint 4 QA 驗收 | Claude QA 代理 | 沒有 P0、P1 | 切片完成後 |

## 檔案歸屬（這個 Sprint）

| 檔案或系統 | Owner | 備註 |
|---|---|---|
| `scripts/systems/sfx.gd`、`scripts/ui/touch_controls.gd`、`convert_assets_webp.py`、`project.godot` 的 `[importer_defaults]`、音量設定分頁 | Summer | WO-001 |
| `dialogue_box.gd` | Claude | Summer 只加觸控確認接口 |
| `menu_screen.gd` | Claude | Summer 只加音量分頁 |
| `room_*.gd`、`map_screen.gd`、`save_game.gd`、`sins.gd`、`event_log.gd`、`npc_state.gd` | Claude | Summer 只改素材副檔名 |
| `hit_stop.gd`、`hit_flash.gd`、`fx_layer.gd`、`enemy_fx.gd` | Claude | 等 Gemini 打擊感規格再改數值 |
| `docs/studio/outbox/gemini-*` | Gemini | |
| 其他 | Claude | |

## 待總監決定
- 一夜何時結算：建議頭目倒下後進入黎明，走進下一區第一間房時結算
- 七罪懲罰強度：目前照設計建議值（數值可調）
