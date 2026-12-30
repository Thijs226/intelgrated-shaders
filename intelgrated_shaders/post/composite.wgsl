// Final post pass: combines quarter-res silky bloom, subtle solar lens warmth
// at sunrise/sunset, and gentle smooth vignette. Output is always non-negative
// so Horizon's engine TAA remains artifact-free.

fn post(input: PostInput) -> vec4<f32> {
    var rgb = max(input.color.rgb, vec3<f32>(0.0));
    let b_amt = eff_bloom() * bloom_strength;
    if (b_amt > 0.001) {
        let bloom = textureSampleLevel(bloom_b, linear_sampler, input.uv, 0.0).rgb;
        rgb += bloom * (b_amt * 0.34);
    }

    // Gentle warm solar veil when gazing toward a low sun in clear Overworld air.
    let warm = copper();
    if (frame.dimension == 0 && frame.eye_in == 0u && warm > 0.01) {
        let dir = horizon_view_direction(input.uv);
        let fwd = saturate(dot(dir, frame.sun_direction));
        let veil = fourth(fwd) * warm * 0.045;
        rgb += vec3<f32>(1.05, 0.48, 0.16) * veil;
    }

    let vig = eff_vignette();
    if (vig > 0.0) {
        let centered = input.uv - vec2<f32>(0.5);
        let dist_sq = dot(centered, centered);
        let factor = 1.0 - smoothstep(0.18, 0.72, dist_sq) * vig;
        rgb *= factor;
    }

    return vec4<f32>(max(rgb, vec3<f32>(0.0)), 1.0);
}
