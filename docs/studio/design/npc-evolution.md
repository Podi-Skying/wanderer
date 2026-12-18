# NPC 自進化設計規格（規則式，v1 草案）

版本 0.2（2026-12-18，納入 Gemini 審查 `handoffs/sprint4-npc-evolution-review.md`）。總監決定：Hermes 式自進化**只用在 NPC**，採**規則式**做法（不連任何 AI 模型）；開發用技能庫（`.claude/skills/`）保留。

依據：遊戲企劃書《Astra 遊戲設計總規範 V1.0》第 3、7、12、13、14 節；程式基礎在 `claude/sprint4` 分支的 `EventLog`（`scripts/systems/event_log.gd`）與 `NpcState`（`scripts/systems/npc_state.gd`）。

## 1. 目標

讓 NPC 像 Hermes Agent 一樣「從經驗中學習」：

| Hermes Agent | NPC 版本 |
|---|---|
| 對話與任務留下經驗 | 玩家對 NPC 做的事、NPC 看到或聽說的事，記成 **NPC 記憶** |
| 複雜任務後整理成技能 | 每夜結束時，記憶符合條件就 **學會一個行為**（例如不再賒帳給你） |
| 技能在使用中改進 | 同類經驗重複出現，行為 **加強**；相反經驗出現，行為 **減弱或忘掉** |
| 搜尋舊對話 | NPC 對話能 **引用記憶**（「你上次答應我的事呢？」） |

玩家要能感覺到：NPC 記得我，而且會因為我改變。

## 2. 不可違反的原則（企劃書）

1. **可重現**：同一份存檔讀兩次，NPC 學到的東西完全一樣。不用亂數，或用存檔裡的固定種子。
2. **不重複計分**：記憶只從 `EventLog.dispatch` 已去重的事件來，同一事件 key 對同一 NPC 只記一次。
3. **獨立系統**：NPC 學習不加七罪、不改人格證據。它只讀事件，改 NPC 自己的行為。
4. **可解釋**：每個學到的行為都記下「因為哪些事件」，章節回顧要能顯示。
5. **不卡主線**：學到「不給情報」的 NPC，主線必要的情報一律另有來源（企劃書 7.4、14.4）。劇本裡標 `critical: true` 的對話節點不受學到的行為阻擋。
6. **可補救但不抹除**：道歉、歸還、守承諾能讓行為減弱，但記憶本身不刪（企劃書 6.4）。
7. **NPC 不移動自己的座標**：「保持距離」一律用 TalkSpot 對話站位與姿勢貼圖表現，不改 NPC 世界座標（不重疊 ≥ 40 px、不掉進陷阱）。
8. **傳聞不帶資源懲罰**：`rumor` 只能影響台詞與態度，不能單獨鎖商店、拒借物資。經濟與信任懲罰需要 NPC 親身經歷，或事件標明玩家有替代方案（`had_alternative: true`）。
9. **不可抗力不算背信**：資源耗盡、沒有可行方案而沒履約，不算 `promise_broken`（企劃書 5.2、6.2）。

## 3. 資料

### 3.1 NPC 記憶（存檔）

`NpcState.npcs[id]` 新增：

```text
memories: [
  {"key": 事件 key, "kind": 記憶種類, "night": 第幾夜, "source": "self" | "witness" | "rumor", "weight": 1~3}
]
learned: {
  行為 id: {"level": 1~3, "since_night": N, "evidence": [事件 key...]}
}
```

- `source`：自己遇到 = 權重照事件；親眼看到 = 固定 1；聽說（傳聞）= 固定 1。
- 被打的權重：第 1 下警告 = 1，第 2 下明確警告 = 2，受傷逃離 = 3。
- 目擊：只有距離 ≤ 480 px 且視線沒被擋的 NPC 才記 `saw_harm`，不是同場景全部。
- 每筆記憶另有 `valence`：`good` / `bad`，供傳聞與台詞分辨好壞名聲。
- 每位 NPC 最多 40 筆記憶，超過時刪最舊的 `rumor`，再刪最舊的 `witness`；`self` 不刪。

### 3.2 記憶種類（由事件轉換）

