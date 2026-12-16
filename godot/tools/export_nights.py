"""把 Phaser 版的七夜資料轉成 godot/data/nights.json。

用法（在專案根目錄）：
  npx esbuild godot/tools/export_nights.ts --bundle --platform=node --outfile=/tmp/nights.cjs
  node /tmp/nights.cjs | python3 godot/tools/export_nights.py > godot/data/nights.json
"""
import json
import re
import sys



def snake(name: str) -> str:
    return re.sub(r"(?<!^)(?=[A-Z])", "_", name).lower()


def convert(value, key=""):
    if isinstance(value, dict):
        return {snake(k): convert(v, snake(k)) for k, v in value.items()}
    if isinstance(value, list):
        return [convert(v, key) for v in value]
    if isinstance(value, str) and key in ("patterns", "big_moves"):
        return snake(value)
    return value


nights = convert(json.load(sys.stdin))
json.dump(nights, sys.stdout, ensure_ascii=False, indent=1)
sys.stdout.write("\n")
