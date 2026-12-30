// The choice indices are part of saved Horizon settings. Append new ones at the end.
override quality: u32 = 2u;
const POTATO = 0u;
const LOW = 1u;
const MEDIUM = 2u;
const HIGH = 3u;
const EXTRA_HIGH = 4u;
const ULTRA = 5u;

fn day() -> f32 {
    return saturate(frame.sun_direction.y * 3.4 + 0.51);
}

fn copper() -> f32 {
    let y = frame.sun_direction.y;
    return saturate(min(1.38 - y * 2.85, 0.80 + y * 4.4)) * (1.0 - frame.rain);
}

fn fourth(x: f32) -> f32 {
    let xx = x * x;
    return xx * xx;
}

// How bright the moon is tonight: 1 at full moon, 0.08 at new. Naming
// frame.moon_phase is what makes the field exist (see the API reference).
// Phase runs 0 full to 4 new and back to 7 waxing gibbous.
fn moonlight() -> f32 {
    let p = f32(frame.moon_phase);
    let d = min(p, 8.0 - p);
    return 1.0 - 0.23 * d;
}
