# 多 AI 開發體系（工作室 2.0）

一句話：**Claude 排工和把關，Gemini 定規格和審圖，ChatGPT 寫提示詞並生圖，Summer 寫程式，Kai 只做選擇和試玩。**

> 2026-12-18 Kai 改分工：ChatGPT 負責寫提示詞。同日試做後 Gemini 生的圖跟遊戲畫風（參考 ENDER LILIES）差太多，Kai 指示改由 ChatGPT 生圖。以下各節已照此更新。

**畫風基準（2026-12-18 起）**：淡彩水洗（gouache／watercolor），**不描黑邊**（Kai 12/18 決定保留；輪廓靠明暗，最多極細深青灰線點綴），整體去飽和（灰、骨白、炭黑、冷青綠），顏色只當小點綴（燈火暖黃、褪色暗紅），霧氣分層把遠景推淡，構圖不對稱。生圖時用 [chatgpt-image-card.md](templates/chatgpt-image-card.md) 裡的英文風格段。
GitHub 只放「會進遊戲的東西和規格」，Google 雲端硬碟（400GB）放「所有過程檔」。

## 1. 誰做什麼（按強項分）

| 工作 | 第一人選 | 為什麼 | 備援 |
|---|---|---|---|
| 查資料、競品、類型慣例、技術做法 | Gemini | 能上網、可要求附出處 | Claude 查核出處 |
| 風格聖經、素材規格 | Gemini | 看得懂圖，能對照參考圖 | — |
| 生圖提示詞（把規格寫成英文提示詞、潤飾、一次多條） | ChatGPT Go | Kai 12/18 指定 | Gemini |
| 生圖（候選、變體、整張 sprite sheet） | ChatGPT Go | 試做後畫風最貼近遊戲（12/18） | — |
| 照參考圖改圖（換姿勢、補一格、統一色調） | Gemini | 擅長帶參考圖修改 | — |
| 挑圖、審 CI 截圖 | Gemini 初審 → Kai 否決權 | — | Claude 檢查硬性規定 |
| Godot 實作、切圖匯入、本地測試 | Summer | 在 Kai 的 Mac 上，免費 | Claude（只修小問題） |
| 任務卡、派工包、審分支、CI、盲測、整合報告 | Claude | 讀得到 repo，能跑 CI | — |
| 拍板、試玩 | Kai | 只有總監能 | — |
| 合併 main（上線） | Claude | 檢查通過就合併，總監已授權 | — |

**同一組素材只用一個生成器。** 預設生成器是 ChatGPT，不要中途換 Gemini 畫某一格；要修就用 Gemini「改」那張圖，不是重畫。素材登記表記下每組用哪個生成器。

## 2. 一個功能從頭到尾

```
Kai 一句話想法
  → Claude：任務卡（GitHub Issue）＋這輪派工包
  → 需要查資料？ Gemini 研究卡 → 報告（附出處）→ Claude 查核 → Kai 拍板
  → 美術線                          程式線（平行）
    Gemini 素材規格                   Summer 在 summer/<任務> 分支實作
    ChatGPT 寫成英文提示詞（生圖卡）   先用已核准的舊素材，不准用程式畫的幾何圖形
    ChatGPT 依生圖卡出候選
    Gemini 對照風格聖經挑 1 張
    Kai 否決權（看縮圖就好）
    放 art/incoming/，登記表改「已核准」
  → Summer 接素材、寫交接單
  → Claude 審分支、跑 CI、盲測 QA；CI 截圖交 Gemini 美術審核
  → Claude 合併上線 → Kai 試玩；回饋變新任務卡
```

## 3. 派工包：讓 Kai 一次搬完

網頁版 AI 互相看不到，Kai 是唯一的搬運工，所以**搬運次數就是瓶頸**。Claude 每輪只出一份派工包（放 `docs/studio/sprints/sprint-NN-dispatch.md`），分三段，Kai 一段一段整段貼過去：

1. **給 Gemini**：本輪所有研究卡＋美術規格請求（用 [gemini-brief.md](templates/gemini-brief.md)）
2. **給 ChatGPT**：Gemini 的規格回來後，請 ChatGPT 把每個素材寫成（或潤飾成）英文提示詞，Claude 整理成生圖卡（用 [chatgpt-image-card.md](templates/chatgpt-image-card.md)）
3. **ChatGPT 生圖**：同一個對話裡照生圖卡一張一張生（先生一張定調，其餘說「同上一張畫風」）
4. **給 Summer**：程式任務卡（用 [summer-task.md](templates/summer-task.md)）

回收也只要一次：生圖存進雲端硬碟 `00_收件匣/`，Gemini 回覆整段貼回這個專案，Summer 推分支。
Kai 的 Mac 在線、Claude 拿到瀏覽器或遠端操作權限時，Claude 可以自己搬，Kai 就只剩拍板。

## 4. Google 雲端硬碟（400GB）資料夾

```
千夜旅人/
  00_收件匣/          ChatGPT、Gemini 生出來的原圖，檔名照生圖卡
  01_參考與風格聖經/   style-bible、色票、參考板（Gemini 可直接讀這個資料夾）
  02_候選/<素材編號>/  每個素材的所有候選，含落選
  03_已核准/          定案原圖，同一份複製到 repo art/incoming/
  04_試玩錄影/        Kai 試玩影片、截圖
  05_研究報告/        Gemini 報告（附出處）
  06_音樂音效/        配樂原檔、音效
  99_封存/            舊版本，不刪
```

規則：repo 只放 `03_已核准` 的檔案（再經過切圖、去背）；雲端硬碟什麼都留，方便回頭找舊候選。
Google AI Plus 是一年學生方案：**到期前一個月**把整個資料夾匯出備份（Google 匯出），到期日記在專案記憶。

## 5. 素材編號與登記表

編號：`<類別>-<名稱>-<動作>-v<版次>`，例如 `ENM-sloth-idle-v02`、`CHR-whitecat-run-v01`、`BG-city-plaza-v03`。
類別：CHR 角色、ENM 敵人、BOS 頭目、BG 背景、PROP 物件、FX 特效、UI 介面。
狀態：`待規格 → 待生圖 → 候選中 → 已核准 → 已匯入 → 已上線`。登記表在 [asset-registry.md](asset-registry.md)，只有 Claude 改。

## 6. 品質閘門（沒過不往下走）

| 閘門 | 誰 | 檢查 |
|---|---|---|
| 研究 → 企劃 | Claude 查核 | 每個結論至少一個可開的出處；查不到的標「未證實」 |
| 候選 → 核准 | Gemini＋Kai | [quality.md](quality.md) 美術硬性規定、和風格聖經同一畫風、灰底 #808080 可去背 |
| 分支 → CI | Claude | 只改任務卡列出的檔案、交接單齊全、本地測試結果附上 |
| CI → 試玩 | Claude 盲測＋Gemini 審截圖 | P0、P1 清零 |
| QA → 上線 | Claude | CI 通過、P0／P1 清零才合併 main |

## 7. 額度與省力

- 每個網頁版 AI 的實際額度以帳號頁面為準；碰到上限就換備援，不要等。
- 生圖一次就要 4 張候選，比一張一張來回省。
- Gemini 的對話照用途開固定幾串（研究、美術總監），讓它記得風格聖經；每串開頭貼 [gemini-brief.md](templates/gemini-brief.md) 的固定開場。
- Claude 不重寫 Summer 的程式，只審、只修小問題，額度留給整合和 QA。
