# 用 git 分工合作

版本 1.0（2026-12-18，Kai 指示「用 git 的方式來分工合作」）。

所有成員都透過同一個 repo 交接：工作單寫進 repo、成果推上分支、用 PR 整合。**對話裡講過的事不算數，進了 repo 才算數。** 這樣任何一個 AI 換了工作階段、額度用完或斷線，下一個接手的人只要讀 repo 就知道進度。

## 一、誰用哪個分支

| 成員 | 會不會用 git | 分支前綴 | 由誰推 |
|---|---|---|---|
| Claude Duet（Kai Mac 上的製作人） | 會 | `duet/` | 自己 |
| Claude（雲端專案討論串，整合＋CI＋轉交） | 會 | `claude/` | 自己 |
| Summer（Kai Mac 上的程式部） | 會 | `summer/` | 自己 |
| Gemini（網頁版美術總監＋生圖） | 不會 | `gemini/`；圖用 `art/` | Claude 代為轉存，commit 訊息寫「代 Gemini 轉存」；圖先進雲端硬碟，核准後由 Claude 推上 |
| ChatGPT（網頁版，寫生圖提示詞） | 不會 | `gemini/`（併入同張工作單） | Claude 代為轉存提示詞 |

分支名：`<前綴>/wo-NNN-<英文短主題>`，例如 `summer/wo-002-touch-confirm`。

## 二、一張工作單的流程

```
工作單 commit 進 inbox/  →  成員從 Sprint 分支開自己的分支
        →  做完：成果＋outbox 回報一起 commit、推上
        →  開 PR（base = Sprint 分支，標題「WO-NNN …」）
        →  CI 通過、QA 沒有 P0／P1  →  Claude 合併
        →  Sprint 分支整批開 PR 進 main  →  Claude 合併＝網站上線  →  通知 Kai 試玩
```

1. **派工**：製作人（Duet 或雲端 Claude）把工作單寫到 `docs/studio/inbox/<成員>/WO-NNN-*.md`，直接 commit 到當期 Sprint 分支。格式見 [inbox/README.md](inbox/README.md)（在 Sprint 分支上）。
2. **轉交**：會用 git 的成員自己 `git pull` 讀工作單。Gemini、ChatGPT 由雲端 Claude 把工作單內容貼過去。生圖流程：ChatGPT 寫提示詞 → Gemini 生圖（見 [ai-pipeline.md](ai-pipeline.md)）。
3. **開工**：從當期 Sprint 分支開自己的分支。不從 main 開、不直接推 main 或 Sprint 分支。
4. **交付**：成果和回報 `docs/studio/outbox/<成員>-WO-NNN-<主題>.md` 放在同一個分支、一起推上。回報最後一節是「技能更新」（見 [learning-loop.md](learning-loop.md)）。
5. **整合**：開 PR 進 Sprint 分支，標題用「WO-NNN 動詞開頭的標題」。雲端 Claude 審查、跑 CI，通過就合併。
6. **上線**：Sprint 分支開 PR 進 main，CI 通過、P0／P1 清零後 Claude 合併（Kai 12/18 授權，不用再問）。

**進度看 GitHub PR 就好**：沒有 PR＝還沒交付；PR 開著＝審查中；PR 合併＝完成。不另外維護進度表。

## 三、硬規則

1. **收工前一定 commit 並推上**。沒推上的修改等於沒做：別人看不到，額度用完就消失。（Summer 第一輪的修改留在 Mac 上沒 commit，就是這個問題。）
2. **開工前先 `git pull`**，從最新的 Sprint 分支開。
3. **一個檔案只有一個負責人**（每個 Sprint 的檔案歸屬表寫在 `docs/studio/sprints/`）。要改別人的檔案，在回報裡寫出來，由製作人安排。
4. **Kai 的 Mac 上兩個 AI 不共用同一個工作目錄**。Summer 和 Duet 各用一個 git worktree，互不覆蓋：
   ```
   git worktree add ../wanderer-summer summer/wo-NNN-主題
   git worktree add ../wanderer-duet   duet/wo-NNN-主題
   ```
5. **commit 訊息**以 `[WO-NNN]` 開頭，寫做了什麼；AI 代寫的加上自己的 Co-Authored-By。
6. **合併只由 Claude 做**（雲端 Claude 或 Duet 都可以，但同一個 PR 只由開 PR 以外的另一位審查）。Summer 不合併。
7. **刪分支、對外發布只有 Kai 可以決定**。
8. repo 是公開的：不放帳號、金鑰、未公開的故事設計文件。

## 四、衝突怎麼處理

- PR 跟 Sprint 分支衝突：把 Sprint 分支合併進自己的分支解衝突，不 rebase、不 force push 別人的分支。
- 兩張工作單要改同一個檔案：製作人先排順序，後做的那張等前一張合併後再開工。
