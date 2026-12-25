import os
import sys

p = os.path.join(sys.argv[1], "openfl", "Texture.hx")
if not os.path.isfile(p):
    p = os.path.join(sys.argv[1], "source", "hxvlc", "openfl", "Texture.hx")
if not os.path.isfile(p):
    raise SystemExit("no se encontro Texture.hx de hxvlc en " + sys.argv[1])

with open(p, encoding="utf-8", newline="") as f:
    t = f.read()

nl = "\r\n" if "\r\n" in t else "\n"
t = t.replace("\r\n", "\n")

if "#elseif !openfl_funkin" in t:
    print("hxvlc ya esta parcheado")
    raise SystemExit(0)

old = "\t\t\t#else\n\t\t\tif (Context3D.__glMaxTextureMaxAnisotropy != 0)\n"
if t.count(old) != 1:
    raise SystemExit("parche fallido en Texture.hx de hxvlc")

t = t.replace(old, "\t\t\t#elseif !openfl_funkin\n\t\t\tif (Context3D.__glMaxTextureMaxAnisotropy != 0)\n")

with open(p, "w", encoding="utf-8", newline="") as f:
    f.write(t.replace("\n", nl))

print("hxvlc parcheado")
