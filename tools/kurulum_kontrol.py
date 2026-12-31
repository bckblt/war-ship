"""War Ship için yerel ve dış bağımlılıksız kurulum kontrolü. Python 3.9+."""
import argparse
from pathlib import Path
import re
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[1]
FLEET = ("tier1_schooner", "tier2_brig", "tier3_corvette", "tier4_frigate",
         "tier5_ship_of_the_line")

GODOT_PROBE = """extends SceneTree

func _initialize() -> void:
    var scenes := ["res://main.tscn", "res://ship/PinnaceTemplate.tscn"]
    for file in DirAccess.get_files_at("res://ship/tiers"):
        if file.ends_with(".tscn"):
            scenes.append("res://ship/tiers/" + file)
    if scenes.size() != 7:
        push_error("Beklenen sahne sayısı 7")
        quit(2)
        return
    for path in scenes:
        var scene = load(path)
        if not scene is PackedScene or not scene.can_instantiate():
            push_error(path)
            quit(3)
            return
        print("SAHNE ", path)
    print("WARSHIP_RESOURCES_OK")
    quit(0)
"""

BLENDER_PROBE = """import bpy
import sys
from pathlib import Path
for filename in sys.argv[sys.argv.index("--") + 1:]:
    source = Path(filename)
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    if Path(bpy.data.filepath).resolve() != source.resolve():
        raise RuntimeError(filename)
    meshes = sum(obj.type == "MESH" for obj in bpy.data.objects)
    if not meshes:
        raise RuntimeError("Boş model " + filename)
    print("MODEL", source.name, "MESH", meshes)
print("WARSHIP_BLENDER_OK")
"""


def run(args, timeout=180):
    proc = subprocess.run([str(a) for a in args], cwd=ROOT, text=True,
                          encoding="utf-8", errors="replace", timeout=timeout,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if proc.returncode:
        raise RuntimeError(f"Çıkış {proc.returncode}\n{proc.stdout[-1600:]}")
    return proc.stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, help="Godot editörünün çalıştırılabilir dosyası")
    parser.add_argument("--blender", required=True, help="Blender çalıştırılabilir dosyası")
    parser.add_argument("--import-assets", action="store_true",
                        help="Önce Godot içe aktarımını çalıştır. Editör aynı projede kapalı olmalı.")
    args = parser.parse_args()
    godot = Path(args.godot).expanduser().absolute()
    blender = Path(args.blender).expanduser().absolute()
    model_dir = ROOT / "assets/ships/source_blend"
    models = [model_dir / (name + ".blend") for name in (*FLEET, "fleet_showcase")]
    glbs = [ROOT / "assets/ships" / name / (name + ".glb") for name in FLEET]
    required = [godot, blender, ROOT / "project.godot", ROOT / "main.tscn",
                ROOT / "addons/godot_mcp/plugin.cfg", model_dir / ".gdignore",
                ROOT / "assets/pirate_ship/model/ship_pinnace_1k.fbx", *models, *glbs]
    for path in required:
        if not path.is_file():
            raise FileNotFoundError(path)
    for path in glbs:
        with path.open("rb") as stream:
            if stream.read(4) != b"glTF":
                raise RuntimeError(f"GLB dosyası eksik veya geçersiz {path}")
    for program, pattern in [(godot, r"4\.7\.2\.stable"), (blender, r"Blender 5\.3\.1\b")]:
        version = run([program, "--version"])
        print(version.splitlines()[0])
        if not re.search(pattern, version):
            print("UYARI | Referans sürümden farklı", program)
    engine = [godot, "--headless", "--path", ROOT]
    warnings = []
    with tempfile.TemporaryDirectory(prefix="war-ship-check-") as work:
        if args.import_assets:
            out = run(engine + ["--import"], timeout=1200)
            warnings = [s for s in out.splitlines() if "ERROR:" in s or "WARNING:" in s]
            for line in warnings:
                print("İÇE AKTARIM |", line)
        gd = Path(work) / "check.gd"
        gd.write_text(GODOT_PROBE, encoding="utf-8")
        out = run(engine + ["--script", gd])
        if "WARSHIP_RESOURCES_OK" not in out or "ERROR:" in out:
            raise RuntimeError(out[-2200:])
        print(out.strip())
        py = Path(work) / "models.py"
        py.write_text(BLENDER_PROBE, encoding="utf-8")
        out = run([blender, "--background", "--factory-startup", "--disable-autoexec",
                   "--python-exit-code", "5", "--python", py, "--", *models], timeout=600)
        if "WARSHIP_BLENDER_OK" not in out:
            raise RuntimeError(out[-1600:])
        print("\n".join(line for line in out.splitlines() if line.startswith("MODEL ")))
    print("Kaynak kontrolü geçti. Grafik, kapanış ve MCP bağlantılarını ayrıca doğrula.")
    return 2 if any("ERROR:" in s for s in warnings) else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError, subprocess.TimeoutExpired) as exc:
        print("KONTROL BAŞARISIZ |", exc, file=sys.stderr)
        sys.exit(1)
