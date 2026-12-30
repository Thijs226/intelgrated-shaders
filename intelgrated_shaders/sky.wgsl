override sky_strength: f32 = 1.0;

// A sheer curtain of green and violet light. Only evaluated after dark on Ultra.
fn curtain(v: vec3<f32>) -> vec3<f32> {
    let sweep = v.x * 2.8 - v.z * 1.3 + frame.time * 0.07;
    let base = 0.36 + 0.10 * sin(sweep) + 0.052 * sin(3.0 * sweep);
    let h = v.y - base;
    let rays = textureSampleLevel(noise, noise_sampler, vec2<f32>(sweep * 0.42, frame.time * 0.008), 0.0).a;
    let veil = smoothstep(-0.02, 0.045, h) * (1.0 - smoothstep(0.02, 0.29, h));
    let tint = mix(vec3<f32>(0.025, 0.21, 0.16), vec3<f32>(0.13, 0.032, 0.21), saturate(h * 5.5));
    return tint * veil * (0.32 + rays * 0.68) * (0.55 + 0.4 * v.z);
}

fn cloud_layer(v: vec3<f32>, base: vec3<f32>, warm: f32, forward: f32, day_val: f32) -> vec3<f32> {
    let plane = max(28.0, 192.0 - frame.camera_position.y);
    let p = wind_at(frame.camera_position.xz + v.xz * (plane / max(v.y, 0.11)));
    let density = clouds_at(p);
    let cover = smoothstep(0.52, 0.61, density);
    // The dense middle of a cloud is its shaded underside; the thin rim is
    // where light gets through, so rims stay bright and take the sun's colour.
    let core = smoothstep(0.60, 0.86, density);
    let light = day_val * (1.0 - 0.76 * frame.rain) * (1.0 - 0.38 * frame.thunder);
    let silver = mix(vec3<f32>(1.02, 1.03, 1.04), vec3<f32>(0.46, 0.52, 0.66), core);
    let peach = mix(vec3<f32>(0.98, 0.44, 0.26), vec3<f32>(0.36, 0.19, 0.33), core);
    var cloud = mix(silver, peach, warm) * light + vec3<f32>(0.009, 0.014, 0.032);
    // Forward scatter: a bright lining on the thin parts facing the sun.
    let fwd4 = fourth(forward);
    cloud += mix(vec3<f32>(0.85, 0.88, 0.95), vec3<f32>(1.0, 0.47, 0.20), warm) *
             light * fwd4 * (1.0 - core) * 0.55;
    if (quality >= EXTRA_HIGH) {
        let toward_light = noise_rgba(p + 0.22 * frame.sun_direction.xz).r;
        let edge = saturate((density - toward_light) * 4.0);
        cloud += vec3<f32>(0.36, 0.27, 0.17) * light * edge * (0.32 + forward);
    }
    let altitude = smoothstep(0.11, 0.32, v.y);
    var sky_rgb = base;
    if (quality == ULTRA) {
        let wisp = noise_rgba(p * vec2<f32>(0.39, 1.36) - vec2<f32>(frame.time * 0.017, 8.0)).g;
        sky_rgb += vec3<f32>(0.11, 0.095, 0.09) * light * smoothstep(0.45, 0.94, wisp) * altitude;
    }
    let opacity = altitude * (0.82 - 0.33 * fwd4);
    var rgb = mix(sky_rgb, cloud, cover * opacity);
    if (quality >= EXTRA_HIGH) {
        // A second, higher and thinner sheet drifting on its own wind, palest
        // where the main layer is already solid: the two read as depth.
        let sheet = smoothstep(0.58, 0.78, clouds_high_at(p)) * altitude *
                    0.34 * (1.0 - cover * 0.55);
        let sheet_rgb = mix(silver, peach, warm) * light * 1.04 +
                        vec3<f32>(0.009, 0.014, 0.032);
        rgb = mix(rgb, sheet_rgb, sheet);
    }
    return rgb;
}

