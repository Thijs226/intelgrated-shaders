"""Validate all twelve preset and shadow combinations and 2.0.0 manifest invariants."""
import re
import shutil
import subprocess
import tempfile
import tomllib
from pathlib import Path

PACK = Path(__file__).resolve().parents[1] / "intelgrated_shaders"
PRESETS = ("Potato", "Low", "Medium", "High", "Extra High", "Ultra")


def check_variants():
    text = (PACK / "horizon-shaders.toml").read_text(encoding="utf-8")
    manifest = tomllib.loads(text)
    opts = {item["id"]: item for item in manifest["options"]}
    quality = opts["quality"]
    if tuple(quality["values"]) != PRESETS or quality["default"] != "Medium":
        raise ValueError("Keep the preset indices stable and use Medium as the default")
    if opts["cast_shadows"]["default"] or manifest["shadow"]["option"] != "cast_shadows":
        raise ValueError("The shadow pass must be opt-in")
    first_false_pos = text.index("default = false")
    if not (text.index('id = "cast_shadows"') < first_false_pos < text.index('id = "water_reflections"')):
        raise ValueError("cast_shadows must remain the first default = false option")
    shadow = manifest["shadow"]
    if shadow.get("resolution_option") != "shadow_resolution":
        raise ValueError("The shadow map size must stay a player choice")
    if tuple(opts["shadow_resolution"]["values"]) != ("512", "1024", "2048") \
            or opts["shadow_resolution"]["default"] != "1024":
        raise ValueError("Keep 1024 the default shadow resolution")
    if shadow.get("entities_option") != "entity_shadows" or not opts["entity_shadows"]["default"]:
        raise ValueError("Entity shadows are on by default (the master switch still gates them)")
    if manifest.get("reflection") != {"option": "water_reflections", "scale": 0.5} \
            or opts["water_reflections"]["default"]:
        raise ValueError("Water reflections must stay gated and off by default")
    if manifest.get("vertex", {}).get("file") != "vertex.wgsl":
        raise ValueError("The foliage sway needs its [vertex] stage")
    if manifest.get("sky", {}).get("scale") != 1.0 or manifest.get("sky", {}).get("clouds") is not False:
        raise ValueError("Sky must render at native resolution with pack volumetric clouds")
    materials = {entry["id"]: entry for entry in manifest["materials"]}
    if set(materials) != {20, 21} or materials[20]["sprites"] != ["block/*_leaves"]:
        raise ValueError("Keep the foliage material ids: 20 leaves, 21 plants")
    if not any("short_grass" in pattern for pattern in materials[21]["sprites"]):
        raise ValueError("Material 21 must name the plants")
    # Every option must appear on exactly one page.
    shown = []
    for page in manifest["pages"]:
        for item in page["items"]:
            if not item or item.startswith("page:"):
                continue
            shown.append(item)
    if len(shown) != len(set(shown)) or set(shown) != set(opts):
        missing = set(opts) - set(shown)
        extra = set(shown) - set(opts)
        raise ValueError(f"Page option mismatch: missing={missing}, extra={extra}, dupes={len(shown)-len(set(shown))}")
    if manifest.get("budget", {}).get("gpu_ms") != 2.5:
        raise ValueError("Keep the declared GPU budget at 2.5 ms")
    common = (PACK / "sun.wgsl").read_text(encoding="utf-8")
    for index, name in enumerate(PRESETS):
        constant = name.upper().replace(" ", "_")
        if not re.search(rf"const {constant}\s*=\s*{index}u;", common):
            raise ValueError(f"Wrong WGSL index for {name}")
    # Verify manifest-only options do NOT have WGSL overrides, and all others DO.
    manifest_only = {"shadow_resolution", "entity_shadows", "sun_angle"}
    for oid in opts:
        has_ovr = bool(re.search(rf"\boverride\s+{re.escape(oid)}\b", common))
        if oid in manifest_only and has_ovr:
            raise ValueError(f"Manifest-only option {oid} should not declare a WGSL override")
        if oid not in manifest_only and not has_ovr:
            raise ValueError(f"Option {oid} is missing its WGSL override in sun.wgsl")
    if shutil.which("horizon-shader") is None:
        print("Python manifest/WGSL invariants PASSED (horizon-shader CLI not on PATH; skipping CLI loop).")
        return
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp) / PACK.name
        shutil.copytree(PACK, folder)
        for index, name in enumerate(PRESETS):
            for shadows in ("false", "true"):
                selected = text.replace('default = "Medium"', f'default = "{name}"')
                selected = selected.replace('default = false', f'default = {shadows}', 1)
                (folder / "horizon-shaders.toml").write_text(selected, encoding="utf-8")
                (folder / "sun.wgsl").write_text(
                    common.replace("override quality: u32 = 2u;", f"override quality: u32 = {index}u;")
                          .replace("override cast_shadows: bool = false;", f"override cast_shadows: bool = {shadows};"),
                    encoding="utf-8",
                )
                print(f"{name}, shadows {shadows}", flush=True)
                subprocess.run(["horizon-shader", "check", str(folder)], check=True)


if __name__ == "__main__":
    check_variants()
