// Foliage sway for leaves (material 20) and plants (material 21).
// Controlled by `eff_foliage_sway()` so users can toggle or tune wind sway
// independently on any preset. Phased by world position so shared corners
// always move together with zero mesh tearing.

fn vertex(input: VertexInput) -> vec3<f32> {
    let sway_mode = eff_foliage_sway();
    if (sway_mode <= 1u || (input.material != 20u && input.material != 21u)) {
        return input.position;
    }
    var scale = 1.0;
    if (sway_mode == 2u) {
        scale = 0.45;
    }
    let world = input.position + frame.camera_position;
    var amp = 0.044;
    if (input.material == 21u) {
        amp = 0.064 * saturate(1.0 - input.uv.y);
    }
    let weather_boost = 1.0 + frame.rain * 0.35 + frame.thunder * 0.25;
    let phase = dot(world.xz, vec2<f32>(0.31, 0.23)) + world.y * 0.37 + frame.time * 1.35;
    let gust = 0.85 + 0.30 * sin(phase * 0.43 + 1.7);
    let sway = sin(phase) * gust * amp * scale * weather_boost;
    return input.position + vec3<f32>(sway, sway * 0.18, sway * 0.62);
}
