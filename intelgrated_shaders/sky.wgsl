// Native-resolution atmospheric sky dome with Rayleigh/Mie twilight scattering,
// multi-slice 3D volumetric cumulus clouds, cirrus sheet, high wisps, phase-lit
// sun/moon halos, and silky aurora curtains.

fn aurora_curtain(v: vec3<f32>) -> vec3<f32> {
    let sweep = v.x * 2.4 - v.z * 1.2 + frame.time * 0.055;
    let base1 = 0.30 + 0.095 * sin(sweep) + 0.048 * sin(2.7 * sweep + 1.1);
    let h1 = v.y - base1;
    let rays1 = textureSampleLevel(noise, noise_sampler, vec2<f32>(sweep * 0.36, frame.time * 0.006), 0.0).a;
    let veil1 = smoothstep(-0.025, 0.04, h1) * (1.0 - smoothstep(0.03, 0.32, h1));
    let tint1 = mix(vec3<f32>(0.03, 0.32, 0.22), vec3<f32>(0.04, 0.22, 0.34), saturate(h1 * 3.8));
    let tint_top1 = mix(tint1, vec3<f32>(0.22, 0.05, 0.34), saturate((h1 - 0.10) * 5.2));
    let ribbon1 = tint_top1 * veil1 * (0.28 + rays1 * 0.85);

    // Secondary fainter high ribbon for lush depth.
    let sweep2 = v.x * 1.7 + v.z * 1.9 - frame.time * 0.038 + 2.3;
    let base2 = 0.42 + 0.075 * sin(sweep2) + 0.035 * sin(3.1 * sweep2);
    let h2 = v.y - base2;
    let rays2 = textureSampleLevel(noise, noise_sampler, vec2<f32>(sweep2 * 0.44 + 0.37, frame.time * 0.005 + 0.5), 0.0).a;
    let veil2 = smoothstep(-0.02, 0.035, h2) * (1.0 - smoothstep(0.02, 0.24, h2));
    let tint2 = mix(vec3<f32>(0.02, 0.20, 0.26), vec3<f32>(0.18, 0.04, 0.28), saturate(h2 * 5.0));
    let ribbon2 = tint2 * veil2 * (0.25 + rays2 * 0.75) * 0.55;

    return (ribbon1 + ribbon2) * (0.55 + 0.45 * saturate(v.z * 0.5 + 0.5));
}

