// Terrain, water, coloured block lights, foliage subsurface glow, cloud shade,
// shadows, and aerial perspective mist. Every feature resolves through eff_*()
// so presets act as preconfigured packages while manual options always override.

fn shadow_lit(pos: vec3<f32>, dist: f32) -> f32 {
    var lit = textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy, pos.z);
    let mode = eff_shadow_filter();
    if (mode >= 2u) {
        let range = dist / frame.shadow_distance;
        if (mode >= 3u && range > 0.82) {
            return lit;
        }
        var r = 0.85;
        if (mode >= 3u) {
            r = 1.15;
        }
        let o = r * (1.0 + min(dist, 96.0) * 0.010) / frame.shadow_resolution;
        if (mode >= 3u && range <= 0.58) {
            // Sample centre + outer 4 first; only fill inner 4 along penumbra edges.
            let g = vec2<f32>(o * 1.22, o * 0.37);
            let h = vec2<f32>(g.y, -g.x);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + g, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - g, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + h, pos.z);
            lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - h, pos.z);
            if (lit > 0.0 && lit < 5.0) {
                let d = vec2<f32>(o * 0.68, o * 0.36);
                let e = vec2<f32>(d.y, -d.x);
                lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + d, pos.z);
                lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - d, pos.z);
                lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + e, pos.z);
                lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - e, pos.z);
                return lit / 9.0;
            }
            return lit / 5.0;
        }
        let d = vec2<f32>(o, o * 0.53);
        let e = vec2<f32>(d.y, -d.x);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + d, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - d, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy + e, pos.z);
        lit += textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy - e, pos.z);
        lit /= 5.0;
    }
    return lit;
}

