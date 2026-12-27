import os
import subprocess
import sys

target = sys.argv[1] if len(sys.argv) > 1 else "android"
root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
haxedir = os.path.join(root, "export", "release", target, "haxe")
hxml = os.path.join(haxedir, "release.hxml")
mods = os.path.join(root, "cppia-mods")
out = os.path.join(root, "cppia-out")

if not os.path.isfile(hxml):
    sys.exit("No existe %s: compila el juego primero." % hxml)

classes = None
for folder in (root, haxedir, os.path.join(root, "export", "release", target, "obj")):
    candidate = os.path.join(folder, "export_classes.info")
    if os.path.isfile(candidate):
        classes = candidate
        break

if classes is None:
    sys.exit("No existe export_classes.info: compila el juego con CPPIA_ALLOWED.")

skip = ("-main ", "-m ", "--main ", "-cpp ", "--cpp ", "-cmd ", "--cmd ", "-D dll_export", "-D no-compilation")
with open(hxml, "r", encoding="utf-8") as f:
    base = [line.strip() for line in f if line.strip() and not line.strip().startswith(skip)]

names = []
if os.path.isdir(mods):
    names = sorted(n for n in os.listdir(mods) if os.path.isfile(os.path.join(mods, n, "Script.hx")))

os.makedirs(out, exist_ok=True)
with open(classes, "rb") as src, open(os.path.join(out, "export_classes.info"), "wb") as dst:
    dst.write(src.read())

failed = []
for name in names:
    build = os.path.join(out, name + ".hxml")
    with open(build, "w", encoding="utf-8") as f:
        f.write("\n".join(base + [
            "-cp " + os.path.join(mods, name),
            "-main Script",
            "-D dll_import=" + classes,
            "-cppia " + os.path.join(out, name + ".cppia"),
        ]) + "\n")
    print("Compilando " + name)
    if subprocess.call(["haxe", build], cwd=root) != 0:
        failed.append(name)
    os.remove(build)

if failed:
    sys.exit("Fallaron: " + ", ".join(failed))
print("Mods cppia compilados: %d" % len(names))
