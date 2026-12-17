# 程式部 Sprint 3 第三輪 B：Sprint 2 地形新圖接進遊戲

- 負責：程式部第二組（兼技術美術切圖）
- 分支：`claude/sprint3`（沒開 PR、沒合併 main）
- 依據：`docs/studio/handoffs/sprint2-art-prompts.md`、issue #25／#26／#27、美術總監驗收 `sprint3-art-round2.md` 第一部分
- 原圖：`/mnt/project-files/qianye/art/incoming/sprint2/01–14`
- 截圖：`/mnt/project-files/qianye/screens/sprint3-terrain/`

## 一、結果摘要

- 接進遊戲 12 張：01、02、03、04、05、06、07、08、09、11、12、14。
- 不接 2 張（驗收退件）：10 市集門、13 宮殿門。第四夜、第七夜照舊用原本的 `stone_gate`／`stone_gate_lit`。
- 去背、切圖都用 `godot/tools/cut_sprint2_terrain.py` 重跑得出來，演算法和 `godot/tools/key_background.py` 一樣：
  - 背景色取四邊中位數；
  - 從邊緣和大片平坦區（面積 ≥ 100 px，墨鉤 120 px）長出背景；
  - 14–34 之間用軟邊；
  - 最後反混色，去掉灰邊。
  - 半透明的陰影和粒子用「最小 alpha 反混色」。
- 每張圖都照碰撞框縮放，縮放不超過 1 倍（不放大）。
- 門的關、開兩張同尺寸、同錨點，開門是交叉淡入。

重跑方法（在 `godot/` 底下）：

```
git checkout assets/environment/gate/gate.json assets/fx/fx.json
python3 tools/cut_sprint2_terrain.py /mnt/project-files/qianye/art/incoming/sprint2 .
```

## 二、每張圖用在哪裡、怎麼切、怎麼後製

| 原圖 | 驗收 | 遊戲裡的檔案 | 用在哪裡 | 切圖與後製 |
|---|---|---|---|---|
| 01 競技場石柱 | 通過 | `environment/gate/arena_pillar.png`（444×1405） | 七夜的頭目競技場左右牆（`lock_arena`） | 去背，最小面積降到 100，藤蔓縫隙裡的灰也去掉。錨點 `base_center`，石座右緣 `inner_edge_x` 對齊競技場邊界。縮放 0.58 → 0.33（高度對齊牆高）。 |
| 02 落石陰影 | 通過 | `fx/rock_shadow_1..3.png` | 頭目落石預備：陰影由小到大換三格、越來越濃；落下中用最大那格 | 三格分別切 x 100–360／490–830／925–1460、y 430–610，用最小 alpha 反混色（雜訊門檻 0.05）。最大 alpha 依序 0.35、0.63、0.63。遊戲裡壓扁成地上的橢圓（高 × 0.75），疊兩層（見第五節）。取代原本加在相加層的 `ground_warn` 落點預警。 |
| 03 裂牆 | 後製 | `environment/mechanisms/crack_wall_tall.png`（328×1444） | 第四到第七夜可打碎的石牆（`breakable`） | 依驗收把發光的裂縫壓暗：遮罩取 R−B>70 且亮度>170，膨脹後模糊；遮罩內彩度 × 0.8、亮度 × 0.75。原本最亮的 (255,220,148) 變成約 (191,185,148)。等高對齊碰撞框，牆身置中。 |
| 04 蓮花石台 | 後製 | `mechanisms/lotus_block_tall.png`（698×1051） | 第五到第七夜不可打碎的石台 | 依驗收裁掉底下的倒影（y ≥ 1206 的 alpha 歸零）。等高對齊，寬度多留 8 px；拉伸超過 7% 時改裁底邊或側邊，不硬拉。 |
| 05 墨鉤 | 通過 | `mechanisms/hook_ring.png`、`hook_chain.png`、`hook_tip.png` | 第七夜的擺盪鉤 | 拆成三段：吊環（含飄帶）、可接續的鏈節（224 px 一節，上下不留透明邊）、鉤尖。縮放 0.34。鏈節數依可用高度算，鉤尖底端離地至少 16 px。畫的順序：鏈 → 鉤尖 → 吊環。 |
| 06 墨池 | 後製 | `mechanisms/ink_pool.png`（1356×428） | 第六、七夜的水池 | 依驗收把水面縮短：剪掉 x 840–1240（400 px），接縫落在地磚縫上，40 px 交叉淡化。石頭部分乘 (0.72, 0.74, 0.78) 壓暗。左右岸各留 112 px，再加 30 px 羽化，避開第六夜的燈和第七夜的敵人。水寬對齊池寬，水面在 G+18。 |
| 07 地形粒子 | 後製 | `fx/terrain_sand_1..3.png`、`fx/terrain_ripple_1..3.png` | 流沙上的沙粒（縮放 0.14，週期 1.9 秒）、墨池的水紋（縮放 0.2，週期 2.6 秒） | 512 格切，用最小 alpha 反混色（雜訊門檻 0.06）。依驗收把水紋改成墨色：乘 (0.55, 0.68, 0.75)，對比 +15%；第三格 alpha × 0.7。 |
| 08 沙漠門 | 通過 | `environment/gate/gate_desert.png`／`_lit.png`（767×802） | 第二夜的終點門 | 關、開兩格用同一個外框裁，所以尺寸、`base_center`、`door_seam_x` 都一樣（對位位移 0,0）。縮放 0.608，讓門的圖案高約 458 px，和原本石門一樣。著色 (0.36, 0.35, 0.36)。 |
| 09 沙門 | 通過 | `gate_sandgate.png`／`_lit.png`（786×830） | 第三夜 | 做法同 08。縮放 0.586，著色 (0.36, 0.34, 0.38)。 |
| 10 市集門 | 退件 | — | 不接；第四夜照舊用 `stone_gate` | — |
| 11 井門 | 通過 | `gate_well.png`／`_lit.png`（726×855） | 第五夜 | 做法同 08，井上橫樑附近的縫隙也去背。縮放 0.569，著色 (0.46, 0.48, 0.54)。 |
| 12 書庫門 | 通過 | `gate_library.png`／`_lit.png`（739×825） | 第六夜 | 做法同 08。縮放 0.59，著色 (0.48, 0.48, 0.52)。 |
| 13 宮殿門 | 退件 | — | 不接；第七夜照舊用 `stone_gate` | — |
| 14 流沙 | 後製 | `mechanisms/quicksand_wide.png`（1532×212） | 第二、三、四、七夜的流沙區 | 依驗收拿掉兩顆大石頭：用旁邊的沙蓋過去（左邊取 +170 px、右邊取 −150 px 的沙，橢圓羽化）。彩度 × 0.75、亮度 × 0.78。沙帶高至少 52 px，寬度蓋滿流沙區（左右各多 30 px）。底色 `QUICKSAND_TINT`，深處 `QUICKSAND_DEEP_TINT`。 |

