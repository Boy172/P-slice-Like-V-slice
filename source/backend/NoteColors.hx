package backend;

import objects.Note;
import shaders.NoteColorShader;

class NoteColors
{
	public static inline var SOLID:Int = 0;
	public static inline var MIX:Int = 1;
	public static inline var PULSE:Int = 2;
	public static inline var RAINBOW:Int = 3;
	public static inline var SHIFT:Int = 4;

	public static final STYLE_NAMES:Array<String> = ['SOLID', 'MIX', 'PULSE', 'RAINBOW', 'SHIFT'];
	public static final DEFAULTS:Array<FlxColor> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];
	public static final DEFAULT_SECONDS:Array<FlxColor> = [0xFF5B2DFF, 0xFF2E7BFF, 0xFFFFE135, 0xFFFF8A1E];

	public static var time:Float = 0;

	static var shaders:Array<NoteColorShader> = [null, null, null, null];
	static var cusps:Map<Int, Float> = new Map();

	public static function usesSecond(style:Int):Bool
		return style == MIX || style == PULSE || style == SHIFT;

	public static function animated(style:Int):Bool
		return style == PULSE || style == RAINBOW || style == SHIFT;

	static function prepare():Void
	{
		var data = ClientPrefs.data;
		if (data.noteColors == null)
			data.noteColors = [
				for (i in 0...4)
					data.arrowRGB[i][0] != ClientPrefs.defaultData.arrowRGB[i][0] ? data.arrowRGB[i][0] : 0
			];
		if (data.noteColorsSecond == null)
			data.noteColorsSecond = [0, 0, 0, 0];
		if (data.noteColorStyles == null)
			data.noteColorStyles = [0, 0, 0, 0];
	}

	public static function get(lane:Int):FlxColor
	{
		prepare();
		var value:Int = ClientPrefs.data.noteColors[lane];
		return value == 0 ? DEFAULTS[lane] : FlxColor.fromInt(value | 0xFF000000);
	}

	public static function getSecond(lane:Int):FlxColor
	{
		prepare();
		var value:Int = ClientPrefs.data.noteColorsSecond[lane];
		return value == 0 ? DEFAULT_SECONDS[lane] : FlxColor.fromInt(value | 0xFF000000);
	}

	public static function getStyle(lane:Int):Int
	{
		prepare();
		var value:Int = ClientPrefs.data.noteColorStyles[lane];
		return value >= 0 && value < STYLE_NAMES.length ? value : SOLID;
	}

	public static function isCustom(lane:Int):Bool
		return getStyle(lane) != SOLID || (get(lane) & 0xFFFFFF) != (DEFAULTS[lane] & 0xFFFFFF);

	public static function set(lane:Int, color:FlxColor):Void
	{
		prepare();
		ClientPrefs.data.noteColors[lane] = color | 0xFF000000;
		refresh(lane);
	}

	public static function setSecond(lane:Int, color:FlxColor):Void
	{
		prepare();
		ClientPrefs.data.noteColorsSecond[lane] = color | 0xFF000000;
		refresh(lane);
	}

	public static function setStyle(lane:Int, style:Int):Void
	{
		prepare();
		ClientPrefs.data.noteColorStyles[lane] = style;
		refresh(lane);
	}

	public static function reset(lane:Int):Void
	{
		prepare();
		ClientPrefs.data.noteColors[lane] = 0;
		ClientPrefs.data.noteColorsSecond[lane] = 0;
		ClientPrefs.data.noteColorStyles[lane] = SOLID;
		refresh(lane);
	}

	public static function copyTo(from:Int, to:Int):Void
	{
		var first:FlxColor = get(from);
		var second:FlxColor = getSecond(from);
		var style:Int = getStyle(from);
		set(to, first);
		setSecond(to, second);
		setStyle(to, style);
	}

	public static function apply():Void
	{
		prepare();
		for (lane in 0...4)
			refresh(lane);
	}

	public static function update(elapsed:Float):Void
	{
		prepare();
		var styles:Array<Int> = ClientPrefs.data.noteColorStyles;
		if (!animated(styles[0]) && !animated(styles[1]) && !animated(styles[2]) && !animated(styles[3]))
			return;

		time = (time + elapsed) % 3600;
		for (lane in 0...4)
			if (animated(styles[lane]))
				refresh(lane);
	}

	static function refresh(lane:Int):Void
	{
		var data = ClientPrefs.data;
		var normal:Array<FlxColor> = palette(lane, ClientPrefs.defaultData.arrowRGB[lane]);
		var pixel:Array<FlxColor> = palette(lane, ClientPrefs.defaultData.arrowRGBPixel[lane]);
		for (i in 0...3)
		{
			data.arrowRGB[lane][i] = normal[i];
			data.arrowRGBPixel[lane][i] = pixel[i];
		}

		var global = Note.globalRgbShaders[lane];
		if (global != null)
		{
			var colors:Array<FlxColor> = PlayState.isPixelStage ? pixel : normal;
			global.r = colors[0];
			global.g = colors[1];
			global.b = colors[2];
		}

		if (shaders[lane] != null)
			configure(shaders[lane], lane);
	}

	static function palette(lane:Int, fallback:Array<FlxColor>):Array<FlxColor>
	{
		if (!isCustom(lane))
			return fallback.copy();

		var style:Int = getStyle(lane);
		var main:FlxColor = style == MIX ? get(lane) : colorAt(lane);
		var highlight:FlxColor = style == MIX ? getSecond(lane) : FlxColor.WHITE;
		var lch:Array<Float> = toLch(main);
		return [main, highlight, fromLch(lch[0] * 0.42, lch[1] * 0.8, lch[2] + 8)];
	}

	public static function colorAt(lane:Int):FlxColor
	{
		var first:FlxColor = get(lane);
		var second:FlxColor = getSecond(lane);
		switch (getStyle(lane))
		{
			case PULSE:
				return interpolate(first, second, 0.5 + 0.5 * Math.sin(time * 3.2 + lane * 0.8));
			case RAINBOW:
				return rainbow(first, time * 0.25 + lane * 0.111);
			case SHIFT:
				var t:Float = (time * 0.6 + lane * 0.25) % 2;
				if (t > 1)
					t = 2 - t;
				return interpolate(first, second, t * t * (3 - 2 * t));
			case MIX:
				return interpolate(first, second, 0.5);
			default:
				return first;
		}
	}

	public static function recolorShader(lane:Int):NoteColorShader
	{
		if (lane < 0 || lane > 3 || (PlayState.SONG != null && PlayState.SONG.disableNoteRGB == true) || !isCustom(lane))
			return null;

		if (shaders[lane] == null)
			shaders[lane] = new NoteColorShader();
		configure(shaders[lane], lane);
		return shaders[lane];
	}

	static function configure(shader:NoteColorShader, lane:Int):Void
	{
		var style:Int = getStyle(lane);
		shader.configure(DEFAULTS[lane], get(lane), style == RAINBOW ? colorAt(lane) : getSecond(lane), style, lane, time);
	}

	static function toLinear(c:Float):Float
		return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);

	static function toSrgb(c:Float):Float
		return c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055;

	static function cbrt(x:Float):Float
		return x < 0 ? -Math.pow(-x, 1 / 3) : Math.pow(x, 1 / 3);

	static function toLab(color:FlxColor):Array<Float>
	{
		var r:Float = toLinear(color.redFloat);
		var g:Float = toLinear(color.greenFloat);
		var b:Float = toLinear(color.blueFloat);
		var l:Float = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
		var m:Float = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
		var s:Float = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
		return [
			0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
			1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
		];
	}

	static function labToLinear(lightness:Float, a:Float, b:Float):Array<Float>
	{
		var l:Float = lightness + 0.3963377774 * a + 0.2158037573 * b;
		var m:Float = lightness - 0.1055613458 * a - 0.0638541728 * b;
		var s:Float = lightness - 0.0894841775 * a - 1.2914855480 * b;
		l = l * l * l;
		m = m * m * m;
		s = s * s * s;
		return [
			4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
			-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
			-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
		];
	}

	static function fromLinear(rgb:Array<Float>):FlxColor
	{
		return FlxColor.fromRGBFloat(toSrgb(FlxMath.bound(rgb[0], 0, 1)), toSrgb(FlxMath.bound(rgb[1], 0, 1)), toSrgb(FlxMath.bound(rgb[2], 0, 1)));
	}

	static function toLch(color:FlxColor):Array<Float>
	{
		var lab:Array<Float> = toLab(color);
		var hue:Float = Math.atan2(lab[2], lab[1]) * 180 / Math.PI;
		return [lab[0], Math.sqrt(lab[1] * lab[1] + lab[2] * lab[2]), (hue + 360) % 360];
	}

	static function maxChroma(lightness:Float, hue:Float):Float
	{
		var low:Float = 0;
		var high:Float = 0.4;
		var cos:Float = Math.cos(hue * Math.PI / 180);
		var sin:Float = Math.sin(hue * Math.PI / 180);
		for (i in 0...16)
		{
			var middle:Float = (low + high) * 0.5;
			var rgb:Array<Float> = labToLinear(lightness, middle * cos, middle * sin);
			if (rgb[0] >= -0.0001 && rgb[0] <= 1.0001 && rgb[1] >= -0.0001 && rgb[1] <= 1.0001 && rgb[2] >= -0.0001 && rgb[2] <= 1.0001)
				low = middle;
			else
				high = middle;
		}
		return low;
	}

	public static function fromLch(lightness:Float, chroma:Float, hue:Float):FlxColor
	{
		hue %= 360;
		var fit:Float = Math.min(chroma, maxChroma(lightness, hue));
		return fromLinear(labToLinear(lightness, fit * Math.cos(hue * Math.PI / 180), fit * Math.sin(hue * Math.PI / 180)));
	}

	public static function interpolate(a:FlxColor, b:FlxColor, t:Float):FlxColor
	{
		var from:Array<Float> = toLab(a);
		var to:Array<Float> = toLab(b);
		return fromLinear(labToLinear(FlxMath.lerp(from[0], to[0], t), FlxMath.lerp(from[1], to[1], t), FlxMath.lerp(from[2], to[2], t)));
	}

	static function cusp(hue:Float):Float
	{
		var key:Int = Std.int(hue) % 360;
		var found:Null<Float> = cusps.get(key);
		if (found != null)
			return found;

		var best:Float = 0.5;
		var chroma:Float = 0;
		for (i in 0...36)
		{
			var lightness:Float = 0.3 + i * 0.02;
			var value:Float = maxChroma(lightness, key);
			if (value > chroma)
			{
				chroma = value;
				best = lightness;
			}
		}
		cusps.set(key, best);
		return best;
	}

	static function rainbow(base:FlxColor, shift:Float):FlxColor
	{
		var lch:Array<Float> = toLch(base);
		var hue:Float = (((lch[2] + shift * 360) % 360) + 360) % 360;
		var baseLight:Float = FlxMath.bound(lch[0], 0.6, 0.88);
		var light:Float = FlxMath.bound(cusp(hue) * 0.6 + baseLight * 0.4, 0.62, 0.9);
		return fromLch(light, maxChroma(light, hue) * 0.94, hue);
	}
}
