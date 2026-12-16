from __future__ import annotations

import math
import os
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(os.environ.get('WANDERER_ROOT', '/private/tmp/wanderer-forest-test'))
SOURCE = ROOT / 'art' / 'source' / 'blender'
PREVIEWS = SOURCE / 'previews'
PREVIEWS.mkdir(parents=True, exist_ok=True)
BLEND_PATH = SOURCE / 'forest-background-test.blend'
PREVIEW_PATH = PREVIEWS / 'forest-background-preview.png'


def srgb(hex_value: str):
    raw = hex_value.lstrip('#')
    channels = [int(raw[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v < 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in channels) + (1.0,)


def emission(name: str, hex_color: str, strength: float = 1.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = srgb(hex_color)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    out = nodes.new('ShaderNodeOutputMaterial')
    shader = nodes.new('ShaderNodeEmission')
    shader.inputs['Color'].default_value = srgb(hex_color)
    shader.inputs['Strength'].default_value = strength
    mat.node_tree.links.new(shader.outputs['Emission'], out.inputs['Surface'])
    return mat


def gradient_background():
    mat = bpy.data.materials.new('Sky | ink-blue to dusk-violet')
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    links = mat.node_tree.links
    geometry = nodes.new('ShaderNodeNewGeometry')
    separate = nodes.new('ShaderNodeSeparateXYZ')
    map_range = nodes.new('ShaderNodeMapRange')
    map_range.inputs['From Min'].default_value = 0.0
    map_range.inputs['From Max'].default_value = 9.0
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements.remove(ramp.color_ramp.elements[1])
    stops = [(0.0, '#111827'), (0.32, '#20243d'), (0.68, '#343450'), (1.0, '#262942')]
    first = ramp.color_ramp.elements[0]
    first.position = stops[0][0]
    first.color = srgb(stops[0][1])
    for pos, value in stops[1:]:
        item = ramp.color_ramp.elements.new(pos)
        item.color = srgb(value)
    ramp.color_ramp.interpolation = 'EASE'
    shader = nodes.new('ShaderNodeEmission')
    shader.inputs['Strength'].default_value = 1.0
    out = nodes.new('ShaderNodeOutputMaterial')
    links.new(geometry.outputs['Position'], separate.inputs['Vector'])
    links.new(separate.outputs['Z'], map_range.inputs['Value'])
    links.new(map_range.outputs['Result'], ramp.inputs['Fac'])
    links.new(ramp.outputs['Color'], shader.inputs['Color'])
    links.new(shader.outputs['Emission'], out.inputs['Surface'])
    return mat


def apply_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


def cone(name, x, y, base_z, radius, height, mat, sides=7):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=0.0, depth=height, location=(x, y, base_z + height / 2))
    obj = bpy.context.object
    obj.name = name
    apply_material(obj, mat)
    return obj


def cylinder(name, x, y, z, radius, depth, mat, sides=8, top_radius=None):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius if top_radius is None else top_radius, depth=depth, location=(x, y, z))
    obj = bpy.context.object
    obj.name = name
    apply_material(obj, mat)
    return obj


def ico(name, location, scale, mat, subdivisions=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    apply_material(obj, mat)
    return obj


def create_tree(name, x, y, height, palette, base=0.25):
    trunk_mat, leaves_a, leaves_b = palette
    cylinder(f'{name} | bark', x, y, base + min(height * 0.16, 0.66), max(0.10, height * 0.045), min(height * 0.34, 1.25), trunk_mat, 7, max(0.055, height * 0.025))
    foliage_start = base + height * 0.20
    tiers = [
        (0.00, height * 0.50, height * 0.29, leaves_a),
        (height * 0.23, height * 0.43, height * 0.23, leaves_b),
        (height * 0.45, height * 0.40, height * 0.17, leaves_a),
        (height * 0.65, height * 0.34, height * 0.11, leaves_b),
    ]
    for index, (offset, tier_h, radius, mat) in enumerate(tiers):
        cone(f'{name} | crown {index + 1}', x, y, foliage_start + offset, radius, tier_h, mat, 7)


def build_hill(name, y, points, mat):
    verts = [(x, y, z) for x, z in points] + [(-8.4, y, -0.35), (8.4, y, -0.35)]
    faces = [tuple(range(len(points) + 2))]
    mesh = bpy.data.meshes.new(name + ' mesh')
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def lantern(name, x, y, z, frame, glow):
    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=6, major_radius=0.25, minor_radius=0.035, location=(x, y, z + 0.22), rotation=(math.pi / 2, 0, 0))
    apply_material(bpy.context.object, frame)
    bpy.context.object.name = name + ' | halo frame'
    bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=6, major_radius=0.25, minor_radius=0.035, location=(x, y, z - 0.22), rotation=(math.pi / 2, 0, 0))
    apply_material(bpy.context.object, frame)
    bpy.context.object.name = name + ' | foot frame'
    for xx in [-0.19, 0.19]:
        cylinder(name + ' | brass rib', x + xx, y, z, 0.025, 0.46, frame, 6)
    ico(name + ' | warm glass', (x, y - 0.02, z), (0.18, 0.12, 0.21), glow, 2)
    cylinder(name + ' | hanging ring', x, y, z + 0.43, 0.035, 0.22, frame, 7, 0.025)


