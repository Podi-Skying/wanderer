<!-- 由 Gemini（設計＋美術總監）產出，Claude 於 2026-12-18 從 AI Studio 轉存，未改內容；網頁介面的 code/Text/download 等按鈕字樣已移除。 -->

# Sprint 4 設計與美術總監審核：npc-evolution 規則式自進化系統（PR #38）

寫的人： 設計總監＋美術總監（Gemini），2026-12-18
給： 遊戲總監 Kai、製作部／整合 QA（Claude）、程式部（Summer）、美術繪製（Kai／ChatGPT）
依據：

claude/npc-evolution-spec 分支 docs/studio/design/npc-evolution.md（v0.1 草案）

《Astra 遊戲設計總規範 V1.0》第 3、5、6、7、10、13、14 節

docs/studio/quality.md（四層品質、五大美術硬性規定）、docs/studio/departments/art.md、docs/studio/departments/design.md

claude/sprint4 分支現有實作：EventLog、NpcState、TalkSpot、data/story/night3.json、godot/assets/portraits/（256×256）、godot/assets/npc/（高 360–480 px）、godot/assets/ui/panels/panels.json

本交接單只交付設計審核、台詞範例、美術清單與 ChatGPT 生圖提示詞，不更動程式碼。

〇、一句話總結

架構方向正確，但目前「6 個行為」的門檻與懲罰過於激進，有 4 處會與 Astra 企劃書第 5–7、14 節及 quality.md 不重疊規定衝突，需先修訂再交給 Summer 開工；美術上需補齊表情頭像、行為姿勢與角落提示徽記，且不可使用程式幾何框。

一、規格審核（對照 Astra 企劃書第 5–7、13、14 節）
1.1 總體架構檢查
檢查項目 現況評估 判定
獨立性（不改七罪與 MBTI） 規格第 2 條明確寫出「不加七罪、不改人格證據」 通過
可重現與去重 從 EventLog 已去重事件轉換、讀檔不重算、SaveGame.VERSION +1 通過
記憶容量與優先序 上限 40 筆、先刪 rumor 再刪 witness、永保 self 通過
單夜變動幅度控制 每夜每個行為最多升或降 1 級，符合 4.6 階段漸進精神 通過
傳聞不二次擴散 同 group 互傳、不擴散第二層 通過（但須細化正負向，見下）
1.2 六個行為逐一審核與具體修改建議
① wary（戒心）

原規格：harmed + saw_harm 權重 ≥ 3；效果 keep_distance_px: 120、對話變短、用 wary 台詞；減弱 repaired、helped（per 3）。

發現問題：

【P1 衝突：品質規定 & 關卡安全】 keep_distance_px: 120 若直接移動 NPC 的世界座標，會打破 claude/sprint4 的 TalkSpot 與 quality.md「物件間距 ≥ 40 px」硬性規定（NPC 退後 120 px 可能撞進燈臺、荊棘、敵人巡邏區或掉進坑裡）。

【P2 風險：單次誤擊／未具目擊條件（企劃 7.1、7.3、14.3）】 若第 1 下警告（玩家手滑誤揮）就記高權重，再加路人 saw_harm 可能誤觸發；且「目擊」必須檢查距離與同視線範圍，不能同場景全圖自動目擊。

具體修改建議：

取消 NPC 自己移動座標：改由 TalkSpot 讀取 wary 等級，把白貓的對話站位往安全側多留出 40–60 px（若空間不足則維持安全距離，不退入危險區），NPC 本體只切換「側身戒備／後退微縮」姿勢貼圖。

警告分級記重：第 1 下警告僅記 weight: 1（或僅單純驚嚇）；第 2 下明確警告後才記 weight: 2，致傷逃離記 weight: 3；旁觀者僅在距離 ≤ 480 px 且未被遮蔽時記 saw_harm（weight: 1）。

② distrust_promises（不信承諾）

原規格：promise_broken ≥ 2 次 學會；效果「不再接受『之後再還』類選項」；減弱需 promise_kept ×2。

發現問題：

