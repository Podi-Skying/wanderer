# 程式部 Sprint 4：房間制地圖的底層（整座城一張大地圖）

- 負責：程式部
- 分支：`claude/sprint4`（沒開 PR、沒合併 main）
- 依據：總監 12/18 決定「整座城一張大地圖」（上下左右走、能走回舊區域）；設計部世界地圖 v1 第 4 節（共用資料夾，不收進 repo）。
  完整城市地圖（v2）設計部還在寫，這一輪只做**不依賴地圖內容**的底層。
- 截圖：`/mnt/project-files/qianye/screens/sprint4-rooms/`
- CI：run `50224797804`（見第三節）

## 一、做了什麼

| 項目 | 檔案 | 說明 |
|---|---|---|
| 房間資料格式 | `scripts/data/room_map.gd`（`RoomMap`）、`data/rooms/*.json` | 城市格子座標、房間大小、出口、能力條件、背景層，全部從資料讀；`validate()` 檢查資料 |
| 房間鏡頭 | `scripts/systems/room_camera.gd`（`RoomCamera`） | 夾在房間範圍、垂直跟隨、看上看下、換房滑動／淡出淡入，都是純函式 |
| 垂直移動 | `scripts/player/player.gd` | 下＋跳往下穿過單向平台、貼牆判定（`wall_side`）；能力原樣可用 |
| 探索記錄 | `scripts/systems/explore.gd`（`Explore`）、`scripts/systems/save_game.gd` | 存檔第 3 版加 `explore`；第 1、2 版自動轉換、留備份 |
| 地圖畫面 | `scripts/ui/map_screen.gd`（`MapScreen`） | Tab／M／手把 Back 開關，滑鼠拖曳、滾輪縮放、指到房間顯示名字 |
| 相容層 | `RoomMap.from_night()`、`scripts/main.gd` | 七夜包成「一列房間」，照舊能玩 |
| 灰盒房組 | `data/rooms/graybox.json`、`rooms.tscn`、`scripts/room_world.gd`、`scripts/level/room_level.gd` | 5 間：入口、大廳、豎井、屋頂、地窖；CI 自動走一遍、截圖 |

### 1. 房間資料格式（`data/rooms/<區域>.json`，format 1）

```
{
  "format": 1, "area": "graybox", "title": "灰盒測試房", "art_set": "sandgate",
  "grid": {"cell_w": 1080, "cell_h": 600, "origin_x": 0, "origin_y": 120},
  "start": {"room": "gb_entry", "x": 160, "y": 600},
  "rooms": [
    {
      "id": "gb_shaft", "name": "豎井", "cell": [2, -1], "size": [1, 2],
      "camera": "follow",            // follow（跟主角）／lock（固定在房間中心）／legacy（七夜用）
      "camera_group": "",            // 同一群組的房間鏡頭範圍合併、換房不轉場
      "darkness": 0.66,              // 和夜晚 palette.darkness 同一條公式，不會比七夜亮
      "bg": [{"art": "far/night3.jpg", "scroll": [0.15, 0.0], "z": -20, "tint": [0.8, 0.8, 0.9], "alpha": 1.0, "offset_y": 0}],
      "solids": [[x, y, w, h], ...], // 實心地形（第 1 層）
      "ledges": [[x, y, w], ...],    // 單向平台（第 2 層，下＋跳穿過）
      "exits": [{"side": "right", "to": "gb_roof", "span": [-480, 0],
                 "kind": "open",       // open／one_way_down（只能往下掉）／door
                 "requires": "",       // 能力 id（paperKite…）或 "flag:<旗標>"
                 "transition": "slide"}] // slide／fade
    }
  ],
  "autoroute": [{"act": "jump", "from_x": 2280, "x": 2420, "y": 500, "note": "…"}]  // 只給 CI 自動試玩
}
```

- 座標都是世界座標（px）；房間範圍 = `cell × 格子大小`，所以房間一定對齊城市格子。
- 一格 1080×600：鏡頭 zoom 1.2 時畫面是 1066.7×600，一格剛好比畫面寬一點，第 0 列 y 120..720 和七夜一樣。
- `validate()` 抓得到：id 重複、房間比畫面小、房間重疊、出口方向／種類／轉場／條件寫錯、出口接不到隔壁或沒對齊、
  出口太窄（< 64）、雙向出口少了回程、出口被牆堵住、地形超出房間、牆和牆重疊、平台和牆重疊、起點在牆裡。
- `reachable(from, abilities, flags)`：照出口、能力、旗標算走得到哪幾間（設計部排能力門檻時可以用）。
- 設計部 v2 的城市地圖寫好後，照這個格式一區一個檔放 `data/rooms/`；`RoomMap.for_night(i)` 會優先讀 `n<i+1>.json`，
  沒有檔案才用相容層。

### 2. 房間鏡頭（`RoomCamera`）

