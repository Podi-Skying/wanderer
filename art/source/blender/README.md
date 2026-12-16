# Blender source art pipeline

This folder contains editable source scenes and repeatable render scripts. The Phaser game remains a 2D canvas game; these Blender scenes produce 2.5D PNG layers and do not replace combat rendering or game logic.

## Forest background test

- `forest-background-test.blend`: editable 16:9 layered forest scene.
- `previews/forest-background-preview.png`: 1280 × 720 CPU render.
- `generate_forest_preview.py`: rebuilds the scene and preview.
- The camera and scene custom properties mark the central combat area and dark card-safe strip at the bottom.
- Cycles CPU is intentional: Blender 5.3's headless EEVEE run on this M4 host failed to initialize a Metal device. The CPU render completed successfully.

Regenerate from the repository root:

```sh
blender --background --python art/source/blender/generate_forest_preview.py
```

The script uses no external image/model assets. `art/blender/assets/misty_pines_2k.exr` was reviewed as a Poly Haven CC0 HDRI but is not used in this preview because its photorealistic lighting conflicts with the game's illustrated, low-saturation forest direction. Source: [Poly Haven — Misty Pines](https://polyhaven.com/a/misty_pines).

## Blender MCP status

The official `mcp-for-blender` setup installed the Blender add-on and added a local `blender` MCP server entry to Codex configuration. Blender 5.3.1 loaded the add-on in background mode (`MCP_ADDON_ENABLED True`) and saved the user preferences. Codex must be restarted before its MCP client can discover the new server. The MCP client-to-scene round trip is therefore pending; the test scene and render above were generated with Blender's Python API and independently verified by reopening the `.blend` file.

Keep the MCP listener on localhost. Do not enable remote binding for this workflow.