fn shadow_shade(input: MaterialInput, dist: f32) -> vec3<f32> {
    if (!cast_shadows || frame.has_shadow == 0u) {
        return vec3<f32>(0.0);
    }
    let fade = 1.0 - smoothstep(0.66, 0.96, dist / frame.shadow_distance);
    let lambert = saturate(dot(input.normal, frame.light_direction));
    if (fade <= 0.0 || lambert <= 0.0) {
        return vec3<f32>(0.0);
    }
    let bias = (frame.shadow_center_texel * 1.8 + dist * 0.0025) * (1.4 - lambert * 0.65);
    let pos = shadow_position(input.position + bias * input.normal + 0.022 * frame.light_direction);
    if (any(pos.xy <= vec2<f32>(0.0)) || any(pos.xy >= vec2<f32>(1.0))) {
        return vec3<f32>(0.0);
    }
    let lit = shadow_lit(pos, dist);
    var total = lit;
    var tint = vec3<f32>(0.54, 0.45, 0.28);
    var strength = 1.0;
    if (quality == MEDIUM && shadow_quality == 0u) {
        // Gentle Mellow-inspired shadow contrast on Medium default.
        tint = vec3<f32>(0.45, 0.38, 0.25);
        strength = 0.80;
    }
    if (eff_shadow_filter() >= 3u && lit > 0.001) {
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
    return tint * gates * (1.0 - total) * strength;
}

// Smooth organic wave slope from our tileable noise texture (channels G & B).
fn wave_slope(xz: vec2<f32>, ripples: bool) -> vec2<f32> {
    let uv1 = xz * 0.028 + vec2<f32>(frame.time * 0.024, frame.time * 0.011);
    let uv2 = xz * 0.047 + vec2<f32>(-frame.time * 0.019, frame.time * 0.028);
    let s1 = textureSampleLevel(noise, noise_sampler, uv1, 0.0);
    let s2 = textureSampleLevel(noise, noise_sampler, uv2, 0.0);
    var tilt = (s1.gb - vec2<f32>(0.5)) * 1.15 + (s2.bg - vec2<f32>(0.5)) * 0.90;
    if (ripples) {
        let uv3 = xz * 0.115 + vec2<f32>(frame.time * 0.052, -frame.time * 0.041);
        let s3 = textureSampleLevel(noise, noise_sampler, uv3, 0.0);
        tilt += (s3.gb - vec2<f32>(0.5)) * 0.62;
    }
    return tilt * (0.068 + frame.rain * 0.042);
}

// view_inverse is a pure rotation and preserves Euclidean length, saving a 4x4 multiply.
fn behind_distance(screen: vec2<f32>, depth: f32) -> f32 {
    let ndc = vec3<f32>(screen.x * 2.0 - 1.0, 1.0 - screen.y * 2.0, depth);
    let view = frame.projection_inverse * vec4<f32>(ndc, 1.0);
    return length(view.xyz) / abs(view.w);
}

fn water_sky_reflection(reflected_ray: vec3<f32>, day_val: f32, night_val: f32, moon_val: f32, sun: f32) -> vec3<f32> {
    let elev = saturate(reflected_ray.y);
    let clear = 1.0 - frame.rain;
    let day_zen = vec3<f32>(0.085, 0.245, 0.680);
    let day_hor = vec3<f32>(0.440, 0.640, 0.860);
    var refl = mix(day_hor, day_zen, sqrt(elev));
    refl = mix(vec3<f32>(0.22, 0.27, 0.34), refl, clear);
    let night_refl = mix(vec3<f32>(0.016, 0.028, 0.068), vec3<f32>(0.004, 0.008, 0.026), elev) * (0.55 + 0.45 * moon_val);
    refl = mix(night_refl, refl, day_val);
    if (sun > 0.0) {
        let sun_dot = saturate(dot(reflected_ray, frame.sun_direction));
        let dusk_col = mix(vec3<f32>(0.72, 0.26, 0.38), vec3<f32>(1.28, 0.50, 0.16), sun_dot);
        refl = mix(refl, dusk_col, sun * (0.35 + 0.55 * (1.0 - elev)));
    }
    return refl;
}

fn surface_water(
    input: MaterialInput,
    base: vec3<f32>,
    sky: f32,
    daylight: f32,
    sun: f32,
    day_val: f32,
    night_val: f32,
    moon_val: f32,
    dist: f32,
    ray: vec3<f32>,
    w_mode: u32,
) -> vec3<f32> {
    var body = base * vec3<f32>(0.70, 1.32, 1.12);
    var column = 4.0;
    var has_depth = false;
    if (w_mode >= 4u) {
        let behind = textureLoad(opaque_depth, vec2<i32>(input.screen * frame.resolution), 0);
        column = clamp(behind_distance(input.screen, behind) - dist, 0.0, 24.0);
        has_depth = true;
        // Beer-Lambert RGB absorption: red absorbs first, leaving luminous turquoise
        // shallows melting smoothly into deep sapphire ocean water.
        let transmittance = exp(-column * vec3<f32>(0.24, 0.095, 0.050));
        let deep_tint = vec3<f32>(0.015, 0.062, 0.145) * (0.22 + 0.78 * day_val) * (1.0 - frame.rain * 0.35);
        body = mix(deep_tint, base * vec3<f32>(0.92, 1.18, 1.10), transmittance);
    }

    var reflected_ray = ray * vec3<f32>(1.0, -1.0, 1.0);
    var normal = vec3<f32>(0.0, 1.0, 0.0);
    var slope = vec2<f32>(0.0);
    if (w_mode >= 4u) {
        slope = wave_slope(input.position.xz + frame.camera_position.xz, w_mode >= 5u);
        normal = normalize(vec3<f32>(slope.x, 1.0, slope.y));
        reflected_ray = reflect(ray, normal);
    }
    let ndotv = saturate(-dot(normal, ray));
    let fresnel = fresnel_schlick(ndotv, 0.04) * sky;

    let sun_dot = saturate(dot(reflected_ray, frame.sun_direction));
    let broad = fourth(saturate(1.0 - 18.0 * (1.0 - sun_dot)));
    let ripple = saturate(1.5 * input.albedo.g - 0.30);
    var sparkle = broad * (0.35 + 2.8 * ripple);
    if (w_mode >= 5u) {
        sparkle += 2.2 * fourth(saturate(1.0 - 180.0 * (1.0 - sun_dot))) * (0.4 + ripple);
    }

    let solar = mix(vec3<f32>(1.25, 1.15, 0.92), vec3<f32>(1.55, 0.62, 0.16), sun);
    var reflected = water_sky_reflection(reflected_ray, day_val, night_val, moon_val, sun);
    if (water_reflections && frame.has_reflection == 1u) {
        let refl_uv = clamp(input.screen + slope * vec2<f32>(0.075, 0.13), vec2<f32>(0.002), vec2<f32>(0.998));
        let mirror = textureSampleLevel(reflection, reflection_sampler, refl_uv, 0.0);
        reflected = mix(reflected, mirror.rgb, mirror.a * 0.72);
    }

    var rgb = mix(body, reflected, clamp(fresnel * 0.88, 0.0, 0.86)) +
              sparkle * solar * day_val * sky * (1.0 - frame.rain);

    // Delicate shoreline aquatic shimmer where shallow water meets terrain.
    if (has_depth && eff_shore_foam()) {
        let edge = 1.0 - smoothstep(0.0, 0.55, column);
        let foam_noise = textureSampleLevel(
            noise,
            noise_sampler,
            (input.position.xz + frame.camera_position.xz) * 0.18 + vec2<f32>(frame.time * 0.03),
            0.0,
        ).b;
        let foam = edge * smoothstep(0.28, 0.75, foam_noise) * (0.35 + 0.65 * day_val);
        rgb += vec3<f32>(0.55, 0.82, 0.88) * foam * 0.34;
    }

    if (w_mode >= 4u && night_val > 0.0) {
        let moon_dot = saturate(dot(reflected_ray, frame.moon_direction));
        let path = fourth(saturate(1.0 - 75.0 * (1.0 - moon_dot)));
        rgb += vec3<f32>(0.36, 0.48, 0.72) * path * (0.4 + ripple) * sky *
               night_val * moon_val * (1.0 - frame.rain);
    }
    return rgb;
}

fn rainfall(input: MaterialInput, rgb: vec3<f32>, sky: f32, ray_y: f32) -> vec3<f32> {
    if (frame.rain <= 0.0 || frame.precipitation != 1u || input.normal.y < 0.8) {
        return rgb;
    }
    let fres = fresnel_schlick(saturate(-ray_y), 0.05);
    let wet = sky * sky * frame.rain;
    return mix(rgb, rgb * 0.72 + frame.sky_color * (0.10 + 0.52 * fres), wet);
}

// Smooth crossing bands of refracted sunlight on submerged blocks.
fn caustics(p: vec3<f32>) -> f32 {
    let a = sin(dot(p, vec3<f32>(2.1, 0.78, 1.38)) + 1.35 * frame.time);
    let b = cos(dot(p, vec3<f32>(-1.55, 0.62, 2.25)) - 0.88 * frame.time + a);
    let line = 1.0 - smoothstep(0.0, 0.32, abs(a + b));
    return line * line;
}

fn dimension_grade(input: MaterialInput, original: vec3<f32>) -> vec3<f32> {
    if (eff_lighting() <= 1u) {
        return original;
    }
    if (frame.dimension == -1) {
        let lamp = input.light.x * input.light.x;
        var rgb = original * vec3<f32>(1.08, 0.92, 0.82);
        rgb *= vec3<f32>(1.0) + lamp * vec3<f32>(0.14, 0.03, -0.04) * light_strength;
        rgb += original * input.emission * vec3<f32>(1.35, 0.55, 0.12) * light_strength;
        return rgb;
    }
    if (frame.dimension == 1) {
        let lum = luminance(original);
        var rgb = mix(vec3<f32>(lum), original, 0.92) * vec3<f32>(0.93, 0.91, 1.12);
        rgb += original * input.emission * vec3<f32>(0.85, 0.55, 1.25) * light_strength;
        if (frame.end_flash > 0.0) {
            let facing = saturate(dot(input.normal, frame.end_flash_direction));
            rgb += vec3<f32>(0.34, 0.24, 0.54) * frame.end_flash * (0.25 + 0.75 * facing) * 0.14;
        }
        return rgb;
    }
    if (frame.has_ceiling == 1u || frame.has_skylight == 0u) {
        return original;
    }
    let sky = input.light.y * input.light.y;
    let shift = vec3<f32>(-0.10, -0.03, 0.12) + sky * vec3<f32>(0.25, 0.10, -0.16);
    return original * max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);
}

