# Intel graphics measurements

Intellgraded Shadderers 1.0.0 ran at **169–181 FPS** in three fixed scenes. These are short offscreen measurements on one machine. Windowed play, chunk generation and other Intel GPUs can give different results.

| View | Pack off, FPS | First prototype, FPS | Release, FPS | Release median GPU time | Release 95th percentile frame time |
| --- | ---: | ---: | ---: | ---: | ---: |
| Forest at noon | 315.6 | 166.8 | 169.3 | 5.14 ms | 7.83 ms |
| Coast at noon | 317.5 | 177.1 | 181.2 | 4.62 ms | 6.67 ms |
| Coast at sunset | 339.7 | 152.5 | 177.2 | 4.68 ms | 6.95 ms |
| Coastal flight | 353.4 | — | 199.2 | 4.09 ms | 6.60 ms |

[Measurements and frame counts](measurements.csv)

## What changed

The first prototype shaded the sky at full resolution and used general power functions to shape the highlights. The release computes the gradient at 320 × 180 for a 1280 × 720 frame and uses multiplication for the highlight curves. The sky stage dropped from 0.768 to 0.060 ms at sunset. Total median GPU time in that view went from 5.26 to 4.68 ms. These timings include other differences between builds and normal run-to-run variation. The sky timer covers the shader stage alone.

## Reproduce the views

Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2. Linux, Intel(R) Graphics (RPL-S), Vulkan, Mesa 26.3.2. Native 1280 × 720, 8 chunks of render and LOD distance, simulation distance 5, brightness 0.5. VSync, idle throttling during play, frame generation, dynamic resolution, HDR, MSAA, TAA, FXAA, ray tracing and vignette were off. Clouds were on.

1. Launch offscreen with Horizon MCP, `HORIZON_STILL=1` and `HORIZON_SHADER_PACK_TIMING=1`. Open a fresh creative world with seed 5. Switch to spectator, hide the HUD and keep the weather clear.
2. Keep the world frozen for the fixed scenes. Set the time, teleport to the pose below and wait for chunks to finish loading. Close menus and let the view settle for three seconds.
3. Use `game_bench` for four seconds per scene. Repeat with the pack enabled at its default settings. Each cell reports a single run. FPS is the number of frames divided by elapsed time.

| View | X | Y | Z | Yaw | Pitch | Time in ticks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Forest | 13.5 | 68 | -13.5 | 90 | 0 | 6000 |
| Coast at noon | -556.5 | 67 | 212.5 | 90 | 9 | 6000 |
| Coast at sunset | -556.5 | 67 | 212.5 | 90 | 9 | 11900 |

For the flight, stay at the coastal player position, unfreeze the world and reset the time to 11900. Use `game_camera_path` with the five keyframes below. Reset `game_stats` just before playback and read it immediately afterwards. Both samples cover about 8.35 seconds, including the MCP calls around the eight-second path. Only the camera moves, so this measures rendering over loaded terrain.

| Seconds | X | Y | Z | Yaw | Pitch |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | -551 | 68 | 226 | 91 | 9 |
| 2 | -563 | 71 | 222 | 102 | 17 |
| 4 | -576 | 76 | 216 | 124 | 23 |
| 6 | -592 | 80 | 209 | 148 | 30 |
| 8 | -605 | 78 | 201 | 170 | 24 |

## Release checks

The source directory and the packaged file produced byte-identical PNGs in the forest and on the coast at noon, sunset and night. Visual checks also covered rainfall, underwater terrain and a cave before and after placing torches. Horizon’s shader checker and the registry checker pinned at `ee172b7b26ebc080a62d0914363e5e3c4de68c84` both accepted the release.

SHA-256 of `intellgraded_shadderers-1.0.0.hshader`

```
74351445a83bd63dbfd25b0927dee35edaef8b2d13c278c2172714f8cf205936
```
