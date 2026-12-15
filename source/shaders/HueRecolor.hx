package shaders;

class HueRecolor
{
	static var shaders:Array<HueRecolorShader> = [];

	public static function forLane(noteData:Int):FlxShader
	{
		if (noteData < 0 || noteData > 3 || ClientPrefs.data == null) return null;

		final pixel:Bool = PlayState.isPixelStage;
		final current:Array<FlxColor> = pixel ? ClientPrefs.data.arrowRGBPixel[noteData] : ClientPrefs.data.arrowRGB[noteData];
		final base:Array<FlxColor> = pixel ? ClientPrefs.defaultData.arrowRGBPixel[noteData] : ClientPrefs.defaultData.arrowRGB[noteData];
		if (current == null || base == null || current.length < 1 || base.length < 1) return null;

		final cur:FlxColor = current[0];
		final def:FlxColor = base[0];
		if (cur == def) return null;

		var hueShift:Float = (cur.hue - def.hue) / 360;
		if (hueShift < 0) hueShift += 1;

		final satMul:Float = FlxMath.bound(cur.saturation / Math.max(def.saturation, 0.05), 0, 3);
		final valMul:Float = FlxMath.bound(cur.brightness / Math.max(def.brightness, 0.05), 0, 2);

		var shader:HueRecolorShader = shaders[noteData];
		if (shader == null) shaders[noteData] = shader = new HueRecolorShader();
		shader.hueShift.value = [hueShift];
		shader.satMul.value = [satMul];
		shader.valMul.value = [valMul];
		return shader;
	}
}

class HueRecolorShader extends FlxShader
{
	@:glFragmentSource('
		#pragma header

		uniform float hueShift;
		uniform float satMul;
		uniform float valMul;

		vec3 rgb2hsv(vec3 c)
		{
			vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
			vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
			vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
			float d = q.x - min(q.w, q.y);
			float e = 1.0e-10;
			return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
		}

		vec3 hsv2rgb(vec3 c)
		{
			vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
			vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
			return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
		}

		void main()
		{
			vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
			if (color.a <= 0.0)
			{
				gl_FragColor = color;
				return;
			}

			vec3 straight = color.rgb / color.a;
			vec3 hsv = rgb2hsv(straight);
			hsv.x = fract(hsv.x + hueShift);
			hsv.y = clamp(hsv.y * satMul, 0.0, 1.0);
			hsv.z = clamp(hsv.z * valMul, 0.0, 1.0);
			gl_FragColor = vec4(hsv2rgb(hsv) * color.a, color.a);
		}')

	public function new()
	{
		super();
	}
}