def orient_camera(camera, target):
    camera.rotation_euler = (Vector(target) - camera.location).to_track_quat('-Z', 'Y').to_euler()


def radial_halo(name, x, y, z, radius, color, opacity):
    mat = bpy.data.materials.new(name + ' | radial soft light')
    mat.use_nodes = True
    mat.surface_render_method = 'BLENDED'
    nodes = mat.node_tree.nodes
    nodes.clear()
    links = mat.node_tree.links
    tex = nodes.new('ShaderNodeTexCoord')
    distance = nodes.new('ShaderNodeVectorMath')
    distance.operation = 'DISTANCE'
    distance.inputs[1].default_value = (0.5, 0.5, 0.0)
    links.new(tex.outputs['UV'], distance.inputs[0])
    falloff = nodes.new('ShaderNodeMapRange')
    falloff.clamp = True
    falloff.inputs['From Min'].default_value = 0.0
    falloff.inputs['From Max'].default_value = 0.5
    falloff.inputs['To Min'].default_value = opacity
    falloff.inputs['To Max'].default_value = 0.0
    links.new(distance.outputs['Value'], falloff.inputs['Value'])
    transparent = nodes.new('ShaderNodeBsdfTransparent')
    glow = nodes.new('ShaderNodeEmission')
    glow.inputs['Color'].default_value = srgb(color)
    glow.inputs['Strength'].default_value = 0.6
    mix = nodes.new('ShaderNodeMixShader')
    links.new(falloff.outputs['Result'], mix.inputs[0])
    links.new(transparent.outputs['BSDF'], mix.inputs[1])
    links.new(glow.outputs['Emission'], mix.inputs[2])
    output = nodes.new('ShaderNodeOutputMaterial')
    links.new(mix.outputs['Shader'], output.inputs['Surface'])

    verts = [(x - radius, y, z - radius), (x + radius, y, z - radius), (x + radius, y, z + radius), (x - radius, y, z + radius)]
    mesh = bpy.data.meshes.new(name + ' mesh')
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.materials.append(mat)
    uv = mesh.uv_layers.new(name='UVMap')
    for polygon in mesh.polygons:
        for loop_index, uv_coord in zip(polygon.loop_indices, [(0, 0), (1, 0), (1, 1), (0, 1)]):
            uv.data[loop_index].uv = uv_coord
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def main():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for datablock in list(bpy.data.materials):
        bpy.data.materials.remove(datablock)

    scene = bpy.context.scene
    # Background rendering on this Apple Silicon host has no Metal device;
    # Cycles CPU keeps the scene portable and avoids requesting a GPU context.
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.film_transparent = False
    scene.render.filepath = str(PREVIEW_PATH)
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'Medium High Contrast'
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0
    scene.world.color = (0.018, 0.025, 0.06)

    sky = gradient_background()
    bark_far = emission('Trees | distant slate bark', '#27283b')
    bark_mid = emission('Trees | blue-violet bark', '#292c43')
    bark_front = emission('Trees | foreground teal bark', '#1c343b')
    far_a = emission('Foliage | distant indigo', '#222840')
    far_b = emission('Foliage | distant violet', '#2b2c48')
    mid_a = emission('Foliage | middle blue pine', '#283047')
    mid_b = emission('Foliage | middle muted violet', '#34324d')
    near_a = emission('Foliage | near forest green', '#263b42')
    near_b = emission('Foliage | near blue spruce', '#31505a')
    clearing = emission('Clearing | deep blue moss', '#17242e')
    clearing_edge = emission('Clearing | distant ridge', '#20283a')
    moon_mat = emission('Moon | paper silver', '#d5c9c3', 0.8)
    lantern_frame = emission('Lantern | old brass', '#987044', 0.9)
    lantern_glow = emission('Lantern | warm amber', '#ffc96b', 0.9)
    firefly = emission('Fireflies | muted gold', '#e8ba64', 1.15)

    bpy.ops.mesh.primitive_plane_add(size=2, location=(0, 7.0, 4.5), rotation=(math.pi / 2, 0, 0))
    background = bpy.context.object
    background.name = 'Sky backdrop | seamless gradient'
    background.scale = (8.5, 4.8, 1.0)
    apply_material(background, sky)

    # Distant layered forest; the center remains clear for combat silhouettes.
    far_trees = [(-8.0, 4.9), (-6.9, 4.0), (-5.4, 4.6), (-4.5, 3.6), (4.5, 3.8), (5.6, 4.7), (7.0, 4.2), (8.0, 5.0)]
    for i, (x, h) in enumerate(far_trees):
        create_tree(f'Far pine {i + 1:02d}', x, 4.8, h, (bark_far, far_a, far_b), 0.25)
    middle_trees = [(-8.1, 5.9), (-6.8, 4.8), (-5.45, 5.2), (-4.25, 4.2), (4.25, 4.4), (5.35, 5.1), (6.75, 5.7), (8.1, 5.3)]
    for i, (x, h) in enumerate(middle_trees):
        create_tree(f'Middle pine {i + 1:02d}', x, 1.7, h, (bark_mid, mid_a, mid_b), 0.2)
    foreground_trees = [(-8.1, 7.8), (-6.9, 6.0), (-5.6, 5.3), (5.55, 5.2), (6.85, 6.0), (8.15, 7.9)]
    for i, (x, h) in enumerate(foreground_trees):
        create_tree(f'Near pine {i + 1:02d}', x, -2.8, h, (bark_front, near_a, near_b), 0.02)

    # A dark, low horizon grounds the scene without crossing the central action area.
    build_hill('Distant clearing ridge', 3.5, [(-8.4, 1.0), (-7.0, 1.35), (-5.4, 1.08), (-3.7, 1.27), (-1.8, 1.02), (0, 1.19), (2.0, 1.00), (4.0, 1.27), (5.7, 1.06), (7.2, 1.3), (8.4, 1.05)], clearing_edge)
    build_hill('Card-safe dark ground', 0.5, [(-8.4, 0.72), (-7.0, 1.02), (-5.0, 0.8), (-3.0, 1.08), (-1.0, 0.83), (1.0, 0.96), (3.0, 0.82), (5.0, 1.06), (7.1, 0.78), (8.4, 0.98)], clearing)

    # Quiet moon and lanterns sit on the side frame, away from the enemy/player staging zone.
    radial_halo('Moon | lavender haze', 0.0, 6.53, 7.45, 1.25, '#b5a9cc', 0.20)
    ico('Moon | pale storybook disc', (0.0, 6.45, 7.45), (0.42, 0.06, 0.42), moon_mat, 2)
    radial_halo('Left lantern | amber bloom', -4.35, -4.65, 3.25, 0.9, '#ffc36f', 0.22)
    radial_halo('Right lantern | amber bloom', 4.35, -4.65, 3.55, 0.9, '#ffc36f', 0.22)
    lantern('Left lantern', -4.35, -4.4, 3.25, lantern_frame, lantern_glow)
    lantern('Right lantern', 4.35, -4.4, 3.55, lantern_frame, lantern_glow)

    # A few tiny fireflies occupy the sides and upper canopy, keeping the UI zone quiet.
    for i, (x, y, z, size) in enumerate([(-5.35, -5.3, 4.5, .035), (-3.65, 1.0, 5.9, .025), (5.55, -.8, 4.7, .03), (6.0, 2.0, 6.8, .025), (-6.2, 2.5, 6.1, .03)]):
        ico(f'Firefly {i + 1:02d}', (x, y, z), (size, size, size), firefly, 1)

    bpy.ops.object.camera_add(location=(0, -32, 4.5))
    camera = bpy.context.object
    camera.name = 'Camera | 16:9 battle background'
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 16.0
    orient_camera(camera, (0, 0, 4.5))
    scene.camera = camera
    # Project metadata makes the render purpose and protected UI zones easy to find in Blender.
    scene['project'] = 'Thousand Nights Wanderer'
    scene['asset_role'] = '16:9 layered storybook forest battle background preview'
    scene['safe_combat_zone'] = 'center x=-3.4..3.4, z=1.6..7.0'
    scene['card_safe_zone'] = 'bottom z=0..1.7, intentionally dark and low-detail'
    scene['render_note'] = 'Layered 2.5D matte scene. Forest silhouettes frame the battle center; lanterns stay at the sides.'
    scene.render.filepath = str(PREVIEW_PATH)

    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))
    bpy.ops.render.render(write_still=True)
    print(f'FOREST_BLEND={BLEND_PATH}')
    print(f'FOREST_PREVIEW={PREVIEW_PATH}')
    print(f'OBJECT_COUNT={len(scene.objects)}')
    print(f'RENDER_SIZE={scene.render.resolution_x}x{scene.render.resolution_y}')


if __name__ == '__main__':
    main()
