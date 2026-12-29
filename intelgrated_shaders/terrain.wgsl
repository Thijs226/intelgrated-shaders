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
    var strength = 1.0;
    if (quality == MEDIUM) {
        // Mellow's lesson: shade that removes less light and sits lighter
        // reads gentle rather than heavy. Medium takes that softer hand;
        // the higher presets keep the fuller shade their detail carries.
        tint = vec3<f32>(0.44, 0.385, 0.275);
        strength = 0.78;
    }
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
    return tint * gates * (1.0 - total) * strength;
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

// How far the point stored in the opaque depth buffer lies from the camera,
// rebuilt from the frame's own matrices. The depth is reversed (1 near, 0
// far and sky), which is the clip z the inverse projection expects.
fn behind_distance(screen: vec2<f32>, depth: f32) -> f32 {
    let ndc = vec3<f32>(screen.x * 2.0 - 1.0, 1.0 - screen.y * 2.0, depth);
    let view = frame.projection_inverse * vec4<f32>(ndc, 1.0);
    let world = frame.view_inverse * vec4<f32>(view.xyz / view.w, 0.0);
    return length(world.xyz);
}

fn surface_water(input: MaterialInput, base: vec3<f32>, sky: f32, daylight: f32, sun: f32) -> vec3<f32> {
    // Depth-based body colour on High and up: one read of the depth the
    // engine already keeps behind translucent terrain. Shallow water stays
    // bright and teal over its bed; deep water absorbs toward dark blue.
    // The curve saturates, so a sky pixel behind a shoreline (depth 0, the
    // far plane) can only reach the deep stop, never anything stranger.
    var body = base;
    if (quality >= HIGH) {
        let behind = textureLoad(opaque_depth, vec2<i32>(input.screen * frame.resolution), 0);
        let column = clamp(behind_distance(input.screen, behind) - length(input.position), 0.0, 20.0);
        let deep = 1.0 - exp(-column * 0.16);
        body = mix(base * vec3<f32>(1.06, 1.10, 1.02), base * vec3<f32>(0.36, 0.62, 0.95), deep);
    }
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
    let lunar = vec3<f32>(0.035, 0.066, 0.115) * (1.0 - day()) * moonlight();
    let light = select(lunar, solar * day(), sun_dot > 0.0);
    let water = body * vec3<f32>(0.65, 1.65, 0.82) + vec3<f32>(0.0, 0.052, 0.025) * daylight;
    var reflected = mix(frame.sky_color, vec3<f32>(0.98, 0.34, 0.14), sun * 0.75);
    if (quality >= HIGH) {
        let toward = saturate(0.5 + sun_dot * 0.5);
        reflected = mix(reflected, vec3<f32>(0.92, 0.28, 0.092), sun * toward * 0.5);
        reflected += vec3<f32>(0.016, 0.031, 0.068) * (1.0 - day()) * moonlight();
    }
    if (quality == ULTRA && frame.has_reflection == 1u) {
        // The engine's own mirror of the world, drawn at half resolution
        // because this stage names it: where terrain stands in the mirror,
        // water shows the shore, the trees and the roofs, not just the sky.
        // Where the mirror holds only sky (its alpha is 0) the pack's own
        // sky reflection above stands, sun path and all. Level 0 is named
        // outright: this helper runs under non-uniform flow, where implicit
        // derivatives are not available.
        let mirror = textureSampleLevel(reflection, reflection_sampler, input.screen, 0.0);
        reflected = mix(reflected, mirror.rgb, mirror.a * 0.62);
    }
    var rgb = mix(water, reflected, 0.46 * fourth(edge) * sky) +
              sparkle * light * sky * (1.0 - frame.rain);
    if (quality >= HIGH) {
        // A tight silver path under the moon, broken up by the same ripple
        // that breaks the sun's glints, and scaled by the moon's phase.
        let moon_dot = dot(reflected_ray, frame.moon_direction);
        let path = fourth(saturate(1.0 - 90.0 * (1.0 - abs(moon_dot))));
        rgb += vec3<f32>(0.30, 0.38, 0.52) * path * ripple * sky *
               (1.0 - day()) * moonlight() * (1.0 - frame.rain);
    }
    return rgb;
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

// The other dimensions get colour grading only. The sky stage draws the
// Overworld's dome alone (there is no pack sky for the Nether or the End),
// and the shadow camera follows the sun and moon, so neither place can be
// relit or shadowed from a pack; what a pack can do is grade the colour
// vanilla lit. Potato leaves every dimension exactly as vanilla draws it.
fn dimension_grade(input: MaterialInput, original: vec3<f32>) -> vec3<f32> {
    if (quality == POTATO) {
        return original;
    }
    if (frame.dimension == -1) {
        // The Nether warms toward ember: reds deepen, greens and blues
        // sink, and block light (lava spill, lamps, fire) warms further
        // than the dark does. What already glows lifts a little hotter, so
        // lava and lit fungus read as the cave's light sources. There are
        // no daylight terms: the Nether has no sky.
        let lamp = input.light.x * input.light.x;
        var rgb = original * vec3<f32>(1.07, 0.93, 0.85);
        rgb *= vec3<f32>(1.0) + lamp * vec3<f32>(0.10, 0.02, -0.04) * light_strength;
        rgb += original * input.emission * vec3<f32>(0.30, 0.10, 0.0) * light_strength;
        return rgb;
    }
    if (frame.dimension == 1) {
        // The End cools toward the void: a violet cast and a breath of
        // desaturation, so the islands sit in cold, empty light. While one
        // of the End's own sky flashes lasts, surfaces turned toward it
        // lift pale violet with it; the flash is the dimension's weather,
        // and the grade follows it rather than inventing light.
        let lum = dot(original, vec3<f32>(0.2126, 0.7152, 0.0722));
        var rgb = mix(vec3<f32>(lum), original, 0.90) * vec3<f32>(0.94, 0.92, 1.10);
        if (frame.end_flash > 0.0) {
            let facing = saturate(dot(input.normal, frame.end_flash_direction));
            rgb += vec3<f32>(0.30, 0.22, 0.48) * frame.end_flash * (0.25 + 0.75 * facing) * 0.12;
        }
        return rgb;
    }
    // Any other dimension (frame.dimension 2) gets a neutral hand. One with
    // a bedrock ceiling keeps its own light untouched; one with sky light
    // takes the gentlest part of the Overworld grade below — its base
    // colour shift, with no sun or moon terms, since another dimension's
    // sun need not behave like this one's.
    if (frame.has_ceiling == 1u || frame.has_skylight == 0u) {
        return original;
    }
    let sky = input.light.y * input.light.y;
    let shift = vec3<f32>(-0.10, -0.03, 0.12) + sky * vec3<f32>(0.25, 0.10, -0.16);
    return original * max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);
}

