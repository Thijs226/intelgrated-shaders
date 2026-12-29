override light_strength: f32 = 1.0;
override water_strength: f32 = 1.0;

// A planar sky reflection, varied by texels from the game's animated water.
// The square and fourth powers give a smooth lobe with a finite extent.
fn surface_water(input: MaterialInput, base: vec3<f32>, sky: f32, daylight: f32, sun: f32) -> vec3<f32> {
    let ray = normalize(input.position);
    let edge = saturate(1.0 + ray.y);
    let grazing = (edge * edge) * (edge * edge);
    let reflected_ray = ray * vec3<f32>(1.0, -1.0, 1.0);
    let sun_dot = dot(reflected_ray, frame.sun_direction);
    let highlight = saturate(1.0 - 25.0 * (1.0 - abs(sun_dot)));
    let ripple = saturate(1.6 * input.albedo.g - 0.36);
    let sparkle = (highlight * highlight) * (highlight * highlight) * (0.18 + 3.2 * ripple);

    // Horizon's moon is opposite the sun. Fade near the horizon and in rain.
    let clear = 1.0 - frame.rain;
    let solar = mix(vec3<f32>(1.0, 0.97, 0.83), vec3<f32>(1.0, 0.46, 0.11), sun);
    let lunar = vec3<f32>(0.035, 0.066, 0.115) * (1.0 - day());
    let light = select(lunar, solar * day(), sun_dot > 0.0);
    let water = base * vec3<f32>(0.65, 1.65, 0.82) + vec3<f32>(0.0, 0.052, 0.025) * daylight;
    let reflected = mix(frame.sky_color, vec3<f32>(0.98, 0.34, 0.14), sun * 0.75);
    return mix(water, reflected, 0.46 * grazing * sky) + sparkle * light * sky * clear;
}

fn material(input: MaterialInput) -> Surface {
    // Preserve Horizon's interpolation, local light colours, cutouts and alpha.
    let original = input.albedo.rgb * input.lit_tint;
    if (frame.dimension != 0) {
        return Surface(vec4<f32>(original, input.albedo.a));
    }
    let sky = input.light.y * input.light.y;
    let daylight = day() * sky * (1.0 - frame.rain * 0.74);
    let sun = copper();
    let lamp = input.light.x * input.light.x * (1.0 - daylight);
    let shift = vec3<f32>(-0.21, -0.06, 0.24) + daylight * vec3<f32>(0.50, 0.21, -0.32)
              + sky * sun * vec3<f32>(0.57, -0.09, -0.33) + lamp * vec3<f32>(0.60, 0.10, -0.44);
    var rgb = original * (vec3<f32>(1.0) + shift * light_strength);

    // Only top faces facing a camera in air. Skip walls, waterfalls and submerged views.
    if (water_strength > 0.0 && input.fluid == 1u && frame.eye_in == 0u && input.normal.y > 0.65) {
        rgb = mix(rgb, surface_water(input, rgb, sky, daylight, sun), water_strength);
    }
    return Surface(vec4<f32>(rgb, input.albedo.a));
}
