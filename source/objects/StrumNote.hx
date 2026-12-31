package objects;

import backend.animation.PsychAnimationController;
import flixel.graphics.frames.FlxAtlasFrames;

import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;
import mikolka.funkin.utils.NoteVibrationsHandler;
import mikolka.funkin.utils.NoteVibrationsHandler.NoteStatus;

class StrumNote extends FlxSprite
{
	public static final CONFIRM_HOLD_TIME:Float = 0.15;
	public static inline final VSLICE_SKIN:String = 'noteSkins/vsliceStrums';
	public var vsliceArt(default, null):Bool = false;
	static final VSLICE_DIRECTIONS:Array<String> = ['Left', 'Down', 'Up', 'Right'];
	static final VSLICE_BOXES:Array<Array<Int>> = [[157, 160], [160, 157], [159, 156], [156, 159]];

	public var rgbShader:RGBShaderReference;
	public var resetAnim:Float = 0;
	public var isHeld:Void->Bool = null;
	public var noteVibrations:NoteVibrationsHandler = null;
	public var holdActive:Bool = false;
	var confirmHoldTimer:Float = -1;
	public var noteData:Int = 0;
	public var baseAlpha:Float = 1;
	public var baseScale:FlxPoint = FlxPoint.get(1, 1);
	public var baseScaleReady:Bool = false;
	public var baseCenterX:Float = 0;
	public var baseCenterReady:Bool = false;
	public var rgbGraphics:modchart.ModVisual = new modchart.ModVisual();
	public var direction:Float = 90;
	public var downScroll:Bool = false;
	public var sustainReduce:Bool = true;
	public var player:Int;
	
	public var texture(default, set):String = null;
	private function set_texture(value:String):String {
		if(texture != value) {
			texture = value;
			reloadNote();
		}
		return value;
	}

	public var useRGBShader:Bool = true;
	public function new(x:Float, y:Float, leData:Int, player:Int) {
		animation = new PsychAnimationController(this);

		rgbShader = new RGBShaderReference(this, Note.initializeGlobalRGBShader(leData));
		rgbShader.enabled = false;
		if(!Note.rgbActive())
		{
			useRGBShader = false;
			rgbShader.enabled = false;
		}
		
		var arr:Array<FlxColor> = ClientPrefs.data.arrowRGB[leData];
		if(PlayState.isPixelStage) arr = ClientPrefs.data.arrowRGBPixel[leData];
		
		if(leData <= arr.length)
		{
			@:bypassAccessor
			{
				rgbShader.r = arr[0];
				rgbShader.g = arr[1];
				rgbShader.b = arr[2];
			}
		}

		noteData = leData;
		this.player = player;
		this.noteData = leData;
		this.ID = noteData;
		super(x, y);

		var skin:String = null;
		if(PlayState.SONG != null && PlayState.SONG.arrowSkin != null && PlayState.SONG.arrowSkin.length > 1) skin = PlayState.SONG.arrowSkin;
		else skin = Note.defaultNoteSkin;

		var customSkin:String = skin + Note.getNoteSkinPostfix();
		if(Paths.fileExists('images/$customSkin.png', IMAGE)) skin = customSkin;

		texture = skin;
		animation.finishCallback = onVSliceAnimFinished;
		scrollFactor.set();
		playAnim('static');
	}

	public function reloadNote()
	{
		var lastAnim:String = null;
		if(animation.curAnim != null) lastAnim = animation.curAnim.name;

		if(PlayState.isPixelStage)
		{
			loadGraphic(Paths.image('pixelUI/' + texture));
			width = width / 4;
			height = height / 5;
			loadGraphic(Paths.image('pixelUI/' + texture), true, Math.floor(width), Math.floor(height));

			antialiasing = false;
			setGraphicSize(Std.int(width * PlayState.daPixelZoom));

			animation.add('green', [6]);
			animation.add('red', [7]);
			animation.add('blue', [5]);
			animation.add('purple', [4]);
			switch (Math.abs(noteData) % 4)
			{
				case 0:
					animation.add('static', [0]);
					animation.add('pressed', [4, 8], 12, false);
					animation.add('confirm', [12, 16], 24, false);
					animation.add('confirm-hold', [12, 16], 24, false);
				case 1:
					animation.add('static', [1]);
					animation.add('pressed', [5, 9], 12, false);
					animation.add('confirm', [13, 17], 24, false);
					animation.add('confirm-hold', [13, 17], 24, false);
				case 2:
					animation.add('static', [2]);
					animation.add('pressed', [6, 10], 12, false);
					animation.add('confirm', [14, 18], 12, false);
					animation.add('confirm-hold', [14, 18], 12, false);
				case 3:
					animation.add('static', [3]);
					animation.add('pressed', [7, 11], 12, false);
					animation.add('confirm', [15, 19], 24, false);
					animation.add('confirm-hold', [15, 19], 24, false);
			}
		}
		else
		{
			var hadVSliceArt:Bool = vsliceArt;
			vsliceArt = wantsVSliceArt();
			if (vsliceArt)
			{
				useRGBShader = false;
				rgbShader.enabled = false;
			}
			else if (hadVSliceArt)
				useRGBShader = Note.rgbActive();
			frames = Paths.getSparrowAtlas(vsliceArt ? VSLICE_SKIN : texture);
			antialiasing = ClientPrefs.data.antialiasing;

			if (vsliceArt)
				loadVSliceAnimations();
			else
				loadPsychAnimations();
		}
		updateHitbox();

		if(lastAnim != null)
		{
			playAnim(lastAnim, true);
		}
	}