舊圖 `mechanisms/crack_wall.png`、`hook.png`、`lotus_block.png`、`pool.png`、`quicksand.png` 已用新圖取代並刪除。`mechanisms/mechanisms.json` 記錄每張新圖的錨點。

## 三、改了哪些檔

- `godot/tools/cut_sprint2_terrain.py`（新）：切圖與後製腳本，可重跑。
- `godot/assets/`：
  - 新圖和 `.import`：開 mipmap，照 `stone_gate.png.import` 複製。
  - `gate.json`、`fx.json`、`mechanisms.json`。
- `godot/scripts/level/night_level.gd`：
  - 每夜的門 `GATE_ART`，以及 `gate_key`、`gate_scale`、`gate_tint`；
  - 石柱縮放；
  - 墨池、墨鉤、流沙、石牆、石台的版面計算（`pool_layout`、`hook_layout`、`quicksand_layout`、`block_layout`）和畫法；
  - 拿掉剩下的 `draw_rect`／`draw_line` 幾何。
- `godot/scripts/boss/stone_gate.gd`：
  - 落石陰影改用新圖（`_draw_rock_shadow`、`rock_shadow_key`、`rock_shadow_alpha`）；
  - 拿掉相加層上的落石 `ground_warn`。
- `godot/scripts/main.gd`：只加了截圖用的「地形巡禮」`--terrain-tour`（`_tour_stops`、`_terrain_tour`、`_terrain_tour_shot`）。死亡、重生段落沒動。
- `godot/tests/run_tests.gd`：
  - 新圖都要載得到、有 mipmap、尺寸和 json 一致；
  - 新增 `_check_sprint2_terrain()`；
  - 井門比較窄，門寬下限 400 → 340。
- `.github/workflows/godot.yml`：截圖步驟後面加七夜的地形巡禮（`tour1..7`，檔名前綴 `t1-`…`t7-`）。

## 四、測試

`_check_sprint2_terrain()` 檢查以下各項：

- 石牆、石台：
  - 不放大；
  - 拉伸 ≤ 7%；
  - 上下對齊碰撞框；
  - 取圖範圍在圖內；
  - 裂牆牆身寬度、置中。
- 墨池：
  - 水面、池底對齊；
  - 深度約 160 ±20；
  - 岸邊離燈（±70）、荊棘、石台至少 40 px。
- 墨鉤：鉤尖底端 ≤ G−16，總長 ≥ 120。
- 流沙：不放大，沙帶 ≥ 52 px，圖蓋滿流沙區。
- 門：
  - 每夜用的門正確（第四、七夜是 `stone_gate`）；
  - 關、開同尺寸、同錨點；
  - 圖案高約 458 ±6；
  - 著色亮度 ≤ 0.5，避免亮光疊得過曝。
- 落石陰影：
  - 三格由小到大；
  - 不透明度 ≥ 0.5；
  - 疊兩層後最大那格中心 ≥ 0.8。
- `night_level.gd`、`stone_gate.gd` 裡不能再有 `draw_rect`／`draw_line`／`draw_circle`／`draw_polygon`／`draw_colored_polygon`。

