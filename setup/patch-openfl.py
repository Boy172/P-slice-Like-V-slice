import os
import sys

assets = os.path.join(sys.argv[1], "src", "openfl", "utils", "Assets.hx")

if os.path.isfile(assets):
    with open(assets, encoding="utf-8", newline="") as f:
        a = f.read()
    crlf = "\r\n" if "\r\n" in a else "\n"
    a = a.replace("\r\n", "\n")
    if "#if !lime_bgfx" in a:
        print("openfl Assets ya esta parcheado")
    else:
        old = "\t\t\tbitmapData.getTexture(Lib.current.stage.context3D);\n\n\t\t\tbitmapData.__asset = true;"
        new = "\t\t\t#if !lime_bgfx\n\t\t\tif (hardware)\n\t\t\t#end\n" + old
        if a.count(old) != 1:
            sys.exit("parche fallido en Assets.hx de openfl")
        with open(assets, "w", encoding="utf-8", newline="") as f:
            f.write(a.replace(old, new).replace("\n", crlf))
        print("openfl Assets parcheado")

def patchFile(path, marker, pairs):
    if not os.path.isfile(path):
        return
    with open(path, encoding="utf-8", newline="") as f:
        text = f.read()
    crlf = "\r\n" if "\r\n" in text else "\n"
    text = text.replace("\r\n", "\n")
    name = os.path.basename(path)
    if marker in text:
        print(name + " ya esta parcheado")
        return
    for old, new in pairs:
        if text.count(old) != 1:
            sys.exit("parche fallido en " + name + ": " + old)
        text = text.replace(old, new)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text.replace("\n", crlf))
    print(name + " parcheado")


patchFile(os.path.join(sys.argv[1], "src", "openfl", "display3D", "_internal", "GLSL3Converter.hx"), "collectUserNames", [
    ("""		final edits:Array<SourceEdit> = [];

		for (token in tokenize(source))
		{
			if (token.type != IDENTIFIER && token.type != FIELD_SELECTION) continue;
""", """		final edits:Array<SourceEdit> = [];
		final userNames:Map<String, Bool> = collectUserNames(source);

		for (token in tokenize(source))
		{
			if (token.type == PREPROCESSOR_DIRECTIVE)
			{
				final renamed:String = renameDirectiveNames(token.data, userNames, interfaceNames);
				if (renamed != token.data) edits.push(createEdit(token, renamed));
				continue;
			}

			if (token.type != IDENTIFIER && token.type != FIELD_SELECTION) continue;
"""),
    ("""	function collectInterfaceNames(source:String):Map<String, Bool>
""", """	function collectUserNames(source:String):Map<String, Bool>
	{
		final names:Map<String, Bool> = new Map<String, Bool>();
		final define:EReg = ~/^\\s*#\\s*define\\s+([A-Za-z_][A-Za-z0-9_]*)/;
		final type:EReg = ~/^(void|float|int|bool|[ib]?vec[234]|mat[234])$/;
		var previous:String = "";

		for (token in tokenize(source))
		{
			if (token.type == PREPROCESSOR_DIRECTIVE)
			{
				if (define.match(token.data) && RESERVED_NAMES.exists(define.matched(1))) names.set(define.matched(1), true);
				continue;
			}

			if (RESERVED_NAMES.exists(token.data) && type.match(previous)) names.set(token.data, true);
			previous = token.data;
		}

		return names;
	}

	function renameDirectiveNames(directive:String, userNames:Map<String, Bool>, interfaceNames:Map<String, Bool>):String
	{
		if (!~/^\\s*#\\s*(define|undef|if|ifdef|ifndef|elif)\\b/.match(directive)) return directive;

		return ~/\\b[A-Za-z_][A-Za-z0-9_]*\\b/g.map(directive, function(match:EReg):String
		{
			final name:String = match.matched(0);

			if (!userNames.exists(name) || interfaceNames.exists(name)) return name;

			return name + "_";
		});
	}

	function collectInterfaceNames(source:String):Map<String, Bool>
"""),
])

patchFile(os.path.join(sys.argv[1], "src", "openfl", "display", "Shader.hx"), "__uploadFallback", [
    ("""						catch (e:Dynamic)
						{
							Lib.current.stage.__handleError(e);
						}
""", """						catch (e:Dynamic)
						{
							__uploadFallback(e);
						}
"""),
    ("""	@:noCompletion private function __initGL():Void
""", """	@:noCompletion private function __uploadFallback(error:Dynamic):Void
	{
		lime.utils.Log.println(Std.string(error));

		#if sys
		try
		{
			if (!sys.FileSystem.exists("./logs")) sys.FileSystem.createDirectory("./logs");
			sys.io.File.saveContent("./logs/shader_fallback_" + Std.int(Date.now().getTime() / 1000) + ".txt", Std.string(error));
		}
		catch (e:Dynamic) {}
		#end

		try
		{
			var alpha:Bool = glVertexSource.indexOf("openfl_Alphav") > -1;
			var fragment:String = __buildSourcePrefix(true)
				+ (alpha ? "varying float openfl_Alphav;\\n" : "")
				+ "varying vec2 openfl_TextureCoordv;\\nuniform sampler2D bitmap;\\n"
				+ "void main() { gl_FragColor = texture2D(bitmap, openfl_TextureCoordv)" + (alpha ? " * openfl_Alphav" : "") + "; }\\n";

			program.uploadSources(__buildSourcePrefix(false) + glVertexSource, fragment);
		}
		catch (e:Dynamic)
		{
			Lib.current.stage.__handleError(error);
		}
	}

	@:noCompletion private function __initGL():Void
"""),
])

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
