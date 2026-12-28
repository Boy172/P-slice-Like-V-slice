package objects;

import backend.animation.PsychAnimationController;

import flixel.util.FlxSort;

import openfl.utils.AssetType;
import openfl.utils.Assets;
import haxe.Json;

import backend.Song;
import mikolka.stages.objects.TankmenBG;

typedef CharacterFile = {
	var animations:Array<AnimArray>;
	var image:String;
	var scale:Float;
	var sing_duration:Float;
	var healthicon:String;

	var position:Array<Float>;
	var camera_position:Array<Float>;

	var flip_x:Bool;
	var no_antialiasing:Bool;
	var healthbar_colors:Array<Int>;
	var vocals_file:String;
	@:optional var _editor_isPlayer:Null<Bool>;
}

typedef AnimArray = {
	@:optional var flipX:Bool;
	@:optional var flipY:Bool;
	var anim:String;
	var name:String;
	var fps:Int;
	var loop:Bool;
	var indices:Array<Int>;
	var offsets:Array<Int>;
	@:optional var assetPath:String;
}

class Character extends FlxSprite
{
	/**
	 * In case a character is missing, it will use this on its place
	**/
	public static final DEFAULT_CHARACTER:String = 'bf';

	public var animOffsets:Map<String, Array<Dynamic>>;
	public var debugMode:Bool = false;
	public var extraData:Map<String, Dynamic> = new Map<String, Dynamic>();

	public var isPlayer:Bool = false;
	public var curCharacter:String = DEFAULT_CHARACTER;

	public var holdTimer:Float = 0;
	public var heyTimer:Float = 0;
	public var specialAnim:Bool = false;
	public var stunned:Bool = false;
	public var singDuration:Float = 4; //Multiplier of how long a character holds the sing pose
	public var idleSuffix:String = '';
	public var danceIdle:Bool = false; //Character use "danceLeft" and "danceRight" instead of "idle"
	public var skipDance:Bool = false;

	public var healthIcon:String = 'face';
	public var animationsArray:Array<AnimArray> = [];

	public var positionArray:Array<Float> = [0, 0];
	public var cameraPosition:Array<Float> = [0, 0];
	public var healthColorArray:Array<Int> = [255, 0, 0];

	public var missingCharacter:Bool = false;
	public var missingText:FlxText;
	public var hasMissAnimations:Bool = false;
	public var vocalsFile:String = '';

	//Used on Character Editor
	public var imageFile:String = '';
	public var jsonScale:Float = 1;
	public var noAntialiasing:Bool = false;
	public var originalFlipX:Bool = false;
	public var editorIsPlayer:Null<Bool> = null;

	//Animations that live in a different atlas than the main one (V-Slice "assetPath")
	public var animAssets:Map<String, String> = new Map<String, String>();
	public var mainAtlasKey:String = '';

	static function normalizeAsset(path:Dynamic):String
	{
		if(path == null) return null;
		var text:String = Std.string(path).trim();
		if(text.length == 0) return null;
		var split:Int = text.indexOf(':');
		if(split > 0) text = text.substr(split + 1);
		return text.length == 0 ? null : text;
	}

	public function new(x:Float, y:Float, ?character:String = 'bf', ?isPlayer:Bool = false)
	{
		super(x, y);

		animation = new PsychAnimationController(this);

		animOffsets = new Map<String, Array<Dynamic>>();
		this.isPlayer = isPlayer;
		changeCharacter(character);
		
		switch(curCharacter)
		{
			case 'pico-blazin', 'darnell-blazin':
				skipDance = true;
		}
	}

	public function changeCharacter(character:String)
	{
		animationsArray = [];
		animOffsets = [];
		curCharacter = character;
		var characterPath:String = 'characters/$character.json';

		var path:String = Paths.getPath(characterPath, TEXT);
		if (!NativeFileSystem.exists(path))
		{
			path = Paths.getSharedPath('characters/' + DEFAULT_CHARACTER + '.json'); //If a character couldn't be found, change him to BF just to prevent a crash
			missingCharacter = true;
			missingText = new FlxText(0, 0, 300, 'ERROR:\n$character.json', 16);
			missingText.alignment = CENTER;
		}

		try
		{
			loadCharacterFile(Json.parse(NativeFileSystem.getContent(path)));
		}
		catch(e:Dynamic)
		{
			trace('Error loading character file of "$character": $e');
		}

		skipDance = false;
		hasMissAnimations = hasAnimation('singLEFTmiss') || hasAnimation('singDOWNmiss') || hasAnimation('singUPmiss') || hasAnimation('singRIGHTmiss');
		recalculateDanceIdle();
		dance();
	}

