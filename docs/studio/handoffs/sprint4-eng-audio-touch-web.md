# 程式部：Godot 音效、觸控按鍵、網頁載入量與清理（Sprint 4 追加）

- 負責：程式部
- 狀態：目前是 `main` 基底的工作區變更，**尚未 commit、尚未推送、CI 未跑**。依規章建議先移到 `claude/audio-touch-web` 分支再開 PR，由總監決定是否合併。
- CI 編號：尚未建立（本輪未 commit、未推送、未開 PR）。
- QA 狀態：待 QA 依第三節逐項驗收；本交接單不代替 QA 放行。
- 依據：`docs/studio/quality.md`（完成定義、美術硬性規定）、`docs/studio/design/menus.md`（觸控目標 76 px、聲音分頁規格）、`docs/studio/departments/engineering.md`、`docs/studio/departments/audio.md`、`docs/studio/handoffs/sprint4-eng-ui.md`（對話改 Enter）。
- 開發提醒：`claude/sprint4` 另有 12 個 commit 的房間制、七罪與對話站位，本輪沒有合併；合併時的衝突點見第五節。

## 一、做了什麼

### 1. 音效（`scripts/systems/sfx.gd`）

- 24 組原創即時合成音效，參數對齊 Phaser 版 `src/game/systems/sfx.ts`，不新增外部音檔；44.1 kHz、16-bit、單聲道 `AudioStreamWAV`，第一次播放才合成並快取，12 個 `AudioStreamPlayer` 輪替，送到 `SFX` 匯流排。
- 接上的事件：跳躍、閃避、揮擊（終結技 1.2 音量）、命中／終結、受傷／落下、燈臺點亮、燈臺回血、星火、裂牆、墨線、頭目預兆與各招式（`stone_gate.gd` 的 `cue`）、頭目倒下、獲得能力、選單與對話確認。
- 聲音分頁依 `menus.md` 開放（`AUDIO_TAB_SHOWN = true`），只顯示主音量與音效；改音效滑桿時以「燈臺點亮」音試聽（160 ms 節流）。背景音樂依 `audio.md` 維持不做，`Music` 匯流排與設定值保留給日後真正的配樂。
- 未硬接：`sand`、`splash` 音色已定義，Godot 目前沒有對應的撿拾物／水池作用；星火目前借用 `shard` 音色。

### 2. 觸控按鍵（`scripts/ui/touch_controls.gd`）

- 只在 `DisplayServer.is_touchscreen_available()` 或收到 `InputEventScreenTouch` 時啟用，桌面預覽用 `-- --touch-ui`。
- 三組：一般遊玩（左右、跳、互動、攻擊、星火、閃避、舉燈）、對話（前、後、確認）、結局（繼續）；暫停、倒下、轉場時收起。
- 使用現有 `slot.webp`、技能圖與程式字型，不畫程式幾何。**命中區統一 76 遊戲像素**（圖案 58–72 px，命中區比圖大、不重疊），並開啟 `passby_press`；`project.godot` 明確設定 `pointing/emulate_mouse_from_touch=true` 讓選單與齒輪可用觸控。
- 雙字標籤（確認、繼續）使用 40 px 字級並關閉自動換行，單字維持 60 px，確保文字不壓到石板內框；`--touch-ui` 可強制顯示觸控介面供 QA 截圖。
- 觸控版教學提示、燈臺提示與結局提示改成觸控用語；HUD 技能欄隱藏鍵盤字；對話提示改成「互動　繼續 ▶」且選項不顯示數字鍵。
- 對話「確認」鍵繫 `ui_accept`，另外在 `TouchControls` 發出 `confirm_requested`，`main.gd` 接到 `DialogueBox.press_confirm()`；`dialogue_box.gd` 新增 `press_confirm()`，和 `claude/sprint4` 的 `press_confirm()` 同名。
- 選單滑桿修正：按住拖曳時會持續更新數值，不再只有第一次點擊有效。

### 3. 網頁載入量

- `godot/tools/convert_assets_webp.py`：把 `godot/assets` 的 PNG／JPG 轉成 WebP（環境與特效 q85、其餘 q90、白貓骨架圖無損），預設乾跑，`--apply` 才寫檔並刪原圖與 `.import`。本次轉了 238 張（33.1 MB → 6.6 MB）。
- `project.godot` 新增 `[importer_defaults]`：貼圖以有損 WebP q0.9 匯入並保留 mipmap，新環境重新 `--import` 也能重現。
- 所有 GDScript／測試的素材路徑改成 `.webp`（截圖用 `save_png` 不變）；`MenuArt` 的新圖路徑改成不帶副檔名，依序找 `.webp`、`.png`、`.jpg`，日後美術給 PNG 也能直接換上。
- 本機匯出供 QA 對照（非驗收結論）：`index.pck` 約 36.9 MB → 12.25 MB；`index.wasm` 不變（約 37.7 MB），請 CI／QA 再量測確認。

### 4. 清理與結構

