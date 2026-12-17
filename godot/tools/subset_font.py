"""把遊戲用到的字從文泉驛正黑切出來，產生 assets/fonts/ui-font.ttf。
新增中文字串（程式或 data/*.json）後重跑：python3 godot/tools/subset_font.py <wqy-zenhei.ttc 路徑>
需要 fonttools（pip install fonttools）。"""
import glob
import os
import subprocess
import sys

root = os.path.join(os.path.dirname(__file__), "..")
source = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"
chars = set(chr(c) for c in range(0x20, 0x7F)) | set("　・「」《》（）…，。：！？、")
sources = glob.glob(os.path.join(root, "**", "*.gd"), recursive=True)
sources += glob.glob(os.path.join(root, "data", "**", "*.json"), recursive=True)
for path in sources:
    with open(path, encoding="utf-8") as f:
        chars |= set(f.read())
chars = {c for c in chars if ord(c) >= 0x20}
text_file = os.path.join(root, "build", "chars.txt")
os.makedirs(os.path.dirname(text_file), exist_ok=True)
with open(text_file, "w", encoding="utf-8") as f:
    f.write("".join(sorted(chars)))
subprocess.run([
    sys.executable, "-m", "fontTools.subset", source, "--font-number=0",
    f"--text-file={text_file}", f"--output-file={os.path.join(root, 'assets', 'fonts', 'ui-font.ttf')}",
    "--layout-features=*", "--no-hinting",
], check=True)
print(f"{len(chars)} 個字")
