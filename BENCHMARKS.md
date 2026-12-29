# Intel graphics measurements

## Version 1.4.0

Not yet measured. No 1.4.0 frame times are claimed here; the Intel GPU test from 1.1.0 has not been rerun, and the new costs below say where the work sits, not what it costs on a GPU. Version 1.4.0 is the looks pass: leaves and plants sway in a new vertex stage (off on Potato, gentle on Low, full from Medium; shadows sway with them, since the stage draws the shadow map too), the Nether and the End get colour grades over their vanilla lighting (an ember grade below, a violet void grade in the End that follows its sky flash — the sky stage itself is Overworld-only in the API, so neither dimension can be given a pack sky or sun shadows), Medium's shadows go gentler in Mellow's manner, bright sky-lit surfaces get noon highlight protection so sand, snow and quartz keep their texture in full sun, Ultra's water reads the engine's half-resolution mirror, and the sky's noon goes a touch airier. Mob shadows now default on (the master shadow switch still gates everything). The manifest declares a GPU budget of 2.5 ms.

Static cost, from Horizon's own checker (`horizon-shader check`, default preset), before → after:

| Stage | Expressions | Texture reads |
| --- | ---: | ---: |
| sky (quarter resolution) | 767 → 779 | 0 → 0 |
| vertex (new) | — → 353 | — → 0 |
| material | 1650 → 1924 | 13 → 14 |

The one added texture read is the engine's water mirror, sampled once per water fragment on Ultra only. The vertex stage runs per terrain corner, not per fragment, and its branch on the preset is a compile-time override, so Potato pays nothing for it. Everything else is arithmetic: the dimension grades run only outside the Overworld, the highlight shoulder only on bright daylight surfaces.

Two honest warnings. First, the foliage vertex stage disables the Shadow Cache's stepped light: with shadows on, the terrain's shadow map is redrawn every frame instead of being kept while the light, scene and camera hold still. That is likely this version's largest real cost and it does not appear in the table above. Second, the water mirror exists because the material stage names it; the sampling branch is compile-time dead below Ultra, but if the engine still draws the mirror on lower presets, that is a further cost the table cannot show. Both need the on-PC test to settle.

### Optimisation notes (for the PC-side pass)

