<img src="icon.png" alt="A gold sun above violet ridges and teal water" width="104" align="right">

# Intelgrated Shaders

A native Horizon shader pack for Intel integrated graphics. Six presets range from a simple sky tint to rolling clouds, shimmering water and auroras. **Medium** is the default.

[Download the shader pack](https://github.com/Thijs226/intelgrated-shaders/releases/latest) · [Intel GPU measurements](BENCHMARKS.md) · [MIT license](LICENSE)

The name blends *Intel* and *integrated*. This is an independent community project.

## Install or update

1. Download `intelgrated_shaders-1.4.0.hshader`. Leave the file compressed.
2. In Horizon, open **Options → Video Settings → Shaders → Shader Packs → Open Pack Folder**.
3. Put the file in that folder. When updating, move the older Intelgrated file out of the folder so that only one copy remains.
4. Select **Intelgrated Shaders**. Under its settings, open **General → Preset**, choose a quality level and select **Apply** or **Done**.

Requires Horizon shader API 0.2. Tested on Horizon 26.4.1. The full treatment applies to the Overworld. The Nether and the End get a colour grade over their original lighting — an ember warmth below, a cold violet in the End — because Horizon's sky stage draws the Overworld's dome only and its shadow camera follows the sun and moon; no pack can give those dimensions a custom sky or sun shadows. See the design principles below.

## Presets

| Preset | What you see |
| --- | --- |
| **Potato** | Cloudless two-stop gradient and warm horizon. Original terrain light and water, still air. |
| **Low** | Horizon’s clouds, cool forest shade, amber lamps and a teal water tint. Leaves and plants stir gently. |
| **Medium** | Stronger terrain colours, a two-part sunset halo, a moon halo that follows the moon’s phase, a violet shoulder above the twilight band, and glints on water. Twilight splits the terrain: sunlit faces warm, shaded faces cool. Foliage sways in a full breeze, and bright blocks keep their texture in full sun instead of washing out. |
| **High** | Moving cloud cover replaces the original clouds: chunky flat-sided slabs with shaded undersides and bright sunlit rims. Waves bend the glints, water deepens in colour with its depth and carries a silver moon path at night, distance mist begins, rain adds a wet sheen and faces respond to the sun. |
| **Extra High** | A second, higher cloud sheet drifts over the first for depth, cloud shade falls on the terrain, and finer ripples, fuller sky-matched mist and moving bands of sunlight appear on submerged blocks. |
| **Ultra** | High wisps, stronger moving cloud shade on terrain and ribbons of green and violet light on clear nights — dimmer under a full moon, as in life. Water mirrors the shore and the trees. |

**Sun and moon shadows** is a separate switch on every preset, off by default. It draws a shadow map with a 48-block half-width; **Shadow resolution** sets its size (512, 1024 or 2048, default 1024). Medium takes its shadows gently — lighter, removing less light, in the manner of the pack this one admires. High adds filtered samples to soften the edges, Extra High and Ultra add more and let light through water, glass and ice keep that surface's colour instead of going grey, and the filter widens slightly with distance so far shadows soften rather than shimmer. **Mob shadows** lets mobs, players and other entities cast into the map too; it is on by default, and off they keep their round vanilla shadows. Entity casting is the game's own work — the pack only asks for it — and a player in first person casts no body shadow, because the body is not drawn. One cost to know: because the pack moves foliage in a vertex stage, the game's Shadow Cache can no longer keep the terrain's shadow map while the scene holds still, so with shadows on the map is redrawn each frame. Leave the shadow switch off for the lowest GPU cost.

The **Sky colours**, **Light and shade** and **Water sheen** controls start at 1. Potato keeps the original terrain and water regardless of those last two sliders. On other presets, zero Water sheen skips the water effects. Below Ultra, water picks up sky and celestial light only; on Ultra it also mirrors the world — shore, trees and roofs — in the game's own half-resolution mirror. After dark the night sky deepens toward the zenith so the game’s own stars sit in a darker sky, and the moon’s halo, its path on water and the cool fill on night terrain all follow the moon’s phase.

## Design principles

- **Minecraft's look and feel come first.** Blocky silhouettes, chunky detail, saturated readable colours, flat-shaded clarity. Where a beauty technique fights that feel, the feel wins.
- **Keeping the feel does not mean pixelating things.** Nothing vanilla renders smoothly is quantised or stepped here: sky gradients, water, mist and lighting are all smooth. The one grid treatment in the pack is the clouds' blocky silhouettes, which is how Minecraft's own clouds look.
- **The reference is Mellow**, the Java pack: bright, clean, gentle shadows, soft fog, legibility first. With one deliberate exception — Mellow's sand blows out in full sun. This pack presses bright, sky-lit surfaces through a soft shoulder at midday instead, so sand, snow and quartz keep their texture.
- **Honesty about the edges.** The sky stage exists only for the Overworld, so the Nether and End are graded, not relit. Shadows need the master switch; presets cannot force another option. The foliage vertex stage trades away the Shadow Cache's stepped light. What the API does not offer is documented, never faked.

## Performance

Start with Medium at 1280 × 720 and 8 chunks. Lower the preset for more headroom. The sky runs at one quarter of each screen dimension. Terrain reuses the game's lighting and animated water texture. The pack adds no ray tracing, extra texture assets or post-processing passes, and declares a GPU budget of 2.5 ms in its manifest. Version 1.4.0 adds a vertex stage for foliage (353 expressions, no texture reads), grows the sky stage to 779 expressions (was 767 in 1.3.0) and the material stage to 1924 expressions with 14 texture reads (was 1650 and 13) — the one added read is the engine's water mirror, sampled only on Ultra. See BENCHMARKS.md for what is and isn't measured, and for the optimisation notes.

## Build and check

With [Horizon's shader tools](https://github.com/horizon-rust/horizon/blob/main/docs/shaders.md) on your path, run these commands from the repository root. The preset check uses Python 3.11 or newer.

```sh
horizon-shader check intelgrated_shaders
python3 tools/check_presets.py
horizon-shader pack intelgrated_shaders
cargo horizon-mod check intelgrated_shaders-1.4.0.hshader
```

The `intelgrated_shaders` directory contains the complete pack source. The icon, benchmark results and test scripts stay outside the release file.