- 畫面一定在房間（或鏡頭群組）範圍裡；房間比畫面小的那一軸置中。
- 垂直跟隨：腳在畫面 140–470 px 之間（跳起來不會馬上跟、掉下去會跟），落地後回到「腳離畫面底 150」的位置。
- 看下方：站著不動按住 S／↓ 0.35 秒，鏡頭往下 180；看上方：舉燈 0.35 秒，往上 140。到房間邊就停。
- 換房：滑動 0.3 秒（smoothstep）；淡出淡入 0.36 秒，**只變暗不變亮**（最暗 0.4 倍，最暗那一刻切鏡頭），沒有白閃。
- 房間暗度換房時 0.4 秒漸變，用七夜同一個底色和公式（測試確認不比七夜亮）。

### 3. 垂直移動

- 站在單向平台上按住下再按跳 → 往下穿過（0.3 秒內不撞第 2、3 層）；站在實心地面上就是普通的跳。
- 從下面跳上單向平台：原本就可以（one-way）。
- 貼牆：`player.wall_side`（1 牆在右、-1 牆在左）。閃避撞牆**不**提早結束（影偶要靠閃避貼著裂牆撞碎）。
- 二段跳（紙鳶）、空中閃避（霧行）在豎井裡都用到了（CI 記錄閃避 20 格、二段跳 49 格）。
- 注意：遊戲裡沒有「滑翔」，紙鳶是二段跳；墨線是墨鉤拉過去。設計部 v2 排高度差時：單跳約 142 px、二段跳約 255 px。

### 4. 地圖畫面、探索存檔

- Tab、M、手把 Back 開關（Esc、P 也能關）；滑鼠：左鍵拖曳移動、滾輪縮放 0.5–2.5 倍、右鍵或「〈 返回」關閉、指到房間顯示名字；方向鍵平移。
- 打開時世界暫停（和暫停選單一樣），關掉時放開跳躍、攻擊等鍵（不會一回來就跳）。
- 只畫去過的房間；目前所在的房間框亮一點、星形徽章標出主角的位置；右下「已探索 n／m」。
- 存檔第 3 版：`"explore": {"rooms_seen": {"n1": ["n1_r0", ...], "graybox": [...]}}`。
  第 2 版讀進來照進度補：前面幾夜整夜都算走過，這一夜算到存檔燈臺為止；第 1 版一路轉到第 3 版。
  第一次存成新版前把舊檔留成 `save.v2.bak.json`（第 1 版是 `save.v1.bak.json`），「繼續旅程」還在（有測試）。
- 操作說明多兩列（看下方、往下穿過平台；地圖），行距自動縮小，放得下不壓到返回鍵。

### 5. 七夜相容層

- `RoomMap.from_night()`：頭目場以前每 1080 px 一間（最後一間吃掉餘數），頭目場自己一間；全部同一個鏡頭群組、`legacy` 鏡頭，
  鏡頭範圍 0..寬度 × 0..720 和以前一模一樣，七夜的鏡頭行為沒動。
- `main.gd` 只加了：開場時從房間資料拿鏡頭界線、每格記錄所在房間（`Explore`）、Tab／M 地圖、自動試玩結束印 `ROOM_TRACE`。
- 第一夜 `ROOM_TRACE area n1 rooms 5 seen 5`；七夜 SMOKE_OK 照舊 `finished true`。

### 6. 灰盒房組（`rooms.tscn`）

```
  第 -1 列              [豎井][屋頂]
  第  0 列  [入口][大廳][豎井][地窖]   ← 屋頂的洞單向往下掉進地窖（淡出淡入）
  第  1 列                    [地窖]
```

- 入口 → 大廳（跳上棧板、往下穿、空中閃避）→ 豎井（一格寬兩格高，四階棧板＋二段跳到井口）→ 屋頂 →
  從屋頂的洞掉進地窖（看下方、連穿三層棧板到底）→ 爬回地窖左上的石台 → 走回豎井、大廳（回到舊房間）→ 開地圖。
- 地形全部用現有的沉沙門／霧林地形圖（石塊、棧板），背景用 `far/night3.jpg`、`far/night5.jpg`、`mid.png`，沒有程式畫的幾何圖形。
- 執行：`godot --path godot res://rooms.tscn`（自己走走看）；CI：`... res://rooms.tscn -- --smoke-frames=7200 [--shot-dir=…]`。
- 自動試玩檢查（`ROUTE_TRACE ok` 才算過）：5 間都進去過、沒有被送過去（skips 0）、回到舊房間、往下穿 ≥ 4 次、
  滑動 ≥ 4 次、淡出淡入 ≥ 1 次、鏡頭不出房間、不比七夜亮、看下方鏡頭真的移了、閃避和二段跳都用到、地圖開關過。

## 二、測試

新增 5 項（邏輯測試共 104 項，全過）：

1. 灰盒資料檢查全過、有豎井和往下的路、從入口走得到每一間也走得回來、自動路線每一跳跳得上去、換房判定有遲滯、壞資料抓得到。
2. 七夜相容層：房間接得剛好、每間不比畫面窄、鏡頭範圍不變、起點在第一間、頭目在頭目場、一路走得到底。
3. 房間鏡頭：夾在房間裡、腳在畫面帶裡、看上看下（房間頂端也移得動）、滑動、淡出淡入只變暗、房間暗度不比七夜亮。
4. 探索、存檔第 3 版：進房記一次、存讀一樣、壞資料跳過；第 2 版和第 1 版轉換、繼續旅程還在、備份、再存是第 3 版。
5. 往下穿、貼牆判定；地圖排版（框不重疊、在地圖區裡、指得到、主角標記在所在房間）；新檔沒有 draw_rect 等；
   操作說明放得下；地圖和房間名字字型不缺字（字型子集已重跑）。

