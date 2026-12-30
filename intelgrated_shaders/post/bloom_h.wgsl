// Quarter-resolution bright-pass extraction and unrolled 7-tap horizontal Gaussian blur.

fn bloom_sample(uv: vec2<f32>) -> vec3<f32> {
    let c = textureSampleLevel(scene_color, linear_sampler, uv, 0.0).rgb;
    let is_sky = depth_at(uv) == 0.0;
    let lum = luminance(c);
    // Soft-knee threshold protects ordinary daylight sky from washing out while
    // letting the sun disc, sunset glow, lava, lanterns, and glints bloom cleanly.
    let threshold = select(0.70, 1.05, is_sky);
    let soft = max(lum - threshold, 0.0);
    let weight = (soft / (soft + 0.55)) * select(1.0, 0.34, is_sky);
    return min(c * weight, vec3<f32>(3.0));
}

fn post(input: PostInput) -> vec4<f32> {
    if (eff_bloom() * bloom_strength <= 0.001) {
        return vec4<f32>(0.0);
    }
    let texel = vec2<f32>(4.0) / frame.resolution;
    var sum = bloom_sample(input.uv) * 0.227027;
    sum += bloom_sample(input.uv + vec2<f32>(texel.x * 1.3846, 0.0)) * 0.316216;
    sum += bloom_sample(input.uv - vec2<f32>(texel.x * 1.3846, 0.0)) * 0.316216;
    sum += bloom_sample(input.uv + vec2<f32>(texel.x * 3.2308, 0.0)) * 0.070270;
    sum += bloom_sample(input.uv - vec2<f32>(texel.x * 3.2308, 0.0)) * 0.070270;
    return vec4<f32>(max(sum, vec3<f32>(0.0)), 1.0);
}
