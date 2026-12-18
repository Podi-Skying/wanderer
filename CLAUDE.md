# 千夜旅人：給 AI 工作階段的開工須知

所有在這個 repo 工作的 AI（Summer、Claude 各部門代理、日後的 Hermes Agent）開工前先讀：

1. 工作室章程：`docs/studio/README.md`，品質標準：`docs/studio/quality.md`。
2. 技能庫：`.claude/skills/`。開工前看有沒有跟這次任務相關的技能，有就照做。
3. **學習迴圈（必做）**：任務結束、寫交接單之前，照 `.claude/skills/studio-learning-loop/SKILL.md` 檢查這次有沒有該新增或修正的技能，並在交接單最後寫「技能更新」一節。說明見 `docs/studio/learning-loop.md`。

合併 main（會自動部署網頁版）：Claude 在 PR 的 CI 通過、QA 的 P0／P1 清零後自行合併，不用再問總監（Kai 2026-12-18 指示）。Summer 不合併。刪分支、對外發布只有遊戲總監 Kai 可以決定。
