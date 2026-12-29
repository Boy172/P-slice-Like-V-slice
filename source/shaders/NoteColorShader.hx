package shaders;

import flixel.addons.display.FlxRuntimeShader;

class NoteColorShader extends FlxRuntimeShader
{
	static final SOURCE:String = '#pragma header

uniform vec3 _source;
uniform vec3 _target;
uniform vec3 _target2;
uniform float _style;
uniform float _time;
uniform float _phase;
uniform float _desat;
uniform float _mode;
uniform float _mult;
uniform vec3 _r;
uniform vec3 _g;
uniform vec3 _b;

vec3 toLinear(vec3 c)
{
  return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 toSrgb(vec3 c)
{
  c = max(c, vec3(0.0));
  return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

vec3 toLab(vec3 srgb)
{
  vec3 c = toLinear(clamp(srgb, 0.0, 1.0));
  vec3 lms = vec3(
    0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b,
    0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b,
    0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b);
  lms = sign(lms) * pow(abs(lms), vec3(1.0 / 3.0));
  return vec3(
    0.2104542553 * lms.x + 0.7936177850 * lms.y - 0.0040720468 * lms.z,
    1.9779984951 * lms.x - 2.4285922050 * lms.y + 0.4505937099 * lms.z,
    0.0259040371 * lms.x + 0.7827717662 * lms.y - 0.8086757660 * lms.z);
}

vec3 labToLinear(vec3 lab)
{
  vec3 lms = vec3(
    lab.x + 0.3963377774 * lab.y + 0.2158037573 * lab.z,
    lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z,
    lab.x - 0.0894841775 * lab.y - 1.2914855480 * lab.z);
  lms = lms * lms * lms;
  return vec3(
    4.0767416621 * lms.x - 3.3077115913 * lms.y + 0.2309699292 * lms.z,
    -1.2684380046 * lms.x + 2.6097574011 * lms.y - 0.3413193965 * lms.z,
    -0.0041960863 * lms.x - 0.7034186147 * lms.y + 1.7076147010 * lms.z);
}

vec3 fromLab(vec3 lab)
{
  vec3 linear = labToLinear(lab);
  float low = min(linear.r, min(linear.g, linear.b));
  float high = max(linear.r, max(linear.g, linear.b));
  if (low < 0.0 || high > 1.0)
  {
    float inside = 0.0;
    float outside = 1.0;
    for (int i = 0; i < 8; i++)
    {
      float keep = (inside + outside) * 0.5;
      vec3 test = labToLinear(vec3(lab.x, lab.yz * keep));
      if (min(test.r, min(test.g, test.b)) >= 0.0 && max(test.r, max(test.g, test.b)) <= 1.0)
        inside = keep;
      else
        outside = keep;
    }
    linear = labToLinear(vec3(lab.x, lab.yz * inside));
  }
  return clamp(toSrgb(clamp(linear, 0.0, 1.0)), 0.0, 1.0);
}

vec3 toLch(vec3 lab)
{
  return vec3(lab.x, length(lab.yz), atan(lab.z, lab.y));
}

vec3 lchToLab(vec3 lch)
{
  return vec3(lch.x, lch.y * cos(lch.z), lch.y * sin(lch.z));
}

float softClip(float x, float knee)
{
  if (x <= knee) return max(x, 0.0);
  float room = 1.0 - knee;
  return knee + room * (1.0 - exp(-(x - knee) / room));
}

float wrapAngle(float a)
{
  return a - 6.28318530718 * floor((a + 3.14159265359) / 6.28318530718);
}

vec3 recolor(vec3 pixelLab, vec3 sourceLab, vec3 targetLab)
{
  vec3 pixel = toLch(pixelLab);
  vec3 source = toLch(sourceLab);
  vec3 target = toLch(targetLab);
  float lightRatio = pixel.x / max(source.x, 0.001);
  float chromaRatio = pixel.y / max(source.y, 0.001);
  float hueOffset = wrapAngle(pixel.z - source.z) * mix(0.35, 1.0, smoothstep(0.02, 0.08, target.y));
  float lightness = softClip(target.x * lightRatio, 0.9);
  float bright = smoothstep(0.75, 1.0, target.x);
  lightness = mix(lightness, max(lightness, pixel.x), bright * 0.5);
  float chroma = target.y * clamp(chromaRatio, 0.0, 1.6);
  return fromLab(lchToLab(vec3(lightness, chroma, target.z + hueOffset)));
}

vec3 mixLab(vec3 a, vec3 b, float t)
{
  return fromLab(mix(toLab(a), toLab(b), t));
}

vec3 pickTarget(float shade)
{
  if (_style < 0.5) return _target;
  if (_style < 1.5) return mixLab(_target, _target2, smoothstep(0.55, 1.0, shade));
  if (_style < 2.5) return mixLab(_target, _target2, 0.5 + 0.5 * sin(_time * 3.2 + _phase * 0.8));
  if (_style < 3.5) return _target2;
  float t = mod(_time * 0.6 + _phase * 0.25, 2.0);
  t = t < 1.0 ? t : 2.0 - t;
  return mixLab(_target, _target2, t * t * (3.0 - 2.0 * t));
}

void main()
{
  vec4 color = flixel_texture2D(bitmap, openfl_TextureCoordv);
  if (color.a > 0.0)
  {
    vec3 rgb = color.rgb / color.a;
    if (_mode > 0.5)
    {
      vec3 mapped = min(rgb.r * _r + rgb.g * _g + rgb.b * _b, vec3(1.0));
      rgb = mix(rgb, mapped, _mult);
      float shade = dot(rgb, vec3(0.299, 0.587, 0.114));
      rgb = mix(rgb, vec3(shade), _desat);
      color.rgb = rgb * color.a;
      gl_FragColor = color;
      return;
    }
    vec3 pixelLab = toLab(rgb);
    vec3 sourceLab = toLab(_source);
    float chroma = length(pixelLab.yz);
    float weight = smoothstep(0.025, 0.09, chroma) * smoothstep(0.08, 0.2, pixelLab.x);
    if (weight > 0.0)
    {
      vec3 target = pickTarget(pixelLab.x / max(sourceLab.x, 0.001));
      vec3 shifted = recolor(pixelLab, sourceLab, toLab(target));
      rgb = mix(rgb, shifted, weight);
    }
    float gray = dot(rgb, vec3(0.299, 0.587, 0.114));
    rgb = mix(rgb, vec3(gray), _desat);
    color.rgb = rgb * color.a;
  }
  gl_FragColor = color;
}
';

	public function new()
	{
		super(SOURCE);
		setFloat('_desat', 0);
		setFloat('_mode', 0);
		setFloat('_mult', 1);
		setFloat('_style', 0);
		setFloat('_time', 0);
		setFloat('_phase', 0);
		setFloatArray('_source', [1, 1, 1]);
		setFloatArray('_target', [1, 1, 1]);
		setFloatArray('_target2', [1, 1, 1]);
		setFloatArray('_r', [1, 0, 0]);
		setFloatArray('_g', [0, 1, 0]);
		setFloatArray('_b', [0, 0, 1]);
	}

	public function configure(source:FlxColor, target:FlxColor, second:FlxColor, style:Int, phase:Int, time:Float):Void
	{
		setFloatArray('_source', [source.redFloat, source.greenFloat, source.blueFloat]);
		setFloatArray('_target', [target.redFloat, target.greenFloat, target.blueFloat]);
		setFloatArray('_target2', [second.redFloat, second.greenFloat, second.blueFloat]);
		setFloat('_style', style);
		setFloat('_phase', phase);
		setFloat('_time', time);
	}
}