【P1 衝突：不可抗力與補救空間（企劃 1.3 #6、5.5.4、6.2、6.4）】 企劃書規定「因資源不足而無法完成，或沒有可行替代方案時」不應等同惡意背信；且遊戲允許玩家補救。若直接完全封鎖「之後再還」並要求 promise_kept ×2（若降 3 級要 6 次守諾），在 5 章篇幅中幾乎無法洗刷。

具體修改建議：

門檻應只採計「玩家當時具備能力或已領走預支物資卻逾期/爽約」的 promise_broken（標記 avoidable: true）；純粹因資源耗盡未能履約記為遺憾對話但不計入 distrust_promises。

效果改為「條件式不信任」：Lv 1 不再相信無擔保口頭承諾；Lv 2–3 關閉純口頭賒帳，但改開「先押物資／當場先做半件」的替代履約選項，保留補救機會。

減弱條件納入 repaired（例如 repaired + promise_kept 權重合計每滿 2 降 1 級），而非純粹 promise_kept ×2。

③ grateful（感激）

原規格：helped + promise_kept 權重 ≥ 3；效果「多給一條線索或折扣」；減弱 harmed、took_from。

發現問題：

【P2 風險：主線線索與支線不強迫（企劃 1.3 #7、7.4、14.4）】 未寫明「多給的一條線索」的定位。若玩家沒刷到 grateful，主線判斷不能缺少必要證據。

缺乏 Lv 1 / 2 / 3 梯度：三級效果未區分，導致強化沒有體感。

具體修改建議：

明確註記：grateful 給的線索僅限**「背景佐證、捷徑提示或隱藏線索」**，必要證據另有來源。

補齊分級效果：Lv 1 開放友善閒聊與生活狀況；Lv 2 提供微幅補給折扣／借用優先權；Lv 3 主動交付隱藏文件、秘密路線或額外證詞。

④ guarded_stock（藏貨）

原規格：took_from ≥ 1 次（自己或傳聞） 學會；效果「商店少一格貨，物資借用被拒」；減弱 repaired（歸還）。

發現問題：

【P0 衝突：違反單次行為豁免與二手懲罰（企劃 5.2、5.5.5、7.3、14.2）】 企劃 5.5.5 嚴格定義「存在合理替代方案卻拿走別人明確需要的關鍵物資」才算貪婪；現在只要 1 次 且哪怕是聽傳聞（rumor） 就直接少一格貨，太容易誤傷（例如玩家在資源短缺下做了困難分配）。

【P1 風險：防卡關（企劃 7.4、14.4）】 商店少掉的那一格若剛好是修繕道具或關鍵藥品，會造成軟鎖。

具體修改建議：

禁止單靠 rumor 觸發鎖貨：took_from 必須由該 NPC 親身遭遇或目擊（self ≥ 2 次，或單次重大搶奪 weight ≥ 3 且確認 had_alternative: true）；同組傳聞僅能觸發 heard_of_you 的口頭防備，不直接扣減商店格子。

規格明訂：guarded_stock 扣減的只能是「額外消耗品／優惠格」，關鍵任務物資必須保留高價交換或替代取得路徑。

⑤ relies_on_you（託付）

原規格：promise_kept ≥ 3 次；效果「解鎖這位 NPC 的託付支線」；減弱 promise_broken。

發現問題：

【P2 節奏失衡】 對單一 NPC 累積 3 次獨立且已結算的 promise_kept，在《Astra》5 章節奏裡幾乎只有極少數角色做得到（多數角色僅登場 1–2 章），導致這個設計很少被觸發。

與「支線不強迫」的邊界：須確認此託付支線為純可選支線，且不鎖住章節核心事件。

具體修改建議：

將門檻調整為 promise_kept ≥ 2 次（或 helped 權重 + promise_kept 權重 ≥ 4 且至少包含 1 次 promise_kept），讓 2 次跨幕互動就能進入 Lv 1 託付，第 3 次深化為 Lv 2–3（更私密的委託或將關鍵遺物/名冊交給白貓保管）。

⑥ heard_of_you（聽說過你）

原規格：任一 rumor 權重 ≥ 2；效果「見面時第一句提到傳聞內容」；「不會變弱，新傳聞覆蓋舊的」。

發現問題：

