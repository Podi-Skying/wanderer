# 交接單：地圖檢查器（地圖手法模組 1）

來源：空洞騎士與 ENDER LILIES 地圖手法分析（Claude Doc：https://claude.ai/artifact/7sujeqscq2P9zyAwqhC9cV 、https://claude.ai/artifact/T8ZagPb2xAh9ZnmH6mGAR9）。

## 做了什麼

`godot/tests/run_tests.gd` 新增 `_test_city_map_checker`，只加測試，沒動遊戲資料：

- 出口沒有對面回來的出口，就一定要標單向（kind 以 `one_way` 開頭）。
- 每間房到最近燈臺不超過 2 間（照出口連線算，不管能力條件）。目前水道 G08、G10、G18 是 3 間，已列為已知例外；測試要求例外名單剛好等於這三間。

## 下一步

模組 2：水道加一座燈臺，加完之後把測試裡的例外名單改成空。

## 測試

本機 Godot 4.5.1：`run_tests.gd` 123 項全過。

## 技能更新

無（沒有新做法）。
