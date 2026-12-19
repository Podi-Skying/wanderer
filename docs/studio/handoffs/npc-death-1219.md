# 交接單：NPC 可以被打、受傷、死亡（2026-12-19，Claude）

依據：Kai 12/19「玩家能攻擊 NPC，被攻擊會有反應；攻擊第一次不會受傷，連續攻擊 3 次開始受傷，導致 NPC 死亡；NPC 都有相對應的動作」。
決定卡：所有 NPC 都能被打死，孩子也一樣（Kai：遊戲裡沒有人類小孩，都是奇幻獸人）。
這取代七罪 v1 的舊規則（孩子、照顧者、關鍵角色沒有受擊判定；第三下受傷離開、不會死）。

## 規則（全部在 `godot/data/rules/npc_attack.json`）

| 第幾下 | 發生什麼 | 動作 | 事件 |
| --- | --- | --- | --- |
| 1、2 | 只有反應，不扣血 | 縮身抖一下（6 px、120 ms）＋反應台詞 | `npc_attack`（不加罪） |
| 3 | 受傷，血剩 1 | 一跛一跛往遠離白貓的方向走（90 px/s，追得上）＋台詞 | `npc_harm`（憤怒重） |
| 4 | 死亡 | 往遠離白貓的方向倒下、停住、淡出（650 ms）＋「某某倒下了，再也沒有起來。」 | `npc_kill`（憤怒重，severity 3） |

- 「一下」照舊：同一位 1200 ms 內的連擊算同一下，所以三段連按只算 1 下。
- 第 4 下死亡＝`warnings_before_harm`（2）＋`npc_health`（2）。要第 3 下就死，把 `npc_health` 改成 1。
- 防誤打照舊：600 px 內有敵人、競技場鎖住、對話中、重生後 350 ms 內，打不到 NPC。
- 死了的人：之後每一夜都不出現（`NpcState.present` 回 false），他的對話不再開，讀檔不復活，換夜也不復活。
- 受傷走開的人：這一夜不能再說話；走遠（1500 px）就從這一夜拿掉，下一夜血補滿、照劇本出現。
- 第一夜沒有 npcs 表：用對話 id 建狀態（`NpcState.ensure_cast`），一樣打得到；名字用那段對話第一句的說話人（老斑等）。
- 沒寫 `warn_lines` 的人（孩子、第一夜的人）用 `default_warn_lines` 的通用台詞，帶名字。
- 一下掃到好幾個人：台詞合在一起講，不會互相蓋掉。
- 劇本可以給 NPC 寫 `kill_flag`（沒寫就沿用 `harm_flag`），死亡時設旗標。
- 沒有新美術：倒下和跛行都是把現有立繪旋轉、上下晃、淡出。之後美術部要出「受傷」「倒下」的圖再換。

## 改到的檔案

- `godot/data/rules/npc_attack.json`（v2）、`godot/data/rules/sins.json`（`npc_kill` 取代 `npc_attack_fleeing`）、`godot/data/story/night3.json`（拿掉不再有用的 `attackable`）
- `godot/scripts/systems/npc_state.gd`：血量、死亡、`kill_stage`、`ensure_cast`、存讀檔帶 `alive`／`health`
- `godot/scripts/level/npc.gd`：`flee(..., wounded)` 跛行、`die()`／`fall_pose()` 倒下
- `godot/scripts/main.gd`：`_npc_hit` 回傳台詞、`npc_name`、`npc_warn_line`、`_npc_leaving`、`--npc-check` 自動試玩改成「反應、反應、受傷、倒下＋打小禾一下」
- `godot/tests/run_tests.gd`：NPC 名單與打 NPC 兩項照新規則重寫

## 測試（本機 Godot 4.5.1，和 CI 同指令）

- run_tests 121/121。
- `--night=3 --npc-check`：`NPC_TRACE ok warns=2 harms=1 kills=1 blocked=1 child_events=1 gesan=dead/dead`。截圖 `fx_npc_hurt`（跛行）、`fx_npc_fall`（倒下）。
- 七夜、三罪最重七夜、城市、對話站位第一夜和第三夜、暫停、倒下、標題流程都 SMOKE_OK／TRACE ok。

## 給 Kai 決定

- 打死關鍵角色（羅斯、艾德倫、第一夜的莫倫）之後，那段劇情就沒有了，遊戲照樣能玩完。要不要給「死了的人」補別的劇情或結局影響，等企劃。

## 技能更新

- `behavior-systems-review`：NPC 攻擊一節改成 Kai 12/19 的規則（所有人都打得到、第 1–2 下反應、第 3 下受傷、第 4 下死亡、死亡不因讀檔或換夜重置），刪掉「孩子沒有受擊判定」的舊說法。