	function loadVSliceAnimations():Void
	{
		var dir:String = VSLICE_DIRECTIONS[Std.int(Math.abs(noteData)) % 4];
		scale.set(0.7, 0.7);
		animation.addByPrefix('static', 'static${dir}0', 24, false);
		animation.addByPrefix('pressed', 'press${dir}0', 24, false);
		animation.addByPrefix('confirm', 'confirm${dir}0', 24, false);
		animation.addByPrefix('confirm-hold', 'confirm${dir}0', 24, false);
	}

	function loadPsychAnimations():Void
	{
		animation.addByPrefix('green', 'arrowUP');
		animation.addByPrefix('blue', 'arrowDOWN');
		animation.addByPrefix('purple', 'arrowLEFT');
		animation.addByPrefix('red', 'arrowRIGHT');

		setGraphicSize(Std.int(width * 0.7));

		switch (Math.abs(noteData) % 4)
		{
			case 0:
				animation.addByPrefix('static', 'arrowLEFT');
				animation.addByPrefix('pressed', 'left press', 24, false);
				addConfirmAnimations('left');
			case 1:
				animation.addByPrefix('static', 'arrowDOWN');
				animation.addByPrefix('pressed', 'down press', 24, false);
				addConfirmAnimations('down');
			case 2:
				animation.addByPrefix('static', 'arrowUP');
				animation.addByPrefix('pressed', 'up press', 24, false);
				addConfirmAnimations('up');
			case 3:
				animation.addByPrefix('static', 'arrowRIGHT');
				animation.addByPrefix('pressed', 'right press', 24, false);
				addConfirmAnimations('right');
		}
	}

	override public function updateHitbox():Void
	{
		if (!vsliceArt)
		{
			super.updateHitbox();
			return;
		}

		var box:Array<Int> = VSLICE_BOXES[Std.int(Math.abs(noteData)) % 4];
		width = Math.abs(scale.x) * box[0];
		height = Math.abs(scale.y) * box[1];
		centerOffsets();
		centerOrigin();
	}

	function wantsVSliceArt():Bool
	{
		if (texture != Note.defaultNoteSkin)
			return false;
		#if MODS_ALLOWED
		if (NativeFileSystem.exists(Paths.modsImages(texture)))
			return false;
		#end
		return Std.isOfType(FlxG.state, states.PlayState) || Std.isOfType(FlxG.state, states.editors.ChartingState)
			|| (FlxG.state != null && Std.isOfType(FlxG.state.subState, options.VisualsSettingsSubState));
	}

	function addConfirmAnimations(dir:String):Void
	{
		var holdPrefix:String = null;
		for (candidate in ['$dir confirm hold', '$dir confirm-hold', '$dir confirm loop'])
		{
			if (hasPrefixFrames(candidate))
			{
				holdPrefix = candidate;
				break;
			}
		}

		if (holdPrefix == null)
		{
			animation.addByPrefix('confirm', '$dir confirm', 24, false);
			return;
		}

		var confirmNames:Array<String> = framesNamed('$dir confirm', holdPrefix);
		var holdNames:Array<String> = framesNamed(holdPrefix, null);
		if (confirmNames.length > 0)
			animation.addByNames('confirm', confirmNames, 24, false);
		if (holdNames.length > 0)
			animation.addByNames('confirm-hold', holdNames, 24, false);
	}

	function hasPrefixFrames(prefix:String):Bool
	{
		if (frames == null)
			return false;
		for (frame in frames.frames)
		{
			if (frame.name != null && frame.name.startsWith(prefix))
				return true;
		}
		return false;
	}

	function framesNamed(prefix:String, excludePrefix:String):Array<String>
	{
		var names:Array<String> = [];
		if (frames == null)
			return names;
		for (frame in frames.frames)
		{
			if (frame.name == null || !frame.name.startsWith(prefix))
				continue;
			if (excludePrefix != null && frame.name.startsWith(excludePrefix))
				continue;
			names.push(frame.name);
		}
		names.sort(function(a:String, b:String):Int
		{
			var indexA:Null<Int> = Std.parseInt(a.substr(prefix.length));
			var indexB:Null<Int> = Std.parseInt(b.substr(prefix.length));
			if (indexA != null && indexB != null && indexA != indexB)
				return indexA < indexB ? -1 : 1;
			return a < b ? -1 : (a > b ? 1 : 0);
		});
		return names;
	}