- 移除未使用的符號（`Hud.show_corner`／`Hud.talking`、`CatRigView.flash_amount`、`FxArt.MIPMAP_BELOW`、`PlayerDeath.DOWN_MS`、`MenuArt.MENU_DIR`、TS 的 `LostSand` 介面與 `waterPassable`）；`SHEET_PNG` 更名 `SHEET_PATH`。
- `godot/.gitignore` 加上 `*.import`、`*.uid`；追蹤中的舊 `.import` 隨原 PNG 刪除。
- `README.md` 更新操作、觸控、WebP 工具、`--touch-ui` 與網頁大小說明。

## 二、改了哪些檔案

- 新增：`godot/scripts/systems/sfx.gd`、`godot/scripts/ui/touch_controls.gd`、`godot/tools/convert_assets_webp.py`、本交接單。
- 修改（Godot）：`project.godot`、`scripts/main.gd`、`scripts/boss/stone_gate.gd`、`scripts/ui/{menu_screen,menu_art,title_screen,dialogue_box,hud}.gd`、`scripts/level/{night_level,npc,prop_scatter,starfire}.gd`、`scripts/enemies/{straw_doll,lantern_moth}.gd`、`scripts/player/{cat_rig_view,player}.gd`、`scripts/systems/{fx_art,player_death,cat_rig,enemy_fx,enemy_rhythm}.gd`、`tests/run_tests.gd`。
- 修改（其他）：`godot/.gitignore`、`README.md`、`src/game/systems/{lostSand,traversal}.ts`。
- 素材：刪除 231 張 PNG＋7 張 JPG（及追蹤中的 47 個 `.import`），新增 238 個 `.webp`。

## 三、預期行為（給 QA）

1. 桌面啟動（無參數）：不顯示觸控鍵；滑鼠、鍵盤、手把行為不變。加 `-- --touch-ui` 才顯示觸控鍵。
2. 手機／平板（橫放）：自動出現觸控鍵；可用一根手指移動、另一根同時跳／攻擊／閃避；按鍵不蓋左上 HUD、齒輪、左下技能欄、頭目條與對話面板；齒輪與選單可點。
3. 對話：出現「前／後／確認」鍵；前後移動游標、確認選定或推進下一句；點畫面既有行為不變。結局畫面可點右下「繼續」。
4. 聲音：跳躍、閃避、攻擊、命中、受傷、燈臺、星火、裂牆、頭目預兆與倒下、選單都有聲音；設定 → 聲音分頁只有「主音量／音效」，拉音效滑桿會試聽燈臺音；沒有背景音樂列。
5. 網頁：素材皆載入正常、沒有缺圖；PCK 約 12 MB。

## 六、CI 與 QA 交接

- CI 編號：尚未建立；請總監指示建立 `claude/audio-touch-web` 分支、推送並開 PR 後，把 CI 編號補到本單。
- 工程端只提供改檔與預期行為；邏輯測試、七夜自動試玩與截圖結果以 CI／QA 紀錄為準。
- 真機與瀏覽器影片解鎖、多點觸控、安全區尚未實測，不列為已完成項目。

## 四、還沒做／風險

- 尚未在真實 iOS Safari／Android Chrome 測試多點觸控、瀏覽器音訊解鎖、瀏海安全區與觸控延遲。
- 依賴 `emulate_mouse_from_touch=true`；未來若重做選單輸入，需回歸「觸控可點齒輪與選單」。
- 結局「繼續」鈕在結算後 9 秒防連按期間就會出現，但按了還沒反應（既有行為，P3）。
- 觸控的星火／舉燈／閃避／攻擊只顯示技能圖示，未加文字標籤；操作說明頁仍只有鍵盤／手把，觸控教學頁尚未做。
- 觸控版沒有震動回饋；背景音樂仍缺；`sand`／`splash` 音效尚未接上手感來源。

## 五、和 `claude/sprint4` 合併時要注意

- `claude/sprint4` 的 `DialogueBox` 不吃 InputMap 的確認動作（只認實體 Enter、手把 A、滑鼠點擊）。所以本輪除了按鍵動作，另外用 `confirm_requested → dialogue_box.press_confirm()`；合併時 `main.gd` 這行 connect 要帶到 `sprint4` 版本，或直接在觸控按鈕呼叫 `press_confirm()`。
- `sprint4` 的 `main.gd`、`menu_screen.gd`、`dialogue_box.gd`、`npc.gd`、`night_level.gd` 改動很大，且新系統（`room_level.gd`、`room_world.gd`、`npc_state.gd`、`sins.gd` 等）仍有 `.png` 路徑；合併時要把那些新路徑一併轉 `.webp`，否則匯出的舊圖會被刪掉而缺圖。
- `sprint4` 沒有 `sfx.gd`、`touch_controls.gd`、WebP 素材；建議先合 `sprint4`，再把本輪以 `claude/audio-touch-web` 疊上去解衝突。
- `sprint4` 的選單已用滑鼠／觸控改寫；合併後要重跑本輪的滑桿拖曳與觸控命中區測試。
