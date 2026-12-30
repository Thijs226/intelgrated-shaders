<img src="icon.png" alt="A gold sun above violet ridges and teal water" width="104" align="right">

# Intelgrated Shaders

A native Horizon shader pack for Intel integrated graphics — featuring smooth native-resolution volumetric clouds, silky bloom, filmic tonemapping, coloured block lights, Beer-Lambert depth water, swaying foliage, and **truly customizable presets**. Six presets range from ultra-fast **Potato** to cinematic **Ultra** (**Medium** is the default), and every individual feature can be overridden independently without leaving your preset.

[Download the shader pack](https://github.com/Thijs226/intelgrated-shaders/releases/latest) · [Intel GPU measurements](BENCHMARKS.md) · [MIT license](LICENSE)

The name blends *Intel* and *integrated*. This is an independent community project.

## Install or update

1. Download `intelgrated_shaders-2.0.1.hshader`. Leave the file compressed.
2. In Horizon, open **Options → Video Settings → Shaders → Shader Packs → Open Pack Folder**.
3. Put the file in that folder. When updating, move the older Intelgrated file out of the folder so that only one copy remains.
4. Select **Intelgrated Shaders**. Under its settings, open **General → Preset**, choose a quality level and select **Apply** or **Done**.

Requires Horizon shader API 0.2. Tested on Horizon 26.4.1. The full treatment applies to the Overworld. The Nether and the End get a colour grade over their original lighting — an ember warmth below, a cold violet in the End — because Horizon's sky stage draws the Overworld's dome only and its shadow camera follows the sun and moon; no pack can give those dimensions a custom sky or sun shadows. See the design principles below.

## Presets

| Preset | What you get (all individual settings stay customizable!) |
| --- | --- |
| **Potato** | Ultra-clean atmospheric sky gradient with zero clouds, original terrain light and water, no bloom, no tonemap, still air. |
| **Low** | Fast single-layer smooth clouds, soft lighting, coloured block lights, tinted water, subtle bloom, crisp filmic tonemap, gentle foliage sway. |
| **Medium** | Smooth 3-slice volumetric clouds (native resolution, zero pixelation!), balanced lighting with twilight split and noon highlight protection, water glints, subtle mist, bloom, vibrant filmic tonemap, full foliage breeze with gusts. |
| **High** | Detailed volumetric clouds, rich lighting with hemisphere sky bounce, Beer-Lambert RGB depth water with Schlick Fresnel & shoreline shimmer, wet rain sheen, backlit foliage sun glow, soft 5-tap shadows when enabled. |
| **Extra High** | 4-slice volumetric clouds + drifting high cirrus sheet, soft moving cloud shadows on terrain, fine water ripples, underwater caustics, full aerial mist with sun-inscatter, 9-tap penumbra-gated coloured shadows when enabled. |
| **Ultra** | 5-slice volumetric clouds + cirrus & wisps, stronger cloud shadows, luminous multi-ribbon emerald/cyan/violet aurora curtains on clear nights, richest bloom. |

### Customizable presets

Every visual option under the four sub-pages (**Sky & Clouds**, **Water & Reflections**, **Lighting, Bloom & Shadows**, **Foliage, Weather & Atmosphere**) defaults to **Preset**, which automatically follows your selected quality level. Change any single setting (for example, keep **Preset: Potato** for speed while turning **Clouds: Volumetric + Wisps** and **Night aurora: On**) and your manual choice always overrides the preset!

**Sun and moon shadows** and **Water reflections** are separate master switches, both off by default for maximum FPS. **Water reflections** renders a half-resolution planar mirror of the shore, trees, and roofs with wave-slope ripple distortion on High+. **Sun path tilt** defaults to 22° and can be set from 0° to 40°.

### Highlights in 2.0.1

- **Aperiodic smooth clouds (2.0.1 cloud patch)**: replaced discrete altitude slicing with a single continuous curved planetary shell shaded by Beer-Powder sunward optical-depth probes, combining three noise octaves at incommensurable scales (`1 : √3 : π`) and non-orthogonal rotations so clouds never ghost, echo, or visibly repeat.
- **Zero-pixelation native-resolution sky** (`scale = 1.0`), driven by a C2-quintic seamlessly tileable 256 × 256 RGBA8 lookup texture (`noise.png`).
- **Quarter-resolution separable Bloom** & **AgX/ACES-inspired Filmic Tonemap** (compatible with Horizon's engine TAA).
- **Coloured block lights** for torches, lanterns, campfires, lava, magma, sea lanterns, soul lanterns/torches, amethyst, redstone, froglights, end rods, and beacons.
- **Matched entity & weather shading** (`entity.wgsl`, `weather.wgsl`) so mobs, held items, rain, and snow blend seamlessly into the scene.
- **Beer-Lambert RGB depth water** with Schlick Fresnel sky reflections, delicate shoreline edge shimmer, flowing-water tint matching, and bright underwater caustics.
- **Backlit foliage sun glow** (subsurface scattering) on leaves and swaying plants.

## Design principles

- **Minecraft's look and feel come first.** Blocky silhouettes, chunky detail, saturated readable colours, flat-shaded clarity. Where a beauty technique fights that feel, the feel wins.
- **Keeping the feel does not mean pixelating things.** Nothing vanilla renders smoothly is quantised or stepped here: sky gradients, water, mist and lighting are all smooth. The one grid treatment in the pack is the clouds' blocky silhouettes, which is how Minecraft's own clouds look.
- **The reference is Mellow**, the Java pack: bright, clean, gentle shadows, soft fog, legibility first. With one deliberate exception — Mellow's sand blows out in full sun. This pack presses bright, sky-lit surfaces through a soft shoulder at midday instead, so sand, snow and quartz keep their texture.
- **Honesty about the edges.** The sky stage exists only for the Overworld, so the Nether and End are graded, not relit. Shadows need the master switch; presets cannot force another option. The foliage vertex stage trades away the Shadow Cache's stepped light. What the API does not offer is documented, never faked.

## Performance

Start with **Medium** (or **Low** for extra headroom at 1080p). On **Intel UHD Graphics 730** (RPL-S, Vulkan, Mesa 26.3.2, 8 chunks), version 2.0.1 measured at **Full HD (1920 × 1080)** runs Coast sunset GPU medians of **11.2 ms (~90 FPS)** on Potato, **15.4 ms (~65 FPS)** on Low, **16.0 ms (~62 FPS)** on Medium, **20.0 ms (~50 FPS)** on High, **20.5 ms (~49 FPS)** on Extra High, and **20.8 ms (~48 FPS)** on Ultra (with Forest noon Medium at **14.9 ms / ~67 FPS**). Leave **Sun and moon shadows** and **Water reflections** off for the highest frame rate. See [BENCHMARKS.md](BENCHMARKS.md) for full 1920 × 1080 and 1280 × 720 per-pass GPU timings.

## Build and check

With [Horizon's shader tools](https://github.com/horizon-rust/horizon/blob/main/docs/shaders.md) on your path, run these commands from the repository root. The preset check uses Python 3.11 or newer.

```sh
horizon-shader check intelgrated_shaders
python3 tools/check_presets.py
horizon-shader pack intelgrated_shaders
cargo horizon-mod check intelgrated_shaders-2.0.1.hshader
```

The `intelgrated_shaders` directory contains the complete pack source. The icon, benchmark results and test scripts stay outside the release file.