Written for whoever optimises this pack next on real hardware (agy/codex on the user's PC):

1. **The material stage is the main target.** It runs per fragment at full resolution and is the pack's largest stage (1924 expressions). Everything in it that can move to a lower frequency — per-vertex, per-frame, or a coarser grid — is worth more than micro-tuning what stays.
2. **Terrain cloud shade still evaluates `noise2` per fragment** (Extra High and up). A kept "world"-cache texture of cloud coverage, written once by a `[[before_world]]` pass and read by the material stage, would replace per-fragment noise with one fetch and add temporal stability. This is the biggest structural win available in the material stage.
3. **The sky's clouds cost 2–4 `noise2` calls at quarter resolution.** A baked, scrolled coverage texture (a `[[textures]]` PNG, or a kept texture the sky reads) is the biggest structural win in the sky stage — but keep the blocky silhouettes: sample it in a way that preserves the slab shapes, per the design principles in the README.
4. **Measure the shadow cost with foliage sway on before micro-tuning PCF.** The vertex stage's removal of Shadow Cache stepping (above) likely dwarfs the filter taps. If it does, consider whether sway should pause while the camera holds still, or accept the redraw and cut elsewhere.
5. **Shadow PCF could early-out by distance at 9 taps** (Extra High/Ultra): beyond some range the far taps agree; a distance-based tap reduction buys back filter cost where the eye can't see it.
6. **The per-frame scalar precompute was considered and skipped.** The shared time-of-day scalars (`day`, `copper`, `moonlight`, ~15 values) are cheap ALU recomputed per pixel; a `[[before_world]]` pass writing them to a kept buffer was the design, but `sun.wgsl` is shared with the vertex stage, which the API bars from reading kept resources, so the helpers must stay regardless and the buffer would only ever serve two of three stages — a second source of truth for a modest win. Revisit only if profiling shows the scalar math itself is hot.
7. **Vulkan trap:** runtime-indexed `const` arrays are re-stored per loop iteration in the SPIR-V translation. Use `var<private>` arrays or constant indices in any loop that indexes lookup data.
8. **Hard budget:** 24 000 expressions and 64 texture reads per stage (the checker's limits). The pack sits at 1924/14 in its largest stage; there is room, but spend it at quarter resolution or per-vertex before spending it per fragment.

Release checks so far: Horizon's shader checker accepted all six presets with shadows on and off (including the new vertex stage and material ids), and the packaged file passed `cargo horizon-mod check`. In-game captures and the Intel GPU test are still to run. SHA-256 of `intelgrated_shaders-1.4.0.hshader` is `7b70afe28c2c98a2ae9e2e5ddb6a67e93c14c63a7acd8bef426ddba0295ba2f9`.

## Version 1.3.0

Not yet measured. Version 1.3.0 is a polish pass over 1.2.0's look: dawn and dusk skies pool their colour around the sun's side of the horizon and gain a violet shoulder, the night zenith deepens, the sun and moon get two-lobe glows, the moon's halo, its path on water and the night fill on terrain follow the moon's phase, twilight splits terrain warm and cool, water takes its colour from its depth, distance mist starts at High and now tracks the frame's sky and fog colours, and the aurora dims under a full moon. No new passes, textures or options; the sky still runs at quarter resolution.

Static cost, from Horizon's own checker (`horizon-shader check`, default preset): the sky stage grew from 647 to 767 expressions with still 0 texture reads, and the material stage from 1493 to 1650 expressions with 12 to 13 texture reads. The single added read is the engine's opaque depth, sampled once per water fragment at High and above for the depth-based colour; everything else is arithmetic, most of it behind preset gates (the twilight split tone starts at Medium, the water depth and moon path and the mist at High). These counts say where the work sits, not what it costs on a GPU: no 1.3.0 frame times are claimed here, and the 1.2.0 warning below — expect a small regression until the same test is rerun — still stands.

Release checks so far: Horizon's shader checker accepted all six presets with shadows on and off, and the packaged file passed `cargo horizon-mod check`. In-game captures and the Intel GPU test are still to run. SHA-256 of `intelgrated_shaders-1.3.0.hshader` is `7220f007ae42fd5556c746e3042f3d9b7652f7508be91b6d4824d8ec58445d3b`.

## Version 1.2.0

Not yet measured. Version 1.2.0 reworks the cloud layer (chunkier shapes, shaded cores, a second higher sheet on Extra High and Ultra), adds a moonlit fill and a Medium-strength sun response on terrain, softens shadows with more filter taps on High and up, adds coloured shadows through water, glass and ice on Extra High and up, and makes the shadow map's resolution and entity casting player choices. The extra cost lands in the quarter-resolution sky stage and, only while shadows are on, in shadow sampling; expect a small regression against the 1.1.0 figures below until the same test is rerun. No 1.2.0 numbers are claimed here.

Release checks so far: Horizon's shader checker accepted all six presets with shadows on and off, and the packaged file passed `cargo horizon-mod check`. In-game captures and the Intel GPU test are still to run. SHA-256 of `intelgrated_shaders-1.2.0.hshader` is `ca1849a21b29486873b831d1bc44c3ec6c35140127ab759b95a28c04a0caa03f`.

## Version 1.1.0

These are single short offscreen runs on Intel Graphics RPL-S with Vulkan and Mesa 26.3.2. Another Horizon client shared the GPU. Use these numbers to compare the presets in this test. They do not predict performance on other machines or measure a regression against 1.0.1.

| Preset | Average FPS | Median GPU time | 95th percentile frame time |
| --- | ---: | ---: | ---: |
| Potato | 160.8 | 3.99 ms | 16.57 ms |
| Low | 150.9 | 4.38 ms | 16.99 ms |
| Medium | 137.4 | 4.70 ms | 17.60 ms |
| High | 133.5 | 5.02 ms | 17.76 ms |
| Extra High | 126.5 | 5.27 ms | 18.19 ms |
| Ultra | 109.7 | 6.18 ms | 19.29 ms |

[Measurements and frame counts](preset-measurements.csv)

### Test conditions

Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2. Native 1280 × 720 with 8 chunks of render and LOD distance, simulation distance 5 and brightness 0.5. VSync, idle throttling during play, frame generation, dynamic resolution, HDR, MSAA, TAA, FXAA and ray tracing were off. Sun and moon shadows were off. Sliders stayed at their defaults.

Horizon MCP opened a separate creative world with seed 5 in spectator mode. The test used `HORIZON_STILL=1` and `HORIZON_SHADER_PACK_TIMING=1`. The coast view used `tp @s -549.5 66 212.5 105 3`, clear weather and time 12250. After selecting each preset through General and closing the menus, the harness used `game_bench` for 3.5 seconds with the FPS setting at 260.

### Release checks

- The packaged 1.1.0 release produced six distinct captures at each of noon, sunset and night. Animation, rain, underwater views and a shadow cast by a pillar were also checked in-game.
- The Horizon shader checker accepted all six presets with shadows both on and off. The pinned registry checker accepted the packaged file.
- SHA-256 of `intelgrated_shaders-1.1.0.hshader` is `19ce6e2e91d30edd31ff8093100b5a5b1401058890526118d29099f8555028e9`.

## Earlier release · 1.0.1

Intelgrated Shaders 1.0.1 ran at **176–188 FPS** in three fixed scenes. These are short offscreen measurements on one machine. Windowed play, chunk generation and other Intel GPUs can give different results.

| View | Pack off, FPS | First prototype, FPS | Release, FPS | Release median GPU time | Release 95th percentile frame time |
| --- | ---: | ---: | ---: | ---: | ---: |
| Forest at noon | 315.6 | 166.8 | 175.6 | 4.93 ms | 7.36 ms |
| Coast at noon | 317.5 | 177.1 | 188.2 | 4.52 ms | 6.44 ms |
| Coast at sunset | 339.7 | 152.5 | 184.0 | 4.58 ms | 6.61 ms |
| Coastal flight | 351.7 | — | 199.0 | 4.23 ms | 6.54 ms |

[Measurements and frame counts](measurements.csv)

The earlier 1.0.0 build used the same WGSL under a different name. Its three fixed views ran at 169–181 FPS. Version 1.0.1 changed only the manifest inside the pack. Test results vary slightly between runs.

### What changed

The first prototype shaded the sky at full resolution and used general power functions to shape the highlights. The release computes the gradient at 320 × 180 for a 1280 × 720 frame and uses multiplication for the highlight curves. The sky stage dropped from 0.768 to 0.060 ms at sunset. Total median GPU time in that view went from 5.26 to 4.58 ms. These timings include other differences between builds and normal run-to-run variation. The sky timer covers the shader stage alone.

### Reproduce the views

Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2. Linux, Intel(R) Graphics (RPL-S), Vulkan, Mesa 26.3.2. Native 1280 × 720, 8 chunks of render and LOD distance, simulation distance 5, brightness 0.5. VSync, idle throttling during play, frame generation, dynamic resolution, HDR, MSAA, TAA, FXAA, ray tracing and vignette were off. Clouds were on.

1. Launch offscreen with Horizon MCP, `HORIZON_STILL=1` and `HORIZON_SHADER_PACK_TIMING=1`. Open a fresh creative world with seed 5. Switch to spectator, hide the HUD and keep the weather clear.
2. Keep the world frozen for the fixed scenes. Set the time, teleport to the pose below and wait for chunks to finish loading. Close menus and let the view settle for three seconds.
3. Use `game_bench` for four seconds per scene. Repeat with the pack enabled at its default settings. Each cell reports a single run. FPS is the number of frames divided by elapsed time.

| View | X | Y | Z | Yaw | Pitch | Time in ticks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Forest | 13.5 | 68 | -13.5 | 90 | 0 | 6000 |
| Coast at noon | -556.5 | 67 | 212.5 | 90 | 9 | 6000 |
| Coast at sunset | -556.5 | 67 | 212.5 | 90 | 9 | 11900 |

For the flight, stay at the coastal player position, unfreeze the world and reset the time to 11900. Use `game_camera_path` with the five keyframes below. Reset `game_stats` just before playback and read it immediately afterwards. Both samples cover about 8.3 seconds, including the MCP calls around the eight-second path. Only the camera moves, so this measures rendering over loaded terrain.

| Seconds | X | Y | Z | Yaw | Pitch |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | -551 | 68 | 226 | 91 | 9 |
| 2 | -563 | 71 | 222 | 102 | 17 |
| 4 | -576 | 76 | 216 | 124 | 23 |
| 6 | -592 | 80 | 209 | 148 | 30 |
| 8 | -605 | 78 | 201 | 170 | 24 |

### Release checks

The source directory and the packaged file produced byte-identical PNGs in the forest and on the coast at noon, sunset and night. Visual checks also covered rainfall, underwater terrain and a cave before and after placing torches. Horizon’s shader checker and the registry checker pinned at `ee172b7b26ebc080a62d0914363e5e3c4de68c84` both accepted the release.

SHA-256 of `intelgrated_shaders-1.0.1.hshader`

```
a18c5127c4d570f0954ab0d6df3b7efcfc4ee32e77018ae60dde242448500351
```
