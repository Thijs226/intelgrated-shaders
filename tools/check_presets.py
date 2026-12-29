"""Validate all twelve preset and shadow combinations with Horizon's own checker."""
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
    shadow = manifest["shadow"]
    if shadow.get("resolution_option") != "shadow_resolution":
        raise ValueError("The shadow map size must stay a player choice")
    if tuple(opts["shadow_resolution"]["values"]) != ("512", "1024", "2048") \
            or opts["shadow_resolution"]["default"] != "1024":
        raise ValueError("Keep 1024 the default shadow resolution")
    if shadow.get("entities_option") != "entity_shadows" or not opts["entity_shadows"]["default"]:
        raise ValueError("Entity shadows are on by default since 1.4 (the master switch still gates them)")
    if manifest.get("vertex", {}).get("file") != "vertex.wgsl":
        raise ValueError("The foliage sway needs its [vertex] stage")
    materials = {entry["id"]: entry for entry in manifest["materials"]}
    if set(materials) != {20, 21} or materials[20]["sprites"] != ["block/*_leaves"]:
        raise ValueError("Keep the foliage material ids: 20 leaves, 21 plants")
    if not any("short_grass" in pattern for pattern in materials[21]["sprites"]):
        raise ValueError("Material 21 must name the plants")
    if manifest.get("budget", {}).get("gpu_ms") != 2.5:
        raise ValueError("Keep the declared GPU budget at 2.5 ms")
    if manifest["sky"]["clouds"] != {"option": "quality", "values": [1, 2]}:
        raise ValueError("Only Low and Medium use the game's cloud layer")
    common = (PACK / "sun.wgsl").read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp) / PACK.name
        shutil.copytree(PACK, folder)
        terrain = (PACK / "terrain.wgsl").read_text(encoding="utf-8")
        for index, name in enumerate(PRESETS):
            constant = name.upper().replace(" ", "_")
            if not re.search(rf"const {constant}\s*=\s*{index}u;", common):
                raise ValueError(f"Wrong WGSL index for {name}")
            for shadows in ("false", "true"):
                # Give the checker matching manifest and override defaults in a disposable copy.
                selected = text.replace('default = "Medium"', f'default = "{name}"')
                selected = selected.replace('default = false', f'default = {shadows}', 1)
                (folder / "horizon-shaders.toml").write_text(selected, encoding="utf-8")
                (folder / "sun.wgsl").write_text(common.replace(
                    "override quality: u32 = 2u;", f"override quality: u32 = {index}u;"
                ), encoding="utf-8")
                (folder / "terrain.wgsl").write_text(terrain.replace(
                    "override cast_shadows: bool = false;", f"override cast_shadows: bool = {shadows};"
                ), encoding="utf-8")
                print(f"{name}, shadows {shadows}", flush=True)
                subprocess.run(["horizon-shader", "check", str(folder)], check=True)


if __name__ == "__main__":
    check_variants()
