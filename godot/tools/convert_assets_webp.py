"""把遊戲素材（PNG／JPG）轉成 WebP，縮小網頁版下載量（選用工具，正式流程用 project.godot 的 importer_defaults）。
用法：python3 godot/tools/convert_assets_webp.py [--apply] [--force]
沒有 --apply 時只列出預計轉換的檔案與大小，不動任何檔案。
--apply 會寫出 <檔名>.webp，並把原圖搬到 art/source/godot_assets/（保留原稿，不刪除），
遊戲改用 .webp 的路徑要另外改；舊的 .png.import 會移除（原圖搬走後它已失效）。
品質分級：環境與特效 q85；角色、UI、頭目、敵人、頭像、村民 q90；白貓骨架圖（測試會逐像素取樣）用無損。
需要 Pillow（支援 WebP）。"""
import argparse
import io
import shutil
from pathlib import Path
from typing import Optional

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
ASSETS_DIR = REPO_ROOT / "godot" / "assets"
SOURCE_DIR = REPO_ROOT / "art" / "source" / "godot_assets"
LOSSY_QUALITY = {
    "environment": 85,
    "fx": 85,
    "characters": 90,
    "ui": 90,
    "bosses": 90,
    "enemies": 90,
    "npc": 90,
    "portraits": 90,
}
LOSSLESS_DIRS = {"characters"}
ALPHA_QUALITY = 95
SOURCE_SUFFIXES = {".png", ".jpg", ".jpeg"}


def settings_for(path: Path):
    rel = path.relative_to(ASSETS_DIR)
    folder = rel.parts[0] if len(rel.parts) > 1 else ""
    return LOSSY_QUALITY.get(folder, 85), folder in LOSSLESS_DIRS


def archive_path(src: Path) -> Path:
    return SOURCE_DIR / src.relative_to(ASSETS_DIR)


def encode_webp(path: Path, quality: int, lossless: bool) -> bytes:
    image = Image.open(path)
    image.load()
    has_alpha = image.mode in ("RGBA", "LA") or "transparency" in image.info
    if has_alpha:
        image = image.convert("RGBA")
    else:
        image = image.convert("RGB")
    buffer = io.BytesIO()
    if lossless:
        image.save(buffer, "WEBP", lossless=True, method=6)
    else:
        options = {"quality": quality, "method": 6}
        if has_alpha:
            options["alpha_quality"] = ALPHA_QUALITY
        image.save(buffer, "WEBP", **options)
    return buffer.getvalue()


def convert(apply: bool, force: bool, quality_override: Optional[int], lossless_override: Optional[bool]) -> int:
    sources = sorted(p for p in ASSETS_DIR.rglob("*") if p.suffix.lower() in SOURCE_SUFFIXES)
    total_before = total_after = 0
    converted = 0
    for src in sources:
        dst = src.with_suffix(".webp")
        if dst.exists() and not force and dst.stat().st_mtime >= src.stat().st_mtime:
            continue
        quality, lossless = settings_for(src)
        if quality_override is not None:
            quality = quality_override
        if lossless_override is not None:
            lossless = lossless_override
        data = encode_webp(src, quality, lossless)
        before = src.stat().st_size
        total_before += before
        total_after += len(data)
        converted += 1
        mode = "lossless" if lossless else "q%d" % quality
        print("%-58s %7d -> %7d  %s" % (src.relative_to(ASSETS_DIR), before, len(data), mode))
        if apply:
            dst.write_bytes(data)
            archive = archive_path(src)
            archive.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(src), str(archive))
            import_file = src.with_name(src.name + ".import")
            if import_file.exists():
                import_file.unlink()
    print("total: %d files, %.2f MB -> %.2f MB (%.0f%% smaller)" % (
        converted, total_before / 1048576, total_after / 1048576,
        100.0 * (1.0 - total_after / max(total_before, 1)),
    ))
    if not apply:
        print("dry run; pass --apply to write .webp files and archive the originals under art/source/godot_assets/")
    return converted


def main() -> None:
    parser = argparse.ArgumentParser(description="Convert Godot source art to WebP while keeping the originals.")
    parser.add_argument("--apply", action="store_true", help="write .webp files and archive the originals under art/source/godot_assets/")
    parser.add_argument("--force", action="store_true", help="re-encode even if a newer .webp exists")
    parser.add_argument("--quality", type=int, help="override lossy quality for every folder")
    parser.add_argument("--lossless", action="store_true", help="force lossless WebP for every file")
    args = parser.parse_args()
    convert(args.apply, args.force, args.quality, True if args.lossless else None)


if __name__ == "__main__":
    main()
