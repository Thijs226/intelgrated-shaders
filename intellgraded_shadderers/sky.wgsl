override sky_strength: f32 = 1.0;

fn sky(input: SkyInput) -> vec4<f32> {
    let v = input.direction;
    let height = smoothstep(0.0, 0.70, v.y);
    let forward = max(0.0, dot(v, frame.sun_direction));
    let clear = day() * (1.0 - frame.rain);
    let blue = input.color.rgb * (vec3<f32>(1.0) -
        vec3<f32>(0.62, 0.34, 0.08) * height * clear);

    // Low sun: a peach belt fading into a violet band high above the horizon.
    let warm = copper();
    let band = 1.0 - smoothstep(0.015, 0.46, abs(v.y));
    let haze = mix(vec3<f32>(0.41, 0.18, 0.39), vec3<f32>(1.0, 0.29, 0.075), forward);
    let twilight = mix(blue * vec3<f32>(0.76, 0.50, 0.94), haze, band * 0.66);
    let glow = saturate(1.0 - 5.0 * (1.0 - forward));
    let disk = (glow * glow) * (glow * glow) * warm * vec3<f32>(0.74, 0.34, 0.09);
    let night = (1.0 - day()) * (1.0 - frame.rain);
    let indigo = vec3<f32>(0.004, 0.007, 0.021) * night * (1.0 - 0.75 * height);
    let rgb = mix(input.color.rgb, mix(blue, twilight, warm) + disk + indigo, sky_strength);
    return vec4<f32>(max(rgb, vec3<f32>(0.0)), input.color.a);
}
