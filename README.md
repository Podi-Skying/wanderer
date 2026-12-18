# 千夜旅人

**▶ [Phaser 網頁版：直接玩](https://podi-skying.github.io/wanderer/)**（電腦版 Chrome、Edge、Safari、Firefox，支援手把）
**▶ [Godot 4 網頁版：直接玩](https://podi-skying.github.io/wanderer/godot/)**（遷移中的正式版，七夜都能玩）

《千夜旅人》（Thousand Nights Wanderer）是一款哥德童話風格的橫向卷軸動作冒險。你是提著燈的白貓旅人，走過沙城的七個夜晚，把被說書人藏起來的故事一夜一夜點亮。

## 七個夜晚

| 夜 | 地點 | 守夜的頭目 | 得到的能力 |
|---|---|---|---|
| 一 | 霧林邊境 | 石門守像 | 霧行（空中閃避） |
| 二 | 流沙古道 | 鈴駝之主 | 沙行（走過流沙不下陷） |
| 三 | 沉沙門 | 斷弦說書人哈希姆 | 影偶（閃避撞碎裂牆） |
| 四 | 鏡市 | 千面商人瑪菈 | 紙鳶（二段跳） |
| 五 | 星井 | 井底的歌者奈拉 | 星潛（潛水游過去） |
| 六 | 墨塔書院 | 老墨師 | 墨線（空中拉向墨鉤） |
| 七 | 未眠宮 | 未眠之王 | 結局 |

- 倒下時，身上的星沙會留在原地，走回去就能撿回來；再倒一次，上一堆就散掉。
- 在點亮的燈臺前按 E（燈火和生命都滿時），可以用星沙升級燈芯、燈身和篇章墨。
- 每個頭目有三個階段，出招前都有明顯預兆（最少 400 ms）。

## 操作

| 動作 | 鍵盤 | 手把 |
|---|---|---|
| 移動 | A / D 或方向鍵 | 左搖桿、十字鍵 |
| 跳躍 | Space / W / ↑ | A |
| 閃避 | Shift | 左肩鍵（LB） |
| 提燈斬（三段連擊） | X / J | X |
| 星火 | C / K | Y |
| 舉燈（照出隱藏的路） | 按住 V / L | 右扳機（RT） |
| 燈臺、墨線 | E | 十字鍵上 |
| 篇章 | Q | B |
| 暫停／設定 | Esc / P | Start |
| 音效開關 | 暫停時按 N | — |

Godot 版的選單、設定（音量、全螢幕、畫面震動、字幕速度）操作說明在暫停選單裡；手機／觸控裝置在 Godot 網頁版會自動顯示螢幕觸控按鍵（左移動、右攻擊／跳躍／閃避／星火／舉燈／互動，對話與結局另外換成前後與確認），命中區至少 76 遊戲像素。設定 → 聲音只有主音量與音效，拖動音效滑桿會試聽燈臺音。桌面預覽觸控版面可加 `-- --touch-ui`。

## 兩個版本

| | Phaser 版（根目錄） | Godot 4 版（`godot/`） |
|---|---|---|
| 技術 | Phaser 3 + TypeScript + Vite + Vitest | Godot 4.5（GDScript，GL Compatibility） |
| 線上位置 | `/`（GitHub Pages 根目錄） | `/godot/` |
| 程式入口 | `src/main.ts`、`src/game/scenes/NightScene.ts` | `godot/scripts/main.gd`（每一夜的總指揮） |
| 資料 | `src/game/data/nights.ts` | `godot/data/nights.json` |
| 測試 | `npm test`（Vitest） | `godot --headless --path godot -s res://tests/run_tests.gd` |

兩邊的手感數值對齊：`godot/scripts/data/tuning.gd` 是從 `src/game/data/actionTuning.ts` 原樣搬過來的。

## 自己在電腦上跑

需要 Node.js 22 以上。

```sh
npm install
npm run dev
```

開啟 Vite 顯示的本機網址。要用同一個 Wi-Fi 在手機測試，可執行 `npm run dev -- --host 0.0.0.0`，再用手機瀏覽器開啟終端機列出的區網網址。遊戲以橫向 16:9 操作；直向畫面會顯示旋轉提示。

Godot 版需要 Godot 4.5 以上：

```sh
godot --path godot            # 直接開遊戲（主場景：title.tscn）
godot -e --path godot         # 用編輯器開
```

## 檢查

```sh
npm run typecheck        # TypeScript 型別檢查（tsconfig 已開 noUnusedLocals / noUnusedParameters）
npm run test             # Vitest（Phaser 版規則測試）
npm run build            # 型別檢查 + Vite 產生 dist/
npm run preview          # 預覽 dist/
```

Godot 版（headless）：

```sh
godot --headless --path godot --import
godot --headless --path godot -s res://tests/run_tests.gd              # 邏輯測試（含選單、設定、白貓骨架、頭目等）
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=5400   # 第一夜自動試玩
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=4200 --night=2   # 第 2–7 夜（--night=3…7）
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=3000 --pause-check
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=1500 --force-death
```

其他自動試玩參數：`--via-title`（從標題選「新的旅程」）、`--resume-outro`（讀檔接頭目結尾）、`--terrain-tour`、`--touch-ui`（強制顯示觸控按鍵）、`--shot-dir=<資料夾>`（配 Xvfb／視窗截圖）。

## 網頁版怎麼更新

`main` 分支每次推上新版本，GitHub Actions（`.github/workflows/deploy-pages.yml`）會先跑測試，再建好 Phaser 版（`dist/`）與 Godot 版（`dist/godot/`）部署到 GitHub Pages。PR 只檢查測試和建置能不能過。`godot.yml` 另外會跑 Godot 的邏輯測試、七夜自動試玩與截圖（Linux、Xvfb）。

Godot 素材以 WebP 存放（`godot/tools/convert_assets_webp.py` 可重跑），並在 `project.godot` 的 `[importer_defaults]` 統一用有損 WebP 匯入、保留 mipmap；網頁版 `index.pck` 因此從約 36.9 MB 降到約 12.3 MB。`index.wasm`（引擎本體，約 37.7 MB）不受素材影響，仍是首次載入的主要成本。

## 專案結構

```text
src/                               Phaser 版（TypeScript）
  main.ts, styles.css
  game/scenes/                     Boot、Menu、Prologue、NightScene（七夜共用）、RunSummary
  game/data/nights.ts              七夜的地形、敵人、頭目、燈臺（另有 nightOneLevel.ts、balance.ts、actionTuning.ts）
  game/systems/                    戰鬥、頭目與敵人 AI、連段、移動能力、遺沙、燈臺修繕、音效、白貓骨架、存檔（都有測試）
  game/ui/draw.ts                  文字、面板與按鈕
public/assets/                     Phaser 版用到的圖、開場影片與音效素材
godot/                             Godot 4 版
  project.godot, title.tscn, main.tscn, export_presets.cfg
  scripts/main.gd                  每一夜的總指揮（關卡、打擊判定、燈臺、頭目、結局）
  scripts/systems/                 頭目與敵人邏輯、連段、移動能力、遺沙（journey）、燈臺修繕、選單流程、設定、存檔、音效
  scripts/player/ · enemies/ · boss/ · level/ · ui/   角色、敵人、頭目、關卡與介面
  data/nights.json                 七夜的地形、怪物、頭目、燈臺
  tests/run_tests.gd               邏輯測試
  tools/                           切圖、WebP 轉檔（convert_assets_webp.py）、字型子集、夜資料匯出等工具
art/                               Blender 來源、概念圖與切圖腳本（不打包進網頁版）
docs/                              studio 章程、Sprint 與交接單、關卡/美術/選單規格
```

## 製作流程與文件

- `docs/studio/`：工作室章程。各部門（製作、設計、程式、美術動畫、QA、音效、發行）的職責、交付物、驗收標準、品質規定（`quality.md`）與每個 Sprint 的任務表
- `docs/production-pipeline.md`：前製、垂直切片、Alpha、Beta 的檢查清單與數值平衡表
- `docs/art-asset-spec.md`：角色與特效資產規格（含白貓骨架動畫狀態表）
- `docs/side-scroller-art-direction.md`：美術方向與橫向動作轉型筆記
- `docs/studio/design/menus.md`：主選單、暫停、設定、HUD 規格
- `docs/studio/handoffs/`：各部門的交接單與驗收報告

## 美術與工具

- 白貓由 18 個部件組成骨架動畫（`cat-rig.json`、`CatRigView.ts`、`cat_rig.gd`）；`art/scripts/` 是去背、切部件、打包和預覽姿勢的腳本
- Phaser 版音效全部在瀏覽器裡即時合成（`sfx.ts`，24 種，沒有外部音檔）；Godot 版同樣以程式合成（`godot/scripts/systems/sfx.gd`）
- 修改角色模型或材質後，可用 Blender 重新輸出角色素材與三視圖：

  ```sh
  blender --background --python art/blender/generate_assets.py
  ```

  主選單的「重播序章」會播放 Blender VSE 製作的開場影片（`public/assets/opening-cinematic.mp4`，[可編輯的 VSE 工程](art/blender/thousand-nights-opening.blend)）；重新製作需 Blender 與 FFmpeg：

  ```sh
  blender --background --python art/blender/create_opening_sequence.py
  ```

## 原型範圍

目前是單人可玩原型，以 `localStorage`／本機檔案保存進度，不是雲端存檔。舊版的卡牌戰鬥系統（`src/game/systems/combat.ts`）與夜行幣資料仍保留在 Phaser 版程式與測試中，但不在主流程使用；未來可改成被動符文、技能或一次性道具。

新角色美術板位於 `art/concepts/white-cat-wanderer/`；舊版三視圖在 `art/legacy/`，只留作參考，不會打包進網頁版。