	function onVSliceAnimFinished(name:String):Void
	{
		if (player == 1 && name == 'confirm')
			confirmHoldTimer = 0;
	}

	function currentAnimName():String
	{
		return animation.curAnim != null ? animation.curAnim.name : '';
	}

	function animFinished():Bool
	{
		return animation.curAnim == null || animation.curAnim.finished;
	}

	function setStatus(status:NoteStatus):Void
	{
		if (player == 1 && noteVibrations != null)
			noteVibrations.setStatus(noteData, status);
	}

	function playStaticAnim():Void
	{
		playAnim('static', true);
	}

	function playPressAnim():Void
	{
		if (animation.exists('pressed'))
			playAnim('pressed', true);
	}

	function playConfirmAnim():Void
	{
		if (animation.exists('confirm'))
			playAnim('confirm', true);
		confirmHoldTimer = player == 1 ? -1 : 0;
	}

	public function vPlayStatic():Void
	{
		holdActive = false;
		resetAnim = 0;
		playStaticAnim();
		setStatus(NoteStatus.idle);
	}

	public function vPlayPress():Void
	{
		holdActive = false;
		resetAnim = 0;
		playPressAnim();
		setStatus(NoteStatus.pressed);
	}

	public function vPlayConfirm(?hasTail:Bool = false):Void
	{
		playConfirmAnim();
		setStatus(NoteStatus.confirm);
		holdActive = hasTail;
		if (!hasTail)
			resetAnim = 0;
	}

	public function vHoldConfirm():Void
	{
		setStatus(NoteStatus.holdConfirm);

		var name:String = currentAnimName();
		if (name == 'confirm-hold')
			return;

		if (name == 'confirm')
		{
			if (animFinished())
			{
				confirmHoldTimer = -1;
				if (animation.exists('confirm-hold'))
					playAnim('confirm-hold', false);
			}
		}
		else if (animation.exists('confirm'))
		{
			playAnim('confirm', false);
		}
	}

	public function vNoteHit(sustain:Bool, time:Float, ?hasTail:Bool = false):Void
	{
		if (sustain)
		{
			holdActive = true;
			vHoldConfirm();
			resetAnim = time;
		}
		else
		{
			vPlayConfirm(hasTail);
			resetAnim = hasTail ? time : 0;
		}
	}

	public function playerPosition()
	{
		x += Note.swagWidth * noteData;
		x += 50;
		x += ((FlxG.width / 2) * player);
	}

	override function update(elapsed:Float) {
		super.update(elapsed);
		updateVSlice(elapsed);
	}

	function updateVSlice(elapsed:Float):Void
	{
		var held:Bool = isHeld != null && isHeld();

		if (confirmHoldTimer >= 0)
		{
			confirmHoldTimer += elapsed * FlxG.animationTimeScale;
			if (confirmHoldTimer >= CONFIRM_HOLD_TIME)
			{
				confirmHoldTimer = -1;
				playStaticAnim();
			}
		}

		if (resetAnim > 0)
		{
			resetAnim -= elapsed;
			if (resetAnim <= 0)
			{
				resetAnim = 0;
				if (holdActive && player == 1 && noteVibrations != null)
					noteVibrations.tryHoldNoteVibration(true);
				if (held)
					vPlayPress();
				else
					vPlayStatic();
			}
		}

		if (holdActive)
			vHoldConfirm();

		if (held && currentAnimName() == 'static')
		{
			playPressAnim();
			setStatus(NoteStatus.pressed);
		}

		if (!held && isHeld != null)
			setStatus(NoteStatus.idle);
	}

	public function playAnim(anim:String, ?force:Bool = false) {
		animation.play(anim, force);
		if(animation.curAnim != null)
		{
			centerOffsets();
			centerOrigin();
		}
		var name:String = animation.curAnim != null ? animation.curAnim.name : 'static';
		if(useRGBShader)
		{
			if(name != 'static') syncRGB();
			rgbShader.enabled = name != 'static';
		}
		else if(rgbShader != null)
		{
			rgbShader.fallback = name != 'static' ? shaders.HueRecolor.forLane(noteData) : null;
			rgbShader.enabled = false;
		}
	}

	function syncRGB():Void
	{
		var arr:Array<FlxColor> = PlayState.isPixelStage ? ClientPrefs.data.arrowRGBPixel[noteData] : ClientPrefs.data.arrowRGB[noteData];
		if(arr == null || arr.length < 3) return;
		rgbShader.r = arr[0];
		rgbShader.g = arr[1];
		rgbShader.b = arr[2];
	}
}
