package objects;

class SustainSplash extends FlxSprite
{
	public static var frameRate:Int = 24;

	public var strumNote:StrumNote;
	public var head(default, null):Note;
	public var ending(default, null):Bool = false;
	var endTime:Float = 0;
	var lastPieceTime:Float = 0;
	var releaseTime:Float = 0;
	public var rgbGraphics:modchart.ModVisual = new modchart.ModVisual();
	public var noteData(get, never):Int;

	function get_noteData():Int return strumNote != null ? strumNote.noteData : 0;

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

		if (strumNote == null)
			return;

		place();

		if (ending || head == null)
			return;

		if (Conductor.songPosition >= endTime)
			finish();
		else if (isReleased(elapsed))
		{
			if (Conductor.songPosition >= lastPieceTime)
				finish();
			else
				drop();
		}
	}

	function place():Void
	{
		var size:Float = 1;
		if (PlayState.arrowsLayout && !PlayState.isPixelStage)
		{
			size = strumNote.scale.x / 0.7;
			scale.set(size, size);
		}

		final halfW:Float = frameWidth * 0.5 - offset.x;
		final halfH:Float = frameHeight * 0.5 - offset.y;
		if (PlayState.isPixelStage)
			setPosition(strumNote.x, strumNote.y);
		else
		{
			x = strumNote.x + strumNote.width * 0.5 + (halfW - 55) * size - halfW;
			y = strumNote.y + strumNote.height * 0.5 + (halfH - 56) * size - halfH;
		}
		visible = strumNote.visible;
		alpha = ClientPrefs.data.holdSplashAlpha - (1 - strumNote.alpha);
	}

	function isReleased(elapsed:Float):Bool
	{
		if (strumNote.player != 1 || strumNote.isHeld == null || strumNote.isHeld()
			|| (FlxG.state == PlayState.instance && PlayState.instance.cpuControlled))
		{
			releaseTime = 0;
			return false;
		}

		releaseTime += elapsed;
		return releaseTime > 0.04;
	}

	public function isHolding(note:Note):Bool
	{
		return alive && !ending && head == note;
	}

	function finish():Void
	{
		final disabled:Bool = head != null && head.noteSplashData.disabled;
		if (strumNote.player != 1 || disabled || animation.getByName('end') == null)
		{
			drop();
			return;
		}

		ending = true;
		clipRect = null;
		animation.play('end', true, false, 0);
		if (animation.curAnim != null)
		{
			animation.curAnim.looped = false;
			animation.curAnim.frameRate = 24;
		}
		animation.finishCallback = function(name:String) drop();
	}

	public function drop():Void
	{
		head = null;
		ending = false;
		releaseTime = 0;
		animation.finishCallback = null;
		x = -50000;
		kill();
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
		head = daNote.isSustainNote ? daNote.parent : daNote;
		ending = false;
		releaseTime = 0;

		final tail:Array<Note> = head.tail;
		final step:Float = tail.length > 1 ? tail[1].strumTime - tail[0].strumTime : Conductor.stepCrochet;
		lastPieceTime = tail[tail.length - 1].strumTime;
		endTime = tail[0].strumTime + step * tail.length;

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
		offset.set(PlayState.isPixelStage ? 112.5 : 106.25, 100);
		place();
	}
}
