import os
import sys

folder = os.path.join(sys.argv[1], "flixel", "graphics", "tile")

items = {
    "FlxDrawQuadsItem.hx": "if (rects.length == 0)",
    "FlxDrawTrianglesItem.hx": "if (numTriangles <= 0)",
}

for name, check in items.items():
    p = os.path.join(folder, name)

    with open(p, encoding="utf-8", newline="") as f:
        t = f.read()

    if "parameter == null" in t:
        print(name + " ya esta parcheado")
        continue

    nl = "\r\n" if "\r\n" in t else "\n"
    t = t.replace("\r\n", "\n")

    replacements = [
        (check, check[:-1] + " || graphics == null || graphics.bitmap == null)"),
        ("if (parameter.value == null)\n", "if (parameter == null)\n\t\t\treturn;\n\t\tif (parameter.value == null)\n"),
    ]

    for old, new in replacements:
        if t.count(old) != 1:
            sys.exit("parche fallido en " + name + ": " + old)
        t = t.replace(old, new)

    with open(p, "w", encoding="utf-8", newline="") as f:
        f.write(t.replace("\n", nl))

    print(name + " parcheado")