測試都是 SceneTree 腳本，沒有 `add_child`。

## 五、CI

| run | commit | 結果 |
|---|---|---|
| 50072231610 | 5ab2e36 | 失敗 1 項：第五夜井門圖案寬約 386，低於舊的 400 下限 → 改 340 |
| 50072483519 | a383b0e | 成功：通過 70 項、失敗 0 項；第一夜和讀檔接結尾 SMOKE_OK finished true；第二到第七夜 SMOKE_OK finished true；七夜巡禮都 SMOKE_OK；沒有 SCRIPT ERROR |
| 50075680807 | 013cd82 | 邏輯測試通過 75 項、失敗 0 項（含落石陰影新檢查）；之後卡在第一組新加的 `--force-death` 死亡檢查（DEATH_TRACE bad），後面的步驟沒跑 |
| 50076493365 | a60511a（含 013cd82 和第一組的死亡修正） | 成功：通過 75 項、失敗 0 項；第一夜、讀檔接結尾 finished true；死亡檢查 DEATH_TRACE ok；七夜巡禮截圖全部出來，沒有 SCRIPT ERROR。第二、三、五、六、七夜 SMOKE_OK finished true；**第四夜 SMOKE_OK 但 finished false**（倒下 4 次、停在 x 3704、頭目還在沉睡，見下方） |

落石陰影修正（013cd82）：50072483519 的截圖裡看不到陰影。量灰階後發現陰影其實有畫，只是單層 0.35–0.63 在暗色地面上只差 10–16 灰階。修正是把中心放到地面線上、壓扁成橢圓、疊兩層。

## 六、截圖確認

截圖已存到 `/mnt/project-files/qianye/screens/sprint3-terrain/`，檔名 `tN-fx_t_<站>.jpg`，N 是第幾夜。

| 夜 | 看到的新圖 |
|---|---|
| 第一夜 | 競技場石柱、落石陰影；門照舊 |
| 第二夜 | 沙漠門（關、開）、流沙、石柱、落石陰影 |
| 第三夜 | 沙門（關、開）、流沙、石柱、落石陰影 |
| 第四夜 | 裂牆、流沙、石柱、落石陰影；門照舊（市集門退件） |
| 第五夜 | 井門（關、開）、裂牆、蓮花石台、石柱、落石陰影 |
| 第六夜 | 書庫門（關、開）、裂牆、蓮花石台、墨池加水紋、石柱、落石陰影 |
| 第七夜 | 墨鉤、墨池、流沙、裂牆、蓮花石台、石柱、落石陰影；門照舊（宮殿門退件） |

`rock_shadow_compare_7nights.jpg`：七夜落石預備的地面截圖，左欄是 15%（最小那格），右欄是 85%（最大那格）。修正後右欄每一夜都看得到地上的暗色橢圓。左欄的第一格很淡，這是原圖本身的淡度。

第四夜沒走完（50076493365）：
- 本輪我在第四夜動的是裂牆和流沙的圖。這兩處在 50072483519（a383b0e）時第四夜還是 finished true、只倒下 1 次。
- 之後我只改了落石陰影的畫法，不影響遊戲判定。
- 這次倒下 4 次，應和第一組新加的死亡、重生、受傷有關。這部分我沒動，交給第一組確認。

請美術總監看的地方：

1. 新門開門時的光比原本石門暗：著色 0.36–0.48 把 `_lit` 那張的光也壓下去了，第二、三夜最明顯。要調亮請改 `gate.json` 的 `tint`。測試限制亮度 ≤ 0.5，要放寬請說。
2. 墨池的水紋很淡，縮放 0.2，幾乎看不出來。
3. 落石陰影第一格的最大 alpha 只有 0.35，原圖就淡；疊兩層後約 0.58。
4. 打頭目時鏡頭左邊界鎖在 `ARENA_LEFT`（原本就這樣），所以戰鬥中左邊的石柱大多在畫面外。巡禮截圖是站在競技場外拍的。
5. 鏈節圖已輸出（`hook_chain.png`），但「墨線牽引」那條線還沒畫。

請設計部看的地方：

- 第七夜池子左岸的圖（約 x 2811 起）和 x 2640–2860 巡邏的小怪重疊。測試刻意不把敵人算進 40 px 間距。要嘛移小怪，要嘛再裁窄岸邊。

## 七、還沒換掉的程式幾何

| 位置 | 內容 | 說明 |
|---|---|---|
| `scripts/level/npc.gd` | `draw_colored_polygon`／`draw_circle` 的剪影 | 只有村民沒有圖時才畫的備用剪影 |
| `scripts/level/npc.gd` | 頭上的「…」`draw_string` | 文字，不是圖 |
| `scripts/main.gd` | 天空的 `ColorRect`（純色天空底） | 在遠景圖後面 |
| 燈光 | `LightTexture` 的放射漸層 | 程式產生，給 PointLight2D 用 |

`night_level.gd`、`stone_gate.gd` 已經沒有 `draw_rect`／`draw_line`／`draw_circle`／`draw_polygon`，測試會擋。
