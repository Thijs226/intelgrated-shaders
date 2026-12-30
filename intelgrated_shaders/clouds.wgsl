// Smooth multi-octave volumetric cloud and noise helpers shared by [sky] and [material].
// Kept out of sun.wgsl so [vertex] stays completely free of texture reads.
//
// noise.png is a C2-quintic tileable 256x256 RGBA8 lookup:
//   R: ultra-smooth macro cumulus silhouettes (16x16 + 32x32)
//   G: puffy mid-frequency cloud billow fBm / water swells (32x32 + 64x64)
//   B: crisp feathered cloud edges & fine ripples (64x64 + 128x128)
//   A: strictly periodic anisotropic aurora curtain rays (64x16 + 128x32)

fn wind_at(xz: vec2<f32>) -> vec2<f32> {
    return xz * vec2<f32>(0.00052, 0.00048) + frame.time * vec2<f32>(0.0022, 0.00075);
}

fn wind_detail_at(xz: vec2<f32>) -> vec2<f32> {
    return xz * vec2<f32>(0.00145, 0.00138) + frame.time * vec2<f32>(0.0036, 0.0014);
}

// Smooth organic cumulus density at normalized layer height h in [0, 1].
// Zero floor/grid snapping: silhouettes are silky-smooth at native sky resolution.
fn cumulus_density(uv: vec2<f32>, uv_detail: vec2<f32>, h: f32, detailed: bool) -> f32 {
    let base_s = textureSampleLevel(noise, noise_sampler, uv, 0.0);
    // Gentle domain warp breaks straight lines and creates curling billowy lobes.
    let warp = (base_s.gb - vec2<f32>(0.5)) * 0.068;
    let shaped = textureSampleLevel(noise, noise_sampler, uv + warp, 0.0);

    var n = shaped.r * 0.62 + shaped.g * 0.38;
    if (detailed) {
        let fine = textureSampleLevel(noise, noise_sampler, uv_detail - warp * 0.85, 0.0);
        // High-frequency fBm softly feathers edges without breaking cloud cores.
        n = n * 0.78 + fine.b * 0.22;
        n -= (1.0 - shaped.r) * fine.g * 0.14;
    }

    let rain_boost = frame.rain * 0.16 + frame.thunder * 0.06;
    let threshold = 0.50 - rain_boost;
    let raw = smoothstep(threshold, threshold + 0.23, n);

    // Classic cumulus profile: flat condensation base, rounded billowing tops.
    let bottom = smoothstep(0.0, 0.20, h);
    let top = 1.0 - smoothstep(0.32 + raw * 0.55, 1.0, h);
    return raw * bottom * top;
}

// Fast single-layer density for Simple clouds or terrain cloud shadows.
fn cloud_shadow_density(xz: vec2<f32>) -> f32 {
    let s = textureSampleLevel(noise, noise_sampler, wind_at(xz), 0.0);
    let n = s.r * 0.62 + s.g * 0.38;
    let rain_boost = frame.rain * 0.16 + frame.thunder * 0.06;
    return smoothstep(0.50 - rain_boost, 0.72 - rain_boost, n);
}

// High-altitude wispy cirrus veil drifting slowly on its own wind.
fn cirrus_density(xz: vec2<f32>) -> f32 {
    let uv = xz * vec2<f32>(0.00028, 0.00052) + frame.time * vec2<f32>(0.0008, 0.0003);
    let s1 = textureSampleLevel(noise, noise_sampler, uv, 0.0);
    let warp = (s1.rg - vec2<f32>(0.5)) * 0.085;
    let s2 = textureSampleLevel(noise, noise_sampler, uv * 1.9 + warp + vec2<f32>(0.27, 0.61), 0.0);
    let streak = s1.g * 0.55 + s2.b * 0.45;
    return smoothstep(0.56, 0.86, streak);
}
