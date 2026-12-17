// 把 Phaser 版的七夜資料印成 JSON，給 godot/tools/export_nights.py 轉成 Godot 用的格式。
import { NIGHTS } from '../../src/game/data/nights';
console.log(JSON.stringify(NIGHTS));
