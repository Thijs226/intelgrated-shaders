<img src="icon.png" alt="A gold sun above violet ridges and teal water" width="104" align="right">

# Intelgrated Shaders

A native Horizon shader pack for Intel integrated graphics. Six presets range from a simple sky tint to rolling clouds, shimmering water and auroras. **Medium** is the default.

[Download the shader pack](https://github.com/Thijs226/intelgrated-shaders/releases/latest) · [Intel GPU measurements](BENCHMARKS.md) · [MIT license](LICENSE)

The name blends *Intel* and *integrated*. This is an independent community project.

## Install or update

1. Download `intelgrated_shaders-1.1.0.hshader`. Leave the file compressed.
2. In Horizon, open **Options → Video Settings → Shaders → Shader Packs → Open Pack Folder**.
3. Put the file in that folder. When updating, move the older Intelgrated file out of the folder so that only one copy remains.
4. Select **Intelgrated Shaders**. Under its settings, open **General → Preset**, choose a quality level and select **Apply** or **Done**.

Requires Horizon shader API 0.2. Tested on Horizon 26.4.1. Settings apply to the Overworld. The Nether and End keep their original terrain lighting.

## Presets

| Preset | What you see |
| --- | --- |
| **Potato** | Cloudless gradient and warm horizon. Original terrain light and water. |
| **Low** | Horizon’s clouds, cool forest shade, amber lamps and a teal water tint. |
| **Medium** | Stronger terrain colours, a sunset halo, moon glow and glints on water. |
| **High** | Moving cloud cover replaces the original clouds. Waves bend the glints, rain adds a wet sheen and faces respond to the sun. |
| **Extra High** | Finer ripples and cloud edges, distant mist and moving bands of sunlight on submerged blocks. |
| **Ultra** | High wisps, moving cloud shade on terrain and ribbons of green and violet light on clear nights. |

**Sun and moon shadows** is a separate switch on every preset, off by default. It draws a 1024 × 1024 shadow map with a 48-block half-width. Extra High and Ultra use five filtered samples to soften the edges. Leave this switch off for the lowest GPU cost.

The **Sky colours**, **Light and shade** and **Water sheen** controls start at 1. Potato keeps the original terrain and water regardless of those last two sliders. On other presets, zero Water sheen skips the water effects. Water picks up sky and celestial light only. It does not mirror buildings or trees.

## Performance

Start with Medium at 1280 × 720 and 8 chunks. Lower the preset for more headroom. The sky runs at one quarter of each screen dimension. Terrain reuses the game's lighting and animated water texture. The pack adds no ray tracing, extra texture assets or post-processing passes.

## Build and check

With [Horizon's shader tools](https://github.com/horizon-rust/horizon/blob/main/docs/shaders.md) on your path, run these commands from the repository root. The preset check uses Python 3.11 or newer.

```sh
horizon-shader check intelgrated_shaders
python3 tools/check_presets.py
horizon-shader pack intelgrated_shaders
cargo horizon-mod check intelgrated_shaders-1.1.0.hshader
```

The `intelgrated_shaders` directory contains the complete pack source. The icon, benchmark results and test scripts stay outside the release file.
