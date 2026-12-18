"""選單截圖（title_screen.gd --menu-shot=title、main.gd --pause-check 存的 menu_*.png）原尺寸用 base64 印在記錄裡。
另外每一張的右上（x 1080–1280、y 0–120）放大兩倍另印一張 gear，檢查 HUD 設定按鈕。"""
import base64
import io
import sys
from pathlib import Path

from PIL import Image

folder = Path(sys.argv[1])
prefix = sys.argv[2] if len(sys.argv) > 2 else "menu-"
shots = sorted(folder.glob("menu_*.png"))
print(f"MENU_SHOTS_FOUND {len(shots)} {[p.stem for p in shots]}")
for path in shots:
    img = Image.open(path).convert("RGB")
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=82)
    name = prefix + path.stem
    print(f"SHOT_BEGIN {name}")
    print(base64.b64encode(buf.getvalue()).decode())
    print(f"SHOT_END {name}")