fn sky(input: SkyInput) -> vec4<f32> {
    let v = input.direction;
    let clear = 1.0 - frame.rain;
    let day_val = day();
    let warm = copper();
    let height = saturate(v.y * 1.43);
    let blue = input.color.rgb * (vec3<f32>(1.0) -
        vec3<f32>(0.62, 0.34, 0.08) * height * day_val * clear);
    if (quality == POTATO) {
        // Two stops even here: the zenith sits a touch deeper than the
        // horizon, so the gradient reads as a dome, not a wash.
        let dome = blue * (1.0 - 0.10 * height * day_val * clear);
        let tint = dome + vec3<f32>(0.16, 0.041, 0.0) * warm * (1.0 - height);
        return vec4<f32>(mix(input.color.rgb, tint, sky_strength), input.color.a);
    }

    // Noon airiness: a touch less of the warm cut at the zenith and a
    // breath more blue in its place, so midday reads light and open
    // rather than heavy. The gradient stays smooth; nothing is stepped.
    let noon_air = vec3<f32>(-0.018, 0.004, 0.030) * height * day_val * clear;
    let blue_air = blue * (vec3<f32>(1.0) + noon_air);

    let forward = saturate(dot(v, frame.sun_direction));
    // Twilight pools around the sun's side of the sky. The azimuth factor is
    // 1 looking at the sun's horizon point, 0 opposite it, and washes out
    // overhead, where the band is gone anyway.
    let sun_side = saturate(0.5 + 0.5 * dot(normalize(v.xz + vec2<f32>(0.0001)),
                                            normalize(frame.sun_direction.xz + vec2<f32>(0.0001))));
    let band = (1.0 - smoothstep(0.015, 0.46, abs(v.y))) * mix(0.52, 1.0, sun_side);
    let haze = mix(vec3<f32>(0.41, 0.18, 0.39), vec3<f32>(1.0, 0.29, 0.075), forward);
    let twilight = mix(blue_air * vec3<f32>(0.76, 0.50, 0.94), haze, band * 0.66);
    let night = (1.0 - day_val) * clear;
    let moon_val = moonlight();
    var rgb = mix(blue_air, twilight, warm);
    // A violet shoulder rides above the warm band while the sun is low: the
    // band itself stays copper, its upper edge cools through purple.
    let shoulder = smoothstep(0.10, 0.52, v.y) * (1.0 - smoothstep(0.52, 0.95, v.y));
    rgb += vec3<f32>(0.135, 0.045, 0.22) * shoulder * warm * (0.35 + 0.65 * sun_side);
    // After dark the zenith deepens toward black-blue so the stars the game
    // draws over this stage sit in a dark sky; the horizon keeps its glow.
    let zenith = smoothstep(0.05, 0.75, v.y);
    rgb *= 1.0 - 0.38 * night * zenith;
    rgb += vec3<f32>(0.004, 0.007, 0.021) * night * (1.0 - 0.75 * height);
    if (quality >= MEDIUM) {
        // Uniform day/night branches avoid computing dead solar or lunar lobes.
        if (day_val > 0.0 || warm > 0.0) {
            let halo = fourth(saturate(3.2 * forward - 2.2));
            let core = fourth(saturate(9.0 * forward - 8.0));
            rgb += (halo * 0.55 + core * 0.85) * warm * vec3<f32>(0.74, 0.34, 0.09);
            rgb += halo * day_val * clear * vec3<f32>(0.045, 0.042, 0.036);
        }
        if (night > 0.0) {
            // The moon gets the same two lobes in silver-blue, scaled by tonight's
            // phase: a new moon leaves almost no halo at all.
            let moon_d = saturate(dot(v, frame.moon_direction));
            let moon_halo = fourth(saturate(6.0 * moon_d - 5.0));
            let moon_core = fourth(saturate(14.0 * moon_d - 13.0));
            rgb += (moon_halo * 0.7 + moon_core * 1.3) * moon_val * night *
                   vec3<f32>(0.030, 0.066, 0.145);
        }
    }
    if (quality == ULTRA && night > 0.0 && v.y > 0.1) {
        // A bright moon washes the aurora out, as it does in life.
        rgb += curtain(v) * night * night * (1.0 - 0.45 * moon_val);
    }
    if (quality >= HIGH && v.y > 0.11) {
        rgb = cloud_layer(v, rgb, warm, forward, day_val);
    }
    return vec4<f32>(max(mix(input.color.rgb, rgb, sky_strength), vec3<f32>(0.0)), input.color.a);
}
