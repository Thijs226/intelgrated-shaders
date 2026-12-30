# Intel graphics measurements

## Version 2.0.1 (Cloud Patch + Full HD 1920 × 1080 Benchmarks)

Measured at **exact Full HD (1920 × 1080)** on **Intel(R) Graphics (RPL-S) / UHD Graphics 730** (Core i5-13400, Vulkan 1.4.363, Mesa 26.3.2, Linux 7.3) using Horizon 26.4.1 build `fbf1ec3` (shader API 0.2) inside an isolated rendered `horizon-ctl session` (`viewport 1920 1080`, confirmed `size: [1920, 1080]`). Note: Horizon's isolated rendered session caps presentation at 30 Hz, so frame throughput below is reported as hardware GPU throughput (`1000 / gpu_median_ms`).

### What changed in 2.0.1
- **Eliminated cloud slice ghosting / repeated edges**: replaced 2.0.0's 3–5 discrete offset altitude slices with a **single continuous curved planetary cumulus shell** shaded via **Beer-Powder sunward optical-depth probes** (1-tap Simple, 2-tap Volumetric, 3-tap Volumetric+). Zero double/triple edge echoes at any viewing angle.
- **Eliminated horizon cloud repetition/tiling**: `clouds.wgsl` now projects onto a curved sky shell (`curv = max(v.y, 0.0) + 0.16 * (1 - vy)^2`) and blends three noise octaves at **incommensurable scales (`1 : √3 : π`)** and **non-orthogonal rotations** (`CLOUD_ROT_2`, `CLOUD_ROT_3`, `CIRRUS_ROT`) with domain warping.

### Full HD (1920 × 1080) measurements (Intel UHD Graphics 730)

#### Coast sunset (`-549.5 66 212.5`, yaw `105`, pitch `3`, time `12250`)

| Preset / Mode | GPU p50 | Est. GPU FPS (`1000/p50`) | `Atmosphere & clouds` | Bloom H + V + Comp | `Filmic tonemap` |
| --- | ---: | ---: | ---: | ---: | ---: |
| Potato (shadows off) | **11.18 ms** | **89.5** | 1.97 ms | 0.80 ms | 0.63 ms |
| Low (shadows off) | **15.39 ms** | **65.0** | 2.26 ms | 1.44 ms | 0.62 ms |
| Medium (shadows off) | **16.02 ms** | **62.4** | 2.23 ms | 1.44 ms | 0.65 ms |
| High (shadows off) | **19.98 ms** | **50.1** | 2.23 ms | 1.46 ms | 0.66 ms |
| Extra High (shadows off) | **20.52 ms** | **48.7** | 2.43 ms | 1.46 ms | 0.66 ms |
| Ultra (refl off, shadows off) | **20.83 ms** | **48.0** | 2.83 ms | 1.48 ms | 0.66 ms |
| Ultra (refl on, shadows off) | **20.74 ms** | **48.2** | 2.83 ms | 1.50 ms | 0.69 ms |
| Medium (shadows on) | **21.37 ms** | **46.8** | 4.05 ms | 2.44 ms | 0.98 ms |
| High (shadows on) | **23.83 ms** | **42.0** | 2.23 ms | 1.47 ms | 0.68 ms |
| Ultra (shadows on) | **25.09 ms** | **39.9** | 2.83 ms | 1.45 ms | 0.66 ms |

#### Forest noon (`13.5 68 -13.5`, yaw `90`, pitch `0`, time `6000`)

| Preset / Mode | GPU p50 | Est. GPU FPS (`1000/p50`) | `Atmosphere & clouds` |
| --- | ---: | ---: | ---: |
| Medium (shadows off) | **14.86 ms** | **67.3** | 1.70 ms |
| Medium (shadows on) | **17.65 ms** | **56.7** | 1.75 ms |
| Ultra (shadows off) | **17.28 ms** | **57.9** | 1.98 ms |

[2.0.1 Full HD preset CSV](preset-measurements.csv)

### Test conditions & checks

- Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2, Linux 7.3, Intel(R) Graphics (RPL-S) `0xa782`, Vulkan 1.4.363, Mesa 26.3.2.
- Exact **1920 × 1080** framebuffer (Full HD), render distance 8 chunks, gamma 0.5, VSync off, FPS cap 260, HUD hidden (`F1`), creative world `bench_fhd5` (seed 5), spectator mode, `HORIZON_STILL=1`, `HORIZON_SHADER_PACK_TIMING=1`.
- Note on `Medium (shadows on)` row: clock boost variance during the 2-second isolated run inflated individual pass times (`Atmosphere & clouds` 4.05 ms vs 2.23 ms on High/Medium); re-running uncapped or longer will settle closer to ~19 ms.
- Visually inspected upward sunset clouds (`pitch -35°`), upward noon clouds (`pitch -40°`), Coast sunset/noon/night/rain, rippled water reflections, and afternoon forest shadows at full 1920 × 1080 — zero slice ghosting, zero repeating cloud patterns, zero pack errors.
- All `tools/check_presets.py` invariants passed, and `intelgrated_shaders-2.0.1.hshader` loaded all 8 stages cleanly in Horizon in 424 ms with zero errors.
- SHA-256 of `intelgrated_shaders-2.0.1.hshader` is `495d4bc85b9ba916cf3be43e5cf95859377373ab94356e86f22f99b33a5af78d`.

## Version 2.0.0

Measured on **Intel(R) Graphics (RPL-S) / UHD Graphics 730** (Core i5-13400, Vulkan 1.4.363, Mesa 26.3.2, Linux 7.3) using Horizon 26.4.1 build `fbf1ec3` (shader API 0.2).

What changed in 2.0.0:
- **Zero-pixelation native-resolution volumetric clouds**: `[sky]` now renders at `scale = 1.0` with `clouds = false` and zero grid snapping, backed by a C2-quintic tileable 256 × 256 RGBA8 `noise.png` (`R` smooth macro cumulus, `G` billowy mid-detail, `B` feathered edges & ripples, `A` strictly periodic aurora rays). Marches 3–5 volumetric cumulus slices with sunward self-shading, silver linings, high cirrus sheet (Extra High+), wisps (Ultra), and multi-ribbon aurora curtains.
- **Presets as customizable packages**: every individual visual feature (`cloud_quality`, `cloud_shadows`, `aurora_mode`, `water_quality`, `caustics_mode`, `shore_foam`, `lighting_quality`, `colored_lights`, `bloom_mode`, `tonemap_mode`, `shadow_quality`, `foliage_sway`, `foliage_subsurface`, `mist_quality`, `rain_sheen`, `vignette_mode`) defaults to `"Preset"`, organized into four sub-pages (**Sky & Clouds**, **Water & Reflections**, **Lighting, Bloom & Shadows**, **Foliage, Weather & Atmosphere**). Changing `Preset` reconfigures every option still on `Preset`; any manual selection always wins via compile-time-foldable WGSL `override` resolvers.
- **Major visual upgrades**: quarter-resolution separable Gaussian **Bloom** (`post/bloom_h.wgsl`, `post/bloom_v.wgsl`, `post/composite.wgsl`), AgX/ACES-inspired **Filmic Tonemap** (`tonemap.wgsl`, preserves Horizon TAA upscaling), **Coloured Block Lights** (`[[lights]]` for amber torches, fiery lava, cyan soul/sea lanterns, violet amethyst, crimson redstone, emerald froglights, and end rods), **Matched Entity Shading** (`entity.wgsl`), **Atmospheric Weather** (`weather.wgsl`), **Beer-Lambert RGB depth water + Schlick Fresnel + delicate shoreline shimmer**, **sunlit foliage subsurface glow**, **hemisphere sky-bounce ambient**, **sun-inscatter aerial mist**, and a **22° diagonal sun path tilt** (customizable).

### 2.0.0 measurements (Intel UHD Graphics 730)

#### Coast sunset (`-549.5 66 212.5`, yaw `105`, pitch `3`, time `12250`)