CI 另外加兩步：「房間灰盒」（headless，要 `ROUTE_TRACE ok`）、「房間灰盒截圖」（失敗不擋建置）。

## 三、CI

- run `50224797804`（commit `49f44ba`）：success。
- 邏輯測試 104 項全過；第一夜和第二到第七夜 SMOKE_OK 都 `finished true`（三罪最重的七夜也是）；DEATH_TRACE ok；PAUSE_TRACE ok。
- 灰盒：`ROUTE_TRACE ok rooms 5/5 skips 0 slides 5 fades 1 drops 4 retries 0 revisit true cam_out 0 bright 0 map 2/1 look 179 walls 16 dash 20 double 49 done true`。
- 途中修掉的：自動試玩的「往下穿」只按一格時，`Input.action_press` 的「剛按下」下一格才讀得到，那時下已經放開，變成普通的跳
  （改成按住 3 格；玩家手按不受影響）；房間頂端看下方被邊界吃掉（改成看上看下加在夾好邊界的位置上，並加測試）。

## 四、截圖（`/mnt/project-files/qianye/screens/sprint4-rooms/`）

| 檔名 | 內容 |
|---|---|
| `rooms-fx_room_gb_entry.jpg` … `rooms-fx_room_gb_cellar.jpg` | 五間房各一張（進房 50 格後） |
| `rooms-fx_room_slide.jpg` | 入口 → 大廳滑動換房中 |
| `rooms-fx_room_fade.jpg` | 屋頂掉進地窖，淡出淡入最暗的那段（只變暗） |
| `rooms-fx_room_look_down.jpg` | 地窖棧板上按住下看下方 |
| `rooms-fx_map_graybox.jpg` | 地圖畫面（灰盒 5 間，目前在大廳） |
| `rooms-fx_map_hover.jpg` | 滑鼠指到豎井 |
| `rooms-fx_map_night1.jpg` | 第一夜包成一列房間的地圖（去過 3 間） |
| `rooms-montage.jpg` | 全部縮圖 |

## 五、要請美術部畫的圖（地圖畫面目前借用 `slot.png`、`panels/star_charm.png`、暫停選單底圖）

建議放 `assets/ui/map/`：

| 建議檔名 | 用途 | 建議規格 |
|---|---|---|
| `map_paper.png` | 地圖底紙（舊羊皮紙／星圖感，可九宮格拉伸） | 1000×420 以上，四角 48 px 可固定 |
| `map_room_frame.png` | 房間外框（九宮格），取代目前借用的技能格 `slot.png` | 128×128，角 32 px，中間透明 |
| `map_room_fill.png` | 去過的房間底色（淡墨染，可染色） | 64×64 可平鋪 |
| `map_room_fill_current.png` | 目前所在房間的底色 | 64×64 |
| `map_marker_player.png` | 「你在這裡」白貓頭標記 | 48×48，透明底 |
| `map_icon_lamp.png` | 燈臺（存檔點） | 32×32 |
| `map_icon_exit.png` | 出口（通往別區） | 32×32 |
| `map_icon_lock.png` | 鎖住的出口（需要能力） | 32×32 |
| `map_icon_boss.png` | 頭目場 | 32×32 |
| `map_door_h.png`、`map_door_v.png` | 房間之間的通道（橫、直） | 24×12、12×24 |

地形另外需要：豎井、地窖這類**室內**房間的背景（目前借夜空遠景 `far/night3.jpg`、`far/night5.jpg` 壓暗），
建議 `assets/environment/interior/shaft.jpg`、`cellar.jpg`（1920×1080，暗、不要有亮點），以及直立的牆面石塊
（目前用 `stone_mid` 橫向石塊一列列疊成牆）。

## 六、還沒做

- 設計部 v2 城市地圖還沒寫完，**還沒有真正的城市房間資料**；七夜還是一列房間（legacy 鏡頭）。
  v2 一來，照第一節的格式寫 `data/rooms/n<夜>.json` 就會取代相容層，但七夜的敵人、NPC、燈臺、頭目、地形機關
  （流沙、水池、裂牆、墨鉤、荊棘）目前還在 `data/nights/*.json` 的一維座標裡，要搬進房間要另外做。
- 跨區域（城市不同區）切換、門（`kind: door`）、地圖上的燈臺／出口／鎖圖示：格式有了，畫面還沒畫（等美術圖）。
- 背景層的垂直視差先固定 0（`scroll` 的 y 有讀但目前不讓背景上下動，避免豎井裡露出空白）；美術給室內背景後再開。
- 地圖畫面的手把操作只有開關和方向鍵平移，還不能用手把縮放。
- 灰盒房只在 `rooms.tscn` 裡，沒有接進標題、存檔流程。
