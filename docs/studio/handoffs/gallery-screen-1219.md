# 交接單：角色圖庫畫面（2026-12-19，Claude）

規格：`docs/studio/design/character-gallery.md`（PR 57）。素材與資料檔：PR 59。

## 做了什麼
- `scripts/systems/gallery_data.gd`（GalleryData）：讀 `data/characters/*.json`、依類別＋order 排序、壞檔跳過、決定詳細頁分頁（沒圖不顯示、被打反應只有居民）、等比縮小不放大。
- `scripts/ui/gallery_screen.gd`（GalleryScreen）：清單頁（主角／居民分頁、每排 5 格）、詳細頁（左欄主視覺與名字；分頁：資料、三視圖、表情、配色、拆件、配件、骨架、動作、被打反應）、放大檢視。鍵盤、手把、滑鼠、觸控都能操作。
- 標題選單加「角色圖庫」（新的旅程和設定中間）；返回後游標停在圖庫。`--menu-shot=title` 多拍 13 張圖庫截圖。
- 字型重新切（`tools/subset_font.py`）。

## 跟規格不同
- 介面零件 G1–G3（格子框、色票、分頁底）還沒畫：格子沒有框，色票只寫色名＋用途＋色碼（不用程式畫色塊），選中用選單同一張高亮條。要的話請 ChatGPT 畫這 3 張再換上。
- 沒有 `portrait` 頭像：清單格子用 keyart 等比縮小。
- `labels`（每張圖每格的小標）先不顯示：ChatGPT 每張排法不一，硬配會對錯。
- 上下鍵在詳細頁是換角色（規格只寫 Tab），手把比較好按。

## 驗證
- `run_tests.gd` 123 項全過（新增 2 組：圖庫資料、圖庫畫面）。
- `--via-title` 自動試玩照常走「新的旅程」。
- 截圖：CI artifact `menus/gallery_*.png`。

## 技能更新
- `ui-change-check` 補第 10 點：窄分頁高亮條的縮放倍率、‹› 文泉驛缺字。