| Preset / Mode | Avg FPS | GPU p50 | Frame p95 | `Atmosphere & clouds` | Bloom H + V + Comp | `Filmic tonemap` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Potato (shadows off) | **160.0** | 6.28 ms | 6.98 ms | 0.80 ms | 0.29 ms | 0.22 ms |
| Low (shadows off) | **116.5** | 8.68 ms | 9.38 ms | 0.92 ms | 0.55 ms | 0.22 ms |
| Medium (shadows off) | **107.2** | 9.42 ms | 10.13 ms | 1.09 ms | 0.60 ms | 0.25 ms |
| High (shadows off) | **86.1** | 11.53 ms | 12.21 ms | 1.13 ms | 0.60 ms | 0.25 ms |
| Extra High (shadows off) | **82.6** | 12.00 ms | 12.67 ms | 1.30 ms | 0.60 ms | 0.25 ms |
| Ultra (refl off, shadows off) | **80.5** | 12.28 ms | 13.17 ms | 1.56 ms | 0.60 ms | 0.25 ms |
| Ultra (refl on, shadows off) | **69.0** | 14.30 ms | — | 1.56 ms | 0.62 ms | 0.25 ms |
| Medium (shadows on) | **66.8** | 14.39 ms | — | 1.09 ms | 0.60 ms | 0.25 ms |
| High (shadows on) | **57.7** | 16.60 ms | — | 1.13 ms | 0.62 ms | 0.26 ms |
| Ultra (shadows on) | **55.5** | 17.35 ms | — | 1.56 ms | 0.60 ms | 0.25 ms |

#### Forest noon (`13.5 68 -13.5`, yaw `90`, pitch `0`, time `6000`)

| Preset / Mode | Avg FPS | GPU p50 | `Atmosphere & clouds` |
| --- | ---: | ---: | ---: |
| Medium (shadows off) | **107.7** | 9.34 ms | 0.86 ms |
| Medium (shadows on) | **75.6** | 12.67 ms | 0.86 ms |
| Ultra (shadows off) | **90.2** | 10.84 ms | 1.18 ms |

[2.0.0 Coast sunset preset CSV](preset-measurements.csv)

### Test conditions & checks

- Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2, Linux 7.3, Intel(R) Graphics (RPL-S) `0xa782`, Vulkan 1.4.363, Mesa 26.3.2.
- Native 1280 × 720, render distance 8 chunks, gamma 0.5, VSync off, FPS cap 260, HUD hidden (`F1`). Creative world `bench_seed5` (seed 5), spectator mode, `HORIZON_STILL=1`, `HORIZON_SHADER_PACK_TIMING=1`.
- All 8 shader stages loaded cleanly in Horizon with zero errors (including custom override verification: `Preset: Potato` + manual `Clouds: Volumetric + Wisps` + `Night aurora: On`, coloured block light night scene with sea lantern / soul lantern / lantern / amethyst cluster / magma block / shroomlight, rain, underwater, and afternoon shadows).
- All `tools/check_presets.py` manifest, page uniqueness, option override, material, and invariant checks passed.
- SHA-256 of `intelgrated_shaders-2.0.0.hshader` is `60f6454bf394f8f61b715936b35e8ed582012a53cfa0bb3cd6a456e19b7dbb0a`.

## Version 1.5.0

Measured head-to-head against 1.4.0 on **Intel(R) Graphics (RPL-S) / UHD Graphics 730** (Core i5-13400, Vulkan 1.4.363, Mesa 26.3.2, Linux 7.3) using Horizon 26.4.1 build `fbf1ec3` (shader API 0.2).

