// Aperiodic smooth cloud noise helpers shared by [sky] and [material].
// Kept out of sun.wgsl so [vertex] stays completely free of texture reads.
//
// Why this never visibly repeats:
//   - Curved planetary shell projection keeps horizon rays finite (~1400 blocks max).
//   - Three octaves sample noise.png at incommensurable scales (1 : sqrt(3) : pi)
//     and non-orthogonal rotations with prime-like UV offsets, eliminating periodic tiling.
//
// noise.png is a C2-quintic tileable 256x256 RGBA8 lookup:
//   R: ultra-smooth macro cumulus silhouettes (16x16 + 32x32)
//   G: puffy mid-frequency cloud billow fBm / water swells (32x32 + 64x64)
//   B: crisp feathered cloud edges & fine ripples (64x64 + 128x128)
//   A: strictly periodic anisotropic aurora curtain rays (64x16 + 128x32)

const CLOUD_ROT_2 = mat2x2<f32>(0.80, -0.60, 0.60, 0.80);
const CLOUD_ROT_3 = mat2x2<f32>(-0.52, -0.854, 0.854, -0.52);
const CIRRUS_ROT = mat2x2<f32>(0.64, 0.768, -0.768, 0.64);

// Curved sky shell projection so clouds arc naturally down to the horizon
// without stretching flat-plane UVs across thousands of blocks.
fn cloud_plane_xz(v: vec3<f32>, altitude: f32) -> vec2<f32> {
    let ny = saturate(v.y);
    let one_m = 1.0 - ny;
    let curv = max(v.y, 0.0) + 0.16 * one_m * one_m;
    return frame.camera_position.xz + v.xz * (altitude / curv);
}

// Evaluate aperiodic cumulus density & rounded billow height at world XZ.
// Returns vec2(coverage, puff_height).
fn cumulus_field(xz: vec2<f32>, detailed: bool) -> vec2<f32> {
    let drift1 = frame.time * vec2<f32>(0.0014, 0.0005);
    let uv1 = xz * 0.00034 + drift1;
    let s1 = textureSampleLevel(noise, noise_sampler, uv1, 0.0);

    // Gentle domain warp breaks up straight iso-contours into natural curls.
    let warp = (s1.gb - vec2<f32>(0.5)) * 0.085;
    let uv2 = CLOUD_ROT_2 * (xz * 0.00034 * 1.73205) + vec2<f32>(0.37, 0.71) + drift1 * 1.37 + warp;
    let s2 = textureSampleLevel(noise, noise_sampler, uv2, 0.0);

    var n = s1.r * 0.56 + s2.g * 0.44;
    if (detailed) {
        let uv3 = CLOUD_ROT_3 * (xz * 0.00034 * 3.14159) + vec2<f32>(0.63, 0.19) + drift1 * 1.91 - warp * 0.75;
        let s3 = textureSampleLevel(noise, noise_sampler, uv3, 0.0);
        // Add crisp billowing edge detail without eroding solid cumulus interiors.
        n = n * 0.76 + s3.b * 0.24 - (1.0 - s1.r) * s3.g * 0.12;
    }

    let rain_boost = frame.rain * 0.16 + frame.thunder * 0.06;
    let thresh = 0.49 - rain_boost;
    let coverage = smoothstep(thresh, thresh + 0.24, n);
    let puff = smoothstep(thresh, thresh + 0.42, n);
    return vec2<f32>(coverage, puff);
}

// Fast matched optical density used for Beer-Powder sunward probes & terrain cloud shadows.
fn cloud_shadow_density(xz: vec2<f32>) -> f32 {
    let drift1 = frame.time * vec2<f32>(0.0014, 0.0005);
    let uv1 = xz * 0.00034 + drift1;
    let s1 = textureSampleLevel(noise, noise_sampler, uv1, 0.0);
    let uv2 = CLOUD_ROT_2 * (xz * 0.00034 * 1.73205) + vec2<f32>(0.37, 0.71) + drift1 * 1.37;
    let s2 = textureSampleLevel(noise, noise_sampler, uv2, 0.0);
    let n = s1.r * 0.56 + s2.g * 0.44;
    let rain_boost = frame.rain * 0.16 + frame.thunder * 0.06;
    return smoothstep(0.49 - rain_boost, 0.73 - rain_boost, n);
}

// Aperiodic high-altitude cirrus veil on an independent wind and irrational rotation.
fn cirrus_density(xz: vec2<f32>) -> f32 {
    let drift = frame.time * vec2<f32>(0.00075, 0.00028);
    let uv1 = CIRRUS_ROT * (xz * 0.00026) + vec2<f32>(0.19, 0.53) + drift;
    let s1 = textureSampleLevel(noise, noise_sampler, uv1, 0.0);
    let warp = (s1.rg - vec2<f32>(0.5)) * 0.09;
    let uv2 = CLOUD_ROT_2 * (xz * 0.00026 * 2.23607) + vec2<f32>(0.73, 0.11) + drift * 1.41 + warp;
    let s2 = textureSampleLevel(noise, noise_sampler, uv2, 0.0);
    return smoothstep(0.55, 0.86, s1.g * 0.52 + s2.b * 0.48);
}