【P1 邏輯矛盾：正負風評混雜與無法更新（企劃 2 #2、#4、6.4）】

目前 rumor 來源同時包含 harmed、saw_harm、promise_broken（負面）與 helped（正面）。若玩家先幫過老斑、又聽過一個小失誤，總 rumor 權重到了 2 就變成同一個 heard_of_you Lv 1，系統無法區分他聽說的是好名聲還是壞名聲。

寫死「不會變弱、只用新傳聞覆蓋舊的」，會導致若 NPC 後續親眼見過白貓的補救，他見面還是只會背那句舊傳聞；且覆蓋後 evidence 歷史與顯示文案可能互相矛盾。

具體修改建議：

把 heard_of_you 改為區分傳聞極性（或在資料上帶 valence: "good" | "bad" | "mixed" / 拆為 rumor_good 與 rumor_bad 兩個獨立引用槽），讓瑪菈能精準說出「聽說你在城門救過人」vs「聽說你推倒過老秤的水桶」。

level 1~3 代表傳聞擴散度（1=耳聞一件、2=多方流傳、3=成為該群組共識）。

可覆蓋但保留記憶：當該 NPC 累積足夠 self（親身經驗 ≥ 2）後，見面開場優先引用親身記憶而非二手傳聞（傳聞記憶仍保留不刪除）。

1.3 第 6、8 節回饋與測試補充建議

角落提示防干擾（企劃 13.2、13.3）：若同時因 end_night 多位 NPC 學會/遺忘行為，不可連續彈出 5 行洗版；一次最多只顯示 1 條代表性提示（其餘匯入章節回顧），且位置需避開左上血條與左下技能欄。建議在設定頁提供開關（「記憶提示：開／關」）。

建議補入第 8 節的 2 條驗收測試：

測試 9（不強迫支線）：玩家從頭到尾只跑主線、不接支線、不承諾也不幫忙，NPC 不得學會 wary、distrust_promises 或 guarded_stock。

測試 10（目擊範圍與防軟鎖）：玩家在場景東側打 NPC，西側距離 > 500 px 的同場景 NPC 不會收到 saw_harm；學會 guarded_stock 的商人其 critical 相關物資仍可透過替代節點取得。

二、瑪菈、Sain、Ross 三位角色台詞範例（繁體中文）

註：依《Astra》設定，瑪菈（麵包師，曾經善心分食、因生計壓力開始限購囤糧）、Sain（醫生，面對有限藥品的分配兩難）、Ross（守衛隊長，執著於統一規則與秩序）。台詞中 {memory.last.*} 示範規格第 5 節的動態記憶引用。

