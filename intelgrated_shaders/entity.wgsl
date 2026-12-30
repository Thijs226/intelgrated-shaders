// Matched entity, item, hand, and particle shading so mobs and held items sit
// naturally in the pack's lighting, coloured block lights, and shadows.

fn entity(input: EntityInput) -> Surface {
    let base = input.albedo.rgb * input.tint.rgb * input.shade;
    let flashed = mix(base, input.overlay.rgb, input.overlay.a);
    let l_mode = eff_lighting();

    if (l_mode <= 1u) {
        return Surface(vec4<f32>(flashed * input.lightmap, input.albedo.a * input.tint.a));
    }

    var light = input.lightmap;
    if (eff_colored_lights() && input.light.x > 0.01) {
        let blc = block_light_color(input.position);
        let warm_tint = mix(vec3<f32>(1.0, 0.72, 0.38), blc.rgb, saturate(blc.a * 1.4));
        light = min(light + input.colored_light * 0.65, vec3<f32>(1.6));
        light = mix(light, light * warm_tint * 1.15, input.light.x * input.light.x * 0.45);
    }

    var rgb = flashed * light;
    if (frame.dimension == 0 && !input.full_light) {
        let sky = input.light.y * input.light.y;
        let day_val = day();
        let sun = copper();
        let sunlit = saturate(dot(input.normal, frame.sun_direction));
        var shift = vec3<f32>(-0.10, -0.02, 0.14)
                  + day_val * sky * vec3<f32>(0.24, 0.12, -0.14)
                  + sky * sun * vec3<f32>(0.30, -0.03, -0.16)
                  + (sunlit - 0.40) * vec3<f32>(0.22, 0.14, 0.04) * day_val * sky;
        if (l_mode == 2u) {
            shift *= 0.60;
        }
        rgb *= max(vec3<f32>(0.0), vec3<f32>(1.0) + shift * light_strength);

        if (cast_shadows && frame.has_shadow == 1u) {
            let dist = length(input.position);
            let fade = 1.0 - smoothstep(0.66, 0.96, dist / frame.shadow_distance);
            if (fade > 0.0 && frame.light_direction.y > 0.04) {
                let pos = shadow_position(input.position + 0.04 * input.normal + 0.025 * frame.light_direction);
                if (all(pos.xy > vec2<f32>(0.0)) && all(pos.xy < vec2<f32>(1.0))) {
                    let lit = textureSampleCompareLevel(shadow_map, shadow_sampler, pos.xy, pos.z);
                    let gate = fade * sky * smoothstep(0.04, 0.24, frame.light_direction.y) * (1.0 - frame.rain);
                    rgb *= vec3<f32>(1.0) - vec3<f32>(0.42, 0.35, 0.22) * gate * (1.0 - lit);
                }
            }
        }
    } else if (input.full_light) {
        // Gentle lift for glowing eyes, blaze rods, and lit particles so they bloom softly.
        rgb *= 1.18;
    }

    return Surface(vec4<f32>(max(rgb, vec3<f32>(0.0)), input.albedo.a * input.tint.a));
}
