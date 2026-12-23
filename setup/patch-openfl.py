import os
import sys

p = os.path.join(sys.argv[1], "src", "openfl", "display3D", "_internal", "ShaderCConverter.hx")

if not os.path.isfile(p):
    print("openfl sin convertidor BGFX, nada que parchear")
    raise SystemExit(0)

with open(p, encoding="utf-8", newline="") as f:
    t = f.read()

if "renameSwizzleUniforms" in t:
    print("openfl ya esta parcheado")
    raise SystemExit(0)

nl = "\r\n" if "\r\n" in t else "\n"
t = t.replace("\r\n", "\n")


def replace(old, new):
    global t
    if t.count(old) != 1:
        sys.exit("parche fallido en ShaderCConverter.hx: " + old)
    t = t.replace(old, new)


function = """	function renameSwizzleUniforms(source:String):String
	{
		swizzleAliases = new Map<String, String>();
		final swizzle:EReg = ~/^([xyzw]{1,4}|[rgba]{1,4}|[stpq]{1,4})$/;

		for (declaration in findDeclarations(source))
		{
			switch (declaration.qualifier)
			{
				case UNIFORM if (unpackUniform("", declaration.type) != null):
					for (name in declaration.names)
						if (swizzle.match(name)) swizzleAliases.set(name, 'openfl_swz_$name');
				default:
			}
		}

		if (!swizzleAliases.keys().hasNext()) return source;

		final edits:Array<SourceEdit> = [];

		for (token in tokenize(source))
		{
			if (token.type != IDENTIFIER) continue;

			final alias:Null<String> = swizzleAliases.get(token.data);
			if (alias == null) continue;

			edits.push({start: tokenStart(token), end: tokenEnd(token), text: alias});
		}

		return applyEdits(source, edits);
	}

	function renameReservedIdentifiers(source:String):String"""

replace("	var tokenizedSource:Null<String> = null;\n", "	var tokenizedSource:Null<String> = null;\n	var swizzleAliases:Map<String, String> = new Map<String, String>();\n")
replace("		source = renameReservedIdentifiers(source);\n", "		source = renameSwizzleUniforms(source);\n		source = renameReservedIdentifiers(source);\n")
replace("	function renameReservedIdentifiers(source:String):String", function)
replace("""		final internal:String = '${name}_internal';
""", """		var original:String = name;
		for (key => alias in swizzleAliases)
			if (alias == name) original = key;

		final internal:String = '${original}_internal';
""")
replace("new EReg('\\\\b${varying.name}\\\\b', 'g')", "new EReg('(?<![.\\\\w])${varying.name}\\\\b', 'g')")

with open(p, "w", encoding="utf-8", newline="") as f:
    f.write(t.replace("\n", nl))

print("openfl parcheado")
