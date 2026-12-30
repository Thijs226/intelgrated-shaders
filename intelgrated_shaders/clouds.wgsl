// Texture-backed cloud and noise helpers shared by the sky and material stages.
// Kept out of sun.wgsl so the vertex stage stays completely free of texture reads.
// noise.png is a tileable 256x256 RGBA8 lookup with 32 periodic cubic value cells
// across [0, 1] UV in R and G, two-octave fine detail in B, and anisotropic
// aurora ray noise in A.
const NOISE_SCALE: f32 = 1.0 / 32.0;

fn noise_rgba(p: vec2<f32>) -> vec4<f32> {
    return textureSampleLevel(noise, noise_sampler, p * NOISE_SCALE, 0.0);
}

// Project the sky and its moving shade into the same horizontal plane.
fn wind_at(xz: vec2<f32>) -> vec2<f32> {
    return xz * vec2<f32>(0.017, 0.023) + frame.time * vec2<f32>(0.011, 0.003);
}

fn clouds_at(p: vec2<f32>) -> f32 {
    // Part of the sample position snaps to a coarse grid, so the shapes keep
    // flat sides and chunky corners: slabs, as Minecraft clouds are, with the
    // un-snapped part left to break the grid up.
    let cell = (floor(p * 1.6) + 0.5) / 1.6;
    let q = mix(p, cell, 0.42);
    let coarse = noise_rgba(q).r;
    let turned = vec2<f32>(q.x + q.y, q.x - q.y);
    let dtex = noise_rgba(turned * 1.63 + vec2<f32>(5.7, 3.8));
    let detail = dtex.g;
    // Detail erodes the thin parts most, so edges fray while cores stay solid.
    var coverage = mix(coarse, detail, 0.37) - (1.0 - coarse) * detail * 0.10;
    if (quality >= EXTRA_HIGH) {
        // Channel B already carries two blended fine octaves, avoiding an extra fetch.
        coverage += (dtex.b - 0.5) * 0.22;
    }
    return coverage + frame.rain * 0.16;
}

// A thinner, higher sheet on its own slower drift. Only the sky stage reads
// it, to lay over the main layer for depth.
fn clouds_high_at(p: vec2<f32>) -> f32 {
    let drift = p * 0.53 + vec2<f32>(frame.time * 0.006, 3.1);
    let s = noise_rgba(drift);
    return s.g * 0.72 + s.b * 0.28;
}
