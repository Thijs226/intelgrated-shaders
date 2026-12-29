<img src="icon.png" alt="A gold sun above violet ridges and teal water" width="104" align="right">

# Intelgrated Shaders

A native **Horizon** shader pack for Intel integrated graphics. Warm light falls across sand at sunset. Forest shade stays cool, torchlight turns amber and moonlight catches the ripples on water.

[Download the .hshader](https://github.com/Thijs226/intelgrated-shaders/releases/latest) · [Intel GPU measurements](BENCHMARKS.md) · [MIT license](LICENSE)

The name blends *Intel* and *integrated*. This is an independent community project.

## Install

1. Download `intelgrated_shaders-1.0.1.hshader` from the release.
2. In Horizon, open **Options → Video Settings → Shaders → Shader Packs → Open Pack Folder**.
3. Put the file there intact. Return to Shader Packs and select **Intelgrated Shaders**.

Requires Horizon shader API 0.2. Tested on Horizon 26.4.1. The native pack format is specific to Horizon.

## Tune the look

Start at 1280 × 720 with an 8-chunk render distance on an integrated GPU. In the shader pack settings, adjust each control separately.

| Control | Range | Effect |
| --- | --- | --- |
| Sky colours | 0–1.5 | Blue overhead, peach near the low sun and indigo after dark |
| Light and shade | 0–1.5 | Temperature of daylight, shade and local lighting on terrain |
| Water sheen | 0–1 | Teal tint and the sun or moon glint on surface water |

All three default to 1. Set **Water sheen** to zero to skip the glint calculation. The surface reflects the sky and celestial light only. It does not mirror buildings or trees. The Nether and End keep the original terrain lighting.

## Rendering choices

- The sky gradient runs at one quarter of each screen dimension. Horizon draws the sun, moon, clouds and stars separately at game resolution.
- The material stage reuses Horizon’s lit vertex tint and animated water texture. It preserves alpha and leaves fog to the engine.
- The pack uses two WGSL stages. It adds no shadow maps, ray tracing, extra texture assets or post-processing passes.

## Build from source

With [Horizon’s shader tools](https://github.com/horizon-rust/horizon/blob/main/docs/shaders.md) on your path, run these commands from the repository root.

```sh
horizon-shader check intelgrated_shaders
horizon-shader pack intelgrated_shaders
cargo horizon-mod check intelgrated_shaders-1.0.1.hshader
```

The `intelgrated_shaders` folder contains all files included in the release pack. The icon and benchmark results are separate from the pack.