	public function loadCharacterFile(json:Dynamic)
	{
		isAnimateAtlas = false;
		animAssets = new Map<String, String>();
		#if flxanimate
		atlasPool = new Map<String, IAtlas>();
		multiAtlas = false;
		#end

		var mainImage:String = json.image;
		mainAtlasKey = mainImage;
		var extraAssets:Array<String> = [];
		var animList:Array<Dynamic> = json.animations;
		if(animList != null)
		{
			for (entry in animList)
			{
				var assetKey:String = normalizeAsset(entry.assetPath);
				if(assetKey != null && assetKey != mainImage && !extraAssets.contains(assetKey))
					extraAssets.push(assetKey);
			}
		}

		#if flxanimate
		var animToFind:String = Paths.getPath('images/' + mainImage + '/Animation.json', TEXT);
		if (NativeFileSystem.exists(animToFind))
			isAnimateAtlas = true;
		#end

		scale.set(1, 1);
		updateHitbox();

		if(!isAnimateAtlas)
		{
			var sparrowImages:Array<String> = mainImage.split(',');
			for (extra in extraAssets)
			{
				if(!NativeFileSystem.exists(Paths.getPath('images/' + extra + '/Animation.json', TEXT)))
					sparrowImages.push(extra);
			}
			frames = Paths.getMultiAtlas(sparrowImages);
		}
		#if flxanimate
		else
		{
			atlas = MxAtlas.create(mainImage);
			try
			{
				MxAtlas.loadInto(atlas, mainImage);
			}
			catch(e:haxe.Exception)
			{
				FlxG.log.warn('Could not load atlas $mainImage: $e');
				trace(e.stack);
			}
			atlasPool.set(mainImage, atlas);

			for (extra in extraAssets)
			{
				if(!NativeFileSystem.exists(Paths.getPath('images/' + extra + '/Animation.json', TEXT)))
				{
					FlxG.log.warn('Extra atlas $extra of character $curCharacter is not an Animate atlas, skipping it');
					continue;
				}
				var extraAtlas:IAtlas = MxAtlas.create(extra);
				try
				{
					MxAtlas.loadInto(extraAtlas, extra);
					atlasPool.set(extra, extraAtlas);
					multiAtlas = true;
				}
				catch(e:haxe.Exception)
				{
					FlxG.log.warn('Could not load atlas $extra: $e');
					trace(e.stack);
				}
			}
		}
		#end

		imageFile = json.image;
		jsonScale = json.scale;
		if(json.scale != 1) {
			scale.set(jsonScale, jsonScale);
			updateHitbox();
		}
		#if flxanimate
		applyAtlasSize();
		#end

		// positioning
		positionArray = json.position;
		cameraPosition = json.camera_position;

		// data
		healthIcon = json.healthicon;
		singDuration = json.sing_duration;
		flipX = (json.flip_x != isPlayer);
		healthColorArray = (json.healthbar_colors != null && json.healthbar_colors.length > 2) ? json.healthbar_colors : [161, 161, 161];
		vocalsFile = json.vocals_file != null ? json.vocals_file : '';
		originalFlipX = (json.flip_x == true);
		editorIsPlayer = json._editor_isPlayer;

		// antialiasing
		noAntialiasing = (json.no_antialiasing == true);
		antialiasing = ClientPrefs.data.antialiasing ? !noAntialiasing : false;

		// animations
		animationsArray = json.animations;
		if(animationsArray != null && animationsArray.length > 0) {
			for (anim in animationsArray) {
				var animAnim:String = '' + anim.anim;
				var animName:String = '' + anim.name;
				var animFps:Int = anim.fps;
				var animLoop:Bool = !!anim.loop; //Bruh
				var animIndices:Array<Int> = anim.indices;

				if(!isAnimateAtlas)
				{
					if(animIndices != null && animIndices.length > 0)
						animation.addByIndices(animAnim, animName, animIndices, "", animFps, animLoop);
					else
						animation.addByPrefix(animAnim, animName, animFps, animLoop);
				}
				#if flxanimate
				else
				{
					var target:IAtlas = atlas;
					var assetKey:String = normalizeAsset(anim.assetPath);
					if(assetKey != null && assetKey != mainImage)
					{
						var pooled:IAtlas = atlasPool.get(assetKey);
						if(pooled != null)
						{
							target = pooled;
							animAssets.set(animAnim, assetKey);
						}
					}

					target.addAtlasAnim(animAnim, animName, animIndices, animFps, animLoop, anim.flipX == true, anim.flipY == true);
				}
				#end

				if(anim.offsets != null && anim.offsets.length > 1) addOffset(anim.anim, anim.offsets[0], anim.offsets[1]);
				else addOffset(anim.anim, 0, 0);
			}
		}
		#if flxanimate
		if(isAnimateAtlas) copyAtlasValues();
		#end
		//trace('Loaded file to character ' + curCharacter);
	}

