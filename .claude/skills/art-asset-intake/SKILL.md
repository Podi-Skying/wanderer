---
name: art-asset-intake
description: 新美術素材要接進 Godot 時使用（美術交給程式、或程式接素材前），檢查交接資料和總監定下的美術硬性規定。
---

# 新素材進場

## 順序（Sprint 1 回顧的教訓）

美術切圖 → **設計部先排位置** → 程式接入。Sprint 1 頭目和石門重疊，美術、程式各自做完才發現，多繞一輪。

## 美術交給程式前要有

- [ ] 生圖分工（Kai 2026-12-18）：Gemini 定規格 → ChatGPT 寫英文提示詞並生圖 → Gemini 審圖。登記表生成器欄寫 ChatGPT。
- [ ] 畫風先對照參考：Kai 的參考是 ENDER LILIES 和現有遊戲畫面（淡彩水洗、去飽和，**不描黑邊**：Kai 2026-12-18 決定保留這條，輪廓只能用明暗和極細深青灰線點綴，不能是黑線）。新一批素材先生一張定調、跟遊戲截圖並排比過再量產；「厚塗／impasto」會讓生成器畫成塊面風，不要用，改寫成 gouache/watercolor washes。

- [ ] 檔案放在 `art/incoming/`
- [ ] 每個檔案寫明：檔名、用途、切法（幾格、每格尺寸、錨點）。缺任何一項就退回美術部。
- [ ] 這個 Sprint 的提示詞一次寫齊在同一個檔案（Sprint 1 漏了 G05，總監多等一次）。

## 接進遊戲後檢查（`docs/studio/quality.md` 第四節，總監硬性規定）

- [ ] 場景物件、NPC、燈臺、荊棘、敵人出生點之間至少 40 px，七夜都要。
- [ ] 玩家看得到的東西沒有用 `draw_rect`、`draw_circle`、`draw_polygon`、`draw_line`。
- [ ] 燈光總和沒有洗白角色或背景（`scripts/systems/lighting.gd` 負責減光）。
- [ ] 素材四邊至少 16 px 透明；顯示尺寸不大於原圖。
- [ ] 大地圖明暗階層：遠景亮度 0.20–0.36 < 牆面 0.34–0.50 < 可站面 0.68–0.88，玩家一眼分得出哪裡能站。垂直豎井背景用 `wall_mid` 配 `tile: "y"`，原圖寬度至少 1080。
- [ ] 平鋪零件留白：獨立零件四邊 16 px；`tile: "x"` 只留上下（左右要能接縫）；`tile: "y"` 只留左右。
- [ ] 畫風：手繪暗黑童話繪本、不描黑邊、霧灰青＋灰燼＋褪色赭黃，金色只當重點。

## 常見錯誤

- 半透明的底板疊在亮背景上會透出後面的東西。Sprint 3 標題牌透出月亮，原因是 `MenuArt.draw_plaque` 只有確認框傳 `opaque=true`。暫代牌一律傳 `opaque=true`。

## 變更紀錄
- 2026-12-18 Claude：Gemini 試生 13 張畫風不符，改由 ChatGPT 生圖；加入「先定調再量產」與畫風描述注意事項。
- 2026-12-18 Claude：生圖分工改為 ChatGPT 寫提示詞、Gemini 生圖。
- 2026-12-18 Claude：加入大地圖明暗階層與平鋪零件留白，來自 Gemini WO-001 回報（docs/studio/outbox/gemini-WO-001-report.md，在 claude/sprint4 線上）。
- 2026-12-18 Claude：建立，整理自 sprint-01 回顧與 sprint3-art-review-qafix。