fn render_clouds(
    v: vec3<f32>,
    sky_rgb: vec3<f32>,
    day_val: f32,
    warm: f32,
    forward: f32,
    cloud_mode: u32,
) -> vec3<f32> {
    let weather_dim = (1.0 - 0.62 * frame.rain) * (1.0 - 0.34 * frame.thunder);
    let light_mag = mix(0.035, 1.0, day_val) * weather_dim;
    let night_val = 1.0 - day_val;

    // Day, twilight, and night cloud palettes (linear light).
    let day_top = mix(vec3<f32>(1.12, 1.15, 1.20), vec3<f32>(0.70, 0.74, 0.80), frame.rain);
    let day_belly = mix(vec3<f32>(0.42, 0.52, 0.68), vec3<f32>(0.24, 0.28, 0.34), frame.rain);
    let dusk_top = vec3<f32>(1.32, 0.64, 0.32);
    let dusk_belly = vec3<f32>(0.34, 0.18, 0.34);

    let top_col = mix(day_top, dusk_top, warm) * light_mag +
                  vec3<f32>(0.016, 0.025, 0.052) * night_val * (0.35 + 0.65 * moonlight());
    let belly_col = mix(day_belly, dusk_belly, warm) * light_mag +
                    vec3<f32>(0.008, 0.013, 0.028) * night_val;
    let silver_col = mix(vec3<f32>(1.15, 1.10, 0.98), vec3<f32>(1.55, 0.68, 0.26), warm) * light_mag;

    let fwd2 = forward * forward;
    let fwd4 = fwd2 * fwd2;
    let hg_glow = fwd4 * 0.68 + fwd2 * 0.16;

    // Atmospheric perspective melt toward horizon so clouds dissolve softly.
    let horizon_fade = smoothstep(0.025, 0.21, v.y);
    var rgb = sky_rgb;

    // High wispy cirrus layer on Extra High (4u) and Ultra (5u).
    if (cloud_mode >= 4u) {
        let cirrus_y = max(90.0, 320.0 - frame.camera_position.y);
        let c_xz = frame.camera_position.xz + v.xz * (cirrus_y / max(v.y, 0.04));
        var cirrus = cirrus_density(c_xz) * horizon_fade * 0.40;
        if (cloud_mode == 5u) {
            let wisp_s = textureSampleLevel(
                noise,
                noise_sampler,
                c_xz * vec2<f32>(0.00028, 0.00042) - vec2<f32>(frame.time * 0.0011, 0.3),
                0.0,
            ).g;
            cirrus += smoothstep(0.56, 0.92, wisp_s) * horizon_fade * 0.12;
        }
        let cirrus_col = mix(top_col * 1.05, silver_col, hg_glow * 0.45);
        rgb = mix(rgb, cirrus_col, saturate(cirrus));
    }

    // Fast single-layer clouds for Simple mode (Low preset).
    if (cloud_mode == 2u) {
        let base_h = max(36.0, 188.0 - frame.camera_position.y);
        let xz = frame.camera_position.xz + v.xz * (base_h / max(v.y, 0.04));
        let d = cloud_shadow_density(xz);
        let alpha = d * horizon_fade * 0.78;
        let shade = mix(belly_col, top_col, smoothstep(0.0, 0.75, 1.0 - d * 0.55));
        let col = shade + silver_col * hg_glow * (1.0 - d * 0.65) * 0.5;
        return mix(rgb, col, alpha);
    }

    // Multi-slice volumetric cumulus march (3 slices Medium/High, 4 Extra High, 5 Ultra).
    var slices = 3;
    if (quality >= EXTRA_HIGH || cloud_mode == 4u) {
        slices = 4;
    }
    if (quality == ULTRA || cloud_mode == 5u) {
        slices = 5;
    }
    let detailed = cloud_mode >= 4u || quality >= HIGH;

    let layer_bottom = max(36.0, 172.0 - frame.camera_position.y);
    let layer_thickness = 58.0;
    let sun_step = frame.sun_direction.xz * 0.042;
    let inv_vy = 1.0 / max(v.y, 0.055);
    let slice_weight = 1.0 / f32(slices);

    var accum_rgb = vec3<f32>(0.0);
    var trans = 1.0;

    // March from bottom slice upward (front-to-back from below the cloud deck).
    for (var i = 0; i < 5; i++) {
        if (i >= slices || trans < 0.03) {
            break;
        }
        let h = (f32(i) + 0.5) * slice_weight;
        let alt = layer_bottom + h * layer_thickness;
        let xz = frame.camera_position.xz + v.xz * (alt * inv_vy);
        let uv = wind_at(xz);
        let uv_det = wind_detail_at(xz);
        let d = cumulus_density(uv, uv_det, h, detailed);

        if (d > 0.004) {
            // One-step sunward occlusion probe for crisp sunlit rims and self-shading.
            let occ_s = textureSampleLevel(noise, noise_sampler, uv + sun_step, 0.0);
            let occ_n = occ_s.r * 0.62 + occ_s.g * 0.38;
            let sun_block = smoothstep(0.45, 0.80, occ_n) * (1.0 - h * 0.45);
            let direct = saturate(1.0 - sun_block * 0.82);

            let height_lit = smoothstep(0.05, 0.88, h);
            let scatter = mix(belly_col, top_col, height_lit * 0.72 + direct * 0.28);
            let rim = silver_col * hg_glow * (1.0 - d * 0.55) * (0.45 + 0.55 * direct);
            let lit = scatter + rim * 0.65;

            let alpha = 1.0 - exp(-d * 3.15 * slice_weight * 2.2);
            accum_rgb += lit * alpha * trans;
            trans *= (1.0 - alpha);
        }
    }

    let final_alpha = (1.0 - trans) * horizon_fade;
    return rgb * (1.0 - final_alpha) + accum_rgb * horizon_fade;
}

