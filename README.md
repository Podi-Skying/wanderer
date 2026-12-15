# 千夜旅人

《千夜旅人》（Thousand Nights Wanderer）是一款以故事為題材的即時卡牌冒險原型。第一個可玩片段包含霧林序章、森林哥布林戰鬥、20 張起始牌組和手機橫向操作。

## 開發環境

- Phaser 3、TypeScript、Vite
- Vitest 戰鬥規則測試
- Node.js 22.12+（目前以 Node 26 開發）

```sh
npm install
npm run dev
```

開啟 Vite 顯示的本機網址。要用同一個 Wi-Fi 網路在手機測試，可執行 `npm run dev -- --host 0.0.0.0`，再用手機瀏覽器開啟終端機列出的區域網路網址。遊戲以橫向 16:9 操作；直向畫面會顯示旋轉提示。

## 檢查

```sh
npm run typecheck
npm run test
npm run build
npm run preview
```

## 操作

- 主選單：點擊「進入夜之書」，或按 Enter / Space。
- 戰鬥：點擊或觸碰手牌出牌。星火每秒回復 1 點，上限 10；每 4 秒自動抽一張牌，手牌上限 8 張。
- 森林哥布林：每 5 秒發動一次 10 點攻擊；畫面會顯示倒數與預計傷害。
- 樹皮護盾會先吸收攻擊。勝敗後可再次挑戰或返回序章。
- 切到背景時遊戲計時暫停，回到前景後繼續。

## 專案結構

```text
public/assets/forest-passage.png       森林背景插畫
src/game/scenes/                       主選單、載入與戰鬥場景
src/game/systems/combat.ts             即時戰鬥狀態與卡牌效果
src/game/systems/combat.test.ts        戰鬥規則單元測試
src/game/ui/draw.ts                    角色、燈籠與共用繪圖元件
```

## 原型範圍

目前以本機單場戰鬥驗證戰鬥核心。登入、雲端存檔、永久收藏、多場冒險、分支劇情、音效和正式角色插畫尚未接入；森林角色目前使用原創程序繪圖，背景使用手繪風格生成插畫。這些項目會在戰鬥體驗穩定後再擴充。
