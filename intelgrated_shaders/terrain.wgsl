override light_strength: f32 = 1.0;
override water_strength: f32 = 1.0;
override cast_shadows: bool = false;

// Filtered shadow lookup. Potato to Medium read the centre texel only (the
// comparison sampler already filters 2x2); higher presets add taps whose
// radius grows a little with distance, so far shadows soften instead of
// shimmering while near ones stay crisp.
fn shadow_lit(pos: vec3<f32>, dist: f32) -> f32 {
    var lit = textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy, pos.z);
    if (quality >= HIGH) {
        var r = 0.85;
        if (quality >= EXTRA_HIGH) {
            r = 1.05;
        }
        if (quality == ULTRA) {
            r = 1.3;
        }
        let o = r * (1.0 + min(dist, 96.0) * 0.010) / frame.shadow_resolution;
        let d = vec2<f32>(o, o * 0.53);
        let e = vec2<f32>(d.y, -d.x);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + d, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - d, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + e, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - e, pos.z);
        var taps = 5.0;
        if (quality >= EXTRA_HIGH) {
            let g = vec2<f32>(o * 1.31, o * 0.37);
            let h = vec2<f32>(g.y, -g.x);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + g, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - g, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + h, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - h, pos.z);
            taps = 9.0;
        }
        lit /= taps;
    }
    return lit;
}

// Keep the low presets free of a shadow pass unless the player opts in.
// Bias away from the face and fade before the map's edges enter view.
// Returns the light removed, as a colour: grey under solid shade, and on
// Extra High and up the tint of the water, glass or ice the light crossed.
fn shadow_shade(input: MaterialInput) -> vec3<f32> {
    if (!cast_shadows || frame.has_shadow == 0u) {
        return vec3<f32>(0.0);
    }
    let distance = length(input.position);
    let fade = 1.0 - smoothstep(0.66, 0.96, distance / frame.shadow_distance);
    let lambert = saturate(dot(input.normal, frame.light_direction));
    if (fade <= 0.0 || lambert <= 0.0) {
        return vec3<f32>(0.0);
    }
    let bias = (frame.shadow_center_texel * 1.8 + distance * 0.0025) * (1.4 - lambert * 0.65);
    let pos = shadow_position(input.position + bias * input.normal + 0.022 * frame.light_direction);
    if (any(pos.xy <= vec2<f32>(0.0)) || any(pos.xy >= vec2<f32>(1.0))) {
        return vec3<f32>(0.0);
    }
    let lit = shadow_lit(pos, distance);
    var total = lit;
    var tint = vec3<f32>(0.52, 0.45, 0.31);
    if (quality >= EXTRA_HIGH) {
        let lit_t = textureSampleCompareLevel(shadow_map_translucent, shadow_sampler, pos.xy, pos.z);
        total = min(lit, lit_t);
        if (lit_t < lit - 0.001) {
            let dims = vec2<i32>(textureDimensions(shadow_color));
            let texel = clamp(vec2<i32>(pos.xy * vec2<f32>(dims)), vec2<i32>(0), dims - 1);
            let c = textureLoad(shadow_color, texel, 0);
            let share = saturate((lit - lit_t) / max(1.0 - lit_t, 0.001));
            tint = mix(tint, (vec3<f32>(1.0) - c.rgb) * (0.35 + 0.65 * c.a), share);
        }
    }
    let gates = fade * smoothstep(0.0, 0.24, lambert) *
                smoothstep(0.04, 0.24, frame.light_direction.y) * (1.0 - frame.rain);
    return tint * gates * (1.0 - total);
}

fn wave_slope(xz: vec2<f32>) -> vec2<f32> {
    let a = sin(dot(xz, vec2<f32>(1.75, 0.83)) + 1.3 * frame.time);
    let b = cos(dot(xz, vec2<f32>(-0.64, 2.64)) - 1.93 * frame.time);
    var tilt = vec2<f32>(a + 0.33 * b, b - 0.41 * a);
    if (quality >= EXTRA_HIGH) {
        tilt += 0.42 * sin(xz.yx * vec2<f32>(4.6, 6.1) + vec2<f32>(b, a) + frame.time * 2.4);
    }
    return tilt * (0.023 + frame.rain * 0.016);
}

fn surface_water(input: MaterialInput, base: vec3<f32>, sky: f32, daylight: f32, sun: f32) -> vec3<f32> {
    let ray = normalize(input.position);
    var reflected_ray = ray * vec3<f32>(1.0, -1.0, 1.0);
    var edge = saturate(1.0 + ray.y);
    if (quality >= HIGH) {
        let slope = wave_slope(input.position.xz + frame.camera_position.xz);
        let normal = normalize(vec3<f32>(slope.x, 1.0, slope.y));
        reflected_ray = reflect(ray, normal);
        edge = saturate(1.0 + dot(normal, ray));
    }
    let sun_dot = dot(reflected_ray, frame.sun_direction);
    let highlight = saturate(1.0 - 25.0 * (1.0 - abs(sun_dot)));
    let ripple = saturate(1.6 * input.albedo.g - 0.36);
    var sparkle = fourth(highlight) * (0.18 + 3.2 * ripple);
    if (quality >= EXTRA_HIGH) {
        sparkle += 1.25 * fourth(saturate(1.0 - 240.0 * (1.0 - abs(sun_dot)))) * ripple;
    }
    let solar = mix(vec3<f32>(1.0, 0.97, 0.83), vec3<f32>(1.0, 0.46, 0.11), sun);
    let lunar = vec3<f32>(0.035, 0.066, 0.115) * (1.0 - day());
    let light = select(lunar, solar * day(), sun_dot > 0.0);
    let water = base * vec3<f32>(0.65, 1.65, 0.82) + vec3<f32>(0.0, 0.052, 0.025) * daylight;
    var reflected = mix(frame.sky_color, vec3<f32>(0.98, 0.34, 0.14), sun * 0.75);
    if (quality >= HIGH) {
        let toward = saturate(0.5 + sun_dot * 0.5);
        reflected = mix(reflected, vec3<f32>(0.92, 0.28, 0.092), sun * toward * 0.5);
        reflected += vec3<f32>(0.016, 0.031, 0.068) * (1.0 - day());
    }
    return mix(water, reflected, 0.46 * fourth(edge) * sky) +
           sparkle * light * sky * (1.0 - frame.rain);
}