fn sky(input: SkyInput) -> vec4<f32> {
    let v = input.direction;
    let clear = 1.0 - frame.rain;
    let day_val = day();
    let warm = copper();
    let night = (1.0 - day_val) * clear;
    let moon_val = moonlight();

    let vy = max(v.y, 0.0);
    let elev = saturate(vy);
    let zenith_t = smoothstep(0.0, 0.85, elev);
    let horizon_t = exp(-elev * 4.8);

    // Rich clear-day Rayleigh sky dome: azure zenith melting into airy pale-cyan horizon.
    let noon_zenith = vec3<f32>(0.085, 0.245, 0.680);
    let noon_horizon = vec3<f32>(0.440, 0.640, 0.860);
    var sky_day = mix(noon_horizon, noon_zenith, sqrt(zenith_t));
    // Soft powdery atmospheric glow right at the horizon band.
    sky_day = mix(sky_day, vec3<f32>(0.68, 0.80, 0.92), horizon_t * 0.36);

    // Overcast rain sky blends smoothly to cool slate grey.
    let rain_sky = mix(vec3<f32>(0.24, 0.29, 0.36), vec3<f32>(0.11, 0.14, 0.19), zenith_t);
    var rgb = mix(rain_sky, sky_day, clear);

    // Night sky deepens smoothly toward velvet midnight blue for crisp stars.
    let night_zenith = vec3<f32>(0.004, 0.008, 0.026);
    let night_horizon = vec3<f32>(0.016, 0.028, 0.068) * (0.55 + 0.45 * moon_val);
    let sky_night = mix(night_horizon, night_zenith, smoothstep(0.0, 0.68, elev));
    rgb = mix(sky_night, rgb, day_val);

    // Directional solar forward scattering & twilight dome.
    let forward = saturate(dot(v, frame.sun_direction));
    let sun_side = saturate(
        0.5 + 0.5 * dot(
            normalize(v.xz + vec2<f32>(0.0001)),
            normalize(frame.sun_direction.xz + vec2<f32>(0.0001)),
        ),
    );

    if (warm > 0.0) {
        let band = (1.0 - smoothstep(0.0, 0.52, abs(v.y))) * mix(0.45, 1.0, sun_side);
        let dusk_zenith = vec3<f32>(0.068, 0.082, 0.255);
        let dusk_mid = vec3<f32>(0.42, 0.16, 0.38);
        let dusk_horizon = mix(vec3<f32>(0.86, 0.29, 0.14), vec3<f32>(1.16, 0.44, 0.12), forward * forward);
        var twilight = mix(dusk_mid, dusk_zenith, smoothstep(0.18, 0.85, elev));
        twilight = mix(twilight, dusk_horizon, band * 0.82);
        // Rose-violet anti-solar shoulder above the copper band.
        let shoulder = smoothstep(0.08, 0.44, vy) * (1.0 - smoothstep(0.44, 0.90, vy));
        twilight += vec3<f32>(0.13, 0.045, 0.22) * shoulder * (0.35 + 0.65 * sun_side);
        rgb = mix(rgb, twilight, warm * 0.92);
    }

    // Crisp sun and moon glows (native resolution — silky smooth).
    if (day_val > 0.0 || warm > 0.0) {
        let wide_halo = fourth(saturate(2.5 * forward - 1.5));
        let tight_halo = fourth(saturate(9.5 * forward - 8.5));
        let disc_glow = fourth(saturate(32.0 * forward - 31.0));
        rgb += (wide_halo * 0.36 + tight_halo * 0.72 + disc_glow * 1.05) * warm * vec3<f32>(1.05, 0.44, 0.12);
        rgb += (wide_halo * 0.055 + tight_halo * 0.15 + disc_glow * 0.45) * day_val * clear * vec3<f32>(1.0, 0.96, 0.88);
    }
    if (night > 0.0) {
        let moon_d = saturate(dot(v, frame.moon_direction));
        let moon_halo = fourth(saturate(5.5 * moon_d - 4.5));
        let moon_core = fourth(saturate(16.0 * moon_d - 15.0));
        rgb += (moon_halo * 0.65 + moon_core * 1.45) * moon_val * night * vec3<f32>(0.055, 0.115, 0.245);
    }

    // Blend below-horizon sky smoothly; underwater, stay deep ocean blue so
    // distant ocean edges never reveal a bright fog seam.
    if (frame.eye_in == 1u) {
        let uw_col = vec3<f32>(0.002, 0.010, 0.032) * (0.25 + 0.75 * day_val);
        rgb = mix(rgb, uw_col, saturate(0.85 - v.y * 1.6));
    } else if (v.y < 0.0) {
        rgb = mix(rgb, mix(frame.fog_color, rgb, 0.55), saturate(-v.y * 5.0));
    }

    // Multi-ribbon aurora borealis on clear nights.
    if (eff_aurora() && night > 0.0 && v.y > 0.05) {
        rgb += aurora_curtain(v) * night * night * (1.0 - 0.42 * moon_val);
    }

    // Native-resolution smooth volumetric clouds.
    let cloud_mode = eff_clouds();
    if (cloud_mode >= 2u && v.y > 0.015) {
        rgb = render_clouds(v, rgb, day_val, warm, forward, cloud_mode);
    }

    // Let Potato with sky_strength=0 stay completely vanilla.
    return vec4<f32>(max(mix(input.color.rgb, rgb, sky_strength), vec3<f32>(0.0)), input.color.a);
}