2.1 瑪菈（Mara｜麵包師・市集）
行為 Level 1（初生傾向） Level 3（深化定型）
wary 戒心 「站那邊說話就好，旅人。我聽得見，不用靠進櫃檯。」 「別把爪子放上案板——上次{memory.last.harmed}之後，我麵粉裡隨時藏著鐵鏟。」
distrust_promises 不信承諾 「『明天再付』？帳本上寫滿了明天，但明天從來沒送來過半袋麥子。」 「少跟我發誓。先拿出等值的東西放桌上，否則別怪我不給半塊硬麵包。」
grateful 感激 「鍋裡還留著兩個邊角碎餅，不嫌棄就拿去墊肚子吧，算我謝你的。」 「這包乾淨的麥種和舊帳本放在後門草堆裡——我信得過你，別讓市集那些人看見。」
guarded_stock 藏貨 「架上只剩這些冷掉的雜糧了。……別問後廚還有沒有，我要留給夥計活命。」 「店裡今日什麼都不賣、也不借。上次被拿走的份，到現在還沒人補得回來。」
relies_on_you 託付 「如果方便的話，能幫我把這袋發酵粉偷偷送去給巷尾的老麵包師嗎？」 「城門若真守不住，這本記著誰欠糧、誰救過誰的私帳就託付給你了，只有你帶得出去。」
heard_of_you 聽說過你 「剛才送柴的小夥說起你——聽說{memory.last.rumor}，真沒想到會走進我店裡。」 「整條市集都在傳你{memory.last.rumor}的事；現在全街的人都在看你下一步要站在哪一邊。」
2.2 Sain（醫生・醫療帳／診療所）
行為 Level 1（初生傾向） Level 3（深化定型）
wary 戒心 「診台上的藥瓶很脆，旅人，請退後一步再開口。」 「傷患經不起驚嚇，我也一樣。你再往前跨半步，我只能請守衛進來。」
distrust_promises 不信承諾 「我聽過太多『馬上把藥帶回來』的承諾了，但高燒是不會等人的。」 「別再開空頭支票了，白貓。沒有實藥在手，我不會再為你的話留半張病床。」
grateful 感激 「謝謝你替我撐過昨晚那一輪……來，這瓶稀釋過的止痛草水你先帶著。」 「這份真實的傷病清冊我一直鎖在櫃底，你比大多數人更配知道城裡真正缺的是什麼。」
guarded_stock 藏貨 「止血繃帶不能再外借了，櫃子裡剩下的每一卷都已經寫好了病人的名字。」 「藥箱已經上鎖。只要你還伸手拿走不該動的配額，這裡一滴藥也不會交給你。」
relies_on_you 託付 「南側排水道附近還有兩個不敢進城的傷患，能替我把這包退燒草送過去嗎？」 「如果哪天城裡決定斷了難民的藥，請帶著這把備用藥庫鑰匙，替我救那些救得到的人。」
heard_of_you 聽說過你 「剛抬進來的傷患提過你，說你{memory.last.rumor}——至少你沒讓人白等。」 「連重傷帳篷那頭都在傳你{memory.last.rumor}；看來你已經替這座城做了某種選擇。」
2.3 Ross（守衛隊長・哨站與城門）
行為 Level 1（初生傾向） Level 3（深化定型）
wary 戒心 「雙手離你的提燈遠一點，貓。哨站裡沒有人喜歡突如其來的動作。」 「警戒線畫在磚縫外兩步。再越線，我就按『蓄意襲擊執勤守衛』處置。」
distrust_promises 不信承諾 「口頭保證在城門不算數；你上次{memory.last.promise_broken}，我還沒忘。」 「我只看蓋章的憑證與當場交付的物資。再說『之後補上』，我直接撤銷你的通行許可。」
grateful 感激 「昨晚哨站少出了兩趟亂子，算你的功勞。這條巡邏近路你可以走。」 「按規矩不該給你看這個——但舊商路的守衛換班表在這，你拿去查明真相吧。」
guarded_stock 藏貨 「軍需火油與乾糧一律封存清點，今天起不對外人開放領取。」 「哨站的補給庫徹底封門了。誰動了公家的緊急儲備，誰就別想從我手裡拿走半顆釘子。」
relies_on_you 託付 「守衛人手抽不開身，去幫我核對一下西側舊閘門的封條有沒有被人撬過。」 「如果連上面的命令都開始偏離秩序……這枚隊長備用通行印交給你，去把該帶回來的證據帶回來。」
heard_of_you 聽說過你 「巡邏隊交班時提了兩句——聽說城裡那邊{memory.last.rumor}，是這樣嗎？」 「從城門到內倉，每份值勤日誌都在記你{memory.last.rumor}。不管你願不願意，你已經在規矩的風口上了。」
三、美術需求清單與 ChatGPT 生圖提示詞
3.1 風格一致性前提（依 quality.md 與 art.md）

目前倉庫規範：手繪暗黑童話繪本風、柔和筆觸、不描黑邊、霧灰青＋灰燼＋褪色赭黃，金色只當重點；素材四邊留 ≥ 16 px 透明（生圖畫布四邊留 ≥ 80 px 灰底）、純灰底 #808080、嚴禁程式幾何圖形。

需要總監拍板的造型前提：倉庫現有 NPC（老斑獾、阿絨兔、莫倫貓頭鷹、狐狸）與 night3.json 暫代全數為**「擬人化動物寓言」**；下表提示詞先沿用此統一畫風（瑪菈＝溫厚帶疲憊的灰褐狐狸／獾系麵包師、Sain＝瘦長沉穩的白鼬／灰狼醫生、Ross＝威嚴冷峻的貓頭鷹／牧羊犬守衛隊長）。若後續確定改為人類角色，只需替換物種詞彙，構圖與色盤規則不變。

