"""Check Urban Commons release content before signing and again after download."""
import re
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def check(condition, error):
    if not condition:
        raise ValueError(error)


def inspect_apk(apk):
    with zipfile.ZipFile(apk) as archive:
        check(archive.testzip() is None, "Damaged APK")
        names = set(archive.namelist())
        check(len(names) == len(archive.namelist()), "Duplicate APK entries")
        for source in ("runtime/city.json", "runtime/north.json", "runtime/streets.json", "north/text.json", "city/labels.json"):
            check(archive.read("assets/" + source) == (ROOT / "godot" / source).read_bytes(), source)
        for path in ("city/main.tscn", "north/main.tscn", "north/live.tscn"):
            remap = archive.read("assets/" + path + ".remap").decode("utf-8")
            target = re.search(r'path="res://([^"]+)"', remap)
            check(target and "assets/" + target[1] in names, path)
        for model in ("chair", "table"):
            check(any(n.startswith("assets/.godot/imported/" + model + ".glb-") and n.endswith(".scn")
                      for n in names), model)
        for name in names:
            if not name.startswith("assets/"):
                continue
            check(not re.search(r'/(check|capture|measure|verify|scenarios|diag|profile|references|private|\.local)',name), name)
            check(not name.endswith((".jpg",".jpeg",".keystore",".p12",".env",".log")), name)
            check(not re.search(rb'/home/|/Users/|[A-Za-z]:\\+Users|BEGIN PRIVATE KEY', archive.read(name)),name)
            if name.endswith(".gdc"):
                check((ROOT / "godot" / name[7:-1]).is_file(), name)
        for module in ("main", "park", "day", "places", "site_catalog", "comfort", "green_park", "grove", "cinema", "audience", "season", "intent", "chairs", "picnics", "district", "street_detail", "box_batch", "traffic", "seven_bryant", "curbside", "library", "ambience"):
            check("assets/city/" + module + ".gdc" in names, module)

    def dump(*args):
        return subprocess.check_output(["aapt2","dump",*args],encoding="utf-8")

    manifest = dump("xmltree", str(apk), "--file", "AndroidManifest.xml")
    check(":debuggable" not in manifest, "Unexpected debug build")
    print(dump("permissions", str(apk)).strip())
    info = dump("badging",str(apk))
    preset = (ROOT / "godot/export_presets.cfg").read_text(encoding="utf-8").split("[preset.1.options]")[1]
    code = re.search(r'version/code=([0-9]+)', preset)[1]
    version = re.search(r'version/name="([0-9.]+)"', preset)[1]
    for needle in ("name='org.urbancommons.localtest'", f"versionCode='{code}'", f"versionName='{version}'",
                   "launchable-activity: name='com.godot.game.GodotApp'", "native-code: 'arm64-v8a'"):
        check(needle in info, needle)
    print("APK PASS",info.splitlines()[0])


if __name__ == "__main__":
    inspect_apk(Path(sys.argv[1]))
