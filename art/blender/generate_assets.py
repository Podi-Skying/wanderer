"""Build the first Blender-authored character pack for Thousand Nights Wanderer.

Run from the repository root with:
    blender --background --python art/blender/generate_assets.py

The saved .blend is the editable source. Transparent PNGs are the Phaser-ready
2.5D exports; game rules and input remain in Phaser.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[2]
BLEND_PATH = ROOT / "art" / "blender" / "thousand-nights-characters.blend"
EXPORT_DIR = ROOT / "public" / "assets" / "characters"
EXPORT_DIR.mkdir(parents=True, exist_ok=True)


def srgb_channel(value: int) -> float:
    channel = value / 255
    return channel / 12.92 if channel < 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def color(hex_value: str, alpha: float = 1.0):
    value = hex_value.lstrip("#")
    return tuple(srgb_channel(int(value[index:index + 2], 16)) for index in (0, 2, 4)) + (alpha,)


def material(name: str, hex_value: str, roughness: float = 0.72, metallic: float = 0.0, emission: float = 0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = color(hex_value)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    if shader is None:
        nodes.clear()
        shader = nodes.new(type="ShaderNodeBsdfPrincipled")
        output = nodes.new(type="ShaderNodeOutputMaterial")
        mat.node_tree.links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    shader.inputs["Base Color"].default_value = color(hex_value)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    if emission > 0:
        emission_color = shader.inputs.get("Emission Color") or shader.inputs.get("Emission")
        if emission_color:
            emission_color.default_value = color(hex_value)
        strength = shader.inputs.get("Emission Strength")
        if strength:
            strength.default_value = emission
    return mat


def set_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


def ico(name, location, scale, mat, subdivisions=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    return set_material(obj, mat)


def uv_sphere(name, location, scale, mat, segments=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    return set_material(obj, mat)


def cone(name, location, radius_bottom, radius_top, depth, mat, vertices=10, rotation=None):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius_bottom,
        radius2=radius_top,
        depth=depth,
        location=location,
        rotation=rotation or (0, 0, 0),
    )
    obj = bpy.context.object
    obj.name = name
    return set_material(obj, mat)


def cylinder_between(name, start, end, radius, mat, vertices=10, radius_end=None):
    start_v, end_v = Vector(start), Vector(end)
    vector = end_v - start_v
    midpoint = (start_v + end_v) / 2
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius,
        radius2=radius if radius_end is None else radius_end,
        depth=vector.length,
        location=midpoint,
    )
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = vector.to_track_quat("Z", "Y").to_euler()
    return set_material(obj, mat)


def torus(name, location, major_radius, minor_radius, mat, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=24,
        minor_segments=8,
        major_radius=major_radius,
        minor_radius=minor_radius,
        location=location,
        rotation=rotation,
    )
    obj = bpy.context.object
    obj.name = name
    return set_material(obj, mat)


def build_traveler(mats):
    start = set(bpy.context.scene.objects)
    cone("Traveler | midnight cloak", (0, 0, 0.74), 0.58, 0.18, 1.38, mats["cloak"], 9)
    cone("Traveler | lower hem", (0, 0, 0.16), 0.60, 0.57, 0.18, mats["cloak_edge"], 9)
    uv_sphere("Traveler | shoulder mantle", (0, 0.04, 1.23), (0.54, 0.4, 0.28), mats["cloak_edge"], 16, 10)
    torus("Traveler | brass belt", (0, -0.005, 0.86), 0.38, 0.04, mats["brass"])
    uv_sphere("Traveler | hood", (0, 0.04, 1.72), (0.39, 0.35, 0.45), mats["hood"], 16, 10)
    uv_sphere("Traveler | face", (0, -0.255, 1.65), (0.235, 0.105, 0.255), mats["skin"], 16, 10)
    cone("Traveler | hood peak", (0, 0.005, 2.02), 0.31, 0.015, 0.38, mats["hood"], 9)
    uv_sphere("Traveler | eye left", (-0.085, -0.354, 1.69), (0.023, 0.012, 0.024), mats["eye"], 12, 8)
    uv_sphere("Traveler | eye right", (0.085, -0.354, 1.69), (0.023, 0.012, 0.024), mats["eye"], 12, 8)
    cylinder_between("Traveler | lantern arm", (0.28, -0.02, 1.14), (0.58, -0.12, 0.91), 0.075, mats["cloak_edge"], 8, 0.05)
    uv_sphere("Traveler | hand", (0.58, -0.12, 0.91), (0.085, 0.075, 0.085), mats["skin"], 12, 8)
    cylinder_between("Lantern | handle", (0.63, -0.19, 0.88), (0.63, -0.19, 1.05), 0.014, mats["brass"], 8)
    uv_sphere("Lantern | amber glass", (0.63, -0.19, 0.77), (0.105, 0.09, 0.15), mats["lantern_glow"], 12, 8)
    torus("Lantern | top ring", (0.63, -0.19, 0.9), 0.085, 0.017, mats["brass"])
    torus("Lantern | base ring", (0.63, -0.19, 0.64), 0.09, 0.018, mats["brass"])
    cylinder_between("Traveler | left boot", (-0.22, -0.08, 0.08), (-0.26, -0.23, 0.08), 0.105, mats["boot"], 8)
    cylinder_between("Traveler | right boot", (0.22, -0.08, 0.08), (0.26, -0.23, 0.08), 0.105, mats["boot"], 8)
    return [obj for obj in set(bpy.context.scene.objects) - start if obj.type == "MESH"]


def build_goblin(mats):
    start = set(bpy.context.scene.objects)
    uv_sphere("Goblin | body", (0, 0.03, 0.82), (0.43, 0.35, 0.58), mats["goblin_body"], 12, 8)
    uv_sphere("Goblin | head", (0, -0.02, 1.53), (0.52, 0.4, 0.47), mats["goblin_skin"], 12, 8)
    cone("Goblin | ear left", (-0.57, -0.015, 1.53), 0.22, 0.015, 0.72, mats["goblin_skin"], 7, (0, -math.radians(48), 0))
    cone("Goblin | ear right", (0.57, -0.015, 1.53), 0.22, 0.015, 0.72, mats["goblin_skin"], 7, (0, math.radians(48), 0))
    uv_sphere("Goblin | muzzle", (0, -0.37, 1.38), (0.22, 0.13, 0.16), mats["goblin_muzzle"], 12, 8)
    uv_sphere("Goblin | eye left", (-0.16, -0.371, 1.58), (0.075, 0.04, 0.09), mats["eye_glow"], 12, 8)
    uv_sphere("Goblin | eye right", (0.16, -0.371, 1.58), (0.075, 0.04, 0.09), mats["eye_glow"], 12, 8)
    uv_sphere("Goblin | pupil left", (-0.16, -0.409, 1.58), (0.02, 0.012, 0.042), mats["ink"], 10, 6)
    uv_sphere("Goblin | pupil right", (0.16, -0.409, 1.58), (0.02, 0.012, 0.042), mats["ink"], 10, 6)
    cylinder_between("Goblin | staff", (0.6, 0.02, 0.05), (0.72, 0.02, 2.08), 0.055, mats["wood"], 7, 0.035)
    ico("Goblin | staff ember", (0.72, 0.02, 2.13), (0.12, 0.12, 0.13), mats["lantern_glow"], 1)
    cylinder_between("Goblin | left leg", (-0.2, 0.02, 0.46), (-0.23, -0.02, 0.13), 0.12, mats["goblin_skin"], 7, 0.09)
    cylinder_between("Goblin | right leg", (0.2, 0.02, 0.46), (0.23, -0.02, 0.13), 0.12, mats["goblin_skin"], 7, 0.09)
    cylinder_between("Goblin | left arm", (-0.32, 0, 1.12), (-0.55, -0.04, 0.78), 0.12, mats["goblin_skin"], 7, 0.09)
    cylinder_between("Goblin | right arm", (0.32, 0, 1.12), (0.53, 0, 0.87), 0.12, mats["goblin_skin"], 7, 0.09)
    return [obj for obj in set(bpy.context.scene.objects) - start if obj.type == "MESH"]


def build_hound(mats):
    start = set(bpy.context.scene.objects)
    uv_sphere("Hound | body", (0, 0.05, 0.87), (0.78, 0.36, 0.45), mats["hound_coat"], 12, 8)
    uv_sphere("Hound | shoulders", (0.38, 0.01, 1.06), (0.43, 0.36, 0.51), mats["hound_coat"], 12, 8)
    uv_sphere("Hound | head", (0.73, -0.02, 1.43), (0.38, 0.34, 0.39), mats["hound_coat"], 12, 8)
    uv_sphere("Hound | snout", (0.99, -0.25, 1.32), (0.28, 0.24, 0.2), mats["hound_muzzle"], 12, 8)
    cone("Hound | ear left", (0.55, -0.01, 1.82), 0.15, 0.01, 0.54, mats["hound_coat"], 7, (0, math.radians(12), 0))
    cone("Hound | ear right", (0.89, 0.02, 1.84), 0.15, 0.01, 0.57, mats["hound_coat"], 7, (0, -math.radians(15), 0))
    uv_sphere("Hound | eye", (0.82, -0.327, 1.5), (0.06, 0.035, 0.06), mats["eye_glow"], 12, 8)
    ico("Hound | nose", (1.18, -0.37, 1.33), (0.085, 0.07, 0.07), mats["ink"], 1)
    for x, label in [(-0.48, "hind"), (0.42, "front")]:
        for side, suffix in [(-0.21, "near"), (0.2, "far")]:
            cylinder_between(f"Hound | {label} leg {suffix}", (x, side, 0.83), (x + 0.04, side, 0.12), 0.115, mats["hound_coat"], 7, 0.075)
    cylinder_between("Hound | tail", (-0.68, 0.04, 1.04), (-1.12, 0.04, 1.45), 0.12, mats["hound_coat"], 7, 0.04)
    return [obj for obj in set(bpy.context.scene.objects) - start if obj.type == "MESH"]


def build_guardian(mats):
    start = set(bpy.context.scene.objects)
    cone("Guardian | trunk", (0, 0.05, 1.1), 0.53, 0.31, 1.8, mats["bark"], 8)
    uv_sphere("Guardian | crown", (0, 0.08, 2.13), (0.57, 0.43, 0.5), mats["bark"], 10, 7)
    for x, z, angle in [(-0.3, 2.38, -0.6), (0.25, 2.44, 0.54), (-0.63, 2.12, -0.9), (0.6, 2.2, 0.9)]:
        cone("Guardian | branch", (x, 0.02, z), 0.16, 0.025, 0.78, mats["bark_light"], 7, (0, angle, 0))
    for x in [-0.56, 0.56]:
        cylinder_between("Guardian | arm", (x * 0.55, 0.01, 1.48), (x, -0.02, 0.71), 0.2, mats["bark"], 7, 0.12)
        ico("Guardian | knuckle", (x, -0.02, 0.71), (0.19, 0.16, 0.2), mats["bark_light"], 1)
    for x in [-0.28, 0.28]:
        uv_sphere("Guardian | burning eye", (x, -0.365, 2.12), (0.09, 0.04, 0.09), mats["eye_glow"], 12, 8)
    cone("Guardian | root left", (-0.46, -0.01, 0.22), 0.2, 0.035, 0.68, mats["bark"], 7, (0, -math.radians(65), 0))
    cone("Guardian | root right", (0.46, 0.01, 0.22), 0.2, 0.035, 0.68, mats["bark"], 7, (0, math.radians(65), 0))
    for x, z in [(-0.5, 2.55), (0.03, 2.75), (0.52, 2.58)]:
        ico("Guardian | leaf ember", (x, 0.04, z), (0.22, 0.2, 0.24), mats["leaf"], 1)
    return [obj for obj in set(bpy.context.scene.objects) - start if obj.type == "MESH"]


def make_materials():
    return {
        "cloak": material("Cloak | night teal", "#243a40"),
        "cloak_edge": material("Cloak | blue slate", "#426067"),
        "hood": material("Hood | deep ink", "#17262d"),
        "skin": material("Face | warm umber", "#bd8f66"),
        "brass": material("Lantern | antique brass", "#d5a452", 0.34, 0.62),
        "lantern_glow": material("Light | amber emission", "#ffb447", 0.3, 0.0, 2.1),
        "eye": material("Eyes | near black", "#17181d"),
        "boot": material("Boots | dark leather", "#3b2d2b"),
        "goblin_skin": material("Goblin | muted violet", "#76627c"),
        "goblin_body": material("Goblin | wine tunic", "#794856"),
        "goblin_muzzle": material("Goblin | muzzle", "#9b7980"),
        "eye_glow": material("Eyes | star amber", "#ffc65f", 0.28, 0.0, 1.4),
        "ink": material("Ink | charcoal", "#181a21"),
        "wood": material("Staff | old walnut", "#765538"),
        "hound_coat": material("Hound | blue violet coat", "#565b79"),
        "hound_muzzle": material("Hound | pale muzzle", "#afa0a2"),
        "bark": material("Guardian | aged bark", "#4f4c57"),
        "bark_light": material("Guardian | bark edge", "#77717a"),
        "leaf": material("Guardian | ember leaves", "#85634a"),
    }


def configure_render():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 512
    scene.render.resolution_y = 640
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.film_transparent = True
    scene.render.filepath = str(EXPORT_DIR / "traveler.png")
    scene.view_settings.view_transform = "Standard"
    bpy.ops.object.camera_add(location=(3.1, -7.2, 3.3))
    camera = bpy.context.object
    camera.name = "Sprite camera | three-quarter view"
    scene.camera = camera
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = 3.25
    target = Vector((0, 0, 1.22))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()

    def area(name, location, energy, size, light_color):
        bpy.ops.object.light_add(type="AREA", location=location)
        light = bpy.context.object
        light.name = name
        light.data.energy = energy
        light.data.shape = "DISK"
        light.data.size = size
        light.data.color = light_color
        light.rotation_euler = (target - light.location).to_track_quat("-Z", "Y").to_euler()

    area("Key | moon softbox", (-3.8, -4.5, 5.2), 520, 4.2, (0.56, 0.7, 1.0))
    area("Fill | lantern warm", (2.4, -3.0, 2.2), 260, 2.1, (1.0, 0.63, 0.28))
    area("Rim | moon edge", (1.8, 2.5, 4.4), 680, 3.0, (0.55, 0.68, 1.0))


def render_asset(objects, filename):
    for obj in bpy.context.scene.objects:
        if obj.type in {"MESH", "CURVE", "FONT"}:
            obj.hide_render = obj not in objects
    bpy.context.scene.render.filepath = str(EXPORT_DIR / filename)
    bpy.ops.render.render(write_still=True)



def render_turnarounds(assets):
    scene = bpy.context.scene
    output = EXPORT_DIR / "turnarounds"
    output.mkdir(parents=True, exist_ok=True)
    scene.render.resolution_x = 512
    scene.render.resolution_y = 640
    camera = scene.camera
    scales = {
        "traveler": 3.0,
        "forest-goblin": 3.2,
        "mist-hound": 3.8,
        "ancient-guardian": 3.9,
    }
    for filename, objects in assets.items():
        character = filename.removesuffix(".png")
        vertices = [
            obj.matrix_world @ Vector(corner)
            for obj in objects
            for corner in obj.bound_box
        ]
        minimum = Vector((
            min(point.x for point in vertices),
            min(point.y for point in vertices),
            min(point.z for point in vertices),
        ))
        maximum = Vector((
            max(point.x for point in vertices),
            max(point.y for point in vertices),
            max(point.z for point in vertices),
        ))
        target = (minimum + maximum) * 0.5
        directions = (
            (("front", Vector((0, -1, 0))), ("side", Vector((1, 0, 0))), ("back", Vector((0, 1, 0))))
            if character != "mist-hound"
            else (("front", Vector((1, 0, 0))), ("side", Vector((0, -1, 0))), ("back", Vector((-1, 0, 0))))
        )
        for label, direction in directions:
            camera.location = target + direction * 8
            camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
            camera.data.ortho_scale = scales[character]
            scene.render.filepath = str(output / f"{character}-{label}.png")
            for obj in scene.objects:
                if obj.type in {"MESH", "CURVE", "FONT"}:
                    obj.hide_render = obj not in objects
            bpy.ops.render.render(write_still=True)
    for obj in scene.objects:
        if obj.type in {"MESH", "CURVE", "FONT"}:
            obj.hide_render = False
    scene.render.resolution_x = 512
    scene.render.resolution_y = 640

def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    mats = make_materials()
    assets = {
        "traveler.png": build_traveler(mats),
        "forest-goblin.png": build_goblin(mats),
        "mist-hound.png": build_hound(mats),
        "ancient-guardian.png": build_guardian(mats),
    }
    configure_render()
    for filename, objects in assets.items():
        render_asset(objects, filename)
    render_turnarounds(assets)
    camera = bpy.context.scene.camera
    camera.location = (3.1, -7.2, 3.3)
    target = Vector((0, 0, 1.22))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 3.25
    for obj in bpy.context.scene.objects:
        if obj.type in {"MESH", "CURVE", "FONT"}:
            obj.hide_render = False
    bpy.context.scene.render.filepath = str(EXPORT_DIR / "traveler.png")
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    print("Built Blender source:", BLEND_PATH)
    print("Rendered Phaser sprites and 12 front/side/back turnaround views.")


if __name__ == "__main__":
    main()
