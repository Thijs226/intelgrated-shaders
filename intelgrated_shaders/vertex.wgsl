// Foliage sway for the leaves (material 20) and plants (material 21) the
// manifest numbers. This stage shares the material's module and draws the
// shadow map too, so shadows sway with the leaves they belong to.
//
// Phased by the corner's own world position: corners two blocks share sit
// at the same world point, take the same offset and the mesh never tears.
// Leaves lean as whole cubes; plants are weighted toward the sprite's top
// (uv.y grows down the texture, so 1 - uv.y is the height up the sprite),
// which keeps their roots planted.
//
// The stage names no tint, shade, ao or shaded_tint, so terrain keeps its
// baked vertex colours and no look records are forced. Potato stands
// still, Low stirs, Medium and up get the full breeze with gentle gusts
// and a modest boost in rain or thunder.

fn vertex(input: VertexInput) -> vec3<f32> {
    if (quality == POTATO || (input.material != 20u && input.material != 21u)) {
        return input.position;
    }
    var scale = 1.0;
    if (quality == LOW) {
        scale = 0.45;
    }
    let world = input.position + frame.camera_position;
    var amp = 0.042;
    if (input.material == 21u) {
        amp = 0.060 * saturate(1.0 - input.uv.y);
    }
    let weather_boost = 1.0 + frame.rain * 0.35 + frame.thunder * 0.25;
    let phase = dot(world.xz, vec2<f32>(0.31, 0.23)) + world.y * 0.37 + frame.time * 1.35;
    let gust = 0.85 + 0.30 * sin(phase * 0.43 + 1.7);
    let sway = sin(phase) * gust * amp * scale * weather_boost;
    // Mostly across the wind's diagonal, with a little of the same motion
    // along it and a breath of lift, all from the one phased sway.
    return input.position + vec3<f32>(sway, sway * 0.18, sway * 0.62);
}