	override function update(elapsed:Float)
	{
		if(isAnimateAtlas) atlas.asSprite().update(elapsed);

		if(debugMode || (!isAnimateAtlas && animation.curAnim == null) || (isAnimateAtlas && atlas.isAtlasAnimNull()))
		{
			super.update(elapsed);
			return;
		}

		if(heyTimer > 0)
		{
			var rate:Float = (PlayState.instance != null ? PlayState.instance.playbackRate : 1.0);
			heyTimer -= elapsed * rate;
			if(heyTimer <= 0)
			{
				var anim:String = getAnimationName();
				if(specialAnim && (anim == 'hey' || anim == 'cheer'))
				{
					specialAnim = false;
					dance();
				}
				heyTimer = 0;
			}
		}
		else if(specialAnim && isAnimationFinished())
		{
			specialAnim = false;
			dance();
		}
		else if (getAnimationName().endsWith('miss') && isAnimationFinished())
		{
			dance();
			finishAnimation();
		}

		if (getAnimationName().startsWith('sing')) holdTimer += elapsed;
		else if(isPlayer) holdTimer = 0;

		if (!isPlayer && holdTimer >= Conductor.stepCrochet * (0.0011 #if FLX_PITCH / (FlxG.sound.music != null ? FlxG.sound.music.pitch : 1) #end) * singDuration)
		{
			dance();
			holdTimer = 0;
		}

		var name:String = getAnimationName();
		if(isAnimationFinished() && hasAnimation('$name-loop'))
			playAnim('$name-loop');

		super.update(elapsed);
	}

	inline public function isAnimationNull():Bool
	{
		return !isAnimateAtlas ? (animation.curAnim == null) : atlas.isAtlasAnimNull();
	}

	var _lastPlayedAnimation:String;
	inline public function getAnimationName():String
	{
		return _lastPlayedAnimation;
	}

	public function isAnimationFinished():Bool
	{
		if(isAnimationNull()) return false;
		return !isAnimateAtlas ? animation.curAnim.finished : atlas.isAtlasAnimFinished();
	}

	public function finishAnimation():Void
	{
		if(isAnimationNull()) return;

		if(!isAnimateAtlas) animation.curAnim.finish();
		else atlas.finishAtlasAnim();
	}

	public function hasAnimation(anim:String):Bool
	{
		return animOffsets.exists(anim);
	}

	public var animPaused(get, set):Bool;
	private function get_animPaused():Bool
	{
		if(isAnimationNull()) return false;
		return !isAnimateAtlas ? animation.curAnim.paused : atlas.isAtlasAnimPaused();
	}
	private function set_animPaused(value:Bool):Bool
	{
		if(isAnimationNull()) return value;
		if(!isAnimateAtlas) animation.curAnim.paused = value;
		else
		{
			if(value) atlas.pauseAtlasAnim();
			else atlas.resumeAtlasAnim();
		}

		return value;
	}

	public var danced:Bool = false;

	/**
	 * FOR GF DANCING SHIT
	 */
	public function dance()
	{
		if (!debugMode && !skipDance && !specialAnim)
		{
			if(danceIdle)
			{
				danced = !danced;

				if (danced)
					playAnim('danceRight' + idleSuffix);
				else
					playAnim('danceLeft' + idleSuffix);
			}
			else if(hasAnimation('idle' + idleSuffix))
				playAnim('idle' + idleSuffix);
		}
	}

	public function playAnim(AnimName:String, Force:Bool = false, Reversed:Bool = false, Frame:Int = 0):Void
	{
		specialAnim = false;
		if(!isAnimateAtlas)
		{
			animation?.play(AnimName, Force, Reversed, Frame);
		}
		else
		{
			switchAtlas(AnimName);
			atlas?.playAtlasAnim(AnimName, Force, Reversed, Frame);
			atlas?.asSprite().update(0);
		}
		_lastPlayedAnimation = AnimName;

		if (hasAnimation(AnimName))
		{
			var daOffset = animOffsets.get(AnimName);
			offset.set(daOffset[0], daOffset[1]);
		}
		//else offset.set(0, 0);

		if (curCharacter.startsWith('gf-') || curCharacter == 'gf')
		{
			if (AnimName == 'singLEFT')
				danced = true;

			else if (AnimName == 'singRIGHT')
				danced = false;

			if (AnimName == 'singUP' || AnimName == 'singDOWN')
				danced = !danced;
		}
	}

	function sortAnims(Obj1:Array<Dynamic>, Obj2:Array<Dynamic>):Int
	{
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1[0], Obj2[0]);
	}

	public var danceEveryNumBeats:Int = 2;
	private var settingCharacterUp:Bool = true;
	public function recalculateDanceIdle() {
		var lastDanceIdle:Bool = danceIdle;
		danceIdle = (hasAnimation('danceLeft' + idleSuffix) && hasAnimation('danceRight' + idleSuffix));

		if(settingCharacterUp)
		{
			danceEveryNumBeats = (danceIdle ? 1 : 2);
		}
		else if(lastDanceIdle != danceIdle)
		{
			var calc:Float = danceEveryNumBeats;
			if(danceIdle)
				calc /= 2;
			else
				calc *= 2;

			danceEveryNumBeats = Math.round(Math.max(calc, 1));
		}
		settingCharacterUp = false;
	}

	public function addOffset(name:String, x:Float = 0, y:Float = 0)
	{
		animOffsets[name] = [x, y];
	}

	public function quickAnimAdd(name:String, anim:String)
	{
		animation.addByPrefix(name, anim, 24, false);
	}

	// Atlas support
	// special thanks ne_eo for the references, you're the goat!!
	@:allow(states.editors.CharacterEditorState)
	public var isAnimateAtlas(default, null):Bool = false;
	#if flxanimate
	public var atlas:IAtlas;
	public var atlasPool:Map<String, IAtlas> = new Map<String, IAtlas>();
	public var multiAtlas:Bool = false;

	function switchAtlas(animName:String):Void
	{
		if(!multiAtlas) return;
		var key:String = animAssets.exists(animName) ? animAssets.get(animName) : mainAtlasKey;
		var next:IAtlas = atlasPool.get(key);
		if(next != null && next != atlas && next.asSprite().exists)
		{
			atlas = next;
			copyAtlasValues();
		}
	}

	public override function draw()
	{
		var lastAlpha:Float = alpha;
		var lastColor:FlxColor = color;
		if(missingCharacter)
		{
			alpha *= 0.6;
			color = FlxColor.BLACK;
		}

		if(isAnimateAtlas)
		{
			if(!atlas.isAtlasAnimNull())
			{
				copyAtlasValues();
				atlas.asSprite().draw();
				alpha = lastAlpha;
				color = lastColor;
				if(missingCharacter && visible)
				{
					missingText.x = getMidpoint().x - 150;
					missingText.y = getMidpoint().y - 10;
					missingText.draw();
				}
			}
			return;
		}
		super.draw();
		if(missingCharacter && visible)
		{
			alpha = lastAlpha;
			color = lastColor;
			missingText.x = getMidpoint().x - 150;
			missingText.y = getMidpoint().y - 10;
			missingText.draw();
		}
	}

	public function copyAtlasValues()
	{
		var target:FlxSprite = atlas.asSprite();
		@:privateAccess
		{
			target.cameras = cameras;
			target.scrollFactor = scrollFactor;
			target.scale = scale;
			target.offset = offset;
			target.origin = origin;
			target.x = x;
			target.y = y;
			target.angle = angle;
			target.alpha = alpha;
			target.visible = visible;
			target.flipX = flipX;
			target.flipY = flipY;
			target.shader = shader;
			target.antialiasing = antialiasing;
			target.colorTransform = colorTransform;
			target.color = color;
		}
	}

	public function applyAtlasSize()
	{
		if(!isAnimateAtlas || !(atlas is MxAtlas)) return;
		var target:FlxSprite = atlas.asSprite();
		width = target.frameWidth * Math.abs(scale.x);
		height = target.frameHeight * Math.abs(scale.y);
	}

	public override function destroy()
	{
		for (pooled in atlasPool)
		{
			if(pooled != atlas) FlxDestroyUtil.destroy(pooled);
		}
		atlasPool.clear();
		atlas = FlxDestroyUtil.destroy(atlas);
		super.destroy();
	}
	#end
}