fn rainfall(input: MaterialInput, rgb: vec3<f32>, sky: f32) -> vec3<f32> {
    if (frame.rain <= 0.0 || frame.precipitation != 1u || input.normal.y < 0.8) {
        return rgb;
    }
    let edge = fourth(saturate(1.0 + normalize(input.position).y));
    let wet = sky * sky * frame.rain;
    return mix(rgb, rgb * 0.75 + frame.sky_color * (0.11 + 0.40 * edge), wet);
}

// Project two crossing bands of refracted light onto the bed while submerged.
fn caustics(p: vec3<f32>) -> f32 {
    let a = sin(dot(p, vec3<f32>(2.2, 0.84, 1.45)) + 1.37 * frame.time);
    let b = cos(dot(p, vec3<f32>(-1.6, 0.65, 2.37)) - 0.84 * frame.time + a);
    let line = 1.0 - smoothstep(0.0, 0.33, abs(a + b));
    return line * line;
}

fn material(input: MaterialInput) -> Surface {
    let original = input.albedo.rgb * input.lit_tint;
    if (frame.dimension != 0) {
        return Surface(vec4<f32>(original, input.albedo.a));
    }
    let sky = input.light.y * input.light.y;
    let daylight = day() * sky * (1.0 - frame.rain * 0.74);
    let sun = copper();
    let lamp = input.light.x * input.light.x * (1.0 - daylight);
    var rgb = original;
    if (quality >= LOW) {
        var shift = vec3<f32>(-0.21, -0.06, 0.24) + daylight * vec3<f32>(0.50, 0.21, -0.32)
                  + sky * sun * vec3<f32>(0.57, -0.09, -0.33) + lamp * vec3<f32>(0.60, 0.10, -0.44);
        if (quality == LOW) {
            shift *= 0.63;
        }
        // Faces turned to the sun warm up (a whisper of it from Medium, full
        // strength from High). At night a cool moonlit fill on sky-lit faces
        // takes over, so ground under the moon never goes flat.
        let sunlit = saturate(dot(input.normal, frame.sun_direction));
        var sun_weight = 0.0;
        if (quality >= MEDIUM) {
            sun_weight = 0.55;
        }
        if (quality >= HIGH) {
            sun_weight = 1.0;
            shift += lamp * vec3<f32>(0.18, 0.045, 0.0);
        }
        shift += (sunlit - 0.40) * vec3<f32>(0.36, 0.25, 0.08) * daylight * sun_weight;
        shift += (1.0 - day()) * sky * vec3<f32>(-0.05, 0.01, 0.13);
        rgb *= max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);
    }

    if (quality >= LOW && water_strength > 0.0 && input.fluid == 1u && frame.eye_in == 0u) {
        if (quality == LOW) {
            rgb = mix(rgb, rgb * vec3<f32>(0.86, 1.31, 0.95), water_strength);
        } else if (input.normal.y > 0.65) {
            rgb = mix(rgb, surface_water(input, rgb, sky, daylight, sun), water_strength);
        }
    }

    if (quality >= HIGH && input.fluid == 0u && !input.translucent) {
        if (frame.eye_in == 0u) {
            rgb = rainfall(input, rgb, sky);
        } else if (quality >= EXTRA_HIGH && frame.eye_in == 1u && daylight > 0.0) {
            let caustic = caustics(frame.camera_position + input.position);
            rgb += original * vec3<f32>(0.60, 1.9, 1.6) * caustic * daylight;
        }
    }
    if (quality >= EXTRA_HIGH && daylight > 0.06 && frame.sun_direction.y > 0.12) {
        let world = input.position + frame.camera_position;
        let offset = max(0.0, 192.0 - world.y) / frame.sun_direction.y;
        // Sample only the broadest cloud layer per terrain fragment.
        let density = noise2(wind_at(world.xz + frame.sun_direction.xz * offset));
        var opacity = smoothstep(0.46, 0.82, density) * smoothstep(0.12, 0.32, frame.sun_direction.y);
        if (quality == EXTRA_HIGH) {
            opacity *= 0.62;
        }
        rgb *= vec3<f32>(1.0) - vec3<f32>(0.30, 0.24, 0.13) * opacity * daylight;
    }
    if (cast_shadows) {
        rgb *= vec3<f32>(1.0) - shadow_shade(input) * sky * (1.0 - lamp);
    }
    if (quality >= EXTRA_HIGH && frame.eye_in == 0u) {
        let far = smoothstep(16.0, 112.0, length(input.position));
        let mist = mix(frame.fog_color, vec3<f32>(0.85, 0.33, 0.15), sun * 0.62);
        rgb = mix(rgb, mist, far * sky * (0.057 + 0.065 * sun) * day());
    }
    return Surface(vec4<f32>(rgb, input.albedo.a));
}
