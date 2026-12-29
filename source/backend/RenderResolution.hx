package backend;

class RenderResolution
{
	public static final LEVELS:Array<String> = ['Native', 'Quality', 'Balanced', 'Performance'];

	public static var factor(get, never):Float;

	static function get_factor():Float
	{
		#if android
		var level:Int = LEVELS.indexOf(ClientPrefs.data.renderResolution);
		return level > 0 ? 1 / Math.pow(1.2, level) : 1;
		#else
		return 1;
		#end
	}

	public static function apply():Void
	{
		#if android
		lime.system.System.setHint('ANDROID_RENDER_SCALE', Std.string(factor));
		#end
	}
}
