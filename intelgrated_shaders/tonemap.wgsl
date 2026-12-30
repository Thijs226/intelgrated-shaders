// AgX/ACES-inspired filmic tone curve for crisp, vibrant highlight rolloff
// without harsh clipping sunsets, sand, or lava. Never reads `previous`, so
// Horizon's TAA upscaling stays fully intact.

fn filmic_curve(x: vec3<f32>) -> vec3<f32> {
    let a = 2.51;
    let b = 0.03;
    let c = 2.43;
    let d = 0.59;
    let e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), vec3<f32>(0.0), vec3<f32>(1.0));
}

fn tonemap(input: TonemapInput) -> vec3<f32> {
    let mode = eff_tonemap();
    let hdr_in = max(input.color, vec3<f32>(0.0));
    if (mode <= 1u) {
        return clamp(hdr_in, vec3<f32>(0.0), vec3<f32>(frame.headroom));
    }

    if (frame.hdr == 1u) {
        // In HDR, keep light below headroom untouched and roll highlights smoothly.
        let peak = max(hdr_in.r, max(hdr_in.g, hdr_in.b));
        let soft = peak / (1.0 + max(peak - frame.headroom * 0.65, 0.0) / max(frame.headroom * 0.55, 0.01));
        let scale = select(1.0, soft / max(peak, 0.0001), peak > 0.0);
        return clamp(hdr_in * scale, vec3<f32>(0.0), vec3<f32>(frame.headroom));
    }

    // Gentle exposure balances Minecraft's bright daylight with filmic shoulder compression.
    var mapped = filmic_curve(hdr_in * 0.96);
    if (mode >= 3u) {
        // Vibrant Filmic: subtle saturation boost preserving natural clean hues.
        let lum = luminance(mapped);
        mapped = max(mix(vec3<f32>(lum), mapped, 1.12), vec3<f32>(0.0));
    }
    return clamp(mapped, vec3<f32>(0.0), vec3<f32>(1.0));
}
