package backend;

import flixel.FlxG;

class RenderResolution
{
	public static final LEVELS:Array<String> = ['Native', 'Quality', 'Balanced', 'Performance'];

	public static var factor(get, never):Float;
	static var appliedFactor:Float = -1;
	static var listening:Bool = false;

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
		var stage = FlxG.stage;
		if (stage == null || stage.window == null || stage.context3D == null)
			return;

		listen();

		var scale:Float = factor;
		if (appliedFactor < 0 && scale >= 1)
			return;
		if (Math.abs(appliedFactor - scale) < 0.0001)
			return;

		var window = stage.window;
		var density:Float = window.scale;
		if (density <= 0)
			density = 1;

		var renderWidth:Int = Std.int(Math.max(64, Math.round(stage.stageWidth * scale)));
		var renderHeight:Int = Std.int(Math.max(64, Math.round(stage.stageHeight * scale)));
		var nativeDensity:Float = density;
		#if openfl_dpi_aware
		nativeDensity = 1;
		#end
		var targetWidth:Int = Std.int(Math.max(64, Math.round(renderWidth * nativeDensity)));
		var targetHeight:Int = Std.int(Math.max(64, Math.round(renderHeight * nativeDensity)));
		var fullRenderWidth:Int = Std.int(Math.max(64, Math.round(stage.stageWidth)));
		var fullRenderHeight:Int = Std.int(Math.max(64, Math.round(stage.stageHeight)));
		var fullWidth:Int = Std.int(Math.max(64, Math.round(fullRenderWidth * nativeDensity)));
		var fullHeight:Int = Std.int(Math.max(64, Math.round(fullRenderHeight * nativeDensity)));

		if (!window.setBufferSize(targetWidth, targetHeight))
		{
			trace('RenderResolution: Android surface buffer resize failed; keeping native resolution.');
			return;
		}

		try
		{
			stage.context3D.configureBackBuffer(renderWidth, renderHeight, 0, true, false);
			appliedFactor = scale;
			var levelIndex:Int = LEVELS.indexOf(ClientPrefs.data.renderResolution);
			var levelName:String = levelIndex >= 0 ? LEVELS[levelIndex] : LEVELS[0];
			trace('RenderResolution: applied ' + levelName + ' (' + targetWidth + 'x' + targetHeight + ').');
		}
		catch (error:Dynamic)
		{
			window.setBufferSize(fullWidth, fullHeight);
			try
			{
				stage.context3D.configureBackBuffer(fullRenderWidth, fullRenderHeight, 0, true, false);
			}
			catch (rollbackError:Dynamic)
			{
				trace('RenderResolution: failed to restore the native backbuffer: ' + rollbackError);
			}
			trace('RenderResolution: backbuffer resize failed: ' + error);
			appliedFactor = -1;
		}
		#end
	}

	#if android
	static function listen():Void
	{
		if (listening)
			return;
		listening = true;
		FlxG.stage.addEventListener(openfl.events.Event.RESIZE, _ -> restore());
		FlxG.stage.window.onActivate.add(restore);
		FlxG.stage.window.onRestore.add(restore);
	}

	static function restore():Void
	{
		haxe.Timer.delay(reapply, 100);
		haxe.Timer.delay(reapply, 600);
	}

	static function reapply():Void
	{
		if (appliedFactor < 0 || factor >= 1)
			return;
		appliedFactor = -1;
		apply();
	}
	#end
}
