<img src="icon.png" alt="A gold sun above violet ridges and teal water" width="104" align="right">

# Intelgrated Shaders

A native Horizon shader pack for Intel integrated graphics. Six presets range from a simple sky tint to rolling clouds, shimmering water and auroras. **Medium** is the default.

[Download the shader pack](https://github.com/Thijs226/intelgrated-shaders/releases/latest) · [Intel GPU measurements](BENCHMARKS.md) · [MIT license](LICENSE)

The name blends *Intel* and *integrated*. This is an independent community project.

## Install or update

1. Download `intelgrated_shaders-1.3.0.hshader`. Leave the file compressed.
2. In Horizon, open **Options → Video Settings → Shaders → Shader Packs → Open Pack Folder**.
3. Put the file in that folder. When updating, move the older Intelgrated file out of the folder so that only one copy remains.
4. Select **Intelgrated Shaders**. Under its settings, open **General → Preset**, choose a quality level and select **Apply** or **Done**.

Requires Horizon shader API 0.2. Tested on Horizon 26.4.1. Settings apply to the Overworld. The Nether and End keep their original terrain lighting.

## Presets

| Preset | What you see |
| --- | --- |
| **Potato** | Cloudless two-stop gradient and warm horizon. Original terrain light and water. |
| **Low** | Horizon’s clouds, cool forest shade, amber lamps and a teal water tint. |
| **Medium** | Stronger terrain colours, a two-part sunset halo, a moon halo that follows the moon’s phase, a violet shoulder above the twilight band, and glints on water. Twilight splits the terrain: sunlit faces warm, shaded faces cool. |
| **High** | Moving cloud cover replaces the original clouds: chunky flat-sided slabs with shaded undersides and bright sunlit rims. Waves bend the glints, water deepens in colour with its depth and carries a silver moon path at night, distance mist begins, rain adds a wet sheen and faces respond to the sun. |
| **Extra High** | A second, higher cloud sheet drifts over the first for depth, cloud shade falls on the terrain, and finer ripples, fuller sky-matched mist and moving bands of sunlight appear on submerged blocks. |
| **Ultra** | High wisps, stronger moving cloud shade on terrain and ribbons of green and violet light on clear nights — dimmer under a full moon, as in life. |

**Sun and moon shadows** is a separate switch on every preset, off by default. It draws a shadow map with a 48-block half-width; **Shadow resolution** sets its size (512, 1024 or 2048, default 1024). High adds filtered samples to soften the edges, Extra High and Ultra add more and let light through water, glass and ice keep that surface's colour instead of going grey, and the filter widens slightly with distance so far shadows soften rather than shimmer. **Mob shadows** lets mobs and other entities cast into the map too; off, they keep their round vanilla shadows. Leave these switches off for the lowest GPU cost.

The **Sky colours**, **Light and shade** and **Water sheen** controls start at 1. Potato keeps the original terrain and water regardless of those last two sliders. On other presets, zero Water sheen skips the water effects. Water picks up sky and celestial light only. It does not mirror buildings or trees. After dark the night sky deepens toward the zenith so the game’s own stars sit in a darker sky, and the moon’s halo, its path on water and the cool fill on night terrain all follow the moon’s phase.

## Performance

Start with Medium at 1280 × 720 and 8 chunks. Lower the preset for more headroom. The sky runs at one quarter of each screen dimension. Terrain reuses the game's lighting and animated water texture. The pack adds no ray tracing, extra texture assets or post-processing passes. Version 1.3.0's polish is arithmetic in the existing stages: Horizon's checker counts the sky stage at 767 expressions (was 647 in 1.2.0) and the material stage at 1650 expressions with 13 texture reads (was 1493 and 12) — the one added read is the depth behind water, taken only on water at High and above. See BENCHMARKS.md for what is and isn't measured.

## Build and check

With [Horizon's shader tools](https://github.com/horizon-rust/horizon/blob/main/docs/shaders.md) on your path, run these commands from the repository root. The preset check uses Python 3.11 or newer.

```sh
horizon-shader check intelgrated_shaders
python3 tools/check_presets.py
horizon-shader pack intelgrated_shaders
cargo horizon-mod check intelgrated_shaders-1.3.0.hshader
```

The `intelgrated_shaders` directory contains the complete pack source. The icon, benchmark results and test scripts stay outside the release file.
