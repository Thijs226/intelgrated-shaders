// The choice indices are part of saved Horizon settings. Append new ones at the end.
override quality: u32 = 2u;
const POTATO = 0u;
const LOW = 1u;
const MEDIUM = 2u;
const HIGH = 3u;
const EXTRA_HIGH = 4u;
const ULTRA = 5u;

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

// How bright the moon is tonight: 1 at full moon, 0.08 at new. Naming
// frame.moon_phase is what makes the field exist (see the API reference).
// Phase runs 0 full to 4 new and back to 7 waxing gibbous.
fn moonlight() -> f32 {
    let p = f32(frame.moon_phase);
    let d = min(p, 8.0 - p);
    return 1.0 - 0.23 * d;
}

// Bilinear value noise with a smooth cubic interpolant.
// No noise textures, dependent reads or loops.
fn hash2(p: vec2<f32>) -> f32 {
    var v = fract(vec3<f32>(p.xyx) * vec3<f32>(0.1031, 0.11369, 0.13787));
    v += dot(v, v.yzx + vec3<f32>(19.19));
    return fract((v.x + v.y) * v.z);
}

fn noise2(p: vec2<f32>) -> f32 {
    let cell = floor(p);
    let u = fract(p);
    let t = u * u * (vec2<f32>(3.0) - 2.0 * u);
    let a = mix(hash2(cell), hash2(cell + vec2<f32>(1.0, 0.0)), t.x);
    let b = mix(hash2(cell + vec2<f32>(0.0, 1.0)), hash2(cell + vec2<f32>(1.0)), t.x);
    return mix(a, b, t.y);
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
    let coarse = noise2(q);
    let turned = vec2<f32>(q.x + q.y, q.x - q.y);
    let detail = noise2(turned * 1.63 + vec2<f32>(5.7, 3.8));
    // Detail erodes the thin parts most, so edges fray while cores stay solid.
    var coverage = mix(coarse, detail, 0.37) - (1.0 - coarse) * detail * 0.10;
    if (quality >= EXTRA_HIGH) {
        coverage += (noise2(p * 5.2) - 0.5) * 0.22;
    }
    return coverage + frame.rain * 0.16;
}

// A thinner, higher sheet on its own slower drift. Only the sky stage reads
// it, to lay over the main layer for depth.
fn clouds_high_at(p: vec2<f32>) -> f32 {
    let drift = p * 0.53 + vec2<f32>(frame.time * 0.006, 3.1);
    return noise2(drift) * 0.72 + noise2(drift * 2.9 + vec2<f32>(9.4, 1.7)) * 0.28;
}