3.2 六個行為的美術資產需求表
行為 需要美術（角色側） 角落提示圖示（UI 側） 現有規格對齊
wary 戒心 1. 頭像表情：側目緊盯、眉頭收緊（*_wary.png）
2. 場內姿勢：微側身後退、護住身前道具（*_pose_wary.png） 警覺閉合的黃銅眼紋／收起翅膀的徽記 頭像 256×256（適配 portrait_ring 圓窗）；立繪腳底置中面朝左，高 360 級距；UI 徽記 96×96
distrust_promises 不信承諾 1. 頭像表情：雙眼微瞇、冷淡抿嘴（*_cold.png）
2. 場內姿勢：雙臂抱胸／合上帳冊（可共用警戒或獨立圖） 裂開的蠟封／撕斷的麻繩契約徽記 同上；圖示縮小顯示不放大
grateful 感激 1. 頭像表情：神情鬆弛、眼角帶暖意（*_warm.png）
2. 場內姿勢：微欠身／雙手捧物遞出 兩端點亮的暖金麥穗／小燈火徽記 同上（註：阿絨已有 rabbit_happy.png 可作亮度基準）
guarded_stock 藏貨 1. 頭像表情：眼神閃躲、防備（*_guarded.png，可與 wary 共用或微調）
2. 場內姿勢：單手壓緊麻布袋／背過貨籃 扣上銅鎖的麻袋／鐵扣木箱徽記 同上
relies_on_you 託付 1. 頭像表情：誠懇直視、託付重擔（*_trust.png）
2. 場內姿勢：雙手前伸交付信物／鑰匙 雙手承接的黃銅鑰匙／信封徽記 同上
heard_of_you 聽說過你 1. 頭像表情：若有所思、抬眼打量（可用預設或 *_curious.png） 耳語波紋／飛鳥傳信剪影徽記 同上
角落提示條底襯 — 不可用 draw_rect：需 1 張細長暗石板羊皮紙小條紋底襯（memory_toast_bg.png） 參照 choice_highlight.png 的石板暗度與金邊質感
3.3 給 ChatGPT 的生圖提示詞（可直接交付生圖）
【A】6 個行為角落提示圖示（一張 6 格合成圖，方便技術美術用 split_sheet.py 切為 96×96）
Hand-painted dark fairy-tale storybook UI icon sheet for a 2D side-scrolling game, soft painterly brushwork, antique tarnished bronze and muted stone relief texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey, warm sepia and faded ochre, with tiny subdued gold accents only on key focal details; soft cool moonlight from the upper left. A 3 columns by 2 rows grid of six small circular emblem medallions on plain flat solid grey background #808080, each medallion centered in its cell with wide empty grey space (at least 100 pixels) between icons and from all image edges, nothing overlapping: (1, top-left) a half-closed watchful brass eye set in dark slate stone, representing wariness; (2, top-center) a cracked sepia wax seal with a snapped hemp cord, representing broken trust; (3, top-right) two crossed dried wheat stalks holding a tiny warm amber spark, representing gratitude; (4, bottom-left) a tied burlap grain sack fastened with a heavy tarnished iron padlock, representing guarded stock; (5, bottom-center) a small antique brass gate key resting inside a crescent stone ring, representing reliance and entrustment; (6, bottom-right) a silhouette of a tiny messenger moth beside subtle carved ripple lines, representing rumors. Straight front view, no drop shadow on the grey background, no text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as npc-evolution-icons.png
【B】角落提示細條底襯（對應 memory_toast_bg.png，嚴禁 draw_rect）
Hand-painted dark fairy-tale storybook UI banner plaque for a 2D side-scrolling game, soft painterly brushwork, weathered dark slate stone and muted tarnished bronze trim, no black outlines, not flat vector art, no cel shading; muted palette of deep charcoal grey-teal, ash grey and faded ochre, tiny muted gold diamond rivets at the left and right ends only. A single slender horizontal notification plaque, wide and low (about 8 times wider than it is tall), dark semi-matte slate center suitable for crisp light text, framed by thin carved weathered-ochre stone borders with subtle worn edges and small corner leaf motifs. Straight front view, centered horizontally and vertically with at least 100 pixels of empty background on all four sides. No text, no letters, no numbers, no drop shadow, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as memory-toast-bg.png
【C】瑪菈（Mara）角色立繪與行為姿勢組（站姿 + 戒心/藏貨 + 感激/託付）
Hand-painted dark fairy-tale storybook character illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey, warm sepia brown and faded ochre, muted amber only on bread crust and lantern accents; soft cool moonlight from the upper left. Character design: Mara, a weary yet sturdy anthropomorphic brown-and-ash-grey badger baker wearing a flour-dusted faded-ochre apron over a patched grey-teal wool shawl, rolled sleeves, a worn leather belt pouch, and soft tired eyes. Three full-body side-profile poses standing on the same invisible horizontal ground line, all facing LEFT, arranged in one horizontal row with wide empty grey space (at least 100 pixels) between poses and from all edges: (left) neutral idle pose holding a small folded linen bread cloth; (center) wary and guarded-stock pose stepping slightly back, hugging a tied flour sack tightly against her chest with tense shoulders and sideways glance; (right) grateful and trusting pose leaning gently forward, offering a small tied bundle with open paws. Full figure from ears to boots, no ground plane, no cast shadow on background, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as npc-mara-poses.png
【D】瑪菈（Mara）對話頭像 4 表情組（供切為 256×256 圓窗頭像）
Hand-painted dark fairy-tale storybook character portrait sheet for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey, warm sepia and faded ochre; soft cool moonlight from the upper left. Character: Mara, the anthropomorphic brown-and-ash-grey badger baker wearing a patched grey-teal shawl and dusty apron collar. A 2x2 grid of four bust portraits (chest-up, facing three-quarter LEFT so the face sits well inside a circular portrait frame), wide empty grey space between portraits and from all edges: (top-left) wary expression, narrowed eyes glancing sideways, tense jaw; (top-right) cold distrustful expression, lowered eyelids, tight unamused mouth; (bottom-left) warm grateful expression, relaxed brow, gentle tired smile; (bottom-right) earnest trusting expression, looking directly ahead with quiet resolve. No circular frame drawn around them, no background scenery, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Square canvas 1024x1024. Save the image as portraits-mara-evo.png
【E】Sain（醫生）角色立繪姿勢組與 4 表情頭像組
Hand-painted dark fairy-tale storybook character illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey, pale bone-white and faded ochre; soft cool moonlight from the upper left. Character design: Sain, a slender, somber anthropomorphic pale-grey stoat (ermine) doctor wearing a weathered dark slate-teal long coat, a draped linen scarf, a worn leather satchel with tucked glass herb vials, and calm exhausted eyes. Three full-body side-profile poses standing on the same invisible horizontal ground line, all facing LEFT, arranged in one horizontal row with wide empty grey space (at least 100 pixels) between poses and from edges: (left) neutral calm pose holding a small medicine ledger; (center) wary and guarded pose pressing one paw protectively over his satchel and stepping slightly back; (right) grateful and trusting pose extending a wrapped herb packet and brass key forward. Full figure from ears to boots, no ground plane, no cast shadow, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as npc-sain-poses.png
Hand-painted dark fairy-tale storybook character portrait sheet for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey, pale bone-white and faded ochre; soft cool moonlight from the upper left. Character: Sain, the slender pale-grey stoat (ermine) doctor in a dark slate-teal coat and linen scarf. A 2x2 grid of four bust portraits (chest-up, facing three-quarter LEFT), wide empty grey space between portraits and from edges: (top-left) wary expression, alert sideways gaze, furrowed brow; (top-right) cold distrustful expression, distant clinical stare, pressed lips; (bottom-left) gentle grateful expression, softened eyes, slight nod of relief; (bottom-right) earnest trusting expression, steady compassionate gaze conveying heavy responsibility. No frame, no background scenery, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Square canvas 1024x1024. Save the image as portraits-sain-evo.png
【F】Ross（守衛隊長）角色立繪姿勢組與 4 表情頭像組
Hand-painted dark fairy-tale storybook character illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, charcoal iron, ash grey and faded bronze; soft cool moonlight from the upper left. Character design: Ross, a stern upright anthropomorphic dark-slate owl watch-captain wearing a weathered iron-grey cloak with a tarnished single bronze shoulder guard, leather strap, and unlit belt lantern. Three full-body side-profile poses standing on the same invisible horizontal ground line, all facing LEFT, arranged in one horizontal row with wide empty grey space (at least 100 pixels) between poses and from edges: (left) upright watch-captain idle pose with wings tucked under cloak; (center) wary and guarded pose folding arms tightly across his chest with feathers puffed slightly in alert posture; (right) trusting pose extending a sealed brass pass or watch seal forward. Full figure from crown to boots, no ground plane, no cast shadow, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as npc-ross-poses.png
Hand-painted dark fairy-tale storybook character portrait sheet for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, charcoal iron, ash grey and faded bronze; soft cool moonlight from the upper left. Character: Ross, the stern dark-slate owl watch-captain in an iron-grey cloak and tarnished bronze shoulder guard. A 2x2 grid of four bust portraits (chest-up, facing three-quarter LEFT), wide empty grey space between portraits and from edges: (top-left) wary expression, sharp piercing eyes narrowed in suspicion; (top-right) cold distrustful expression, stern unyielding stare, beak set firm; (bottom-left) restrained grateful expression, brow relaxed with quiet nod of respect; (bottom-right) solemn trusting expression, steady eye contact showing reluctant faith. No frame, no background scenery, no text, no letters, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Square canvas 1024x1024. Save the image as portraits-ross-evo.png

