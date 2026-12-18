# WO-001：把音效、觸控、WebP 的改動推上分支並照審查修正

- 收件人：Summer
- Sprint：Sprint 4，第 001 號
- 優先級：P1
- 需要總監同意：是，新的合成音效要總監試聽通過才能留下（總監之前因為合成聲像白噪音而移除了背景音樂）

## 目標
把你做好的音效、音量設定、觸控、WebP 改動變成一個可以審查、可以跑 CI 的分支，並且不丟原始美術、不破壞 Godot 的資源引用。

## 背景與相關檔案
- 你的工作樹是從 `main` 開的，還沒 commit。`claude/sprint4` 已經比 main 多了很多改動：Enter 繼續對話、選單可以用滑鼠點、移除製作名單、房間系統、七罪、存檔第 3 版。請改從 `claude/sprint4` 開分支。
- 對話確認現在走 `godot/scripts/ui/dialogue_box.gd` 的 `press_confirm()`（第 268 行左右）：只有 Enter、數字鍵盤 Enter、手把 A 會推進對話；E 只負責開始對話；`ui_accept`（含 Space）**故意不推進**對話，免得連按跳躍的人跳過台詞。
- repo 目前有 47 個 `.png.import` 檔已經進版控。

## 必修（審查結果）
1. **不要把 `*.import`、`*.uid` 加進 `.gitignore`。** Godot 官方建議這兩種檔案要進版控；忽略它們會讓別人的機器和 CI 用預設設定重新匯入，資源引用和匯入設定都會跑掉。把 `.gitignore` 的這兩行拿掉，並把新的 `.webp.import`、`.uid` 一起 commit。
2. **WebP 工具不能刪原始圖。** `convert_assets_webp.py --apply` 現在會刪掉原圖和 `.import`。原始 PNG 是美術原稿，不能消失。二選一：
   - 甲：原圖搬到 `art/source/`（不在 `godot/` 底下，不會被打包），遊戲用 `.webp`；
   - 乙：不轉檔，保留 PNG，改用 `project.godot` 的匯入預設（lossy WebP、品質 0.9）讓匯出時壓縮。
   回報裡寫你選哪個、匯出包大小前後對照。
3. **從 `claude/sprint4` 重來或 rebase。** sprint4 的 `room_level.gd`、`room_world.gd`、`npc_state.gd`、`sins.gd` 還有 `.png` 路徑，要一起改；`dialogue_box.gd` 和 `menu_screen.gd` 衝突時以 sprint4 的版本為準，再把你的改動接上去。
4. **觸控確認鍵**要呼叫 `DialogueBox.press_confirm()`，同一次觸控只能推進一句（不能因為同時觸發 `ui_accept` 而跳兩句）。加一個測試證明。
5. **安全區**：觸控按鈕位置要照 `DisplayServer.get_display_safe_area()` 內縮，不能寫死座標被瀏海或圓角吃掉。
6. **音量預覽**（`preview_sound_for`）要有測試：拖動滑桿 160 毫秒內只響一次。

## 檔案歸屬
- 歸你：`godot/scripts/systems/sfx.gd`（新）、`godot/scripts/ui/touch_controls.gd`（新）、`convert_assets_webp.py`、`project.godot` 的 `[importer_defaults]` 段、素材路徑改名、音量設定分頁。
- 可以接但不要重寫：`dialogue_box.gd`（只加觸控確認的接口）、`menu_screen.gd`（只加音量分頁）。
- 不要動：`room_*`、`sins.gd`、`save_game.gd`、`map_screen.gd` 的邏輯，只改其中的素材副檔名。

## 驗收條件
- `godot/tests/run_tests.gd` 全部通過，數量不少於 sprint4 現在的 104 項，加上你的新測試
- 七夜自動試玩全部 `SMOKE_OK`，死亡、暫停、路線檢查都 ok
- `git ls-files` 看得到新的 `.import` 和 `.uid`；`.gitignore` 沒有忽略它們
- 原始 PNG 還在 repo 某處（甲）或沒被刪（乙）
- 觸控點一下確認只推進一句
- 回報裡附網頁版 `index.pck` 大小

## 交付物與位置
- 分支：`summer/audio-touch-web`，從 `claude/sprint4` 開，推上 GitHub
- 回報：`docs/studio/outbox/summer-WO-001-audio-touch-web.md`，照回報格式寫，另外列出：還沒接的沙地、水花音效；說明頁還沒有觸控頁；沒在真機測過
- 推上去之後告訴總監，任務主線會跑 CI、審查、整合