| kind | 來自哪種事件 | 例子 |
|---|---|---|
| `harmed` | 打 NPC 的 warn / harm 階段 | 被玩家打 |
| `saw_harm` | 事件的 `witnesses` | 看到玩家打瑪菈 |
| `helped` | 劇本選項 `"npc": {id: {"trust": +N}}` 且標 `help` | 玩家幫忙修東西 |
| `promise_kept` / `promise_broken` | 承諾事件的結算；`promise_broken` 只算事件標 `avoidable: true` 的 | 答應送藥，有能力卻沒送 |
| `took_from` | 拿走 NPC 明確需要的物資，且 `had_alternative: true`（企劃書 5.5.5） | 有其他選擇仍拿走麵包店存糧 |
| `repaired` | 補救事件（道歉、歸還） | 歸還物資 |
| `lied_to` | 劇本標 `lie` 的選項，後來被揭穿 | 說謊被拆穿 |

劇本作者只要在事件上加 `"memory": "<kind>"`，或照上表規則自動判斷。

### 3.3 傳聞

每夜結束時，同一 `group`（劇本 npcs 表新增欄位，例如 `market`、`gate_guard`）的 NPC 互相傳 `harmed`、`saw_harm`、`promise_broken`、`helped` 記憶，成為 `rumor`。傳聞不再往外傳（不擴散第二層）。

## 4. 學習規則（`data/rules/npc_learning.json`）

每夜結束（`NpcState.end_night()`）照固定順序跑一次，像 Hermes 的定期整理。規則放 JSON，設計部可調：

```json
{
  "version": 1,
  "behaviors": {
    "wary": {
      "learn": {"kinds": ["harmed", "saw_harm"], "min_weight": 3},
      "strengthen_per": 2,
      "weaken": {"kinds": ["repaired", "helped"], "per": 3},
      "effects": {"keep_distance_px": 120, "dialogue_tag": "wary"}
    }
  }
}
```

- `learn`：指定種類的記憶權重加總達到門檻就學會（level 1）。
- `strengthen_per`：學會之後，每再多這麼多權重就升一級，最高 3。
- `weaken`：反向記憶權重累積到 `per` 就降一級，降到 0 就忘掉（記憶保留）。
- 同一夜內一個行為最多升或降一級，避免一次劇烈翻轉（企劃書 4.6 階段 4 的精神）。

### 4.1 第一批行為（MVP，6 個）

| id | 學會條件（預設） | 分級效果 | 怎麼變弱 |
|---|---|---|---|
| `wary` 戒心 | `harmed`+`saw_harm` 權重 ≥ 3 | Lv1 換戒備姿勢與 `wary` 台詞；Lv2 TalkSpot 多留 40–60 px（空間不夠就不加）；Lv3 對話只剩必要選項 | `repaired`、`helped` 權重每滿 3 降一級 |
| `distrust_promises` 不信承諾 | 可避免的 `promise_broken` ≥ 2 次 | Lv1 不信口頭承諾；Lv2–3 關閉純口頭賒帳，改開「先押物資／當場先做一半」的替代選項 | `promise_kept`+`repaired` 權重每滿 2 降一級 |
| `grateful` 感激 | `helped`+`promise_kept` 權重 ≥ 3 | Lv1 友善閒聊；Lv2 小折扣或借用優先；Lv3 交出隱藏文件、秘密路線或額外證詞（只限背景佐證，必要證據另有來源） | `harmed`、`took_from` |
| `guarded_stock` 藏貨 | 親身 `took_from` ≥ 2 次，或一次權重 3 的重大搶奪；傳聞不算 | 只減少額外消耗品或優惠格；關鍵任務物資保留高價交換或替代取得 | `repaired`（歸還） |
| `relies_on_you` 託付 | `promise_kept` ≥ 2 次（或 `helped`+`promise_kept` 權重 ≥ 4 且至少一次守諾） | Lv1 小託付支線；Lv2–3 更私密的委託、把信物交給玩家保管。全部是可選支線 | 可避免的 `promise_broken` |
| `heard_of_you` 聽說過你 | 任一極性的 `rumor` 權重 ≥ 2 | 分 `good` / `bad` 兩個引用槽，開場引用對應的傳聞；等級代表傳聞擴散度（1 耳聞、2 多方流傳、3 群組共識）。這位 NPC 有 2 筆以上親身記憶後，改引用親身記憶 | 不降級；親身記憶優先 |

