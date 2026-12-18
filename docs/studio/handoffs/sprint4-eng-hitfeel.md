# 程式部 Sprint 4：打擊感（Gemini WO-001 打擊感規格）

- 負責：程式部
- 分支：`claude/hitfeel`（從 `claude/sprint4` 開出，做完併回；沒開 PR、沒合併 main）
- 依據：`docs/studio/outbox/gemini-WO-001-hit-feel-spec.md`（總監 12/18 指定模組「打擊感」）
- 做法：先把規格第六節的驗收條件寫成測試（2 組），再接線。

## 一、做了什麼

| 項目 | 檔案 | 說明 |
|---|---|---|
| 打擊感數值 | `scripts/systems/hit_feel.gd`（`HitFeel`） | 10 個事件：light、finisher、starfire、hurt、hurt_heavy、kill、boss_hit、boss_shell（夜殼彈刀）、boss_phase、block（格擋）；每個有頓幀、震動、閃白、擊退、火花、音效時間點、手把震動 |
| 頓幀分攻守 | `HitFeel.global_stop／local_freeze`、`straw_doll.gd` | 全域停頓＝主角那一側；另一側多出的毫秒只停那一隻（原地抖 2 px），主角輸入不被吃掉 |
| 鏡頭震動 | `HitFeel.request_shake／offset` | 同時只留一個，新的比剩下的大才換（取 max 不相加），上限 8 px；曲線 linear／ease_out_quad／exp_decay；頭目倒地的震動也走這裡 |
| 閃白 | `hit_flash.gd` | `amount()` 可以帶事件自己的峰值和長度，峰值一律夾在 0.40 |
| 擊退 | `HitFeel.knock_motion／knock_step`、`StrawDoll.knock` | 照「距離＋時間」線性減速，走到剛好停（以前 48 px 的終結技實際會滑 97 px）；終結技、打倒有微浮空（只動圖） |
| 火花 | `main._spark` | 照事件顆數往揮擊方向散，320 ms 內淡完 |
| 音效時間點 | `HitFeel.cues／due_cues／pre_cues` | 只排時間、不播；Summer 的 `sfx.gd` 接上後從 `due_cues(now)` 拿 id |
| 手把震動 | `HitFeel.rumble／stop_rumble` | 只震連上的手把，≤ 0.4 秒，乘「畫面震動」設定；暫停、地圖、倒下立刻停 |
| 調整值 | `data/tuning.gd` | 普通攻擊頓幀 60→50、終結技 90→85、終結擊退 48→52 |

## 二、和規格不同、沒做的

1. **蓄力重釋**：遊戲裡目前沒有蓄力技，只做了星火彈那一半。
2. **頭目轉階段推開主角**：沒做位移（怕推進牆或坑），只做凝住、震動、閃色、手把。
3. **格擋**：目前只有「重生無敵擋下攻擊」會觸發（`_deflect`）；舉燈彈反還沒有這個機制。
4. **音效**：只排好時間點，等 Summer 的音效分支併進來再接。

## 三、給 Summer 的接口

- `feel.due_cues(now)` 回傳這一格要播的音效 id；id 清單在 `HitFeel.EVENTS` 每個事件的 `sfx`。
- 命中前的音效（揮空 −70 ms、星火 −90 ms）用 `HitFeel.pre_cues(事件)`，在出手那一刻排。
