---
name: art-asset-intake
description: 新美術素材要接進 Godot 時使用（美術交給程式、或程式接素材前），檢查交接資料和總監定下的美術硬性規定。
---

# 新素材進場

## 順序（Sprint 1 回顧的教訓）

美術切圖 → **設計部先排位置** → 程式接入。Sprint 1 頭目和石門重疊，美術、程式各自做完才發現，多繞一輪。

## 美術交給程式前要有

- [ ] 檔案放在 `art/incoming/`
- [ ] 每個檔案寫明：檔名、用途、切法（幾格、每格尺寸、錨點）。缺任何一項就退回美術部。
- [ ] 這個 Sprint 的提示詞一次寫齊在同一個檔案（Sprint 1 漏了 G05，總監多等一次）。

## 接進遊戲後檢查（`docs/studio/quality.md` 第四節，總監硬性規定）

- [ ] 場景物件、NPC、燈臺、荊棘、敵人出生點之間至少 40 px，七夜都要。
- [ ] 玩家看得到的東西沒有用 `draw_rect`、`draw_circle`、`draw_polygon`、`draw_line`。
- [ ] 燈光總和沒有洗白角色或背景（`scripts/systems/lighting.gd` 負責減光）。
- [ ] 素材四邊至少 16 px 透明；顯示尺寸不大於原圖。
- [ ] 畫風：手繪暗黑童話繪本、不描黑邊、霧灰青＋灰燼＋褪色赭黃，金色只當重點。

## 常見錯誤

- 半透明的底板疊在亮背景上會透出後面的東西。Sprint 3 標題牌透出月亮，原因是 `MenuArt.draw_plaque` 只有確認框傳 `opaque=true`。暫代牌一律傳 `opaque=true`。

## 變更紀錄
- 2026-12-18 Claude：建立，整理自 sprint-01 回顧與 sprint3-art-review-qafix。
