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


patchFile(os.path.join(sys.argv[1], "src", "openfl", "display", "Shader.hx"), "fragment += glFragmentSource;", [
    ("""			// do NOT mess with the frag data if the shader has it's own!
			__processedFragmentSource = fragment += (~/gl_FragData\\s*\\[\\s*[0-9]/.match(glFragmentSource) ? glFragmentSource : __applyFragData(glFragmentSource));
""", """			__processedFragmentSource = fragment += glFragmentSource;
""")
])

patchFile(os.path.join(sys.argv[1], "src", "openfl", "display3D", "textures", "Texture.hx"), "var levelWidth", [
    ("""		if (__context.isBGFX)
		{
			var bgfx = __context.bgfx;
			var flags:Int64 = Int64.make(0, 0);""", """		if (__context.isBGFX)
		{
			if (miplevel > 0) return;

			var bgfx = __context.bgfx;
			var flags:Int64 = Int64.make(0, 0);"""),
    ("""			__context.__bindGLTexture2D(__textureID);
			__uploadTexture2D(__textureTarget, __width, __height, __internalFormat, __format, data);
			__context.__bindGLTexture2D(null);
""", """			__context.__bindGLTexture2D(__textureID);
			if (miplevel == 0)
			{
				__uploadTexture2D(__textureTarget, __width, __height, __internalFormat, __format, data);
			}
			else
			{
				var levelWidth = __width >> miplevel;
				var levelHeight = __height >> miplevel;
				if (levelWidth > 0 || levelHeight > 0)
				{
					if (levelWidth == 0) levelWidth = 1;
					if (levelHeight == 0) levelHeight = 1;
					gl.texImage2D(__textureTarget, miplevel, __internalFormat, levelWidth, levelHeight, 0, __format, gl.UNSIGNED_BYTE, data);
				}
			}
			__context.__bindGLTexture2D(null);
""")
])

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

display = os.path.join(sys.argv[1], "src", "openfl", "display")

patchFile(os.path.join(display, "Context3DRenderer.hx"), "__framebufferFetch", [
    ("""	@:noCompletion private static var __standardDerivativesSupported:Null<Bool>;
""", """	@:noCompletion private static var __standardDerivativesSupported:Null<Bool>;
	@:noCompletion private static var __framebufferFetch:String;
"""),
    ("""			default:
				__blendRenderTargetBitmap = __resizeBlendBitmap(__blendRenderTargetBitmap, width, height);
""", """			default:
				if (__currentShader != null && __currentShader.__readsFramebuffer)
				{
					__setBlendTransform(0, 0, 0, 0);
					__setBlendTransformMerge(0, 0, 0, 0);
					__blendSourceMerge = null;
					__blendSource = null;
					return;
				}

				__blendRenderTargetBitmap = __resizeBlendBitmap(__blendRenderTargetBitmap, width, height);
"""),
])

patchFile(os.path.join(display, "OpenGLRenderer.hx"), "__framebufferFetch", [
    ("""		if (__drawBuffersEXT == null)
""", """		if (Context3DRenderer.__framebufferFetch == null && parent.__context.type == OPENGLES)
		{
			if (exts.contains("EXT_shader_framebuffer_fetch")) Context3DRenderer.__framebufferFetch = "EXT";
			else if (exts.contains("ARM_shader_framebuffer_fetch")) Context3DRenderer.__framebufferFetch = "ARM";
		}
		if (__drawBuffersEXT == null)
"""),
])

patchFile(os.path.join(display, "Shader.hx"), "__framebufferFetchSource", [
    ("""	@:noCompletion private function __initGL():Void
""", """	@:noCompletion private static var __framebufferFetchFailed:Map<String, Bool> = new Map();
	@:noCompletion private var __readsFramebuffer:Bool;

	@:noCompletion private function __framebufferFetchSource(vertex:String, fragment:String):String
	{
		final name:String = Context3DRenderer.__framebufferFetch;
		if (name == null || __glVersion != "100" || __framebufferFetchFailed.exists(vertex + fragment) || __needsGLES3Source(fragment)) return null;

		final line:String = "vec4 bg = texture2D(openfl_BlendBitmap, blendCoord);";
		if (fragment.indexOf(line) == -1) return null;

		final cut:Int = fragment.indexOf("\\n") + 1;
		final color:String = name == "ARM" ? "gl_LastFragColorARM" : "gl_LastFragData[0]";
		final source:String = fragment.substr(0, cut) + "#extension GL_" + name + "_shader_framebuffer_fetch : require\\n" + fragment.substr(cut);
		return StringTools.replace(source, line,
			"vec4 bg; if (openfl_BlendBitmapTransform.x == 0.0) bg = " + color + "; else bg = texture2D(openfl_BlendBitmap, blendCoord);");
	}

	@:noCompletion private function __initGL():Void
"""),
    ("""			var id = vertex + fragment;
""", """			final fetchFragment:String = __context.isBGFX || __processOnly ? null : __framebufferFetchSource(vertex, fragment);
			__readsFramebuffer = fetchFragment != null;

			var id = vertex + (fetchFragment != null ? fetchFragment : fragment);
"""),
    ("""					program = __context.createProgram(GLSL);

					if (Lib.current.stage.__uncaughtErrorEvents.__enabled)
""", """					program = __context.createProgram(GLSL);

					if (fetchFragment != null)
					{
						try
						{
							program.uploadSources(vertex, fetchFragment);
						}
						catch (e:Dynamic)
						{
							lime.utils.Log.println(Std.string(e));
							__framebufferFetchFailed.set(vertex + fragment, true);
							program = null;
							__initGL();
							return;
						}
					}
					else if (Lib.current.stage.__uncaughtErrorEvents.__enabled)
"""),
])

