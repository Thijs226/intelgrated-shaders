// Quarter-resolution unrolled vertical Gaussian blur completing the separable bloom.

fn post(input: PostInput) -> vec4<f32> {
    if (eff_bloom() * bloom_strength <= 0.001) {
        return vec4<f32>(0.0);
    }
    let texel = vec2<f32>(4.0) / frame.resolution;
    var sum = textureSampleLevel(bloom_a, linear_sampler, input.uv, 0.0).rgb * 0.227027;
    sum += textureSampleLevel(bloom_a, linear_sampler, input.uv + vec2<f32>(0.0, texel.y * 1.3846), 0.0).rgb * 0.316216;
    sum += textureSampleLevel(bloom_a, linear_sampler, input.uv - vec2<f32>(0.0, texel.y * 1.3846), 0.0).rgb * 0.316216;
    sum += textureSampleLevel(bloom_a, linear_sampler, input.uv + vec2<f32>(0.0, texel.y * 3.2308), 0.0).rgb * 0.070270;
    sum += textureSampleLevel(bloom_a, linear_sampler, input.uv - vec2<f32>(0.0, texel.y * 3.2308), 0.0).rgb * 0.070270;
    return vec4<f32>(max(sum, vec3<f32>(0.0)), 1.0);
}
