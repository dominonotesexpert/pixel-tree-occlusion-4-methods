# Top-Down Pixel RPG Occlusion: 4 Methods + 1 Shared Multi-Actor Shader

![Preview](preview.jpg)

**Live Playable HTML5 Village Demo:** https://dominonotesexpert.github.io/pixel-tree-occlusion-4-methods/

Compare all four standard top-down pixel RPG tree/roof occlusion techniques side by side, plus the three engineering fixes needed to ship in a real game:

### 4 Switchable Visual Modes
- **A · Alpha Fade (40%)** — fast to implement, but creates muddy off-palette mid-tones.
- **B · 4x4 Bayer Cutout** — pure binary fragment discard, 100% palette-clean solid pixels.
- **C · Silhouette + 1px Bright Outline** — keeps canopies solid with high combat readability.
- **D · Bayer Fade (Keep 37.5%)** — clamps the Bayer dither at `6/16` so canopy depth stays legible over the player.

### 3 Production Engineering Fixes
1. **One Shared `ShaderMaterial` Across the Entire Map**: Anchor tree/roof sprites at their ground line and read `MODEL_MATRIX[3].y / pixel_scale` in the vertex shader — zero per-tree material clones, zero broken 2D batching (plus `override_base_y` for `TileMapLayer`).
2. **Multi-Actor Uniform Array (`actors[8]`)**: Opens windows simultaneously for the player, pets, co-op teammates, and lurking enemies behind roofs and canopies.
3. **Hysteresis Anti-Flicker (25% enter / 8% exit)**: Smoothly latches occlusion weights so grazing canopy edges never strobes.

## Quick Start

### Browser (Zero Setup)
Open the [Live Village Demo](https://dominonotesexpert.github.io/pixel-tree-occlusion-4-methods/) or double-click `demo/tree_occlusion_4methods_lab.html` locally.
- Move the Hero with **WASD / Arrow keys** or **Click & Drag** behind oaks and cottage roofs.
- Toggle **A / B / C / D**, **Multi-Actor**, and **Hysteresis** live.

### Godot 4.x
1. Open `godot_project/project.godot` in Godot 4.
2. Run `main.tscn` (`F5`).
3. Controls: `WASD` move, `1`-`4` switch modes, `M` toggle 1 vs 3 actors, `H` toggle hysteresis.

## Key Files
- `godot_project/shaders/tree_occlusion_pro.gdshader` — single shared-material multi-actor occlusion shader
- `godot_project/shaders/actor_silhouette_outline.gdshader` — 1px silhouette outline shader
- `godot_project/main.gd` — interactive RPG village with 3x4 pixel coverage & hysteresis
- `demo/tree_occlusion_4methods_lab.html` — self-contained HTML5 village lab (also served at `index.html`)

## License
MIT License