效果全部透過**台詞標籤、對話選項的條件、商店與支線的開關**實現；不改戰鬥數值，不讓 NPC 自動攻擊玩家。

## 5. 對話接法

- 劇本對話節點可加條件：`"if_learned": "wary"`、`"if_learned_level": {"grateful": 2}`、`"unless_learned": "distrust_promises"`。
- 台詞可引用記憶：`{memory.last.promise_broken}` 會換成那件事的短描述（短描述寫在劇本事件的 `memo` 欄位）。
- `critical: true` 的節點忽略 `unless_learned` 擋人條件，但台詞可以換成冷淡版本。

## 6. 玩家看得到的回饋（企劃書 13.3）

- NPC 學會或忘掉行為時，畫面角落一行字，例如「瑪菈記住了：你答應的事沒有做到」。不顯示數字。
- 每夜結算最多彈 1 條，其餘進章節回顧；位置避開左上血條和左下技能欄。
- 底襯與圖示一律用美術圖（`memory_toast_bg.png`、六個行為徽記 96×96），不准用 `draw_rect` 暫代。
- 設定頁加「NPC 記憶提示：開／關」。
- 章節回顧列出每位 NPC 本章學會、加強、忘掉了什麼，以及引用的事件。

## 7. 存檔

- `SaveGame.VERSION` +1；舊存檔遷移時 `memories` 為空、`learned` 為空，不從舊事件補算（避免重複計分）。
- 讀檔後不重跑學習，只讀回 `learned`。

## 8. 驗收測試（加進 `godot/tests/run_tests.gd`）

1. 同一事件 key dispatch 兩次，NPC 記憶只有一筆。
2. 打瑪菈兩下（warn）＋路人目擊 → 夜晚結束瑪菈學會 `wary`；路人只有 `saw_harm`，權重不夠不學會。
3. 存檔、讀檔，`learned` 與 evidence 完全相同；讀檔後跑 `end_night` 一次，不會再升級。
4. 一夜內 `promise_broken` 兩次再 `promise_kept` 兩次，`distrust_promises` 最多只升或降一級。
5. 傳聞只傳一層：A 傳給同組 B，B 不再傳給 C 組。
6. 學會 `guarded_stock` 的 NPC 若是主線情報來源，`critical` 節點仍然可以拿到情報。
7. NPC 學習不改 `Sins` 任何數值、不改 `Personality` 證據。
8. 記憶超過 40 筆時先刪 `rumor`，`self` 永遠保留。
9. 只跑主線、不接支線、不承諾也不幫忙，NPC 不會學會 `wary`、`distrust_promises`、`guarded_stock`。
10. 在場景東側打 NPC，西側超過 480 px 的 NPC 不記 `saw_harm`；學會 `guarded_stock` 的商人，關鍵物資仍有替代取得方式。
11. 只有傳聞（沒有親身經歷）的 NPC 不會學會 `guarded_stock` 或 `distrust_promises`。
12. 學會 `wary` 後 NPC 世界座標不變。

## 9. 任務單（給 Summer，待本規格經總監同意後開）

- **標題**：實作 NPC 規則式自進化 v1
- **負責**：程式（Summer）；協作：設計（調規則與台詞）、QA（Claude）
- **依賴**：`claude/sprint4` 合併（EventLog、NpcState、存檔版本）
- **美術**：台詞範例、表情頭像、姿勢、徽記與 ChatGPT 提示詞見 `handoffs/sprint4-npc-evolution-review.md` 第二、三節
- **交付物**：`npc_learning.json`、`NpcState` 的記憶與學習、對話條件、角落提示、章節回顧列表、第 8 節測試
- **驗收**：第 8 節十二條測試通過；七夜試玩 `SMOKE_OK`；交接單附「技能更新」一節
- **優先級**：P2（核心體驗，但不阻擋現有七夜）

## 10. 總監已決定

- 2026-12-18：瑪菈、Sain、Ross 先採「擬人化動物寓言」造型，與現有 NPC 一致（瑪菈＝獾、Sain＝白鼬、Ross＝貓頭鷹，見 Gemini 審查第三節提示詞）。
