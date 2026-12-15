"""Create the Blender VSE opening cinematic for Thousand Nights Wanderer.

Run from the repository root:
    blender --background --python-exit-code 1 --python art/blender/create_opening_sequence.py
"""
from pathlib import Path
import bpy
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[2]
BLEND_PATH = ROOT / "art" / "blender" / "thousand-nights-opening.blend"
VIDEO_PATH = ROOT / "public" / "assets" / "opening-cinematic.mp4"
RENDER_DIR = ROOT / "art" / "blender" / "opening-render"
ASSET = ROOT / "public" / "assets"
FPS = 24
DURATION = 15 * FPS

def image_strip(name, filepath, channel, start, length, scale, offset_x=0, offset_y=0, tint=None):
    strip = bpy.context.scene.sequence_editor.strips.new_image(
        name=name,
        filepath=str(filepath),
        channel=channel,
        frame_start=start,
    )
    strip.frame_final_duration = length
    strip.blend_type = "ALPHA_OVER"
    strip.transform.scale_x = scale
    strip.transform.scale_y = scale
    strip.transform.offset_x = offset_x
    strip.transform.offset_y = offset_y
    if tint:
        strip.color_multiply = sum(tint) / len(tint)
    return strip

def fade(strip, start, end, fade_in=12, fade_out=12, peak=1.0):
    strip.blend_alpha = 0.0
    strip.keyframe_insert(data_path="blend_alpha", frame=start)
    strip.blend_alpha = peak
    strip.keyframe_insert(data_path="blend_alpha", frame=min(end, start + fade_in))
    strip.keyframe_insert(data_path="blend_alpha", frame=max(start + fade_in, end - fade_out))
    strip.blend_alpha = 0.0
    strip.keyframe_insert(data_path="blend_alpha", frame=end)

def text_strip(name, value, start, end, font, size, color, y, fade_frames=12):
    strip = bpy.context.scene.sequence_editor.strips.new_effect(
        name=name,
        type="TEXT",
        channel=8,
        frame_start=start,
        length=end - start,
    )
    strip.text = value
    strip.font = font
    strip.font_size = size
    strip.alignment_x = "CENTER"
    strip.location = (0.5, y)
    strip.color = color
    strip.use_shadow = True
    strip.shadow_color = (0.015, 0.018, 0.026, 0.85)
    strip.shadow_blur = 5.0
    strip.shadow_offset = 3.0
    fade(strip, start, end, fade_frames, fade_frames)
    return strip

def main():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = DURATION
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.image_settings.quality = 92
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    scene.render.use_sequencer = True
    scene.render.use_compositing = False
    scene.render.filepath = str(RENDER_DIR / "opening_")
    scene.render.image_settings.color_depth = "8"

    if scene.sequence_editor:
        scene.sequence_editor_clear()
    editor = scene.sequence_editor_create()
    strips = editor.strips

    forest = strips.new_image(
        name="01 | Moonlit forest",
        filepath=str(ASSET / "forest-passage.png"),
        channel=1,
        frame_start=1,
    )
    forest.frame_final_duration = DURATION
    forest.transform.scale_x = 1.0
    forest.transform.scale_y = 1.0

    shade = strips.new_effect(
        name="02 | Night veil",
        type="COLOR",
        channel=2,
        frame_start=1,
        length=DURATION,
    )
    shade.color = (0.015, 0.025, 0.04)
    shade.blend_type = "ALPHA_OVER"
    shade.blend_alpha = 0.36

    font_path = Path("/System/Library/Fonts/STHeiti Medium.ttc")
    font = bpy.data.fonts.load(str(font_path)) if font_path.exists() else bpy.data.fonts.get("Bfont")

    opening_line = text_strip(
        "03 | Opening line",
        "在忘卻之森，星火仍記得歸途。",
        18, 104, font, 43, (0.91, 0.84, 0.71, 1.0), 0.19, 16,
    )

    traveler = image_strip(
        "04 | The traveler arrives",
        ASSET / "characters" / "traveler.png",
        3, 52, 174, 0.54, -280, -50,
    )
    traveler.transform.offset_x = -390
    traveler.transform.keyframe_insert(data_path="offset_x", frame=52)
    traveler.transform.offset_x = -260
    traveler.transform.keyframe_insert(data_path="offset_x", frame=216)
    fade(traveler, 52, 226, 18, 16)

    arrival_line = text_strip(
        "05 | The lantern is carried",
        "提起燈火，穿越被遺忘的夜。",
        92, 182, font, 37, (0.92, 0.82, 0.64, 1.0), 0.16, 12,
    )

    goblin = image_strip(
        "06 | Goblin in the mist",
        ASSET / "characters" / "forest-goblin.png",
        4, 122, 94, 0.43, 320, -55,
        (0.24, 0.22, 0.3),
    )
    fade(goblin, 122, 216, 20, 18, 0.78)

    hound = image_strip(
        "07 | Hound in the mist",
        ASSET / "characters" / "mist-hound.png",
        5, 158, 96, 0.46, 300, -40,
        (0.25, 0.23, 0.34),
    )
    fade(hound, 158, 254, 16, 20, 0.82)

    guardian = image_strip(
        "08 | Ancient guardian",
        ASSET / "characters" / "ancient-guardian.png",
        6, 204, 112, 0.58, 310, -40,
        (0.28, 0.24, 0.32),
    )
    fade(guardian, 204, 316, 22, 22, 0.86)

    guardian_line = text_strip(
        "09 | The guardian wakes",
        "記憶深處，古老的守望者甦醒。",
        218, 282, font, 35, (0.91, 0.78, 0.67, 1.0), 0.17, 14,
    )

    title = text_strip(
        "10 | Thousand Nights Wanderer",
        "千夜旅人",
        276, DURATION, font, 112, (0.97, 0.87, 0.66, 1.0), 0.43, 20,
    )
    subtitle = text_strip(
        "11 | A lantern into the night",
        "一盞燈，照亮未完的夜",
        298, DURATION, font, 38, (0.89, 0.85, 0.77, 1.0), 0.31, 18,
    )

    scene.frame_set(1)
    VIDEO_PATH.parent.mkdir(parents=True, exist_ok=True)
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(RENDER_DIR / "opening_")
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))

    # Blender VSE renders the sequence; FFmpeg packages frames as MP4.
    bpy.ops.render.render(animation=True)
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        raise RuntimeError("FFmpeg is required to encode the Blender VSE frame sequence to MP4.")
    subprocess.run([
        ffmpeg, "-y", "-framerate", str(FPS),
        "-i", str(RENDER_DIR / "opening_%04d.jpg"),
        "-c:v", "libx264", "-preset", "medium", "-crf", "18",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        str(VIDEO_PATH),
    ], check=True)
    for frame in RENDER_DIR.glob("opening_*.jpg"):
        frame.unlink()
    RENDER_DIR.rmdir()
    print("Saved Blender VSE source:", BLEND_PATH)
    print("Rendered opening cinematic:", VIDEO_PATH)

if __name__ == "__main__":
    main()