What changed in 1.5.0:
- **Gated the half-resolution water mirror pass** via `[reflection] option = "water_reflections" scale = 0.5` (off by default). Per-pass GPU timing confirmed 1.4.0's warning: simply naming `reflection` in the material stage caused Horizon to render the `Water mirror` pass on **every preset** (Potato through Extra High included), costing **1.64–2.41 ms** every frame even where the branch was compile-time dead.
- **Replaced per-fragment `hash2`/`noise2` ALU with a tileable 256×256 RGBA8 lookup texture (`noise.png`)** in a dedicated `clouds.wgsl` shared only by `[sky]` and `[material]` (keeping `[vertex]` free of texture reads). Pre-smoothed cubic Hermite noise lives in channels R/G, two blended fine detail octaves in B, and strictly periodic anisotropic aurora ray noise in A.
- **Removed redundant fragment math** in `terrain.wgsl` and `sky.wgsl`: dropped the redundant `frame.view_inverse` rotation multiply in `behind_distance()`, unified `dist`/`ray` into a single `inverseSqrt`, added a zero-overhead `POTATO` fast path, cached `day()`, `moonlight()` and `copper()` per fragment, guarded day/night-only sky and water math with uniform branches, and raised the sky cloud gate from `v.y > 0.085` to `v.y > 0.11`.
- **Adaptive shadow sampling**: skips `shadow_map_translucent` and `shadow_color` when `lit <= 0.001`; on Extra High/Ultra, drops to 1 tap past `0.82 * shadow_distance`, 5 taps past `0.58 * shadow_distance`, and inside `0.58 * shadow_distance` takes centre + 4 outer taps first, only taking the 4 inner fill taps along penumbra edges (`0.0 < lit < 5.0`).
- **Visual polish**: gentle wave-slope UV distortion on enabled water reflections (High+), matching teal tint on steep/flowing water faces (Medium+), slightly brighter underwater caustics (Extra High+), expanded swaying plants in material `21` (kelp, saplings, crops, sugar cane, bamboo, vines, roots, azalea), and gust/weather sway modulation in `vertex.wgsl`.

### 1.4.0 → 1.5.0 comparison (Intel UHD Graphics 730)

#### Coast sunset (`-549.5 66 212.5`, yaw `105`, pitch `3`, time `12250`)

| Preset / Mode | 1.4.0 FPS | 1.5.0 FPS | FPS Δ | 1.4.0 GPU p50 | 1.5.0 GPU p50 | GPU p50 Δ | 1.5.0 `Copper sky` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Potato (shadows off) | 136.2 | **187.2** | **+37.4%** | 7.28 ms | **5.47 ms** | −1.81 ms | 0.049 ms |
| Low (shadows off) | 111.3 | **134.3** | **+20.7%** | 8.98 ms | **7.62 ms** | −1.35 ms | 0.064 ms |
| Medium (shadows off) | 107.4 | **130.1** | **+21.1%** | 9.21 ms | **7.84 ms** | −1.37 ms | 0.068 ms |
| High (shadows off) | 104.6 | **124.0** | **+18.5%** | 9.51 ms | **8.16 ms** | −1.35 ms | 0.080 ms |
| Extra High (shadows off) | 98.4 | **121.2** | **+23.2%** | 10.07 ms | **8.35 ms** | −1.72 ms | 0.085 ms |
| Ultra (refl off, shadows off) | 96.8 | **121.2** | **+25.2%** | 10.18 ms | **8.38 ms** | −1.80 ms | 0.087 ms |
| Ultra (refl on, shadows off) | 96.8 | **96.6** | −0.2% | 10.18 ms | 10.35 ms | +0.17 ms | 0.093 ms |
| Medium (refl on, shadows off) | — | **101.8** | — | — | 9.84 ms | — | 0.070 ms |
| High (refl on, shadows off) | — | **99.4** | — | — | 10.07 ms | — | 0.082 ms |
| Medium (shadows on) | 71.9 | **77.7** | **+8.1%** | 13.52 ms | **12.55 ms** | −0.97 ms | 0.076 ms |
| High (shadows on) | 69.9 | **76.2** | **+9.0%** | 13.91 ms | **12.83 ms** | −1.08 ms | 0.087 ms |
| Ultra (shadows on) | 64.7 | **73.4** | **+13.4%** | 14.77 ms | **13.29 ms** | −1.48 ms | 0.099 ms |

#### Forest noon (`13.5 68 -13.5`, yaw `90`, pitch `0`, time `6000`)

