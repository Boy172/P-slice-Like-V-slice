package objects;

class SustainSplash extends FlxSprite
{
	public static var startCrochet:Float;
	public static var frameRate:Int;

	public var strumNote:StrumNote;
	public var rgbGraphics:modchart.ModVisual = new modchart.ModVisual();
	public var noteData(get, never):Int;

	function get_noteData():Int return strumNote != null ? strumNote.noteData : 0;

	var timer:FlxTimer;

	public function new():Void
	{
		super();

		x = -50000;

		loadSkin(0);
	}

	static final colorNames:Array<String> = ['Purple', 'Blue', 'Green', 'Red'];

	var loadedKey:String = '';
	var perColor:Bool = false;

	function loadSkin(data:Int):Void
	{
		final skin:String = ClientPrefs.data.holdSkin;
		final col:String = colorNames[Std.int(Math.abs(data)) % colorNames.length];
		final colorPath:String = 'holdCovers/holdCover-$skin-$col';
		final isPerColor:Bool = Paths.fileExists('images/$colorPath.xml', TEXT);
		final key:String = isPerColor ? colorPath : 'holdCovers/holdCover-$skin';
		if (key == loadedKey) return;

		loadedKey = key;
		perColor = isPerColor;
		frames = Paths.getSparrowAtlas(key);

		@:privateAccess
		animation.clearAnimations();

		final suffix:String = isPerColor ? col : '';
		animation.addByPrefix('start', 'holdCoverStart${suffix}0', 24, false);
		animation.addByPrefix('hold', 'holdCover${suffix}0', 24, true);
		animation.addByPrefix('end', 'holdCoverEnd${suffix}0', 24, false);
		if(!animation.getNameList().contains("hold")) trace("Hold splash is missing 'hold' anim!");
	}

	override function update(elapsed)
	{
		super.update(elapsed);

		if (strumNote != null)
		{
			setPosition(strumNote.x, strumNote.y);
			visible = strumNote.visible;
			alpha = ClientPrefs.data.holdSplashAlpha - (1 - strumNote.alpha);

			if (animation.curAnim?.name == "hold" && strumNote.animation.curAnim?.name == "static")
			{
				x = -50000;
				kill();
			}
		}
	}

	function playHold():Void
	{
		animation.play('hold', true, false, 0);
		if (animation.curAnim != null)
		{
			animation.curAnim.frameRate = frameRate;
			animation.curAnim.looped = true;
		}
	}

	function onStartFinished(name:String):Void
	{
		if (name != 'start') return;
		animation.finishCallback = null;
		playHold();
	}

	static function readShaderVector(param:Dynamic):Array<Float>
	{
		if (param == null)
			return null;
		var value:Array<Float> = param.value;
		return value != null ? value.copy() : null;
	}

	function applyNoteShader(daNote:Note, noteData:Int):Void
	{
		var data:Dynamic = daNote.shader != null ? daNote.shader.data : null;
		var r:Array<Float> = data != null ? readShaderVector(data.r) : null;
		var g:Array<Float> = data != null ? readShaderVector(data.g) : null;
		var b:Array<Float> = data != null ? readShaderVector(data.b) : null;
		var mult:Array<Float> = data != null ? readShaderVector(data.mult) : null;

		if (r != null && g != null && b != null && mult != null)
		{
			var ref:objects.NoteSplash.PixelSplashShaderRef = new objects.NoteSplash.PixelSplashShaderRef();
			ref.shader.r.value = r;
			ref.shader.g.value = g;
			ref.shader.b.value = b;
			ref.shader.mult.value = mult;
			shader = ref.shader;
		}
		else if (!Note.rgbActive() && noteData > -1)
		{
			var ref:objects.NoteSplash.PixelSplashShaderRef = new objects.NoteSplash.PixelSplashShaderRef();
			ref.copyValues(Note.initializeGlobalRGBShader(noteData % Note.colArray.length));
			shader = ref.shader;
		}
	}

	public function setupSusSplash(strum:StrumNote, daNote:Note, ?playbackRate:Float = 1):Void
	{
		final lengthToGet:Int = !daNote.isSustainNote ? daNote.tail.length : daNote.parent.tail.length;
		final timeToGet:Float = !daNote.isSustainNote ? daNote.strumTime : daNote.parent.strumTime;
		final timeThingy:Float = (startCrochet * lengthToGet + (timeToGet - Conductor.songPosition + ClientPrefs.data.ratingOffset)) / playbackRate * .001;

		var tailEnd:Note = !daNote.isSustainNote ? daNote.tail[daNote.tail.length - 1] : daNote.parent.tail[daNote.parent.tail.length - 1];

		loadSkin(strum.noteData);

		animation.finishCallback = null;
		if (animation.getByName('start') != null)
		{
			animation.play('start', true, false, 0);
			animation.finishCallback = onStartFinished;
		}
		else
			playHold();
		clipRect = new flixel.math.FlxRect(0, !PlayState.isPixelStage ? 0 : -210, frameWidth, frameHeight);

		shader = null;
		if (!perColor)
			applyNoteShader(daNote, strum.noteData);

		strumNote = strum;
		alpha = ClientPrefs.data.holdSplashAlpha - (1 - strumNote.alpha);
		offset.set(PlayState.isPixelStage ? 112.5 : 106.25, 100);

		if (timer != null)
			timer.cancel();

		if (!daNote.hitByOpponent && ClientPrefs.data.holdSplashAlpha != 0)
			timer = new FlxTimer().start(timeThingy, (idk:FlxTimer) ->
			{
				if (!(daNote.isSustainNote ? daNote.parent.noteSplashData.disabled : daNote.noteSplashData.disabled) && animation != null)
				{
					alpha = ClientPrefs.data.holdSplashAlpha - (1 - strumNote.alpha);
					animation.play('end', true, false, 0);
					if (animation.curAnim != null)
					{
						animation.curAnim.looped = false;
						animation.curAnim.frameRate = 24;
					}
					clipRect = null;
					animation.finishCallback = (idkEither:Dynamic) ->
					{
						kill();
					}
					return;
				}
				kill();
			});
	}
}
