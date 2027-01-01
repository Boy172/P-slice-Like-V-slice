import os
import re
import sys

root = os.path.join(sys.argv[1], "away3d")
if not os.path.isdir(root):
    root = os.path.join(sys.argv[1], "src", "away3d")
if not os.path.isdir(root):
    sys.exit("no se encontro away3d en " + sys.argv[1])

names = {"COMPRESSED": "compressed", "COMPRESSED_ALPHA": "compressedAlpha"}


def patch_case(match):
    name = match.group(1)
    if name in names:
        return "case v if (Std.string(v) == '" + names[name] + "'):"
    return "case v if (v == Context3DTextureFormat." + name + "):"


changed = 0
for folder, _, files in os.walk(root):
    for name in files:
        if not name.endswith(".hx"):
            continue
        path = os.path.join(folder, name)
        with open(path, encoding="utf-8", errors="surrogateescape", newline="") as f:
            text = f.read()
        new = re.sub(r"case Context3DTextureFormat\.(\w+):", patch_case, text)
        new = re.sub(r"= Context3DTextureFormat\.(COMPRESSED(?:_ALPHA)?);",
                     lambda m: "= cast '" + names[m.group(1)] + "';", new)
        new = re.sub(r"(?<!Std\.int\()(?<![\w.])((?:flash\.)?Lib\.getTimer\(\))", r"Std.int(\1)", new)
        if new != text:
            with open(path, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
                f.write(new)
            changed += 1

print("away3d parcheado (" + str(changed) + " archivos)" if changed else "away3d ya esta parcheado")
