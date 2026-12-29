override sky_strength: f32 = 1.0;

// A sheer curtain of green and violet light. Only evaluated after dark on Ultra.
fn curtain(v: vec3<f32>) -> vec3<f32> {
    let sweep = v.x * 2.8 - v.z * 1.3 + frame.time * 0.07;
    let base = 0.36 + 0.10 * sin(sweep) + 0.052 * sin(3.0 * sweep);
    let h = v.y - base;
    let rays = noise2(vec2<f32>(sweep * 27.0, frame.time * 0.08));
    let veil = smoothstep(-0.02, 0.045, h) * (1.0 - smoothstep(0.02, 0.29, h));
    let tint = mix(vec3<f32>(0.025, 0.21, 0.16), vec3<f32>(0.13, 0.032, 0.21), saturate(h * 5.5));
    return tint * veil * (0.32 + rays * 0.68) * (0.55 + 0.4 * v.z);
}

fn cloud_layer(v: vec3<f32>, base: vec3<f32>, warm: f32, forward: f32) -> vec3<f32> {
    let plane = max(28.0, 192.0 - frame.camera_position.y);
    let p = wind_at(frame.camera_position.xz + v.xz * (plane / max(v.y, 0.085)));
    let density = clouds_at(p);
    let cover = smoothstep(0.52, 0.61, density);
    let rim = 1.0 - smoothstep(0.52, 0.73, density);
    let light = day() * (1.0 - 0.76 * frame.rain);
    let silver = mix(vec3<f32>(0.50, 0.60, 0.75), vec3<f32>(0.92, 0.92, 0.92), rim);
    let peach = mix(vec3<f32>(0.33, 0.17, 0.31), vec3<f32>(0.87, 0.39, 0.28), rim);
    var cloud = mix(silver, peach, warm) * light + vec3<f32>(0.009, 0.014, 0.032);
    if (quality >= EXTRA_HIGH) {
        let toward_light = noise2(p + 0.22 * frame.sun_direction.xz);
        let edge = saturate((density - toward_light) * 4.0);
        cloud += vec3<f32>(0.36, 0.27, 0.17) * light * edge * (0.32 + forward);
    }
    let altitude = smoothstep(0.11, 0.32, v.y);
    var sky_rgb = base;
    if (quality == ULTRA) {
        let wisp = noise2(p * vec2<f32>(0.39, 1.36) - vec2<f32>(frame.time * 0.017, 8.0));
        sky_rgb += vec3<f32>(0.14, 0.12, 0.11) * light * smoothstep(0.40, 0.93, wisp) * altitude;
    }
    let opacity = altitude * (0.82 - 0.33 * fourth(forward));
    return mix(sky_rgb, cloud, cover * opacity);
}

fn sky(input: SkyInput) -> vec4<f32> {
    let v = input.direction;
    let clear = 1.0 - frame.rain;
    let warm = copper();
    let height = saturate(v.y * 1.43);
    let blue = input.color.rgb * (vec3<f32>(1.0) -
        vec3<f32>(0.62, 0.34, 0.08) * height * day() * clear);
    if (quality == POTATO) {
        let tint = blue + vec3<f32>(0.16, 0.041, 0.0) * warm * (1.0 - height);
        return vec4<f32>(mix(input.color.rgb, tint, sky_strength), input.color.a);
    }

    let forward = saturate(dot(v, frame.sun_direction));
    let band = 1.0 - smoothstep(0.015, 0.46, abs(v.y));
    let haze = mix(vec3<f32>(0.41, 0.18, 0.39), vec3<f32>(1.0, 0.29, 0.075), forward);
    let twilight = mix(blue * vec3<f32>(0.76, 0.50, 0.94), haze, band * 0.66);
    let night = (1.0 - day()) * clear;
    var rgb = mix(blue, twilight, warm) + vec3<f32>(0.004, 0.007, 0.021) * night * (1.0 - 0.75 * height);
    if (quality >= MEDIUM) {
        let glow = fourth(saturate(5.0 * forward - 4.0));
        let moon = fourth(saturate(7.0 * dot(v, frame.moon_direction) - 6.0));
        rgb += glow * warm * vec3<f32>(0.74, 0.34, 0.09) + moon * night * vec3<f32>(0.026, 0.061, 0.14);
    }
    if (quality == ULTRA && night > 0.0 && v.y > 0.1) {
        rgb += curtain(v) * night * night;
    }
    if (quality >= HIGH && v.y > 0.085) {
        rgb = cloud_layer(v, rgb, warm, forward);
    }
    return vec4<f32>(max(mix(input.color.rgb, rgb, sky_strength), vec3<f32>(0.0)), input.color.a);
}
