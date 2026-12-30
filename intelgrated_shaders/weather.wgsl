// Soft atmospheric rain streaks and luminous snow tinted by sky and block light.

fn weather(input: WeatherInput) -> vec4<f32> {
    if (eff_lighting() <= 1u) {
        return input.color;
    }
    let sky = input.light.y * input.light.y;
    let lamp = input.light.x * input.light.x;
    let day_val = day();
    let warm = copper();

    if (input.snow) {
        var tint = mix(vec3<f32>(0.55, 0.65, 0.85), vec3<f32>(1.02, 1.04, 1.08), day_val);
        tint = mix(tint, vec3<f32>(1.08, 0.78, 0.62), warm * 0.45 * sky);
        tint += vec3<f32>(0.45, 0.30, 0.14) * lamp;
        return vec4<f32>(input.color.rgb * tint, input.color.a * 0.85);
    }

    var rain_tint = mix(vec3<f32>(0.24, 0.32, 0.46), vec3<f32>(0.72, 0.82, 0.96), day_val * sky);
    rain_tint += vec3<f32>(0.55, 0.38, 0.18) * lamp * 0.65;
    // Soften rain alpha so streaks feel silky and translucent instead of heavy bars.
    return vec4<f32>(input.color.rgb * rain_tint, input.color.a * 0.56);
}
