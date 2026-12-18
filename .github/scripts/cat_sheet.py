"""白貓動作截圖（godot/tools/cat_pose_sheet.gd 存的 cat_*.png）拼成幾張，用 base64 印在記錄裡。
cat_NN_*.png 是部件圖原始像素（1:1），每 6 張拼一張；cat_game.png 是遊戲大小，另外印一張放大 2 倍（只是給人看，最近鄰）。"""
import base64
import io
import sys
from pathlib import Path

from PIL import Image

folder = Path(sys.argv[1])
prefix = sys.argv[2] if len(sys.argv) > 2 else "cat-"
poses = sorted(folder.glob("cat_[0-9][0-9]_*.png"))
outputs = []
per = 6
for s in range(0, len(poses), per):
    group = [Image.open(p).convert("RGB") for p in poses[s:s + per]]
    w, h = group[0].size
    sheet = Image.new("RGB", (w * 3, h * ((len(group) + 2) // 3)), (60, 60, 60))
    for i, im in enumerate(group):
        sheet.paste(im, ((i % 3) * w, (i // 3) * h))
    outputs.append((f"poses{s // per + 1}", sheet))
game = folder / "cat_game.png"
if game.exists():
    g = Image.open(game).convert("RGB")
    outputs.append(("game_x2", g.resize((g.width * 2, g.height * 2), Image.NEAREST)))
print(f"CAT_SHEET {len(poses)} poses")
for name, img in outputs:
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=80)
    print(f"SHOT_BEGIN {prefix}{name}")
    print(base64.b64encode(buf.getvalue()).decode())
    print(f"SHOT_END {prefix}{name}")
