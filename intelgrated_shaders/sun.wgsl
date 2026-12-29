// Contributions in linear light. The sun fades below the horizon.
fn day() -> f32 {
    return saturate(frame.sun_direction.y * 3.4 + 0.51);
}

fn copper() -> f32 {
    let y = frame.sun_direction.y;
    return saturate(min(1.38 - y * 2.85, 0.80 + y * 4.4)) * (1.0 - frame.rain);
}