給技術美術的切圖提醒：

portraits-*-evo.png 切出後須縮放至 256×256（四邊留 ≥ 16 px 透明，臉部落在 portrait_ring 的 hole_radius 146 安全圓內，顯示時僅 ~105×105，絕不放大）。

npc-*-poses.png 同一隻角色所有姿勢圖必須共用同一個腳底錨點（底邊中央），切出後高度壓在 360–420 px 區間，確保切換姿勢時腳底不浮空、不瞬移。

四、總監待拍板事項（轉請 Kai 確認）

造型定調：瑪菈、Sain、Ross 確認採與老斑／阿絨／莫倫一致的「動物寓言」路線，還是要另外定義人類角色基準？

角落提示開關：是否同意在 GameSettings 增加「NPC 記憶提示（開／關）」選項，以及單次結算最多只彈 1 條提示（其餘進章節回顧）？

規格修訂核可：上述 1.2 節對 guarded_stock（禁止單靠 1 次傳聞鎖商格）、wary（改調 TalkSpot 站位而非移動 NPC）、heard_of_you（區分正負極性）的修改，是否同意寫入 npc-evolution.md v0.2 後交 Summer 開工？

五、技能更新（給開發團隊規範／.claude/skills/ 沉澱）

本輪審核發現 4 條應固定寫入設計／美術／程式檢查清單的規則，避免後續開發重蹈覆轍：

NPC 行為不得位移自身座標（TalkSpot 安全區原則）：任何讓 NPC「保持距離」的規則式行為，一律透過調整玩家對話站位（TalkSpot）或切換角色貼圖姿勢表現，禁止直接修改 NPC 的世界座標，否則必然觸發 quality.md ≥ 40 px 不重疊或陷阱碰撞失敗。

二手傳聞不直接執行資源懲罰（Astra 防誤判規則）：rumor 記憶只能驅動「台詞質疑、態度標籤（heard_of_you）」，不可單獨觸發 guarded_stock 等經濟/道具鎖定懲罰；經濟與信任懲罰必須有 self 親身互動或明確可避免前提（had_alternative: true）。

正負風評不可共用單一無極性計數器：像 heard_of_you 這類泛名聲行為，設計資料結構時必須預留 valence（正面／負面／混合），否則好壞傳聞累加會造成 NPC 引用錯亂。

UI 提示與角標禁止程式幾何框（quality.md 硬性規則延伸）：新增任何系統回饋（例如「NPC 記憶角落提示」）時，設計單必須同時開出底襯圖與圖示規格，不得假設程式能先用半透明黑底矩形暫代。