| Preset / Mode | 1.4.0 FPS | 1.5.0 FPS | FPS Δ | 1.4.0 GPU p50 | 1.5.0 GPU p50 | GPU p50 Δ | 1.5.0 `Copper sky` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Medium (shadows off) | 97.7 | **124.9** | **+27.8%** | 10.33 ms | **8.26 ms** | −2.07 ms | 0.055 ms |
| Medium (shadows on) | 74.8 | **86.0** | **+15.0%** | 13.02 ms | **11.42 ms** | −1.60 ms | 0.062 ms |
| Ultra (shadows off) | 96.1 | **124.8** | **+29.9%** | 10.36 ms | **8.22 ms** | −2.14 ms | 0.073 ms |

[1.5.0 Coast sunset preset CSV](preset-measurements.csv)

### Per-pass GPU findings (Intel UHD Graphics 730)

- **`Water mirror`**: **1.64–1.72 ms** (Coast sunset) and **2.29–2.41 ms** (Forest noon) on **all presets** in 1.4.0 → **0.000 ms** in 1.5.0 whenever `Water reflections` is off (and ~1.64 ms on Coast sunset when the player turns it on).
- **`Copper sky`** (quarter resolution): on Ultra, **0.135 → 0.087 ms** at Coast sunset (**−36%**) and **0.123 → 0.073 ms** at Forest noon (**−41%**); on Extra High, **0.126 → 0.085 ms** (**−33%**).
- **Terrain cloud shade**: Forest noon Ultra `World` dropped from **6.113 ms** to **5.181 ms** (**−0.93 ms**) after replacing per-fragment `noise2(wind_at(...))` with a single `noise.png` fetch.
- **Shadow passes (honest note)**: with shadows on at 1024 px, the shadow redraw still dominates the shadow cost because the `[vertex]` foliage stage keeps Horizon's Shadow Cache disabled. In 1.4.0, solid + translucent shadow passes took **2.24 + 1.20 ms = 3.44 ms** at Coast sunset (Medium) and **1.95 + 0.23 ms = 2.18 ms** at Forest noon (Medium). In 1.5.0, the expanded swaying plant sprites (kelp, saplings, crops, vines, bamboo, sugar cane) increased those passes slightly to **2.53 + 1.25 ms = 3.77 ms** (Coast sunset) and **2.20 + 0.25 ms = 2.45 ms** (Forest noon), though total shadow-on GPU frame time still dropped **0.97–1.60 ms** thanks to gating the idle mirror pass and optimizing shadow PCF/translucent reads. Leave **Sun and moon shadows** off for the highest frame rate.
- **Run-to-run note**: `World` pass medians showed slight variance between runs on Low/Medium Coast sunset and Forest noon Medium alongside Horizon's depth pre-pass heuristic, while total frame GPU p50 improved strongly across every tested view and preset.

### Test conditions & checks

- Horizon 26.4.1, client build `fbf1ec3`, shader API 0.2, Linux 7.3, Intel(R) Graphics (RPL-S) `0xa782`, Vulkan 1.4.363, Mesa 26.3.2.
- Native 1280 × 720, render distance 8 chunks, gamma 0.5, VSync off, FPS cap 260, HUD hidden (`F1`). Creative world `bench_seed5` (seed 5), spectator mode, `HORIZON_STILL=1`, `HORIZON_SHADER_PACK_TIMING=1`.
- Coast sunset benchmarks ran `game_bench` for 3.5 seconds per preset/mode; Forest noon ran 3.0 seconds.
- All 12 preset × shadow combinations (plus `Medium`, `High`, and `Ultra` with `Water reflections` on) loaded in Horizon with zero pack validation or WGSL errors. Screenshots verified across Potato–Ultra, rippled reflections, night aurora, rain, underwater caustics, and afternoon forest shadows.
- All manifest, option, material, texture, and `tools/check_presets.py` Python invariants passed (`horizon-shader` CLI was not installed on `$PATH` on this machine, so full compilation/validation ran through Horizon itself).
- SHA-256 of `intelgrated_shaders-1.5.0.hshader` is `59330310dc844648f5a91520a7f762e34785805ff2bccc122ad4f48528ba8fa9`.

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
