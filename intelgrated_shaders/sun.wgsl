// The choice indices are part of saved Horizon settings. Append new ones at the end.
override quality: u32 = 2u;
const POTATO = 0u;
const LOW = 1u;
const MEDIUM = 2u;
const HIGH = 3u;
const EXTRA_HIGH = 4u;
const ULTRA = 5u;

// Individual feature overrides. 0u ("Preset") inherits the value from `quality`;
// any non-zero index overrides that single feature independently on any preset.
override cloud_quality: u32 = 0u;
override cloud_shadows: u32 = 0u;
override aurora_mode: u32 = 0u;
override water_quality: u32 = 0u;
override caustics_mode: u32 = 0u;
override shore_foam: u32 = 0u;
override lighting_quality: u32 = 0u;
override colored_lights: u32 = 0u;
override bloom_mode: u32 = 0u;
override tonemap_mode: u32 = 0u;
override shadow_quality: u32 = 0u;
override foliage_sway: u32 = 0u;
override foliage_subsurface: u32 = 0u;
override mist_quality: u32 = 0u;
override rain_sheen: u32 = 0u;
override vignette_mode: u32 = 0u;

override sky_strength: f32 = 1.0;
override light_strength: f32 = 1.0;
override water_strength: f32 = 1.0;
override bloom_strength: f32 = 1.0;
override cast_shadows: bool = false;
override water_reflections: bool = false;

// --- Compile-time-foldable Preset Resolvers ---

// 1=Off, 2=Simple, 3=Volumetric, 4=Volumetric+HighSheet, 5=Volumetric+Wisps
fn eff_clouds() -> u32 {
    if (cloud_quality != 0u) { return cloud_quality; }
    if (quality == POTATO) { return 1u; }
    if (quality == LOW) { return 2u; }
    if (quality == MEDIUM || quality == HIGH) { return 3u; }
    if (quality == EXTRA_HIGH) { return 4u; }
    return 5u;
}

// 1=Off, 2=Soft, 3=Full
fn eff_cloud_shadows() -> u32 {
    if (cloud_shadows != 0u) { return cloud_shadows; }
    if (quality <= HIGH) { return 1u; }
    if (quality == EXTRA_HIGH) { return 2u; }
    return 3u;
}

fn eff_aurora() -> bool {
    if (aurora_mode != 0u) { return aurora_mode == 2u; }
    return quality == ULTRA;
}

// 1=Vanilla, 2=Tinted, 3=Glints, 4=Waves+Depth, 5=Waves+Depth+Ripples
fn eff_water() -> u32 {
    if (water_quality != 0u) { return water_quality; }
    if (quality == POTATO) { return 1u; }
    if (quality == LOW) { return 2u; }
    if (quality == MEDIUM) { return 3u; }
    if (quality == HIGH) { return 4u; }
    return 5u;
}

fn eff_caustics() -> bool {
    if (caustics_mode != 0u) { return caustics_mode == 2u; }
    return quality >= EXTRA_HIGH;
}

fn eff_shore_foam() -> bool {
    if (shore_foam != 0u) { return shore_foam == 2u; }
    return quality >= HIGH;
}

// 1=Vanilla, 2=Soft, 3=Balanced, 4=Rich
fn eff_lighting() -> u32 {
    if (lighting_quality != 0u) { return lighting_quality; }
    if (quality == POTATO) { return 1u; }
    if (quality == LOW) { return 2u; }
    if (quality == MEDIUM) { return 3u; }
    return 4u;
}

fn eff_colored_lights() -> bool {
    if (colored_lights != 0u) { return colored_lights == 2u; }
    return quality >= LOW;
}

fn eff_bloom() -> f32 {
    if (bloom_mode == 1u) { return 0.0; }
    if (bloom_mode == 2u) { return 0.40; }
    if (bloom_mode == 3u) { return 0.72; }
    if (bloom_mode == 4u) { return 1.05; }
    if (quality == POTATO) { return 0.0; }
    if (quality == LOW) { return 0.35; }
    if (quality == MEDIUM) { return 0.62; }
    if (quality == HIGH) { return 0.78; }
    if (quality == EXTRA_HIGH) { return 0.92; }
    return 1.05;
}

// 1=Off (Linear), 2=Crisp Filmic, 3=Vibrant Filmic
fn eff_tonemap() -> u32 {
    if (tonemap_mode != 0u) { return tonemap_mode; }
    if (quality == POTATO) { return 1u; }
    if (quality == LOW) { return 2u; }
    return 3u;
}

// 1=Sharp (1-tap), 2=Soft (5-tap), 3=Smooth (9-tap + coloured)
fn eff_shadow_filter() -> u32 {
    if (shadow_quality != 0u) { return shadow_quality; }
    if (quality <= MEDIUM) { return 1u; }
    if (quality == HIGH) { return 2u; }
    return 3u;
}

// 1=Off, 2=Gentle, 3=Breeze
fn eff_foliage_sway() -> u32 {
    if (foliage_sway != 0u) { return foliage_sway; }
    if (quality == POTATO) { return 1u; }
    if (quality == LOW) { return 2u; }
    return 3u;
}

fn eff_foliage_subsurface() -> bool {
    if (foliage_subsurface != 0u) { return foliage_subsurface == 2u; }
    return quality >= HIGH;
}

// 1=Off, 2=Light, 3=Full
fn eff_mist() -> u32 {
    if (mist_quality != 0u) { return mist_quality; }
    if (quality <= LOW) { return 1u; }
    if (quality <= HIGH) { return 2u; }
    return 3u;
}

fn eff_rain_sheen() -> bool {
    if (rain_sheen != 0u) { return rain_sheen == 2u; }
    return quality >= HIGH;
}

fn eff_vignette() -> f32 {
    if (vignette_mode == 1u) { return 0.0; }
    if (vignette_mode == 2u) { return 0.14; }
    if (vignette_mode == 3u) { return 0.24; }
    if (quality <= LOW) { return 0.0; }
    if (quality <= HIGH) { return 0.12; }
    return 0.18;
}

// --- Shared Math Helpers ---

fn day() -> f32 {
    return saturate(frame.sun_direction.y * 3.4 + 0.51);
}

fn copper() -> f32 {
    let y = frame.sun_direction.y;
    return saturate(min(1.38 - y * 2.85, 0.80 + y * 4.4)) * (1.0 - frame.rain);
}

fn fourth(x: f32) -> f32 {
    let xx = x * x;
    return xx * xx;
}

fn luminance(c: vec3<f32>) -> f32 {
    return dot(c, vec3<f32>(0.2126, 0.7152, 0.0722));
}

fn fresnel_schlick(cos_theta: f32, f0: f32) -> f32 {
    let m = saturate(1.0 - cos_theta);
    let m2 = m * m;
    return f0 + (1.0 - f0) * m2 * m2 * m;
}

// How bright the moon is tonight: 1 at full moon, 0.08 at new.
fn moonlight() -> f32 {
    let p = f32(frame.moon_phase);
    let d = min(p, 8.0 - p);
    return 1.0 - 0.23 * d;
}
