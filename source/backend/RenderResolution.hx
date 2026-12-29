package backend;

import flixel.FlxG;

/**
 * Android render-resolution scaling.
 *
 * The logical Stage/Flixel dimensions stay unchanged. Both the Android native
 * surface buffer and OpenFL Context3D backbuffer are reduced; Android's
 * compositor then scales the frame to the physical display.
 */
class RenderResolution
{
	public static final LEVELS:Array<String> = ['Native', 'Quality', 'Balanced', 'Performance'];

	public static var factor(get, never):Float;
	static var appliedFactor:Float = -1;

	static function get_factor():Float
	{
		#if android
		var level:Int = LEVELS.indexOf(ClientPrefs.data.renderResolution);
		return level > 0 ? 1 / Math.pow(1.2, level) : 1;
		#else
		return 1;
		#end
	}

	/**
	 * Applies the selected scale on startup or when the user changes it.
	 * Do not call this every frame: reconfiguring a backbuffer is expensive.
	 */
	public static function apply():Void
	{
		#if android
		var stage = FlxG.stage;
		if (stage == null || stage.window == null || stage.context3D == null)
			return;

		var scale:Float = factor;
		if (Math.abs(appliedFactor - scale) < 0.0001)
			return;

		var window = stage.window;
		var density:Float = window.scale;
		if (density <= 0)
			density = 1;

		// Context3D takes Stage units when wantsBestResolution=false. OpenFL
		// applies the device pixel density to its GL viewport in that mode.
		var renderWidth:Int = Std.int(Math.max(64, Math.round(stage.stageWidth * scale)));
		var renderHeight:Int = Std.int(Math.max(64, Math.round(stage.stageHeight * scale)));
		var nativeDensity:Float = density;
		#if openfl_dpi_aware
		// In DPI-aware mode Stage dimensions are already physical pixels.
		nativeDensity = 1;
		#end
		var targetWidth:Int = Std.int(Math.max(64, Math.round(renderWidth * nativeDensity)));
		var targetHeight:Int = Std.int(Math.max(64, Math.round(renderHeight * nativeDensity)));
		var fullRenderWidth:Int = Std.int(Math.max(64, Math.round(stage.stageWidth)));
		var fullRenderHeight:Int = Std.int(Math.max(64, Math.round(stage.stageHeight)));
		var fullWidth:Int = Std.int(Math.max(64, Math.round(fullRenderWidth * nativeDensity)));
		var fullHeight:Int = Std.int(Math.max(64, Math.round(fullRenderHeight * nativeDensity)));

		// Resize the Android ANativeWindow buffer first. Its logical dimensions
		// and touch coordinates are deliberately left unchanged.
		if (!window.setBufferSize(targetWidth, targetHeight))
		{
			trace('RenderResolution: Android surface buffer resize failed; keeping native resolution.');
			return;
		}

		try
		{
			// Keep OpenFL's normal HiDPI scaling enabled. Its GL viewport will
			// multiply the logical backbuffer by window.scale exactly once.
			stage.context3D.configureBackBuffer(renderWidth, renderHeight, 0, true, false);
			appliedFactor = scale;
			var levelIndex:Int = LEVELS.indexOf(ClientPrefs.data.renderResolution);
			var levelName:String = levelIndex >= 0 ? LEVELS[levelIndex] : LEVELS[0];
			trace('RenderResolution: applied ' + levelName + ' (' + targetWidth + 'x' + targetHeight + ').');
		}
		catch (error:Dynamic)
		{
			// Roll back both native surface and graphics backbuffer on failure.
			window.setBufferSize(fullWidth, fullHeight);
			try
				stage.context3D.configureBackBuffer(fullRenderWidth, fullRenderHeight, 0, true, false);
			catch (rollbackError:Dynamic)
				trace('RenderResolution: failed to restore the native backbuffer: ' + rollbackError);
			trace('RenderResolution: backbuffer resize failed: ' + error);
			appliedFactor = -1;
		}
		#end
	}
}