fn material(input: MaterialInput) -> Surface {
    let original = input.albedo.rgb * input.lit_tint;
    let l_mode = eff_lighting();
    let w_mode = eff_water();
    let m_mode = eff_mist();
    let cs_mode = eff_cloud_shadows();

    if (l_mode <= 1u && w_mode <= 1u && !cast_shadows && cs_mode <= 1u && m_mode <= 1u) {
        return Surface(vec4<f32>(original, input.albedo.a));
    }
    if (frame.dimension != 0) {
        return Surface(vec4<f32>(dimension_grade(input, original), input.albedo.a));
    }

    let sky = input.light.y * input.light.y;
    let day_val = day();
    let night_val = 1.0 - day_val;
    let moon_val = moonlight();
    let daylight = day_val * sky * (1.0 - frame.rain * 0.72);
    let sun = copper();
    let lamp = input.light.x * input.light.x * (1.0 - daylight * 0.88);
    let is_water = w_mode >= 2u && water_strength > 0.0 && input.fluid == 1u && frame.eye_in == 0u;

    var dist = 0.0;
    var ray = vec3<f32>(0.0);
    if (w_mode >= 4u || cast_shadows || is_water || m_mode >= 2u || eff_foliage_subsurface() || eff_rain_sheen()) {
        let len_sq = max(dot(input.position, input.position), 1e-8);
        let inv_dist = inverseSqrt(len_sq);
        dist = len_sq * inv_dist;
        ray = input.position * inv_dist;
    }

    var rgb = original;
    if (l_mode >= 2u) {
        // Hemisphere sky bounce: upward faces pick up gentle sky blue; undersides deepen cool.
        let hemi = input.normal.y * 0.5 + 0.5;
        var shift = mix(vec3<f32>(-0.24, -0.09, 0.22), vec3<f32>(-0.14, -0.02, 0.24), hemi)
                  + daylight * vec3<f32>(0.54, 0.24, -0.28)
                  + sky * sun * vec3<f32>(0.64, -0.06, -0.34);
        if (l_mode == 2u) {
            shift *= 0.65;
        }
        let sunlit = saturate(dot(input.normal, frame.sun_direction));
        var sun_weight = 0.0;
        if (l_mode >= 3u) {
            sun_weight = 0.60;
        }
        if (l_mode >= 4u) {
            sun_weight = 1.0;
        }
        shift += (sunlit - 0.40) * vec3<f32>(0.40, 0.28, 0.09) * daylight * sun_weight;
        // Dawn/dusk warm-vs-cool split tone.
        shift += sun * sky * (0.40 - sunlit) * vec3<f32>(-0.12, -0.015, 0.19) * daylight * sun_weight;
        // Phase-scaled cool moonlight fill.
        shift += night_val * sky * moon_val * vec3<f32>(-0.04, 0.02, 0.16);

        // Coloured block lighting (warm amber, fiery lava, spectral cyan, amethyst, redstone).
        if (eff_colored_lights() && input.light.x > 0.01) {
            let blc = block_light_color(input.position);
            let tint = mix(vec3<f32>(1.0, 0.68, 0.32), blc.rgb, saturate(blc.a * 1.45));
            shift += lamp * (tint * 1.25 - vec3<f32>(0.42)) * 0.92;
        } else {
            shift += lamp * vec3<f32>(0.62, 0.14, -0.40);
        }

        rgb *= max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);

        // Emissive surface lift so lanterns, lava, glowstone, and froglights bloom cleanly.
        if (input.emission > 0.0) {
            rgb += original * input.emission * vec3<f32>(1.25, 1.15, 1.05) * light_strength;
        }

        // Warm backlit subsurface glow through leaves and plants facing the sun.
        if (eff_foliage_subsurface() && (input.material == 20u || input.material == 21u) && daylight > 0.0) {
            let back = fourth(saturate(dot(ray, frame.sun_direction)));
            let sss_col = mix(vec3<f32>(0.45, 0.85, 0.25), vec3<f32>(1.0, 0.62, 0.22), sun);
            rgb += original * sss_col * back * daylight * 0.62;
        }

        // Noon highlight protection so sand, snow, and quartz retain crisp texture detail.
        let albedo_peak = max(input.albedo.r, max(input.albedo.g, input.albedo.b));
        let bright = smoothstep(0.50, 0.72, albedo_peak) * daylight;
        if (bright > 0.0) {
            let lum = luminance(rgb);
            let over = max(lum - 0.82, 0.0);
            rgb *= 1.0 - bright * 0.72 * (over / (1.0 + over * 2.5));
        }
    }

    if (is_water) {
        if (w_mode == 2u || input.normal.y <= 0.65) {
            rgb = mix(rgb, rgb * vec3<f32>(0.82, 1.32, 1.08), water_strength);
        } else {
            rgb = mix(
                rgb,
                surface_water(input, rgb, sky, daylight, sun, day_val, night_val, moon_val, dist, ray, w_mode),
                water_strength,
            );
        }
    }

    if (input.fluid == 0u && !input.translucent) {
        if (frame.eye_in == 0u && eff_rain_sheen()) {
            rgb = rainfall(input, rgb, sky, ray.y);
        } else if (frame.eye_in == 1u && eff_caustics() && daylight > 0.0) {
            let caustic = caustics(frame.camera_position + input.position);
            rgb += original * vec3<f32>(0.78, 2.35, 2.05) * caustic * daylight;
        }
    }

    if (cs_mode >= 2u && daylight > 0.05 && frame.sun_direction.y > 0.10) {
        let world = input.position + frame.camera_position;
        let offset = max(0.0, 192.0 - world.y) / frame.sun_direction.y;
        let density = cloud_shadow_density(world.xz + frame.sun_direction.xz * offset);
        var opacity = density * smoothstep(0.10, 0.30, frame.sun_direction.y);
        if (cs_mode == 2u) {
            opacity *= 0.60;
        }
        rgb *= vec3<f32>(1.0) - vec3<f32>(0.28, 0.22, 0.12) * opacity * daylight;
    }

    if (cast_shadows) {
        rgb *= vec3<f32>(1.0) - shadow_shade(input, dist) * sky * (1.0 - lamp);
    }

    if (m_mode >= 2u && frame.eye_in == 0u) {
        var mist_weight = 0.55;
        if (m_mode >= 3u) {
            mist_weight = 1.0;
        }
        let far = smoothstep(18.0, 118.0, dist);
        let inscatter = fourth(saturate(dot(ray, frame.sun_direction)));
        var mist = mix(frame.fog_color, frame.sky_color, 0.42);
        mist = mix(mist, vec3<f32>(0.98, 0.44, 0.18), (sun * 0.55 + inscatter * 0.45 * sun));
        rgb = mix(rgb, mist, far * sky * (0.06 + 0.095 * sun) * (0.35 + 0.65 * day_val) * mist_weight);
    }

    return Surface(vec4<f32>(max(rgb, vec3<f32>(0.0)), input.albedo.a));
}
