// Native-resolution atmospheric sky dome with Rayleigh/Mie twilight scattering,
// aperiodic Beer-Powder 3D-shaded cumulus clouds (zero slice ghosting or tiling),
// high cirrus sheet, phase-lit sun/moon halos, and multi-ribbon aurora curtains.

fn aurora_curtain(v: vec3<f32>) -> vec3<f32> {
    let sweep = v.x * 2.4 - v.z * 1.2 + frame.time * 0.055;
    let base1 = 0.30 + 0.095 * sin(sweep) + 0.048 * sin(2.7 * sweep + 1.1);
    let h1 = v.y - base1;
    let rays1 = textureSampleLevel(noise, noise_sampler, vec2<f32>(sweep * 0.36, frame.time * 0.006), 0.0).a;
    let veil1 = smoothstep(-0.025, 0.04, h1) * (1.0 - smoothstep(0.03, 0.32, h1));
    let tint1 = mix(vec3<f32>(0.03, 0.32, 0.22), vec3<f32>(0.04, 0.22, 0.34), saturate(h1 * 3.8));
    let tint_top1 = mix(tint1, vec3<f32>(0.22, 0.05, 0.34), saturate((h1 - 0.10) * 5.2));
    let ribbon1 = tint_top1 * veil1 * (0.28 + rays1 * 0.85);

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
    let day_top = mix(vec3<f32>(1.14, 1.16, 1.20), vec3<f32>(0.70, 0.74, 0.80), frame.rain);
    let day_belly = mix(vec3<f32>(0.38, 0.49, 0.66), vec3<f32>(0.22, 0.26, 0.33), frame.rain);
    let dusk_top = vec3<f32>(1.28, 0.60, 0.28);
    let dusk_belly = vec3<f32>(0.30, 0.16, 0.32);

    let top_col = mix(day_top, dusk_top, warm) * light_mag +
                  vec3<f32>(0.016, 0.025, 0.052) * night_val * (0.35 + 0.65 * moonlight());
    let belly_col = mix(day_belly, dusk_belly, warm) * light_mag +
                    vec3<f32>(0.008, 0.013, 0.028) * night_val;
    let silver_col = mix(vec3<f32>(1.18, 1.12, 0.98), vec3<f32>(1.45, 0.62, 0.24), warm) * light_mag;

    let fwd2 = forward * forward;
    let fwd4 = fwd2 * fwd2;
    let hg_glow = fwd4 * 0.62 + fwd2 * 0.14;
    let horizon_fade = smoothstep(0.015, 0.18, v.y);

    var rgb = sky_rgb;

    // High curved cirrus veil on Extra High (4u) and Ultra (5u).
    if (cloud_mode >= 4u) {
        let cirrus_y = max(110.0, 310.0 - frame.camera_position.y);
        let c_xz = cloud_plane_xz(v, cirrus_y);
        var cirrus = cirrus_density(c_xz) * horizon_fade * 0.34;
        if (cloud_mode == 5u) {
            let wisp_uv = CLOUD_ROT_3 * (c_xz * 0.00019) + vec2<f32>(0.41, 0.83) + frame.time * vec2<f32>(0.0005, 0.0002);
            let wisp_s = textureSampleLevel(noise, noise_sampler, wisp_uv, 0.0).g;
            cirrus += smoothstep(0.58, 0.90, wisp_s) * horizon_fade * 0.13;
        }
        let cirrus_col = mix(top_col * 1.02, silver_col, hg_glow * 0.40);
        rgb = mix(rgb, cirrus_col, saturate(cirrus));
    }

    // Single continuous curved cumulus shell — eliminates discrete slice ghosting completely!
    let alt = max(44.0, 188.0 - frame.camera_position.y);
    let xz = cloud_plane_xz(v, alt);
    let detailed = cloud_mode >= 3u;
    let field = cumulus_field(xz, detailed);
    let coverage = field.x;
    let puff = field.y;

    if (coverage <= 0.002) {
        return rgb;
    }

    let sun_xz = frame.sun_direction.xz;
    var sun_trans = 1.0;
    var powder = 1.0;

    if (cloud_mode == 2u) {
        // Simple (Low): 1 fast sunward occlusion sample.
        let od = cloud_shadow_density(xz + sun_xz * 26.0);
        sun_trans = exp(-od * 1.35);
    } else if (cloud_mode == 3u) {
        // Volumetric (Medium/High): 2-tap Beer-Powder sunward optical depth.
        let od = cloud_shadow_density(xz + sun_xz * 20.0) * 0.55
               + cloud_shadow_density(xz + sun_xz * 54.0) * 0.45;
        sun_trans = exp(-od * 2.05);
        powder = mix(0.65, 1.0, 1.0 - exp(-od * 4.2));
    } else {
        // Volumetric+ (Extra High/Ultra): 3-tap Beer-Powder sunward optical depth.
        let od = cloud_shadow_density(xz + sun_xz * 16.0) * 0.42
               + cloud_shadow_density(xz + sun_xz * 44.0) * 0.34
               + cloud_shadow_density(xz + sun_xz * 92.0) * 0.24;
        sun_trans = exp(-od * 2.25);
        powder = mix(0.58, 1.0, 1.0 - exp(-od * 4.5));
    }

    // Soft 3D crown vs shaded base shading derived from continuous billow height + optical depth.
    let direct = saturate(sun_trans * (0.45 + 0.55 * puff) + (1.0 - puff) * 0.18 * sun_trans);
    let lit_factor = saturate(direct * powder * 0.78 + (1.0 - coverage * 0.55) * 0.22);
    var cloud_col = mix(belly_col, top_col, lit_factor);

    // Sunward forward-scattering silver/gold lining along thin cloud edges.
    let rim_mask = (1.0 - puff * 0.72) * (0.35 + 0.65 * sun_trans);
    cloud_col += silver_col * hg_glow * rim_mask * 0.78;

    // Gentle aerial blend into the horizon haze.
    let alpha = coverage * horizon_fade * mix(0.84, 0.96, puff);
    cloud_col = mix(rgb, cloud_col, smoothstep(0.015, 0.24, v.y) * 0.85 + 0.15);
    return mix(rgb, cloud_col, alpha);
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
    sky_day = mix(sky_day, vec3<f32>(0.68, 0.80, 0.92), horizon_t * 0.36);

    let rain_sky = mix(vec3<f32>(0.24, 0.29, 0.36), vec3<f32>(0.11, 0.14, 0.19), zenith_t);
    var rgb = mix(rain_sky, sky_day, clear);

    let night_zenith = vec3<f32>(0.004, 0.008, 0.026);
    let night_horizon = vec3<f32>(0.016, 0.028, 0.068) * (0.55 + 0.45 * moon_val);
    let sky_night = mix(night_horizon, night_zenith, smoothstep(0.0, 0.68, elev));
    rgb = mix(sky_night, rgb, day_val);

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
        let shoulder = smoothstep(0.08, 0.44, vy) * (1.0 - smoothstep(0.44, 0.90, vy));
        twilight += vec3<f32>(0.13, 0.045, 0.22) * shoulder * (0.35 + 0.65 * sun_side);
        rgb = mix(rgb, twilight, warm * 0.92);
    }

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

    if (frame.eye_in == 1u) {
        let uw_col = vec3<f32>(0.002, 0.010, 0.032) * (0.25 + 0.75 * day_val);
        rgb = mix(rgb, uw_col, saturate(0.85 - v.y * 1.6));
    } else if (v.y < 0.0) {
        rgb = mix(rgb, mix(frame.fog_color, rgb, 0.55), saturate(-v.y * 5.0));
    }

    if (eff_aurora() && night > 0.0 && v.y > 0.05) {
        rgb += aurora_curtain(v) * night * night * (1.0 - 0.42 * moon_val);
    }

    let cloud_mode = eff_clouds();
    if (cloud_mode >= 2u && v.y > 0.01) {
        rgb = render_clouds(v, rgb, day_val, warm, forward, cloud_mode);
    }

    return vec4<f32>(max(mix(input.color.rgb, rgb, sky_strength), vec3<f32>(0.0)), input.color.a);
}