fn material(input: MaterialInput) -> Surface {
    let original = input.albedo.rgb * input.lit_tint;
    if (frame.dimension != 0) {
        return Surface(vec4<f32>(dimension_grade(input, original), input.albedo.a));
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
        // Twilight split tone, riding the same weight: while the sun is low
        // (sun, the copper factor, peaks then), faces turned away from it
        // cool toward blue as the lit ones warm — the dawn and dusk split.
        // Copper is 0 by noon and after dark, so it cannot leak into either.
        shift += sun * sky * (0.40 - sunlit) * vec3<f32>(-0.11, -0.015, 0.17) * daylight * sun_weight;
        // The night fill follows the moon: strong under a full moon, a
        // whisper at new moon, when the dark should stay dark.
        shift += (1.0 - day()) * sky * moonlight() * vec3<f32>(-0.05, 0.01, 0.13);
        rgb *= max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);
        // Highlight protection in full sun. Mellow, the Java pack this one
        // takes its manners from, blows sand white at noon: the warmth
        // above pushes bright, sky-lit surfaces past what their texture
        // can show. Here the result is pressed through a soft shoulder
        // instead — smooth, never quantised — gated to bright albedos in
        // daylight, so sand, snow and quartz keep their grain at midday
        // and nothing darker is touched.
        let albedo_peak = max(input.albedo.r, max(input.albedo.g, input.albedo.b));
        let bright = smoothstep(0.48, 0.68, albedo_peak) * daylight;
        if (bright > 0.0) {
            let lum = dot(rgb, vec3<f32>(0.2126, 0.7152, 0.0722));
            let over = max(lum - 0.78, 0.0);
            rgb *= 1.0 - bright * 0.85 * (over / (1.0 + over * 3.0));
        }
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
    if (quality >= HIGH && frame.eye_in == 0u) {
        // Distance mist that tracks the sky itself: mostly the frame's own
        // fog and sky colours (so rain grey and nightfall come along for
        // free), warmed toward copper only while the sun is low. High gets
        // half strength; Extra High and up the full breath.
        var mist_weight = 0.5;
        if (quality >= EXTRA_HIGH) {
            mist_weight = 1.0;
        }
        let far = smoothstep(16.0, 112.0, length(input.position));
        var mist = mix(frame.fog_color, frame.sky_color, 0.38);
        mist = mix(mist, vec3<f32>(0.85, 0.33, 0.15), sun * 0.55);
        rgb = mix(rgb, mist, far * sky * (0.057 + 0.065 * sun) * day() * mist_weight);
    }
    return Surface(vec4<f32>(rgb, input.albedo.a));
}
