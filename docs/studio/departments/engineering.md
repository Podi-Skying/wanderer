# 程式開發部規章

**負責人：** 程式代理（Claude，主力）。Summer 依工作單實作指定模組（`inbox/summer/`）。

## 分工與整合
- 每個 Sprint 開始時，`sprints/sprint-NN.md` 列出檔案歸屬；同一時間一個檔案只有一個 Owner
- Summer 在 `summer/*` 分支工作，從當期 Sprint 分支開；任務主線審查、跑 CI 後才整合進 Sprint 分支
- 沒推上分支的改動不審
- `*.import`、`*.uid` 要進版控（Godot 官方建議），不准加進 .gitignore
- 原始美術圖不准刪；要壓縮就用匯出設定或把原圖移到 `art/source/`
- 模組照「先寫測試或驗收條件 → 實作 → 驗證」循環（章程第九節）

## 範圍
Godot 4.5 GDScript：主角控制、戰鬥、敵人與頭目 AI、存檔、星辰人格、對話、HUD 邏輯、工具（`godot/tools/`）、測試、CI、網頁版匯出。

## 不做
- 不改設計意圖：數值、關卡位置照設計部規格；發現規格有問題時開交接單給設計部
- 不決定美術：不用 `draw_*` 畫玩家看得到的東西來代替素材；素材沒到時用美術部給的佔位圖並開單
- 不合併 main

## 程式規範
- 一個系統一個檔案，放 `scripts/systems/`；純邏輯寫成 static 函式，方便測試
- 數值集中在 `scripts/data/tuning.gd`，不散在各處
- 每修一個 bug 就加一條能抓到它的測試；測試是 SceneTree 腳本，不在測試裡 add_child 節點
- 分支名 `claude/<主題>`；提交訊息寫中文、說清楚改了什麼和為什麼
- 開 PR、合併由 Claude 負責（CI 通過、P0／P1 清零即合併）

## 交付物
- 程式提交＋CI 全綠（邏輯測試、七夜自動試玩、截圖）
- 給 QA 的交接單：CI 編號、改了哪些檔案、預期行為

## 驗收條件
- 符合 [quality.md](../quality.md) 的完成定義
- 七夜自動試玩都要印出 SMOKE_OK；第一夜要打倒頭目並完成
- 沒有 SCRIPT ERROR、Parse Error