patchFile(os.path.join(display, "Shader.hx"), "__setBlendVariant", [
    ("""			final fetchFragment:String = __context.isBGFX || __processOnly ? null : __framebufferFetchSource(vertex, fragment);
""", """			final blendCheck:String = "return openfl_BlendMode != OPENFL_BLEND_NONE;";
			__canSkipBlend = !__context.isBGFX && !__processOnly && fragment.indexOf(blendCheck) != -1;
			final skipBlend:Bool = __canSkipBlend && !__blendVariant;
			if (skipBlend) fragment = StringTools.replace(fragment, blendCheck, "return false;");

			final fetchFragment:String = __context.isBGFX || __processOnly || skipBlend ? null : __framebufferFetchSource(vertex, fragment);
"""),
    ("""			__glSourceDirty = false;
			program = null;
""", """			__glSourceDirty = false;
			program = null;
			__otherProgram = null;
			__blendVariant = false;
"""),
    ("""	@:noCompletion private function __initGL():Void
""", """	@:noCompletion private var __canSkipBlend:Bool;
	@:noCompletion private var __blendVariant:Bool;
	@:noCompletion private var __otherProgram:Program3D;
	@:noCompletion private var __otherIndices:Array<Dynamic>;
	@:noCompletion private var __otherReadsFramebuffer:Bool;

	@:noCompletion private function __setBlendVariant(value:Bool):Void
	{
		if (!__canSkipBlend || __blendVariant == value || program == null || __glSourceDirty) return;

		final previous:Program3D = program;
		final previousReads:Bool = __readsFramebuffer;
		final previousIndices:Array<Dynamic> = [];
		for (input in __inputBitmapData) previousIndices.push(input.index);
		for (parameter in __paramBool) previousIndices.push(parameter.index);
		for (parameter in __paramFloat) previousIndices.push(parameter.index);
		for (parameter in __paramInt) previousIndices.push(parameter.index);

		__blendVariant = value;

		if (__otherProgram != null)
		{
			program = __otherProgram;
			__readsFramebuffer = __otherReadsFramebuffer;
			var i:Int = 0;
			for (input in __inputBitmapData) input.index = __otherIndices[i++];
			for (parameter in __paramBool) parameter.index = __otherIndices[i++];
			for (parameter in __paramFloat) parameter.index = __otherIndices[i++];
			for (parameter in __paramInt) parameter.index = __otherIndices[i++];
		}
		else
		{
			program = null;
			__initGL();
		}

		__otherProgram = previous;
		__otherIndices = previousIndices;
		__otherReadsFramebuffer = previousReads;

		__context.setProgram(program);
		__context.__flushProgram();
		__enableGL();
	}

	@:noCompletion private function __initGL():Void
"""),
])

patchFile(os.path.join(display, "Context3DRenderer.hx"), "__setBlendVariant", [
    ("""		if (__shaderBlendMode != null) __updateBlendBitmap();
""", """		if (__currentShader != null) __currentShader.__setBlendVariant(__shaderBlendMode != null);

		if (__shaderBlendMode != null) __updateBlendBitmap();
"""),
])

patchFile(os.path.join(sys.argv[1], "src", "openfl", "display3D", "backends", "opengl", "OpenGLContext3D.hx"), "surfaceRatioY", [
    ("""				var contextHeight = Std.int(parent.__stage.window.height * parent.__stage.window.scale);
				scissorY = contextHeight - scissorHeight - scissorY;
""", """				var contextHeight = Std.int(parent.__stage.window.height * parent.__stage.window.scale);
				#if android
				var surfaceWidth = parent.backBufferWidth;
				var surfaceHeight = parent.backBufferHeight;
				#if !openfl_dpi_aware
				if (!parent.__backBufferWantsBestResolution)
				{
					surfaceWidth = Std.int(surfaceWidth * parent.__stage.window.scale);
					surfaceHeight = Std.int(surfaceHeight * parent.__stage.window.scale);
				}
				#end
				var surfaceRatioX:Float = surfaceWidth / Std.int(parent.__stage.window.width * parent.__stage.window.scale);
				var surfaceRatioY:Float = surfaceHeight / contextHeight;
				if (surfaceRatioX < 0.999 || surfaceRatioY < 0.999)
				{
					scissorX = Std.int(scissorX * surfaceRatioX);
					scissorY = Std.int(scissorY * surfaceRatioY);
					scissorWidth = Math.ceil(scissorWidth * surfaceRatioX);
					scissorHeight = Math.ceil(scissorHeight * surfaceRatioY);
					contextHeight = surfaceHeight;
				}
				#end
				scissorY = contextHeight - scissorHeight - scissorY;
"""),
    ("""				var y = Std.int((parent.__stage.window.height * parent.__stage.window.scale) - scaledBackBufferHeight - (__stage3D == null ? 0 : __stage3D.y));
""", """				var y = Std.int((parent.__stage.window.height * parent.__stage.window.scale) - scaledBackBufferHeight - (__stage3D == null ? 0 : __stage3D.y));
				#if android
				if (__stage3D == null) y = 0;
				#end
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
