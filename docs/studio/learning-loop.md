# 學習迴圈與技能庫

版本 1.0（2026-12-18，總監決定導入 Hermes 式自進化，採「repo 技能庫」方案）。

## 這是什麼

[Hermes Agent](https://github.com/NousResearch/hermes-agent)（Nous Research）的自進化能力，核心是「做完任務就把經驗寫成技能、用的時候發現錯就修」。我們不安裝 Hermes，而是把同一套做法放進 repo：

| Hermes 的做法 | 我們的對應 |
|---|---|
| 複雜任務後自動建立技能 | 交接單前跑 `studio-learning-loop` 技能，寫新技能 |
| 技能在使用中自我改進 | 照技能做卻出錯，當場改技能並記變更紀錄 |
| 定期提醒自己保存知識 | `CLAUDE.md` 要求每張交接單最後寫「技能更新」 |
| 技能整理（curator） | 製作人每個 Sprint 回顧時整理技能庫 |

技能採 agentskills.io 標準格式（`SKILL.md` 加 `name`、`description` 標頭），Claude Code 會自動載入 `.claude/skills/`；日後若安裝 Hermes Agent，也能直接讀這些技能。

## 和章程的關係

- 技能是「怎麼做」的操作手冊，章程和品質標準是「規則」。兩者衝突時以章程為準。
- 新增或修改技能跟一般程式一樣走 PR，總監看得到每一次變化，可以回退。
- 交接單格式（章程第五節）新增一節「技能更新」：列出新增或修改的技能，沒有就寫「無」。

## 目前的技能

| 技能 | 什麼時候用 | 來源 |
|---|---|---|
| `studio-learning-loop` | 任務結束、寫交接單或回顧前 | 本文件 |
| `godot-local-ci` | 交接 QA 或開 PR 前 | `.github/workflows/godot.yml` |
| `art-asset-intake` | 新美術素材接進 Godot | Sprint 1 回顧、Sprint 3 美術驗收 |
| `ui-change-check` | 改 UI、HUD、提示位置 | Sprint 1 回顧、Sprint 3 美術驗收 |
| `qa-blind-test` | QA 驗收 | Sprint 1 回顧 |
| `behavior-systems-review` | 七罪、人格、NPC、世界狀態系統 | 2026-12-18 遊戲企劃書 |
